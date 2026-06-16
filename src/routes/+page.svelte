<script lang="ts">
  import { goto } from '$app/navigation';
  import { t } from '$lib/i18n';
  import { config } from '$lib/config';
  import { createLocalGame } from '$lib/stores/localGame';
  import { getParticipantToken, getGuestName, setHostToken, getLastRoom, setLastRoom, clearLastRoom } from '$lib/stores/guest';
  import { currentUser } from '$lib/stores/auth';
  import { supabaseEnabled } from '$lib/supabase/client';
  import Button from '$lib/components/ui/Button.svelte';
  import GitHubStars from '$lib/components/GitHubStars.svelte';

  let joinCode = $state('');
  let creating = $state(false);
  let error = $state('');
  let lastRoom = $state<string | null>(null);

  $effect(() => {
    lastRoom = getLastRoom();
  });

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
      setLastRoom(code);
      goto(`/room/${code}`);
    } catch (e) {
      creating = false;
      error = e instanceof Error ? e.message : $t('error.generic');
    }
  }

  const CODE_LENGTH = 6;
  let trimmedCode = $derived(joinCode.trim());
  let codeComplete = $derived(trimmedCode.length === CODE_LENGTH);

  $effect(() => {
    if (codeComplete) {
      setLastRoom(trimmedCode.toUpperCase());
      goto(`/room/${trimmedCode.toUpperCase()}`);
    }
  });

  function joinRoom(e: Event) {
    e.preventDefault();
    if (codeComplete) {
      setLastRoom(trimmedCode.toUpperCase());
      goto(`/room/${trimmedCode.toUpperCase()}`);
    }
  }

  function retryCreate() {
    error = '';
    createRoom();
  }
</script>

<svelte:head>
  <title>Swipe&Chill — find tonight's film, together</title>
</svelte:head>

