import { useEffect } from 'react';
import { Link, useLocation, useParams } from 'react-router-dom';
import { Sparkles, CloudSun, Puzzle, BookOpen, Eye, HandHeart, Ban, Stethoscope, ListChecks } from 'lucide-react';
import { useFamily } from '../features/data/AppProvider';
import { getWeek, clampWeek } from '../data/curriculum';
import { activityById } from '../data/activities';
import { lessonById } from '../data/lessons';
import { GlassCard, Illustration, PageHeader, SectionHeader, UrgentCard, Disclaimer, Chip, EmptyState } from '../components/ui';
import { ActivityCard } from '../components/ActivityCard';
import { LessonCover } from '../components/LessonCover';
import { ObservationControl } from '../components/ObservationControl';
import { References } from '../components/References';
import { weekDateRange, formatRange, pad2 } from '../lib/age';
import { accentHex } from '../data/illustrations';

function List({ items, icon: Icon, color }: { items: string[]; icon: typeof Eye; color: string }) {
  return (
    <ul className="space-y-2">
      {items.map((t) => <li key={t} className="flex gap-2.5 text-[14px] leading-snug text-ivory/95"><Icon size={16} className="mt-0.5 shrink-0" style={{ color }} aria-hidden />{t}</li>)}
    </ul>
  );
}

