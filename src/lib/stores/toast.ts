import { writable } from 'svelte/store';

export interface ToastMessage {
  id: number;
  text: string;
  kind: 'success' | 'error';
}

// Only one toast at a time — a new save overwrites the previous one (no spam).
export const toasts = writable<ToastMessage[]>([]);

let counter = 0;
let timer: ReturnType<typeof setTimeout> | undefined;

function push(text: string, kind: ToastMessage['kind']) {
  const id = ++counter;
  toasts.set([{ id, text, kind }]);
  clearTimeout(timer);
  timer = setTimeout(() => toasts.set([]), 2600);
}

export const toast = {
  success: (text: string) => push(text, 'success'),
  error: (text: string) => push(text, 'error')
};
