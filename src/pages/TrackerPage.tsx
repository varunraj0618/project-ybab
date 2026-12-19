import { useEffect, useMemo, useState, type FormEvent, type ReactNode } from 'react';
import { createPortal } from 'react-dom';
import { ChevronLeft, ChevronRight, Droplets, Milk, Pencil, Plus, Timer, Trash2 } from 'lucide-react';
import { useApp, useFamily } from '../features/data/AppProvider';
import { TopBar } from '../layouts/AppLayout';
import { Chip, Disclaimer, EmptyState, ErrorNote, GlassCard, SectionHeader, cx } from '../components/ui';
import type { DiaperInput, DiaperLog, DiaperType, FeedInput, FeedLog, FeedType, VolumeUnit } from '../types';
import { addDays, startOfDay, toISODate } from '../lib/age';
import {
  DIAPER_COLORS, DIAPER_LABELS, DIAPER_TYPES, FEED_COLORS, FEED_LABELS, FEED_SHORT, FEED_TYPES,
  displayQuantity, feedDetail, formatClock, formatDuration, formatElapsed, isBottle, isNursing,
  lastDiaper, lastFeed, logsOnDay, minutesSinceMidnight, mlToOz, parseQuantityToMl, readVolumeUnit,
  summarizeDay, summarizeRange, writeVolumeUnit,
} from '../features/tracker/trackerMath';

type View = 'today' | 'timeline' | 'list' | 'summary';
type ListFilter = 'all' | 'feeds' | 'diapers';

const NURSE_SIDES: { type: FeedType; label: string }[] = [
  { type: 'breast_nursing_left', label: 'Left' },
  { type: 'breast_nursing_right', label: 'Right' },
  { type: 'breast_nursing_both', label: 'Both' },
];

