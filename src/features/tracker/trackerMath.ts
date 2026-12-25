import type { DiaperLog, DiaperType, FeedLog, FeedType, PumpLog, VolumeUnit } from '../../types';
import { addDays, startOfDay, toISODate } from '../../lib/age';

/** US fluid ounce → millilitres. Canonical storage is always mL. */
export const ML_PER_OZ = 29.5735295625;

export const FEED_TYPES: FeedType[] = [
  'breast_nursing_left',
  'breast_nursing_right',
  'breast_nursing_both',
  'breast_milk_bottle',
  'formula_bottle',
];

export const DIAPER_TYPES: DiaperType[] = ['wet', 'dirty', 'mixed', 'dry'];

export const FEED_LABELS: Record<FeedType, string> = {
  breast_nursing_left: 'Nursing · left',
  breast_nursing_right: 'Nursing · right',
  breast_nursing_both: 'Nursing · both',
  breast_milk_bottle: 'Breast milk bottle',
  formula_bottle: 'Formula bottle',
};

export const FEED_SHORT: Record<FeedType, string> = {
  breast_nursing_left: 'Nurse L',
  breast_nursing_right: 'Nurse R',
  breast_nursing_both: 'Nurse both',
  breast_milk_bottle: 'Breast milk',
  formula_bottle: 'Formula',
};

export const DIAPER_LABELS: Record<DiaperType, string> = {
  wet: 'Wet',
  dirty: 'Dirty',
  mixed: 'Mixed',
  dry: 'Dry',
};

export const FEED_COLORS: Record<FeedType, string> = {
  breast_nursing_left: '#C8B5FA',
  breast_nursing_right: '#AFCBEA',
  breast_nursing_both: '#A8E1C5',
  breast_milk_bottle: '#F6D49E',
  formula_bottle: '#F1AEB8',
};

export const DIAPER_COLORS: Record<DiaperType, string> = {
  wet: '#AFCBEA',
  dirty: '#F6D49E',
  mixed: '#C8B5FA',
  dry: '#A8E1C5',
};

export const PUMP_COLOR = '#B794F6';
export const BOTTLE_COLOR = '#F0A15A';
export const DIAPER_ACCENT = '#F0D36A';

export const DIAPER_REPORT_LABELS: Record<DiaperType, string> = {
  wet: 'Pee',
  dirty: 'Dirty',
  mixed: 'Mixed',
  dry: 'Dry',
};

export function isBottle(feedType: FeedType): boolean {
  return feedType === 'breast_milk_bottle' || feedType === 'formula_bottle';
}

export function isNursing(feedType: FeedType): boolean {
  return feedType.startsWith('breast_nursing_');
}

export function ozToMl(oz: number): number {
  return Math.round(oz * ML_PER_OZ * 100) / 100;
}

export function mlToOz(ml: number): number {
  return Math.round((ml / ML_PER_OZ) * 100) / 100;
}

export function displayQuantity(ml: number | null | undefined, unit: VolumeUnit): string {
  if (ml == null || Number.isNaN(ml)) return '';
  if (unit === 'oz') return `${mlToOz(ml)} oz`;
  return `${Math.round(ml)} mL`;
}

export function parseQuantityToMl(raw: string, unit: VolumeUnit): number | null {
  const n = Number(raw);
  if (!raw.trim() || Number.isNaN(n) || n < 0) return null;
  return unit === 'oz' ? ozToMl(n) : Math.round(n * 100) / 100;
}

export function formatDuration(seconds: number | null | undefined): string {
  if (seconds == null || seconds < 0) return '';
  const s = Math.floor(seconds);
  const h = Math.floor(s / 3600);
  const m = Math.floor((s % 3600) / 60);
  const sec = s % 60;
  if (h > 0) return `${h}h ${m}m`;
  if (m > 0) return `${m}m${sec ? ` ${sec}s` : ''}`;
  return `${sec}s`;
}

export function formatElapsed(fromIso: string, now: Date = new Date()): string {
  const ms = Math.max(0, now.getTime() - new Date(fromIso).getTime());
  const total = Math.floor(ms / 1000);
  const h = Math.floor(total / 3600);
  const m = Math.floor((total % 3600) / 60);
  const s = total % 60;
  if (h > 0) return `${h}h ${String(m).padStart(2, '0')}m ${String(s).padStart(2, '0')}s`;
  return `${m}m ${String(s).padStart(2, '0')}s`;
}

