<script lang="ts">
  import { onMount } from 'svelte';
  import { t } from '$lib/i18n';
  import { trendingPosters, preloadPosters, getPosters } from '$lib/stores/posters';

  let posters = $state<string[]>(getPosters());
  let track = $state<HTMLDivElement | null>(null);
  let marquee = $state<HTMLDivElement | null>(null);

  let strip = $derived([...posters, ...posters]);

  onMount(() => {
    if (posters.length === 0) preloadPosters();
    const unsub = trendingPosters.subscribe((p) => {
      if (p.length) posters = p.slice(0, 10);
    });

    let raf = 0;
    let pos = 0;
    let last = 0;
    let startTime = 0;
    const fastSpeed = 520;  // px/s at start — fast blur
    const slowSpeed = 14;   // px/s at the end — "found it" crawl
    const decelMs = 2800;   // ms over which the slowdown happens
    const frame = (now: number) => {
      if (last) {
        if (!startTime) startTime = now;
        const progress = Math.min((now - startTime) / decelMs, 1);
        // ease-in-quint: stays fast for most of the run, then drops sharply
        // only at the very end — like a wheel locking onto its result.
        const eased = Math.pow(progress, 5);
        const speed = fastSpeed - (fastSpeed - slowSpeed) * eased;
        pos -= (speed * (now - last)) / 1000;
        const half = track ? track.scrollWidth / 2 : 0;
        if (half && pos <= -half) pos += half;
        if (track) track.style.transform = `translate3d(${pos}px, 0, 0)`;

        // 3D depth: scale each poster based on distance from center
        if (marquee && track) {
          const centerX = marquee.offsetWidth / 2;
          const posterEls = track.querySelectorAll<HTMLElement>('.poster');
          posterEls.forEach((el) => {
            const rect = el.getBoundingClientRect();
            const marRect = marquee!.getBoundingClientRect();
            const elCenterX = rect.left - marRect.left + rect.width / 2;
            const dist = Math.abs(elCenterX - centerX);
            const maxDist = centerX + rect.width;
            const t = Math.min(dist / maxDist, 1);
            const scale = 1 - t * 0.28;
            const ty = t * 12;
            el.style.transform = `scale(${scale}) translateY(${ty}px)`;
            el.style.opacity = String(0.55 + (1 - t) * 0.45);
          });
        }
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
  <div class="marquee" bind:this={marquee} aria-hidden="true">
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
    height: 300px;
    -webkit-mask-image: linear-gradient(90deg, transparent, #000 10%, #000 90%, transparent);
    mask-image: linear-gradient(90deg, transparent, #000 10%, #000 90%, transparent);
  }
  .track {
    display: flex;
    gap: 20px;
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
    transition: none;
    transform-origin: center bottom;
  }
  .poster img {
    width: 100%;
    height: 100%;
    object-fit: cover;
    display: block;
  }
</style>
