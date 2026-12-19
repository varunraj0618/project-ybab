import { useEffect, useMemo, useState, type CSSProperties, type FormEvent, type ReactNode } from 'react';
import { createPortal } from 'react-dom';
import { Droplets, Milk, Pencil, Plus, SlidersHorizontal, Timer, Trash2 } from 'lucide-react';
import { useApp, useFamily } from '../features/data/AppProvider';
import { TopBar } from '../layouts/AppLayout';
import { Disclaimer, EmptyState, ErrorNote, GlassCard, SectionHeader, cx } from '../components/ui';
import type { DiaperInput, DiaperLog, DiaperType, FeedInput, FeedLog, FeedType, PumpInput, PumpLog, VolumeUnit } from '../types';
import { startOfDay, toISODate } from '../lib/age';
import {
  BOTTLE_COLOR, DIAPER_ACCENT, DIAPER_COLORS, DIAPER_LABELS, DIAPER_REPORT_LABELS, DIAPER_TYPES,
  FEED_COLORS, FEED_LABELS, FEED_SHORT, FEED_TYPES, PUMP_COLOR,
  aggregateSummaries, displayQuantity, feedDetail, formatClock, formatDuration, formatElapsed,
  isBottle, isNursing, lastDiaper, lastFeed, lastPump, logsOnDay, minutesSinceMidnight, mlToOz,
  parseQuantityToMl, pumpDetail, pumpTotalMl, readVolumeUnit, summarizeDay, summarizeRange,
  weekDays, writeVolumeUnit,
} from '../features/tracker/trackerMath';

type View = 'day' | 'week' | 'list' | 'summary';
type CategoryFilter = { pump: boolean; feeds: boolean; diapers: boolean };

const NURSE_SIDES: { type: FeedType; label: string }[] = [
  { type: 'breast_nursing_left', label: 'Left' },
  { type: 'breast_nursing_right', label: 'Right' },
  { type: 'breast_nursing_both', label: 'Both' },
];
const WEEKDAYS = ['Su', 'Mo', 'Tu', 'We', 'Th', 'Fr', 'Sa'];

