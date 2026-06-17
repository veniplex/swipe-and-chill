<script lang="ts">
  import { onMount } from 'svelte';
  import { t, locale, setLocale } from '$lib/i18n';
  import { config } from '$lib/config';
  import { currentUser } from '$lib/stores/auth';
  import { getSupabase, supabaseEnabled } from '$lib/supabase/client';
  import {
    listPermanent,
    listTemporary,
    unhidePermanent,
    unhideTemporary,
    clearPermanent,
    clearTemporary,
    itemKey,
    type HiddenItem
  } from '$lib/stores/hidden';
  import { toast } from '$lib/stores/toast';
  import type { ResultCard } from '$lib/types';
  import Button from '$lib/components/ui/Button.svelte';
  import ProviderPicker from '$lib/components/preferences/ProviderPicker.svelte';
  import DetailSheet from '$lib/components/DetailSheet.svelte';

  interface MatchRow {
    id: string;
    kind: 'final' | 'close';
    session_type: 'local' | 'room';
    items: ResultCard[];
    created_at: string;
  }

  let username = $state('');
  let providers = $state<number[]>([]);
  let history = $state<MatchRow[]>([]);
  let permanentHidden = $state<HiddenItem[]>([]);
  let tempHidden = $state<HiddenItem[]>([]);
  let detail = $state<HiddenItem | null>(null);
  let ready = $state(false); // guards auto-save effects until initial load done
  let loadedFor = ''; // user id whose profile we've already loaded

  onMount(() => {
    refreshHidden();
    if (!$currentUser) ready = true; // signed-out: nothing to fetch
  });

  // Load the signed-in profile as soon as the user is available. After a fresh
  // sign-in the auth store populates a tick after mount, so this must be
  // reactive rather than a one-shot onMount fetch — otherwise the username and
  // history never appear until a manual reload.
  $effect(() => {
    const user = $currentUser;
    if (!user || loadedFor === user.id) return;
    loadedFor = user.id;
    const sb = getSupabase();
    if (!sb) {
      ready = true;
      return;
    }
    // Seed from the auth store immediately (Google full name) so the field is
    // never blank while the profile row is fetched.
    username = user.username;
    void (async () => {
      const { data: prof } = await sb.from('profiles').select('username, language').eq('id', user.id).maybeSingle();
      if (prof?.username) username = prof.username;
      const { data: prov } = await sb.from('user_streaming_providers').select('provider_id').eq('user_id', user.id);
      providers = (prov ?? []).map((p) => p.provider_id);
      const { data: matches } = await sb
        .from('matches')
        .select('id, kind, session_type, items, created_at')
        .eq('owner_id', user.id)
        .order('created_at', { ascending: false });
      history = (matches ?? []) as MatchRow[];
      ready = true;
    })();
  });

  function refreshHidden() {
    permanentHidden = listPermanent();
    tempHidden = listTemporary();
  }

  function saved(error: unknown) {
    if (error) toast.error($t('settings.saveError'));
    else toast.success($t('settings.saved'));
  }

  // ---- Instant save (no save buttons) ----
  // Username persists when the field loses focus, not on every keystroke.
  async function saveUsername() {
    const sb = getSupabase();
    if (!sb || !$currentUser) return;
    if (username === $currentUser.username) return;
    currentUser.update((u) => (u ? { ...u, username } : u));
    const { error } = await sb.from('profiles').upsert({ id: $currentUser.id, username });
    saved(error);
  }

  // Persist providers whenever the selection changes (after initial load).
  $effect(() => {
    const ids = providers;
    if (!ready) return;
    const sb = getSupabase();
    if (!sb || !$currentUser) return;
    void (async () => {
      const del = await sb.from('user_streaming_providers').delete().eq('user_id', $currentUser!.id);
      let insErr = null;
      if (ids.length) {
        const { error } = await sb
          .from('user_streaming_providers')
          .insert(ids.map((id) => ({ user_id: $currentUser!.id, provider_id: id, region: config.defaultRegion })));
        insErr = error;
      }
      saved(del.error || insErr);
    })();
  });

  async function changeLanguage(l: 'de' | 'en') {
    setLocale(l);
    const sb = getSupabase();
    if (sb && $currentUser) {
      const { error } = await sb.from('profiles').upsert({ id: $currentUser.id, language: l });
      saved(error);
    }
  }

  async function deleteMatch(id: string) {
    const sb = getSupabase();
    if (!sb) return;
    const { error } = await sb.from('matches').delete().eq('id', id);
    if (error) {
      toast.error($t('settings.saveError'));
      return;
    }
    history = history.filter((h) => h.id !== id);
  }

  function removeHidden(item: HiddenItem) {
    unhidePermanent(itemKey(item));
    refreshHidden();
  }
  function removeTemp(item: HiddenItem) {
    unhideTemporary(itemKey(item));
    refreshHidden();
  }
  function clearAllPermanent() {
    clearPermanent();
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
  <h1 class="mb-6 text-2xl font-bold">{$t('settings.title')}</h1>

  {#if !supabaseEnabled}
    <p class="mb-6 rounded-2xl border border-[var(--color-border)] p-4 text-sm text-[var(--color-muted)]">
      Sign-in needs Supabase configured. Hidden-title management below still works.
    </p>
  {/if}

  {#if $currentUser}
    <!-- Profile -->
    <div class="glass mb-6 rounded-3xl p-5 sm:p-6">
      <h2 class="mb-4 font-bold">{$t('settings.profile')}</h2>
      <div class="flex items-center gap-4">
        {#if $currentUser.avatarUrl}
          <img
            src={$currentUser.avatarUrl}
            alt=""
            referrerpolicy="no-referrer"
            class="h-16 w-16 rounded-full object-cover"
          />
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
            onblur={saveUsername}
            maxlength="24"
            class="w-full rounded-full border border-[var(--color-border)] bg-black/30 px-4 py-2 outline-none focus:border-[var(--color-brand)]"
          />
          <p class="mt-1 text-xs text-[var(--color-faint)]">{$currentUser.email}</p>
        </div>
      </div>
      <div class="mt-4 flex items-center gap-3">
        <button onclick={signOut} class="text-sm text-[var(--color-muted)] hover:text-[var(--color-skip)]"
          >{$t('settings.signout')}</button
        >
        <div class="ml-auto flex gap-1">
          {#each ['de', 'en'] as l}
            <button
              onclick={() => changeLanguage(l as 'de' | 'en')}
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
                  {fmtDate(g.created_at)} · {g.session_type === 'room' ? 'Room' : 'Local'} ·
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

    <!-- 24h -->
    <div class="mb-6">
      <div class="mb-3 flex items-center justify-between">
        <span class="text-sm font-medium text-[var(--color-muted)]">{$t('settings.hidden.temp')} · {tempHidden.length}</span>
        <Button size="sm" variant="surface" onclick={clearTemp} disabled={tempHidden.length === 0}>
          {$t('settings.hidden.clearTemp')}
        </Button>
      </div>
      {#if tempHidden.length}
        {@render posterGrid(tempHidden, removeTemp)}
      {/if}
    </div>

    <!-- Permanent -->
    <div class="mb-3 flex items-center justify-between">
      <span class="text-sm font-medium text-[var(--color-muted)]">{$t('settings.hidden.permanent')} · {permanentHidden.length}</span>
      <Button size="sm" variant="surface" onclick={clearAllPermanent} disabled={permanentHidden.length === 0}>
        {$t('settings.hidden.clearAll')}
      </Button>
    </div>
    {#if permanentHidden.length === 0}
      <p class="text-sm text-[var(--color-faint)]">—</p>
    {:else}
      {@render posterGrid(permanentHidden, removeHidden)}
    {/if}
  </div>
</section>

{#if detail}
  <DetailSheet item={detail} onclose={() => (detail = null)} />
{/if}

{#snippet posterGrid(items: HiddenItem[], onRemove: ((i: HiddenItem) => void) | null)}
  <div class="grid grid-cols-3 gap-3 sm:grid-cols-5">
    {#each items as it (itemKey(it))}
      <div class="group relative">
        <button
          type="button"
          onclick={() => (detail = it)}
          aria-label={it.title}
          class="block w-full overflow-hidden rounded-xl border border-[var(--color-border)] transition-transform active:scale-95"
        >
          {#if it.posterUrl}
            <img src={it.posterUrl} alt={it.title} class="aspect-[2/3] w-full object-cover" loading="lazy" />
          {:else}
            <div class="flex aspect-[2/3] items-center justify-center bg-[var(--color-surface-2)] text-2xl">🎬</div>
          {/if}
        </button>
        <p class="mt-1 truncate text-[11px] text-[var(--color-muted)]">{it.title}</p>
        {#if onRemove}
          <button
            type="button"
            aria-label={$t('common.delete')}
            onclick={() => onRemove(it)}
            class="absolute right-1.5 top-1.5 flex h-7 w-7 items-center justify-center rounded-full border border-white/15 bg-black/70 text-sm backdrop-blur transition-transform active:scale-90"
          >
            ✕
          </button>
        {/if}
      </div>
    {/each}
  </div>
{/snippet}