export function WeekDetailPage() {
  const { week: param } = useParams();
  const loc = useLocation();
  const fam = useFamily();
  const n = clampWeek(Number(param) || fam.age.week);
  const w = getWeek(n)!;
  const range = weekDateRange(fam.baby.dateOfBirth, n, fam.age.usingCorrected ? fam.age.bornEarlyDays : 0);
  const done = new Set(fam.lessonCompletions.map((l) => l.lessonId));
  const c = accentHex[w.accent];

  useEffect(() => {
    const id = loc.hash.replace('#', '');
    if (id) setTimeout(() => document.getElementById(id)?.scrollIntoView({ behavior: 'smooth', block: 'start' }), 120);
  }, [loc.hash]);

  return (
    <div className="page">
      <PageHeader back="/stages" eyebrow={`Week ${pad2(n)} · ${formatRange(range)}${n === fam.age.week ? ' · This week' : ''}`} title={w.status === 'planned' ? `Chapter ${n}` : w.chapter}
        right={<div className="flex gap-2">{n > 1 && <Link className="btn-glass min-h-[40px] px-3 text-[13px]" to={`/stages/${n - 1}`}>‹ {n - 1}</Link>}{n < 52 && <Link className="btn-glass min-h-[40px] px-3 text-[13px]" to={`/stages/${n + 1}`}>{n + 1} ›</Link>}</div>} />
      <GlassCard className="flex items-center gap-4" style={{ background: `radial-gradient(120% 140% at 90% 0%, ${c}33, rgba(41,42,59,.6) 60%)` }}>
        <p className="body flex-1 !text-[15px]">{w.intro}</p>
        <Illustration name={w.mascot} size={104} />
      </GlassCard>

      {w.status === 'planned' || !w.skill || !w.challenge ? (
        <div className="mt-6"><EmptyState illustration={w.mascot} title="This chapter is being written" body="Use the CDC milestone checkpoints in Tracking and the parenting library in the meantime." action={<Link to="/tracking" className="btn-primary">Open tracking</Link>} /></div>
      ) : (
        <>
          <nav className="no-scrollbar -mx-[18px] mt-4 flex gap-2 overflow-x-auto px-[18px]" aria-label="Sections">
            {[['skill', 'A · Skill'], ['challenge', 'B · Challenge'], ['activities', 'C · Activities'], ['lessons', 'D · Lessons']].map(([id, label]) => (
              <a key={id} href={`#/stages/${n}#${id}`} onClick={(e) => { e.preventDefault(); document.getElementById(id)?.scrollIntoView({ behavior: 'smooth' }); }} className="chip shrink-0 !py-2 text-[13px]">{label}</a>
            ))}
          </nav>

          <section id="skill" className="scroll-mt-6">
            <SectionHeader eyebrow="Section A · Signature skill" title={w.skill.name} />
            <GlassCard className="space-y-4">
              <div className="flex items-center gap-2"><Sparkles size={18} className="text-mint" /><Chip accent="mint">Why it matters</Chip></div>
              <p className="body !text-[15px]">{w.skill.whyItMatters}</p>
              <div><div className="eyebrow mb-2">What to observe</div><List items={w.skill.observe} icon={Eye} color={accentHex.mint} /></div>
              <div><div className="eyebrow mb-2">How to encourage it</div><List items={w.skill.encourage} icon={HandHeart} color={accentHex.lavender} /></div>
              <div className="rounded-2xl bg-mint/10 p-3 text-[14px] text-ivory"><span className="font-semibold text-mint">Visual cue: </span>{w.skill.visualCue}</div>
              <ObservationControl skillId={w.skill.skillId} label={w.skill.name} />
              <References ids={w.skill.videoReferences} title="Milestone photos & videos (CDC)" />
            </GlassCard>
          </section>

          <section id="challenge" className="scroll-mt-6">
            <SectionHeader eyebrow="Section B · Possible challenge" title={w.challenge.title} />
            <GlassCard className="space-y-4">
              <div className="flex items-center gap-2"><CloudSun size={18} className="text-rose" /><Chip accent="rose">Not every baby experiences this</Chip></div>
              <p className="body !text-[15px]">{w.challenge.description}</p>
              <div><div className="eyebrow mb-1">Why it may occur</div><p className="text-[14px] leading-relaxed text-ivory/95">{w.challenge.whyItMayOccur}</p></div>
              <div><div className="eyebrow mb-2">Common signs</div><List items={w.challenge.commonSigns} icon={Eye} color={accentHex.sky} /></div>
              <div><div className="eyebrow mb-2">Step by step</div>
                <ol className="space-y-2">{w.challenge.steps.map((s, i) => <li key={s} className="flex gap-3 text-[14px] text-ivory/95"><span className="flex h-6 w-6 shrink-0 items-center justify-center rounded-full bg-lavender/20 text-[12px] font-bold text-lavender">{i + 1}</span>{s}</li>)}</ol>
              </div>
              <div><div className="eyebrow mb-2">What to avoid</div><List items={w.challenge.avoid} icon={Ban} color={accentHex.honey} /></div>
              <div className="rounded-2xl border border-honey/30 bg-honey/10 p-4">
                <div className="mb-2 flex items-center gap-2 text-[14px] font-semibold text-honey"><Stethoscope size={16} /> Call your pediatrician if</div>
                <List items={w.challenge.callPediatrician} icon={ListChecks} color={accentHex.honey} />
              </div>
            </GlassCard>
            <div className="mt-3"><UrgentCard signs={w.challenge.urgentSigns} /></div>
          </section>

          <section id="activities" className="scroll-mt-6">
            <SectionHeader eyebrow="Section C · Daily activities" title="Play together" action={<Puzzle size={18} className="text-mist" />} />
            <div className="space-y-3">{w.activityIds.map((id) => <ActivityCard key={id} activity={activityById[id]} />)}</div>
          </section>

          <section id="lessons" className="scroll-mt-6">
            <SectionHeader eyebrow="Section D · Parenting lessons" title={`${w.lessonIds.filter((l) => done.has(l)).length} of ${w.lessonIds.length} completed`} action={<BookOpen size={18} className="text-mist" />} />
            <div className="grid grid-cols-1 gap-3">{w.lessonIds.map((id) => <LessonCover key={id} lesson={lessonById[id]} done={done.has(id)} wide />)}</div>
          </section>
          <References ids={w.references} title="Sources for this chapter" />
        </>
      )}
      <Disclaimer className="mt-6" />
    </div>
  );
}
