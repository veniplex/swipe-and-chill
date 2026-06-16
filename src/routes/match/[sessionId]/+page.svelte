<script lang="ts">
  import { onMount } from 'svelte';
  import { page } from '$app/stores';
  import { goto } from '$app/navigation';
  import { t, locale } from '$lib/i18n';
  import { config } from '$lib/config';
  import {
    loadLocalGame,
    saveLocalGame,
    defaultPreferences,
    type LocalGameState
  } from '$lib/stores/localGame';
  import { getHiddenSets, hidePermanent, hideTemporary } from '$lib/stores/hidden';
  import { currentUser } from '$lib/stores/auth';
  import { getSupabase } from '$lib/supabase/client';
  import type { ResultCard, Preferences } from '$lib/types';
  import PreferenceWizard from '$lib/components/preferences/PreferenceWizard.svelte';
  import ProviderPicker from '$lib/components/preferences/ProviderPicker.svelte';
  import LoadingCarousel from '$lib/components/LoadingCarousel.svelte';
  import SwipeDeck from '$lib/components/swipe/SwipeDeck.svelte';
  import Button from '$lib/components/ui/Button.svelte';
  import ToggleCard from '$lib/components/ui/ToggleCard.svelte';

  type Phase = 'init' | 'round' | 'providers' | 'players' | 'wizard' | 'loading' | 'swipe' | 'error';

  let sessionId = $derived($page.params.sessionId ?? '');
  let game = $state<LocalGameState | null>(null);
  let phase = $state<Phase>('init');
  let playerIndex = $state(0);
  let cards = $state<ResultCard[]>([]);
  let errorMsg = $state('');

  onMount(async () => {
    const g = loadLocalGame(sessionId);
    if (!g) {
      goto('/');
      return;
    }
    game = g;

    const params = $page.url.searchParams;
    if (params.get('surprise') === '1') {
      await startSurprise();
    } else if (params.get('replay') === '1') {
      loadResults();
    } else if (params.get('round') === 'new') {
      phase = 'round';
    } else if (g.results.length && !g.finalMatch) {
      cards = g.results;
      phase = 'swipe';
    } else {
      await beginFlow();
    }
  });

  // Surprise: no filter steps — broad picks, honouring saved prefs/providers.
  async function startSurprise() {
    if (!game) return;
    const saved = await loadSavedPreferences();
    game.preferences = [saved ?? broadPreferences()];
    game.filters.providers = await loadSavedProviders();
    saveLocalGame(game);
    loadResults();
  }

  function broadPreferences(): Preferences {
    return { ...defaultPreferences(), notability: 'any', rating: 'any' };
  }

  async function loadSavedPreferences(): Promise<Preferences | null> {
    const sb = getSupabase();
    if (!sb || !$currentUser) return null;
    const { data } = await sb.from('profiles').select('last_preferences').eq('id', $currentUser.id).maybeSingle();
    return (data?.last_preferences as Preferences) ?? null;
  }

  async function loadSavedProviders(): Promise<number[]> {
    const sb = getSupabase();
    if (!sb || !$currentUser) return [];
    const { data } = await sb.from('user_streaming_providers').select('provider_id').eq('user_id', $currentUser.id);
    return (data ?? []).map((p) => p.provider_id);
  }

  // Normal flow: provider step (skipped if saved), then player count, then wizard.
  async function beginFlow() {
    if (!game) return;
    const saved = await loadSavedProviders();
    if (saved.length) {
      game.filters.providers = saved;
      saveLocalGame(game);
      phase = 'players';
    } else {
      phase = 'providers';
    }
  }

  function confirmProviders() {
    if (!game) return;
    saveLocalGame(game);
    phase = 'players';
  }

  function confirmPlayers() {
    if (!game) return;
    game.preferences = Array.from({ length: game.playerCount }, () => defaultPreferences());
    saveLocalGame(game);
    playerIndex = 0;
    phase = 'wizard';
  }

  function wizardComplete() {
    if (!game) return;
    saveLocalGame(game);
    if (playerIndex < game.playerCount - 1) {
      playerIndex += 1;
    } else {
      loadResults();
    }
  }

  function wizardBack() {
    if (playerIndex > 0) playerIndex -= 1;
    else phase = 'players';
  }

  function chooseSame() {
    loadResults();
  }
  function chooseNew() {
    beginFlow();
  }

  const delay = (ms: number) => new Promise((r) => setTimeout(r, ms));

  async function loadResults() {
    if (!game) return;
    phase = 'loading';
    const hidden = getHiddenSets();
    try {
      // Show the loading carousel for real load time, with a short floor so it
      // doesn't flash on fast responses.
      const [res] = await Promise.all([
        fetch('/api/match/results', {
          method: 'POST',
          headers: { 'content-type': 'application/json' },
          body: JSON.stringify({
            preferences: game.preferences,
            filters: game.filters,
            hidden: { permanent: [...hidden.permanent], temporary: [...hidden.temporary] },
            locale: $locale
          })
        }),
        delay(3000)
      ]);
      if (!res.ok) throw new Error(String(res.status));
      const data = await res.json();
      cards = data.results ?? [];
      game.results = cards;
      game.finalMatch = null;
      game.closeMatches = [];
      saveLocalGame(game);
      if (cards.length === 0) {
        errorMsg = $t('swipe.empty');
        phase = 'error';
      } else {
        phase = 'swipe';
      }
    } catch {
      errorMsg = $t('error.generic');
      phase = 'error';
    }
  }

  function onDecision(card: ResultCard, d: 'match' | 'skip' | 'hide') {
    if (!game) return;
    const item = { id: card.id, mediaType: card.mediaType, title: card.title, posterUrl: card.posterUrl };
    if (d === 'match') {
      game.finalMatch = card;
      game.closeMatches = [];
      saveLocalGame(game);
      goto(`/result/${sessionId}`);
    } else if (d === 'skip') {
      hideTemporary(item);
    } else if (d === 'hide') {
      hidePermanent(item);
    }
  }

  function onEmpty() {
    if (!game) return;
    game.closeMatches = [...cards].sort((a, b) => b.matchScore - a.matchScore).slice(0, 3);
    game.finalMatch = null;
    saveLocalGame(game);
    goto(`/result/${sessionId}`);
  }
