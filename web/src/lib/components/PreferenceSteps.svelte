<script lang="ts">
  import { DEALBREAKERS, GENRES, MAX_GENRES, MAX_MOODS, MOODS, RELEASE_MIN_YEAR, currentYear } from '#lib/constants.ts';
  import { getLocale, t } from '#lib/i18n/index.ts';
  import { toggle } from '#lib/preferences.ts';
  import type { Preferences } from '#lib/types.ts';
  import Button from './Button.svelte';
  import Chip from './Chip.svelte';
  import Choice from './Choice.svelte';
  import { GENRE_ICONS, MOOD_ICONS } from './moodIcons.ts';

  /** Three short steps. Every one has a sensible default, so "next, next, go" works. */
  interface Props {
    preferences: Preferences;
    /** Number of the person answering, when several share this device. */
    person?: number | null;
    /** Leaves the first step. Without it, that step has no back button. */
    onback?: () => void;
    ondone: () => void;
  }
  let { preferences = $bindable(), person = null, onback, ondone }: Props = $props();

  const STEPS = 3;
  let step = $state(0);
  const locale = $derived(getLocale());
  const years = Array.from({ length: currentYear() - RELEASE_MIN_YEAR + 1 }, (_, i) => currentYear() - i);

  function go(delta: number) {
    const target = step + delta;
    if (target < 0) onback?.();
    else if (target >= STEPS) ondone();
    else {
      step = target;
      window.scrollTo({ top: 0 });
    }
  }
</script>

