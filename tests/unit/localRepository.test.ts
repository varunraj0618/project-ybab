import { beforeEach, describe, expect, it } from 'vitest';
import { LocalRepository } from '../../src/features/data/localRepository';
import { isValidTokenFormat, randomToken } from '../../src/lib/ids';
import { isValidEmail } from '../../src/features/auth/magicLink';
import { friendlyError } from '../../src/features/data/repository';

describe('demo repository (fictional data, device-only)', () => {
  let repo: LocalRepository;
  beforeEach(() => { localStorage.clear(); repo = new LocalRepository(); });

  it('seeds a fictional sample family', async () => {
    const s = await repo.load();
    expect(s).not.toBeNull();
    expect(s!.members.length).toBeLessThanOrEqual(2);
    expect(s!.baby.nickname).toBeTruthy();
  });
  it('records activities and lessons, and logs feed events for the acting parent', async () => {
    const start = new Date(Date.now() - 1000).toISOString();
    const { lessons } = await import('../../src/data/lessons');
    const s0 = (await repo.load())!;
    const lesson = lessons.find((l) => !s0.lessonCompletions.some((c) => c.lessonId === l.id))!;
    const day = '2026-01-15';
    await repo.setActivityDone('chest-tummy-time', day, true);
    await repo.setLessonDone(lesson.id, true);
    const s1 = (await repo.load())!;
    expect(s1.activityCompletions.some((c) => c.activityId === 'chest-tummy-time' && c.completedOn === day)).toBe(true);
    expect(s1.lessonCompletions.some((c) => c.lessonId === lesson.id)).toBe(true);
    expect(s1.events.some((e) => e.kind === 'lesson_completed' && e.createdAt >= start)).toBe(true);
  });
  it('journal entries can be created, edited and deleted', async () => {
    await repo.saveJournal({ category: 'custom', title: 'Test memory', description: 'x', entryDate: '2026-12-01' });
    let s = (await repo.load())!;
    const e = s.journal.find((j) => j.title === 'Test memory')!;
    expect(e).toBeDefined();
    await repo.saveJournal({ id: e.id, category: 'custom', title: 'Edited', description: 'y', entryDate: '2026-12-01' });
    s = (await repo.load())!;
    expect(s.journal.find((j) => j.id === e.id)!.title).toBe('Edited');
    await repo.deleteJournal(e.id);
    s = (await repo.load())!;
    expect(s.journal.find((j) => j.id === e.id)).toBeUndefined();
  });
  it('export contains the family state', async () => {
    const out = await repo.exportAll();
    expect(JSON.stringify(out)).toContain('journal');
  });
  it('seeds demo feeds and diapers and can log, edit and delete them', async () => {
    const s0 = (await repo.load())!;
    expect(s0.feedLogs.length).toBeGreaterThan(0);
    expect(s0.diaperLogs.length).toBeGreaterThan(0);
    expect(s0.pumpLogs.length).toBeGreaterThan(0);
    await repo.saveFeed({ startedAt: new Date().toISOString(), feedType: 'formula_bottle', quantityMl: 70, notes: 'demo bottle' });
    let s = (await repo.load())!;
    const logged = s.feedLogs.find((f) => f.notes === 'demo bottle')!;
    expect(logged.quantityMl).toBe(70);
    await repo.saveFeed({ id: logged.id, startedAt: logged.startedAt, feedType: 'breast_milk_bottle', quantityMl: 65, notes: 'edited' });
    s = (await repo.load())!;
    expect(s.feedLogs.find((f) => f.id === logged.id)!.feedType).toBe('breast_milk_bottle');
    await repo.deleteFeed(logged.id);
    await repo.saveDiaper({ changedAt: new Date().toISOString(), diaperType: 'mixed', notes: 'night' });
    s = (await repo.load())!;
    const d = s.diaperLogs.find((x) => x.notes === 'night')!;
    expect(d.diaperType).toBe('mixed');
    await repo.deleteDiaper(d.id);
    s = (await repo.load())!;
    expect(s.feedLogs.find((f) => f.id === logged.id)).toBeUndefined();
    expect(s.diaperLogs.find((x) => x.id === d.id)).toBeUndefined();
    await repo.savePump({ startedAt: new Date().toISOString(), leftMl: 40, rightMl: 35, notes: 'night pump' });
    s = (await repo.load())!;
    const p = s.pumpLogs.find((x) => x.notes === 'night pump')!;
    expect(p.totalMl).toBe(75);
    await repo.savePump({ id: p.id, startedAt: p.startedAt, leftMl: 42, rightMl: 38, notes: 'edited pump' });
    s = (await repo.load())!;
    expect(s.pumpLogs.find((x) => x.id === p.id)!.totalMl).toBe(80);
    await repo.deletePump(p.id);
    s = (await repo.load())!;
    expect(s.pumpLogs.find((x) => x.id === p.id)).toBeUndefined();
  });
});

describe('helpers', () => {
  it('validates emails and invitation tokens', () => {
    expect(isValidEmail('a@b.co')).toBe(true);
    expect(isValidEmail('nope')).toBe(false);
    expect(isValidTokenFormat(randomToken())).toBe(true);
    expect(isValidTokenFormat('short')).toBe(false);
    expect(isValidTokenFormat('a'.repeat(64))).toBe(true);
  });
  it('turns backend errors into calm messages', () => {
    expect(friendlyError(new Error('Failed to fetch'))).toMatch(/connection/);
    expect(friendlyError(new Error('new row violates row-level security policy'))).toMatch(/access/);
  });
});