export function TrackerPage() {
  const fam = useFamily();
  const { run } = useApp();
  const [view, setView] = useState<View>('day');
  const [unit, setUnit] = useState<VolumeUnit>(() => readVolumeUnit());
  const [now, setNow] = useState(() => new Date());
  const [day, setDay] = useState(() => startOfDay(new Date()));
  const [filterOpen, setFilterOpen] = useState(false);
  const [filter, setFilter] = useState<CategoryFilter>({ pump: true, feeds: true, diapers: true });
  const [error, setError] = useState<string | null>(null);
  const [busy, setBusy] = useState(false);
  const [feedSheet, setFeedSheet] = useState<Partial<FeedInput> | null>(null);
  const [diaperSheet, setDiaperSheet] = useState<Partial<DiaperInput> | null>(null);
  const [pumpSheet, setPumpSheet] = useState<Partial<PumpInput> | null>(null);
  const [timer, setTimer] = useState<{ feedType: FeedType; startedAt: string } | null>(null);
  const [pumpTimer, setPumpTimer] = useState<string | null>(null);

  useEffect(() => {
    const t = setInterval(() => setNow(new Date()), 1000);
    return () => clearInterval(t);
  }, []);

  const feeds = fam.feedLogs ?? [];
  const diapers = fam.diaperLogs ?? [];
  const pumps = fam.pumpLogs ?? [];
  const latestFeed = lastFeed(feeds);
  const latestDiaper = lastDiaper(diapers);
  const latestPump = lastPump(pumps);
  const daySummary = summarizeDay(feeds, diapers, day, pumps);
  const todaySummary = summarizeDay(feeds, diapers, now, pumps);
  const week = summarizeRange(feeds, diapers, day, 7, pumps);
  const weekAgg = aggregateSummaries(weekDays(day).map((d) => summarizeDay(feeds, diapers, d, pumps)));

  const toggleUnit = (next: VolumeUnit) => { setUnit(next); writeVolumeUnit(next); };

  const act = async (fn: () => Promise<void>) => {
    setBusy(true); setError(null);
    try { await fn(); } catch (e) { setError((e as Error).message); } finally { setBusy(false); }
  };

  const startNurse = (feedType: FeedType) => setTimer({ feedType, startedAt: new Date().toISOString() });
  const stopNurse = () => {
    if (!timer) return;
    const endedAt = new Date().toISOString();
    const durationSeconds = Math.max(0, Math.round((Date.now() - new Date(timer.startedAt).getTime()) / 1000));
    void act(async () => {
      await run((r) => r.saveFeed({ startedAt: timer.startedAt, endedAt, durationSeconds, feedType: timer.feedType }));
      setTimer(null);
    });
  };
  const stopPump = () => {
    if (!pumpTimer) return;
    const endedAt = new Date().toISOString();
    const durationSeconds = Math.max(0, Math.round((Date.now() - new Date(pumpTimer).getTime()) / 1000));
    setPumpSheet({ startedAt: pumpTimer, endedAt, durationSeconds, notes: '' });
    setPumpTimer(null);
  };

  return (
    <div className="page">
      <TopBar />
      <div className="flex items-start justify-between gap-3">
        <div>
          <div className="eyebrow">{fam.baby.nickname} · Reports</div>
          <h1 className="h-display mt-1">Tracker</h1>
          <p className="body mt-2">A calm log for {fam.baby.nickname}. Both parents see the same timeline.</p>
        </div>
        <div className="seg !p-0.5 text-[12px]">
          <button type="button" className={cx('rounded-full px-2.5 py-1 font-semibold', unit === 'ml' ? 'bg-white text-night' : 'text-mist')} onClick={() => toggleUnit('ml')}>mL</button>
          <button type="button" className={cx('rounded-full px-2.5 py-1 font-semibold', unit === 'oz' ? 'bg-white text-night' : 'text-mist')} onClick={() => toggleUnit('oz')}>oz</button>
        </div>
      </div>

      <GlassCard glow className="mt-5">
        <div className="eyebrow">Time since last feed</div>
        <div className="mt-1 font-bold tracking-tight text-ivory" style={{ fontSize: 36, lineHeight: 1.05 }} aria-live="polite">
          {latestFeed ? formatElapsed(latestFeed.startedAt, now) : '—'}
        </div>
        <p className="mt-2 text-[14px] text-mist">
          {latestFeed ? `${feedDetail(latestFeed, unit)} · ${formatClock(latestFeed.startedAt)}` : 'No feeds logged yet. Start with a one-tap log below.'}
        </p>
        <div className="mt-4 grid grid-cols-3 gap-2">
          <div className="rounded-2xl bg-white/5 p-3">
            <div className="eyebrow">Last diaper</div>
            <div className="mt-1 text-[14px] font-semibold text-ivory">{latestDiaper ? DIAPER_LABELS[latestDiaper.diaperType] : '—'}</div>
          </div>
          <div className="rounded-2xl bg-white/5 p-3">
            <div className="eyebrow">Last pump</div>
            <div className="mt-1 text-[14px] font-semibold text-ivory">{latestPump ? displayQuantity(pumpTotalMl(latestPump), unit) || 'Logged' : '—'}</div>
          </div>
          <div className="rounded-2xl bg-white/5 p-3">
            <div className="eyebrow">Today</div>
            <div className="mt-1 text-[14px] font-semibold text-ivory">{todaySummary.feedCount} feeds</div>
          </div>
        </div>
      </GlassCard>

      <div className="mt-4 flex items-center gap-2">
        <div className="seg min-w-0 flex-1" role="tablist" aria-label="Report view">
          {([['day', 'Day'], ['week', 'Week'], ['list', 'List'], ['summary', 'Summary']] as [View, string][]).map(([id, label]) => (
            <button key={id} type="button" role="tab" aria-selected={view === id} onClick={() => setView(id)} className={cx('seg-btn', view === id && 'seg-btn-on')}>{label}</button>
          ))}
        </div>
        <button type="button" className={cx('glass-pill flex h-11 w-11 items-center justify-center text-ivory', filterOpen && 'glow-lavender')} aria-label="Filter categories" aria-expanded={filterOpen} onClick={() => setFilterOpen((v) => !v)}>
          <SlidersHorizontal size={18} />
        </button>
      </div>
      {filterOpen && (
        <div className="mt-2 flex flex-wrap gap-2">
          {([['pump', 'Pump'], ['feeds', 'Bottle / Nursing'], ['diapers', 'Diapers']] as [keyof CategoryFilter, string][]).map(([key, label]) => (
            <button key={key} type="button" aria-pressed={filter[key]} onClick={() => setFilter((f) => ({ ...f, [key]: !f[key] }))} className={cx('chip !py-2', filter[key] ? '!border-white !bg-white !text-night' : '!opacity-60')}>{label}</button>
          ))}
        </div>
      )}

      {view !== 'list' && <WeekStrip day={day} onSelect={setDay} />}

      {error && <div className="mt-3"><ErrorNote message={error} /></div>}

      {view === 'day' && (
        <>
          <SummaryCards summary={daySummary} unit={unit} filter={filter} />
          <DayTimeline day={day} feeds={feeds} diapers={diapers} pumps={pumps} unit={unit} filter={filter} />
        </>
      )}
      {view === 'week' && (
        <>
          <SummaryCards summary={weekAgg} unit={unit} filter={filter} />
          <WeekBars week={week} />
        </>
      )}
      {view === 'list' && (
        <HistoryView
          feeds={feeds} diapers={diapers} pumps={pumps} unit={unit} filter={filter}
          onEditFeed={(f) => setFeedSheet({ id: f.id, startedAt: f.startedAt, endedAt: f.endedAt, durationSeconds: f.durationSeconds, feedType: f.feedType, quantityMl: f.quantityMl, notes: f.notes })}
          onEditDiaper={(d) => setDiaperSheet({ id: d.id, changedAt: d.changedAt, diaperType: d.diaperType, notes: d.notes })}
          onEditPump={(p) => setPumpSheet({ id: p.id, startedAt: p.startedAt, endedAt: p.endedAt, durationSeconds: p.durationSeconds, leftMl: p.leftMl, rightMl: p.rightMl, totalMl: p.totalMl, notes: p.notes })}
          onDeleteFeed={(id) => void act(() => run((r) => r.deleteFeed(id)))}
          onDeleteDiaper={(id) => void act(() => run((r) => r.deleteDiaper(id)))}
          onDeletePump={(id) => void act(() => run((r) => r.deletePump(id)))}
        />
      )}
      {view === 'summary' && (
        <>
          <SummaryCards summary={weekAgg} unit={unit} filter={filter} />
          <GlassCard className="mt-4">
            <div className="eyebrow">Daily averages · selected week</div>
            <div className="mt-3 grid grid-cols-2 gap-3 text-[14px]">
              <div><div className="text-mist">Pump / day</div><div className="font-semibold text-ivory">{displayQuantity(weekAgg.pumpMl / 7, unit)}</div></div>
              <div><div className="text-mist">Bottle / day</div><div className="font-semibold text-ivory">{displayQuantity((weekAgg.breastMilkMl + weekAgg.formulaMl) / 7, unit)}</div></div>
              <div><div className="text-mist">Pump sessions</div><div className="font-semibold text-ivory">{(weekAgg.pumpCount / 7).toFixed(1)}</div></div>
              <div><div className="text-mist">Diapers / day</div><div className="font-semibold text-ivory">{(weekAgg.diaperCount / 7).toFixed(1)}</div></div>
              <div><div className="text-mist">Nursing</div><div className="font-semibold text-ivory">{formatDuration(weekAgg.nursingSeconds) || '—'}</div></div>
              <div><div className="text-mist">Avg feed gap</div><div className="font-semibold text-ivory">{daySummary.avgGapMinutes != null ? `${daySummary.avgGapMinutes} min` : '—'}</div></div>
            </div>
          </GlassCard>
          <WeekBars week={week} />
        </>
      )}

      {timer && (
        <GlassCard className="mt-3 glow-lavender">
          <div className="flex items-center gap-2 text-lavender"><Timer size={18} /> Nursing {FEED_SHORT[timer.feedType]}</div>
          <div className="mt-1 text-[32px] font-bold text-ivory">{formatElapsed(timer.startedAt, now)}</div>
          <button type="button" className="btn-primary mt-3 w-full" disabled={busy} onClick={stopNurse}>Save feed</button>
        </GlassCard>
      )}
      {pumpTimer && (
        <GlassCard className="mt-3" style={{ borderColor: `${PUMP_COLOR}88` }}>
          <div className="flex items-center gap-2" style={{ color: PUMP_COLOR }}><Timer size={18} /> Pumping</div>
          <div className="mt-1 text-[32px] font-bold text-ivory">{formatElapsed(pumpTimer, now)}</div>
          <button type="button" className="btn-primary mt-3 w-full" disabled={busy} onClick={stopPump}>Save pump</button>
        </GlassCard>
      )}

      <SectionHeader eyebrow="One tap" title="Log a pump" />
      <div className="grid grid-cols-2 gap-2">
        <button type="button" disabled={!!pumpTimer || busy} className="glass min-h-[72px] p-3 text-left" onClick={() => setPumpTimer(new Date().toISOString())}>
          <Timer size={16} style={{ color: PUMP_COLOR }} />
          <div className="mt-1 text-[13px] font-semibold text-ivory">Start pump timer</div>
          <div className="text-[11px] text-mist">Left, right, or both</div>
        </button>
        <button type="button" className="glass min-h-[72px] p-3 text-left" onClick={() => setPumpSheet({ startedAt: new Date().toISOString(), notes: '' })}>
          <Plus size={16} style={{ color: PUMP_COLOR }} />
          <div className="mt-1 text-[13px] font-semibold text-ivory">Manual pump</div>
          <div className="text-[11px] text-mist">Volume in {unit}</div>
        </button>
      </div>

      <SectionHeader eyebrow="One tap" title="Log a feed" />
      <div className="grid grid-cols-3 gap-2">
        {NURSE_SIDES.map((s) => (
          <button key={s.type} type="button" disabled={!!timer || busy} onClick={() => startNurse(s.type)} className="glass min-h-[72px] p-3 text-left">
            <Milk size={16} className="text-lavender" />
            <div className="mt-1 text-[13px] font-semibold text-ivory">Nurse {s.label}</div>
            <div className="text-[11px] text-mist">Live timer</div>
          </button>
        ))}
      </div>
      <div className="mt-2 grid grid-cols-2 gap-2">
        <button type="button" className="glass min-h-[64px] p-3 text-left" onClick={() => setFeedSheet({ feedType: 'breast_milk_bottle', startedAt: new Date().toISOString(), quantityMl: null, notes: '' })}>
          <div className="text-[14px] font-semibold text-ivory">Breast milk bottle</div>
          <div className="text-[12px] text-mist">Amount in {unit}</div>
        </button>
        <button type="button" className="glass min-h-[64px] p-3 text-left" onClick={() => setFeedSheet({ feedType: 'formula_bottle', startedAt: new Date().toISOString(), quantityMl: null, notes: '' })}>
          <div className="text-[14px] font-semibold text-ivory">Formula bottle</div>
          <div className="text-[12px] text-mist">Amount in {unit}</div>
        </button>
      </div>
      <button type="button" className="btn-ghost mt-1 w-full" onClick={() => setFeedSheet({ feedType: 'formula_bottle', startedAt: new Date().toISOString(), notes: '' })}><Plus size={16} /> Manual feed entry</button>

      <SectionHeader eyebrow="One tap" title="Log a diaper" />
      <div className="grid grid-cols-4 gap-2">
        {DIAPER_TYPES.map((t) => (
          <button key={t} type="button" disabled={busy} onClick={() => setDiaperSheet({ diaperType: t, changedAt: new Date().toISOString(), notes: '' })} className="glass min-h-[72px] p-2 text-center">
            <Droplets size={16} className="mx-auto" style={{ color: DIAPER_COLORS[t] }} />
            <div className="mt-1 text-[13px] font-semibold text-ivory">{DIAPER_LABELS[t]}</div>
          </button>
        ))}
      </div>

      {feedSheet && (
        <FeedSheet
          unit={unit} initial={feedSheet} busy={busy}
          onClose={() => setFeedSheet(null)}
          onSave={(input) => void act(async () => { await run((r) => r.saveFeed(input)); setFeedSheet(null); })}
        />
      )}
      {diaperSheet && (
        <DiaperSheet
          initial={diaperSheet} busy={busy}
          onClose={() => setDiaperSheet(null)}
          onSave={(input) => void act(async () => { await run((r) => r.saveDiaper(input)); setDiaperSheet(null); })}
        />
      )}
      {pumpSheet && (
        <PumpSheet
          unit={unit} initial={pumpSheet} busy={busy}
          onClose={() => setPumpSheet(null)}
          onSave={(input) => void act(async () => { await run((r) => r.savePump(input)); setPumpSheet(null); })}
        />
      )}
      <Disclaimer className="mt-6">Logging is a memory aid, not medical advice. Follow your pediatrician’s feeding guidance.</Disclaimer>
    </div>
  );
}