<section class="stage">
  <div class="flex items-center gap-2" role="progressbar" aria-valuemin={1} aria-valuemax={STEPS} aria-valuenow={step + 1} aria-label={t('pref.step', { n: step + 1, total: STEPS })}>
    {#each { length: STEPS }, i (i)}
      <span class={['h-1.5 flex-1 rounded-full transition-colors duration-300', i <= step ? 'bg-flush' : 'bg-raised']}></span>
    {/each}
  </div>
  {#if person}<p class="mt-5 text-sm font-semibold text-burn">{t('pref.person', { n: person })}</p>{/if}

  <div class="flex-1 pt-6 pb-8">
    {#if step === 0}
      <h1 class="text-3xl font-extrabold">{t('pref.mood.title')}</h1>
      <p class="mt-2 mb-6 text-muted">{t('pref.mood.hint', { n: MAX_MOODS })}</p>
      <div class="grid grid-cols-2 gap-2.5 sm:grid-cols-3">
        {#each MOODS as mood (mood.id)}
          {const on = $derived(preferences.moods.includes(mood.id))}
          {const Icon = $derived(MOOD_ICONS[mood.id])}
          <button
            type="button"
            aria-pressed={on}
            disabled={!on && preferences.moods.length >= MAX_MOODS}
            onclick={() => (preferences.moods = toggle(preferences.moods, mood.id, MAX_MOODS))}
            class={[
              'flex min-h-24 flex-col justify-between rounded-2xl border p-4 text-left font-semibold transition-[scale,background-color,border-color,opacity] duration-200 active:scale-[0.97] disabled:opacity-35',
              on ? 'border-transparent bg-flush-fill text-white' : 'border-line bg-surface hover:border-muted'
            ]}
          >
            <Icon size={24} class={on ? '' : 'text-burn'} aria-hidden="true" />
            {mood.label[locale]}
          </button>
        {/each}
      </div>
    {:else if step === 1}
      <h1 class="mb-6 text-3xl font-extrabold">{t('pref.what.title')}</h1>
      <Choice
        label={t('pref.media')}
        bind:value={preferences.media}
        options={[
          { value: 'any', label: t('common.any') },
          { value: 'movie', label: t('pref.media.movie') },
          { value: 'tv', label: t('pref.media.tv') }
        ]}
      />
      <h2 class="mt-7 mb-2.5 text-sm font-medium tracking-normal text-muted">{t('pref.genres', { n: MAX_GENRES })}</h2>
      <div class="flex flex-wrap gap-2.5">
        {#each GENRES as genre (genre.id)}
          {const on = $derived(preferences.genres.includes(genre.id))}
          {const Icon = $derived(GENRE_ICONS[genre.id])}
          <Chip
            selected={on}
            disabled={!on && preferences.genres.length >= MAX_GENRES}
            onclick={() => (preferences.genres = toggle(preferences.genres, genre.id, MAX_GENRES))}
          >
            <Icon size={17} aria-hidden="true" />{genre.label[locale]}
          </Chip>
        {/each}
      </div>
    {:else}
      <h1 class="text-3xl font-extrabold">{t('pref.fine.title')}</h1>
      <p class="mt-2 mb-6 text-muted">{t('pref.fine.hint')}</p>
      <div class="space-y-6">
        {#if preferences.media !== 'tv'}
          <Choice
            label={t('pref.runtime')}
            bind:value={preferences.runtime}
            options={[
              { value: 'any', label: t('common.any') },
              { value: 'short', label: t('pref.runtime.short') },
              { value: 'normal', label: t('pref.runtime.normal') },
              { value: 'epic', label: t('pref.runtime.epic') }
            ]}
          />
        {/if}
        <Choice
          label={t('pref.rating')}
          bind:value={preferences.rating}
          options={[
            { value: 'any', label: t('common.any') },
            { value: 'average', label: t('pref.rating.average') },
            { value: 'top', label: t('pref.rating.top') }
          ]}
        />
        <Choice
          label={t('pref.notability')}
          bind:value={preferences.notability}
          options={[
            { value: 'any', label: t('common.any') },
            { value: 'mainstream', label: t('pref.notability.mainstream') },
            { value: 'gem', label: t('pref.notability.gem') }
          ]}
        />
        <Choice
          label={t('pref.content')}
          bind:value={preferences.contentLevel}
          options={[
            { value: 'any', label: t('common.any') },
            { value: 'family', label: t('pref.content.family') },
            { value: 'normal', label: t('pref.content.normal') },
            { value: 'adult', label: t('pref.content.adult') }
          ]}
        />
        <fieldset>
          <legend class="mb-2 text-sm font-medium text-muted">{t('pref.release')}</legend>
          <div class="flex items-center gap-3">
            <select class="field" aria-label={t('pref.release.from')} bind:value={preferences.releaseFrom} onchange={() => (preferences.releaseTo = Math.max(preferences.releaseTo, preferences.releaseFrom))}>
              {#each years as year (year)}<option value={year}>{year}</option>{/each}
            </select>
            <span class="text-muted" aria-hidden="true">–</span>
            <select class="field" aria-label={t('pref.release.to')} bind:value={preferences.releaseTo} onchange={() => (preferences.releaseFrom = Math.min(preferences.releaseTo, preferences.releaseFrom))}>
              {#each years as year (year)}<option value={year}>{year}</option>{/each}
            </select>
          </div>
        </fieldset>
        <div>
          <h2 class="mb-2.5 text-sm font-medium tracking-normal text-muted">{t('pref.dealbreakers')}</h2>
          <div class="flex flex-wrap gap-2.5">
            {#each DEALBREAKERS as item (item.id)}
              <Chip
                selected={preferences.dealbreakers.includes(item.id)}
                onclick={() => (preferences.dealbreakers = toggle(preferences.dealbreakers, item.id))}
              >
                {item.label[locale]}
              </Chip>
            {/each}
          </div>
        </div>
      </div>
    {/if}
  </div>

  <div class="sticky bottom-0 -mx-5 flex gap-3 border-t border-line bg-void px-5 py-3.5">
    {#if step > 0 || onback}<Button variant="ghost" onclick={() => go(-1)}>{t('common.back')}</Button>{/if}
    <Button class="flex-1" onclick={() => go(1)}>{t(step === STEPS - 1 ? 'pref.finish' : 'common.next')}</Button>
  </div>
</section>