export function TrackerPage() {
  const fam = useFamily();
  const { run } = useApp();
  const [view, setView] = useState<View>('today');
  const [unit, setUnit] = useState<VolumeUnit>(() => readVolumeUnit());
  const [now, setNow] = useState(() => new Date());
  const [day, setDay] = useState(() => startOfDay(new Date()));
  const [filter, setFilter] = useState<ListFilter>('all');
  const [error, setError] = useState<string | null>(null);
  const [busy, setBusy] = useState(false);
  const [feedSheet, setFeedSheet] = useState<Partial<FeedInput> | null>(null);
  const [diaperSheet, setDiaperSheet] = useState<Partial<DiaperInput> | null>(null);
  const [timer, setTimer] = useState<{ feedType: FeedType; startedAt: string } | null>(null);

  useEffect(() => {
    const t = setInterval(() => setNow(new Date()), 1000);
    return () => clearInterval(t);
  }, []);

  const feeds = fam.feedLogs ?? [];
  const diapers = fam.diaperLogs ?? [];
  const latestFeed = lastFeed(feeds);
  const latestDiaper = lastDiaper(diapers);
  const todaySummary = summarizeDay(feeds, diapers, now);
  const week = summarizeRange(feeds, diapers, now, 7);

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

  return (
    <div className="page">
      <TopBar />
      <div className="flex items-start justify-between gap-3">
        <div>
          <div className="eyebrow">Feeds & diapers</div>
          <h1 className="h-display mt-1">Tracker</h1>
          <p className="body mt-2">A calm log for {fam.baby.nickname}. Both parents see the same timeline.</p>
        </div>
        <div className="flex rounded-full border border-white/10 p-0.5 text-[12px] font-semibold">
          <button type="button" className={cx('rounded-full px-2.5 py-1', unit === 'ml' ? 'bg-lavender text-night' : 'text-mist')} onClick={() => toggleUnit('ml')}>mL</button>
          <button type="button" className={cx('rounded-full px-2.5 py-1', unit === 'oz' ? 'bg-lavender text-night' : 'text-mist')} onClick={() => toggleUnit('oz')}>oz</button>
        </div>
      </div>

      <div className="no-scrollbar -mx-[18px] mt-4 flex gap-2 overflow-x-auto px-[18px]">
        {([['today', 'Today'], ['timeline', 'Timeline'], ['list', 'History'], ['summary', 'Summary']] as [View, string][]).map(([id, label]) => (
          <button key={id} type="button" onClick={() => setView(id)} className={cx('chip shrink-0 !py-2', view === id && '!border-lavender !bg-lavender !text-night')}>{label}</button>
        ))}
      </div>

      {error && <div className="mt-3"><ErrorNote message={error} /></div>}

      {view === 'today' && (
        <TodayView
          now={now} unit={unit} latestFeed={latestFeed} latestDiaper={latestDiaper} summary={todaySummary}
          timer={timer} busy={busy} onNurse={startNurse} onStopNurse={stopNurse}
          onBottle={(feedType) => setFeedSheet({ feedType, startedAt: new Date().toISOString(), quantityMl: null, notes: '' })}
          onManualFeed={() => setFeedSheet({ feedType: 'formula_bottle', startedAt: new Date().toISOString(), notes: '' })}
          onDiaper={(diaperType) => setDiaperSheet({ diaperType, changedAt: new Date().toISOString(), notes: '' })}
        />
      )}
      {view === 'timeline' && <TimelineView day={day} setDay={setDay} feeds={feeds} diapers={diapers} unit={unit} />}
      {view === 'list' && (
        <HistoryView
          feeds={feeds} diapers={diapers} unit={unit} filter={filter} setFilter={setFilter}
          onEditFeed={(f) => setFeedSheet({ id: f.id, startedAt: f.startedAt, endedAt: f.endedAt, durationSeconds: f.durationSeconds, feedType: f.feedType, quantityMl: f.quantityMl, notes: f.notes })}
          onEditDiaper={(d) => setDiaperSheet({ id: d.id, changedAt: d.changedAt, diaperType: d.diaperType, notes: d.notes })}
          onDeleteFeed={(id) => void act(() => run((r) => r.deleteFeed(id)))}
          onDeleteDiaper={(id) => void act(() => run((r) => r.deleteDiaper(id)))}
        />
      )}
      {view === 'summary' && <SummaryView today={todaySummary} week={week} unit={unit} />}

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
      <Disclaimer className="mt-6">Logging is a memory aid, not medical advice. Follow your pediatrician’s feeding guidance.</Disclaimer>
    </div>
  );
}

