<script lang="ts">
  import { t, locale } from '$lib/i18n';
  import { config } from '$lib/config';
  import {
    MOODS,
    GENRES,
    DEALBREAKERS,
    type RuntimeBucket,
    type MediaChoice,
    type ContentLevel,
    type RatingChoice,
    type NotabilityChoice,
    type WatchLanguage
  } from '$lib/constants';
  import type { Preferences, SessionFilters } from '$lib/types';
  import Chip from '$lib/components/ui/Chip.svelte';
  import ReleaseRangeSlider from './ReleaseRangeSlider.svelte';
  import ProviderPicker from './ProviderPicker.svelte';

  interface Props {
    prefs: Preferences;
    filters?: SessionFilters;
    showProviders?: boolean;
  }
  let { prefs = $bindable(), filters = $bindable(), showProviders = false }: Props = $props();

  function toggleMulti(list: string[], id: string, max: number): string[] {
    if (list.includes(id)) return list.filter((x) => x !== id);
    if (list.length >= max) return list;
    return [...list, id];
  }

  const mediaOpts: { v: MediaChoice; k: 'pref.media.movie' | 'pref.media.tv' | 'pref.media.any' }[] = [
    { v: 'movie', k: 'pref.media.movie' },
    { v: 'tv', k: 'pref.media.tv' },
    { v: 'any', k: 'pref.media.any' }
  ];
  const runtimeOpts: { v: RuntimeBucket; k: 'pref.runtime.short' | 'pref.runtime.normal' | 'pref.runtime.epic' | 'pref.runtime.any' }[] = [
    { v: 'short', k: 'pref.runtime.short' },
    { v: 'normal', k: 'pref.runtime.normal' },
    { v: 'epic', k: 'pref.runtime.epic' },
    { v: 'any', k: 'pref.runtime.any' }
  ];
  const contentOpts: { v: ContentLevel; k: 'pref.content.family' | 'pref.content.normal' | 'pref.content.adult' | 'pref.content.any' }[] = [
    { v: 'family', k: 'pref.content.family' },
    { v: 'normal', k: 'pref.content.normal' },
    { v: 'adult', k: 'pref.content.adult' },
    { v: 'any', k: 'pref.content.any' }
  ];
  const ratingOpts: { v: RatingChoice; k: 'pref.rating.any' | 'pref.rating.average' | 'pref.rating.top' }[] = [
    { v: 'any', k: 'pref.rating.any' },
    { v: 'average', k: 'pref.rating.average' },
    { v: 'top', k: 'pref.rating.top' }
  ];
  const notabilityOpts: { v: NotabilityChoice; k: 'pref.notability.mainstream' | 'pref.notability.gem' | 'pref.notability.any' }[] = [
    { v: 'mainstream', k: 'pref.notability.mainstream' },
    { v: 'gem', k: 'pref.notability.gem' },
    { v: 'any', k: 'pref.notability.any' }
  ];
  const langOpts: { v: WatchLanguage; k: 'pref.language.de' | 'pref.language.en' }[] = [
    { v: 'de', k: 'pref.language.de' },
    { v: 'en', k: 'pref.language.en' }
  ];
</script>