function WeekStrip({ day, onSelect }: { day: Date; onSelect: (d: Date) => void }) {
  const days = weekDays(day);
  const selected = toISODate(day);
  const month = day.toLocaleDateString(undefined, { month: 'short' });
  return (
    <div className="mt-4 flex items-end gap-3">
      <div className="w-12 shrink-0 pb-1 text-[13px] font-semibold leading-tight text-mist">
        <div>{month}</div>
        <div>{day.getFullYear()}</div>
      </div>
      <div className="grid min-w-0 flex-1 grid-cols-7 gap-1">
        {days.map((d, i) => {
          const iso = toISODate(d);
          const on = iso === selected;
          return (
            <button key={iso} type="button" onClick={() => onSelect(startOfDay(d))} className="flex flex-col items-center gap-1" aria-pressed={on} aria-label={d.toLocaleDateString(undefined, { weekday: 'long', month: 'short', day: 'numeric' })}>
              <span className="text-[11px] font-medium text-mist">{WEEKDAYS[i]}</span>
              <span className={cx('flex h-9 w-9 items-center justify-center rounded-full text-[14px] font-semibold', on ? 'bg-white text-night shadow-[0_0_18px_rgba(255,255,255,.45)]' : 'text-ivory')}>{d.getDate()}</span>
            </button>
          );
        })}
      </div>
    </div>
  );
}

