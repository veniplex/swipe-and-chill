<script lang="ts">
  import { t, locale, toggleLocale } from '$lib/i18n';
  import { currentUser } from '$lib/stores/auth';
  import { getSupabase, supabaseEnabled } from '$lib/supabase/client';
  import { config } from '$lib/config';
  import { toast } from '$lib/stores/toast';
  import GitHubStars from './GitHubStars.svelte';

  interface Props { scrolled?: boolean; }
  let { scrolled = false }: Props = $props();
  let signingIn = $state(false);

  async function signIn() {
    const sb = getSupabase();
    if (!sb) return;
    signingIn = true;
    try {
      // On success the browser navigates away to Google, so this promise only
      // resolves here when the handoff itself fails — surface that and recover.
      const { error } = await sb.auth.signInWithOAuth({
        provider: 'google',
        options: { redirectTo: `${config.siteUrl}/auth/callback` }
      });
      if (error) {
        toast.error($t('nav.login.error'));
        signingIn = false;
      }
    } catch {
      toast.error($t('nav.login.error'));
      signingIn = false;
    }
  }
</script>

<header
  class="z-40 shrink-0 transition-all duration-300 {scrolled ? 'border-b border-[var(--color-border)]' : ''}"
  class:nav-glass={scrolled}
  style:background={scrolled ? undefined : 'transparent'}
  style:backdrop-filter={scrolled ? undefined : 'none'}
  style="padding-top: env(safe-area-inset-top, 0px)"
>
  <div
    class="mx-auto flex h-[var(--nav-h)] max-w-6xl items-center justify-between px-4 sm:px-6"
  >
    <a href="/" class="flex items-center gap-2" aria-label="Swipe&Chill home">
      <span class="text-lg font-extrabold tracking-tight">
        Swipe<span class="text-gradient">&amp;</span>Chill
      </span>
    </a>

    <div class="flex items-center gap-2">
      <div class="hidden sm:block"><GitHubStars /></div>

      <button
        type="button"
        onclick={toggleLocale}
        class="flex h-9 items-center rounded-full border border-[var(--color-border)] bg-[var(--color-surface-2)] px-3 text-xs font-semibold uppercase text-[var(--color-muted)] transition-colors hover:text-[var(--color-text)]"
        aria-label="Toggle language"
      >
        {$locale}
      </button>

      {#if $currentUser}
        <a
          href="/settings"
          class="flex h-9 items-center gap-2 rounded-full border border-[var(--color-border)] bg-[var(--color-surface-2)] py-1 pl-1 pr-3 transition-colors hover:border-white/25"
        >
          {#if $currentUser.avatarUrl}
            <img
              src={$currentUser.avatarUrl}
              alt=""
              referrerpolicy="no-referrer"
              class="h-7 w-7 rounded-full object-cover"
            />
          {:else}
            <span
              class="flex h-7 w-7 items-center justify-center rounded-full bg-[var(--color-brand)] text-xs font-bold text-white"
              >{$currentUser.username.slice(0, 1).toUpperCase()}</span
            >
          {/if}
          <span class="max-w-[8rem] truncate text-sm font-medium">{$currentUser.username}</span>
        </a>
      {:else if supabaseEnabled}
        <button
          type="button"
          onclick={signIn}
          disabled={signingIn}
          class="inline-flex h-9 items-center gap-2 rounded-full bg-white px-3 text-sm font-semibold text-gray-900 transition-transform active:scale-95 disabled:opacity-70"
          aria-busy={signingIn}
        >
          {#if signingIn}
            <svg class="spin" width="16" height="16" viewBox="0 0 24 24" fill="none" aria-hidden="true">
              <circle cx="12" cy="12" r="9" stroke="currentColor" stroke-width="2.5" stroke-opacity="0.25" />
              <path d="M21 12a9 9 0 0 0-9-9" stroke="currentColor" stroke-width="2.5" stroke-linecap="round" />
            </svg>
            <span class="hidden sm:inline">{$t('nav.login.loading')}</span>
          {:else}
            <svg width="16" height="16" viewBox="0 0 24 24" aria-hidden="true">
              <path
                fill="#4285F4"
                d="M22.56 12.25c0-.78-.07-1.53-.2-2.25H12v4.26h5.92a5.06 5.06 0 01-2.2 3.32v2.77h3.57c2.08-1.92 3.27-4.74 3.27-8.1z"
              />
              <path
                fill="#34A853"
                d="M12 23c2.97 0 5.46-.98 7.28-2.66l-3.57-2.77c-.99.66-2.26 1.06-3.71 1.06-2.86 0-5.29-1.93-6.16-4.53H2.18v2.84A11 11 0 0012 23z"
              />
              <path
                fill="#FBBC05"
                d="M5.84 14.1a6.6 6.6 0 010-4.2V7.06H2.18a11 11 0 000 9.88l3.66-2.84z"
              />
              <path
                fill="#EA4335"
                d="M12 5.38c1.62 0 3.06.56 4.21 1.64l3.15-3.15C17.45 2.09 14.97 1 12 1A11 11 0 002.18 7.06l3.66 2.84C6.71 7.31 9.14 5.38 12 5.38z"
              />
            </svg>
            <span class="hidden sm:inline">{$t('nav.login')}</span>
          {/if}
        </button>
      {/if}
    </div>
  </div>
</header>

<style>
  .spin {
    animation: spin 0.7s linear infinite;
  }
  @keyframes spin {
    to {
      transform: rotate(360deg);
    }
  }
  @media (prefers-reduced-motion: reduce) {
    .spin {
      animation-duration: 1.4s;
    }
  }
</style>
