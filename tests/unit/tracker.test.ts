import { describe, expect, it } from 'vitest';
import {
  displayQuantity, formatDuration, formatElapsed, isBottle, isNursing, lastDiaper, lastFeed, lastPump,
  mlToOz, ozToMl, parseQuantityToMl, pumpTotalMl, summarizeDay, summarizeRange, weekDays,
} from '../../src/features/tracker/trackerMath';
import type { DiaperLog, FeedLog, PumpLog } from '../../src/types';
import { isValidPassword } from '../../src/features/auth/password';

const feed = (partial: Partial<FeedLog> & Pick<FeedLog, 'id' | 'startedAt' | 'feedType'>): FeedLog => ({
  babyId: 'b', createdBy: 'u', createdByName: 'Sam', endedAt: null, durationSeconds: null,
  quantityMl: null, notes: '', createdAt: partial.startedAt, updatedAt: partial.startedAt, ...partial,
});
const diaper = (partial: Partial<DiaperLog> & Pick<DiaperLog, 'id' | 'changedAt' | 'diaperType'>): DiaperLog => ({
  babyId: 'b', createdBy: 'u', createdByName: 'Alex', notes: '', createdAt: partial.changedAt, updatedAt: partial.changedAt, ...partial,
});
const pump = (partial: Partial<PumpLog> & Pick<PumpLog, 'id' | 'startedAt'>): PumpLog => ({
  babyId: 'b', createdBy: 'u', createdByName: 'Sam', endedAt: null, durationSeconds: null,
  leftMl: null, rightMl: null, totalMl: null, notes: '', createdAt: partial.startedAt, updatedAt: partial.startedAt, ...partial,
});

describe('tracker math', () => {
  it('converts ounces and millilitres using a canonical mL store', () => {
    expect(ozToMl(1)).toBeCloseTo(29.57, 1);
    expect(mlToOz(ozToMl(3))).toBeCloseTo(3, 2);
    expect(parseQuantityToMl('3', 'oz')).toBeCloseTo(ozToMl(3), 2);
    expect(parseQuantityToMl('90', 'ml')).toBe(90);
    expect(displayQuantity(90, 'ml')).toBe('90 mL');
    expect(displayQuantity(ozToMl(3), 'oz')).toMatch(/3/);
  });

  it('classifies feed types and formats durations', () => {
    expect(isBottle('formula_bottle')).toBe(true);
    expect(isNursing('breast_nursing_left')).toBe(true);
    expect(formatDuration(90)).toBe('1m 30s');
    expect(formatDuration(3660)).toBe('1h 1m');
    const now = new Date('2026-12-19T12:00:00Z');
    expect(formatElapsed('2026-12-19T10:30:00Z', now)).toMatch(/1h 30m/);
  });

  it('finds the latest feed and diaper', () => {
    const feeds = [
      feed({ id: '1', startedAt: '2026-12-19T08:00:00.000Z', feedType: 'formula_bottle', quantityMl: 90 }),
      feed({ id: '2', startedAt: '2026-12-19T11:00:00.000Z', feedType: 'breast_milk_bottle', quantityMl: 80 }),
    ];
    const diapers = [
      diaper({ id: 'd1', changedAt: '2026-12-19T07:00:00.000Z', diaperType: 'wet' }),
      diaper({ id: 'd2', changedAt: '2026-12-19T10:00:00.000Z', diaperType: 'mixed' }),
    ];
    expect(lastFeed(feeds)?.id).toBe('2');
    expect(lastDiaper(diapers)?.id).toBe('d2');
  });

  it('summarizes a day and a 7-day window', () => {
    const day = new Date(2026, 11, 19, 18, 0, 0);
    const feeds = [
      feed({ id: '1', startedAt: new Date(2026, 11, 19, 8, 0).toISOString(), feedType: 'formula_bottle', quantityMl: 90 }),
      feed({ id: '2', startedAt: new Date(2026, 11, 19, 11, 0).toISOString(), feedType: 'breast_milk_bottle', quantityMl: 60 }),
      feed({ id: '3', startedAt: new Date(2026, 11, 19, 14, 0).toISOString(), feedType: 'breast_nursing_left', durationSeconds: 600 }),
      feed({ id: '4', startedAt: new Date(2026, 11, 18, 9, 0).toISOString(), feedType: 'formula_bottle', quantityMl: 100 }),
    ];
    const diapers = [
      diaper({ id: 'd1', changedAt: new Date(2026, 11, 19, 8, 20).toISOString(), diaperType: 'wet' }),
      diaper({ id: 'd2', changedAt: new Date(2026, 11, 19, 12, 0).toISOString(), diaperType: 'dirty' }),
    ];
    const s = summarizeDay(feeds, diapers, day);
    expect(s.feedCount).toBe(3);
    expect(s.formulaMl).toBe(90);
    expect(s.breastMilkMl).toBe(60);
    expect(s.nursingSeconds).toBe(600);
    expect(s.avgGapMinutes).toBe(180);
    expect(s.diapers.wet).toBe(1);
    expect(s.diaperCount).toBe(2);
    const week = summarizeRange(feeds, diapers, day, 7);
    expect(week).toHaveLength(7);
    expect(week[6].feedCount).toBe(3);
    expect(week[5].feedCount).toBe(1);
  });

  it('summarizes pump volume and sessions for a day', () => {
    const day = new Date(2026, 11, 19, 18, 0, 0);
    const pumps = [
      pump({ id: 'p1', startedAt: new Date(2026, 11, 19, 6, 0).toISOString(), leftMl: 40, rightMl: 35, totalMl: 75, durationSeconds: 900 }),
      pump({ id: 'p2', startedAt: new Date(2026, 11, 19, 10, 0).toISOString(), leftMl: 30, rightMl: 20 }),
      pump({ id: 'p3', startedAt: new Date(2026, 11, 18, 9, 0).toISOString(), totalMl: 50 }),
    ];
    expect(pumpTotalMl(pumps[1])).toBe(50);
    expect(lastPump(pumps)?.id).toBe('p2');
    const s = summarizeDay([], [], day, pumps);
    expect(s.pumpCount).toBe(2);
    expect(s.pumpMl).toBe(125);
    expect(s.pumpLeftMl).toBe(70);
    expect(weekDays(day)).toHaveLength(7);
    expect(weekDays(day)[0].getDay()).toBe(0);
  });

  it('requires passwords of at least 8 characters', () => {
    expect(isValidPassword('short')).toBe(false);
    expect(isValidPassword('longenough')).toBe(true);
  });
});
