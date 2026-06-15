<script lang="ts">
  import { onMount } from 'svelte';
  import { trendingPosters, preloadPosters, getPosters } from '$lib/stores/posters';

  // A dense, randomly-scattered wall of current TMDB posters behind every page.
  // Posters keep their 2:3 aspect ratio and are placed on a *jittered* grid
  // (not a rigid raster) so they cover the viewport organically, like a collage.
  let posters = $state<string[]>(getPosters());
  let tiles = $state<{ src: string; left: number; top: number; w: number; rot: number; z: number }[]>([]);

  // Deterministic-ish PRNG so a given index is stable across recomputes.
  function rand(seed: number) {
    const x = Math.sin(seed * 12.9898) * 43758.5453;
    return x - Math.floor(x);
  }

  function build() {
    if (typeof window === 'undefined' || posters.length === 0) return;
    const vw = window.innerWidth;
    const vh = window.innerHeight;
    const base = Math.max(86, Math.min(140, vw / 9)); // poster width in px (bigger)
    const colStep = base * 1.12; // more horizontal breathing room
    const rowStep = base * 1.5 * 1.02; // ~poster height + gap
    const cols = Math.ceil(vw / colStep) + 1;
    const rows = Math.ceil(vh / rowStep) + 1;
    const out: typeof tiles = [];
    let i = 0;
    for (let r = -1; r < rows; r++) {
      for (let c = -1; c < cols; c++) {
        const s = i * 7 + 3;
        const w = base * (0.88 + rand(s) * 0.32);
        const left = c * colStep + (rand(s + 1) - 0.5) * base * 0.4;
        const top = r * rowStep + (rand(s + 2) - 0.5) * base * 0.45;
        const rot = (rand(s + 3) - 0.5) * 12;
        out.push({
          src: posters[Math.floor(rand(s + 5) * posters.length) % posters.length],
          left,
          top,
          w,
          rot,
          z: Math.floor(rand(s + 4) * 10)
        });
        i++;
      }
    }
    tiles = out;
  }

  onMount(() => {
    if (posters.length === 0) preloadPosters();
    const unsub = trendingPosters.subscribe((p) => {
      if (p.length) {
        posters = p;
        build();
      }
    });
    build();
    let t: ReturnType<typeof setTimeout>;
    const onResize = () => {
      clearTimeout(t);
      t = setTimeout(build, 200);
    };
    window.addEventListener('resize', onResize);
    return () => {
      window.removeEventListener('resize', onResize);
      unsub();
    };
  });
</script>

<div class="pointer-events-none fixed inset-0 -z-10 overflow-hidden" aria-hidden="true">
  <div class="wall">
    {#each tiles as tile (tile.left + ':' + tile.top)}
      <img
        src={tile.src}
        alt=""
        loading="lazy"
        decoding="async"
        style="left:{tile.left}px; top:{tile.top}px; width:{tile.w}px; transform: rotate({tile.rot}deg); z-index:{tile.z};"
      />
    {/each}
  </div>
  <!-- Darken + vignette so foreground stays readable, posters still visible. -->
  <div class="absolute inset-0 bg-[var(--color-bg)]/60"></div>
  <div
    class="absolute inset-0"
    style="background: radial-gradient(130% 100% at 50% 40%, transparent 0%, color-mix(in oklab, var(--color-bg) 88%, transparent) 96%);"
  ></div>
</div>

<style>
  .wall {
    position: absolute;
    inset: 0;
    opacity: 0.5;
    filter: saturate(108%);
  }
  .wall img {
    position: absolute;
    aspect-ratio: 2 / 3;
    object-fit: cover;
    border-radius: 6px;
    box-shadow: 0 6px 16px -6px rgba(0, 0, 0, 0.7);
  }
</style>
