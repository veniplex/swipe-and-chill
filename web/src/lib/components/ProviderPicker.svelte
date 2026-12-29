<script lang="ts">
  import { Check } from '@lucide/svelte';
  import { api } from '#lib/client/api.ts';
  import { getLocale, t } from '#lib/i18n/index.ts';
  import Button from './Button.svelte';

  interface Props {
    selected: number[];
    ontoggle: (id: number, selected: boolean) => void;
  }
  let { selected, ontoggle }: Props = $props();
  const load = () => api.providers(getLocale());
  let retried = $state<ReturnType<typeof load>>();
  const providers = $derived(retried ?? load());
</script>

{#await providers}
  <div class="grid grid-cols-2 gap-2.5 sm:grid-cols-3" aria-busy="true">
    {#each { length: 6 }, i (i)}<div class="h-15 animate-pulse rounded-2xl bg-surface"></div>{/each}
  </div>
{:then list}
  <div class="grid grid-cols-2 gap-2.5 sm:grid-cols-3">
    {#each list as provider (provider.id)}
      {const on = $derived(selected.includes(provider.id))}
      <button
        type="button"
        aria-pressed={on}
        onclick={() => ontoggle(provider.id, !on)}
        class={[
          'flex min-h-15 items-center gap-3 rounded-2xl border p-2 text-left text-sm font-medium transition-[scale,border-color,background-color] duration-200 active:scale-[0.98]',
          on ? 'border-flush bg-flush/10' : 'border-line bg-surface hover:border-muted'
        ]}
      >
        {#if provider.logo}
          <img src={provider.logo} alt="" class="size-11 shrink-0 rounded-xl" />
        {:else}
          <span class="grid size-11 shrink-0 place-items-center rounded-xl bg-raised text-lg font-bold" aria-hidden="true">
            {provider.name[0]}
          </span>
        {/if}
        <span class="min-w-0 flex-1 leading-tight">{provider.name}</span>
        <Check size={18} class={['mr-1 shrink-0 text-flush', !on && 'invisible']} aria-hidden="true" />
      </button>
    {/each}
  </div>
{:catch}
  <p class="mb-3 text-muted">{t('setup.providers.error')}</p>
  <Button variant="surface" size="md" onclick={() => (retried = load())}>{t('common.retry')}</Button>
{/await}
