// Generates the original Project YBAB "Midnight Nursery" SVG illustration set.
// All artwork is original (simple geometric construction), pastel palette, soft shading.
// Run: node scripts/build-illustrations.mjs  → writes src/assets/illustrations/*.svg
import { writeFileSync, mkdirSync } from 'node:fs';

const INK = '#2A2340';
const OUT = new URL('../src/assets/illustrations/', import.meta.url);
mkdirSync(OUT, { recursive: true });

const grad = (id, light, base, dark) => `<radialGradient id="${id}" cx="38%" cy="30%" r="75%"><stop offset="0" stop-color="${light}"/><stop offset=".6" stop-color="${base}"/><stop offset="1" stop-color="${dark}"/></radialGradient>`;
const shadow = (cx = 80, cy = 148, rx = 44) => `<ellipse cx="${cx}" cy="${cy}" rx="${rx}" ry="6" fill="#000" opacity=".22"/>`;
const eye = (x, y, s = 1, sleepy = false) =>
  sleepy
    ? `<path d="M${x - 5 * s} ${y} q${5 * s} ${5 * s} ${10 * s} 0" stroke="${INK}" stroke-width="${2.6 * s}" fill="none" stroke-linecap="round"/>`
    : `<ellipse cx="${x}" cy="${y}" rx="${4.6 * s}" ry="${5.6 * s}" fill="${INK}"/><circle cx="${x + 1.7 * s}" cy="${y - 2.2 * s}" r="${1.7 * s}" fill="#fff"/>`;
const face = (cx, cy, s = 1, { sleepy = false, gap = 14, mouth = 'smile', cheeks = true } = {}) => {
  const e = eye(cx - gap * s, cy, s, sleepy) + eye(cx + gap * s, cy, s, sleepy);
  const ch = cheeks
    ? `<ellipse cx="${cx - (gap + 9) * s}" cy="${cy + 10 * s}" rx="${6 * s}" ry="${3.8 * s}" fill="#F1AEB8" opacity=".75"/><ellipse cx="${cx + (gap + 9) * s}" cy="${cy + 10 * s}" rx="${6 * s}" ry="${3.8 * s}" fill="#F1AEB8" opacity=".75"/>`
    : '';
  const m =
    mouth === 'o'
      ? `<ellipse cx="${cx}" cy="${cy + 12 * s}" rx="${3.2 * s}" ry="${3.8 * s}" fill="${INK}"/>`
      : mouth === 'none'
        ? ''
        : `<path d="M${cx - 6 * s} ${cy + 10 * s} q${6 * s} ${6.5 * s} ${12 * s} 0" stroke="${INK}" stroke-width="${2.8 * s}" fill="none" stroke-linecap="round"/>`;
  return `<g>${e}${ch}${m}</g>`;
};
const sparkle = (x, y, r = 4, c = '#F6D49E') =>
  `<path d="M${x} ${y - r} Q${x + r * 0.25} ${y - r * 0.25} ${x + r} ${y} Q${x + r * 0.25} ${y + r * 0.25} ${x} ${y + r} Q${x - r * 0.25} ${y + r * 0.25} ${x - r} ${y} Q${x - r * 0.25} ${y - r * 0.25} ${x} ${y - r}Z" fill="${c}"/>`;
const svg = (title, defs, body) =>
  `<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 160 160" role="img" aria-labelledby="t"><title id="t">${title}</title><defs>${defs}<linearGradient id="sheen" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#fff" stop-opacity=".45"/><stop offset="1" stop-color="#fff" stop-opacity="0"/></linearGradient></defs>${body}</svg>\n`;

