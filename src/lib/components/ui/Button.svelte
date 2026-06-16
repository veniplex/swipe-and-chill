<script lang="ts">
  import type { Snippet } from 'svelte';

  interface Props {
    variant?: 'primary' | 'ghost' | 'surface';
    size?: 'sm' | 'md' | 'lg';
    type?: 'button' | 'submit';
    href?: string;
    disabled?: boolean;
    full?: boolean;
    onclick?: (e: MouseEvent) => void;
    'aria-label'?: string;
    children: Snippet;
  }

  let {
    variant = 'primary',
    size = 'md',
    type = 'button',
    href,
    disabled = false,
    full = false,
    onclick,
    children,
    ...rest
  }: Props = $props();

  const base =
    'inline-flex items-center justify-center gap-2 font-semibold rounded-full transition-[background-color,transform,box-shadow,filter,opacity] duration-200 ease-out active:scale-[0.97] disabled:opacity-40 disabled:pointer-events-none select-none';
  const variants = {
    primary:
      'bg-[var(--color-brand)] text-white shadow-[0_8px_30px_-8px_var(--color-brand)] hover:brightness-110',
    ghost: 'text-[var(--color-muted)] hover:text-[var(--color-text)] hover:bg-white/5',
    surface: 'glass text-[var(--color-text)] hover:border-white/20'
  };
  const sizes = { sm: 'h-9 px-4 text-sm', md: 'h-11 px-6 text-[0.95rem]', lg: 'h-14 px-8 text-base' };

  let cls = $derived(`${base} ${variants[variant]} ${sizes[size]} ${full ? 'w-full' : ''}`);
</script>

{#if href}
  <a {href} class={cls} aria-label={rest['aria-label']} {onclick}>{@render children()}</a>
{:else}
  <button {type} class={cls} {disabled} {onclick} aria-label={rest['aria-label']}>
    {@render children()}
  </button>
{/if}
