import type { Accent, IllustrationKey } from '../types';
import baby from '../assets/illustrations/baby.svg';
import teddy from '../assets/illustrations/teddy.svg';
import bunny from '../assets/illustrations/bunny.svg';
import owl from '../assets/illustrations/owl.svg';
import duckling from '../assets/illustrations/duckling.svg';
import elephant from '../assets/illustrations/elephant.svg';
import fox from '../assets/illustrations/fox.svg';
import lion from '../assets/illustrations/lion.svg';
import bird from '../assets/illustrations/bird.svg';
import flower from '../assets/illustrations/flower.svg';
import moon from '../assets/illustrations/moon.svg';
import stars from '../assets/illustrations/stars.svg';
import heart from '../assets/illustrations/heart.svg';
import bottle from '../assets/illustrations/bottle.svg';

export const illustrations: Record<IllustrationKey, { src: string; label: string }> = {
  baby: { src: baby, label: 'Swaddled baby' },
  teddy: { src: teddy, label: 'Teddy bear' },
  bunny: { src: bunny, label: 'Bunny' },
  owl: { src: owl, label: 'Owl' },
  duckling: { src: duckling, label: 'Duckling' },
  elephant: { src: elephant, label: 'Elephant' },
  fox: { src: fox, label: 'Fox' },
  lion: { src: lion, label: 'Lion' },
  bird: { src: bird, label: 'Little bird' },
  flower: { src: flower, label: 'Smiling flower' },
  moon: { src: moon, label: 'Crescent moon' },
  stars: { src: stars, label: 'Stars' },
  heart: { src: heart, label: 'Heart' },
  bottle: { src: bottle, label: 'Baby bottle' },
};

export const accentHex: Record<Accent, string> = {
  lavender: '#C8B5FA',
  mint: '#A8E1C5',
  honey: '#F6D49E',
  rose: '#F1AEB8',
  sky: '#AFCBEA',
};
