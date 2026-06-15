<script lang="ts">
  import { t } from '$lib/i18n';
  import type { ResultCard } from '$lib/types';
  import SwipeCard from './SwipeCard.svelte';

  type Decision = 'match' | 'skip' | 'hide';

  interface Props {
    cards: ResultCard[];
    ondecision?: (card: ResultCard, d: Decision) => void;
    onempty?: () => void;
  }
  let { cards, ondecision, onempty }: Props = $props();

  let index = $state(0);
  let topCard = $state<ReturnType<typeof SwipeCard> | null>(null);

  let current = $derived(cards[index] ?? null);
  let next = $derived(cards[index + 1] ?? null);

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

  // Keyboard control: ←/→ skip/match, ↑ hide.
  function onKey(e: KeyboardEvent) {
    if (!current) return;
    if (e.key === 'ArrowLeft') button('skip');
    else if (e.key === 'ArrowRight') button('match');
    else if (e.key === 'ArrowUp') button('hide');
  }
</script>

<svelte:window onkeydown={onKey} />

<div class="flex h-full flex-col justify-center">
  <div class="relative mx-auto aspect-[2/3] max-h-[62vh] w-full max-w-sm">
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
        <SwipeCard bind:this={topCard} card={current} ondecision={handle} />
      {/key}
    {:else}
      <div
        class="flex h-full items-center justify-center rounded-[var(--radius-card)] border border-dashed border-[var(--color-border)] text-center text-[var(--color-muted)]"
      >
        {$t('swipe.empty')}
      </div>
    {/if}
  </div>

  <!-- Action buttons: skip pushed left, hide centered, match pushed right -->
  <div class="mx-auto mt-8 flex w-full max-w-sm items-center justify-between px-2">
    <button
      type="button"
      onclick={() => button('skip')}
      disabled={!current}
      aria-label={$t('swipe.skip')}
      class="flex h-16 w-16 items-center justify-center rounded-full border-2 border-[var(--color-skip)] text-2xl text-[var(--color-skip)] transition-all hover:bg-[var(--color-skip)]/15 active:scale-90 disabled:opacity-30"
    >
      ✕
    </button>
    <button
      type="button"
      onclick={() => button('hide')}
      disabled={!current}
      aria-label={$t('swipe.hide')}
      class="flex h-14 w-14 items-center justify-center rounded-full border-2 border-[var(--color-hide)] text-xl text-[var(--color-hide)] transition-all hover:bg-[var(--color-hide)]/15 active:scale-90 disabled:opacity-30"
    >
      🙈
    </button>
    <button
      type="button"
      onclick={() => button('match')}
      disabled={!current}
      aria-label={$t('swipe.match')}
      class="flex h-16 w-16 items-center justify-center rounded-full border-2 border-[var(--color-match)] text-2xl text-[var(--color-match)] transition-all hover:bg-[var(--color-match)]/15 active:scale-90 disabled:opacity-30"
    >
      ♥
    </button>
  </div>
</div>
