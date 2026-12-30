<script lang="ts">
  import { ExternalLink, Play, Star, Tv } from '@lucide/svelte';
  import { api } from '#lib/client/api.ts';
  import { getLocale, t } from '#lib/i18n/index.ts';
  import type { TitleRef } from '#lib/types.ts';
  import Button from './Button.svelte';
  import Dialog from './Dialog.svelte';
  import Poster from './Poster.svelte';

  interface Props {
    title: TitleRef & { title: string; posterUrl: string | null };
    score?: number | null;
    onclose: () => void;
  }
  let { title, score = null, onclose }: Props = $props();
  const detail = $derived(api.detail(title, getLocale()));
</script>

<Dialog label={title.title} {onclose}>
  {#await detail}
    <Poster src={title.posterUrl} class="aspect-video w-full" />
    <div class="space-y-3 p-6" aria-busy="true">
      <h2 class="text-2xl font-extrabold">{title.title}</h2>
      {#each { length: 3 }, i (i)}<div class="h-3 animate-pulse rounded bg-raised"></div>{/each}
    </div>
  {:then d}
    <Poster src={d.backdropUrl ?? d.posterUrl} class="aspect-video w-full" />
    <div class="p-6">
      <h2 class="text-2xl leading-tight font-extrabold">{d.title}</h2>
      <p class="mt-2 flex flex-wrap items-center gap-x-3 gap-y-1 text-sm font-medium text-muted">
        {#if score != null}<span class="font-bold text-like">{t('card.score', { n: score })}</span>{/if}
        <span>{t(d.mediaType === 'movie' ? 'card.movie' : 'card.tv')}</span>
        {#if d.year}<span>{d.year}</span>{/if}
        {#if d.runtime}<span>{t('card.minutes', { n: d.runtime })}</span>{/if}
        <span class="flex items-center gap-1" aria-label={t('card.rating', { n: d.rating })}>
          <Star size={14} fill="currentColor" aria-hidden="true" />{d.rating.toFixed(1)}
        </span>
      </p>
      <p class="mt-1 text-sm font-medium text-burn">{d.genres.join(', ')}</p>
      {#if d.overview}<p class="mt-4 leading-relaxed">{d.overview}</p>{/if}

      {#if d.providers.length}
        <h3 class="mt-6 mb-2.5 text-sm font-medium text-muted">{t('detail.providers')}</h3>
        <ul class="flex flex-wrap gap-2.5">
          {#each d.providers as provider (provider.id)}
            <li class="flex items-center gap-2.5 rounded-xl bg-raised p-1.5 pr-3.5 text-sm font-medium">
              {#if provider.logo}
                <img src={provider.logo} alt="" class="size-9 rounded-lg" />
              {:else}
                <span class="grid size-9 place-items-center rounded-lg bg-line font-bold" aria-hidden="true">{provider.name[0]}</span>
              {/if}
              {provider.name}
            </li>
          {/each}
        </ul>
      {/if}

      <div class="mt-7 grid gap-3 sm:grid-cols-2">
        {#if d.watchUrl}
          <Button href={d.watchUrl} target="_blank" rel="noopener"><Tv size={19} aria-hidden="true" />{t('detail.watch')}</Button>
        {/if}
        {#if d.trailerUrl}
          <Button variant="surface" href={d.trailerUrl} target="_blank" rel="noopener">
            <Play size={19} aria-hidden="true" />{t('detail.trailer')}
          </Button>
        {/if}
        <Button variant="surface" href={d.tmdbUrl} target="_blank" rel="noopener">
          <ExternalLink size={18} aria-hidden="true" />{t('detail.tmdb')}
        </Button>
      </div>
    </div>
  {:catch}
    <Poster src={title.posterUrl} class="aspect-video w-full" />
    <div class="p-6">
      <h2 class="text-2xl font-extrabold">{title.title}</h2>
      <p class="mt-2 text-muted">{t('detail.error')}</p>
    </div>
  {/await}
</Dialog>
