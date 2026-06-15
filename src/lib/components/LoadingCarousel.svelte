<script lang="ts">
  import { onMount } from 'svelte';
  import { t } from '$lib/i18n';
  import { trendingPosters, preloadPosters, getPosters } from '$lib/stores/posters';

  let posters = $state<string[]>(getPosters());
  let track = $state<HTMLDivElement | null>(null);

  // Duplicate the list so the strip loops seamlessly.
  let strip = $derived([...posters, ...posters]);

  onMount(() => {
    if (posters.length === 0) preloadPosters();
    const unsub = trendingPosters.subscribe((p) => {
      if (p.length) posters = p.slice(0, 10);
    });

    // Drive the marquee with rAF — robust against the global reduced-motion CSS
    // override and any keyframe-scoping quirks, so it always visibly moves.
    let raf = 0;
    let pos = 0;
    let last = 0;
    const speed = 55; // px per second
    const frame = (now: number) => {
      if (last) {
        pos -= (speed * (now - last)) / 1000;
        const half = track ? track.scrollWidth / 2 : 0;
        if (half && pos <= -half) pos += half;
        if (track) track.style.transform = `translate3d(${pos}px, 0, 0)`;
      }
      last = now;
      raf = requestAnimationFrame(frame);
    };
    raf = requestAnimationFrame(frame);

    return () => {
      cancelAnimationFrame(raf);
      unsub();
    };
  });
</script>

<div class="flex h-full flex-col items-center justify-center overflow-hidden">
  <div class="marquee" aria-hidden="true">
    <div class="track" bind:this={track}>
      {#if posters.length}
        {#each strip as src, i (i)}
          <div class="poster">
            <img {src} alt="" loading="eager" />
          </div>
        {/each}
      {:else}
        {#each Array(8) as _, i (i)}
          <div class="poster"><div class="h-full w-full animate-pulse bg-white/10"></div></div>
        {/each}
      {/if}
    </div>
  </div>

  <p class="mt-10 text-lg font-semibold text-[var(--color-muted)]">
    {$t('loading.title')}
  </p>
</div>

<style>
  .marquee {
    position: relative;
    width: min(92vw, 60rem);
    height: 270px;
    -webkit-mask-image: linear-gradient(90deg, transparent, #000 12%, #000 88%, transparent);
    mask-image: linear-gradient(90deg, transparent, #000 12%, #000 88%, transparent);
  }
  .track {
    display: flex;
    gap: 16px;
    height: 100%;
    width: max-content;
    align-items: center;
    will-change: transform;
  }
  .poster {
    flex: 0 0 auto;
    width: 160px;
    height: 240px;
    border-radius: 16px;
    overflow: hidden;
    background: var(--color-surface-2);
    box-shadow: 0 22px 50px -16px rgba(0, 0, 0, 0.8);
  }
  .poster img {
    width: 100%;
    height: 100%;
    object-fit: cover;
    display: block;
  }
</style>
