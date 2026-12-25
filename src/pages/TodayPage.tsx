import { Link } from 'react-router-dom';
import { ArrowRight, BookHeart, HeartHandshake, Sparkles, CloudSun, Eye, Milk } from 'lucide-react';
import { useFamily } from '../features/data/AppProvider';
import { TopBar } from '../layouts/AppLayout';
import { GlassCard, Illustration, ProgressBar, ProgressRing, Reveal, SectionHeader, UrgentCard, Disclaimer, Chip } from '../components/ui';
import { ActivityCard } from '../components/ActivityCard';
import { LessonCover } from '../components/LessonCover';
import { getWeek, clampWeek, CURRICULUM_DISCLAIMER, URGENT_BASELINE } from '../data/curriculum';
import { activityById } from '../data/activities';
import { lessonById } from '../data/lessons';
import { skills } from '../data/skills';
import { pad2 } from '../lib/age';
import { timeGreeting, relativeTime } from '../lib/greeting';
import { lastFeed, lastDiaper, feedDetail, readVolumeUnit, DIAPER_LABELS, formatElapsed } from '../features/tracker/trackerMath';
import { accentHex } from '../data/illustrations';

export function TodayPage() {
  const fam = useFamily();
  const { age, baby, profile } = fam;
  const wk = getWeek(clampWeek(age.week))!;
  const published = wk.status === 'published';
  const doneLessons = new Set(fam.lessonCompletions.map((l) => l.lessonId));
  const observed = fam.observations.filter((o) => o.status === 'observed').length;
  const weekObs = wk.skill ? fam.observations.find((o) => o.skillId === wk.skill!.skillId) : undefined;
  const dayOfWeek = ((age.correctedDays ?? age.days) % 7) + 1;
  const latestFeed = lastFeed(fam.feedLogs ?? []);
  const latestDiaper = lastDiaper(fam.diaperLogs ?? []);
  const unit = readVolumeUnit();

  return (
    <div className="page">
      <TopBar />
      <Reveal>
        <div className="eyebrow">{timeGreeting()} · {baby.nickname}</div>
        <h1 className="h-display mt-1">Hello, {profile.displayName}.</h1>
        <p className="mt-2 text-[22px] font-semibold leading-tight tracking-tight text-lavender">{age.days} {age.days === 1 ? 'day' : 'days'} of little wonders.</p>
      </Reveal>

      <Reveal delay={0.05}>
        <Link to={`/stages/${wk.week}`} className="block">
          <GlassCard glow className="mt-5 overflow-hidden">
            <div className="flex items-start justify-between gap-2">
              <div className="min-w-0">
                <div className="eyebrow !text-lavender">Chapter {pad2(wk.week)}</div>
                <h2 className="mt-1 text-[28px] font-bold leading-tight tracking-tight text-ivory">{wk.chapter}</h2>
                <div className="mt-3 flex flex-wrap gap-1.5">
                  <Chip>{age.days} days</Chip>
                  <Chip>{age.weeks}w {age.remainderDays}d</Chip>
                  <Chip>{age.months} {age.months === 1 ? 'month' : 'months'}</Chip>
                  {age.usingCorrected && <Chip accent="honey">Corrected age</Chip>}
                </div>
              </div>
              <Illustration name={wk.mascot} size={112} className="-mr-2 -mt-1 shrink-0" />
            </div>
            <p className="body mt-3">{wk.intro}</p>
            <div className="mt-4 flex items-center gap-3">
              <div className="flex-1"><ProgressBar value={dayOfWeek / 7} /></div>
              <span className="text-[12px] font-medium text-mist">Day {dayOfWeek} of 7</span>
            </div>
            <div className="mt-4 flex items-center gap-1 text-[14px] font-semibold text-lavender">Open this week’s guide <ArrowRight size={16} /></div>
          </GlassCard>
        </Link>
      </Reveal>

      {published && wk.skill && wk.challenge && (
        <Reveal delay={0.1} className="mt-3 grid grid-cols-2 gap-3">
          <Link to={`/stages/${wk.week}#skill`} className="glass block p-4">
            <Sparkles size={18} className="text-mint" aria-hidden />
            <div className="eyebrow mt-2">Signature skill</div>
            <div className="mt-1 text-[16px] font-semibold leading-snug text-ivory">{wk.skill.name}</div>
            <div className="mt-2 text-[12px] text-mist">{weekObs ? `Marked: ${weekObs.status === 'observed' ? 'Observed' : weekObs.status === 'not_yet' ? 'Not yet' : 'Unsure'}` : 'Not recorded yet'}</div>
          </Link>
          <Link to={`/stages/${wk.week}#challenge`} className="glass block p-4">
            <CloudSun size={18} className="text-rose" aria-hidden />
            <div className="eyebrow mt-2">Possible challenge</div>
            <div className="mt-1 text-[16px] font-semibold leading-snug text-ivory">{wk.challenge.title}</div>
            <div className="mt-2 text-[12px] text-mist">Tips & when to call</div>
          </Link>
        </Reveal>
      )}

      <Link to="/tracker" className="glass mt-3 flex items-center gap-4 p-4">
        <div className="flex h-12 w-12 items-center justify-center rounded-2xl bg-honey/15"><Milk className="text-honey" size={22} /></div>
        <div className="min-w-0 flex-1">
          <div className="text-[15px] font-semibold text-ivory">Feeds, pumps & diapers</div>
          <div className="text-[13px] text-mist">
            {latestFeed ? `${formatElapsed(latestFeed.startedAt)} since last feed · ${feedDetail(latestFeed, unit)}` : 'Log the first feed'}
            {latestDiaper ? ` · last diaper ${DIAPER_LABELS[latestDiaper.diaperType].toLowerCase()}` : ''}
          </div>
        </div>
        <ArrowRight size={18} className="text-mist" />
      </Link>

      <SectionHeader eyebrow="Play studio" title="Today’s three activities" action={<Link to="/play" className="text-[13px] font-semibold text-lavender">All play</Link>} />
      <div className="space-y-3">
        {(wk.activityIds.length ? wk.activityIds : ['face-time', 'floor-tummy-time', 'narrate-the-day']).slice(0, 3).map((id) => <ActivityCard key={id} activity={activityById[id]} />)}
      </div>

      <SectionHeader eyebrow="Parenting lessons" title="Recommended for this week" action={<Link to="/library" className="text-[13px] font-semibold text-lavender">Library</Link>} />
      <div className="no-scrollbar -mx-[18px] flex gap-3 overflow-x-auto px-[18px] pb-1">
        {(wk.lessonIds.length ? wk.lessonIds : ['safe-newborn-sleep', 'early-language-exposure', 'preparing-pediatrician-visits']).map((id) => <LessonCover key={id} lesson={lessonById[id]} done={doneLessons.has(id)} />)}
      </div>

      <SectionHeader eyebrow="Developmental passport" title="Observations" />
      <Link to="/tracking" className="glass flex items-center gap-4 p-4">
        <ProgressRing value={observed / skills.length} size={68} accent="mint" label={`${observed} of ${skills.length} skills observed`}>
          <span className="text-[15px] font-bold text-ivory">{observed}</span>
        </ProgressRing>
        <div className="min-w-0 flex-1">
          <div className="text-[15px] font-semibold text-ivory">{observed} moments observed</div>
          <div className="text-[13px] text-mist">A keepsake of what you’ve noticed — not a score.</div>
          {wk.skill && <div className="mt-1 flex items-center gap-1 text-[12px] text-lavender"><Eye size={12} /> Watch for: {wk.skill.name.toLowerCase()}</div>}
        </div>
        <ArrowRight size={18} className="text-mist" />
      </Link>

      <SectionHeader eyebrow="Together" title="Recent family activity" action={<Link to="/family" className="text-[13px] font-semibold text-lavender">Family</Link>} />
      <GlassCard className="!p-2">
        {fam.events.length === 0 ? (
          <p className="p-3 text-[14px] text-mist">Nothing yet — complete an activity and your partner will see it here.</p>
        ) : (
          <ul>
            {fam.events.slice(0, 4).map((e) => {
              const m = fam.members.find((x) => x.userId === e.actorId);
              const color = m?.role === 'Mom' ? accentHex.rose : m?.role === 'Dad' ? accentHex.sky : accentHex.lavender;
              return (
                <li key={e.id} className="flex items-center gap-3 rounded-2xl p-3">
                  <span className="flex h-9 w-9 shrink-0 items-center justify-center rounded-full text-[13px] font-bold text-night" style={{ background: color }}>{e.actorName.slice(0, 1)}</span>
                  <span className="min-w-0 flex-1 text-[14px] leading-snug text-ivory">{e.summary}</span>
                  <span className="shrink-0 text-[11px] text-mist">{relativeTime(e.createdAt)}</span>
                </li>
              );
            })}
          </ul>
        )}
      </GlassCard>

      <SectionHeader eyebrow="Safety & reassurance" title="You’re doing great" />
      <GlassCard className="mb-3">
        <div className="flex gap-3">
          <HeartHandshake className="mt-0.5 shrink-0 text-mint" size={20} aria-hidden />
          <p className="body">{CURRICULUM_DISCLAIMER} Trust your instincts — you know your baby best.</p>
        </div>
      </GlassCard>
      <UrgentCard signs={URGENT_BASELINE} compact />

      <Link to="/journal" className="glass mt-3 flex items-center gap-4 p-4">
        <div className="flex h-12 w-12 items-center justify-center rounded-2xl bg-rose/15"><BookHeart className="text-rose" size={22} /></div>
        <div className="flex-1">
          <div className="text-[15px] font-semibold text-ivory">Magic Memories</div>
          <div className="text-[13px] text-mist">{fam.journal.length} {fam.journal.length === 1 ? 'memory' : 'memories'} saved · add today’s moment</div>
        </div>
        <ArrowRight size={18} className="text-mist" />
      </Link>
      <Disclaimer className="mt-6" />
    </div>
  );
}
