<script lang="ts">
  import '../app.css';
  import { onMount } from 'svelte';
  import { invalidateAll } from '$app/navigation';
  import { injectAnalytics } from '@vercel/analytics/sveltekit';
  import { injectSpeedInsights } from '@vercel/speed-insights/sveltekit';
  import { currentUser } from '$lib/stores/auth';
  import { getSupabase } from '$lib/supabase/client';
  import { preloadPosters } from '$lib/stores/posters';
  import TopBar from '$lib/components/TopBar.svelte';
  import Toast from '$lib/components/Toast.svelte';
  import PosterBackground from '$lib/components/PosterBackground.svelte';

  let { data, children } = $props();

  injectAnalytics();
  injectSpeedInsights();

  // Sync server-resolved user into the client store.
  $effect(() => {
    currentUser.set(data.user ?? null);
  });

  onMount(() => {
    preloadPosters();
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
</script>

<!-- Subtle TMDB poster wall behind every page. -->
<PosterBackground />

<!-- Nav bar is always visible so there is always a way home. -->
<TopBar />

<main class="mx-auto w-full max-w-6xl px-4 sm:px-6">
  {@render children()}
</main>

<Toast />
