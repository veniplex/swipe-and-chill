<script lang="ts">
  import { onMount } from 'svelte';
  import { page } from '$app/stores';
  import { goto } from '$app/navigation';
  import { t } from '$lib/i18n';
  import { loadLocalGame, saveLocalGame, type LocalGameState } from '$lib/stores/localGame';
  import { currentUser } from '$lib/stores/auth';
  import { getSupabase } from '$lib/supabase/client';
  import type { ResultCard } from '$lib/types';
  import Button from '$lib/components/ui/Button.svelte';
  import ShareCard from '$lib/components/result/ShareCard.svelte';

  let sessionId = $derived($page.params.sessionId ?? '');
  let game = $state<LocalGameState | null>(null);
  let copied = $state(false);

  onMount(() => {
    const g = loadLocalGame(sessionId);
    if (!g || (!g.finalMatch && g.closeMatches.length === 0)) {
      goto('/');
      return;
    }
    game = g;
    persist(g);
  });

  // Persist final/close matches for logged-in users (spec §15).
  async function persist(g: LocalGameState) {
    const sb = getSupabase();
    if (!sb || !$currentUser) return;
    const items = g.finalMatch ? [g.finalMatch] : g.closeMatches;
    if (!items.length) return;
    try {
      await sb.from('matches').insert({
        owner_id: $currentUser.id,
        session_type: 'local',
        kind: g.finalMatch ? 'final' : 'close',
        items
      });
    } catch {
      // best-effort; history is non-critical for gameplay
    }
  }

  function replaySame() {
    if (!game) return;
    game.results = [];
    game.finalMatch = null;
    game.closeMatches = [];
    saveLocalGame(game);
    // Reuse stored preferences: skip the prefs phase and refetch immediately.
    goto(`/match/${sessionId}?replay=1`);
  }

  function adjust() {
    if (!game) return;
    game.results = [];
    game.finalMatch = null;
    game.closeMatches = [];
    saveLocalGame(game);
    goto(`/match/${sessionId}`);
  }

  async function share(card: ResultCard) {
    const text = `Tonight's Match: ${card.title} — ${card.matchScore}% Swipe&Chill Match`;
    if (navigator.share) {
      try {
        await navigator.share({ title: 'Swipe&Chill', text, url: card.tmdbUrl });
        return;
      } catch {
        /* cancelled */
      }
    }
    await navigator.clipboard?.writeText(`${text}\n${card.tmdbUrl}`);
    copied = true;
    setTimeout(() => (copied = false), 1800);
  }
</script>

<svelte:head><title>Swipe&Chill — {game?.finalMatch ? "It's a Match!" : 'Result'}</title></svelte:head>

{#if game}
  <section class="mx-auto max-w-2xl py-8">
    {#if game.finalMatch}
      {@const m = game.finalMatch}
      <div class="mb-6 text-center">
        <h1 class="text-4xl font-black sm:text-5xl">{$t('result.match.title')}</h1>
      </div>

      <div class="mx-auto max-w-sm">
        <ShareCard card={m} />
      </div>

      <div class="mt-5 space-y-2 text-center">
        <p class="text-sm text-[var(--color-muted)]">
          {m.genres.join(' · ')} · {m.year} · ★ {m.rating.toFixed(1)}
        </p>
        <p class="mx-auto max-w-md text-sm text-[var(--color-muted)]">{m.overview}</p>
      </div>

      <div class="mt-8 flex flex-col gap-3">
        <Button full size="lg" href={m.tmdbUrl}>{$t('result.watch')} →</Button>
        <div class="grid gap-3 sm:grid-cols-2">
          <Button variant="surface" onclick={replaySame}>{$t('result.again.same')}</Button>
          <Button variant="surface" onclick={adjust}>{$t('result.again.adjust')}</Button>
        </div>
        <Button variant="ghost" onclick={() => share(m)}>
          {copied ? $t('room.copied') : $t('result.share')}
        </Button>
      </div>
    {:else}
      <div class="mb-6 text-center">
        <h1 class="text-3xl font-black sm:text-4xl">{$t('result.close.title')}</h1>
      </div>

      <div class="grid gap-4 sm:grid-cols-3">
        {#each game.closeMatches as m (m.id)}
          <a
            href={m.tmdbUrl}
            target="_blank"
            rel="noopener noreferrer"
            class="group overflow-hidden rounded-2xl border border-[var(--color-border)] transition-transform hover:scale-[1.02]"
          >
            <div class="relative aspect-[2/3]">
              {#if m.posterUrl}
                <img src={m.posterUrl} alt={m.title} class="h-full w-full object-cover" loading="lazy" />
              {/if}
              <span
                class="absolute right-2 top-2 rounded-full bg-black/70 px-2 py-1 text-xs font-bold text-[var(--color-match)]"
                >{m.matchScore}%</span
              >
            </div>
            <div class="p-3">
              <p class="truncate font-semibold">{m.title}</p>
              <p class="text-xs text-[var(--color-muted)]">{m.year} · ★ {m.rating.toFixed(1)}</p>
            </div>
          </a>
        {/each}
      </div>

      <div class="mt-8 grid gap-3 sm:grid-cols-2">
        <Button variant="surface" onclick={replaySame}>{$t('result.again.same')}</Button>
        <Button variant="surface" onclick={adjust}>{$t('result.again.adjust')}</Button>
      </div>
    {/if}
  </section>
{/if}
