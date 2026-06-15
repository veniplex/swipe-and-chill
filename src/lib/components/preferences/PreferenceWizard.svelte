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
  import type { Preferences } from '$lib/types';
  import type { TranslationKey } from '$lib/i18n/dictionaries';
  import Chip from '$lib/components/ui/Chip.svelte';
  import Button from '$lib/components/ui/Button.svelte';
  import ReleaseRangeSlider from './ReleaseRangeSlider.svelte';

  interface Props {
    prefs: Preferences;
    oncomplete?: () => void;
    onback?: () => void; // called when pressing back on the first step
  }
  let { prefs = $bindable(), oncomplete, onback }: Props = $props();

  // One entry per step; `title` is the question shown at the top.
  const steps = [
    'vibe',
    'media',
    'genres',
    'runtime',
    'release',
    'content',
    'language',
    'notability',
    'rating',
    'dealbreakers'
  ] as const;
  type Step = (typeof steps)[number];

  let step = $state(0);
  let current = $derived<Step>(steps[step]);

  const titleKey: Record<Step, TranslationKey> = {
    vibe: 'pref.vibe.title',
    media: 'pref.media.title',
    genres: 'pref.genres.title',
    runtime: 'pref.runtime.title',
    release: 'pref.release.title',
    content: 'pref.content.title',
    language: 'pref.language.title',
    notability: 'pref.notability.title',
    rating: 'pref.rating.title',
    dealbreakers: 'pref.dealbreakers.title'
  };

  function toggleMulti(list: string[], id: string, max: number): string[] {
    if (list.includes(id)) return list.filter((x) => x !== id);
    if (list.length >= max) return list;
    return [...list, id];
  }

  function next() {
    if (step < steps.length - 1) {
      step += 1;
      scrollTop();
    } else {
      oncomplete?.();
    }
  }
  function back() {
    if (step > 0) {
      step -= 1;
      scrollTop();
    } else {
      onback?.();
    }
  }
  function scrollTop() {
    if (typeof window !== 'undefined') window.scrollTo({ top: 0, behavior: 'smooth' });
  }

  const mediaOpts: { v: MediaChoice; k: TranslationKey }[] = [
    { v: 'movie', k: 'pref.media.movie' },
    { v: 'tv', k: 'pref.media.tv' },
    { v: 'any', k: 'pref.media.any' }
  ];
  const runtimeOpts: { v: RuntimeBucket; k: TranslationKey }[] = [
    { v: 'short', k: 'pref.runtime.short' },
    { v: 'normal', k: 'pref.runtime.normal' },
    { v: 'epic', k: 'pref.runtime.epic' },
    { v: 'any', k: 'pref.runtime.any' }
  ];
  const contentOpts: { v: ContentLevel; k: TranslationKey }[] = [
    { v: 'family', k: 'pref.content.family' },
    { v: 'normal', k: 'pref.content.normal' },
    { v: 'adult', k: 'pref.content.adult' },
    { v: 'any', k: 'pref.content.any' }
  ];
  const ratingOpts: { v: RatingChoice; k: TranslationKey }[] = [
    { v: 'any', k: 'pref.rating.any' },
    { v: 'average', k: 'pref.rating.average' },
    { v: 'top', k: 'pref.rating.top' }
  ];
  const notabilityOpts: { v: NotabilityChoice; k: TranslationKey }[] = [
    { v: 'mainstream', k: 'pref.notability.mainstream' },
    { v: 'gem', k: 'pref.notability.gem' },
    { v: 'any', k: 'pref.notability.any' }
  ];
  const langOpts: { v: WatchLanguage; k: TranslationKey }[] = [
    { v: 'de', k: 'pref.language.de' },
    { v: 'en', k: 'pref.language.en' }
  ];
</script>

<div class="flex min-h-[calc(100dvh-2rem)] flex-col">
  <!-- Progress -->
  <div class="mb-6 pt-2">
    <div class="mb-2 flex items-center justify-between text-xs text-[var(--color-faint)]">
      <button type="button" onclick={back} class="hover:text-[var(--color-text)]">← {$t('common.back')}</button>
      <span>{$t('wizard.step', { i: step + 1, n: steps.length })}</span>
    </div>
    <div class="h-1 w-full overflow-hidden rounded-full bg-white/10">
      <div
        class="h-full rounded-full bg-[var(--color-brand)] transition-all duration-300"
        style="width: {((step + 1) / steps.length) * 100}%"
      ></div>
    </div>
  </div>

  <div class="flex flex-1 flex-col justify-center">
    <h2 class="mb-1 text-2xl font-extrabold sm:text-3xl">{$t(titleKey[current])}</h2>

    {#if current === 'vibe'}
      <p class="mb-5 text-sm text-[var(--color-muted)]">{$t('pref.vibe.sub', { n: config.maxMoodSelections })}</p>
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
    {:else if current === 'media'}
      <div class="mt-4 grid grid-cols-3 gap-2 sm:max-w-md">
        {#each mediaOpts as o}
          <Chip selected={prefs.media === o.v} onclick={() => (prefs.media = o.v)}>{$t(o.k)}</Chip>
        {/each}
      </div>
    {:else if current === 'genres'}
      <p class="mb-5 text-sm text-[var(--color-muted)]">{$t('pref.genres.sub', { n: config.maxGenreSelections })}</p>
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
    {:else if current === 'runtime'}
      <div class="mt-4 grid grid-cols-2 gap-2 sm:max-w-lg sm:grid-cols-4">
        {#each runtimeOpts as o}
          <Chip selected={prefs.runtime === o.v} onclick={() => (prefs.runtime = o.v)}>{$t(o.k)}</Chip>
        {/each}
      </div>
    {:else if current === 'release'}
      <div class="mt-4 sm:max-w-lg">
        <ReleaseRangeSlider bind:from={prefs.releaseFrom} bind:to={prefs.releaseTo} />
      </div>
    {:else if current === 'content'}
      <div class="mt-4 grid grid-cols-2 gap-2 sm:max-w-lg sm:grid-cols-4">
        {#each contentOpts as o}
          <Chip selected={prefs.contentLevel === o.v} onclick={() => (prefs.contentLevel = o.v)}>{$t(o.k)}</Chip>
        {/each}
      </div>
    {:else if current === 'language'}
      <div class="mt-4 grid grid-cols-2 gap-2 sm:max-w-xs">
        {#each langOpts as o}
          <Chip selected={prefs.watchLanguage === o.v} onclick={() => (prefs.watchLanguage = o.v)}>{$t(o.k)}</Chip>
        {/each}
      </div>
    {:else if current === 'notability'}
      <div class="mt-4 grid grid-cols-3 gap-2 sm:max-w-md">
        {#each notabilityOpts as o}
          <Chip selected={prefs.notability === o.v} onclick={() => (prefs.notability = o.v)}>{$t(o.k)}</Chip>
        {/each}
      </div>
    {:else if current === 'rating'}
      <div class="mt-4 grid grid-cols-3 gap-2 sm:max-w-md">
        {#each ratingOpts as o}
          <Chip selected={prefs.rating === o.v} onclick={() => (prefs.rating = o.v)}>{$t(o.k)}</Chip>
        {/each}
      </div>
    {:else if current === 'dealbreakers'}
      <p class="mb-5 text-sm text-[var(--color-muted)]">{$t('pref.dealbreakers.sub')}</p>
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
    {/if}
  </div>

  <div class="sticky bottom-4 mt-8">
    <Button full size="lg" onclick={next}>
      {step < steps.length - 1 ? $t('common.continue') : $t('common.start')} →
    </Button>
  </div>
</div>
