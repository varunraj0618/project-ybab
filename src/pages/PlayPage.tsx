import { useState } from 'react';
import { Printer } from 'lucide-react';
import { TopBar } from '../layouts/AppLayout';
import { activities, playCategories } from '../data/activities';
import type { PlayCategory as PC } from '../types';
import { ActivityCard } from '../components/ActivityCard';
import { Disclaimer, SectionHeader } from '../components/ui';
import { ContrastStudio } from '../features/play/ContrastStudio';

export function PlayPage() {
  const [cat, setCat] = useState<PC | 'all'>('all');
  const cats = Object.keys(playCategories) as PC[];
  const list = cat === 'all' ? activities : activities.filter((a) => a.category === cat);
  return (
    <div className="page">
      <TopBar />
      <div className="eyebrow">Play studio</div>
      <h1 className="h-display mt-1">Play together</h1>
      <p className="body mt-2">Short, supervised activities. Follow your baby’s lead, and stop when they look away or fuss.</p>
      <SectionHeader title="High-contrast cards" action={<button type="button" className="text-[13px] font-semibold text-lavender no-print" onClick={() => window.print()}><Printer size={14} className="mr-1 inline" />Print</button>} />
      <ContrastStudio />
      <Disclaimer className="mt-3">Keep any screen-based looking very brief. Printed cards and your face are best. The American Academy of Pediatrics and CDC advise against screen time for children under 2, except video calls with loved ones.</Disclaimer>
      <SectionHeader title="Activities" />
      <div className="no-scrollbar -mx-[18px] mb-3 flex gap-2 overflow-x-auto px-[18px]">
        <button type="button" onClick={() => setCat('all')} className={`chip shrink-0 !py-2 ${cat === 'all' ? '!border-lavender !bg-lavender !text-night' : ''}`}>All</button>
        {cats.map((c) => <button key={c} type="button" onClick={() => setCat(c)} className={`chip shrink-0 !py-2 ${cat === c ? '!border-lavender !bg-lavender !text-night' : ''}`}>{playCategories[c]}</button>)}
      </div>
      <div className="space-y-3">{list.map((a) => <ActivityCard key={a.id} activity={a} />)}</div>
    </div>
  );
}
