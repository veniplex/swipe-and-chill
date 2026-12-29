<script lang="ts">
  import { refreshAll } from '$app/navigation';
  import { PUBLIC_GOOGLE_SIGN_IN } from '$app/env/public';
  import { supabase } from '#lib/client/supabase.ts';
  import { t } from '#lib/i18n/index.ts';
  import Button from './Button.svelte';
  import Dialog from './Dialog.svelte';

  let { onclose }: { onclose: () => void } = $props();
  let email = $state('');
  let code = $state('');
  let sent = $state(false);
  let busy = $state(false);
  let problem = $state('');

  async function attempt(action: () => PromiseLike<{ error: unknown }>, message: string) {
    busy = true;
    problem = '';
    const { error } = await Promise.resolve(action()).catch((error: unknown) => ({ error }));
    busy = false;
    if (error) problem = message;
    return !error;
  }

  async function send(event: SubmitEvent) {
    event.preventDefault();
    sent = await attempt(() => supabase().auth.signInWithOtp({ email: email.trim() }), t('signin.error.send'));
  }

  async function verify(event: SubmitEvent) {
    event.preventDefault();
    const ok = await attempt(
      () => supabase().auth.verifyOtp({ email: email.trim(), token: code.trim(), type: 'email' }),
      t('signin.error.code')
    );
    if (!ok) return;
    await refreshAll();
    onclose();
  }

  const google = () =>
    attempt(
      () =>
        supabase().auth.signInWithOAuth({
          provider: 'google',
          options: { redirectTo: `${location.origin}/auth/callback?next=${encodeURIComponent(location.pathname)}` }
        }),
      t('signin.error.google')
    );
</script>

<Dialog label={t('signin.title')} {onclose}>
  <div class="p-6 sm:p-8">
    <h2 class="pr-12 text-2xl font-extrabold">{t('signin.title')}</h2>
    {#if sent}
      <p class="mt-2 text-muted">{t('signin.code.hint', { email })}</p>
      <form onsubmit={verify} class="mt-6 grid gap-4">
        <label class="grid gap-2 text-sm font-medium text-muted">
          {t('signin.code')}
          <!-- svelte-ignore a11y_autofocus -->
          <input class="field text-center text-xl tracking-[0.3em] text-ink tabular-nums" bind:value={code} autocomplete="one-time-code" inputmode="numeric" maxlength="6" required autofocus />
        </label>
        {#if problem}<p class="text-sm text-skip" role="alert">{problem}</p>{/if}
        <Button type="submit" disabled={busy || code.trim().length !== 6}>{t('signin.verify')}</Button>
        <Button variant="ghost" size="md" onclick={() => ((sent = false), (code = ''), (problem = ''))}>{t('signin.other')}</Button>
      </form>
    {:else}
      <p class="mt-2 text-muted">{t('signin.hint')}</p>
      <form onsubmit={send} class="mt-6 grid gap-4">
        <label class="grid gap-2 text-sm font-medium text-muted">
          {t('signin.email')}
          <input class="field text-ink" type="email" bind:value={email} autocomplete="email" required />
        </label>
        {#if problem}<p class="text-sm text-skip" role="alert">{problem}</p>{/if}
        <Button type="submit" disabled={busy}>{t('signin.send')}</Button>
        {#if PUBLIC_GOOGLE_SIGN_IN}
          <Button variant="surface" onclick={google} disabled={busy}>{t('signin.google')}</Button>
        {/if}
      </form>
    {/if}
  </div>
</Dialog>
