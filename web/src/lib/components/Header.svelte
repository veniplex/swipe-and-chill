<script lang="ts">
  import { Gamepad2, History, Settings } from '@lucide/svelte';
  import { page } from '$app/state';
  import { getLocale, setLocale, t } from '#lib/i18n/index.ts';

  const links = [
    { href: '/', label: 'nav.play', icon: Gamepad2 },
    { href: '/matches', label: 'nav.matches', icon: History },
    { href: '/settings', label: 'nav.settings', icon: Settings }
  ] as const;
</script>

<header class="sticky top-0 z-40 bg-void/70 pt-[env(safe-area-inset-top)] backdrop-blur-xl backdrop-saturate-150">
  <div class="mx-auto flex h-14 max-w-6xl items-center gap-1 px-4 sm:px-6">
    <a href="/" aria-label="Swipe&Chill" class="mr-auto flex items-center gap-2 text-lg font-extrabold tracking-tight">
      <img src="/logo.svg" alt="" class="size-9" />
      <span class="hidden sm:inline">Swipe<span class="text-flush">&amp;</span>Chill</span>
    </a>
    <nav class="flex gap-1">
      {#each links as { href, label, icon: Icon } (href)}
        {const active = $derived(page.url.pathname === href)}
        <a
          {href}
          aria-current={active ? 'page' : undefined}
          aria-label={t(label)}
          class={['flex h-11 min-w-11 items-center justify-center gap-2 rounded-full px-3 text-sm font-semibold transition-colors', active ? 'bg-raised text-ink' : 'text-muted hover:text-ink']}
        >
          <Icon size={19} aria-hidden="true" /><span class="hidden sm:inline">{t(label)}</span>
        </a>
      {/each}
    </nav>
    <button
      type="button"
      onclick={() => setLocale(getLocale() === 'de' ? 'en' : 'de')}
      aria-label={t('nav.language')}
      class="h-11 min-w-11 rounded-full px-2 text-sm font-semibold text-muted hover:text-ink"
    >
      {getLocale().toUpperCase()}
    </button>
  </div>
</header>
