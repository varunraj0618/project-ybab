import { useState } from 'react';
import { ChevronLeft, ChevronRight, Maximize2, X } from 'lucide-react';

type Pattern = { id: string; label: string; render: () => JSX.Element };

const patterns: Pattern[] = [
  { id: 'circles', label: 'Concentric circles', render: () => (
    <svg viewBox="0 0 200 200" className="h-full w-full">{[90, 70, 50, 30, 15].map((r, i) => <circle key={r} cx="100" cy="100" r={r} fill={i % 2 ? '#fff' : '#111'} />)}</svg>
  ) },
  { id: 'stripes', label: 'Vertical stripes', render: () => (
    <svg viewBox="0 0 200 200" className="h-full w-full">{Array.from({ length: 10 }, (_, i) => <rect key={i} x={i * 20} y="0" width="20" height="200" fill={i % 2 ? '#fff' : '#111'} />)}</svg>
  ) },
  { id: 'checker', label: 'Checkerboard', render: () => (
    <svg viewBox="0 0 200 200" className="h-full w-full">{Array.from({ length: 8 }, (_, y) => Array.from({ length: 8 }, (_, x) => <rect key={`${x}${y}`} x={x * 25} y={y * 25} width="25" height="25" fill={(x + y) % 2 ? '#fff' : '#111'} />))}</svg>
  ) },
  { id: 'face', label: 'Simple smiling face', render: () => (
    <svg viewBox="0 0 200 200" className="h-full w-full">
      <rect width="200" height="200" fill="#fff" />
      <circle cx="100" cy="100" r="70" fill="#111" />
      <circle cx="75" cy="90" r="10" fill="#fff" /><circle cx="125" cy="90" r="10" fill="#fff" />
      <path d="M70 120 Q100 150 130 120" stroke="#fff" strokeWidth="8" fill="none" strokeLinecap="round" />
    </svg>
  ) },
  { id: 'shapes', label: 'Geometric shapes', render: () => (
    <svg viewBox="0 0 200 200" className="h-full w-full">
      <rect width="200" height="200" fill="#fff" />
      <circle cx="60" cy="70" r="32" fill="#111" />
      <rect x="110" y="38" width="64" height="64" fill="#111" />
      <polygon points="100,110 160,180 40,180" fill="#111" />
    </svg>
  ) },
  { id: 'animals', label: 'Animal silhouettes', render: () => (
    <svg viewBox="0 0 200 200" className="h-full w-full">
      <rect width="200" height="200" fill="#fff" />
      {/* bunny */}
      <ellipse cx="70" cy="40" rx="10" ry="28" fill="#111" /><ellipse cx="90" cy="40" rx="10" ry="28" fill="#111" />
      <circle cx="80" cy="80" r="28" fill="#111" />
      {/* duck */}
      <ellipse cx="145" cy="140" rx="36" ry="24" fill="#111" />
      <circle cx="125" cy="118" r="20" fill="#111" />
      <polygon points="108,118 88,122 108,130" fill="#111" />
    </svg>
  ) },
];

export function ContrastStudio() {
  const [i, setI] = useState(0);
  const [full, setFull] = useState(false);
  const p = patterns[i];
  const prev = () => setI((n) => (n + patterns.length - 1) % patterns.length);
  const next = () => setI((n) => (n + 1) % patterns.length);
  return (
    <div>
      <div className="overflow-hidden rounded-[24px] border border-white/10 bg-white print:rounded-none print:border-0">
        <div className="mx-auto aspect-square max-h-[360px]">{p.render()}</div>
      </div>
      <div className="mt-3 flex items-center justify-between no-print">
        <button type="button" className="btn-glass !px-3" onClick={prev} aria-label="Previous pattern"><ChevronLeft /></button>
        <div className="text-center text-[13px] font-medium text-ivory">{p.label}<div className="text-[11px] text-mist">{i + 1} of {patterns.length}</div></div>
        <button type="button" className="btn-glass !px-3" onClick={next} aria-label="Next pattern"><ChevronRight /></button>
      </div>
      <button type="button" className="btn-glass no-print mt-2 w-full !min-h-[40px] text-[13px]" onClick={() => setFull(true)}><Maximize2 size={16} /> Full-screen viewer</button>
      {full && (
        <div className="fixed inset-0 z-[60] flex flex-col bg-white no-print" role="dialog" aria-modal="true" aria-label={`High-contrast viewer: ${p.label}`}>
          <button type="button" className="absolute right-3 top-[calc(env(safe-area-inset-top)+10px)] z-10 flex h-11 w-11 items-center justify-center rounded-full bg-black/80 text-white" onClick={() => setFull(false)} aria-label="Close viewer"><X /></button>
          <button type="button" className="flex flex-1 items-center justify-center" onClick={next} aria-label="Next pattern">
            <div className="aspect-square w-full max-w-[90vh]">{p.render()}</div>
          </button>
          <p className="pb-[calc(env(safe-area-inset-bottom)+12px)] text-center text-[12px] text-neutral-600">Tap to change · Hold 20–30 cm from baby’s face · Keep it brief</p>
        </div>
      )}
      <div className="print-only mt-6 grid grid-cols-2 gap-6">
        {patterns.map((x) => <div key={x.id} className="break-inside-avoid"><div className="aspect-square border border-black">{x.render()}</div><div className="mt-1 text-center text-sm text-black">{x.label}</div></div>)}
      </div>
    </div>
  );
}
