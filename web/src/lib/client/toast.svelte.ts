interface Toast {
  id: number;
  text: string;
  kind: 'info' | 'error';
}

class Toaster {
  /** One at a time: a new message replaces the previous one. */
  current = $state<Toast | null>(null);
  #timer: ReturnType<typeof setTimeout> | undefined;

  #show(text: string, kind: Toast['kind']) {
    clearTimeout(this.#timer);
    this.current = { id: Date.now(), text, kind };
    this.#timer = setTimeout(() => (this.current = null), kind === 'error' ? 5000 : 2600);
  }
  info = (text: string) => this.#show(text, 'info');
  error = (text: string) => this.#show(text, 'error');
}

export const toast = new Toaster();
