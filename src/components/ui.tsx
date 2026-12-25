import { type ReactNode, type HTMLAttributes } from 'react';
import { motion, useReducedMotion } from 'motion/react';
import { AlertTriangle, ChevronLeft, Info, Phone } from 'lucide-react';
import { Link, useNavigate } from 'react-router-dom';
import { illustrations, accentHex } from '../data/illustrations';
import type { Accent, IllustrationKey } from '../types';

export function cx(...c: (string | false | null | undefined)[]) {
  return c.filter(Boolean).join(' ');
}

export function GlassCard({ className, children, glow, ...rest }: HTMLAttributes<HTMLDivElement> & { glow?: boolean }) {
  return <div className={cx('glass p-5', glow && 'glow-lavender', className)} {...rest}>{children}</div>;
}

export function Reveal({ children, delay = 0, className }: { children: ReactNode; delay?: number; className?: string }) {
  const reduce = useReducedMotion();
  return (
    <motion.div className={className} initial={reduce ? false : { opacity: 0, y: 14 }} animate={{ opacity: 1, y: 0 }} transition={{ type: 'spring', stiffness: 260, damping: 28, delay }}>
      {children}
    </motion.div>
  );
}

export function Illustration({ name, size = 96, className, decorative = false }: { name: IllustrationKey; size?: number; className?: string; decorative?: boolean }) {
  const ill = illustrations[name];
  return <img src={ill.src} width={size} height={size} alt={decorative ? '' : ill.label} aria-hidden={decorative || undefined} className={cx('select-none drop-shadow-[0_10px_18px_rgba(0,0,0,.35)]', className)} draggable={false} />;
}

export function ProgressRing({ value, size = 64, stroke = 7, accent = 'lavender', label, children }: { value: number; size?: number; stroke?: number; accent?: Accent; label?: string; children?: ReactNode }) {
  const reduce = useReducedMotion();
  const r = (size - stroke) / 2;
  const c = 2 * Math.PI * r;
  const v = Math.max(0, Math.min(1, value));
  return (
    <div className="relative inline-flex items-center justify-center" style={{ width: size, height: size }} role="img" aria-label={label ?? `${Math.round(v * 100)}% complete`}>
      <svg width={size} height={size} className="-rotate-90">
        <circle cx={size / 2} cy={size / 2} r={r} stroke="rgba(255,255,255,.1)" strokeWidth={stroke} fill="none" />
        <motion.circle cx={size / 2} cy={size / 2} r={r} stroke={accentHex[accent]} strokeWidth={stroke} fill="none" strokeLinecap="round" strokeDasharray={c}
          initial={reduce ? false : { strokeDashoffset: c }} animate={{ strokeDashoffset: c * (1 - v) }} transition={{ type: 'spring', stiffness: 60, damping: 18 }} />
      </svg>
      <div className="absolute inset-0 flex items-center justify-center text-center">{children}</div>
    </div>
  );
}

export function ProgressBar({ value, accent = 'lavender' }: { value: number; accent?: Accent }) {
  const reduce = useReducedMotion();
  return (
    <div className="h-1.5 w-full overflow-hidden rounded-full bg-white/10" role="progressbar" aria-valuenow={Math.round(value * 100)} aria-valuemin={0} aria-valuemax={100}>
      <motion.div className="h-full rounded-full" style={{ background: accentHex[accent] }} initial={reduce ? false : { width: 0 }} animate={{ width: `${Math.round(Math.max(0, Math.min(1, value)) * 100)}%` }} transition={{ type: 'spring', stiffness: 80, damping: 20 }} />
    </div>
  );
}

export function SectionHeader({ eyebrow, title, action }: { eyebrow?: string; title: string; action?: ReactNode }) {
  return (
    <div className="mb-3 mt-7 flex items-end justify-between gap-3">
      <div>
        {eyebrow && <div className="eyebrow mb-1">{eyebrow}</div>}
        <h2 className="text-[19px] font-semibold tracking-tight text-ivory">{title}</h2>
      </div>
      {action}
    </div>
  );
}

