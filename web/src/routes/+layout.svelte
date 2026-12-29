<script lang="ts">
  import '../app.css';
  import { onMount } from 'svelte';
  import { fly } from 'svelte/transition';
  import { inject } from '@vercel/analytics';
  import { injectSpeedInsights } from '@vercel/speed-insights';
  import { dev } from '$app/env';
  import { library } from '#lib/client/library.svelte.ts';
  import { toast } from '#lib/client/toast.svelte.ts';
  import { t } from '#lib/i18n/index.ts';
  import Header from '#lib/components/Header.svelte';

  let { data, children } = $props();
  const userId = $derived(data.user?.id);

  onMount(() => {
    library.onSyncError = () => toast.error(t('error.sync'));
    if (!dev) {
      navigator.serviceWorker?.register('/service-worker.js', { type: 'module' });
      inject();
      injectSpeedInsights();
    }
  });

  // Runs on load and whenever somebody signs in or out.
  $effect(() => {
    void userId;
    void library.attach(data.user ? { id: data.user.id, name: data.user.name } : null);
  });
</script>

<svelte:document onvisibilitychange={() => document.visibilityState === 'visible' && library.refresh()} />
<svelte:head><title>Swipe&Chill</title></svelte:head>

<Header />
<main>{@render children()}</main>

<div class="pointer-events-none fixed inset-x-0 bottom-0 z-50 flex justify-center p-5" role="status">
  {#if toast.current}
    {#key toast.current.id}
      <p
        transition:fly={{ y: 16, duration: 200 }}
        class={['rounded-full px-5 py-3 text-sm font-semibold', toast.current.kind === 'error' ? 'bg-skip text-black' : 'bg-ink text-black']}
      >
        {toast.current.text}
      </p>
    {/key}
  {/if}
</div>