export function formatClock(iso: string): string {
  return new Date(iso).toLocaleTimeString(undefined, { hour: 'numeric', minute: '2-digit' });
}

export function feedDetail(feed: FeedLog, unit: VolumeUnit): string {
  const bits: string[] = [FEED_LABELS[feed.feedType]];
  if (feed.quantityMl != null) bits.push(displayQuantity(feed.quantityMl, unit));
  if (feed.durationSeconds != null) bits.push(formatDuration(feed.durationSeconds));
  return bits.join(' · ');
}

export function lastFeed(feeds: FeedLog[]): FeedLog | null {
  if (!feeds.length) return null;
  return [...feeds].sort((a, b) => b.startedAt.localeCompare(a.startedAt))[0];
}

export function lastDiaper(diapers: DiaperLog[]): DiaperLog | null {
  if (!diapers.length) return null;
  return [...diapers].sort((a, b) => b.changedAt.localeCompare(a.changedAt))[0];
}

export function lastPump(pumps: PumpLog[]): PumpLog | null {
  if (!pumps.length) return null;
  return [...pumps].sort((a, b) => b.startedAt.localeCompare(a.startedAt))[0];
}

export function pumpTotalMl(pump: PumpLog): number {
  if (pump.totalMl != null) return pump.totalMl;
  return (pump.leftMl ?? 0) + (pump.rightMl ?? 0);
}

export function pumpDetail(pump: PumpLog, unit: VolumeUnit): string {
  const bits: string[] = ['Pump'];
  const total = pumpTotalMl(pump);
  if (total > 0) bits.push(displayQuantity(total, unit));
  if (pump.leftMl != null || pump.rightMl != null) {
    bits.push(`L ${displayQuantity(pump.leftMl ?? 0, unit)} · R ${displayQuantity(pump.rightMl ?? 0, unit)}`);
  }
  if (pump.durationSeconds != null) bits.push(formatDuration(pump.durationSeconds));
  return bits.join(' · ');
}

export function logsOnDay<T>(items: T[], isoDay: string, stamp: (item: T) => string): T[] {
  return items.filter((item) => toISODate(new Date(stamp(item))) === isoDay);
}

export interface DaySummary {
  day: string;
  feedCount: number;
  bottleCount: number;
  nursingCount: number;
  breastMilkMl: number;
  formulaMl: number;
  nursingSeconds: number;
  avgGapMinutes: number | null;
  diapers: Record<DiaperType, number>;
  diaperCount: number;
  pumpCount: number;
  pumpMl: number;
  pumpLeftMl: number;
  pumpRightMl: number;
  pumpSeconds: number;
}

export function summarizeDay(feeds: FeedLog[], diapers: DiaperLog[], day: Date, pumps: PumpLog[] = []): DaySummary {
  const iso = toISODate(day);
  const dayFeeds = logsOnDay(feeds, iso, (f) => f.startedAt).sort((a, b) => a.startedAt.localeCompare(b.startedAt));
  const dayDiapers = logsOnDay(diapers, iso, (d) => d.changedAt);
  const dayPumps = logsOnDay(pumps, iso, (p) => p.startedAt);
  let breastMilkMl = 0;
  let formulaMl = 0;
  let nursingSeconds = 0;
  let bottleCount = 0;
  let nursingCount = 0;
  for (const f of dayFeeds) {
    if (f.feedType === 'breast_milk_bottle') { breastMilkMl += f.quantityMl ?? 0; bottleCount += 1; }
    if (f.feedType === 'formula_bottle') { formulaMl += f.quantityMl ?? 0; bottleCount += 1; }
    if (isNursing(f.feedType)) { nursingSeconds += f.durationSeconds ?? 0; nursingCount += 1; }
  }
  const gaps: number[] = [];
  for (let i = 1; i < dayFeeds.length; i++) {
    gaps.push((new Date(dayFeeds[i].startedAt).getTime() - new Date(dayFeeds[i - 1].startedAt).getTime()) / 60000);
  }
  const diapersByType: Record<DiaperType, number> = { wet: 0, dirty: 0, mixed: 0, dry: 0 };
  for (const d of dayDiapers) diapersByType[d.diaperType] += 1;
  let pumpMl = 0;
  let pumpLeftMl = 0;
  let pumpRightMl = 0;
  let pumpSeconds = 0;
  for (const p of dayPumps) {
    pumpMl += pumpTotalMl(p);
    pumpLeftMl += p.leftMl ?? 0;
    pumpRightMl += p.rightMl ?? 0;
    pumpSeconds += p.durationSeconds ?? 0;
  }
  return {
    day: iso,
    feedCount: dayFeeds.length,
    bottleCount,
    nursingCount,
    breastMilkMl,
    formulaMl,
    nursingSeconds,
    avgGapMinutes: gaps.length ? Math.round(gaps.reduce((a, b) => a + b, 0) / gaps.length) : null,
    diapers: diapersByType,
    diaperCount: dayDiapers.length,
    pumpCount: dayPumps.length,
    pumpMl,
    pumpLeftMl,
    pumpRightMl,
    pumpSeconds,
  };
}

