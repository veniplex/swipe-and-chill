<script lang="ts">
  import { onMount } from 'svelte';
  import { account, type SignInProvider } from '#lib/client/account.svelte.ts';
  import { t } from '#lib/i18n/index.ts';
  import Button from './Button.svelte';
  import Dialog from './Dialog.svelte';

  let { onclose }: { onclose: () => void } = $props();
  onMount(() => account.prepare());

  async function signIn(provider: SignInProvider) {
    await account.signIn(provider);
    if (account.user) onclose();
  }
</script>

<Dialog label={t('signin.title')} {onclose}>
  <div class="p-6 sm:p-8">
    <h2 class="pr-12 text-2xl font-extrabold">{t('signin.title')}</h2>
    <p class="mt-2 text-muted">{t('signin.hint')}</p>
    <div class="mt-6 grid gap-3">
      <Button variant="surface" onclick={() => signIn('google')} disabled={account.busy}>
        <svg viewBox="0 0 24 24" class="size-5" aria-hidden="true">
          <path fill="#4285F4" d="M23.5 12.27c0-.85-.08-1.66-.22-2.45H12v4.64h6.45a5.52 5.52 0 0 1-2.39 3.62v3h3.87c2.26-2.09 3.57-5.16 3.57-8.81Z" />
          <path fill="#34A853" d="M12 24c3.24 0 5.96-1.07 7.94-2.91l-3.87-3.01c-1.07.72-2.45 1.15-4.07 1.15-3.13 0-5.78-2.11-6.73-4.95H1.28v3.1A12 12 0 0 0 12 24Z" />
          <path fill="#FBBC05" d="M5.27 14.28a7.2 7.2 0 0 1 0-4.56v-3.1H1.28a12 12 0 0 0 0 10.76l3.99-3.1Z" />
          <path fill="#EA4335" d="M12 4.77c1.76 0 3.35.61 4.6 1.8l3.43-3.43A11.97 11.97 0 0 0 1.28 6.62l3.99 3.1C6.22 6.88 8.87 4.77 12 4.77Z" />
        </svg>
        {t('signin.google')}
      </Button>
      <Button variant="surface" onclick={() => signIn('github')} disabled={account.busy}>
        <svg viewBox="0 0 16 16" class="size-5" fill="currentColor" aria-hidden="true">
          <path d="M8 0C3.58 0 0 3.58 0 8c0 3.54 2.29 6.53 5.47 7.59.4.07.55-.17.55-.38 0-.19-.01-.82-.01-1.49-2.01.37-2.53-.49-2.69-.94-.09-.23-.48-.94-.82-1.13-.28-.15-.68-.52-.01-.53.63-.01 1.08.58 1.23.82.72 1.21 1.87.87 2.33.66.07-.52.28-.87.51-1.07-1.78-.2-3.64-.89-3.64-3.95 0-.87.31-1.59.82-2.15-.08-.2-.36-1.02.08-2.12 0 0 .67-.21 2.2.82a7.42 7.42 0 0 1 4 0c1.53-1.04 2.2-.82 2.2-.82.44 1.1.16 1.92.08 2.12.51.56.82 1.27.82 2.15 0 3.07-1.87 3.75-3.65 3.95.29.25.54.73.54 1.48 0 1.07-.01 1.93-.01 2.2 0 .21.15.46.55.38A8.01 8.01 0 0 0 16 8c0-4.42-3.58-8-8-8Z" />
        </svg>
        {t('signin.github')}
      </Button>
      {#if account.problem}<p class="text-sm text-skip" role="alert">{t(account.problem)}</p>{/if}
    </div>
  </div>
</Dialog>
