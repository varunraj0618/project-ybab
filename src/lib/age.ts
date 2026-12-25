const DAY = 86_400_000;

/** Parse YYYY-MM-DD as a local calendar date (no timezone drift). */
export function parseDate(iso: string): Date {
  const [y, m, d] = iso.split('-').map(Number);
  return new Date(y, (m ?? 1) - 1, d ?? 1);
}

export function toISODate(d: Date): string {
  const y = d.getFullYear();
  const m = String(d.getMonth() + 1).padStart(2, '0');
  const day = String(d.getDate()).padStart(2, '0');
  return `${y}-${m}-${day}`;
}

export function startOfDay(d: Date): Date {
  return new Date(d.getFullYear(), d.getMonth(), d.getDate());
}

export function addDays(d: Date, n: number): Date {
  const r = new Date(d);
  r.setDate(r.getDate() + n);
  return r;
}

export function daysBetween(a: Date, b: Date): number {
  return Math.round((startOfDay(b).getTime() - startOfDay(a).getTime()) / DAY);
}

export interface BabyAge {
  days: number; // chronological days since birth (0 on the birthday)
  weeks: number; // completed weeks
  remainderDays: number;
  months: number; // completed calendar months
  week: number; // developmental "chapter" week, 1-based (days 0–6 = week 1)
  correctedDays: number | null; // when premature + corrected age enabled
  usingCorrected: boolean;
  bornEarlyDays: number;
}

export function completedMonths(from: Date, to: Date): number {
  let months = (to.getFullYear() - from.getFullYear()) * 12 + (to.getMonth() - from.getMonth());
  if (to.getDate() < from.getDate()) months -= 1;
  return Math.max(0, months);
}

/**
 * Age calculation. Corrected age (for babies born before their due date) subtracts
 * the number of days born early. It is only applied when the parent opts in.
 */
export function calculateAge(dateOfBirth: string, today: Date = new Date(), dueDate: string | null = null, useCorrected = false): BabyAge {
  const dob = parseDate(dateOfBirth);
  const days = Math.max(0, daysBetween(dob, today));
  const bornEarlyDays = dueDate ? Math.max(0, daysBetween(dob, parseDate(dueDate))) : 0;
  const usingCorrected = useCorrected && bornEarlyDays > 0;
  const correctedDays = usingCorrected ? Math.max(0, days - bornEarlyDays) : null;
  const devDays = correctedDays ?? days;
  return {
    days,
    weeks: Math.floor(days / 7),
    remainderDays: days % 7,
    months: completedMonths(dob, startOfDay(today)),
    week: Math.floor(devDays / 7) + 1,
    correctedDays,
    usingCorrected,
    bornEarlyDays,
  };
}

/** Calendar date range covered by a developmental week (1-based). Accounts for corrected age offset. */
export function weekDateRange(dateOfBirth: string, week: number, offsetDays = 0): { start: Date; end: Date } {
  const start = addDays(parseDate(dateOfBirth), (week - 1) * 7 + offsetDays);
  return { start, end: addDays(start, 6) };
}

/** Days until the given week begins (0 if already started). */
export function daysUntilWeek(dateOfBirth: string, week: number, today: Date = new Date(), offsetDays = 0): number {
  return Math.max(0, daysBetween(today, weekDateRange(dateOfBirth, week, offsetDays).start));
}

export function formatShort(d: Date): string {
  return d.toLocaleDateString(undefined, { month: 'short', day: 'numeric' });
}

export function formatRange(r: { start: Date; end: Date }): string {
  return `${formatShort(r.start)} – ${formatShort(r.end)}`;
}

export function describeAge(age: BabyAge): string {
  const w = `${age.weeks} week${age.weeks === 1 ? '' : 's'}`;
  const d = age.remainderDays ? ` ${age.remainderDays} day${age.remainderDays === 1 ? '' : 's'}` : '';
  return `${w}${d}`;
}

export function pad2(n: number): string {
  return String(n).padStart(2, '0');
}
