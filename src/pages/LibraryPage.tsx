import { useMemo, useState } from 'react';
import { Search } from 'lucide-react';
import { useFamily } from '../features/data/AppProvider';
import { TopBar } from '../layouts/AppLayout';
import { LessonCover } from '../components/LessonCover';
import { lessons, lessonCategories } from '../data/lessons';
import type { LessonCategory as LC } from '../types';

export function LibraryPage() {
  const fam = useFamily();
  const done = new Set(fam.lessonCompletions.map((l) => l.lessonId));
  const [q, setQ] = useState('');
  const [cat, setCat] = useState<LC | 'all'>('all');
  const cats = Object.keys(lessonCategories) as LC[];
  const list = useMemo(() => lessons.filter((l) => {
    if (cat !== 'all' && l.category !== cat) return false;
    if (!q.trim()) return true;
    const hay = `${l.title} ${l.summary} ${l.explanation.join(' ')}`.toLowerCase();
    return hay.includes(q.trim().toLowerCase());
  }), [q, cat]);

  return (
    <div className="page">
      <TopBar />
      <div className="eyebrow">Parenting knowledge</div>
      <h1 className="h-display mt-1">Library</h1>
      <p className="body mt-2">{done.size} of {lessons.length} lessons completed. Search or browse by topic.</p>
      <label className="relative mt-4 block">
        <Search size={18} className="absolute left-4 top-1/2 -translate-y-1/2 text-mist" />
        <input className="input pl-11" type="search" placeholder="Search lessons…" value={q} onChange={(e) => setQ(e.target.value)} aria-label="Search lessons" />
      </label>
      <div className="no-scrollbar -mx-[18px] mt-3 flex gap-2 overflow-x-auto px-[18px]">
        <button type="button" onClick={() => setCat('all')} className={`chip shrink-0 !py-2 ${cat === 'all' ? '!border-lavender !bg-lavender !text-night' : ''}`}>All</button>
        {cats.map((c) => <button key={c} type="button" onClick={() => setCat(c)} className={`chip shrink-0 !py-2 ${cat === c ? '!border-lavender !bg-lavender !text-night' : ''}`}>{lessonCategories[c]}</button>)}
      </div>
      <div className="mt-4 grid grid-cols-1 gap-3">
        {list.length === 0 ? <p className="body">No lessons match that search.</p> : list.map((l) => <LessonCover key={l.id} lesson={l} done={done.has(l.id)} wide />)}
      </div>
    </div>
  );
}
