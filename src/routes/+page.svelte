<script lang="ts">
  import { goto } from '$app/navigation';
  import { t } from '$lib/i18n';
  import { config } from '$lib/config';
  import { createLocalGame } from '$lib/stores/localGame';
  import { getParticipantToken, getGuestName, setHostToken } from '$lib/stores/guest';
  import { currentUser } from '$lib/stores/auth';
  import { supabaseEnabled } from '$lib/supabase/client';
  import Button from '$lib/components/ui/Button.svelte';
  import GitHubStars from '$lib/components/GitHubStars.svelte';

  let mode = $state<'idle' | 'local' | 'join'>('idle');
  let players = $state(2);
  let joinCode = $state('');
  let creating = $state(false);
  let joinError = $state('');

  function startLocal() {
    const game = createLocalGame(players, { providers: [], region: config.defaultRegion });
    goto(`/match/${game.sessionId}`);
  }

  async function createRoom() {
    creating = true;
    try {
      const hostToken = getParticipantToken();
      const res = await fetch('/api/room/create', {
        method: 'POST',
        headers: { 'content-type': 'application/json' },
        body: JSON.stringify({
          hostToken,
          displayName: $currentUser?.username || getGuestName() || 'Host'
        })
      });
      if (!res.ok) throw new Error('create failed');
      const { code } = await res.json();
      setHostToken(code, hostToken);
      goto(`/room/${code}`);
    } catch {
      creating = false;
      joinError = $t('error.generic');
    }
  }

  function joinRoom(e: Event) {
    e.preventDefault();
    const code = joinCode.trim().toUpperCase();
    if (code.length < 4) {
      joinError = '';
      return;
    }
    goto(`/room/${code}`);
  }
</script>

<svelte:head>
  <title>Swipe&Chill — find tonight's film, together</title>
</svelte:head>

<section class="flex min-h-[calc(100dvh-4rem)] flex-col justify-center py-8">
  <div class="mx-auto w-full max-w-2xl text-center">
    <p class="mb-3 text-sm font-medium uppercase tracking-[0.2em] text-[var(--color-faint)]">
      Fun · Cinematic · Fast
    </p>
    <h1 class="text-4xl font-extrabold leading-[1.05] tracking-tight sm:text-6xl">
      Swipe<span class="text-gradient">&amp;</span>Chill
    </h1>
    <p class="mx-auto mt-4 max-w-md text-balance text-[var(--color-muted)] sm:text-lg">
      {$t('app.tagline')}
    </p>
  </div>

  <div class="mx-auto mt-10 grid w-full max-w-3xl gap-4 sm:grid-cols-2">
    <!-- Local -->
    <div
      class="glass flex flex-col rounded-3xl p-5 transition-transform duration-300 sm:p-6"
    >
      <div class="mb-1 text-2xl">🎬</div>
      <h2 class="text-lg font-bold">{$t('home.local')}</h2>
      <p class="mb-4 mt-1 flex-1 text-sm text-[var(--color-muted)]">{$t('home.local.desc')}</p>

      {#if mode === 'local'}
        <div class="mb-4 flex items-center justify-between rounded-2xl bg-black/30 p-3">
          <span class="text-sm font-medium">{$t('common.players')}</span>
          <div class="flex items-center gap-3">
            <button
              type="button"
              class="flex h-9 w-9 items-center justify-center rounded-full bg-white/10 text-xl active:scale-90 disabled:opacity-30"
              onclick={() => (players = Math.max(1, players - 1))}
              disabled={players <= 1}
              aria-label="fewer">–</button
            >
            <span class="w-6 text-center text-lg font-bold tabular-nums">{players}</span>
            <button
              type="button"
              class="flex h-9 w-9 items-center justify-center rounded-full bg-white/10 text-xl active:scale-90 disabled:opacity-30"
              onclick={() => (players = Math.min(config.maxLocalPlayers, players + 1))}
              disabled={players >= config.maxLocalPlayers}
              aria-label="more">+</button
            >
          </div>
        </div>
        <Button full size="lg" onclick={startLocal}>{$t('common.start')} →</Button>
      {:else}
        <Button full variant="surface" onclick={() => (mode = 'local')}>{$t('home.local')}</Button>
      {/if}
    </div>

    <!-- Room -->
    <div class="glass flex flex-col rounded-3xl p-5 sm:p-6">
      <div class="mb-1 text-2xl">🛋️</div>
      <h2 class="text-lg font-bold">{$t('home.create')}</h2>
      <p class="mb-4 mt-1 flex-1 text-sm text-[var(--color-muted)]">{$t('home.create.desc')}</p>

      <div class="space-y-3">
        <Button full size="lg" onclick={createRoom} disabled={creating || !supabaseEnabled}>
          {creating ? $t('common.loading') : $t('home.create')}
        </Button>

        {#if mode === 'join'}
          <form onsubmit={joinRoom} class="flex gap-2">
            <input
              bind:value={joinCode}
              placeholder={$t('home.join.placeholder')}
              maxlength="6"
              class="w-full rounded-full border border-[var(--color-border)] bg-black/30 px-4 py-2.5 text-center font-mono uppercase tracking-widest outline-none placeholder:tracking-normal focus:border-[var(--color-brand)]"
              aria-label={$t('home.join')}
            />
            <Button type="submit" variant="surface">{$t('home.join.cta')}</Button>
          </form>
        {:else}
          <button
            type="button"
            onclick={() => (mode = 'join')}
            class="w-full text-sm text-[var(--color-muted)] underline-offset-4 hover:text-[var(--color-text)] hover:underline"
          >
            {$t('home.join')} →
          </button>
        {/if}
      </div>
    </div>
  </div>

  {#if joinError}
    <p class="mt-4 text-center text-sm text-[var(--color-skip)]">{joinError}</p>
  {/if}
  {#if !supabaseEnabled}
    <p class="mt-4 text-center text-xs text-[var(--color-faint)]">
      Rooms need Supabase configured — local play works right now.
    </p>
  {/if}

  <div class="mt-10 flex justify-center sm:hidden">
    <GitHubStars />
  </div>
</section>
