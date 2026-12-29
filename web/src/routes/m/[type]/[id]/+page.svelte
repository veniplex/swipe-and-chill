<script lang="ts">
  import { PUBLIC_SITE_URL } from '$app/env/public';
  import { t } from '#lib/i18n/index.ts';
  import Button from '#lib/components/Button.svelte';
  import Poster from '#lib/components/Poster.svelte';

  let { data } = $props();
  const heading = $derived(data.score ? `${data.title} · ${t('card.score', { n: data.score })}` : data.title);
  const image = $derived(data.backdropUrl ?? data.posterUrl);
</script>

<svelte:head>
  <title>{heading}</title>
  <meta name="description" content={data.overview} />
  <meta property="og:type" content="website" />
  <meta property="og:site_name" content="Swipe&Chill" />
  <meta property="og:title" content={heading} />
  <meta property="og:description" content={data.overview} />
  <meta property="og:url" content="{PUBLIC_SITE_URL}{data.path}" />
  {#if image}<meta property="og:image" content={image} />{/if}
  <meta name="twitter:card" content="summary_large_image" />
</svelte:head>

<section class="stage items-center justify-center text-center">
  <p class="mb-5 font-semibold text-burn">{t('share.subtitle')}</p>
  <Poster src={data.posterUrl} alt={data.title} class="aspect-2/3 w-56 rounded-card" />
  <h1 class="mt-6 text-3xl font-extrabold">{data.title}</h1>
  <p class="mt-2 text-muted">
    {[data.year, `★ ${data.rating.toFixed(1)}`, data.score && t('card.score', { n: data.score })].filter(Boolean).join(' · ')}
  </p>
  <p class="mt-4 max-w-md text-ink/85">{data.overview}</p>
  <div class="mt-8 flex flex-wrap justify-center gap-3">
    <Button href="/">{t('share.cta')}</Button>
    <Button variant="surface" href={data.tmdbUrl} target="_blank" rel="noopener">{t('detail.tmdb')}</Button>
  </div>
</section>
