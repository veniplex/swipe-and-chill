/** Firebase with full access: rooms, checking who is signed in, deleting accounts. */
import { error } from '@sveltejs/kit';
import { cert, getApps, initializeApp, type App } from 'firebase-admin/app';
import { getAuth } from 'firebase-admin/auth';
import { FieldValue, getFirestore, type Firestore } from 'firebase-admin/firestore';
import { dev } from '$app/env';
import { FIREBASE_SERVICE_ACCOUNT } from '$app/env/private';
import { PUBLIC_FIREBASE_EMULATOR, PUBLIC_FIREBASE_PROJECT_ID } from '$app/env/public';

// Never outside development: with the emulator, sign-ins are not verified.
const emulator = dev && PUBLIC_FIREBASE_EMULATOR;
if (emulator) {
  process.env.FIRESTORE_EMULATOR_HOST = '127.0.0.1:8080';
  process.env.FIREBASE_AUTH_EMULATOR_HOST = '127.0.0.1:9099';
}

let firestore: Firestore | undefined;

function app(): App {
  const existing = getApps()[0];
  if (existing) return existing;
  if (emulator) return initializeApp({ projectId: PUBLIC_FIREBASE_PROJECT_ID });
  if (!FIREBASE_SERVICE_ACCOUNT) error(503, 'accounts_not_configured');
  try {
    return initializeApp({ credential: cert(JSON.parse(FIREBASE_SERVICE_ACCOUNT)) });
  } catch (cause) {
    // Not the cause itself: it can quote parts of the key.
    console.error('FIREBASE_SERVICE_ACCOUNT is not a valid service account key:', (cause as Error).name);
    error(503, 'accounts_not_configured');
  }
}

export function db(): Firestore {
  if (!firestore) {
    firestore = getFirestore(app());
    // Answers that were skipped are undefined.
    firestore.settings({ ignoreUndefinedProperties: true });
  }
  return firestore;
}

/** The account behind the request's `Authorization: Bearer` token. */
export async function requireUser(request: Request): Promise<string> {
  const token = request.headers.get('authorization')?.match(/^Bearer (.+)$/i)?.[1];
  if (!token) error(401, 'not_signed_in');
  const auth = getAuth(app());
  try {
    return (await auth.verifyIdToken(token)).uid;
  } catch {
    error(401, 'not_signed_in');
  }
}

/** Deletes the account with everything stored in it. */
export async function deleteAccount(uid: string) {
  await db().recursiveDelete(db().collection('users').doc(uid));
  await getAuth(app()).deleteUser(uid);
}

/** Tells everyone in the room to refetch its state. Best effort: clients also poll. */
export async function pingRoom(code: string) {
  try {
    await db().collection('pings').doc(code).set({ at: FieldValue.serverTimestamp() });
  } catch (cause) {
    console.warn('room ping failed', cause);
  }
}