function SummaryCards({ summary, unit, filter }: { summary: ReturnType<typeof summarizeDay>; unit: VolumeUnit; filter: CategoryFilter }) {
  const bottleMl = summary.breastMilkMl + summary.formulaMl;
  return (
    <div className="mt-4 space-y-3">
      {filter.pump && (
        <AccentCard accent={PUMP_COLOR}>
          <Row icon={<Timer size={16} />} label="Pump volume" value={displayQuantity(summary.pumpMl, unit) || `0 ${unit}`} />
          <Row label="Number of sessions" value={String(summary.pumpCount)} />
        </AccentCard>
      )}
      {filter.feeds && (
        <AccentCard accent={BOTTLE_COLOR}>
          <Row icon={<Milk size={16} />} label="Bottle" value={displayQuantity(bottleMl, unit) || `0 ${unit}`} />
          <div className="px-4 pb-2 text-[12px] text-mist">Breast milk {displayQuantity(summary.breastMilkMl, unit) || `0 ${unit}`} · Formula {displayQuantity(summary.formulaMl, unit) || `0 ${unit}`}</div>
          <Row label="Number of sessions" value={String(summary.bottleCount)} />
          {summary.nursingCount > 0 && <Row label="Nursing" value={`${summary.nursingCount} · ${formatDuration(summary.nursingSeconds) || '—'}`} />}
        </AccentCard>
      )}
      {filter.diapers && (
        <AccentCard accent={DIAPER_ACCENT}>
          <DiaperRow label="Pee" count={summary.diapers.wet} />
          {summary.diapers.dirty > 0 && <DiaperRow label="Dirty" count={summary.diapers.dirty} />}
          <DiaperRow label="Mixed" count={summary.diapers.mixed} />
          {summary.diapers.dry > 0 && <DiaperRow label="Dry" count={summary.diapers.dry} />}
          <DiaperRow label="Total" count={summary.diaperCount} bold />
        </AccentCard>
      )}
    </div>
  );
}

function AccentCard({ accent, children }: { accent: string; children: ReactNode }) {
  return <div className="accent-card" style={{ '--accent': accent } as CSSProperties}>{children}</div>;
}

function Row({ icon, label, value }: { icon?: ReactNode; label: string; value: string }) {
  return (
    <div className="flex items-center justify-between gap-3 border-b border-white/10 px-4 py-3 last:border-b-0">
      <div className="flex items-center gap-2 text-[15px] text-ivory">{icon}<span>{label}</span></div>
      <div className="text-[16px] font-semibold text-ivory">{value}</div>
    </div>
  );
}

