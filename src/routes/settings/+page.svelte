<script lang="ts">
  import { onMount } from 'svelte';
  import { t, locale, setLocale } from '$lib/i18n';
  import { config } from '$lib/config';
  import { currentUser } from '$lib/stores/auth';
  import { getSupabase, supabaseEnabled } from '$lib/supabase/client';
  import {
    listPermanent,
    getHiddenSets,
    unhidePermanent,
    clearTemporary
  } from '$lib/stores/hidden';
  import type { ResultCard } from '$lib/types';
  import Button from '$lib/components/ui/Button.svelte';
  import ProviderPicker from '$lib/components/preferences/ProviderPicker.svelte';
  import GitHubStars from '$lib/components/GitHubStars.svelte';

  interface MatchRow {
    id: string;
    kind: 'final' | 'close';
    session_type: 'local' | 'room';
    items: ResultCard[];
    created_at: string;
  }

  let username = $state('');
  let providers = $state<number[]>([]);
  let savingProfile = $state(false);
  let savingProviders = $state(false);
  let history = $state<MatchRow[]>([]);
  let permanentHidden = $state<string[]>([]);
  let tempCount = $state(0);
  let saved = $state(false);

  onMount(async () => {
    refreshHidden();
    const sb = getSupabase();
    if (!sb || !$currentUser) return;
    username = $currentUser.username;

    const { data: prof } = await sb.from('profiles').select('username').eq('id', $currentUser.id).maybeSingle();
    if (prof?.username) username = prof.username;

    const { data: prov } = await sb
      .from('user_streaming_providers')
      .select('provider_id')
      .eq('user_id', $currentUser.id);
    providers = (prov ?? []).map((p) => p.provider_id);

    const { data: matches } = await sb
      .from('matches')
      .select('id, kind, session_type, items, created_at')
      .eq('owner_id', $currentUser.id)
      .order('created_at', { ascending: false });
    history = (matches ?? []) as MatchRow[];
  });

  function refreshHidden() {
    permanentHidden = listPermanent();
    tempCount = getHiddenSets().temporary.size;
  }

  function flashSaved() {
    saved = true;
    setTimeout(() => (saved = false), 1600);
  }

  async function saveProfile() {
    const sb = getSupabase();
    if (!sb || !$currentUser) return;
    savingProfile = true;
    await sb.from('profiles').upsert({ id: $currentUser.id, username, language: $locale });
    currentUser.update((u) => (u ? { ...u, username } : u));
    savingProfile = false;
    flashSaved();
  }

  async function saveProviders() {
    const sb = getSupabase();
    if (!sb || !$currentUser) return;
    savingProviders = true;
    await sb.from('user_streaming_providers').delete().eq('user_id', $currentUser.id);
    if (providers.length) {
      await sb.from('user_streaming_providers').insert(
        providers.map((id) => ({ user_id: $currentUser!.id, provider_id: id, region: config.defaultRegion }))
      );
    }
    savingProviders = false;
    flashSaved();
  }

  async function deleteMatch(id: string) {
    const sb = getSupabase();
    if (!sb) return;
    await sb.from('matches').delete().eq('id', id);
    history = history.filter((h) => h.id !== id);
  }

  function removeHidden(key: string) {
    unhidePermanent(key);
    refreshHidden();
  }

  function clearTemp() {
    clearTemporary();
    refreshHidden();
  }

  async function signOut() {
    const sb = getSupabase();
    if (!sb) return;
    await sb.auth.signOut();
    location.href = '/';
  }

  function hiddenLink(key: string): string {
    const [type, id] = key.split(':');
    return `https://www.themoviedb.org/${type}/${id}`;
  }

  function fmtDate(iso: string): string {
    return new Date(iso).toLocaleString($locale === 'de' ? 'de-DE' : 'en-US', {
      day: '2-digit',
      month: 'short',
      hour: '2-digit',
      minute: '2-digit'
    });
  }
</script>

<svelte:head><title>Swipe&Chill — {$t('settings.title')}</title></svelte:head>