function TodayView({
  now, unit, latestFeed, latestDiaper, summary, timer, busy, onNurse, onStopNurse, onBottle, onManualFeed, onDiaper,
}: {
  now: Date; unit: VolumeUnit; latestFeed: FeedLog | null; latestDiaper: DiaperLog | null;
  summary: ReturnType<typeof summarizeDay>;
  timer: { feedType: FeedType; startedAt: string } | null; busy: boolean;
  onNurse: (t: FeedType) => void; onStopNurse: () => void;
  onBottle: (t: FeedType) => void; onManualFeed: () => void; onDiaper: (t: DiaperType) => void;
}) {
  return (
    <>
      <GlassCard glow className="mt-5">
        <div className="eyebrow">Time since last feed</div>
        <div className="mt-1 font-bold tracking-tight text-ivory" style={{ fontSize: 40, lineHeight: 1.05 }} aria-live="polite">
          {latestFeed ? formatElapsed(latestFeed.startedAt, now) : '—'}
        </div>
        <p className="mt-2 text-[14px] text-mist">
          {latestFeed ? `${feedDetail(latestFeed, unit)} · ${formatClock(latestFeed.startedAt)}` : 'No feeds logged yet. Start with a one-tap log below.'}
        </p>
        <div className="mt-4 grid grid-cols-2 gap-3">
          <div className="rounded-2xl bg-white/5 p-3">
            <div className="eyebrow">Last diaper</div>
            <div className="mt-1 text-[16px] font-semibold text-ivory">{latestDiaper ? DIAPER_LABELS[latestDiaper.diaperType] : '—'}</div>
            <div className="text-[12px] text-mist">{latestDiaper ? formatElapsed(latestDiaper.changedAt, now) + ' ago' : 'None yet'}</div>
          </div>
          <div className="rounded-2xl bg-white/5 p-3">
            <div className="eyebrow">Today</div>
            <div className="mt-1 text-[16px] font-semibold text-ivory">{summary.feedCount} feeds · {summary.diaperCount} diapers</div>
            <div className="text-[12px] text-mist">{displayQuantity(summary.breastMilkMl + summary.formulaMl, unit) || '0'} bottled</div>
          </div>
        </div>
      </GlassCard>

      {timer && (
        <GlassCard className="mt-3 glow-lavender">
          <div className="flex items-center gap-2 text-lavender"><Timer size={18} /> Nursing {FEED_SHORT[timer.feedType]}</div>
          <div className="mt-1 text-[32px] font-bold text-ivory">{formatElapsed(timer.startedAt, now)}</div>
          <button type="button" className="btn-primary mt-3 w-full" disabled={busy} onClick={onStopNurse}>Save feed</button>
        </GlassCard>
      )}

      <SectionHeader eyebrow="One tap" title="Log a feed" />
      <div className="grid grid-cols-3 gap-2">
        {NURSE_SIDES.map((s) => (
          <button key={s.type} type="button" disabled={!!timer || busy} onClick={() => onNurse(s.type)} className="glass min-h-[72px] p-3 text-left">
            <Milk size={16} className="text-lavender" />
            <div className="mt-1 text-[13px] font-semibold text-ivory">Nurse {s.label}</div>
            <div className="text-[11px] text-mist">Live timer</div>
          </button>
        ))}
      </div>
      <div className="mt-2 grid grid-cols-2 gap-2">
        <button type="button" className="glass min-h-[64px] p-3 text-left" onClick={() => onBottle('breast_milk_bottle')}>
          <div className="text-[14px] font-semibold text-ivory">Breast milk bottle</div>
          <div className="text-[12px] text-mist">Amount in {unit}</div>
        </button>
        <button type="button" className="glass min-h-[64px] p-3 text-left" onClick={() => onBottle('formula_bottle')}>
          <div className="text-[14px] font-semibold text-ivory">Formula bottle</div>
          <div className="text-[12px] text-mist">Amount in {unit}</div>
        </button>
      </div>
      <button type="button" className="btn-ghost mt-1 w-full" onClick={onManualFeed}><Plus size={16} /> Manual feed entry</button>

      <SectionHeader eyebrow="One tap" title="Log a diaper" />
      <div className="grid grid-cols-4 gap-2">
        {DIAPER_TYPES.map((t) => (
          <button key={t} type="button" disabled={busy} onClick={() => onDiaper(t)} className="glass min-h-[72px] p-2 text-center">
            <Droplets size={16} className="mx-auto" style={{ color: DIAPER_COLORS[t] }} />
            <div className="mt-1 text-[13px] font-semibold text-ivory">{DIAPER_LABELS[t]}</div>
          </button>
        ))}
      </div>
    </>
  );
}