function DiaperRow({ label, count, bold }: { label: string; count: number; bold?: boolean }) {
  return (
    <div className="flex items-center justify-between gap-3 border-b border-white/10 px-4 py-3 last:border-b-0">
      <div className={cx('flex items-center gap-2 text-[15px] text-ivory', bold && 'font-bold')}>
        <Droplets size={16} style={{ color: DIAPER_ACCENT }} />
        <span>{label}</span>
      </div>
      <div className="flex items-center gap-3">
        <span className="inline-flex items-center gap-1 text-[13px] text-mist"><Droplets size={13} /> {count}</span>
        <span className={cx('w-6 text-right text-[16px] text-ivory', bold ? 'font-bold' : 'font-semibold')}>{count}</span>
      </div>
    </div>
  );
}

function DayTimeline({ day, feeds, diapers, pumps, unit, filter }: { day: Date; feeds: FeedLog[]; diapers: DiaperLog[]; pumps: PumpLog[]; unit: VolumeUnit; filter: CategoryFilter }) {
  const iso = toISODate(day);
  const dayFeeds = filter.feeds ? logsOnDay(feeds, iso, (f) => f.startedAt) : [];
  const dayDiapers = filter.diapers ? logsOnDay(diapers, iso, (d) => d.changedAt) : [];
  const dayPumps = filter.pump ? logsOnDay(pumps, iso, (p) => p.startedAt) : [];
  const hours = [0, 4, 8, 12, 16, 20];
  const bars = [
    ...dayPumps.map((p) => ({ id: p.id, at: p.startedAt, duration: p.durationSeconds ?? 1200, label: 'Pump', color: PUMP_COLOR, detail: pumpDetail(p, unit) })),
    ...dayFeeds.map((f) => ({ id: f.id, at: f.startedAt, duration: f.durationSeconds ?? 900, label: isBottle(f.feedType) ? 'Bottle' : 'Nurse', color: isBottle(f.feedType) ? BOTTLE_COLOR : FEED_COLORS[f.feedType], detail: feedDetail(f, unit) })),
  ];
  return (
    <div className="mt-5">
      <div className="mb-2 text-[15px] font-semibold text-ivory">{day.toLocaleDateString(undefined, { weekday: 'long', month: 'short', day: 'numeric' })}</div>
      <GlassCard className="!p-4">
        <div className="space-y-3">
          {hours.map((h) => (
            <div key={h} className="relative min-h-[28px] border-t border-white/10 pt-1">
              <div className="text-[11px] text-mist">{h === 0 ? '12am' : h < 12 ? `${h}am` : h === 12 ? '12pm' : `${h - 12}pm`}</div>
              {bars.filter((b) => Math.floor(minutesSinceMidnight(b.at) / 60) >= h && Math.floor(minutesSinceMidnight(b.at) / 60) < h + 4).map((b) => (
                <div key={b.id} title={b.detail} className="mt-1 flex h-6 items-center rounded-md px-2 text-[11px] font-semibold text-night" style={{ marginLeft: `${((minutesSinceMidnight(b.at) % 240) / 240) * 18}%`, width: `${Math.max(28, Math.min(92, (b.duration / 14400) * 100))}%`, background: b.color }}>
                  {b.label}
                </div>
              ))}
              {dayDiapers.filter((d) => Math.floor(minutesSinceMidnight(d.changedAt) / 60) >= h && Math.floor(minutesSinceMidnight(d.changedAt) / 60) < h + 4).map((d) => (
                <div key={d.id} className="mt-1 inline-flex items-center gap-1 rounded-full px-2 py-0.5 text-[11px] font-semibold text-night" style={{ background: DIAPER_ACCENT }}>
                  {DIAPER_REPORT_LABELS[d.diaperType]}
                </div>
              ))}
            </div>
          ))}
        </div>
      </GlassCard>
      {dayFeeds.length + dayDiapers.length + dayPumps.length === 0 && (
        <div className="mt-3"><EmptyState illustration="moon" title="A quiet day" body="No pumps, feeds or diapers logged for this date." /></div>
      )}
    </div>
  );
}

function WeekBars({ week }: { week: ReturnType<typeof summarizeRange> }) {
  return (
    <GlassCard className="mt-4">
      <div className="text-[14px] text-mist">Last 7 days ending on the selected date</div>
      <div className="mt-4 flex h-28 items-end gap-1.5">
        {week.map((d) => (
          <div key={d.day} className="flex h-full flex-1 flex-col items-center gap-1">
            <div className="flex h-20 w-full items-end justify-center gap-0.5">
              <div className="w-1.5 rounded-t" style={{ height: `${Math.max(d.pumpCount ? 8 : 0, Math.min(80, d.pumpCount * 12))}px`, background: PUMP_COLOR }} title={`${d.pumpCount} pumps`} />
              <div className="w-1.5 rounded-t" style={{ height: `${Math.max(d.feedCount ? 8 : 0, Math.min(80, d.feedCount * 10))}px`, background: BOTTLE_COLOR }} title={`${d.feedCount} feeds`} />
              <div className="w-1.5 rounded-t" style={{ height: `${Math.max(d.diaperCount ? 8 : 0, Math.min(80, d.diaperCount * 8))}px`, background: DIAPER_ACCENT }} title={`${d.diaperCount} diapers`} />
            </div>
            <div className="text-[10px] text-mist">{d.day.slice(8)}</div>
          </div>
        ))}
      </div>
      <div className="mt-2 flex gap-3 text-[12px] text-mist">
        <span className="inline-flex items-center gap-1"><span className="h-2 w-2 rounded-sm" style={{ background: PUMP_COLOR }} /> Pump</span>
        <span className="inline-flex items-center gap-1"><span className="h-2 w-2 rounded-sm" style={{ background: BOTTLE_COLOR }} /> Feeds</span>
        <span className="inline-flex items-center gap-1"><span className="h-2 w-2 rounded-sm" style={{ background: DIAPER_ACCENT }} /> Diapers</span>
      </div>
    </GlassCard>
  );
}

