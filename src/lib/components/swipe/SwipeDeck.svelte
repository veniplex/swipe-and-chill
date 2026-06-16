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
    onundo?: (card: ResultCard, d: Decision) => void;
    onempty?: () => void;
  }
  let { cards, showScore = true, ondecision, onundo, onempty }: Props = $props();

  let index = $state(0);
  let topCard = $state<ReturnType<typeof SwipeCard> | null>(null);
  let detail = $state<ResultCard | null>(null);

  // Undo state: track last decision for up to UNDO_TTL ms.
  const UNDO_TTL = 3000;
  let lastDecision = $state<{ card: ResultCard; d: Decision } | null>(null);
  let undoTimer: ReturnType<typeof setTimeout> | null = null;

  let current = $derived(cards[index] ?? null);
  let next = $derived(cards[index + 1] ?? null);

  $effect(() => {
    for (let k = index; k < index + 3 && k < cards.length; k++) {
      prefetchDetail(cards[k]);
    }
  });

  function handle(d: Decision) {
    const card = cards[index];
    if (!card) return;
    ondecision?.(card, d);

    // Arm the undo window.
    if (undoTimer) clearTimeout(undoTimer);
    lastDecision = { card, d };
    undoTimer = setTimeout(() => { lastDecision = null; }, UNDO_TTL);

    index += 1;
    if (index >= cards.length) onempty?.();
  }

  function undo() {
    if (!lastDecision || index <= 0) return;
    if (undoTimer) { clearTimeout(undoTimer); undoTimer = null; }
    const { card, d } = lastDecision;
    lastDecision = null;
    index -= 1;
    onundo?.(card, d);
  }

  function button(d: Decision) {
    topCard?.fling(d);
  }

  // Keyboard: ←/→ skip/match, ↑ hide, Cmd/Ctrl+Z undo.
  function onKey(e: KeyboardEvent) {
    if (detail) return;
    if ((e.metaKey || e.ctrlKey) && e.key === 'z') {
      e.preventDefault();
      undo();
      return;
    }
    if (!current) return;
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
        class="flex h-full flex-col items-center justify-center gap-4 rounded-[var(--radius-card)] border border-dashed border-[var(--color-border)] p-6 text-center"
      >
        <p class="text-[var(--color-muted)]">{$t('swipe.empty')}</p>
        {#if onempty}
          <button
            type="button"
            onclick={onempty}
            class="rounded-full border border-[var(--color-border)] bg-white/[0.03] px-5 py-2 text-sm font-semibold text-[var(--color-text)] transition-[background-color,border-color] duration-150 ease-out hover:border-white/20 hover:bg-white/[0.06]"
          >
            {$t('swipe.results')} →
          </button>
        {/if}
      </div>
    {/if}
  </div>

  <!-- Action buttons: Skip · Hide · Match -->
  <div class="mt-6 flex w-full max-w-[min(92vw,26rem)] items-start justify-between px-2">
    <div class="flex flex-col items-center gap-1.5">
      <button
        type="button"
        onclick={() => button('skip')}
        disabled={!current}
        aria-label={$t('swipe.skip')}
        class="flex h-16 w-16 items-center justify-center rounded-full border-2 border-[var(--color-skip)] bg-[var(--color-skip)]/15 text-[var(--color-skip)] transition-[background-color] duration-150 ease-out hover:bg-[var(--color-skip)]/25 active:scale-[0.95] disabled:opacity-30"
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
        class="flex h-16 w-16 items-center justify-center rounded-full border-2 border-[var(--color-hide)] bg-[var(--color-hide)]/15 text-[var(--color-hide)] transition-[background-color] duration-150 ease-out hover:bg-[var(--color-hide)]/25 active:scale-[0.95] disabled:opacity-30"
      >
        <!-- Eye-slash: "don't show me this" -->
        <svg width="26" height="26" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round">
          <path d="M17.94 17.94A10.07 10.07 0 0 1 12 20c-7 0-11-8-11-8a18.45 18.45 0 0 1 5.06-5.94" />
          <path d="M9.9 4.24A9.12 9.12 0 0 1 12 4c7 0 11 8 11 8a18.5 18.5 0 0 1-2.16 3.19" />
          <line x1="1" y1="1" x2="23" y2="23" />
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
        class="flex h-16 w-16 items-center justify-center rounded-full border-2 border-[var(--color-match)] bg-[var(--color-match)]/15 text-[var(--color-match)] transition-[background-color] duration-150 ease-out hover:bg-[var(--color-match)]/25 active:scale-[0.95] disabled:opacity-30"
      >
        <svg width="26" height="26" viewBox="0 0 24 24" fill="currentColor">
          <path d="M12 21s-6.7-4.35-9.33-8.07C.9 10.2 1.5 6.9 4.2 5.6c1.9-.9 4.1-.2 5.3 1.4L12 9.9l2.5-2.9c1.2-1.6 3.4-2.3 5.3-1.4 2.7 1.3 3.3 4.6 1.53 7.33C18.7 16.65 12 21 12 21Z" />
        </svg>
      </button>
      <span class="text-xs font-semibold text-[var(--color-match)]">{$t('swipe.match')}</span>
    </div>
  </div>

  <!-- Undo pill — appears below the action row after each decision, auto-dismisses after 3s -->
  <div class="undo-row mt-3 flex justify-center">
    <button
      type="button"
      onclick={undo}
      aria-label={$t('swipe.undo')}
      class="undo-pill"
      class:undo-visible={!!lastDecision}
      tabindex={lastDecision ? 0 : -1}
    >
      <span aria-hidden="true">↩</span>
      {$t('swipe.undo')}
    </button>
  </div>

  <!-- Keyboard shortcut legend — pointer:fine devices only -->
  {#if current}
    <p class="kbd-legend mt-1 text-[11px] text-[var(--color-faint)]" aria-hidden="true">
      <kbd>←</kbd> {$t('swipe.skip')} · <kbd>→</kbd> {$t('swipe.match')} · <kbd>↑</kbd> {$t('swipe.hide')} · <kbd>⌘Z</kbd> {$t('swipe.undo')}
    </p>
  {/if}
</div>

{#if detail}
  <DetailSheet item={detail} {showScore} onclose={() => (detail = null)} />
{/if}

<style>
  /* ── Undo pill ── */
  .undo-row {
    height: 2.75rem; /* Reserve space so layout doesn't shift on appear */
  }
  .undo-pill {
    display: flex;
    align-items: center;
    gap: 0.375rem;
    border-radius: 9999px;
    border: 1px solid var(--color-border);
    background: rgba(255, 255, 255, 0.03);
    padding: 0 0.875rem;
    font-size: 0.75rem;
    font-weight: 600;
    color: var(--color-muted);
    white-space: nowrap;
    height: 2.75rem; /* 44px minimum touch target */
    opacity: 0;
    pointer-events: none;
    transform: translateY(4px);
    transition:
      opacity 220ms cubic-bezier(0.23, 1, 0.32, 1),
      transform 220ms cubic-bezier(0.23, 1, 0.32, 1),
      background-color 150ms ease-out,
      border-color 150ms ease-out,
      color 150ms ease-out;
  }
  .undo-pill.undo-visible {
    opacity: 1;
    pointer-events: auto;
    transform: translateY(0);
  }
  .undo-pill:hover {
    background: rgba(255, 255, 255, 0.07);
    border-color: rgba(255, 255, 255, 0.2);
    color: var(--color-text);
  }
  .undo-pill:active {
    transform: scale(0.97);
  }

  /* ── Keyboard legend (pointer:fine only) ── */
  .kbd-legend {
    display: none;
  }
  @media (pointer: fine) {
    .kbd-legend {
      display: block;
    }
  }
  kbd {
    font-family: inherit;
    font-size: inherit;
    background: rgba(255, 255, 255, 0.07);
    border: 1px solid rgba(255, 255, 255, 0.12);
    border-radius: 4px;
    padding: 0 4px;
  }

  @media (prefers-reduced-motion: reduce) {
    .undo-pill {
      transition: opacity 0ms, transform 0ms;
    }
  }
</style>
