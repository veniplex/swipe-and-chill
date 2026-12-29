<script lang="ts">
  import type { Snippet } from 'svelte';
  import type { HTMLAnchorAttributes, HTMLButtonAttributes } from 'svelte/elements';

  type Props = { variant?: 'primary' | 'surface' | 'ghost'; size?: 'md' | 'lg'; children: Snippet } & (
    | ({ href: string } & HTMLAnchorAttributes)
    | ({ href?: undefined } & HTMLButtonAttributes)
  );
  let { variant = 'primary', size = 'lg', children, class: extra, ...rest }: Props = $props();

  const variants = {
    primary: 'bg-flush-fill text-white shadow-[0_8px_30px_-10px_var(--color-flush)] hover:brightness-110',
    surface: 'border border-line bg-surface text-ink hover:border-muted',
    ghost: 'text-muted hover:bg-white/5 hover:text-ink'
  };
  const sizes = { md: 'min-h-11 px-5 text-[0.95rem]', lg: 'min-h-13 px-7 text-base' };
  const classes = $derived([
    'inline-flex items-center justify-center gap-2.5 rounded-full text-center font-semibold select-none',
    'transition-[scale,background-color,border-color,filter,opacity] duration-200 active:scale-[0.97]',
    'disabled:pointer-events-none disabled:opacity-40',
    variants[variant],
    sizes[size],
    extra
  ]);
</script>

{#if rest.href !== undefined}
  <a class={classes} {...rest as HTMLAnchorAttributes}>{@render children()}</a>
{:else}
  <button type="button" class={classes} {...rest as HTMLButtonAttributes}>{@render children()}</button>
{/if}
