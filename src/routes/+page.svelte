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
  import PosterBackground from '$lib/components/PosterBackground.svelte';

  let joinCode = $state('');
  let creating = $state(false);
  let error = $state('');

  function startLocal() {
    const game = createLocalGame({ providers: [], region: config.defaultRegion });
    goto(`/match/${game.sessionId}`);
  }

  function surprise() {
    const game = createLocalGame({ providers: [], region: config.defaultRegion }, 1, true);
    goto(`/match/${game.sessionId}?surprise=1`);
  }

  async function createRoom() {
    creating = true;
    error = '';
    try {
      const hostToken = getParticipantToken();
      const res = await fetch('/api/room/create', {
        method: 'POST',
        headers: { 'content-type': 'application/json' },
        body: JSON.stringify({ hostToken, displayName: $currentUser?.username || getGuestName() || 'Host' })
      });
      if (res.status === 503) throw new Error('Räume sind noch nicht konfiguriert.');
      if (!res.ok) {
        const body = await res.json().catch(() => null);
        throw new Error(body?.message || $t('error.generic'));
      }
      const { code } = await res.json();
      setHostToken(code, hostToken);
      goto(`/room/${code}`);
    } catch (e) {
      creating = false;
      error = e instanceof Error ? e.message : $t('error.generic');
    }
  }

  function joinRoom(e: Event) {
    e.preventDefault();
    const code = joinCode.trim().toUpperCase();
    if (code.length >= 4) goto(`/room/${code}`);
  }
</script>

<svelte:head>
  <title>Swipe&Chill — find tonight's film, together</title>
</svelte:head>

<PosterBackground />

<section class="relative z-10 flex min-h-[calc(100dvh-var(--nav-h))] flex-col justify-center py-8">
  <div class="mx-auto w-full max-w-md">
    <div class="text-center">
      <h1 class="text-5xl font-extrabold leading-[1.02] tracking-tight sm:text-6xl">
        Swipe<span class="text-gradient">&amp;</span>Chill
      </h1>
      <p class="mx-auto mt-3 max-w-sm text-balance text-[var(--color-muted)] sm:text-lg">
        {$t('app.tagline')}
      </p>
    </div>

    <!-- Primary: start instantly on this device -->
    <div class="mt-9 space-y-3">
      <Button full size="lg" onclick={startLocal}>{$t('home.local')} →</Button>
      <Button full size="lg" variant="surface" onclick={surprise}>🎲 {$t('home.surprise')}</Button>
    </div>

    <!-- Divider -->
    <div class="my-7 flex items-center gap-3 text-xs uppercase tracking-widest text-[var(--color-faint)]">
      <span class="h-px flex-1 bg-[var(--color-border)]"></span>
      {$t('home.friends')}
      <span class="h-px flex-1 bg-[var(--color-border)]"></span>
    </div>

    <!-- Rooms: create + always-visible join field -->
    <div class="space-y-3">
      <Button full variant="surface" onclick={createRoom} disabled={creating || !supabaseEnabled}>
        {creating ? $t('common.loading') : $t('home.create')}
      </Button>

      <form onsubmit={joinRoom} class="flex gap-2">
        <input
          bind:value={joinCode}
          placeholder={$t('home.join.placeholder')}
          maxlength="6"
          class="w-full rounded-full border border-[var(--color-border)] bg-black/30 px-4 py-2.5 text-center font-mono uppercase tracking-widest outline-none placeholder:tracking-normal focus:border-[var(--color-brand)]"
          aria-label={$t('home.join')}
        />
        <Button type="submit" variant="ghost" disabled={joinCode.trim().length < 4}>{$t('home.join.cta')}</Button>
      </form>
    </div>

    {#if error}
      <p class="mt-4 text-center text-sm text-[var(--color-skip)]">{error}</p>
    {/if}
    {#if !supabaseEnabled}
      <p class="mt-4 text-center text-xs text-[var(--color-faint)]">
        Rooms need Supabase configured — local play works right now.
      </p>
    {/if}

    <div class="mt-9 flex justify-center sm:hidden">
      <GitHubStars />
    </div>
  </div>
</section>