function HistoryView({
  feeds, diapers, pumps, unit, filter, onEditFeed, onEditDiaper, onEditPump, onDeleteFeed, onDeleteDiaper, onDeletePump,
}: {
  feeds: FeedLog[]; diapers: DiaperLog[]; pumps: PumpLog[]; unit: VolumeUnit; filter: CategoryFilter;
  onEditFeed: (f: FeedLog) => void; onEditDiaper: (d: DiaperLog) => void; onEditPump: (p: PumpLog) => void;
  onDeleteFeed: (id: string) => void; onDeleteDiaper: (id: string) => void; onDeletePump: (id: string) => void;
}) {
  const items = useMemo(() => {
    const rows: { at: string; kind: 'feed' | 'diaper' | 'pump'; feed?: FeedLog; diaper?: DiaperLog; pump?: PumpLog }[] = [];
    if (filter.feeds) feeds.forEach((f) => rows.push({ at: f.startedAt, kind: 'feed', feed: f }));
    if (filter.diapers) diapers.forEach((d) => rows.push({ at: d.changedAt, kind: 'diaper', diaper: d }));
    if (filter.pump) pumps.forEach((p) => rows.push({ at: p.startedAt, kind: 'pump', pump: p }));
    return rows.sort((a, b) => b.at.localeCompare(a.at));
  }, [feeds, diapers, pumps, filter]);
  const groups = useMemo(() => {
    const map = new Map<string, typeof items>();
    for (const row of items) {
      const key = toISODate(new Date(row.at));
      map.set(key, [...(map.get(key) ?? []), row]);
    }
    return [...map.entries()];
  }, [items]);

  if (groups.length === 0) return <div className="mt-4"><EmptyState illustration="bottle" title="Nothing logged yet" body="Pumps, feeds and diapers you save will show up here." /></div>;
  return (
    <>
      {groups.map(([key, rows]) => (
        <div key={key} className="mt-4">
          <div className="eyebrow mb-2">{new Date(`${key}T12:00:00`).toLocaleDateString(undefined, { weekday: 'long', month: 'short', day: 'numeric' })}</div>
          <div className="space-y-2">
            {rows.map((row) => {
              if (row.kind === 'feed' && row.feed) {
                return (
                  <GlassCard key={row.feed.id} className="flex items-start gap-3 !p-4">
                    <span className="mt-1 h-3 w-3 shrink-0 rounded-full" style={{ background: FEED_COLORS[row.feed.feedType] }} />
                    <div className="min-w-0 flex-1">
                      <div className="text-[15px] font-semibold text-ivory">{FEED_LABELS[row.feed.feedType]}</div>
                      <div className="text-[13px] text-mist">{formatClock(row.feed.startedAt)} · {row.feed.createdByName}{row.feed.quantityMl != null ? ` · ${displayQuantity(row.feed.quantityMl, unit)}` : ''}{row.feed.durationSeconds != null ? ` · ${formatDuration(row.feed.durationSeconds)}` : ''}</div>
                    </div>
                    <button type="button" className="btn-glass !min-h-[40px] !px-3" aria-label="Edit feed" onClick={() => onEditFeed(row.feed!)}><Pencil size={16} /></button>
                    <button type="button" className="btn-glass !min-h-[40px] !px-3" aria-label="Delete feed" onClick={() => onDeleteFeed(row.feed!.id)}><Trash2 size={16} /></button>
                  </GlassCard>
                );
              }
              if (row.kind === 'pump' && row.pump) {
                return (
                  <GlassCard key={row.pump.id} className="flex items-start gap-3 !p-4">
                    <span className="mt-1 h-3 w-3 shrink-0 rounded-full" style={{ background: PUMP_COLOR }} />
                    <div className="min-w-0 flex-1">
                      <div className="text-[15px] font-semibold text-ivory">Pump</div>
                      <div className="text-[13px] text-mist">{formatClock(row.pump.startedAt)} · {row.pump.createdByName} · {pumpDetail(row.pump, unit)}</div>
                    </div>
                    <button type="button" className="btn-glass !min-h-[40px] !px-3" aria-label="Edit pump" onClick={() => onEditPump(row.pump!)}><Pencil size={16} /></button>
                    <button type="button" className="btn-glass !min-h-[40px] !px-3" aria-label="Delete pump" onClick={() => onDeletePump(row.pump!.id)}><Trash2 size={16} /></button>
                  </GlassCard>
                );
              }
              if (row.diaper) {
                return (
                  <GlassCard key={row.diaper.id} className="flex items-start gap-3 !p-4">
                    <span className="mt-1 h-3 w-3 shrink-0 rounded-full" style={{ background: DIAPER_COLORS[row.diaper.diaperType] }} />
                    <div className="min-w-0 flex-1">
                      <div className="text-[15px] font-semibold text-ivory">{DIAPER_LABELS[row.diaper.diaperType]} diaper</div>
                      <div className="text-[13px] text-mist">{formatClock(row.diaper.changedAt)} · {row.diaper.createdByName}</div>
                    </div>
                    <button type="button" className="btn-glass !min-h-[40px] !px-3" aria-label="Edit diaper" onClick={() => onEditDiaper(row.diaper!)}><Pencil size={16} /></button>
                    <button type="button" className="btn-glass !min-h-[40px] !px-3" aria-label="Delete diaper" onClick={() => onDeleteDiaper(row.diaper!.id)}><Trash2 size={16} /></button>
                  </GlassCard>
                );
              }
              return null;
            })}
          </div>
        </div>
      ))}
    </>
  );
}