<section class="flex min-h-[calc(100dvh-var(--nav-h))] flex-col items-center justify-center px-5 py-10">

  <!-- Wordmark -->
  <div class="animate-enter text-center" style="--delay: 0ms">
    <h1 class="wordmark text-6xl font-extrabold leading-[1.02] tracking-[-0.04em] sm:text-7xl">
      Swipe<span class="glow-mark">&amp;</span>Chill
    </h1>
    <p class="mt-3 text-balance text-[var(--color-muted)] sm:text-lg">
      {$t('app.tagline')}
    </p>
  </div>

  <!-- Solo island -->
  <div class="animate-enter mt-8 w-full max-w-sm" style="--delay: 120ms">
    <div class="island-outer">
      <div class="island-inner space-y-2.5 p-4">
        <div class="space-y-1.5">
          <Button full size="lg" onclick={startLocal}>{$t('home.local')} →</Button>
          <p class="text-center text-xs text-[var(--color-muted)]">{$t('home.local.desc')}</p>
        </div>
        <Button full size="lg" variant="surface" onclick={surprise}>🎲 {$t('home.surprise')}</Button>
      </div>
    </div>
  </div>

  <!-- Divider -->
  <div class="animate-enter my-5 flex w-full max-w-sm items-center gap-3" style="--delay: 200ms">
    <span class="h-px flex-1 bg-[var(--color-border)]"></span>
    <span class="text-[10px] font-medium uppercase tracking-[0.2em] text-[var(--color-faint)]">{$t('home.friends')}</span>
    <span class="h-px flex-1 bg-[var(--color-border)]"></span>
  </div>

  <!-- Multiplayer island -->
  <div class="animate-enter w-full max-w-sm" style="--delay: 280ms">
    <div class="island-outer">
      <div class="island-inner space-y-3 p-4">
        <div class="space-y-1.5">
          <Button full variant="surface" onclick={createRoom} disabled={creating || !supabaseEnabled}>
            {creating ? $t('common.loading') : $t('home.create')}
          </Button>
          <p class="text-center text-xs text-[var(--color-muted)]">{$t('home.create.desc')}</p>
          {#if !supabaseEnabled}
            <p class="text-center text-xs text-[var(--color-muted)]">
              Rooms need Supabase configured — local play works right now.
            </p>
          {/if}
        </div>

        <form onsubmit={joinRoom} class="flex gap-2">
          <div class="relative w-full">
            <input
              bind:value={joinCode}
              placeholder={$t('home.join.placeholder')}
              maxlength="6"
              inputmode="text"
              autocapitalize="characters"
              class="join-input w-full rounded-full border border-[var(--color-border)] bg-black/30 px-4 py-2.5 text-center font-mono uppercase tracking-widest outline-none placeholder:tracking-normal placeholder:text-[var(--color-faint)] focus:border-[var(--color-brand)]"
              aria-label={$t('home.join')}
            />
            {#if trimmedCode.length > 0 && !codeComplete}
              <span
                class="pointer-events-none absolute right-4 top-1/2 -translate-y-1/2 font-mono text-xs text-[var(--color-faint)]"
                aria-hidden="true"
              >
                {trimmedCode.length}/{CODE_LENGTH}
              </span>
            {/if}
          </div>
          <Button type="submit" variant="ghost" disabled={!codeComplete}>{$t('home.join.cta')}</Button>
        </form>

        {#if lastRoom && !error && supabaseEnabled}
          <div class="flex items-center justify-center gap-2">
            <button
              onclick={() => goto(`/room/${lastRoom}`)}
              class="rejoin-pill flex items-center gap-1.5 rounded-full border border-[var(--color-border)] px-3 py-1.5 text-xs text-[var(--color-muted)]"
            >
              <span aria-hidden="true">↩</span>
              {$t('home.rejoin', { code: lastRoom })}
            </button>
            <button
              onclick={() => { clearLastRoom(); lastRoom = null; }}
              class="text-[var(--color-faint)] transition-[color] duration-150 ease-out hover:text-[var(--color-muted)]"
              aria-label={$t('home.rejoin.dismiss')}
            >
              <svg width="12" height="12" viewBox="0 0 12 12" fill="none" aria-hidden="true">
                <path d="M1 1l10 10M11 1L1 11" stroke="currentColor" stroke-width="1.5" stroke-linecap="round"/>
              </svg>
            </button>
          </div>
        {/if}

        {#if error}
          <div class="flex flex-col items-center gap-2">
            <p class="text-center text-sm text-[var(--color-skip)]">{error}</p>
            <Button size="sm" variant="surface" onclick={retryCreate} disabled={creating}>
              {$t('error.retry')}
            </Button>
          </div>
        {/if}
      </div>
    </div>
  </div>

  <div class="animate-enter mt-8 flex justify-center sm:hidden" style="--delay: 340ms">
    <GitHubStars />
  </div>
</section>

<style>
  /* ── Wordmark glow ── */
  .glow-mark {
    background: linear-gradient(135deg, var(--color-brand), var(--color-brand-2, var(--color-brand)));
    -webkit-background-clip: text;
    -webkit-text-fill-color: transparent;
    background-clip: text;
    animation: glowPulse 4s ease-in-out infinite;
  }

  @keyframes glowPulse {
    0%, 100% { filter: drop-shadow(0 0 8px color-mix(in srgb, var(--color-brand) 60%, transparent)); }
    50%       { filter: drop-shadow(0 0 20px color-mix(in srgb, var(--color-brand) 80%, transparent)); }
  }

  /* ── Double-bezel islands ── */
  .island-outer {
    border-radius: 1.75rem;
    border: 1px solid rgba(255, 255, 255, 0.07);
    background: rgba(255, 255, 255, 0.025);
    padding: 6px;
  }

  .island-inner {
    border-radius: 1.375rem;
    background: var(--color-surface);
    box-shadow: inset 0 1px 0 rgba(255, 255, 255, 0.06);
  }

  /* ── Join input brand focus glow ── */
  .join-input:focus {
    box-shadow: 0 0 0 3px color-mix(in srgb, var(--color-brand) 18%, transparent);
    transition: border-color 180ms cubic-bezier(0.23, 1, 0.32, 1),
                box-shadow 180ms cubic-bezier(0.23, 1, 0.32, 1);
  }

  /* ── Rejoin pill ── */
  .rejoin-pill {
    transition: border-color 180ms cubic-bezier(0.23, 1, 0.32, 1),
                color 180ms cubic-bezier(0.23, 1, 0.32, 1);
  }
  .rejoin-pill:hover {
    border-color: rgba(255, 255, 255, 0.2);
    color: var(--color-text);
  }

  /* ── Entrance animation ── */
  .animate-enter {
    animation: fadeUpBlur 0.65s cubic-bezier(0.23, 1, 0.32, 1) both;
    animation-delay: var(--delay, 0ms);
  }

  @keyframes fadeUpBlur {
    from {
      opacity: 0;
      transform: translateY(18px);
      filter: blur(6px);
    }
    to {
      opacity: 1;
      transform: translateY(0);
      filter: blur(0);
    }
  }

  @media (prefers-reduced-motion: reduce) {
    .animate-enter { animation: none; }
    .glow-mark { animation: none; }
  }
</style>
