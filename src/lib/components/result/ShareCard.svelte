<script lang="ts">
  import type { ResultCard } from '$lib/types';
  interface Props {
    card: ResultCard;
  }
  let { card }: Props = $props();
</script>

<div
  class="relative aspect-[4/5] w-full overflow-hidden rounded-3xl border border-white/10"
  style="background-image: linear-gradient(to top, rgba(0,0,0,.95), rgba(0,0,0,.2)), url({card.backdropUrl ||
    card.posterUrl})"
>
  <div class="absolute inset-0 bg-cover bg-center" style="background-image: none"></div>
  <div class="absolute inset-x-0 bottom-0 p-6">
    <p class="text-xs font-semibold uppercase tracking-[0.2em] text-[var(--color-brand-2)]">
      Tonight's Match
    </p>
    <h3 class="mt-1 text-3xl font-black leading-none">{card.title}</h3>
    <div class="mt-3 inline-flex items-center gap-2 rounded-full bg-white/15 px-3 py-1.5 backdrop-blur">
      <span class="text-lg font-black text-[var(--color-match)]">{card.matchScore}%</span>
      <span class="text-sm font-medium">Swipe&Chill Match</span>
    </div>
  </div>
</div>
