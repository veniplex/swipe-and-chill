<script lang="ts">
  import { onMount } from 'svelte';
  import { page } from '$app/stores';
  import { goto } from '$app/navigation';
  import { t } from '$lib/i18n';
  import { config } from '$lib/config';
  import { loadLocalGame, type LocalGameState } from '$lib/stores/localGame';
  import { currentUser } from '$lib/stores/auth';
  import { getSupabase } from '$lib/supabase/client';
  import type { ResultCard } from '$lib/types';
  import Button from '$lib/components/ui/Button.svelte';
  import CardContent from '$lib/components/CardContent.svelte';
  import DetailSheet from '$lib/components/DetailSheet.svelte';

  let sessionId = $derived($page.params.sessionId ?? '');
  let game = $state<LocalGameState | null>(null);
  let detail = $state<ResultCard | null>(null);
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

  // Persist the final/close match automatically the moment it's shown (spec §15).
  async function persist(g: LocalGameState) {
    const sb = getSupabase();
    if (!sb || !$currentUser) return;
    const items = g.finalMatch ? [g.finalMatch] : g.closeMatches;
    if (!items.length) return;
    const { error } = await sb.from('matches').insert({
      owner_id: $currentUser.id,
      session_type: 'local',
      kind: g.finalMatch ? 'final' : 'close',
      items
    });
    if (error) console.error('Failed to save match to history:', error.message);
  }

  function newRound() {
    // Surprise sessions stay in the surprise loop instead of asking same/new.
    if (game?.surprise) goto(`/match/${sessionId}?surprise=1`);
    else goto(`/match/${sessionId}?round=new`);
  }

  // Share a link to this specific match (Open Graph preview on /m/<type>/<id>).
  async function share(card: ResultCard) {
    const url = `${config.siteUrl}/m/${card.mediaType}/${card.id}?s=${card.matchScore}`;
    const text = `${card.title} — ${card.matchScore}% Swipe&Chill Match`;
    if (navigator.share) {
      try {
        await navigator.share({ title: 'Swipe&Chill', text, url });
        return;
      } catch {
        /* cancelled */
      }
    }
    await navigator.clipboard?.writeText(url);
    copied = true;
    setTimeout(() => (copied = false), 1800);
  }
</script>

<svelte:head><title>Swipe&Chill — {game?.finalMatch ? "It's a Match!" : 'Result'}</title></svelte:head>

{#if game}
  <!-- Home button (TopBar is hidden on this immersive route) -->
  <a
    href="/"
    aria-label={$t('common.home')}
    class="fixed left-4 top-4 z-30 flex h-10 w-10 items-center justify-center rounded-full glass text-lg transition-transform active:scale-90"
  >
    ←
  </a>

  <section class="mx-auto flex min-h-[100dvh] max-w-md flex-col justify-center py-6">
    {#if game.finalMatch}
      {@const m = game.finalMatch}
      <h1 class="mb-5 text-center text-4xl font-black sm:text-5xl">{$t('result.match.title')}</h1>

      <button
        type="button"
        onclick={() => (detail = m)}
        class="relative mx-auto aspect-[2/3] max-h-[62vh] w-full transition-transform active:scale-[0.99]"
        aria-label={m.title}
      >
        <CardContent card={m} />
      </button>

      <div class="mx-auto mt-7 w-full space-y-3">
        <Button full size="lg" onclick={newRound}>{$t('round.title')}</Button>
        <Button full variant="ghost" onclick={() => share(m)}>
          {copied ? $t('room.copied') : $t('result.share')}
        </Button>
      </div>
    {:else}
      <h1 class="mb-6 text-center text-3xl font-black sm:text-4xl">{$t('result.close.title')}</h1>

      <div class="grid grid-cols-3 gap-3">
        {#each game.closeMatches as m (m.id)}
          <button type="button" onclick={() => (detail = m)} class="group text-left" aria-label={m.title}>
            <div class="relative aspect-[2/3] overflow-hidden rounded-2xl border border-[var(--color-border)]">
              {#if m.posterUrl}
                <img src={m.posterUrl} alt={m.title} class="h-full w-full object-cover" loading="lazy" />
              {/if}
              <span class="absolute right-1.5 top-1.5 rounded-full bg-black/70 px-2 py-0.5 text-xs font-bold text-[var(--color-match)]"
                >{m.matchScore}%</span
              >
            </div>
            <p class="mt-1.5 truncate text-xs font-medium">{m.title}</p>
          </button>
        {/each}
      </div>

      <div class="mt-8"><Button full size="lg" onclick={newRound}>{$t('round.title')}</Button></div>
    {/if}
  </section>

  {#if detail}
    <DetailSheet item={detail} onclose={() => (detail = null)} />
  {/if}
{/if}
