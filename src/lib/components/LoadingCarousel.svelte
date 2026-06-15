<script lang="ts">
  import { onMount } from 'svelte';
  import { t } from '$lib/i18n';
  import { trendingPosters, preloadPosters, getPosters } from '$lib/stores/posters';

  // Use the globally preloaded posters immediately; trigger a load if empty.
  let posters = $state<string[]>(getPosters());

  onMount(() => {
    if (posters.length === 0) preloadPosters();
    const unsub = trendingPosters.subscribe((p) => {
      if (p.length) posters = p.slice(0, 12);
    });
    return unsub;
  });

  // Fan posters across a 3D ring; pure-CSS rotation guarantees motion.
  let count = $derived(Math.max(posters.length, 1));
</script>

<div class="flex min-h-[calc(100dvh-7rem)] flex-col items-center justify-center overflow-hidden">
  <div class="scene" aria-hidden="true">
    <div class="ring" style="--n: {count}">
      {#each posters as src, i (src)}
        <div class="card" style="--i: {i}">
          <img {src} alt="" />
        </div>
      {/each}
      {#if posters.length === 0}
        {#each Array(6) as _, i}
          <div class="card" style="--i: {i}">
            <div class="h-full w-full animate-pulse bg-white/10"></div>
          </div>
        {/each}
      {/if}
    </div>
  </div>

  <p class="mt-10 animate-pulse text-lg font-semibold text-[var(--color-muted)]">
    {$t('loading.title')}
  </p>
</div>

<style>
  .scene {
    width: 240px;
    height: 320px;
    perspective: 1100px;
  }
  .ring {
    position: relative;
    width: 100%;
    height: 100%;
    transform-style: preserve-3d;
    animation: spin 14s linear infinite;
  }
  .card {
    position: absolute;
    inset: 0;
    width: 150px;
    height: 225px;
    left: 50%;
    top: 50%;
    margin-left: -75px;
    margin-top: -112px;
    border-radius: 16px;
    overflow: hidden;
    box-shadow: 0 24px 60px -12px rgba(0, 0, 0, 0.8);
    /* Distribute each card around the ring and push it outward. */
    transform: rotateY(calc(var(--i) * (360deg / var(--n)))) translateZ(300px);
    backface-visibility: hidden;
  }
  .card img {
    width: 100%;
    height: 100%;
    object-fit: cover;
  }
  @keyframes spin {
    from {
      transform: rotateY(0deg);
    }
    to {
      transform: rotateY(360deg);
    }
  }
  @media (prefers-reduced-motion: reduce) {
    .ring {
      animation: none;
    }
  }
</style>
