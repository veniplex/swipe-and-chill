/** Who is signed in. The same account works in the iOS app. */
import type { User as FirebaseUser } from 'firebase/auth';
import { PUBLIC_FIREBASE_AUTH_DOMAIN } from '$app/env/public';
import type { TranslationKey } from '#lib/i18n/dictionaries.ts';
import { api } from './api.ts';
import { firebaseEnabled, loadAuth } from './firebase.ts';
import { library } from './library.svelte.ts';

export type SignInProvider = 'google' | 'github';

interface User {
  id: string;
  name: string;
  email: string | null;
  photoUrl: string | null;
}

/** The last known user, so the page does not have to wait for Firebase. */
const STORAGE = 'sc:account';
/** Set while the page itself is away at Google or GitHub. */
const AWAY = 'sc:signing-in';

const PROBLEMS: Record<string, TranslationKey> = {
  'auth/network-request-failed': 'error.network',
  'auth/popup-blocked': 'signin.error.blocked',
  'auth/account-exists-with-different-credential': 'signin.error.other'
};

/**
 * On phones the page itself goes to Google or GitHub; a window on top is often
 * blocked or lost there. Browsers only let that sign-in come back if it runs
 * under this site's address, see hooks.server.ts.
 */
const usesRedirect = () =>
  PUBLIC_FIREBASE_AUTH_DOMAIN === location.host && matchMedia('(hover: none) and (pointer: coarse)').matches;

function describe(user: FirebaseUser): User {
  // GitHub accounts without a public name or email are common.
  const profile = user.providerData[0];
  const email = user.email ?? profile?.email ?? null;
  return {
    id: user.uid,
    name: user.displayName || profile?.displayName || email?.split('@')[0] || '',
    email,
    photoUrl: user.photoURL ?? profile?.photoURL ?? null
  };
}

class Account {
  user = $state.raw<User | null>(null);
  busy = $state(false);
  problem = $state<TranslationKey | null>(null);
  #following: Promise<unknown> | undefined;

  /** Call once in the browser. Only contacts Firebase if someone is signed in here. */
  resume() {
    if (!firebaseEnabled) return;
    try {
      this.user = JSON.parse(localStorage.getItem(STORAGE) ?? 'null');
    } catch {
      localStorage.removeItem(STORAGE);
    }
    if (sessionStorage.getItem(AWAY)) void this.#returned();
    else if (this.user) void this.#follow().catch(() => {});
  }

  /** Loads what signing in needs, so the window opens right on the click. */
  prepare() {
    void loadAuth().catch(() => {});
  }

  #follow() {
    this.#following ??= loadAuth().then(
      async ({ sdk, auth }) => {
        sdk.onAuthStateChanged(auth, (user) => this.#set(user && describe(user)));
        await auth.authStateReady();
      },
      (cause) => {
        this.#following = undefined;
        throw cause;
      }
    );
    return this.#following;
  }

  #set(user: User | null) {
    this.user = user;
    if (user) localStorage.setItem(STORAGE, JSON.stringify(user));
    else localStorage.removeItem(STORAGE);
    void library.attach(user);
  }

  async #attempt(action: () => Promise<unknown>) {
    this.busy = true;
    this.problem = null;
    try {
      await action();
    } catch (cause) {
      const code = (cause as { code?: string }).code ?? '';
      // Closing the window is a decision, not a problem.
      if (!/popup-closed-by-user|cancelled-popup-request|user-cancelled/.test(code)) {
        console.error('sign-in failed', cause);
        this.problem = PROBLEMS[code] ?? 'signin.error';
      }
    }
    this.busy = false;
  }

  signIn(provider: SignInProvider) {
    return this.#attempt(async () => {
      const { sdk, auth } = await loadAuth();
      const via = provider === 'google' ? new sdk.GoogleAuthProvider() : new sdk.GithubAuthProvider();
      if (usesRedirect()) {
        sessionStorage.setItem(AWAY, '1');
        // Back without having signed in: the page may come from the browser's cache.
        addEventListener('pageshow', () => (this.busy = false), { once: true });
        await sdk.signInWithRedirect(auth, via);
      } else {
        await sdk.signInWithPopup(auth, via);
        await this.#follow();
      }
    });
  }

  #returned() {
    sessionStorage.removeItem(AWAY);
    return this.#attempt(async () => {
      const { sdk, auth } = await loadAuth();
      await sdk.getRedirectResult(auth);
      await this.#follow();
    });
  }

  /** Notices what happened on other devices, up to the account being deleted. */
  async refresh() {
    if (!this.user) return;
    try {
      const { auth } = await loadAuth();
      await auth.currentUser?.reload();
    } catch {
      // A deleted account has just been signed out; offline, nothing changes.
    }
    if (this.user) await library.refresh();
  }

  async signOut() {
    const { sdk, auth } = await loadAuth();
    await sdk.signOut(auth);
    this.#set(null);
  }

  async delete() {
    const { auth } = await loadAuth();
    await auth.authStateReady();
    await api.deleteAccount((await auth.currentUser?.getIdToken()) ?? '');
    await this.signOut();
  }
}

export const account = new Account();