function TimelineView({ day, setDay, feeds, diapers, unit }: { day: Date; setDay: (d: Date) => void; feeds: FeedLog[]; diapers: DiaperLog[]; unit: VolumeUnit }) {
  const iso = toISODate(day);
  const dayFeeds = logsOnDay(feeds, iso, (f) => f.startedAt);
  const dayDiapers = logsOnDay(diapers, iso, (d) => d.changedAt);
  const hours = Array.from({ length: 24 }, (_, h) => h);
  return (
    <>
      <div className="mt-5 flex items-center justify-between">
        <button type="button" className="btn-glass !px-3" aria-label="Previous day" onClick={() => setDay(addDays(day, -1))}><ChevronLeft size={18} /></button>
        <div className="text-center">
          <div className="text-[16px] font-semibold text-ivory">{day.toLocaleDateString(undefined, { weekday: 'long', month: 'short', day: 'numeric' })}</div>
          <button type="button" className="text-[12px] font-semibold text-lavender" onClick={() => setDay(startOfDay(new Date()))}>Jump to today</button>
        </div>
        <button type="button" className="btn-glass !px-3" aria-label="Next day" onClick={() => setDay(addDays(day, 1))}><ChevronRight size={18} /></button>
      </div>
      <GlassCard className="mt-4 !p-4">
        <div className="relative h-16 overflow-hidden rounded-2xl bg-white/5">
          {hours.filter((h) => h % 3 === 0).map((h) => (
            <div key={h} className="absolute top-0 h-full border-l border-white/10" style={{ left: `${(h / 24) * 100}%` }}>
              <span className="absolute left-1 top-1 text-[9px] text-mist">{h}</span>
            </div>
          ))}
          {dayFeeds.map((f) => (
            <div key={f.id} title={feedDetail(f, unit)} className="absolute top-6 h-4 rounded-full" style={{ left: `${(minutesSinceMidnight(f.startedAt) / 1440) * 100}%`, width: `${Math.max(1.4, ((f.durationSeconds ?? 900) / 86400) * 100)}%`, background: FEED_COLORS[f.feedType] }} />
          ))}
          {dayDiapers.map((d) => (
            <div key={d.id} title={DIAPER_LABELS[d.diaperType]} className="absolute bottom-2 h-3 w-3 -translate-x-1/2 rounded-full" style={{ left: `${(minutesSinceMidnight(d.changedAt) / 1440) * 100}%`, background: DIAPER_COLORS[d.diaperType] }} />
          ))}
        </div>
        <div className="mt-3 flex flex-wrap gap-2">
          {FEED_TYPES.map((t) => <Chip key={t}><span className="h-2 w-2 rounded-full" style={{ background: FEED_COLORS[t] }} />{FEED_SHORT[t]}</Chip>)}
          {DIAPER_TYPES.map((t) => <Chip key={t}><span className="h-2 w-2 rounded-full" style={{ background: DIAPER_COLORS[t] }} />{DIAPER_LABELS[t]}</Chip>)}
        </div>
      </GlassCard>
      <SectionHeader title="This day" />
      {dayFeeds.length + dayDiapers.length === 0 ? (
        <EmptyState illustration="moon" title="A quiet day" body="No feeds or diapers logged for this date." />
      ) : (
        <DayStack feeds={dayFeeds} diapers={dayDiapers} unit={unit} />
      )}
    </>
  );
}

