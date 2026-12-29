<script lang="ts">
  import { X } from '@lucide/svelte';
  import { refreshAll } from '$app/navigation';
  import { page } from '$app/state';
  import { api, errorKey } from '#lib/client/api.ts';
  import { guestName } from '#lib/client/identity.ts';
  import { library, type HiddenTitle } from '#lib/client/library.svelte.ts';
  import { supabase, supabaseEnabled } from '#lib/client/supabase.ts';
  import { toast } from '#lib/client/toast.svelte.ts';
  import { GITHUB_REPO } from '#lib/constants.ts';
  import { getLocale, setLocale, t } from '#lib/i18n/index.ts';
  import { titleKey, type Locale } from '#lib/types.ts';
  import Button from '#lib/components/Button.svelte';
  import Choice from '#lib/components/Choice.svelte';
  import Dialog from '#lib/components/Dialog.svelte';
  import Poster from '#lib/components/Poster.svelte';
  import ProviderPicker from '#lib/components/ProviderPicker.svelte';
  import SignInDialog from '#lib/components/SignInDialog.svelte';
  import TitleSheet from '#lib/components/TitleSheet.svelte';

  let dialog = $state<'signin' | 'delete' | null>(null);
  let sheet = $state<HiddenTitle | null>(null);
  let busy = $state(false);
  const user = $derived(page.data.user);

  function rename(event: Event & { currentTarget: HTMLInputElement }) {
    const name = event.currentTarget.value.trim();
    if (name && name !== library.name) library.setName(name);
    else event.currentTarget.value = library.name;
  }

  async function signOut() {
    await supabase().auth.signOut({ scope: 'local' });
    await refreshAll();
  }

  async function deleteAccount() {
    busy = true;
    try {
      await api.deleteAccount();
      guestName.set('');
      dialog = null;
      await signOut();
      toast.info(t('settings.deleted'));
    } catch (cause) {
      toast.error(t(errorKey(cause)));
    }
    busy = false;
  }
</script>

<svelte:head><title>{t('settings.title')} · Swipe&Chill</title></svelte:head>

{#snippet hiddenGrid(titles: HiddenTitle[], decision: 'seen' | 'skip')}
  <ul class="grid grid-cols-3 gap-3 sm:grid-cols-5">
    {#each titles as title (titleKey(title))}
      <li class="relative">
        <button type="button" class="block w-full rounded-xl" onclick={() => (sheet = title)} aria-label={t('swipe.details', { title: title.title })}>
          <Poster src={title.posterUrl} lazy class="aspect-2/3 w-full rounded-xl" />
        </button>
        <button type="button" onclick={() => library.unhide(title, decision)} aria-label="{t('common.remove')}: {title.title}" class="absolute top-0 right-0 grid size-11 place-items-center">
          <span class="grid size-7 place-items-center rounded-full bg-black/80"><X size={15} /></span>
        </button>
      </li>
    {/each}
  </ul>
{/snippet}

<div class="mx-auto max-w-3xl space-y-12 px-5 pt-6 pb-16">
  <h1 class="text-4xl font-extrabold">{t('settings.title')}</h1>

  {#if supabaseEnabled}
    <section>
      <h2 class="mb-3 text-xl font-bold">{t('settings.account')}</h2>
      {#if user}
        <div class="flex items-end gap-4">
          {#if user.avatarUrl}<img src={user.avatarUrl} alt="" referrerpolicy="no-referrer" class="size-12 rounded-full" />{/if}
          <label class="grid flex-1 gap-2 text-sm font-medium text-muted">
            {t('settings.name')}
            <input class="field text-base text-ink" value={library.name} onchange={rename} maxlength="24" autocomplete="nickname" />
          </label>
        </div>
        <p class="mt-3 text-sm text-muted">{user.email}</p>
        <div class="mt-3 -ml-5 flex flex-wrap">
          <Button variant="ghost" size="md" onclick={signOut}>{t('settings.signout')}</Button>
          <Button variant="ghost" size="md" class="text-skip" onclick={() => (dialog = 'delete')}>{t('settings.delete')}</Button>
        </div>
      {:else}
        <p class="mb-5 max-w-prose text-muted">{t('settings.account.hint')}</p>
        <Button onclick={() => (dialog = 'signin')}>{t('settings.signin')}</Button>
      {/if}
    </section>
  {/if}

  <section>
    <h2 class="mb-1 text-xl font-bold">{t('settings.providers')}</h2>
    <p class="mb-4 text-muted">{t('setup.providers.hint')}</p>
    <ProviderPicker selected={library.providers} ontoggle={(id, on) => library.setProvider(id, on)} />
  </section>

  <section class="max-w-xs">
    <h2 class="sr-only">{t('settings.language')}</h2>
    <Choice
      label={t('settings.language')}
      bind:value={getLocale, (locale: Locale) => void setLocale(locale)}
      options={[
        { value: 'de', label: 'Deutsch' },
        { value: 'en', label: 'English' }
      ]}
    />
  </section>

  <section>
    <div class="mb-4 flex items-start justify-between gap-4">
      <div>
        <h2 class="mb-1 text-xl font-bold">{t('settings.seen')}</h2>
        <p class="text-muted">{t(library.seen.length ? 'settings.seen.hint' : 'settings.seen.empty')}</p>
      </div>
      {#if library.seen.length > 1}<Button variant="ghost" size="md" onclick={() => library.clearHidden('seen')}>{t('settings.clear')}</Button>{/if}
    </div>
    {@render hiddenGrid(library.seen, 'seen')}
  </section>

  {#if library.skipped.length}
    <section>
      <div class="mb-4 flex items-start justify-between gap-4">
        <div>
          <h2 class="mb-1 text-xl font-bold">{t('settings.skipped')}</h2>
          <p class="text-muted">{t('settings.skipped.hint')}</p>
        </div>
        {#if library.skipped.length > 1}<Button variant="ghost" size="md" onclick={() => library.clearHidden('skip')}>{t('settings.clear')}</Button>{/if}
      </div>
      {@render hiddenGrid(library.skipped, 'skip')}
    </section>
  {/if}

  <section class="text-sm text-muted">
    <h2 class="mb-1 text-xl font-bold text-ink">{t('settings.about')}</h2>
    <p class="max-w-prose">{t('settings.tmdb')}</p>
    <a class="mt-3 inline-block underline underline-offset-4 hover:text-ink" href="https://github.com/{GITHUB_REPO}" target="_blank" rel="noopener">{t('settings.source')}</a>
  </section>
</div>

{#if dialog === 'signin'}
  <SignInDialog onclose={() => (dialog = null)} />
{:else if dialog === 'delete'}
  <Dialog label={t('settings.delete')} onclose={() => (dialog = null)}>
    <div class="p-6 sm:p-8">
      <h2 class="pr-12 text-2xl font-extrabold">{t('settings.delete')}</h2>
      <p class="mt-3 mb-7 text-muted">{t('settings.delete.confirm')}</p>
      <div class="flex justify-end gap-3">
        <Button variant="ghost" onclick={() => (dialog = null)}>{t('common.cancel')}</Button>
        <Button onclick={deleteAccount} disabled={busy}>{t('settings.delete')}</Button>
      </div>
    </div>
  </Dialog>
{/if}
{#if sheet}<TitleSheet title={sheet} onclose={() => (sheet = null)} />{/if}
