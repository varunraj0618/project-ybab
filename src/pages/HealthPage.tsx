import { Link, useParams } from 'react-router-dom';
import { ChevronRight, Stethoscope } from 'lucide-react';
import { TopBar } from '../layouts/AppLayout';
import { healthGuides, EMERGENCY_SIGNS, MEDICAL_DISCLAIMER } from '../data/health';
import { Disclaimer, EmptyState, GlassCard, Illustration, PageHeader, Reveal, SectionHeader, UrgentCard } from '../components/ui';
import { References } from '../components/References';

export function HealthPage() {
  return (
    <div className="page">
      <TopBar />
      <div className="eyebrow">Health &amp; comfort center</div>
      <h1 className="h-display mt-1">Comfort guides</h1>
      <p className="body mt-2">Calm, practical information about common newborn concerns, and clear signs for when to call for help.</p>
      <div className="mt-5"><UrgentCard signs={EMERGENCY_SIGNS} title="Emergency signs come first" /></div>
      <Link to="/health/check" className="glass mt-4 flex items-center gap-4 p-5">
        <div className="flex h-12 w-12 shrink-0 items-center justify-center rounded-2xl bg-sky/15 text-sky"><Stethoscope size={24} aria-hidden /></div>
        <div className="min-w-0 flex-1">
          <div className="text-[16px] font-semibold text-ivory">Symptom observation tool</div>
          <div className="text-[13px] text-mist">Walk through what you’re noticing and see when to call your pediatrician.</div>
        </div>
        <ChevronRight className="text-mist" aria-hidden />
      </Link>
      <SectionHeader title="Common concerns" />
      <div className="grid grid-cols-1 gap-3">
        {healthGuides.map((g, i) => (
          <Reveal key={g.id} delay={i * 0.03}>
            <Link to={`/health/${g.id}`} className="glass flex items-center gap-4 p-4">
              <Illustration name={g.illustration} size={56} decorative />
              <div className="min-w-0 flex-1">
                <div className="text-[16px] font-semibold text-ivory">{g.title}</div>
                <div className="line-clamp-2 text-[13px] text-mist">{g.summary}</div>
              </div>
              <ChevronRight className="shrink-0 text-mist" aria-hidden />
            </Link>
          </Reveal>
        ))}
      </div>
      <Disclaimer className="mt-6">{MEDICAL_DISCLAIMER}</Disclaimer>
    </div>
  );
}

function List({ title, items, tone }: { title: string; items: string[]; tone: string }) {
  return (
    <GlassCard className="mt-3">
      <h2 className="text-[16px] font-semibold" style={{ color: tone }}>{title}</h2>
      <ul className="mt-2 space-y-1.5 text-[14px] leading-snug text-ivory">
        {items.map((s) => <li key={s} className="flex gap-2"><span className="mt-[7px] h-1.5 w-1.5 shrink-0 rounded-full" style={{ background: tone }} />{s}</li>)}
      </ul>
    </GlassCard>
  );
}

export function HealthGuidePage() {
  const { id } = useParams();
  const g = healthGuides.find((x) => x.id === id);
  if (!g) return <div className="page"><PageHeader back="/health" title="Guide not found" /><EmptyState title="We couldn’t find that guide" /></div>;
  return (
    <div className="page">
      <PageHeader back="/health" eyebrow="Comfort guide" title={g.title} />
      <div className="flex items-center gap-4">
        <Illustration name={g.illustration} size={84} decorative />
        <p className="body">{g.summary}</p>
      </div>
      <div className="mt-4"><UrgentCard signs={g.seekUrgentCare} /></div>
      <List title="Often normal" items={g.oftenNormal} tone="#A8E6CF" />
      <List title="Things you can try at home" items={g.tryAtHome} tone="#C9B8FF" />
      <List title="Call your pediatrician if" items={g.callPediatrician} tone="#F6D49E" />
      <References ids={g.references} />
      <Disclaimer className="mt-4">{MEDICAL_DISCLAIMER}</Disclaimer>
    </div>
  );
}