function toLocalInput(iso: string) {
  const d = new Date(iso);
  const pad = (n: number) => String(n).padStart(2, '0');
  return `${d.getFullYear()}-${pad(d.getMonth() + 1)}-${pad(d.getDate())}T${pad(d.getHours())}:${pad(d.getMinutes())}`;
}

function SheetPortal({ children }: { children: ReactNode }) {
  return createPortal(children, document.body);
}

function FeedSheet({ unit, initial, busy, onClose, onSave }: { unit: VolumeUnit; initial: Partial<FeedInput>; busy: boolean; onClose: () => void; onSave: (i: FeedInput) => void }) {
  const [feedType, setFeedType] = useState<FeedType>(initial.feedType ?? 'formula_bottle');
  const [startedAt, setStartedAt] = useState(toLocalInput(initial.startedAt ?? new Date().toISOString()));
  const [qty, setQty] = useState(initial.quantityMl != null ? String(unit === 'oz' ? mlToOz(initial.quantityMl) : Math.round(initial.quantityMl)) : '');
  const [mins, setMins] = useState(initial.durationSeconds != null ? String(Math.round(initial.durationSeconds / 60)) : '');
  const [notes, setNotes] = useState(initial.notes ?? '');

  const submit = (e: FormEvent) => {
    e.preventDefault();
    const start = new Date(startedAt).toISOString();
    const durationSeconds = mins.trim() ? Math.max(0, Math.round(Number(mins) * 60)) : initial.durationSeconds ?? null;
    const endedAt = durationSeconds != null ? new Date(new Date(start).getTime() + durationSeconds * 1000).toISOString() : initial.endedAt ?? null;
    onSave({
      id: initial.id, startedAt: start, endedAt, durationSeconds, feedType,
      quantityMl: isBottle(feedType) ? parseQuantityToMl(qty, unit) : null, notes,
    });
  };

  return (
    <SheetPortal>
    <div className="fixed inset-0 z-[60] flex items-end justify-center bg-black/60 p-4 pb-[calc(env(safe-area-inset-bottom)+16px)]" role="dialog" aria-modal="true" aria-labelledby="feed-title">
      <form onSubmit={submit} className="glass-strong w-full max-w-[420px] space-y-3 p-5">
        <h2 id="feed-title" className="h-title">{initial.id ? 'Edit feed' : 'Log feed'}</h2>
        <div className="grid grid-cols-2 gap-2">
          {FEED_TYPES.map((t) => (
            <button key={t} type="button" onClick={() => setFeedType(t)} className={cx('min-h-[40px] rounded-2xl border text-[12px] font-semibold', feedType === t ? 'border-lavender bg-lavender text-night' : 'border-white/15 text-ivory')}>{FEED_LABELS[t]}</button>
          ))}
        </div>
        <div><label className="label" htmlFor="feed-start">Started</label><input id="feed-start" className="input" type="datetime-local" required value={startedAt} onChange={(e) => setStartedAt(e.target.value)} /></div>
        {isBottle(feedType) && <div><label className="label" htmlFor="feed-qty">Amount ({unit})</label><input id="feed-qty" className="input" inputMode="decimal" value={qty} onChange={(e) => setQty(e.target.value)} placeholder={unit === 'oz' ? '3' : '90'} /></div>}
        {isNursing(feedType) && <div><label className="label" htmlFor="feed-mins">Duration (minutes)</label><input id="feed-mins" className="input" inputMode="numeric" value={mins} onChange={(e) => setMins(e.target.value)} /></div>}
        <div><label className="label" htmlFor="feed-notes">Notes</label><input id="feed-notes" className="input" maxLength={2000} value={notes} onChange={(e) => setNotes(e.target.value)} /></div>
        <div className="flex gap-2"><button type="button" className="btn-glass flex-1" onClick={onClose}>Cancel</button><button className="btn-primary flex-1" disabled={busy}>{busy ? 'Saving…' : 'Save'}</button></div>
      </form>
    </div>
    </SheetPortal>
  );
}

