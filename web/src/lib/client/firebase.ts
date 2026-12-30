/**
 * Firebase in the browser. Every part is loaded on first use, so pages that
 * need neither an account nor a room do not wait for it.
 */
import { dev } from '$app/env';
import { PUBLIC_FIREBASE_API_KEY, PUBLIC_FIREBASE_APP_ID, PUBLIC_FIREBASE_AUTH_DOMAIN, PUBLIC_FIREBASE_EMULATOR, PUBLIC_FIREBASE_PROJECT_ID } from '$app/env/public';

/** Without it there are no accounts and no rooms, everything else works. */
export const firebaseEnabled = Boolean(PUBLIC_FIREBASE_API_KEY && PUBLIC_FIREBASE_PROJECT_ID && PUBLIC_FIREBASE_APP_ID);

const emulator = dev && PUBLIC_FIREBASE_EMULATOR;

/** Runs `load` once. After a failure, for example without a connection, the next call tries again. */
function once<T>(load: () => Promise<T>) {
  let result: Promise<T> | undefined;
  return () => {
    result ??= load().catch((cause) => {
      result = undefined;
      throw cause;
    });
    return result;
  };
}

const app = once(async () => {
  const { initializeApp } = await import('firebase/app');
  return initializeApp({
    apiKey: PUBLIC_FIREBASE_API_KEY,
    appId: PUBLIC_FIREBASE_APP_ID,
    projectId: PUBLIC_FIREBASE_PROJECT_ID,
    authDomain: PUBLIC_FIREBASE_AUTH_DOMAIN || `${PUBLIC_FIREBASE_PROJECT_ID}.firebaseapp.com`
  });
});

export const loadAuth = once(async () => {
  const [sdk, firebase] = await Promise.all([import('firebase/auth'), app()]);
  const auth = sdk.getAuth(firebase);
  if (emulator && !auth.emulatorConfig) sdk.connectAuthEmulator(auth, 'http://127.0.0.1:9099', { disableWarnings: true });
  return { sdk, auth };
});

export const loadFirestore = once(async () => {
  const [sdk, firebase] = await Promise.all([import('firebase/firestore'), app()]);
  const db = sdk.initializeFirestore(firebase, {
    ignoreUndefinedProperties: true,
    // Changes made without a connection survive closing the tab and are sent later.
    localCache: sdk.persistentLocalCache({ tabManager: sdk.persistentMultipleTabManager() })
  });
  if (emulator) sdk.connectFirestoreEmulator(db, '127.0.0.1', 8080);
  return { sdk, db };
});
