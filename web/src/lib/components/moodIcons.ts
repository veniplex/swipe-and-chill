import {
  Baby, Brain, BrainCog, Castle, Coffee, Drama, Fingerprint, Flame, Ghost, Heart, Laugh,
  Mountain, Moon, Palette, Popcorn, Rabbit, Rocket, Search, Sparkles, Swords, Video, Wine, Zap
} from '@lucide/svelte';
import type { Component } from 'svelte';

type Icon = Component<{ size?: number; class?: string; 'aria-hidden'?: 'true' }>;

export const MOOD_ICONS: Record<string, Icon> = {
  funny: Laugh, thrilling: Zap, romantic: Heart, dark: Moon, cozy: Coffee, action: Flame,
  mindblowing: Brain, light: Popcorn, datenight: Wine, weird: Rabbit, epic: Swords, brainoff: BrainCog
};

export const GENRE_ICONS: Record<string, Icon> = {
  action: Flame, comedy: Laugh, thriller: Zap, horror: Ghost, scifi: Rocket, fantasy: Castle, drama: Drama,
  romance: Heart, animation: Palette, crime: Fingerprint, documentary: Video, mystery: Search,
  adventure: Mountain, family: Baby
};

export const FALLBACK_ICON: Icon = Sparkles;
