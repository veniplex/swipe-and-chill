<script lang="ts">
  import { t } from '$lib/i18n';
  import type { ResultCard } from '$lib/types';
  import CardContent from '$lib/components/CardContent.svelte';

  type Decision = 'match' | 'skip' | 'hide';

  interface Props {
    card: ResultCard;
    interactive?: boolean;
    ondecision?: (d: Decision) => void;
  }
  let { card, interactive = true, ondecision }: Props = $props();

  let x = $state(0);
  let y = $state(0);
  let dragging = $state(false);
  let leaving = $state(false);
  let expanded = $state(false);
  let start = { x: 0, y: 0 };
  let downAt = 0;

  const THRESHOLD = 110;

  // Which action the current drag would trigger.
  let intent = $derived<Decision | null>(
    Math.abs(x) < 60 && y > -60
      ? null
      : y < -90 && Math.abs(x) < Math.abs(y)
        ? 'hide'
        : x > 60
          ? 'match'
          : x < -60
            ? 'skip'
            : null
  );
  let rot = $derived(x / 18);

  function down(e: PointerEvent) {
    if (!interactive || leaving || expanded) return;
    dragging = true;
    downAt = Date.now();
    start = { x: e.clientX - x, y: e.clientY - y };
    (e.target as HTMLElement).setPointerCapture(e.pointerId);
  }
  function move(e: PointerEvent) {
    if (!dragging) return;
    x = e.clientX - start.x;
    y = e.clientY - start.y;
  }
  function up() {
    if (!dragging) return;
    dragging = false;
    const moved = Math.hypot(x, y);
    // Quick tap with little movement → toggle the detail view.
    if (moved < 8 && Date.now() - downAt < 250) {
      expanded = true;
      x = 0;
      y = 0;
      return;
    }
    if (y < -THRESHOLD && Math.abs(y) > Math.abs(x)) fling('hide');
    else if (x > THRESHOLD) fling('match');
    else if (x < -THRESHOLD) fling('skip');
    else {
      x = 0;
      y = 0;
    }
  }

  export function fling(d: Decision) {
    leaving = true;
    if (d === 'match') x = window.innerWidth;
    else if (d === 'skip') x = -window.innerWidth;
    else y = -window.innerHeight;
    setTimeout(() => ondecision?.(d), 260);
  }
</script>

<div
  class="swipe-card touch-none select-none"
  class:dragging
  class:leaving
  style="transform: translate3d({x}px, {y}px, 0) rotate({rot}deg)"
  onpointerdown={down}
  onpointermove={move}
  onpointerup={up}
  onpointercancel={up}
  role="group"
  aria-label={card.title}
>
  <CardContent {card} {expanded} />

  <!-- Intent labels (hidden while reading details) -->
  {#if !expanded}
    <div
      class="pointer-events-none absolute left-4 top-5 rotate-[-12deg] rounded-xl border-4 px-4 py-1 text-2xl font-black uppercase transition-opacity"
      style="border-color: var(--color-match); color: var(--color-match); opacity: {intent === 'match' ? 1 : 0}"
    >
      {$t('swipe.match')}
    </div>
    <div
      class="pointer-events-none absolute right-4 top-5 rotate-[12deg] rounded-xl border-4 px-4 py-1 text-2xl font-black uppercase transition-opacity"
      style="border-color: var(--color-skip); color: var(--color-skip); opacity: {intent === 'skip' ? 1 : 0}"
    >
      {$t('swipe.skip')}
    </div>
    <div
      class="pointer-events-none absolute left-1/2 top-5 -translate-x-1/2 rounded-xl border-4 px-4 py-1 text-2xl font-black uppercase transition-opacity"
      style="border-color: var(--color-hide); color: var(--color-hide); opacity: {intent === 'hide' ? 1 : 0}"
    >
      {$t('swipe.hide')}
    </div>
  {/if}

  {#if expanded}
    <button
      type="button"
      aria-label="Close details"
      onclick={() => (expanded = false)}
      class="absolute right-3 top-3 flex h-9 w-9 items-center justify-center rounded-full bg-black/60 text-lg backdrop-blur active:scale-90"
    >
      ✕
    </button>
  {/if}
</div>

<style>
  .swipe-card {
    position: absolute;
    inset: 0;
    cursor: grab;
  }
  .swipe-card.dragging {
    cursor: grabbing;
  }
  .swipe-card:not(.dragging) {
    transition: transform 0.4s var(--ease-out-soft);
  }
  .swipe-card.leaving {
    transition: transform 0.26s ease-in;
  }
</style>
