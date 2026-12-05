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
