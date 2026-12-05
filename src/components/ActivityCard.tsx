import { useState } from 'react';
import { Check, ChevronDown, Clock, ShieldCheck } from 'lucide-react';
import { AnimatePresence, motion } from 'motion/react';
import type { ActivityDefinition } from '../types';
import { Illustration, cx } from './ui';
import { accentHex } from '../data/illustrations';
import { useApp } from '../features/data/AppProvider';
import { toISODate } from '../lib/age';
import { playCategories } from '../data/activities';

export function ActivityCard({ activity, compact }: { activity: ActivityDefinition; compact?: boolean }) {
  const { state, run } = useApp();
  const today = toISODate(new Date());
  const done = state?.activityCompletions.find((c) => c.activityId === activity.id && c.completedOn === today);
  const [open, setOpen] = useState(false);
  const [feedback, setFeedback] = useState('');
  const [busy, setBusy] = useState(false);
  const [err, setErr] = useState<string | null>(null);
  const color = accentHex[activity.accent];

  const toggle = async () => {
    setBusy(true); setErr(null);
    try { await run((r) => r.setActivityDone(activity.id, today, !done)); } catch (e) { setErr((e as Error).message); } finally { setBusy(false); }
  };
  const saveFeedback = async () => {
    if (!feedback.trim()) return;
    setBusy(true);
    try { await run((r) => r.setActivityDone(activity.id, today, true, feedback.trim())); setFeedback(''); } catch (e) { setErr((e as Error).message); } finally { setBusy(false); }
  };

  return (
    <div className={cx('glass overflow-hidden', done && 'border-mint/40')}>
      <div className="flex items-center gap-3 p-4">
        <div className="flex h-14 w-14 shrink-0 items-center justify-center rounded-2xl" style={{ background: `${color}1f` }}>
          <Illustration name={activity.illustration} size={44} decorative />
        </div>
        <button type="button" className="min-w-0 flex-1 text-left" onClick={() => setOpen((o) => !o)} aria-expanded={open}>
          <div className="text-[11px] font-semibold uppercase tracking-wider" style={{ color }}>{playCategories[activity.category]}</div>
          <div className="truncate text-[16px] font-semibold text-ivory">{activity.title}</div>
          <div className="mt-0.5 flex items-center gap-1 text-[12px] text-mist"><Clock size={12} aria-hidden /> {activity.duration}</div>
        </button>
        <button type="button" onClick={toggle} disabled={busy} aria-pressed={!!done} aria-label={done ? `Mark ${activity.title} not done` : `Mark ${activity.title} done today`}
          className={cx('flex h-11 w-11 shrink-0 items-center justify-center rounded-full border transition', done ? 'border-mint bg-mint text-night' : 'border-white/20 text-mist hover:border-mint')}>
          <Check size={20} strokeWidth={3} />
        </button>
      </div>
      {done && <div className="-mt-2 px-4 pb-3 text-[12px] text-mint">Done today by {done.completedByName}{done.feedback ? ` · “${done.feedback}”` : ''}</div>}
      {err && <div className="px-4 pb-3 text-[13px] text-rose">{err}</div>}
      {!compact && (
        <button type="button" onClick={() => setOpen((o) => !o)} className="flex w-full items-center justify-center gap-1 border-t border-white/5 py-2 text-[12px] font-medium text-mist" aria-expanded={open}>
          {open ? 'Hide steps' : 'How to'} <ChevronDown size={14} className={cx('transition', open && 'rotate-180')} />
        </button>
      )}
      <AnimatePresence initial={false}>
        {open && (
          <motion.div initial={{ height: 0, opacity: 0 }} animate={{ height: 'auto', opacity: 1 }} exit={{ height: 0, opacity: 0 }} className="overflow-hidden">
            <div className="space-y-3 px-4 pb-4 text-[14px] text-mist">
              <p><span className="font-semibold text-ivory">Why: </span>{activity.benefit}</p>
              <ol className="list-decimal space-y-1 pl-5 text-ivory/90">{activity.steps.map((s) => <li key={s}>{s}</li>)}</ol>
              <div className="rounded-2xl bg-white/[.04] p-3">
                <div className="mb-1 flex items-center gap-1.5 text-[12px] font-semibold text-sky"><ShieldCheck size={14} /> Safety</div>
                <ul className="list-disc space-y-1 pl-5 text-[13px]">{activity.safety.map((s) => <li key={s}>{s}</li>)}</ul>
              </div>
              {done && (
                <div className="flex gap-2">
                  <input className="input !min-h-[44px] text-[14px]" placeholder="How did it go? (optional)" value={feedback} onChange={(e) => setFeedback(e.target.value)} maxLength={300} aria-label="Activity feedback" />
                  <button className="btn-glass shrink-0" onClick={saveFeedback} disabled={busy || !feedback.trim()}>Save</button>
                </div>
              )}
            </div>
          </motion.div>
        )}
      </AnimatePresence>
    </div>
  );
}
