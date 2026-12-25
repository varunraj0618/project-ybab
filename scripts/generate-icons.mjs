// Renders PNG app icons (incl. iPhone apple-touch-icon 180x180) from the original SVG icon.
import sharp from 'sharp';
import { readFileSync } from 'node:fs';
const dir = new URL('../public/icons/', import.meta.url);
const rounded = readFileSync(new URL('icon.svg', dir));
const full = readFileSync(new URL('icon-fullbleed.svg', dir));
const jobs = [
  [full, 180, 'apple-touch-icon.png'], // iOS applies its own corner mask, so full-bleed
  [rounded, 192, 'icon-192.png'],
  [rounded, 512, 'icon-512.png'],
  [full, 512, 'icon-maskable-512.png'],
  [rounded, 32, 'favicon-32.png'],
];
for (const [src, size, name] of jobs) {
  await sharp(src, { density: 384 }).resize(size, size).png().toFile(new URL(name, dir).pathname);
  console.log('icon', name, size);
}
