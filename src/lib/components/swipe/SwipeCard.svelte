<script lang="ts">
  import { t } from '$lib/i18n';
  import type { ResultCard } from '$lib/types';
  import CardContent from '$lib/components/CardContent.svelte';

  type Decision = 'match' | 'skip' | 'hide';

  interface Props {
    card: ResultCard;
    interactive?: boolean;
    showScore?: boolean;
    ondecision?: (d: Decision) => void;
    onexpand?: () => void;
  }
  let { card, interactive = true, showScore = true, ondecision, onexpand }: Props = $props();

  let x = $state(0);
  let y = $state(0);
  let dragging = $state(false);
  let leaving = $state(false);
  let start = { x: 0, y: 0 };
  let downAt = 0;

  const THRESHOLD = 110;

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
    if (!interactive || leaving) return;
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
    // Quick tap with little movement → open the detail sheet.
    if (moved < 8 && Date.now() - downAt < 250) {
      x = 0;
      y = 0;
      onexpand?.();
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
  <CardContent {card} {showScore} />

  <!-- Centered intent label with a subtle translucent backdrop (readable on any swipe). -->
  <div class="pointer-events-none absolute inset-0 flex items-center justify-center" aria-live="polite">
    {#if intent}
      <div
        class="rounded-2xl border-2 px-6 py-2 text-3xl font-black uppercase tracking-wide backdrop-blur-sm"
        style="
          background: rgba(0, 0, 0, 0.35);
          border-color: {intent === 'match'
          ? 'var(--color-match)'
          : intent === 'skip'
            ? 'var(--color-skip)'
            : 'var(--color-hide)'};
          color: {intent === 'match'
          ? 'var(--color-match)'
          : intent === 'skip'
            ? 'var(--color-skip)'
            : 'var(--color-hide)'};
        "
      >
        {intent === 'match' ? $t('swipe.match') : intent === 'skip' ? $t('swipe.skip') : $t('swipe.hide')}
      </div>
    {/if}
  </div>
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
