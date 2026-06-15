<script lang="ts">
  import '../app.css';
  import { onMount } from 'svelte';
  import { page } from '$app/stores';
  import { invalidateAll } from '$app/navigation';
  import { injectAnalytics } from '@vercel/analytics/sveltekit';
  import { injectSpeedInsights } from '@vercel/speed-insights/sveltekit';
  import { currentUser } from '$lib/stores/auth';
  import { getSupabase } from '$lib/supabase/client';
  import TopBar from '$lib/components/TopBar.svelte';

  let { data, children } = $props();

  injectAnalytics();
  injectSpeedInsights();

  // Sync server-resolved user into the client store.
  $effect(() => {
    currentUser.set(data.user ?? null);
  });

  onMount(() => {
    const sb = getSupabase();
    if (!sb) return;
    const {
      data: { subscription }
    } = sb.auth.onAuthStateChange((_event, session) => {
      // When auth changes on the client, re-run server load to refresh user.
      if (session?.user?.id !== data.user?.id) invalidateAll();
    });
    return () => subscription.unsubscribe();
  });

  // Hide the top bar inside immersive views (swipe + match result) for fullscreen.
  let immersive = $derived(
    $page.url.pathname.startsWith('/match') || $page.url.pathname.startsWith('/result')
  );
</script>

{#if !immersive}
  <TopBar />
{/if}

<main class="mx-auto w-full max-w-6xl px-4 sm:px-6">
  {@render children()}
</main>
