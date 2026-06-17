<script lang="ts">
  import '../app.css';
  import { onMount } from 'svelte';
  import { invalidateAll } from '$app/navigation';
  import { injectAnalytics } from '@vercel/analytics/sveltekit';
  import { injectSpeedInsights } from '@vercel/speed-insights/sveltekit';
  import { currentUser } from '$lib/stores/auth';
  import { getSupabase } from '$lib/supabase/client';
  import { preloadAll } from '$lib/stores/posters';
  import TopBar from '$lib/components/TopBar.svelte';
  import Toast from '$lib/components/Toast.svelte';
  import PosterBackground from '$lib/components/PosterBackground.svelte';

  let { data, children } = $props();
  let scrolled = $state(false);
  function onMainScroll(e: Event) {
    scrolled = (e.currentTarget as HTMLElement).scrollTop > 4;
  }

  injectAnalytics();
  injectSpeedInsights();

  // Sync server-resolved user into the client store.
  $effect(() => {
    currentUser.set(data.user ?? null);
  });

  onMount(() => {
    // Warm trending posters (background + loading carousel) and provider logos
    // up front so every screen after the home page renders without waiting.
    preloadAll();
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

<!-- Subtle TMDB poster wall behind every page (fixed, -z-10). -->
<PosterBackground />

<!-- Fixed-height app shell: only <main> scrolls, and only when needed. -->
<div class="flex h-[100dvh] flex-col overflow-hidden">
  <TopBar {scrolled} />
  <main class="min-h-0 flex-1 overflow-y-auto no-scrollbar" onscroll={onMainScroll} style="padding-bottom: env(safe-area-inset-bottom, 0px)">
    <div class="mx-auto h-full w-full max-w-6xl px-4 sm:px-6">
      {@render children()}
    </div>
  </main>
</div>

<Toast />