export function summarizeRange(feeds: FeedLog[], diapers: DiaperLog[], end: Date, days: number, pumps: PumpLog[] = []): DaySummary[] {
  const out: DaySummary[] = [];
  const start = startOfDay(end);
  for (let i = days - 1; i >= 0; i--) {
    const d = new Date(start);
    d.setDate(d.getDate() - i);
    out.push(summarizeDay(feeds, diapers, d, pumps));
  }
  return out;
}

export function aggregateSummaries(days: DaySummary[]): DaySummary {
  const empty: DaySummary = {
    day: days[0]?.day ?? '',
    feedCount: 0, bottleCount: 0, nursingCount: 0, breastMilkMl: 0, formulaMl: 0, nursingSeconds: 0,
    avgGapMinutes: null, diapers: { wet: 0, dirty: 0, mixed: 0, dry: 0 }, diaperCount: 0,
    pumpCount: 0, pumpMl: 0, pumpLeftMl: 0, pumpRightMl: 0, pumpSeconds: 0,
  };
  return days.reduce((acc, d) => ({
    ...acc,
    feedCount: acc.feedCount + d.feedCount,
    bottleCount: acc.bottleCount + d.bottleCount,
    nursingCount: acc.nursingCount + d.nursingCount,
    breastMilkMl: acc.breastMilkMl + d.breastMilkMl,
    formulaMl: acc.formulaMl + d.formulaMl,
    nursingSeconds: acc.nursingSeconds + d.nursingSeconds,
    diapers: {
      wet: acc.diapers.wet + d.diapers.wet,
      dirty: acc.diapers.dirty + d.diapers.dirty,
      mixed: acc.diapers.mixed + d.diapers.mixed,
      dry: acc.diapers.dry + d.diapers.dry,
    },
    diaperCount: acc.diaperCount + d.diaperCount,
    pumpCount: acc.pumpCount + d.pumpCount,
    pumpMl: acc.pumpMl + d.pumpMl,
    pumpLeftMl: acc.pumpLeftMl + d.pumpLeftMl,
    pumpRightMl: acc.pumpRightMl + d.pumpRightMl,
    pumpSeconds: acc.pumpSeconds + d.pumpSeconds,
  }), empty);
}

/** Sunday-start week containing `day`, matching the Huckleberry 7-day strip. */
export function weekDays(day: Date): Date[] {
  const start = startOfDay(day);
  const sunday = addDays(start, -start.getDay());
  return Array.from({ length: 7 }, (_, i) => addDays(sunday, i));
}

export function minutesSinceMidnight(iso: string): number {
  const d = new Date(iso);
  return d.getHours() * 60 + d.getMinutes() + d.getSeconds() / 60;
}

export const UNIT_KEY = 'ybab.volumeUnit';

export function readVolumeUnit(): VolumeUnit {
  try {
    return localStorage.getItem(UNIT_KEY) === 'oz' ? 'oz' : 'ml';
  } catch {
    return 'ml';
  }
}

export function writeVolumeUnit(unit: VolumeUnit) {
  try { localStorage.setItem(UNIT_KEY, unit); } catch { /* ignore quota */ }
}