</script>

<svelte:head><title>Swipe&Chill</title></svelte:head>

{#if game}
  {#if phase === 'round'}
    <div class="mx-auto flex h-[calc(100dvh-var(--nav-h))] max-w-md flex-col justify-center py-6">
      <h1 class="mb-6 text-center text-2xl font-bold">{$t('round.title')}</h1>
      <div class="grid gap-3">
        <ToggleCard title={$t('round.same')} subtitle={$t('round.same.desc')} onclick={chooseSame} />
        <ToggleCard title={$t('round.new')} subtitle={$t('round.new.desc')} onclick={chooseNew} />
      </div>
    </div>
  {:else if phase === 'providers'}
    <div class="mx-auto flex h-[calc(100dvh-var(--nav-h))] max-w-2xl flex-col">
      <div class="shrink-0 pt-4">
        <div class="flex items-center justify-between gap-3">
          <a href="/" class="text-sm text-[var(--color-muted)] transition-colors hover:text-[var(--color-text)]">← {$t('common.back')}</a>
          <Button size="sm" onclick={confirmProviders}>{$t('common.continue')} →</Button>
        </div>
        <h1 class="mt-4 text-2xl font-extrabold sm:text-3xl">{$t('pref.providers.title')}</h1>
        <p class="mb-5 mt-1 text-sm text-[var(--color-muted)]">{$t('pref.providers.sub')}</p>
      </div>
      <div class="min-h-0 flex-1 overflow-y-auto pb-3 no-scrollbar">
        <ProviderPicker bind:selected={game.filters.providers} region={game.filters.region} />
      </div>
    </div>
  {:else if phase === 'players'}
    <div class="mx-auto flex h-[calc(100dvh-var(--nav-h))] max-w-2xl flex-col">
      <div class="shrink-0 pt-4">
        <div class="flex items-center justify-between gap-3">
          <button type="button" onclick={() => (phase = 'providers')} class="text-sm text-[var(--color-muted)] transition-colors hover:text-[var(--color-text)]">← {$t('common.back')}</button>
          <Button size="sm" onclick={confirmPlayers}>{$t('common.continue')} →</Button>
        </div>
        <h1 class="mt-4 text-2xl font-extrabold sm:text-3xl">{$t('players.count')}</h1>
        <p class="mb-5 mt-1 text-sm text-[var(--color-muted)]">{$t('players.sub')}</p>
      </div>
      <div class="flex min-h-0 flex-1 flex-col items-center justify-center">
        <div class="flex items-center justify-center gap-6">
          <button
            type="button"
            class="flex h-14 w-14 items-center justify-center rounded-full border border-[var(--color-border)] bg-[var(--color-surface-2)] text-3xl transition-colors hover:border-white/25 active:scale-90 disabled:opacity-30"
            onclick={() => game && (game.playerCount = Math.max(1, game.playerCount - 1))}
            disabled={game.playerCount <= 1}
            aria-label="fewer">–</button
          >
          <span class="w-16 text-center text-6xl font-black tabular-nums">{game.playerCount}</span>
          <button
            type="button"
            class="flex h-14 w-14 items-center justify-center rounded-full border border-[var(--color-border)] bg-[var(--color-surface-2)] text-3xl transition-colors hover:border-white/25 active:scale-90 disabled:opacity-30"
            onclick={() => game && (game.playerCount = Math.min(config.maxLocalPlayers, game.playerCount + 1))}
            disabled={game.playerCount >= config.maxLocalPlayers}
            aria-label="more">+</button
          >
        </div>
      </div>
    </div>
  {:else if phase === 'wizard'}
    <div class="mx-auto max-w-2xl">
      {#key playerIndex}
        <PreferenceWizard
          bind:prefs={game.preferences[playerIndex]}
          playerLabel={game.playerCount > 1 ? $t('pref.player.turn', { i: playerIndex + 1 }) : null}
          {playerIndex}
          oncomplete={wizardComplete}
          onback={wizardBack}
        />
      {/key}
    </div>
  {:else if phase === 'loading'}
    <div class="h-[calc(100dvh-var(--nav-h))]">
      <LoadingCarousel />
    </div>
  {:else if phase === 'swipe'}
    <!-- Full-viewport stage (below the nav) so flung cards slide to the screen
         edge and are clipped there — never causing a scrollbar. -->
    <div class="fixed inset-x-0 bottom-0 top-[var(--nav-h)] overflow-hidden">
      <div class="mx-auto flex h-full max-w-md flex-col px-3 py-2">
        <SwipeDeck {cards} showScore={!game.surprise} ondecision={onDecision} onempty={onEmpty} />
      </div>
    </div>
  {:else if phase === 'error'}
    <div class="flex min-h-[60dvh] flex-col items-center justify-center gap-4 text-center">
      <p class="text-[var(--color-muted)]">{errorMsg}</p>
      <Button onclick={() => goto('/')}>{$t('common.back')}</Button>
    </div>
  {/if}
{/if}
