<script lang="ts">
  import { SearchX, Share } from '@lucide/svelte';
  import type { Snippet } from 'svelte';
  import { toast } from '#lib/client/toast.svelte.ts';
  import { t } from '#lib/i18n/index.ts';
  import type { ResultCard, RoomOutcome } from '#lib/types.ts';
  import { PUBLIC_SITE_URL } from '$app/env/public';
  import Button from './Button.svelte';
  import Poster from './Poster.svelte';
  import TitleCard from './TitleCard.svelte';
  import TitleSheet from './TitleSheet.svelte';

  /** The end of a round, on one device or in a room. */
  interface Props {
    outcome: RoomOutcome;
    showScore?: boolean;
    /** Buttons for what comes next. */
    actions: Snippet;
  }
  let { outcome, showScore = true, actions }: Props = $props();
  let sheet = $state<ResultCard | null>(null);
  const match = $derived(outcome.kind === 'final' ? outcome.items[0] : null);

  async function share(card: ResultCard) {
    const url = `${PUBLIC_SITE_URL}/m/${card.mediaType}/${card.id}?s=${card.matchScore}`;
    const text = t('result.share.text', { title: card.title });
    if (navigator.share) await navigator.share({ text, url }).catch(() => {});
    else {
      await navigator.clipboard.writeText(url);
      toast.info(t('common.copied'));
    }
  }
</script>

<section class="stage items-center justify-center text-center">
  {#if match}
    <h1 class="rise text-4xl font-extrabold sm:text-5xl">{t(outcome.timeUp ? 'result.timeup' : 'result.final')}</h1>
    <div class="reveal relative mt-6">
      <div class="glow" aria-hidden="true"></div>
      <button type="button" onclick={() => (sheet = match)} class="relative block size-full rounded-card" aria-label={t('swipe.details', { title: match.title })}>
        <TitleCard card={match} {showScore} />
      </button>
    </div>
    <div class="rise late mt-7 grid w-full max-w-sm gap-3">
      <Button onclick={() => (sheet = match)}>{t('detail.watch')}</Button>
      <div class="grid grid-cols-[auto_1fr] gap-3">
        <Button variant="surface" onclick={() => share(match)}><Share size={18} aria-hidden="true" />{t('result.share')}</Button>
        {@render actions()}
      </div>
    </div>
  {:else if outcome.kind === 'close'}
    <h1 class="rise text-4xl font-extrabold">{t('result.close')}</h1>
    <p class="mt-3 max-w-sm text-muted">{t('result.close.hint')}</p>
    <ol class="mt-7 grid w-full gap-3">
      {#each outcome.items as card, i (card.id + card.mediaType)}
        <li class="rise" style:animation-delay="{120 + i * 80}ms">
          <button type="button" onclick={() => (sheet = card)} class="flex w-full items-center gap-4 rounded-2xl bg-surface p-2.5 text-left transition-colors hover:bg-raised">
            <Poster src={card.posterUrl} class="aspect-2/3 w-18 shrink-0 rounded-xl" />
            <span class="min-w-0">
              <span class="block text-lg leading-tight font-bold">{card.title}</span>
              <span class="mt-1 block text-sm text-muted">{[card.year, ...card.genres].filter(Boolean).join(', ')}</span>
              {#if showScore}<span class="mt-1 block text-sm font-bold text-like">{t('card.score', { n: card.matchScore })}</span>{/if}
            </span>
          </button>
        </li>
      {/each}
    </ol>
    <div class="mt-7 grid w-full max-w-sm gap-3">{@render actions()}</div>
  {:else}
    <SearchX size={44} class="text-muted" aria-hidden="true" />
    <h1 class="mt-5 text-3xl font-extrabold">{t('result.empty')}</h1>
    <p class="mt-3 max-w-sm text-muted">{t('result.empty.hint')}</p>
    <div class="mt-7 grid w-full max-w-sm gap-3">{@render actions()}</div>
  {/if}
</section>

{#if sheet}
  <TitleSheet title={sheet} score={showScore ? sheet.matchScore : null} onclose={() => (sheet = null)} />
{/if}

<style>
  .reveal {
    aspect-ratio: 2 / 3;
    width: min(100%, 22rem, calc((100dvh - 21rem) * 2 / 3));
    min-width: 13rem;
    animation: reveal 720ms var(--ease-soft) 100ms both;
  }
  .glow {
    position: absolute;
    inset: 8%;
    border-radius: 50%;
    background: var(--color-like);
    filter: blur(70px);
    opacity: 0.4;
  }
  .rise {
    animation: rise 600ms var(--ease-soft) both;
  }
  .late {
    animation-delay: 380ms;
  }
  @keyframes rise {
    from {
      opacity: 0;
      transform: translateY(14px);
    }
  }
  @keyframes reveal {
    from {
      opacity: 0;
      transform: translateY(24px) scale(0.88) rotate(-3deg);
    }
  }
</style>
