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
    playerLabel?: string | null;
    playerIndex?: number;
    oncomplete?: () => void;
    onback?: () => void;
  }
  let { prefs = $bindable(), playerLabel = null, playerIndex = 0, oncomplete, onback }: Props = $props();

  const PLAYER_COLORS = [
    { bg: 'rgba(255,61,113,0.15)', text: 'var(--color-brand)' },
    { bg: 'rgba(255,138,91,0.15)', text: 'var(--color-brand-2)' },
    { bg: 'rgba(46,230,166,0.15)', text: 'var(--color-match)' },
    { bg: 'rgba(139,139,255,0.15)', text: 'var(--color-hide)' },
    { bg: 'rgba(255,200,60,0.15)', text: '#ffc83c' },
    { bg: 'rgba(60,180,255,0.15)', text: '#3cb4ff' },
  ];
  let playerColor = $derived(PLAYER_COLORS[playerIndex % PLAYER_COLORS.length]);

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

  // emoji + translation key per option
  const mediaOpts: { v: MediaChoice; e: string; k: TranslationKey }[] = [
    { v: 'movie', e: '🎬', k: 'pref.media.movie' },
    { v: 'tv', e: '📺', k: 'pref.media.tv' },
    { v: 'any', e: '🎲', k: 'pref.media.any' }
  ];
  const runtimeOpts: { v: RuntimeBucket; e: string; k: TranslationKey }[] = [
    { v: 'short', e: '⚡', k: 'pref.runtime.short' },
    { v: 'normal', e: '🎞️', k: 'pref.runtime.normal' },
    { v: 'epic', e: '🍿', k: 'pref.runtime.epic' },
    { v: 'any', e: '🤷', k: 'pref.runtime.any' }
  ];
  const contentOpts: { v: ContentLevel; e: string; k: TranslationKey }[] = [
    { v: 'family', e: '👨‍👩‍👧', k: 'pref.content.family' },
    { v: 'normal', e: '🙂', k: 'pref.content.normal' },
    { v: 'adult', e: '🔞', k: 'pref.content.adult' },
    { v: 'any', e: '🤷', k: 'pref.content.any' }
  ];
  const ratingOpts: { v: RatingChoice; e: string; k: TranslationKey }[] = [
    { v: 'any', e: '🤷', k: 'pref.rating.any' },
    { v: 'average', e: '👍', k: 'pref.rating.average' },
    { v: 'top', e: '🏆', k: 'pref.rating.top' }
  ];
  const notabilityOpts: { v: NotabilityChoice; e: string; k: TranslationKey }[] = [
    { v: 'mainstream', e: '🔥', k: 'pref.notability.mainstream' },
    { v: 'gem', e: '💎', k: 'pref.notability.gem' },
    { v: 'any', e: '🤷', k: 'pref.notability.any' }
  ];
  const langOpts: { v: WatchLanguage; e: string; k: TranslationKey }[] = [
    { v: 'de', e: '🇩🇪', k: 'pref.language.de' },
    { v: 'en', e: '🇬🇧', k: 'pref.language.en' }
  ];
</script>

