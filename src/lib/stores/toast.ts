import { writable } from 'svelte/store';

export interface ToastMessage {
  id: number;
  text: string;
  kind: 'success' | 'error';
}

export const toasts = writable<ToastMessage[]>([]);

let counter = 0;

function push(text: string, kind: ToastMessage['kind']) {
  const id = ++counter;
  toasts.update((list) => [...list, { id, text, kind }]);
  setTimeout(() => {
    toasts.update((list) => list.filter((t) => t.id !== id));
  }, 2600);
}

export const toast = {
  success: (text: string) => push(text, 'success'),
  error: (text: string) => push(text, 'error')
};
