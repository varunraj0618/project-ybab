import { useEffect, useRef, useState } from 'react';
import { Link } from 'react-router-dom';
import { AnimatePresence, motion } from 'motion/react';
import { ChevronDown, Crosshair, BookOpen, Puzzle, Eye } from 'lucide-react';
import { useFamily } from '../features/data/AppProvider';
import { TopBar } from '../layouts/AppLayout';
import { curriculum, CURRICULUM_DISCLAIMER, PUBLISHED_WEEKS } from '../data/curriculum';
import { Illustration, ProgressBar, cx } from '../components/ui';
import { weekDateRange, formatRange, daysUntilWeek, pad2 } from '../lib/age';
import { accentHex } from '../data/illustrations';
import type { CurriculumWeek } from '../types';

export function StagesPage() {
  const fam = useFamily();
  const current = Math.min(52, fam.age.week);
  const offset = fam.age.usingCorrected ? fam.age.bornEarlyDays : 0;
  const refs = useRef<Record<number, HTMLDivElement | null>>({});
  const [expanded, setExpanded] = useState<number | null>(current);
  const jump = (smooth = true) => refs.current[current]?.scrollIntoView({ behavior: smooth ? 'smooth' : 'auto', block: 'center' });
  useEffect(() => { const t = setTimeout(() => jump(false), 50); return () => clearTimeout(t); }, []); // eslint-disable-line react-hooks/exhaustive-deps

  const lessonsDone = new Set(fam.lessonCompletions.map((l) => l.lessonId));
  const obsBySkill = new Map(fam.observations.map((o) => [o.skillId, o.status]));

  return (
    <div className="page">
      <TopBar />
      <div className="eyebrow">The first year</div>
      <h1 className="h-display mt-1">Stages</h1>
      <p className="body mt-2">Weekly chapters for {fam.baby.nickname}. {PUBLISHED_WEEKS} chapters published; more are on the way.</p>
      <p className="mt-2 text-[12px] leading-relaxed text-mist/90">{CURRICULUM_DISCLAIMER}</p>

      <div className="mt-4 flex justify-end">
        <button type="button" onClick={() => jump()} className="btn-glass min-h-[40px] px-4 text-[13px] shadow-soft"><Crosshair size={16} /> Jump to current week</button>
      </div>

      <div className="relative mt-4">
        <div className="absolute bottom-0 left-[19px] top-0 w-px bg-gradient-to-b from-lavender/60 via-white/10 to-transparent" aria-hidden />
        <ol className="space-y-3">
          {curriculum.map((w) => {
            const isCurrent = w.week === current;
            const isNext = w.week === current + 1;
            const isPast = w.week < current;
            const range = weekDateRange(fam.baby.dateOfBirth, w.week, offset);
            return (
              <li key={w.week} ref={(el) => { refs.current[w.week] = el as HTMLDivElement | null; }} className="relative pl-12">
                <span className={cx('absolute left-[12px] top-6 h-4 w-4 rounded-full border-2', isCurrent ? 'border-lavender bg-lavender shadow-[0_0_14px_#C8B5FA]' : isPast ? 'border-mint bg-mint/60' : 'border-white/25 bg-night')} aria-hidden />
                <WeekCard week={w} range={formatRange(range)} isCurrent={isCurrent} isNext={isNext} countdown={isNext ? daysUntilWeek(fam.baby.dateOfBirth, w.week, new Date(), offset) : 0}
                  lessonsDone={w.lessonIds.filter((l) => lessonsDone.has(l)).length} obsStatus={w.skill ? obsBySkill.get(w.skill.skillId) : undefined}
                  expanded={expanded === w.week} onToggle={() => setExpanded((e) => (e === w.week ? null : w.week))} />
              </li>
            );
          })}
        </ol>
      </div>
    </div>
  );
}

function WeekCard({ week: w, range, isCurrent, isNext, countdown, lessonsDone, obsStatus, expanded, onToggle }: {
  week: CurriculumWeek; range: string; isCurrent: boolean; isNext: boolean; countdown: number; lessonsDone: number; obsStatus?: string; expanded: boolean; onToggle: () => void;
}) {
  const c = accentHex[w.accent];
  const planned = w.status === 'planned';
  return (
    <div className={cx('glass overflow-hidden', isCurrent && 'glow-lavender', planned && 'opacity-80')}>
      {isCurrent && <div className="bg-lavender px-4 py-1 text-[11px] font-bold tracking-[0.16em] text-night">YOU ARE HERE</div>}
      {isNext && <div className="border-b border-white/10 bg-white/5 px-4 py-1 text-[11px] font-bold tracking-[0.16em] text-honey">NEXT CHAPTER · {countdown === 0 ? 'starts today' : `in ${countdown} ${countdown === 1 ? 'day' : 'days'}`}</div>}
      <button type="button" onClick={onToggle} className="flex w-full items-center gap-3 p-4 text-left" aria-expanded={expanded}>
        <div className="min-w-0 flex-1">
          <div className="flex flex-wrap items-baseline gap-x-2 text-[12px] font-semibold"><span className="whitespace-nowrap" style={{ color: c }}>Week {pad2(w.week)}</span><span className="whitespace-nowrap text-mist">{range}</span></div>
          <div className="mt-0.5 text-[18px] font-semibold leading-tight text-ivory">{planned ? 'Chapter in development' : w.chapter}</div>
          {!planned && w.skill && w.challenge && (
            <div className="mt-2 space-y-1 text-[13px]">
              <div className="flex gap-1.5 text-mint"><span className="font-semibold">Skill</span><span className="truncate text-ivory/90">{w.skill.name}</span></div>
              <div className="flex gap-1.5 text-rose"><span className="font-semibold">Challenge</span><span className="truncate text-ivory/90">{w.challenge.title}</span></div>
            </div>
          )}
        </div>
        <Illustration name={w.mascot} size={planned ? 52 : 76} decorative className={planned ? 'opacity-60 grayscale-[40%]' : ''} />
        <ChevronDown size={18} className={cx('shrink-0 text-mist transition', expanded && 'rotate-180')} />
      </button>
      {!planned && (
        <div className="flex items-center gap-3 px-4 pb-4 text-[12px] text-mist">
          <span className="flex items-center gap-1"><BookOpen size={13} /> {w.lessonIds.length} guides</span>
          <span className="flex items-center gap-1"><Puzzle size={13} /> {w.activityIds.length} activities</span>
          <span className="flex items-center gap-1"><Eye size={13} /> {obsStatus === 'observed' ? 'Observed' : obsStatus === 'not_yet' ? 'Not yet' : obsStatus === 'unsure' ? 'Unsure' : 'Not recorded'}</span>
        </div>
      )}
      <AnimatePresence initial={false}>
        {expanded && (
          <motion.div initial={{ height: 0, opacity: 0 }} animate={{ height: 'auto', opacity: 1 }} exit={{ height: 0, opacity: 0 }} className="overflow-hidden">
            <div className="border-t border-white/5 px-4 pb-4 pt-3">
              <p className="body !text-[14px]">{w.intro}</p>
              {!planned && (
                <>
                  <div className="mt-3 flex items-center gap-3"><div className="flex-1"><ProgressBar value={w.lessonIds.length ? lessonsDone / w.lessonIds.length : 0} accent="mint" /></div><span className="text-[12px] text-mist">{lessonsDone}/{w.lessonIds.length} lessons</span></div>
                  <Link to={`/stages/${w.week}`} className="btn-primary mt-4 w-full">Open chapter guide</Link>
                </>
              )}
            </div>
          </motion.div>
        )}
      </AnimatePresence>
    </div>
  );
}