export function PageHeader({ title, eyebrow, back, right }: { title: string; eyebrow?: string; back?: string | boolean; right?: ReactNode }) {
  const nav = useNavigate();
  return (
    <header className="mb-5">
      <div className="flex min-h-[44px] items-center justify-between">
        {back ? (
          <button type="button" onClick={() => (typeof back === 'string' ? nav(back) : nav(-1))} className="btn-glass -ml-1 h-11 w-11 !px-0" aria-label="Back">
            <ChevronLeft size={22} />
          </button>
        ) : <span />}
        {right}
      </div>
      {eyebrow && <div className="eyebrow mt-3">{eyebrow}</div>}
      <h1 className="h-display mt-1">{title}</h1>
    </header>
  );
}

export function Disclaimer({ children, className }: { children?: ReactNode; className?: string }) {
  return (
    <div className={cx('flex gap-3 rounded-2xl border border-white/10 bg-white/[.04] p-4 text-[13px] leading-relaxed text-mist', className)}>
      <Info size={18} className="mt-0.5 shrink-0 text-sky" aria-hidden />
      <p>{children ?? 'Educational information only — not medical advice. Every baby develops at their own pace. Contact your pediatrician with any concerns; in an emergency call 911.'}</p>
    </div>
  );
}

export function UrgentCard({ signs, title = 'Seek medical care right away if you notice', compact }: { signs: string[]; title?: string; compact?: boolean }) {
  return (
    <div className="rounded-3xl border border-rose/50 bg-[rgba(241,174,184,.10)] p-5" role="alert">
      <div className="mb-2 flex items-center gap-2 text-[15px] font-semibold text-rose"><AlertTriangle size={18} aria-hidden /> {title}</div>
      <ul className="space-y-1.5 text-[14px] leading-snug text-ivory">
        {(compact ? signs.slice(0, 3) : signs).map((s) => <li key={s} className="flex gap-2"><span className="mt-[7px] h-1.5 w-1.5 shrink-0 rounded-full bg-rose" />{s}</li>)}
      </ul>
      <div className="mt-3 flex flex-wrap gap-2">
        <a href="tel:911" className="btn min-h-[40px] bg-rose px-4 text-night"><Phone size={16} /> Call 911</a>
        <Link to="/health" className="btn min-h-[40px] border border-rose/40 px-4 text-rose">Health center</Link>
      </div>
    </div>
  );
}

export function EmptyState({ illustration = 'stars', title, body, action }: { illustration?: IllustrationKey; title: string; body?: string; action?: ReactNode }) {
  return (
    <div className="glass flex flex-col items-center p-8 text-center">
      <Illustration name={illustration} size={88} decorative />
      <h3 className="mt-3 text-[17px] font-semibold text-ivory">{title}</h3>
      {body && <p className="body mt-1 max-w-xs">{body}</p>}
      {action && <div className="mt-4">{action}</div>}
    </div>
  );
}

export function Skeleton({ className }: { className?: string }) {
  return <div className={cx('skeleton', className)} aria-hidden />;
}

export function LoadingScreen() {
  return (
    <div className="page space-y-4" aria-busy="true" aria-label="Loading">
      <Skeleton className="h-6 w-32" /><Skeleton className="h-10 w-64" /><Skeleton className="h-48 w-full" />
      <div className="grid grid-cols-2 gap-3"><Skeleton className="h-28" /><Skeleton className="h-28" /></div>
    </div>
  );
}

export function ErrorNote({ message, onRetry }: { message: string; onRetry?: () => void }) {
  return (
    <div role="alert" className="rounded-2xl border border-rose/40 bg-rose/10 p-4 text-[14px] text-ivory">
      <div className="flex items-start gap-2"><AlertTriangle size={18} className="mt-0.5 shrink-0 text-rose" /> <span>{message}</span></div>
      {onRetry && <button className="btn-ghost mt-2 min-h-[36px] px-0" onClick={onRetry}>Try again</button>}
    </div>
  );
}

export function Chip({ children, accent }: { children: ReactNode; accent?: Accent }) {
  return <span className="chip" style={accent ? { color: accentHex[accent], borderColor: `${accentHex[accent]}44`, background: `${accentHex[accent]}14` } : undefined}>{children}</span>;
}