const art = {
  teddy: svg('Teddy bear', grad('g', '#F9E3BF', '#E9C08A', '#C99A62') + grad('m', '#FFF6E6', '#F8E6C8', '#EBD1A8'),
    `${shadow()}<ellipse cx="80" cy="122" rx="38" ry="28" fill="url(#g)"/><ellipse cx="80" cy="126" rx="20" ry="16" fill="url(#m)"/>
     <circle cx="44" cy="44" r="17" fill="url(#g)"/><circle cx="44" cy="44" r="9" fill="#F1AEB8" opacity=".8"/>
     <circle cx="116" cy="44" r="17" fill="url(#g)"/><circle cx="116" cy="44" r="9" fill="#F1AEB8" opacity=".8"/>
     <circle cx="80" cy="74" r="42" fill="url(#g)"/><ellipse cx="80" cy="90" rx="19" ry="14" fill="url(#m)"/>
     <ellipse cx="80" cy="84" rx="6" ry="4.5" fill="${INK}"/>${face(80, 70, 1, { gap: 17, cheeks: true, mouth: 'none' })}
     <path d="M74 92 q6 6 12 0" stroke="${INK}" stroke-width="2.6" fill="none" stroke-linecap="round"/>
     <ellipse cx="66" cy="46" rx="18" ry="8" fill="url(#sheen)"/><path d="M80 112 l4 6 -4 6 -4 -6z" fill="#C8B5FA"/>`),
  bunny: svg('Bunny', grad('g', '#FFFFFF', '#EEE9F7', '#CFC6E3'),
    `${shadow()}<ellipse cx="60" cy="40" rx="11" ry="32" fill="url(#g)" transform="rotate(-10 60 40)"/><ellipse cx="60" cy="42" rx="5" ry="22" fill="#F1AEB8" opacity=".8" transform="rotate(-10 60 42)"/>
     <ellipse cx="100" cy="40" rx="11" ry="32" fill="url(#g)" transform="rotate(10 100 40)"/><ellipse cx="100" cy="42" rx="5" ry="22" fill="#F1AEB8" opacity=".8" transform="rotate(10 100 42)"/>
     <ellipse cx="80" cy="124" rx="34" ry="24" fill="url(#g)"/><circle cx="80" cy="88" r="36" fill="url(#g)"/>
     ${face(80, 86, 1, { gap: 14 })}<ellipse cx="80" cy="93" rx="3.5" ry="2.5" fill="#F1AEB8"/><ellipse cx="68" cy="64" rx="16" ry="7" fill="url(#sheen)"/>`),
  owl: svg('Owl', grad('g', '#E4D9FF', '#C8B5FA', '#9D86DA') + grad('b', '#FFFFFF', '#F3EEFF', '#DCD2F5'),
    `${shadow()}<path d="M44 52 L50 26 L66 44 Z" fill="#9D86DA"/><path d="M116 52 L110 26 L94 44 Z" fill="#9D86DA"/>
     <ellipse cx="80" cy="92" rx="44" ry="52" fill="url(#g)"/><ellipse cx="80" cy="112" rx="26" ry="28" fill="url(#b)"/>
     <path d="M70 112 q4 4 8 0 M82 112 q4 4 8 0 M76 124 q4 4 8 0" stroke="#C8B5FA" stroke-width="2" fill="none" stroke-linecap="round"/>
     <circle cx="62" cy="76" r="16" fill="#FFF"/><circle cx="98" cy="76" r="16" fill="#FFF"/>${eye(62, 77, 1.3)}${eye(98, 77, 1.3)}
     <path d="M74 88 L80 98 L86 88 Z" fill="#F6D49E"/><ellipse cx="38" cy="98" rx="9" ry="22" fill="#9D86DA" transform="rotate(15 38 98)"/><ellipse cx="122" cy="98" rx="9" ry="22" fill="#9D86DA" transform="rotate(-15 122 98)"/>
     <ellipse cx="44" cy="96" rx="6" ry="4" fill="#F1AEB8" opacity=".6"/><ellipse cx="116" cy="96" rx="6" ry="4" fill="#F1AEB8" opacity=".6"/><ellipse cx="66" cy="50" rx="18" ry="7" fill="url(#sheen)"/>`),
  duckling: svg('Duckling', grad('g', '#FFF3D6', '#F6D49E', '#E2B56E'),
    `${shadow()}<ellipse cx="86" cy="116" rx="44" ry="30" fill="url(#g)"/><path d="M118 104 q20 -4 16 12 q-8 0 -16 -4z" fill="#E2B56E"/>
     <circle cx="70" cy="70" r="32" fill="url(#g)"/><path d="M60 40 q6 -12 12 0" stroke="#E2B56E" stroke-width="4" fill="none" stroke-linecap="round"/>
     ${face(70, 68, 0.9, { gap: 13, mouth: 'none' })}<ellipse cx="70" cy="84" rx="12" ry="6" fill="#F4A987"/><path d="M60 84 h20" stroke="#D98A6A" stroke-width="1.6"/>
     <ellipse cx="96" cy="116" rx="18" ry="11" fill="#E2B56E" opacity=".7"/><ellipse cx="60" cy="50" rx="14" ry="6" fill="url(#sheen)"/>`),
  elephant: svg('Elephant', grad('g', '#DDEAF8', '#AFCBEA', '#86A7CC'),
    `${shadow()}<ellipse cx="40" cy="78" rx="24" ry="30" fill="url(#g)"/><ellipse cx="42" cy="78" rx="14" ry="20" fill="#F1AEB8" opacity=".6"/>
     <ellipse cx="120" cy="78" rx="24" ry="30" fill="url(#g)"/><ellipse cx="118" cy="78" rx="14" ry="20" fill="#F1AEB8" opacity=".6"/>
     <ellipse cx="80" cy="126" rx="34" ry="22" fill="url(#g)"/><circle cx="80" cy="78" r="36" fill="url(#g)"/>
     <path d="M80 92 q-2 22 10 32 q8 4 10 -4" stroke="#86A7CC" stroke-width="13" fill="none" stroke-linecap="round"/><path d="M80 92 q-2 22 10 32 q8 4 10 -4" stroke="#AFCBEA" stroke-width="9" fill="none" stroke-linecap="round"/>
     ${face(80, 74, 1, { gap: 15, mouth: 'none' })}<ellipse cx="68" cy="54" rx="16" ry="7" fill="url(#sheen)"/>`),
  fox: svg('Fox', grad('g', '#FFD9BE', '#F4B08A', '#DC8A63'),
    `${shadow()}<path d="M120 128 q30 -6 24 -36 q-14 18 -30 22z" fill="#DC8A63"/><path d="M136 100 q8 -4 8 -8 q-4 10 -12 12z" fill="#FFF6EE"/>
     <ellipse cx="80" cy="122" rx="34" ry="24" fill="url(#g)"/><path d="M42 72 L46 30 L72 54 Z" fill="#DC8A63"/><path d="M118 72 L114 30 L88 54 Z" fill="#DC8A63"/>
     <path d="M50 64 L50 42 L64 56 Z" fill="#F1AEB8" opacity=".8"/><path d="M110 64 L110 42 L96 56 Z" fill="#F1AEB8" opacity=".8"/>
     <path d="M40 74 Q42 44 80 44 Q118 44 120 74 Q116 104 80 112 Q44 104 40 74Z" fill="url(#g)"/><path d="M44 80 Q60 84 80 108 Q100 84 116 80 Q112 104 80 112 Q48 104 44 80Z" fill="#FFF6EE"/>
     ${face(80, 76, 1, { gap: 16, mouth: 'none' })}<ellipse cx="80" cy="96" rx="5" ry="3.6" fill="${INK}"/><ellipse cx="66" cy="54" rx="14" ry="6" fill="url(#sheen)"/>`),
  lion: svg('Lion', grad('g', '#FFEBC9', '#F6D49E', '#E5B873') + grad('n', '#F2B98A', '#E39A68', '#C97D4F'),
    `${shadow()}<ellipse cx="80" cy="128" rx="32" ry="20" fill="url(#g)"/>
     ${Array.from({ length: 12 }, (_, i) => { const a = (i / 12) * Math.PI * 2; return `<circle cx="${(80 + Math.cos(a) * 40).toFixed(1)}" cy="${(78 + Math.sin(a) * 40).toFixed(1)}" r="16" fill="url(#n)"/>`; }).join('')}
     <circle cx="80" cy="78" r="38" fill="url(#n)"/><circle cx="54" cy="52" r="9" fill="url(#g)"/><circle cx="106" cy="52" r="9" fill="url(#g)"/>
     <circle cx="80" cy="80" r="32" fill="url(#g)"/><ellipse cx="80" cy="94" rx="14" ry="10" fill="#FFF6E6"/>
     ${face(80, 76, 0.95, { gap: 13, mouth: 'none' })}<path d="M75 89 h10 l-5 5z" fill="${INK}"/><path d="M75 97 q5 4 10 0" stroke="${INK}" stroke-width="2.4" fill="none" stroke-linecap="round"/><ellipse cx="70" cy="58" rx="13" ry="5" fill="url(#sheen)"/>`),
  bird: svg('Little bird', grad('g', '#DCEBFA', '#AFCBEA', '#7FA2C9'),
    `${shadow()}<path d="M118 92 l26 -8 -18 18z" fill="#7FA2C9"/><circle cx="80" cy="90" r="44" fill="url(#g)"/><ellipse cx="80" cy="110" rx="28" ry="20" fill="#EEF5FC"/>
     <path d="M98 92 q22 6 16 30 q-20 -4 -22 -22z" fill="#86A7CC"/><path d="M74 46 q4 -14 12 -6 q-6 2 -6 8z" fill="#7FA2C9"/>
     ${face(72, 82, 1, { gap: 13, mouth: 'none' })}<path d="M66 94 L72 102 L78 94 Z" fill="#F6D49E"/><path d="M64 136 v8 M86 136 v8" stroke="#F4A987" stroke-width="3.5" stroke-linecap="round"/><ellipse cx="64" cy="60" rx="16" ry="7" fill="url(#sheen)"/>`),
  flower: svg('Smiling flower', grad('p', '#FFE1E6', '#F1AEB8', '#D98896') + grad('c', '#FFF4DA', '#F6D49E', '#E2B56E'),
    `${shadow(80, 150, 30)}<path d="M80 104 C78 124 82 136 80 148" stroke="#7FC6A1" stroke-width="6" fill="none" stroke-linecap="round"/>
     <path d="M80 132 q-26 -4 -30 -20 q20 0 30 18z" fill="#A8E1C5"/><path d="M80 128 q24 -6 28 -22 q-20 2 -28 20z" fill="#A8E1C5"/>
     ${Array.from({ length: 8 }, (_, i) => `<ellipse cx="80" cy="34" rx="15" ry="24" fill="url(#p)" transform="rotate(${i * 45} 80 66)"/>`).join('')}
     <circle cx="80" cy="66" r="26" fill="url(#c)"/>${face(80, 64, 0.85, { gap: 11 })}<ellipse cx="72" cy="50" rx="10" ry="5" fill="url(#sheen)"/>`),
  moon: svg('Crescent moon', grad('g', '#FFF6DE', '#F6D49E', '#DDB16D'),
    `${sparkle(126, 34, 8)}${sparkle(138, 70, 5, '#C8B5FA')}${sparkle(112, 120, 6, '#AFCBEA')}
     <path d="M98 22 A60 60 0 1 0 128 118 A48 48 0 1 1 98 22Z" fill="url(#g)"/>
     ${eye(40, 76, 1, true)}${eye(58, 82, 1, true)}<ellipse cx="36" cy="90" rx="6" ry="3.8" fill="#F1AEB8" opacity=".75"/>
     <path d="M44 94 q6 5 12 1" stroke="${INK}" stroke-width="2.6" fill="none" stroke-linecap="round"/><path d="M50 36 q-18 18 -20 34" stroke="#fff" stroke-opacity=".45" stroke-width="5" fill="none" stroke-linecap="round"/>`),
  stars: svg('Stars', grad('g', '#FFF6DE', '#F6D49E', '#DDB16D'),
    `${shadow(80, 146, 36)}<path d="M80 22 L95 56 L132 60 L104 84 L112 120 L80 102 L48 120 L56 84 L28 60 L65 56 Z" fill="url(#g)" stroke="#DDB16D" stroke-width="5" stroke-linejoin="round"/>
     ${face(80, 74, 0.9, { gap: 12 })}${sparkle(30, 28, 9, '#C8B5FA')}${sparkle(134, 112, 8, '#AFCBEA')}${sparkle(136, 30, 5, '#F1AEB8')}${sparkle(24, 118, 5, '#A8E1C5')}
     <path d="M70 46 q4 -8 10 -12" stroke="#fff" stroke-opacity=".55" stroke-width="4" fill="none" stroke-linecap="round"/>`),
  heart: svg('Heart', grad('g', '#FFD6DC', '#F1AEB8', '#D98896'),
    `${shadow(80, 146, 36)}<path d="M80 136 C30 104 18 74 26 54 C34 32 64 28 80 52 C96 28 126 32 134 54 C142 74 130 104 80 136Z" fill="url(#g)"/>
     ${face(80, 76, 1, { gap: 15 })}<ellipse cx="52" cy="52" rx="12" ry="7" fill="url(#sheen)" transform="rotate(-30 52 52)"/>${sparkle(136, 30, 7)}`),
  bottle: svg('Baby bottle', grad('g', '#FFFFFF', '#E8F6EF', '#BFE3D0') + grad('n', '#FFE9C9', '#F6D49E', '#E2B56E'),
    `${shadow(80, 150, 30)}<path d="M70 14 q10 -8 20 0 l4 22 h-28z" fill="url(#n)"/><rect x="56" y="34" width="48" height="16" rx="6" fill="#C8B5FA"/>
     <rect x="50" y="48" width="60" height="96" rx="24" fill="url(#g)" stroke="#A8E1C5" stroke-width="3"/>
     <rect x="54" y="100" width="52" height="40" rx="18" fill="#FFF8EC"/><path d="M98 64 h8 M98 76 h8 M98 88 h8" stroke="#7FC6A1" stroke-width="2.4" stroke-linecap="round"/>
     ${face(80, 80, 0.85, { gap: 11 })}<path d="M58 56 v40" stroke="#fff" stroke-opacity=".7" stroke-width="5" stroke-linecap="round"/>`),
  baby: svg('Swaddled baby', grad('s', '#FFE8DA', '#F8D2BC', '#E6B49A') + grad('w', '#E7DEFF', '#C8B5FA', '#A691E0'),
    `${shadow()}<path d="M44 92 Q40 140 80 146 Q120 140 116 92 Q112 70 80 70 Q48 70 44 92Z" fill="url(#w)"/>
     <path d="M48 98 Q80 124 114 92" stroke="#fff" stroke-opacity=".4" stroke-width="4" fill="none"/><path d="M52 118 Q82 132 110 112" stroke="#9D86DA" stroke-width="3" fill="none" stroke-linecap="round"/>
     <circle cx="80" cy="62" r="34" fill="#A691E0"/><circle cx="80" cy="66" r="27" fill="url(#s)"/><path d="M76 40 q6 -6 10 2" stroke="#C99A62" stroke-width="3" fill="none" stroke-linecap="round"/>
     ${face(80, 66, 0.85, { gap: 11, sleepy: true })}${sparkle(126, 40, 6)}${sparkle(34, 48, 4, '#AFCBEA')}`),
};

