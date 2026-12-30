<script lang="ts">
  import { X } from '@lucide/svelte';
  import type { Snippet } from 'svelte';
  import { t } from '#lib/i18n/index.ts';

  /** Modal on the native dialog element: focus trap, Escape and inert page included. */
  interface Props {
    label: string;
    onclose: () => void;
    children: Snippet;
  }
  let { label, onclose, children }: Props = $props();

  function open(node: HTMLDialogElement) {
    node.showModal();
    return () => node.close();
  }
</script>

<dialog
  {@attach open}
  aria-label={label}
  onclose={onclose}
  onclick={(event) => event.target === event.currentTarget && onclose()}
  class="m-auto max-h-[92dvh] w-full max-w-lg overflow-y-auto rounded-t-3xl border border-line bg-surface text-ink max-sm:mb-0 sm:rounded-3xl"
>
  {@render children()}
  <button
    type="button"
    onclick={onclose}
    aria-label={t('common.close')}
    class="absolute top-3 right-3 grid size-11 place-items-center rounded-full bg-black/75 text-ink hover:bg-black"
  >
    <X size={20} />
  </button>
</dialog>

<style>
  dialog {
    transition:
      opacity 220ms var(--ease-soft),
      translate 220ms var(--ease-soft);
  }
  dialog::backdrop {
    background: rgb(0 0 0 / 0.75);
  }
  @starting-style {
    dialog[open] {
      opacity: 0;
      translate: 0 1.5rem;
    }
  }
</style>
