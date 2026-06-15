<script lang="ts">
  import { onMount } from 'svelte';
  import { trendingPosters, preloadPosters, getPosters } from '$lib/stores/posters';

  // Subtle, fixed grid of current TMDB posters behind the home content. Uses the
  // already-preloaded trending posters (warm cache), so it costs no extra wait.
  let posters = $state<string[]>(getPosters());

  onMount(() => {
    if (posters.length === 0) preloadPosters();
    return trendingPosters.subscribe((p) => {
      if (p.length) posters = p;
    });
  });

  // Repeat to fill a generous grid without leaving gaps.
  let tiles = $derived(posters.length ? Array.from({ length: 28 }, (_, i) => posters[i % posters.length]) : []);
</script>

<div class="pointer-events-none fixed inset-0 z-0 overflow-hidden" aria-hidden="true">
  {#if tiles.length}
    <div class="poster-grid">
      {#each tiles as src, i (i)}
        <img {src} alt="" loading="lazy" decoding="async" />
      {/each}
    </div>
  {/if}
  <!-- Darken + vignette so foreground stays readable, but posters stay visible. -->
  <div class="absolute inset-0 bg-[var(--color-bg)]/55"></div>
  <div
    class="absolute inset-0"
    style="background: radial-gradient(125% 95% at 50% 35%, transparent 0%, color-mix(in oklab, var(--color-bg) 85%, transparent) 95%);"
  ></div>
</div>

<style>
  .poster-grid {
    position: absolute;
    inset: -6%;
    display: grid;
    grid-template-columns: repeat(auto-fill, minmax(120px, 1fr));
    grid-auto-rows: 1fr;
    gap: 8px;
    opacity: 0.4;
    filter: blur(1px) saturate(115%);
    transform: rotate(-4deg) scale(1.2);
  }
  .poster-grid img {
    width: 100%;
    height: 100%;
    aspect-ratio: 2 / 3;
    object-fit: cover;
    border-radius: 10px;
  }
  @media (min-width: 768px) {
    .poster-grid {
      grid-template-columns: repeat(auto-fill, minmax(150px, 1fr));
    }
  }
</style>