function HistoryView({
  feeds, diapers, unit, filter, setFilter, onEditFeed, onEditDiaper, onDeleteFeed, onDeleteDiaper,
}: {
  feeds: FeedLog[]; diapers: DiaperLog[]; unit: VolumeUnit; filter: ListFilter; setFilter: (f: ListFilter) => void;
  onEditFeed: (f: FeedLog) => void; onEditDiaper: (d: DiaperLog) => void; onDeleteFeed: (id: string) => void; onDeleteDiaper: (id: string) => void;
}) {
  const items = useMemo(() => {
    const rows: { at: string; kind: 'feed' | 'diaper'; feed?: FeedLog; diaper?: DiaperLog }[] = [];
    if (filter !== 'diapers') feeds.forEach((f) => rows.push({ at: f.startedAt, kind: 'feed', feed: f }));
    if (filter !== 'feeds') diapers.forEach((d) => rows.push({ at: d.changedAt, kind: 'diaper', diaper: d }));
    return rows.sort((a, b) => b.at.localeCompare(a.at));
  }, [feeds, diapers, filter]);
  const groups = useMemo(() => {
    const map = new Map<string, typeof items>();
    for (const row of items) {
      const day = toISODate(new Date(row.at));
      map.set(day, [...(map.get(day) ?? []), row]);
    }
    return [...map.entries()];
  }, [items]);

  return (
    <>
      <div className="mt-5 flex gap-2">
        {(['all', 'feeds', 'diapers'] as ListFilter[]).map((f) => (
          <button key={f} type="button" onClick={() => setFilter(f)} className={cx('chip !py-2 capitalize', filter === f && '!border-lavender !bg-lavender !text-night')}>{f}</button>
        ))}
      </div>
      {groups.length === 0 ? <div className="mt-4"><EmptyState illustration="bottle" title="Nothing logged yet" body="Feeds and diapers you save will show up here." /></div> : groups.map(([day, rows]) => (
        <div key={day} className="mt-4">
          <div className="eyebrow mb-2">{new Date(`${day}T12:00:00`).toLocaleDateString(undefined, { weekday: 'long', month: 'short', day: 'numeric' })}</div>
          <div className="space-y-2">
            {rows.map((row) => row.kind === 'feed' && row.feed ? (
              <GlassCard key={row.feed.id} className="flex items-start gap-3 !p-4">
                <span className="mt-1 h-3 w-3 shrink-0 rounded-full" style={{ background: FEED_COLORS[row.feed.feedType] }} />
                <div className="min-w-0 flex-1">
                  <div className="text-[15px] font-semibold text-ivory">{FEED_LABELS[row.feed.feedType]}</div>
                  <div className="text-[13px] text-mist">{formatClock(row.feed.startedAt)} · {row.feed.createdByName}{row.feed.quantityMl != null ? ` · ${displayQuantity(row.feed.quantityMl, unit)}` : ''}{row.feed.durationSeconds != null ? ` · ${formatDuration(row.feed.durationSeconds)}` : ''}</div>
                  {row.feed.notes && <div className="mt-1 text-[13px] text-mist">{row.feed.notes}</div>}
                </div>
                <button type="button" className="btn-glass !min-h-[40px] !px-3" aria-label="Edit feed" onClick={() => onEditFeed(row.feed!)}><Pencil size={16} /></button>
                <button type="button" className="btn-glass !min-h-[40px] !px-3" aria-label="Delete feed" onClick={() => onDeleteFeed(row.feed!.id)}><Trash2 size={16} /></button>
              </GlassCard>
            ) : row.diaper ? (
              <GlassCard key={row.diaper.id} className="flex items-start gap-3 !p-4">
                <span className="mt-1 h-3 w-3 shrink-0 rounded-full" style={{ background: DIAPER_COLORS[row.diaper.diaperType] }} />
                <div className="min-w-0 flex-1">
                  <div className="text-[15px] font-semibold text-ivory">{DIAPER_LABELS[row.diaper.diaperType]} diaper</div>
                  <div className="text-[13px] text-mist">{formatClock(row.diaper.changedAt)} · {row.diaper.createdByName}</div>
                  {row.diaper.notes && <div className="mt-1 text-[13px] text-mist">{row.diaper.notes}</div>}
                </div>
                <button type="button" className="btn-glass !min-h-[40px] !px-3" aria-label="Edit diaper" onClick={() => onEditDiaper(row.diaper!)}><Pencil size={16} /></button>
                <button type="button" className="btn-glass !min-h-[40px] !px-3" aria-label="Delete diaper" onClick={() => onDeleteDiaper(row.diaper!.id)}><Trash2 size={16} /></button>
              </GlassCard>
            ) : null)}
          </div>
        </div>
      ))}
    </>
  );
}

