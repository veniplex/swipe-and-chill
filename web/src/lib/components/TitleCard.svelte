<script lang="ts">
  import { Star } from '@lucide/svelte';
  import { t } from '#lib/i18n/index.ts';
  import type { ResultCard } from '#lib/types.ts';
  import Poster from './Poster.svelte';

  interface Props {
    card: ResultCard;
    showScore?: boolean;
  }
  let { card, showScore = true }: Props = $props();
</script>

<div class="relative size-full overflow-hidden rounded-card bg-raised">
  <Poster src={card.posterUrl} class="size-full" />
  <div class="absolute inset-0 bg-linear-to-t from-black from-8% via-black/80 via-32% to-transparent to-62%"></div>
  {#if showScore}
    <p class="absolute top-3.5 right-3.5 rounded-full bg-black/75 px-3 py-1.5 text-sm font-bold text-like tabular-nums">
      {t('card.score', { n: card.matchScore })}
    </p>
  {/if}
  <div class="absolute inset-x-0 bottom-0 p-5 text-left">
    <h2 class="text-[1.65rem] leading-tight font-extrabold">{card.title}</h2>
    <p class="mt-1.5 flex flex-wrap items-center gap-x-3 gap-y-1 text-sm font-medium text-ink/85">
      <span>{t(card.mediaType === 'movie' ? 'card.movie' : 'card.tv')}</span>
      {#if card.year}<span>{card.year}</span>{/if}
      <span class="flex items-center gap-1">
        <Star size={14} fill="currentColor" aria-hidden="true" />{card.rating.toFixed(1)}
      </span>
      <span class="text-burn">{card.genres.join(', ')}</span>
    </p>
    <p class="mt-2 line-clamp-2 text-sm leading-relaxed text-ink/80">{card.overview}</p>
  </div>
</div>
