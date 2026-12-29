import type { SupabaseClient, User } from '@supabase/supabase-js';

declare global {
  namespace App {
    interface Locals {
      /** Cookie-bound client, or null when Supabase is not configured. */
      supabase: SupabaseClient | null;
      /** Verified user from the web session cookie or the iOS app's bearer token. */
      getUser: () => Promise<User | null>;
    }
  }
}

export {};
