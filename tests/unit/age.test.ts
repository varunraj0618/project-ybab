import { describe, expect, it } from 'vitest';
import { calculateAge, describeAge } from '../../src/lib/age';

describe('calculateAge', () => {
  it('counts days and developmental week (days 0–6 = week 1)', () => {
    const a = calculateAge('2026-11-01', new Date(2026, 10, 1));
    expect(a.days).toBe(0); expect(a.week).toBe(1);
    const b = calculateAge('2026-11-01', new Date(2026, 10, 8));
    expect(b.days).toBe(7); expect(b.week).toBe(2); expect(b.weeks).toBe(1);
  });
  it('applies corrected age only when opted in', () => {
    const plain = calculateAge('2026-10-01', new Date(2026, 11, 1), '2026-10-29', false);
    expect(plain.usingCorrected).toBe(false);
    const corr = calculateAge('2026-10-01', new Date(2026, 11, 1), '2026-10-29', true);
    expect(corr.usingCorrected).toBe(true);
    expect(corr.bornEarlyDays).toBe(28);
    expect(corr.correctedDays).toBe(corr.days - 28);
    expect(corr.week).toBeLessThan(plain.week);
  });
  it('never returns negative ages for future dates', () => {
    expect(calculateAge('2026-12-10', new Date(2026, 11, 1)).days).toBe(0);
  });
  it('describes age in words', () => {
    expect(describeAge(calculateAge('2026-11-01', new Date(2026, 10, 15)))).toMatch(/2/);
  });
});
