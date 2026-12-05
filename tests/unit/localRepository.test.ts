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
  it('records observations, activities and lessons, and logs feed events', async () => {
    const s0 = (await repo.load())!;
    const before = s0.events.length;
    await repo.setActivityDone('chest-tummy-time', new Date().toISOString().slice(0, 10), true);
    await repo.setLessonDone(Object.keys((await import('../../src/data/lessons')).lessonById)[0], true);
    const s1 = (await repo.load())!;
    expect(s1.events.length).toBeGreaterThan(before);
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
