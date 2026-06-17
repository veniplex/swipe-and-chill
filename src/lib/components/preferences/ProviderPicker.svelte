<script lang="ts">
  import { onMount } from 'svelte';
  import { locale } from '$lib/i18n';
  import { config } from '$lib/config';
  import { streamingProviders, preloadProviders, type StreamingProvider } from '$lib/stores/posters';

  interface Props {
    selected: number[];
    region?: string;
  }
  let { selected = $bindable(), region = config.defaultRegion }: Props = $props();

  // Use the cache warmed on the home page when present; otherwise fetch on mount.
  let providers = $state<StreamingProvider[]>($streamingProviders);
  let loading = $state($streamingProviders.length === 0);

  onMount(async () => {
    if (providers.length > 0) {
      loading = false;
      return;
    }
    try {
      await preloadProviders(region);
      providers = $streamingProviders;
      if (providers.length === 0) {
        const res = await fetch(`/api/tmdb/providers?region=${region}&lang=${$locale}`);
        const data = await res.json();
        providers = data.providers;
      }
    } catch {
      providers = [];
    } finally {
      loading = false;
    }
  });

  function toggle(id: number) {
    selected = selected.includes(id) ? selected.filter((x) => x !== id) : [...selected, id];
  }
</script>

{#if loading}
  <div class="grid grid-cols-4 gap-3 sm:grid-cols-6">
    {#each Array(8) as _}
      <div class="aspect-square animate-pulse rounded-2xl bg-white/5"></div>
    {/each}
  </div>
{:else if providers.length === 0}
  <p class="text-sm text-[var(--color-faint)]">—</p>
{:else}
  <div class="grid grid-cols-4 gap-3 sm:grid-cols-6">
    {#each providers as p (p.id)}
      <button
        type="button"
        aria-pressed={selected.includes(p.id)}
        aria-label={p.name}
        onclick={() => toggle(p.id)}
        class="relative aspect-square overflow-hidden rounded-2xl border transition-[border-color,opacity,transform,box-shadow] duration-200 ease-out active:scale-95
          {selected.includes(p.id)
          ? 'border-[var(--color-brand)] ring-2 ring-[var(--color-brand)]'
          : 'border-[var(--color-border)] grayscale-[0.45] hover:grayscale-0'}"
      >
        {#if p.logo}
          <img src={p.logo} alt={p.name} class="h-full w-full object-cover" loading="lazy" />
        {:else}
          <span class="flex h-full items-center justify-center text-xs">{p.name}</span>
        {/if}
      </button>
    {/each}
  </div>
{/if}
