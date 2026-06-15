import { writable } from 'svelte/store';

export interface AppUser {
  id: string;
  email: string | null;
  username: string;
  avatarUrl: string | null;
}

export const currentUser = writable<AppUser | null>(null);