{#snippet section(title: string, sub: string | null)}
  <div class="mb-2">
    <h3 class="text-base font-bold sm:text-lg">{title}</h3>
    {#if sub}<p class="text-sm text-[var(--color-muted)]">{sub}</p>{/if}
  </div>
{/snippet}

<div class="space-y-8">
  <!-- Vibe / mood -->
  <section>
    {@render section($t('pref.vibe.title'), $t('pref.vibe.sub', { n: config.maxMoodSelections }))}
    <div class="flex flex-wrap gap-2">
      {#each MOODS as m (m.id)}
        <Chip
          selected={prefs.moods.includes(m.id)}
          disabled={!prefs.moods.includes(m.id) && prefs.moods.length >= config.maxMoodSelections}
          onclick={() => (prefs.moods = toggleMulti(prefs.moods, m.id, config.maxMoodSelections))}
        >
          {m.label[$locale]}
        </Chip>
      {/each}
    </div>
  </section>

  <!-- Media type -->
  <section>
    {@render section($t('pref.media.title'), null)}
    <div class="grid grid-cols-3 gap-2">
      {#each mediaOpts as o}
        <Chip selected={prefs.media === o.v} onclick={() => (prefs.media = o.v)}>{$t(o.k)}</Chip>
      {/each}
    </div>
  </section>

  <!-- Genres -->
  <section>
    {@render section($t('pref.genres.title'), $t('pref.genres.sub', { n: config.maxGenreSelections }))}
    <div class="flex flex-wrap gap-2">
      {#each GENRES as g (g.id)}
        <Chip
          selected={prefs.genres.includes(g.id)}
          disabled={!prefs.genres.includes(g.id) && prefs.genres.length >= config.maxGenreSelections}
          onclick={() => (prefs.genres = toggleMulti(prefs.genres, g.id, config.maxGenreSelections))}
        >
          {g.label[$locale]}
        </Chip>
      {/each}
    </div>
  </section>

  <!-- Runtime -->
  <section>
    {@render section($t('pref.runtime.title'), null)}
    <div class="grid grid-cols-2 gap-2 sm:grid-cols-4">
      {#each runtimeOpts as o}
        <Chip selected={prefs.runtime === o.v} onclick={() => (prefs.runtime = o.v)}>{$t(o.k)}</Chip>
      {/each}
    </div>
  </section>

  <!-- Release range -->
  <section>
    {@render section($t('pref.release.title'), null)}
    <ReleaseRangeSlider bind:from={prefs.releaseFrom} bind:to={prefs.releaseTo} />
  </section>

  <!-- Content level -->
  <section>
    {@render section($t('pref.content.title'), null)}
    <div class="grid grid-cols-2 gap-2 sm:grid-cols-4">
      {#each contentOpts as o}
        <Chip selected={prefs.contentLevel === o.v} onclick={() => (prefs.contentLevel = o.v)}>{$t(o.k)}</Chip>
      {/each}
    </div>
  </section>

  <!-- Watch language -->
  <section>
    {@render section($t('pref.language.title'), null)}
    <div class="grid grid-cols-2 gap-2">
      {#each langOpts as o}
        <Chip selected={prefs.watchLanguage === o.v} onclick={() => (prefs.watchLanguage = o.v)}>{$t(o.k)}</Chip>
      {/each}
    </div>
  </section>

  <!-- Notability -->
  <section>
    {@render section($t('pref.notability.title'), null)}
    <div class="grid grid-cols-3 gap-2">
      {#each notabilityOpts as o}
        <Chip selected={prefs.notability === o.v} onclick={() => (prefs.notability = o.v)}>{$t(o.k)}</Chip>
      {/each}
    </div>
  </section>

  <!-- Rating -->
  <section>
    {@render section($t('pref.rating.title'), null)}
    <div class="grid grid-cols-3 gap-2">
      {#each ratingOpts as o}
        <Chip selected={prefs.rating === o.v} onclick={() => (prefs.rating = o.v)}>{$t(o.k)}</Chip>
      {/each}
    </div>
  </section>

  <!-- Providers (session-level, first player / host only) -->
  {#if showProviders && filters}
    <section>
      {@render section($t('pref.providers.title'), $t('pref.providers.sub'))}
      <ProviderPicker bind:selected={filters.providers} region={filters.region} />
    </section>
  {/if}

  <!-- Dealbreakers -->
  <section>
    {@render section($t('pref.dealbreakers.title'), $t('pref.dealbreakers.sub'))}
    <div class="flex flex-wrap gap-2">
      {#each DEALBREAKERS as d (d.id)}
        <Chip
          selected={prefs.dealbreakers.includes(d.id)}
          onclick={() => (prefs.dealbreakers = toggleMulti(prefs.dealbreakers, d.id, DEALBREAKERS.length))}
        >
          {d.label[$locale]}
        </Chip>
      {/each}
    </div>
  </section>

  <!-- Chaos mode -->
  <section>
    <button
      type="button"
      aria-pressed={prefs.chaos}
      onclick={() => (prefs.chaos = !prefs.chaos)}
      class="flex w-full items-center justify-between rounded-2xl border p-4 text-left transition-colors
        {prefs.chaos ? 'border-[var(--color-brand)] bg-[var(--color-brand)]/10' : 'border-[var(--color-border)]'}"
    >
      <span>
        <span class="font-bold">🎲 {$t('pref.chaos.title')}</span>
        <span class="block text-sm text-[var(--color-muted)]">{$t('pref.chaos.desc')}</span>
      </span>
      <span
        class="relative h-7 w-12 shrink-0 rounded-full transition-colors {prefs.chaos ? 'bg-[var(--color-brand)]' : 'bg-white/15'}"
      >
        <span
          class="absolute top-1 h-5 w-5 rounded-full bg-white transition-all {prefs.chaos ? 'left-6' : 'left-1'}"
        ></span>
      </span>
    </button>
  </section>
</div>
