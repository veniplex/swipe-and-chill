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
  <section class="mx-auto flex h-[calc(100dvh-var(--nav-h))] max-w-md flex-col justify-center overflow-hidden py-4">
    {#if game.finalMatch}
      {@const m = game.finalMatch}
      <h1 class="reveal-title mb-4 text-center text-3xl font-black sm:text-4xl">{$t('result.match.title')}</h1>

      <div class="poster-stage relative mx-auto w-full">
        <!-- Celebration bloom: brand glow that blossoms behind the poster on reveal -->
        <span class="match-bloom" aria-hidden="true"></span>
        <button
          type="button"
          onclick={() => (detail = m)}
          class="reveal-poster relative z-10 mx-auto block aspect-[2/3] max-h-[54vh] w-full transition-transform active:scale-[0.99]"
          aria-label={m.title}
        >
          <CardContent card={m} showScore={!game.surprise} />
        </button>
      </div>

      <div class="mx-auto mt-7 w-full space-y-3">
        <div class="reveal-cta" style="--i: 0">
          <Button full size="lg" onclick={newRound}>{$t('round.title')}</Button>
        </div>
        <div class="reveal-cta" style="--i: 1">
          <Button full variant="ghost" onclick={() => share(m)}>
            {copied ? $t('room.copied') : $t('result.share')}
          </Button>
        </div>
      </div>
    {:else}
      <h1 class="reveal-title mb-6 text-center text-3xl font-black sm:text-4xl">{$t('result.close.title')}</h1>

      <div class="grid grid-cols-3 gap-3">
        {#each game.closeMatches as m, i (m.id)}
          <button type="button" onclick={() => (detail = m)} class="reveal-cta group text-left" style="--i: {i}" aria-label={m.title}>
            <div class="relative aspect-[2/3] overflow-hidden rounded-2xl border border-[var(--color-border)]">
              {#if m.posterUrl}
                <img src={m.posterUrl} alt={m.title} class="h-full w-full object-cover" loading="lazy" />
              {/if}
              {#if !game.surprise}
                <span class="absolute right-1.5 top-1.5 rounded-full bg-black/70 px-2 py-0.5 text-xs font-bold text-[var(--color-match)]"
                  >{m.matchScore}%</span
                >
              {/if}
            </div>
            <p class="mt-1.5 truncate text-xs font-medium">{m.title}</p>
          </button>
        {/each}
      </div>

      <div class="reveal-cta mt-8" style="--i: 3"><Button full size="lg" onclick={newRound}>{$t('round.title')}</Button></div>
    {/if}
  </section>

  {#if detail}
    <DetailSheet item={detail} showScore={!game.surprise} onclose={() => (detail = null)} />
  {/if}
{/if}

<style>
  /*
    Match-reveal choreography — the product's one signature "celebration" moment.
    Title rises → poster blooms up with a brand glow burst → CTAs stagger in.
    Everything runs on transform/opacity/filter only and plays once on mount.
  */
  .reveal-title {
    animation: title-rise 600ms var(--ease-out-soft, cubic-bezier(0.22, 1, 0.36, 1)) both;
  }

  .poster-stage {
    /* Isolate the bloom's blur to this subtree so it never repaints siblings. */
    contain: layout paint;
  }

  .reveal-poster {
    transform-origin: center 65%;
    animation: poster-bloom 720ms var(--ease-out-soft, cubic-bezier(0.22, 1, 0.36, 1)) 120ms both;
  }

  /* The celebratory glow that blossoms behind the poster and settles. */
  .match-bloom {
    position: absolute;
    inset: 0;
    z-index: 0;
    margin: auto;
    width: 78%;
    height: 62%;
    border-radius: 9999px;
    background:
      radial-gradient(
        circle at center,
        color-mix(in oklab, var(--color-match) 70%, transparent),
        transparent 70%
      );
    filter: blur(44px);
    opacity: 0;
    transform: scale(0.6);
    animation: bloom-burst 1100ms var(--ease-out-soft, cubic-bezier(0.22, 1, 0.36, 1)) 140ms both;
    pointer-events: none;
  }

  .reveal-cta {
    animation: cta-rise 520ms var(--ease-out-soft, cubic-bezier(0.22, 1, 0.36, 1)) both;
    animation-delay: calc(360ms + var(--i, 0) * 70ms);
  }

  @keyframes title-rise {
    from {
      opacity: 0;
      transform: translateY(14px) scale(0.96);
      filter: blur(6px);
    }
    to {
      opacity: 1;
      transform: translateY(0) scale(1);
      filter: blur(0);
    }
  }

  @keyframes poster-bloom {
    0% {
      opacity: 0;
      transform: translateY(22px) scale(0.9);
      filter: blur(8px);
    }
    100% {
      opacity: 1;
      transform: translateY(0) scale(1);
      filter: blur(0);
    }
  }

  @keyframes bloom-burst {
    0% {
      opacity: 0;
      transform: scale(0.55);
    }
    45% {
      opacity: 0.85;
      transform: scale(1.08);
    }
    100% {
      opacity: 0.4;
      transform: scale(1);
    }
  }

  @keyframes cta-rise {
    from {
      opacity: 0;
      transform: translateY(12px);
    }
    to {
      opacity: 1;
      transform: translateY(0);
    }
  }

  /*
    Reduced motion: no rise, no bloom, no blur — content is present instantly.
    The global token reset zeroes durations, but we hard-guarantee the visible
    end-state and suppress the decorative glow entirely.
  */
  @media (prefers-reduced-motion: reduce) {
    .reveal-title,
    .reveal-poster,
    .reveal-cta {
      animation: fade-in 200ms ease both;
    }
    .match-bloom {
      animation: none;
      opacity: 0.32;
      transform: scale(1);
    }
    @keyframes fade-in {
      from {
        opacity: 0;
      }
      to {
        opacity: 1;
      }
    }
  }
</style>