<section class="mx-auto max-w-3xl py-6">
  <div class="mb-6 flex items-center justify-between">
    <h1 class="text-2xl font-bold">{$t('settings.title')}</h1>
    {#if saved}<span class="text-sm text-[var(--color-match)]">✓ {$t('common.save')}</span>{/if}
  </div>

  {#if !supabaseEnabled}
    <p class="mb-6 rounded-2xl border border-[var(--color-border)] p-4 text-sm text-[var(--color-muted)]">
      Sign-in needs Supabase configured. Hidden-title management below still works.
    </p>
  {/if}

  <!-- Profile -->
  {#if $currentUser}
    <div class="glass mb-6 rounded-3xl p-5 sm:p-6">
      <h2 class="mb-4 font-bold">{$t('settings.profile')}</h2>
      <div class="flex items-center gap-4">
        {#if $currentUser.avatarUrl}
          <img src={$currentUser.avatarUrl} alt="" class="h-16 w-16 rounded-full object-cover" />
        {:else}
          <span class="flex h-16 w-16 items-center justify-center rounded-full bg-[var(--color-brand)] text-2xl font-bold"
            >{username.slice(0, 1).toUpperCase()}</span
          >
        {/if}
        <div class="flex-1">
          <label class="mb-1 block text-xs text-[var(--color-faint)]" for="username">{$t('settings.username')}</label>
          <input
            id="username"
            bind:value={username}
            maxlength="24"
            class="w-full rounded-full border border-[var(--color-border)] bg-black/30 px-4 py-2 outline-none focus:border-[var(--color-brand)]"
          />
          <p class="mt-1 text-xs text-[var(--color-faint)]">{$currentUser.email}</p>
        </div>
      </div>
      <div class="mt-4 flex items-center gap-3">
        <Button size="sm" onclick={saveProfile} disabled={savingProfile}>{$t('common.save')}</Button>
        <button onclick={signOut} class="text-sm text-[var(--color-muted)] hover:text-[var(--color-skip)]"
          >{$t('settings.signout')}</button
        >
        <div class="ml-auto flex gap-1">
          {#each ['de', 'en'] as l}
            <button
              onclick={() => setLocale(l as 'de' | 'en')}
              class="rounded-full px-3 py-1 text-xs font-semibold uppercase {$locale === l
                ? 'bg-[var(--color-brand)] text-white'
                : 'text-[var(--color-muted)]'}">{l}</button
            >
          {/each}
        </div>
      </div>
    </div>

    <!-- Providers -->
    <div class="glass mb-6 rounded-3xl p-5 sm:p-6">
      <h2 class="mb-1 font-bold">{$t('settings.providers')}</h2>
      <p class="mb-4 text-sm text-[var(--color-muted)]">{$t('pref.providers.sub')}</p>
      <ProviderPicker bind:selected={providers} />
      <div class="mt-4">
        <Button size="sm" onclick={saveProviders} disabled={savingProviders}>{$t('common.save')}</Button>
      </div>
    </div>

    <!-- History -->
    <div class="glass mb-6 rounded-3xl p-5 sm:p-6">
      <h2 class="mb-4 font-bold">{$t('settings.history')}</h2>
      {#if history.length === 0}
        <p class="text-sm text-[var(--color-muted)]">{$t('settings.empty.history')}</p>
      {:else}
        <div class="space-y-4">
          {#each history as g (g.id)}
            <div class="rounded-2xl border border-[var(--color-border)] p-3">
              <div class="mb-2 flex items-center justify-between text-xs text-[var(--color-faint)]">
                <span>
                  {fmtDate(g.created_at)} ·
                  {g.session_type === 'room' ? 'Room' : 'Local'} ·
                  {g.kind === 'final' ? $t('result.match.title') : $t('result.close.title')}
                </span>
                <button onclick={() => deleteMatch(g.id)} class="hover:text-[var(--color-skip)]"
                  >{$t('common.delete')}</button
                >
              </div>
              <div class="flex gap-2 overflow-x-auto no-scrollbar">
                {#each g.items as it (it.id)}
                  <a href={it.tmdbUrl} target="_blank" rel="noopener noreferrer" class="w-20 shrink-0">
                    {#if it.posterUrl}
                      <img src={it.posterUrl} alt={it.title} class="aspect-[2/3] w-full rounded-lg object-cover" loading="lazy" />
                    {/if}
                    <p class="mt-1 truncate text-[11px] text-[var(--color-muted)]">{it.title}</p>
                  </a>
                {/each}
              </div>
            </div>
          {/each}
        </div>
      {/if}
    </div>
  {/if}

  <!-- Hidden titles (works for everyone) -->
  <div class="glass mb-6 rounded-3xl p-5 sm:p-6">
    <h2 class="mb-4 font-bold">{$t('settings.hidden')}</h2>

    <div class="mb-4 flex items-center justify-between">
      <span class="text-sm text-[var(--color-muted)]">{$t('settings.hidden.temp')} · {tempCount}</span>
      <Button size="sm" variant="surface" onclick={clearTemp} disabled={tempCount === 0}>
        {$t('settings.hidden.clearTemp')}
      </Button>
    </div>

    <p class="mb-2 text-sm text-[var(--color-muted)]">{$t('settings.hidden.permanent')}</p>
    {#if permanentHidden.length === 0}
      <p class="text-sm text-[var(--color-faint)]">—</p>
    {:else}
      <ul class="space-y-2">
        {#each permanentHidden as key (key)}
          <li class="flex items-center justify-between rounded-xl border border-[var(--color-border)] px-3 py-2 text-sm">
            <a href={hiddenLink(key)} target="_blank" rel="noopener noreferrer" class="font-mono text-[var(--color-muted)] hover:text-[var(--color-text)]">
              {key}
            </a>
            <button onclick={() => removeHidden(key)} class="text-[var(--color-muted)] hover:text-[var(--color-skip)]">✕</button>
          </li>
        {/each}
      </ul>
    {/if}
  </div>

  <div class="flex justify-center pb-10"><GitHubStars /></div>
</section>
