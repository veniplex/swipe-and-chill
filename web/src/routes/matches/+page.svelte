<script lang="ts">
  import { Trash2 } from '@lucide/svelte';
  import { library } from '#lib/client/library.svelte.ts';
  import { getLocale, t } from '#lib/i18n/index.ts';
  import type { ResultCard } from '#lib/types.ts';
  import Button from '#lib/components/Button.svelte';
  import Poster from '#lib/components/Poster.svelte';
  import TitleSheet from '#lib/components/TitleSheet.svelte';

  let sheet = $state<ResultCard | null>(null);
  const day = $derived(new Intl.DateTimeFormat(getLocale(), { weekday: 'short', day: 'numeric', month: 'long' }));
</script>

<svelte:head><title>{t('matches.title')} · Swipe&Chill</title></svelte:head>

<section class="mx-auto max-w-3xl px-5 pt-6 pb-16">
  <h1 class="mb-6 text-4xl font-extrabold">{t('matches.title')}</h1>
  {#if library.matches.length === 0}
    <div class="py-20 text-center">
      <h2 class="text-xl font-bold">{t('matches.empty')}</h2>
      <p class="mt-2 mb-7 text-muted">{t('matches.empty.hint')}</p>
      <Button href="/play">{t('home.local')}</Button>
    </div>
  {:else}
    <ul class="divide-y divide-line/60">
      {#each library.matches as match (match.roundId)}
        {const date = $derived(day.format(new Date(match.createdAt)))}
        <li class="flex items-start gap-3 py-5">
          <div class="min-w-0 flex-1">
            <p class="mb-3 text-sm text-muted">
              {[date, match.source === 'room' && t('matches.room'), match.kind === 'close' && t('matches.close')].filter(Boolean).join(' · ')}
            </p>
            <div class="grid gap-3">
              {#each match.items as card (card.id + card.mediaType)}
                <button type="button" onclick={() => (sheet = card)} class="group flex items-center gap-4 rounded-2xl text-left">
                  <Poster src={card.posterUrl} lazy class={['aspect-2/3 shrink-0 rounded-xl', match.kind === 'final' ? 'w-20' : 'w-12'].join(' ')} />
                  <span class="min-w-0">
                    <span class={['block leading-tight font-bold group-hover:underline', match.kind === 'final' && 'text-xl']}>{card.title}</span>
                    <span class="mt-1 block text-sm text-muted">{[card.year, ...card.genres].filter(Boolean).join(', ')}</span>
                  </span>
                </button>
              {/each}
            </div>
          </div>
          <button type="button" onclick={() => library.removeMatch(match.roundId)} aria-label={t('matches.remove', { date })} class="grid size-11 place-items-center rounded-full text-muted hover:bg-white/5 hover:text-ink">
            <Trash2 size={18} />
          </button>
        </li>
      {/each}
    </ul>
  {/if}
</section>

{#if sheet}<TitleSheet title={sheet} score={sheet.matchScore} onclose={() => (sheet = null)} />{/if}
