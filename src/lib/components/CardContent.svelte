<script lang="ts">
  import { t } from '$lib/i18n';
  import type { ResultCard } from '$lib/types';

  interface Props {
    card: ResultCard;
    expanded?: boolean;
    showScore?: boolean;
  }
  let { card, expanded = false, showScore = true }: Props = $props();
</script>

<div class="relative h-full w-full overflow-hidden rounded-[var(--radius-card)] bg-[var(--color-surface-2)]">
  {#if card.posterUrl}
    <img
      src={card.posterUrl}
      alt={card.title}
      class="h-full w-full object-cover"
      draggable="false"
      loading="eager"
    />
  {:else}
    <div class="flex h-full w-full items-center justify-center text-6xl">🎬</div>
  {/if}

  <div class="absolute inset-0 bg-gradient-to-t from-black via-black/55 to-transparent"></div>

  {#if showScore}
    <div class="absolute right-3 top-3 rounded-full bg-black/60 px-3 py-1.5 text-sm font-bold backdrop-blur">
      <span class="text-[var(--color-match)]">{card.matchScore}%</span> Match
    </div>
  {/if}

  <div class="absolute inset-x-0 bottom-0 max-h-[85%] overflow-y-auto p-5 no-scrollbar">
    <div class="mb-1 flex flex-wrap items-center gap-2 text-xs font-medium text-[var(--color-muted)]">
      <span class="rounded bg-white/15 px-1.5 py-0.5 uppercase">
        {card.mediaType === 'movie' ? $t('pref.media.movie') : $t('pref.media.tv')}
      </span>
      {#if card.year}<span>{card.year}</span>{/if}
      <span>★ {card.rating.toFixed(1)}</span>
    </div>

    <h2 class="text-2xl font-extrabold leading-tight">{card.title}</h2>

    {#if card.genres.length}
      <p class="mt-1 text-sm text-[var(--color-brand-2)]">{card.genres.join(' · ')}</p>
    {/if}

    <p class="mt-2 text-sm text-[var(--color-muted)] {expanded ? '' : 'line-clamp-3'}">
      {card.overview}
    </p>

    {#if expanded}
      <a
        href={card.tmdbUrl}
        target="_blank"
        rel="noopener noreferrer"
        onclick={(e) => e.stopPropagation()}
        class="mt-4 inline-flex items-center gap-2 rounded-full bg-white px-4 py-2 text-sm font-semibold text-gray-900 transition-transform active:scale-95"
      >
        {$t('card.tmdb')} ↗
      </a>
    {/if}
  </div>
</div>
