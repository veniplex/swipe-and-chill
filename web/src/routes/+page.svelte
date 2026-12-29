<script lang="ts">
  import { Dices, Undo2, X } from '@lucide/svelte';
  import { onMount } from 'svelte';
  import { goto } from '$app/navigation';
  import { api, errorKey } from '#lib/client/api.ts';
  import { guestName, lastRoom, playerToken } from '#lib/client/identity.ts';
  import { library } from '#lib/client/library.svelte.ts';
  import { supabaseEnabled } from '#lib/client/supabase.ts';
  import { CODE_LENGTH } from '#lib/constants.ts';
  import { getLocale, t } from '#lib/i18n/index.ts';
  import Button from '#lib/components/Button.svelte';
  import PosterWall from '#lib/components/PosterWall.svelte';

  let posters = $state<string[]>([]);
  let code = $state('');
  let previous = $state<string | null>(null);
  let creating = $state(false);
  let problem = $state('');

  onMount(() => {
    previous = lastRoom.get();
    api.posters(getLocale()).then((list) => (posters = list), () => {});
  });

  async function createRoom() {
    creating = true;
    problem = '';
    try {
      const room = await api.room.create(playerToken(), library.name || guestName.get());
      await goto(`/room/${room.code}`);
    } catch (cause) {
      problem = t(errorKey(cause));
      creating = false;
    }
  }

  function join(event: SubmitEvent) {
    event.preventDefault();
    if (code.length === CODE_LENGTH) goto(`/room/${code}`);
  }
</script>

<div class="home">
  <div class="art"><PosterWall {posters} /></div>
  <section class="content">
    <h1 class="text-[clamp(3rem,9vw,5.25rem)] leading-none font-extrabold tracking-[-0.045em]">
      Swipe<span class="text-flush">&amp;</span>Chill
    </h1>
    <p class="mt-4 max-w-sm text-lg text-pretty text-ink/85">{t('app.tagline')}</p>

    <div class="mt-7 flex flex-wrap gap-3">
      <Button href="/play" class="flex-auto">{t('home.local')}</Button>
      <Button href="/play?surprise" variant="surface" class="flex-auto"><Dices size={20} aria-hidden="true" />{t('home.surprise')}</Button>
    </div>

    {#if supabaseEnabled}
      <h2 class="mt-9 mb-3 text-base font-semibold tracking-normal">{t('home.friends')}</h2>
      <div class="flex flex-wrap gap-3">
        <Button variant="surface" class="flex-auto" onclick={createRoom} disabled={creating}>{t('home.create')}</Button>
        <form onsubmit={join} class="relative flex-auto">
          <input
            class="field h-13 pr-28 font-semibold tracking-[0.12em] uppercase placeholder:font-normal placeholder:tracking-normal placeholder:normal-case"
            bind:value={() => code, (value) => (code = value.replace(/[^a-z0-9]/gi, '').toUpperCase().slice(0, CODE_LENGTH))}
            placeholder={t('home.code')}
            aria-label={t('home.code')}
            autocapitalize="characters"
            autocomplete="off"
            spellcheck="false"
          />
          <button type="submit" disabled={code.length !== CODE_LENGTH} class="absolute inset-y-1 right-1 rounded-full bg-raised px-4 text-sm font-semibold transition-opacity disabled:opacity-40">
            {t('home.join')}
          </button>
        </form>
      </div>
      {#if problem}<p class="mt-3 text-sm text-skip" role="alert">{problem}</p>{/if}
      {#if previous}
        <div class="mt-3 flex items-center">
          <Button href="/room/{previous}" variant="ghost" size="md" class="-ml-5"><Undo2 size={17} aria-hidden="true" />{t('home.rejoin', { code: previous })}</Button>
          <button type="button" class="grid size-11 place-items-center text-muted hover:text-ink" aria-label={t('home.rejoin.dismiss')} onclick={() => (lastRoom.clear(), (previous = null))}>
            <X size={17} />
          </button>
        </div>
      {/if}
    {/if}
  </section>
</div>

<style>
  .home {
    position: relative;
    display: flex;
    min-height: calc(100dvh - 3.5rem);
    align-items: flex-end;
    justify-content: center;
  }
  .art {
    position: absolute;
    inset: -3.5rem 0 auto;
    height: 70%;
    overflow: hidden;
    mask-image: linear-gradient(#000 30%, transparent 78%);
  }
  .content {
    position: relative;
    width: 100%;
    max-width: 30rem;
    padding: 12rem 1.25rem max(2rem, env(safe-area-inset-bottom));
  }
  @media (min-width: 60rem) {
    .home {
      max-width: 72rem;
      margin-inline: auto;
      align-items: center;
      justify-content: flex-start;
    }
    .art {
      position: fixed;
      inset: 0 0 0 46%;
      height: auto;
      mask-image: linear-gradient(90deg, transparent, #000 38%);
    }
    .content {
      padding: 2rem 1.5rem 5rem;
      max-width: 34rem;
    }
  }
</style>
