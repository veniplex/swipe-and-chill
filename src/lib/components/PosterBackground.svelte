<script lang="ts">
  import { onMount } from 'svelte';
  import { trendingPosters, preloadPosters, getPosters, dailySeed } from '$lib/stores/posters';

  // A dense, randomly-scattered wall of current TMDB posters behind every page.
  // Posters keep their 2:3 aspect ratio and are placed on a *jittered* grid
  // (not a rigid raster) so they cover the viewport organically, like a collage.
  // The arrangement is reseeded once per calendar day (stable within the day).
  let posters = $state<string[]>(getPosters());
  let tiles = $state<{ src: string; left: number; top: number; w: number; rot: number; z: number }[]>([]);

  // Today's seed mixes into every PRNG draw so the wall changes daily but is
  // identical across reloads on the same day.
  const seed = dailySeed();

  // Deterministic PRNG so a given (seed,index) is stable across recomputes.
  function rand(n: number) {
    const x = Math.sin((n + seed * 0.6180339887) * 12.9898) * 43758.5453;
    return x - Math.floor(x);
  }

  // Seeded Fisher–Yates shuffle of [0..n) — the daily "deck" order.
  function shuffledIndices(n: number): number[] {
    const a = Array.from({ length: n }, (_, i) => i);
    for (let i = n - 1; i > 0; i--) {
      const j = Math.floor(rand(i * 2.7 + 11) * (i + 1));
      [a[i], a[j]] = [a[j], a[i]];
    }
    return a;
  }

  function build() {
    if (typeof window === 'undefined' || posters.length === 0) return;
    const vw = window.innerWidth;
    const vh = window.innerHeight;
    const base = Math.max(86, Math.min(140, vw / 9)); // poster width in px (bigger)
    const colStep = base * 1.12; // more horizontal breathing room
    const rowStep = base * 1.5 * 1.02; // ~poster height + gap
    const cols = Math.ceil(vw / colStep) + 1 + 1; // +1 for the leading r=-1/c=-1 ring
    const rows = Math.ceil(vh / rowStep) + 1 + 1;

    // Draw posters from a daily-shuffled deck so each title is used evenly and
    // repeats are naturally spaced. A neighbour check then guarantees the same
    // poster never lands directly left-of or above another copy.
    const deck = shuffledIndices(posters.length);
    let deckPos = 0;
    const nextPoster = (avoid: Set<number>): number => {
      // Try up to a full deck length to find a non-conflicting poster.
      for (let tries = 0; tries < posters.length; tries++) {
        const idx = deck[deckPos % posters.length];
        deckPos++;
        if (!avoid.has(idx)) return idx;
      }
      const idx = deck[deckPos % posters.length];
      deckPos++;
      return idx;
    };

    // Track the poster index placed in each grid cell to check left/top neighbours.
    const grid: number[][] = [];
    const out: typeof tiles = [];
    let i = 0;
    let row = 0;
    for (let r = -1; r < rows - 1; r++, row++) {
      grid[row] = [];
      let col = 0;
      for (let c = -1; c < cols - 1; c++, col++) {
        const avoid = new Set<number>();
        if (col > 0) avoid.add(grid[row][col - 1]);
        if (row > 0 && grid[row - 1][col] !== undefined) avoid.add(grid[row - 1][col]);
        const idx = nextPoster(avoid);
        grid[row][col] = idx;

        const s = i * 7 + 3;
        const w = base * (0.88 + rand(s) * 0.32);
        const left = c * colStep + (rand(s + 1) - 0.5) * base * 0.4;
        const top = r * rowStep + (rand(s + 2) - 0.5) * base * 0.45;
        const rot = (rand(s + 3) - 0.5) * 12;
        out.push({
          src: posters[idx],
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
