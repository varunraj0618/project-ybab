import { useMemo, useState } from 'react';
import { Link } from 'react-router-dom';
import { useFamily } from '../features/data/AppProvider';
import { TopBar } from '../layouts/AppLayout';
import { GlassCard, ProgressRing, SectionHeader, Disclaimer, Chip } from '../components/ui';
import { ObservationControl } from '../components/ObservationControl';
import { References } from '../components/References';
import { skills, skillCategories } from '../data/skills';
import type { SkillCategory } from '../types';
import { milestoneCheckpoints, ACT_EARLY_NOTE } from '../data/milestones';
import { getReference } from '../data/references';

export function TrackingPage() {
  const fam = useFamily();
  const bySkill = useMemo(() => new Map(fam.observations.map((o) => [o.skillId, o])), [fam.observations]);
  const observed = fam.observations.filter((o) => o.status === 'observed').length;
  const categories = Object.keys(skillCategories) as SkillCategory[];
  const [cat, setCat] = useState<SkillCategory | 'all'>('all');
  const visible = cat === 'all' ? skills : skills.filter((s) => s.category === cat);
  const upcoming = milestoneCheckpoints.filter((c) => fam.age.months <= c.months || fam.age.months < c.months + 1);

  return (
    <div className="page">
      <TopBar />
      <div className="eyebrow">Keepsake, not a score</div>
      <h1 className="h-display mt-1">Tracking</h1>
      <p className="body mt-2">A developmental passport for {fam.baby.nickname}. Checking things off records what you’ve noticed — it is not a clinical assessment or a developmental score.</p>

      <GlassCard className="mt-5 flex items-center gap-4">
        <ProgressRing value={observed / skills.length} size={84} accent="mint" label={`${observed} of ${skills.length} skills observed`}>
          <div className="text-[18px] font-bold text-ivory">{observed}</div>
          <div className="text-[10px] text-mist">of {skills.length}</div>
        </ProgressRing>
        <div>
          <div className="text-[15px] font-semibold text-ivory">{observed} moments observed</div>
          <div className="text-[13px] text-mist">{fam.observations.filter((o) => o.status === 'not_yet').length} marked not yet · {fam.observations.filter((o) => o.status === 'unsure').length} unsure</div>
        </div>
      </GlassCard>

      <SectionHeader eyebrow="CDC Learn the Signs. Act Early." title="Milestone checkpoints" />
      <p className="mb-3 text-[13px] leading-relaxed text-mist">What most babies (75% or more) do by each age, according to the CDC. This is not a screening tool. Photos and short videos of each milestone are on the CDC pages linked below.</p>
      {upcoming.map((cp) => {
        const ref = getReference(cp.referenceId);
        const due = fam.age.months >= cp.months;
        return (
          <GlassCard key={cp.months} className="mb-3">
            <div className="flex items-center justify-between gap-2">
              <h3 className="text-[17px] font-semibold text-ivory">By {cp.months} months</h3>
              <Chip accent={due ? 'honey' : 'sky'}>{due ? 'Around now' : 'Coming up'}</Chip>
            </div>
            {cp.groups.map((g) => (
              <div key={g.area} className="mt-3">
                <div className="eyebrow mb-1">{g.area}</div>
                <ul className="space-y-1 text-[14px] text-ivory/95">{g.items.map((i) => <li key={i} className="flex gap-2"><span className="mt-[7px] h-1.5 w-1.5 shrink-0 rounded-full bg-lavender" />{i}</li>)}</ul>
              </div>
            ))}
            {ref && <a href={ref.url} target="_blank" rel="noopener noreferrer" className="mt-3 inline-block text-[13px] font-semibold text-lavender">{ref.title} ↗</a>}
          </GlassCard>
        );
      })}
      <p className="mb-2 text-[13px] leading-relaxed text-mist">{ACT_EARLY_NOTE}</p>
      <References ids={['cdc-2m', 'cdc-4m', 'cdc-6m']} title="CDC milestone checklists (with photos & videos)" />

      <SectionHeader eyebrow="Family observations" title="What you’ve noticed" />
      <div className="no-scrollbar -mx-[18px] mb-3 flex gap-2 overflow-x-auto px-[18px]">
        <FilterChip active={cat === 'all'} onClick={() => setCat('all')}>All</FilterChip>
        {categories.map((c) => <FilterChip key={c} active={cat === c} onClick={() => setCat(c)}>{skillCategories[c]}</FilterChip>)}
      </div>
      <div className="space-y-3">
        {visible.map((s) => (
          <div key={s.id} className="glass p-4">
            <div className="eyebrow">{skillCategories[s.category]}</div>
            <h3 className="mt-1 text-[16px] font-semibold text-ivory">{s.name}</h3>
            <p className="mt-1 text-[13px] text-mist">{s.lookFor}</p>
            <div className="mt-3"><ObservationControl skillId={s.id} label={s.name} /></div>
            {bySkill.get(s.id)?.recordedByName && <div className="mt-2 text-[12px] text-mist">Recorded by {bySkill.get(s.id)!.recordedByName}</div>}
          </div>
        ))}
      </div>
      <Link to="/journal" className="btn-glass mt-5 w-full">Save a memory of something you noticed</Link>
      <Disclaimer className="mt-6" />
    </div>
  );
}

function FilterChip({ active, onClick, children }: { active: boolean; onClick: () => void; children: string }) {
  return <button type="button" onClick={onClick} className={`chip shrink-0 !py-2 ${active ? '!border-lavender !bg-lavender !text-night' : ''}`}>{children}</button>;
}
