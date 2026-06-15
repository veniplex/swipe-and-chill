<script lang="ts">
  import { onMount } from 'svelte';
  import { t } from '$lib/i18n';
  import { trendingPosters, preloadPosters, getPosters } from '$lib/stores/posters';

  let posters = $state<string[]>(getPosters());

  onMount(() => {
    if (posters.length === 0) preloadPosters();
    const unsub = trendingPosters.subscribe((p) => {
      if (p.length) posters = p.slice(0, 10);
    });
    return unsub;
  });

  // Duplicate the list so the marquee loops seamlessly.
  let strip = $derived([...posters, ...posters]);
</script>

<div class="flex h-full flex-col items-center justify-center overflow-hidden">
  <div class="marquee" aria-hidden="true">
    <div class="track">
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

  <p class="mt-10 animate-pulse text-lg font-semibold text-[var(--color-muted)]">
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
    animation: marquee 26s linear infinite;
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
  @keyframes marquee {
    from {
      transform: translateX(0);
    }
    to {
      transform: translateX(-50%);
    }
  }
  @media (prefers-reduced-motion: reduce) {
    .track {
      animation: none;
    }
  }
</style>