for (const [name, content] of Object.entries(art)) writeFileSync(new URL(`${name}.svg`, OUT), content);

// App icon: teddy on a Midnight Nursery tile (rounded for "any", full-bleed for maskable/apple).
const teddyInner = art.teddy.replace(/^<svg[^>]*>/, '').replace(/<\/svg>\s*$/, '').replace(/<title[^<]*<\/title>/, '');
const tile = (rounded) => `<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 512 512"><defs><radialGradient id="bg" cx="50%" cy="35%" r="75%"><stop offset="0" stop-color="#2B2747"/><stop offset=".55" stop-color="#171824"/><stop offset="1" stop-color="#101119"/></radialGradient><radialGradient id="glow" cx="50%" cy="50%" r="50%"><stop offset="0" stop-color="#C8B5FA" stop-opacity=".45"/><stop offset="1" stop-color="#C8B5FA" stop-opacity="0"/></radialGradient></defs><rect width="512" height="512" rx="${rounded ? 112 : 0}" fill="url(#bg)"/><circle cx="256" cy="250" r="190" fill="url(#glow)"/><g transform="translate(40 30) scale(2.7)">${teddyInner}</g></svg>\n`;
writeFileSync(new URL('../public/icons/icon.svg', import.meta.url), tile(true));
writeFileSync(new URL('../public/icons/icon-fullbleed.svg', import.meta.url), tile(false));
console.log('Wrote', Object.keys(art).length, 'illustrations + icons');