function DiaperSheet({ initial, busy, onClose, onSave }: { initial: Partial<DiaperInput>; busy: boolean; onClose: () => void; onSave: (i: DiaperInput) => void }) {
  const [diaperType, setDiaperType] = useState<DiaperType>(initial.diaperType ?? 'wet');
  const [changedAt, setChangedAt] = useState(toLocalInput(initial.changedAt ?? new Date().toISOString()));
  const [notes, setNotes] = useState(initial.notes ?? '');
  const submit = (e: FormEvent) => {
    e.preventDefault();
    onSave({ id: initial.id, changedAt: new Date(changedAt).toISOString(), diaperType, notes });
  };
  return (
    <SheetPortal>
    <div className="fixed inset-0 z-[60] flex items-end justify-center bg-black/60 p-4 pb-[calc(env(safe-area-inset-bottom)+16px)]" role="dialog" aria-modal="true" aria-labelledby="diaper-title">
      <form onSubmit={submit} className="glass-strong w-full max-w-[420px] space-y-3 p-5">
        <h2 id="diaper-title" className="h-title">{initial.id ? 'Edit diaper' : 'Log diaper'}</h2>
        <div className="grid grid-cols-4 gap-2">
          {DIAPER_TYPES.map((t) => (
            <button key={t} type="button" onClick={() => setDiaperType(t)} className={cx('min-h-[40px] rounded-2xl border text-[12px] font-semibold', diaperType === t ? 'border-lavender bg-lavender text-night' : 'border-white/15 text-ivory')}>{DIAPER_LABELS[t]}</button>
          ))}
        </div>
        <div><label className="label" htmlFor="d-when">Changed</label><input id="d-when" className="input" type="datetime-local" required value={changedAt} onChange={(e) => setChangedAt(e.target.value)} /></div>
        <div><label className="label" htmlFor="d-notes">Notes (optional)</label><input id="d-notes" className="input" maxLength={2000} value={notes} onChange={(e) => setNotes(e.target.value)} /></div>
        <div className="flex gap-2"><button type="button" className="btn-glass flex-1" onClick={onClose}>Cancel</button><button className="btn-primary flex-1" disabled={busy}>{busy ? 'Saving…' : 'Save'}</button></div>
      </form>
    </div>
    </SheetPortal>
  );
}

function PumpSheet({ unit, initial, busy, onClose, onSave }: { unit: VolumeUnit; initial: Partial<PumpInput>; busy: boolean; onClose: () => void; onSave: (i: PumpInput) => void }) {
  const show = (ml: number | null | undefined) => (ml == null ? '' : String(unit === 'oz' ? mlToOz(ml) : Math.round(ml * 10) / 10));
  const [startedAt, setStartedAt] = useState(toLocalInput(initial.startedAt ?? new Date().toISOString()));
  const [left, setLeft] = useState(show(initial.leftMl));
  const [right, setRight] = useState(show(initial.rightMl));
  const [total, setTotal] = useState(show(initial.totalMl));
  const [mins, setMins] = useState(initial.durationSeconds != null ? String(Math.round(initial.durationSeconds / 60)) : '');
  const [notes, setNotes] = useState(initial.notes ?? '');
  const submit = (e: FormEvent) => {
    e.preventDefault();
    const start = new Date(startedAt).toISOString();
    const durationSeconds = mins.trim() ? Math.max(0, Math.round(Number(mins) * 60)) : initial.durationSeconds ?? null;
    const endedAt = durationSeconds != null ? new Date(new Date(start).getTime() + durationSeconds * 1000).toISOString() : initial.endedAt ?? null;
    const leftMl = parseQuantityToMl(left, unit);
    const rightMl = parseQuantityToMl(right, unit);
    const totalMl = parseQuantityToMl(total, unit) ?? (leftMl != null || rightMl != null ? (leftMl ?? 0) + (rightMl ?? 0) : null);
    onSave({ id: initial.id, startedAt: start, endedAt, durationSeconds, leftMl, rightMl, totalMl, notes });
  };
  return (
    <SheetPortal>
    <div className="fixed inset-0 z-[60] flex items-end justify-center bg-black/60 p-4 pb-[calc(env(safe-area-inset-bottom)+16px)]" role="dialog" aria-modal="true" aria-labelledby="pump-title">
      <form onSubmit={submit} className="glass-strong w-full max-w-[420px] space-y-3 p-5">
        <h2 id="pump-title" className="h-title">{initial.id ? 'Edit pump' : 'Log pump'}</h2>
        <div><label className="label" htmlFor="pump-start">Started</label><input id="pump-start" className="input" type="datetime-local" required value={startedAt} onChange={(e) => setStartedAt(e.target.value)} /></div>
        <div className="grid grid-cols-3 gap-2">
          <div><label className="label" htmlFor="pump-left">Left ({unit})</label><input id="pump-left" className="input" inputMode="decimal" value={left} onChange={(e) => setLeft(e.target.value)} /></div>
          <div><label className="label" htmlFor="pump-right">Right ({unit})</label><input id="pump-right" className="input" inputMode="decimal" value={right} onChange={(e) => setRight(e.target.value)} /></div>
          <div><label className="label" htmlFor="pump-total">Total ({unit})</label><input id="pump-total" className="input" inputMode="decimal" value={total} onChange={(e) => setTotal(e.target.value)} /></div>
        </div>
        <div><label className="label" htmlFor="pump-mins">Duration (minutes)</label><input id="pump-mins" className="input" inputMode="numeric" value={mins} onChange={(e) => setMins(e.target.value)} /></div>
        <div><label className="label" htmlFor="pump-notes">Notes (optional)</label><input id="pump-notes" className="input" maxLength={2000} value={notes} onChange={(e) => setNotes(e.target.value)} /></div>
        <div className="flex gap-2"><button type="button" className="btn-glass flex-1" onClick={onClose}>Cancel</button><button className="btn-primary flex-1" disabled={busy}>{busy ? 'Saving…' : 'Save'}</button></div>
      </form>
    </div>
    </SheetPortal>
  );
}
