<script lang="ts">
  import { t, locale } from '$lib/i18n';
  import type { ResultCard } from '$lib/types';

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
  let start = { x: 0, y: 0 };
  let pointerId: number | null = null;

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
    if (!interactive || leaving) return;
    dragging = true;
    pointerId = e.pointerId;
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
  <div class="relative h-full w-full overflow-hidden rounded-[var(--radius-card)]">
    {#if card.posterUrl}
      <img
        src={card.posterUrl}
        alt={card.title}
        class="h-full w-full object-cover"
        draggable="false"
        loading="eager"
      />
    {:else}
      <div class="flex h-full w-full items-center justify-center bg-[var(--color-surface-2)] text-5xl">🎬</div>
    {/if}

    <div class="absolute inset-0 bg-gradient-to-t from-black via-black/40 to-transparent"></div>

    <!-- Match score -->
    <div
      class="absolute right-3 top-3 rounded-full bg-black/60 px-3 py-1.5 text-sm font-bold backdrop-blur"
    >
      <span class="text-[var(--color-match)]">{card.matchScore}%</span> Match
    </div>

    <!-- Intent labels -->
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

    <!-- Info -->
    <div class="absolute inset-x-0 bottom-0 p-5">
      <div class="mb-1 flex items-center gap-2 text-xs font-medium text-[var(--color-muted)]">
        <span class="rounded bg-white/15 px-1.5 py-0.5 uppercase">
          {card.mediaType === 'movie' ? $t('pref.media.movie') : $t('pref.media.tv')}
        </span>
        {#if card.year}<span>{card.year}</span>{/if}
        <span>★ {card.rating.toFixed(1)}</span>
      </div>
      <h2 class="text-2xl font-extrabold leading-tight">{card.title}</h2>
      {#if card.genres.length}
        <p class="mt-1 text-sm text-[var(--color-brand-2)]">{card.genres.join(' · ')}</p>
      {/if}
      <p class="mt-2 line-clamp-3 text-sm text-[var(--color-muted)]">{card.overview}</p>
    </div>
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