<div class="flex h-[calc(100dvh-var(--nav-h))] flex-col">
  <!-- Progress + player badge + desktop nav row -->
  <div class="shrink-0 pt-3">
    <!-- Desktop: back | step counter | continue — hidden on mobile -->
    <div class="mb-2 hidden items-center justify-between gap-3 sm:flex">
      <button
        type="button"
        onclick={back}
        class="text-xs text-[var(--color-faint)] transition-colors hover:text-[var(--color-text)]"
        >← {$t('common.back')}</button
      >
      <div class="flex items-center gap-3">
        <span class="text-xs text-[var(--color-faint)]">{$t('wizard.step', { i: step + 1, n: steps.length })}</span>
        <Button size="sm" onclick={next}>
          {step < steps.length - 1 ? $t('common.continue') : $t('common.start')} →
        </Button>
      </div>
    </div>
    <div class="h-1.5 w-full overflow-hidden rounded-full bg-white/10">
      <div
        class="h-full w-full origin-left rounded-full bg-[var(--color-brand)] transition-transform duration-300 ease-out"
        style="transform: scaleX({((step + 1) / steps.length)})"
      ></div>
    </div>
    {#if playerLabel}
      <div class="mt-3 flex justify-center">
        <span
          class="rounded-full px-4 py-1.5 text-sm font-bold"
          style="background: {playerColor.bg}; color: {playerColor.text};"
        >
          🎯 {playerLabel}
        </span>
      </div>
    {/if}
  </div>

  <!-- Content scrolls internally so the page never exceeds the viewport. -->
  <div class="mt-6 min-h-0 flex-1 overflow-y-auto pb-2 no-scrollbar">
    <h2 class="mb-1 text-2xl font-extrabold sm:text-3xl">{$t(titleKey[current])}</h2>

    {#if current === 'vibe'}
      <p class="mb-5 text-sm text-[var(--color-muted)]">{$t('pref.vibe.sub', { n: config.maxMoodSelections })}</p>
      <div class="flex flex-wrap gap-2.5">
        {#each MOODS as m (m.id)}
          <Chip
            selected={prefs.moods.includes(m.id)}
            disabled={!prefs.moods.includes(m.id) && prefs.moods.length >= config.maxMoodSelections}
            onclick={() => (prefs.moods = toggleMulti(prefs.moods, m.id, config.maxMoodSelections))}
          >
            {m.emoji} {m.label[$locale]}
          </Chip>
        {/each}
      </div>
    {:else if current === 'media'}
      <div class="mt-4 flex flex-wrap gap-2.5">
        {#each mediaOpts as o}
          <Chip selected={prefs.media === o.v} onclick={() => (prefs.media = o.v)}>{o.e} {$t(o.k)}</Chip>
        {/each}
      </div>
    {:else if current === 'genres'}
      <p class="mb-5 text-sm text-[var(--color-muted)]">{$t('pref.genres.sub', { n: config.maxGenreSelections })}</p>
      <div class="flex flex-wrap gap-2.5">
        {#each GENRES as g (g.id)}
          <Chip
            selected={prefs.genres.includes(g.id)}
            disabled={!prefs.genres.includes(g.id) && prefs.genres.length >= config.maxGenreSelections}
            onclick={() => (prefs.genres = toggleMulti(prefs.genres, g.id, config.maxGenreSelections))}
          >
            {g.emoji} {g.label[$locale]}
          </Chip>
        {/each}
      </div>
    {:else if current === 'runtime'}
      <div class="mt-4 flex flex-wrap gap-2.5">
        {#each runtimeOpts as o}
          <Chip selected={prefs.runtime === o.v} onclick={() => (prefs.runtime = o.v)}>{o.e} {$t(o.k)}</Chip>
        {/each}
      </div>
    {:else if current === 'release'}
      <div class="mt-4 max-w-lg">
        <ReleaseRangeSlider bind:from={prefs.releaseFrom} bind:to={prefs.releaseTo} />
      </div>
    {:else if current === 'content'}
      <div class="mt-4 flex flex-wrap gap-2.5">
        {#each contentOpts as o}
          <Chip selected={prefs.contentLevel === o.v} onclick={() => (prefs.contentLevel = o.v)}>{o.e} {$t(o.k)}</Chip>
        {/each}
      </div>
    {:else if current === 'language'}
      <div class="mt-4 flex flex-wrap gap-2.5">
        {#each langOpts as o}
          <Chip selected={prefs.watchLanguage === o.v} onclick={() => (prefs.watchLanguage = o.v)}>{o.e} {$t(o.k)}</Chip>
        {/each}
      </div>
    {:else if current === 'notability'}
      <div class="mt-4 flex flex-wrap gap-2.5">
        {#each notabilityOpts as o}
          <Chip selected={prefs.notability === o.v} onclick={() => (prefs.notability = o.v)}>{o.e} {$t(o.k)}</Chip>
        {/each}
      </div>
    {:else if current === 'rating'}
      <div class="mt-4 flex flex-wrap gap-2.5">
        {#each ratingOpts as o}
          <Chip selected={prefs.rating === o.v} onclick={() => (prefs.rating = o.v)}>{o.e} {$t(o.k)}</Chip>
        {/each}
      </div>
    {:else if current === 'dealbreakers'}
      <p class="mb-5 text-sm text-[var(--color-muted)]">{$t('pref.dealbreakers.sub')}</p>
      <div class="flex flex-wrap gap-2.5">
        {#each DEALBREAKERS as d (d.id)}
          <Chip
            selected={prefs.dealbreakers.includes(d.id)}
            onclick={() => (prefs.dealbreakers = toggleMulti(prefs.dealbreakers, d.id, DEALBREAKERS.length))}
          >
            🚫 {d.label[$locale]}
          </Chip>
        {/each}
      </div>
    {/if}
  </div>

  <!-- Mobile bottom CTA — thumb-reachable, hidden on sm+ -->
  <div class="shrink-0 border-t border-[var(--color-border)] pb-4 pt-3 sm:hidden">
    <div class="flex items-center justify-between gap-3">
      <button
        type="button"
        onclick={back}
        class="text-sm text-[var(--color-faint)] transition-colors hover:text-[var(--color-text)]"
        >← {$t('common.back')}</button
      >
      <div class="flex items-center gap-3">
        <span class="text-xs text-[var(--color-faint)]">{step + 1}/{steps.length}</span>
        <Button size="sm" onclick={next}>
          {step < steps.length - 1 ? $t('common.continue') : $t('common.start')} →
        </Button>
      </div>
    </div>
  </div>
</div>
