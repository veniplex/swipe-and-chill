<script lang="ts">
  import { onMount } from 'svelte';
  import { fade } from 'svelte/transition';
  import { cubicOut, cubicIn } from 'svelte/easing';
  import { t } from '$lib/i18n';

  function sheetIn(node: Element) {
    return {
      duration: 260,
      easing: cubicOut,
      css: (t: number) => `transform: translateY(${(1 - t) * 20}px) scale(${0.98 + 0.02 * t}); opacity: ${t};`
    };
  }

  function sheetOut(node: Element) {
    return {
      duration: 160,
      easing: cubicIn,
      css: (t: number) => `transform: translateY(${(1 - t) * 12}px) scale(${0.98 + 0.02 * t}); opacity: ${t};`
    };
  }
  import { fetchDetail, getCachedDetail, type ItemDetail } from '$lib/stores/detailCache';

  interface MinimalItem {
    id: number;
    mediaType: 'movie' | 'tv';
    title: string;
    posterUrl: string | null;
    matchScore?: number;
  }
  interface Props {
    item: MinimalItem;
    showScore?: boolean;
    onclose: () => void;
  }
  let { item, showScore = true, onclose }: Props = $props();

  // Use the prefetched detail immediately when available (instant open).
  let detail = $state<ItemDetail | null>(null);
  let loading = $state(true);

  onMount(async () => {
    const cached = getCachedDetail(item.mediaType, item.id);
    if (cached) {
      detail = cached;
      loading = false;
      return;
    }
    detail = await fetchDetail(item.mediaType, item.id);
    loading = false;
  });

  let runtimeLabel = $derived(detail?.runtime ? `${detail.runtime} min` : null);
</script>

<svelte:window onkeydown={(e) => e.key === 'Escape' && onclose()} />

<div class="fixed inset-0 z-50 flex items-end justify-center sm:items-center">
  <button transition:fade={{ duration: 150 }} class="absolute inset-0 bg-black/80 backdrop-blur-sm" aria-label="Close" onclick={onclose}></button>

  <div
    in:sheetIn out:sheetOut
    class="relative max-h-[92dvh] w-full max-w-lg overflow-y-auto rounded-t-3xl border border-[var(--color-border)] bg-[var(--color-surface)] no-scrollbar sm:rounded-3xl"
    role="dialog"
    aria-modal="true"
    aria-label={item.title}
  >
    <!-- Hero image -->
    <div class="relative aspect-video w-full overflow-hidden">
      {#if item.posterUrl || detail?.backdropUrl}
        <img
          src={detail?.backdropUrl || item.posterUrl}
          alt={item.title}
          class="h-full w-full object-cover"
        />
      {:else}
        <div class="flex h-full w-full items-center justify-center bg-[var(--color-surface-2)] text-5xl">🎬</div>
      {/if}
      <div class="absolute inset-0 bg-gradient-to-t from-[var(--color-surface)] to-transparent"></div>
      <button
        type="button"
        aria-label="Close"
        onclick={onclose}
        class="absolute right-3 top-3 flex h-9 w-9 items-center justify-center rounded-full bg-black/60 text-lg backdrop-blur transition-transform active:scale-90"
      >
        ✕
      </button>
      {#if showScore && item.matchScore != null}
        <div class="absolute left-4 bottom-3 rounded-full bg-black/70 px-3 py-1.5 text-sm font-bold backdrop-blur">
          <span class="text-[var(--color-match)]">{item.matchScore}%</span> Match
        </div>
      {/if}
    </div>

    <!-- Readable content panel -->
    <div class="p-5 sm:p-6">
      <h2 class="text-2xl font-extrabold leading-tight">{detail?.title || item.title}</h2>

      <div class="mt-2 flex flex-wrap items-center gap-x-3 gap-y-1 text-sm text-[var(--color-muted)]">
        <span class="rounded bg-white/10 px-1.5 py-0.5 text-xs font-semibold uppercase">
          {item.mediaType === 'movie' ? $t('pref.media.movie') : $t('pref.media.tv')}
        </span>
        {#if detail?.year}<span>{detail.year}</span>{/if}
        {#if runtimeLabel}<span>{runtimeLabel}</span>{/if}
        {#if detail?.rating}<span>★ {detail.rating.toFixed(1)}</span>{/if}
      </div>

      {#if detail?.genres?.length}
        <p class="mt-2 text-sm font-medium text-[var(--color-brand-2)]">{detail.genres.join(' · ')}</p>
      {/if}

      {#if loading}
        <div class="mt-4 space-y-2">
          <div class="h-3 w-full animate-pulse rounded bg-white/10"></div>
          <div class="h-3 w-5/6 animate-pulse rounded bg-white/10"></div>
          <div class="h-3 w-4/6 animate-pulse rounded bg-white/10"></div>
        </div>
      {:else if detail?.overview}
        <p class="mt-4 text-[15px] leading-relaxed text-[var(--color-text)]/90">{detail.overview}</p>
      {/if}

      {#if detail?.providers?.length}
        <div class="mt-5">
          <p class="mb-2 text-xs font-semibold uppercase tracking-wide text-[var(--color-faint)]">{$t('card.providers')}</p>
          <div class="flex flex-wrap gap-2">
            {#each detail.providers as p (p.id)}
              {#if p.logo}
                <img src={p.logo} alt={p.name} title={p.name} class="h-10 w-10 rounded-lg" loading="lazy" />
              {:else}
                <span class="rounded-lg bg-white/10 px-2 py-1 text-xs">{p.name}</span>
              {/if}
            {/each}
          </div>
        </div>
      {/if}

      <a
        href={detail?.tmdbUrl || `https://www.themoviedb.org/${item.mediaType}/${item.id}`}
        target="_blank"
        rel="noopener noreferrer"
        class="mt-6 inline-flex w-full items-center justify-center gap-2 rounded-full bg-white px-4 py-3 font-semibold text-gray-900 transition-transform active:scale-[0.98]"
      >
        {$t('card.tmdb')} ↗
      </a>
    </div>
  </div>
</div>

