<script lang="ts">
  import { onMount, onDestroy } from 'svelte';
  import { t, locale } from '$lib/i18n';

  let posters = $state<string[]>([]);
  let angle = $state(0);
  let raf = 0;
  let last = 0;

  onMount(async () => {
    try {
      const res = await fetch(`/api/tmdb/trending?lang=${$locale}`);
      const data = await res.json();
      posters = data.posters ?? [];
    } catch {
      posters = [];
    }
    const reduce = window.matchMedia('(prefers-reduced-motion: reduce)').matches;
    if (!reduce) {
      const tick = (now: number) => {
        if (last) angle += (now - last) * 0.012;
        last = now;
        raf = requestAnimationFrame(tick);
      };
      raf = requestAnimationFrame(tick);
    }
  });

  onDestroy(() => cancelAnimationFrame(raf));

  // Position each poster on a 3D coverflow ring.
  function transform(i: number, total: number): string {
    const step = 360 / Math.max(total, 1);
    const a = ((i * step + angle) % 360) * (Math.PI / 180);
    const radius = 220;
    const x = Math.sin(a) * radius;
    const z = Math.cos(a) * radius;
    const scale = 0.55 + ((z + radius) / (2 * radius)) * 0.6;
    return `translate3d(${x}px, 0, ${z}px) scale(${scale})`;
  }
  function depth(i: number, total: number): number {
    const step = 360 / Math.max(total, 1);
    const a = ((i * step + angle) % 360) * (Math.PI / 180);
    return Math.round(Math.cos(a) * 100);
  }
</script>

<div class="flex min-h-[calc(100dvh-2rem)] flex-col items-center justify-center overflow-hidden">
  <div class="stage" aria-hidden="true">
    {#each posters as src, i (src)}
      <div
        class="poster"
        style="transform: {transform(i, posters.length)}; z-index: {depth(i, posters.length) + 100};
          opacity: {0.4 + ((depth(i, posters.length) + 100) / 200) * 0.6}"
      >
        <img {src} alt="" loading="eager" />
      </div>
    {/each}
    {#if posters.length === 0}
      <div class="flex gap-3">
        {#each Array(4) as _}
          <div class="h-44 w-28 animate-pulse rounded-xl bg-white/10"></div>
        {/each}
      </div>
    {/if}
  </div>

  <p class="mt-8 animate-pulse text-lg font-semibold text-[var(--color-muted)]">
    {$t('loading.title')}
  </p>
</div>

<style>
  .stage {
    position: relative;
    width: 100%;
    max-width: 640px;
    height: 320px;
    perspective: 1200px;
    transform-style: preserve-3d;
    display: flex;
    align-items: center;
    justify-content: center;
  }
  .poster {
    position: absolute;
    width: 140px;
    height: 210px;
    border-radius: 14px;
    overflow: hidden;
    box-shadow: 0 20px 50px -10px rgba(0, 0, 0, 0.7);
    will-change: transform, opacity;
    transition: opacity 0.2s linear;
  }
  .poster img {
    width: 100%;
    height: 100%;
    object-fit: cover;
  }
</style>
