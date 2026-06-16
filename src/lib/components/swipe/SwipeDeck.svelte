<script lang="ts">
  import { t } from '$lib/i18n';
  import type { ResultCard } from '$lib/types';
  import SwipeCard from './SwipeCard.svelte';
  import DetailSheet from '$lib/components/DetailSheet.svelte';
  import { prefetchDetail } from '$lib/stores/detailCache';

  type Decision = 'match' | 'skip' | 'hide';

  interface Props {
    cards: ResultCard[];
    showScore?: boolean;
    ondecision?: (card: ResultCard, d: Decision) => void;
    onempty?: () => void;
  }
  let { cards, showScore = true, ondecision, onempty }: Props = $props();

  let index = $state(0);
  let topCard = $state<ReturnType<typeof SwipeCard> | null>(null);
  let detail = $state<ResultCard | null>(null);

  let current = $derived(cards[index] ?? null);
  let next = $derived(cards[index + 1] ?? null);

  // Prefetch detail + posters for the next couple of cards so taps/swipes feel instant.
  $effect(() => {
    for (let k = index; k < index + 3 && k < cards.length; k++) {
      prefetchDetail(cards[k]);
    }
  });

  function handle(d: Decision) {
    const card = cards[index];
    if (!card) return;
    ondecision?.(card, d);
    index += 1;
    if (index >= cards.length) onempty?.();
  }

  function button(d: Decision) {
    topCard?.fling(d);
  }

  // Keyboard control: ←/→ skip/match, ↑ hide (ignored while the sheet is open).
  function onKey(e: KeyboardEvent) {
    if (!current || detail) return;
    if (e.key === 'ArrowLeft') button('skip');
    else if (e.key === 'ArrowRight') button('match');
    else if (e.key === 'ArrowUp') button('hide');
  }
</script>

<svelte:window onkeydown={onKey} />

<div class="flex h-full flex-col items-center justify-center">
  <div class="relative aspect-[2/3] w-full max-w-[min(92vw,30rem)]" style="height: min(64vh, 40rem); max-height: 64vh;">
    {#if next}
      <div
        class="absolute inset-0 scale-[0.94] overflow-hidden rounded-[var(--radius-card)] opacity-60"
        aria-hidden="true"
      >
        {#if next.posterUrl}
          <img src={next.posterUrl} alt="" class="h-full w-full object-cover" />
        {:else}
          <div class="h-full w-full bg-[var(--color-surface-2)]"></div>
        {/if}
        <div class="absolute inset-0 bg-black/40"></div>
      </div>
    {/if}

    {#if current}
      {#key current.id}
        <SwipeCard
          bind:this={topCard}
          card={current}
          {showScore}
          ondecision={handle}
          onexpand={() => (detail = current)}
        />
      {/key}
    {:else}
      <div
        class="flex h-full items-center justify-center rounded-[var(--radius-card)] border border-dashed border-[var(--color-border)] text-center text-[var(--color-muted)]"
      >
        {$t('swipe.empty')}
      </div>
    {/if}
  </div>

  <!-- Action buttons: cohesive stroke-icon set, translucent accent backgrounds, captions -->
  <div class="mt-6 flex w-full max-w-[min(92vw,26rem)] items-start justify-between px-2">
    <div class="flex flex-col items-center gap-1.5">
      <button
        type="button"
        onclick={() => button('skip')}
        disabled={!current}
        aria-label={$t('swipe.skip')}
        class="flex h-16 w-16 items-center justify-center rounded-full border-2 border-[var(--color-skip)] bg-[var(--color-skip)]/15 text-[var(--color-skip)] transition-colors hover:bg-[var(--color-skip)]/25 active:scale-[0.95] disabled:opacity-30"
      >
        <svg width="26" height="26" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.5" stroke-linecap="round">
          <path d="M6 6l12 12M18 6L6 18" />
        </svg>
      </button>
      <span class="text-xs font-semibold text-[var(--color-skip)]">{$t('swipe.skip')}</span>
    </div>

    <div class="flex flex-col items-center gap-1.5">
      <button
        type="button"
        onclick={() => button('hide')}
        disabled={!current}
        aria-label={$t('swipe.hide')}
        class="flex h-16 w-16 items-center justify-center rounded-full border-2 border-[var(--color-hide)] bg-[var(--color-hide)]/15 text-[var(--color-hide)] transition-colors hover:bg-[var(--color-hide)]/25 active:scale-[0.95] disabled:opacity-30"
      >
        <svg width="26" height="26" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round">
          <path d="M2 12s3.5-7 10-7 10 7 10 7-3.5 7-10 7-10-7-10-7Z" />
          <circle cx="12" cy="12" r="3" />
        </svg>
      </button>
      <span class="text-xs font-semibold text-[var(--color-hide)]">{$t('swipe.hide')}</span>
    </div>

    <div class="flex flex-col items-center gap-1.5">
      <button
        type="button"
        onclick={() => button('match')}
        disabled={!current}
        aria-label={$t('swipe.match')}
        class="flex h-16 w-16 items-center justify-center rounded-full border-2 border-[var(--color-match)] bg-[var(--color-match)]/15 text-[var(--color-match)] transition-colors hover:bg-[var(--color-match)]/25 active:scale-[0.95] disabled:opacity-30"
      >
        <svg width="26" height="26" viewBox="0 0 24 24" fill="currentColor">
          <path d="M12 21s-6.7-4.35-9.33-8.07C.9 10.2 1.5 6.9 4.2 5.6c1.9-.9 4.1-.2 5.3 1.4L12 9.9l2.5-2.9c1.2-1.6 3.4-2.3 5.3-1.4 2.7 1.3 3.3 4.6 1.53 7.33C18.7 16.65 12 21 12 21Z" />
        </svg>
      </button>
      <span class="text-xs font-semibold text-[var(--color-match)]">{$t('swipe.match')}</span>
    </div>
  </div>
</div>

{#if detail}
  <DetailSheet item={detail} {showScore} onclose={() => (detail = null)} />
{/if}
