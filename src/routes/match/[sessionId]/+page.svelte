<script lang="ts">
  import { onMount } from 'svelte';
  import { page } from '$app/stores';
  import { goto } from '$app/navigation';
  import { t, locale } from '$lib/i18n';
  import {
    loadLocalGame,
    saveLocalGame,
    type LocalGameState
  } from '$lib/stores/localGame';
  import { getHiddenSets, hidePermanent, hideTemporary } from '$lib/stores/hidden';
  import type { ResultCard } from '$lib/types';
  import PreferenceForm from '$lib/components/preferences/PreferenceForm.svelte';
  import LoadingCarousel from '$lib/components/LoadingCarousel.svelte';
  import SwipeDeck from '$lib/components/swipe/SwipeDeck.svelte';
  import Button from '$lib/components/ui/Button.svelte';

  let sessionId = $derived($page.params.sessionId ?? '');
  let game = $state<LocalGameState | null>(null);
  let phase = $state<'prefs' | 'loading' | 'swipe' | 'error'>('prefs');
  let playerIndex = $state(0);
  let cards = $state<ResultCard[]>([]);
  let errorMsg = $state('');

  onMount(() => {
    const g = loadLocalGame(sessionId);
    if (!g) {
      goto('/');
      return;
    }
    game = g;
    // Replay with same prefs: skip the prefs phase and refetch immediately.
    if ($page.url.searchParams.get('replay') === '1') {
      loadResults();
    } else if (g.results.length && !g.finalMatch) {
      // Results already exist (resumed round): jump straight to swipe.
      cards = g.results;
      phase = 'swipe';
    }
  });

  function nextPlayer() {
    if (!game) return;
    saveLocalGame(game);
    if (playerIndex < game.playerCount - 1) {
      playerIndex += 1;
      window.scrollTo({ top: 0, behavior: 'smooth' });
    } else {
      loadResults();
    }
  }

  async function loadResults() {
    if (!game) return;
    phase = 'loading';
    const hidden = getHiddenSets();
    try {
      const res = await fetch('/api/match/results', {
        method: 'POST',
        headers: { 'content-type': 'application/json' },
        body: JSON.stringify({
          preferences: game.preferences,
          filters: game.filters,
          hidden: { permanent: [...hidden.permanent], temporary: [...hidden.temporary] },
          locale: $locale
        })
      });
      if (!res.ok) throw new Error(String(res.status));
      const data = await res.json();
      cards = data.results ?? [];
      game.results = cards;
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
    if (d === 'match') {
      game.finalMatch = card;
      game.closeMatches = [];
      saveLocalGame(game);
      goto(`/result/${sessionId}`);
    } else if (d === 'skip') {
      hideTemporary(card.mediaType, card.id);
    } else if (d === 'hide') {
      hidePermanent(card.mediaType, card.id);
    }
  }

  function onEmpty() {
    if (!game) return;
    // No right-swipe happened: surface the top 3 by match score as a close match.
    game.closeMatches = [...cards].sort((a, b) => b.matchScore - a.matchScore).slice(0, 3);
    game.finalMatch = null;
    saveLocalGame(game);
    goto(`/result/${sessionId}`);
  }
</script>

<svelte:head><title>Swipe&Chill</title></svelte:head>

{#if game}
  {#if phase === 'prefs'}
    <div class="mx-auto max-w-2xl py-6">
      <div class="mb-6 flex items-center justify-between">
        <a href="/" class="text-sm text-[var(--color-muted)] hover:text-[var(--color-text)]">← {$t('common.back')}</a>
        {#if game.playerCount > 1}
          <span class="rounded-full bg-white/10 px-3 py-1 text-sm font-semibold">
            {$t('pref.player.turn', { i: playerIndex + 1 })}
          </span>
        {/if}
      </div>

      {#key playerIndex}
        <PreferenceForm
          bind:prefs={game.preferences[playerIndex]}
          bind:filters={game.filters}
          showProviders={playerIndex === 0}
        />
      {/key}

      <div class="sticky bottom-4 mt-8">
        <Button full size="lg" onclick={nextPlayer}>
          {playerIndex < game.playerCount - 1 ? $t('common.continue') : $t('common.start')} →
        </Button>
      </div>
    </div>
  {:else if phase === 'loading'}
    <LoadingCarousel />
  {:else if phase === 'swipe'}
    <div class="mx-auto flex min-h-[calc(100dvh-2rem)] max-w-md flex-col py-4">
      <SwipeDeck {cards} ondecision={onDecision} onempty={onEmpty} />
    </div>
  {:else if phase === 'error'}
    <div class="flex min-h-[60dvh] flex-col items-center justify-center gap-4 text-center">
      <p class="text-[var(--color-muted)]">{errorMsg}</p>
      <Button onclick={() => goto('/')}>{$t('common.back')}</Button>
    </div>
  {/if}
{/if}
