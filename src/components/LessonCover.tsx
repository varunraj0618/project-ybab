import { Link } from 'react-router-dom';
import { CheckCircle2 } from 'lucide-react';
import type { ParentingLesson } from '../types';
import { accentHex } from '../data/illustrations';
import { lessonCategories } from '../data/lessons';
import { Illustration, cx } from './ui';

export function LessonCover({ lesson, done, wide }: { lesson: ParentingLesson; done?: boolean; wide?: boolean }) {
  const c = accentHex[lesson.accent];
  return (
    <Link to={`/lessons/${lesson.id}`} className={cx('glass block shrink-0 overflow-hidden !p-0', wide ? 'w-full' : 'w-[200px]')}>
      <div className="relative flex h-[104px] items-end justify-between overflow-hidden px-4 pb-2" style={{ background: `radial-gradient(120% 120% at 80% 0%, ${c}55, ${c}12 60%, transparent)` }}>
        <span className="chip !bg-night/50 text-[11px]" style={{ color: c }}>{lessonCategories[lesson.category]}</span>
        <Illustration name={lesson.cover} size={84} decorative className="-mb-3" />
        {done && <CheckCircle2 size={22} className="absolute right-3 top-3 text-mint" aria-label="Completed" />}
      </div>
      <div className="p-4 pt-3">
        <div className="line-clamp-2 text-[15px] font-semibold leading-snug text-ivory">{lesson.title}</div>
        <div className="mt-1 text-[12px] text-mist">{lesson.readMinutes} min read</div>
      </div>
    </Link>
  );
}
