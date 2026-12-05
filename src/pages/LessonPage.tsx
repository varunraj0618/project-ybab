import { useState } from 'react';
import { useParams, Link, Navigate } from 'react-router-dom';
import { Clock, CheckCircle2, ShieldCheck, BookOpen } from 'lucide-react';
import { lessonById, lessonCategories } from '../data/lessons';
import { useFamily, useApp } from '../features/data/AppProvider';
import { GlassCard, Illustration, PageHeader, Disclaimer, Chip } from '../components/ui';
import { References } from '../components/References';
import { accentHex } from '../data/illustrations';

export function LessonPage() {
  const { id } = useParams();
  const lesson = id ? lessonById[id] : undefined;
  const fam = useFamily();
  const { run } = useApp();
  const [busy, setBusy] = useState(false);
  const [err, setErr] = useState<string | null>(null);
  if (!lesson) return <Navigate to="/library" replace />;
  const done = fam.lessonCompletions.find((c) => c.lessonId === lesson.id);
  const c = accentHex[lesson.accent];

  const toggle = async () => {
    setBusy(true); setErr(null);
    try { await run((r) => r.setLessonDone(lesson.id, !done)); } catch (e) { setErr((e as Error).message); } finally { setBusy(false); }
  };

  return (
    <div className="page">
      <PageHeader back="/library" eyebrow={lessonCategories[lesson.category]} title={lesson.title} />
      <div className="relative mb-4 overflow-hidden rounded-[24px] p-5" style={{ background: `radial-gradient(120% 140% at 90% 0%, ${c}55, #171824 70%)` }}>
        <Chip accent={lesson.accent}><Clock size={12} /> {lesson.readMinutes} min read</Chip>
        <div className="mt-2 flex items-end justify-between">
          <p className="body max-w-[220px] !text-ivory">{lesson.summary}</p>
          <Illustration name={lesson.cover} size={120} decorative />
        </div>
      </div>
      <GlassCard className="space-y-3">
        <div className="flex items-center gap-2 text-[14px] font-semibold text-ivory"><BookOpen size={16} className="text-lavender" /> Why this matters</div>
        {lesson.explanation.map((p) => <p key={p} className="body !text-[15px]">{p}</p>)}
      </GlassCard>
      <h2 className="mt-6 text-[18px] font-semibold text-ivory">What you can do</h2>
      <ol className="mt-3 space-y-2">{lesson.guidance.map((g, i) => <li key={g} className="glass flex gap-3 p-4 text-[14px] text-ivory/95"><span className="flex h-7 w-7 shrink-0 items-center justify-center rounded-full bg-lavender/20 text-[12px] font-bold text-lavender">{i + 1}</span>{g}</li>)}</ol>
      <div className="mt-4 rounded-3xl border border-sky/30 bg-sky/10 p-5">
        <div className="mb-2 flex items-center gap-2 text-[14px] font-semibold text-sky"><ShieldCheck size={16} /> Safety</div>
        <ul className="list-disc space-y-1 pl-5 text-[14px] text-ivory/95">{lesson.safety.map((s) => <li key={s}>{s}</li>)}</ul>
      </div>
      <References ids={lesson.references} />
      {err && <p className="mt-3 text-[13px] text-rose">{err}</p>}
      <button type="button" className={`mt-5 w-full ${done ? 'btn-glass' : 'btn-primary'}`} disabled={busy} onClick={toggle}>
        <CheckCircle2 size={18} /> {done ? `Completed by ${done.completedByName} — undo` : 'Mark as completed'}
      </button>
      <Link to="/library" className="btn-ghost mt-2 w-full">Back to library</Link>
      <Disclaimer className="mt-6" />
    </div>
  );
}
