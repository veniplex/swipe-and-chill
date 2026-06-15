<script lang="ts">
  import { t } from '$lib/i18n';
  import { config } from '$lib/config';
  import Button from '$lib/components/ui/Button.svelte';

  let { data } = $props();

  let shareUrl = $derived(`${config.siteUrl}/m/${data.type}/${data.id}${data.score ? `?s=${data.score}` : ''}`);
  let ogImage = $derived(data.backdropUrl || data.posterUrl || `${config.siteUrl}/favicon.svg`);
  let ogTitle = $derived(
    data.score ? `${data.title} — ${data.score}% Swipe&Chill Match` : `${data.title} · Swipe&Chill`
  );
  let ogDesc = $derived(data.overview || 'Find a film or series everyone agrees on.');
</script>

<svelte:head>
  <title>{ogTitle}</title>
  <meta name="description" content={ogDesc} />
  <meta property="og:type" content="website" />
  <meta property="og:site_name" content="Swipe&Chill" />
  <meta property="og:title" content={ogTitle} />
  <meta property="og:description" content={ogDesc} />
  <meta property="og:image" content={ogImage} />
  <meta property="og:url" content={shareUrl} />
  <meta name="twitter:card" content="summary_large_image" />
  <meta name="twitter:title" content={ogTitle} />
  <meta name="twitter:description" content={ogDesc} />
  <meta name="twitter:image" content={ogImage} />
</svelte:head>

<section class="mx-auto flex min-h-[calc(100dvh-4rem)] max-w-md flex-col justify-center py-8">
  <p class="mb-3 text-center text-sm font-semibold uppercase tracking-[0.2em] text-[var(--color-brand-2)]">
    {$t('share.subtitle')}
  </p>

  <div class="relative mx-auto aspect-[2/3] w-full max-w-xs overflow-hidden rounded-[var(--radius-card)] border border-[var(--color-border)]">
    {#if data.posterUrl}
      <img src={data.posterUrl} alt={data.title} class="h-full w-full object-cover" />
    {:else}
      <div class="flex h-full items-center justify-center bg-[var(--color-surface-2)] text-6xl">🎬</div>
    {/if}
    <div class="absolute inset-0 bg-gradient-to-t from-black via-black/30 to-transparent"></div>
    {#if data.score}
      <div class="absolute left-3 top-3 rounded-full bg-black/70 px-3 py-1.5 text-sm font-bold backdrop-blur">
        <span class="text-[var(--color-match)]">{data.score}%</span> Match
      </div>
    {/if}
    <div class="absolute inset-x-0 bottom-0 p-5">
      <h1 class="text-2xl font-black leading-tight">{data.title}</h1>
      {#if data.year}<p class="text-sm text-[var(--color-muted)]">{data.year} · ★ {data.rating.toFixed(1)}</p>{/if}
    </div>
  </div>

  {#if data.overview}
    <p class="mx-auto mt-4 max-w-sm text-center text-sm text-[var(--color-muted)]">{data.overview}</p>
  {/if}

  <div class="mx-auto mt-7 w-full max-w-xs space-y-3">
    <Button full size="lg" href="/">{$t('share.cta')} →</Button>
    <Button full variant="ghost" href={data.tmdbUrl}>{$t('card.tmdb')} ↗</Button>
  </div>
</section>