function SummaryView({ today, week, unit }: { today: ReturnType<typeof summarizeDay>; week: ReturnType<typeof summarizeRange>; unit: VolumeUnit }) {
  const weekFeeds = week.reduce((n, d) => n + d.feedCount, 0);
  const weekBm = week.reduce((n, d) => n + d.breastMilkMl, 0);
  const weekF = week.reduce((n, d) => n + d.formulaMl, 0);
  const weekD = week.reduce((n, d) => n + d.diaperCount, 0);
  return (
    <>
      <SectionHeader eyebrow="Today" title="Daily summary" />
      <div className="grid grid-cols-2 gap-3">
        <Stat label="Feeds" value={String(today.feedCount)} />
        <Stat label="Avg gap" value={today.avgGapMinutes != null ? `${today.avgGapMinutes} min` : '—'} />
        <Stat label="Breast milk" value={displayQuantity(today.breastMilkMl, unit) || `0 ${unit}`} />
        <Stat label="Formula" value={displayQuantity(today.formulaMl, unit) || `0 ${unit}`} />
        <Stat label="Nursing" value={formatDuration(today.nursingSeconds) || '—'} />
        <Stat label="Diapers" value={`${today.diaperCount}`} hint={`W ${today.diapers.wet} · D ${today.diapers.dirty} · M ${today.diapers.mixed} · Dry ${today.diapers.dry}`} />
      </div>
      <SectionHeader eyebrow="Last 7 days" title="Weekly pattern" />
      <GlassCard>
        <div className="text-[14px] text-mist">{weekFeeds} feeds · {weekD} diapers · breast milk {displayQuantity(weekBm, unit) || `0 ${unit}`} · formula {displayQuantity(weekF, unit) || `0 ${unit}`}</div>
        <div className="mt-4 flex h-28 items-end gap-1.5">
          {week.map((d) => (
            <div key={d.day} className="flex flex-1 flex-col items-center gap-1">
              <div className="flex w-full flex-1 items-end justify-center gap-0.5">
                <div className="w-2 rounded-t bg-honey" style={{ height: `${Math.min(100, d.feedCount * 12)}%` }} title={`${d.feedCount} feeds`} />
                <div className="w-2 rounded-t bg-sky" style={{ height: `${Math.min(100, d.diaperCount * 10)}%` }} title={`${d.diaperCount} diapers`} />
              </div>
              <div className="text-[10px] text-mist">{d.day.slice(8)}</div>
            </div>
          ))}
        </div>
        <div className="mt-2 flex gap-3 text-[12px] text-mist"><span className="inline-flex items-center gap-1"><span className="h-2 w-2 rounded-sm bg-honey" /> Feeds</span><span className="inline-flex items-center gap-1"><span className="h-2 w-2 rounded-sm bg-sky" /> Diapers</span></div>
      </GlassCard>
    </>
  );
}

function Stat({ label, value, hint }: { label: string; value: string; hint?: string }) {
  return (
    <GlassCard className="!p-4">
      <div className="eyebrow">{label}</div>
      <div className="mt-1 text-[22px] font-bold text-ivory">{value}</div>
      {hint && <div className="mt-1 text-[12px] text-mist">{hint}</div>}
    </GlassCard>
  );
}

function DayStack({ feeds, diapers, unit }: { feeds: FeedLog[]; diapers: DiaperLog[]; unit: VolumeUnit }) {
  const rows = [
    ...feeds.map((f) => ({ at: f.startedAt, label: feedDetail(f, unit), color: FEED_COLORS[f.feedType] })),
    ...diapers.map((d) => ({ at: d.changedAt, label: `${DIAPER_LABELS[d.diaperType]} diaper`, color: DIAPER_COLORS[d.diaperType] })),
  ].sort((a, b) => a.at.localeCompare(b.at));
  return (
    <div className="space-y-2">
      {rows.map((r) => (
        <div key={r.at + r.label} className="glass flex items-center gap-3 p-3">
          <span className="h-2.5 w-2.5 rounded-full" style={{ background: r.color }} />
          <span className="w-16 shrink-0 text-[12px] text-mist">{formatClock(r.at)}</span>
          <span className="text-[14px] text-ivory">{r.label}</span>
        </div>
      ))}
    </div>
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
