import type { DiaperLog, FamilyState, FeedLog, PumpLog } from '../../types';
import { addDays, toISODate } from '../../lib/age';

// Fictional sample family for demo mode only. No real people or babies.
export const DEMO_DAD = 'demo-parent-alex';
export const DEMO_MOM = 'demo-parent-sam';

export function createDemoState(today: Date = new Date()): FamilyState {
  const dob = addDays(today, -24); // 24 days old → week 4, "The Wiggler"
  const d = (n: number) => toISODate(addDays(today, -n));
  const ts = (daysAgo: number, h = 9, m = 15) => {
    const x = addDays(today, -daysAgo);
    x.setHours(h, m, 0, 0);
    if (daysAgo === 0 && x.getTime() > today.getTime()) x.setTime(today.getTime() - 20 * 60_000);
    return x.toISOString();
  };
  const familyId = 'demo-family';
  const babyId = 'demo-baby';
  const feed = (id: string, daysAgo: number, h: number, m: number, feedType: FeedLog['feedType'], extra: Partial<FeedLog> = {}): FeedLog => ({
    id, babyId, createdBy: extra.createdBy ?? DEMO_MOM, createdByName: extra.createdByName ?? 'Sam',
    startedAt: ts(daysAgo, h, m), endedAt: extra.endedAt ?? null, durationSeconds: extra.durationSeconds ?? null,
    feedType, quantityMl: extra.quantityMl ?? null, notes: extra.notes ?? '', createdAt: ts(daysAgo, h, m), updatedAt: ts(daysAgo, h, m),
  });
  const diaper = (id: string, daysAgo: number, h: number, m: number, diaperType: DiaperLog['diaperType'], who: 'Alex' | 'Sam' = 'Alex'): DiaperLog => ({
    id, babyId, createdBy: who === 'Alex' ? DEMO_DAD : DEMO_MOM, createdByName: who,
    changedAt: ts(daysAgo, h, m), diaperType, notes: '', createdAt: ts(daysAgo, h, m), updatedAt: ts(daysAgo, h, m),
  });
  const pump = (id: string, daysAgo: number, h: number, m: number, leftMl: number, rightMl: number, mins: number, who: 'Alex' | 'Sam' = 'Sam'): PumpLog => ({
    id, babyId, createdBy: who === 'Alex' ? DEMO_DAD : DEMO_MOM, createdByName: who,
    startedAt: ts(daysAgo, h, m), endedAt: ts(daysAgo, h, m + mins), durationSeconds: mins * 60,
    leftMl, rightMl, totalMl: leftMl + rightMl, notes: '', createdAt: ts(daysAgo, h, m), updatedAt: ts(daysAgo, h, m),
  });
  return {
    profile: { id: DEMO_DAD, displayName: 'Alex', role: 'Dad' },
    family: { id: familyId, name: 'The Bean Team', createdAt: ts(20) },
    members: [
      { userId: DEMO_DAD, familyId, displayName: 'Alex', role: 'Dad', memberRole: 'owner', joinedAt: ts(20) },
      { userId: DEMO_MOM, familyId, displayName: 'Sam', role: 'Mom', memberRole: 'parent', joinedAt: ts(19) },
    ],
    baby: { id: babyId, familyId, nickname: 'Bean', dateOfBirth: toISODate(dob), dueDate: null, useCorrectedAge: false },
    observations: [
      { id: 'o1', babyId, skillId: 'active-limb-movement', status: 'observed', observedOn: d(18), notes: 'Big kicks during diaper changes!', recordedBy: DEMO_MOM, recordedByName: 'Sam', updatedAt: ts(18) },
      { id: 'o2', babyId, skillId: 'emotional-connection', status: 'observed', observedOn: d(12), notes: 'Settles fastest on Dad’s chest.', recordedBy: DEMO_DAD, recordedByName: 'Alex', updatedAt: ts(12) },
      { id: 'o3', babyId, skillId: 'visual-engagement', status: 'observed', observedOn: d(2), notes: 'Long stare during the morning feed.', recordedBy: DEMO_MOM, recordedByName: 'Sam', updatedAt: ts(2, 8) },
      { id: 'o4', babyId, skillId: 'early-head-control', status: 'unsure', observedOn: null, notes: '', recordedBy: DEMO_DAD, recordedByName: 'Alex', updatedAt: ts(1) },
    ],
    activityCompletions: [
      { id: 'a1', babyId, activityId: 'chest-tummy-time', completedOn: d(0), feedback: 'Lifted head twice!', completedBy: DEMO_DAD, completedByName: 'Alex', createdAt: ts(0, 8) },
      { id: 'a2', babyId, activityId: 'face-time', completedOn: d(1), feedback: '', completedBy: DEMO_MOM, completedByName: 'Sam', createdAt: ts(1, 17) },
    ],
    lessonCompletions: [
      { id: 'l1', babyId, lessonId: 'safe-newborn-sleep', completedBy: DEMO_MOM, completedByName: 'Sam', completedAt: ts(15) },
      { id: 'l2', babyId, lessonId: 'gas-grunting-digestion', completedBy: DEMO_DAD, completedByName: 'Alex', completedAt: ts(1, 21) },
    ],
    feedLogs: [
      feed('f1', 0, 6, 10, 'breast_nursing_left', { durationSeconds: 14 * 60, endedAt: ts(0, 6, 24), createdBy: DEMO_MOM, createdByName: 'Sam' }),
      feed('f2', 0, 9, 5, 'formula_bottle', { quantityMl: 90, createdBy: DEMO_DAD, createdByName: 'Alex' }),
      feed('f3', 0, 12, 20, 'breast_milk_bottle', { quantityMl: 80, createdBy: DEMO_MOM, createdByName: 'Sam' }),
      feed('f4', 1, 7, 0, 'breast_nursing_both', { durationSeconds: 18 * 60, endedAt: ts(1, 7, 18) }),
      feed('f5', 1, 10, 30, 'formula_bottle', { quantityMl: 100, createdBy: DEMO_DAD, createdByName: 'Alex' }),
      feed('f6', 1, 14, 0, 'breast_milk_bottle', { quantityMl: 85 }),
      feed('f7', 1, 18, 15, 'breast_nursing_right', { durationSeconds: 12 * 60, endedAt: ts(1, 18, 27) }),
      feed('f8', 1, 22, 0, 'formula_bottle', { quantityMl: 90, createdBy: DEMO_DAD, createdByName: 'Alex' }),
      feed('f9', 2, 8, 0, 'breast_milk_bottle', { quantityMl: 75 }),
      feed('f10', 2, 12, 10, 'formula_bottle', { quantityMl: 95, createdBy: DEMO_DAD, createdByName: 'Alex' }),
      feed('f11', 2, 16, 40, 'breast_nursing_left', { durationSeconds: 16 * 60, endedAt: ts(2, 16, 56) }),
      feed('f12', 2, 21, 5, 'formula_bottle', { quantityMl: 90 }),
    ],
    diaperLogs: [
      diaper('d1', 0, 6, 30, 'wet', 'Sam'),
      diaper('d2', 0, 9, 20, 'mixed', 'Alex'),
      diaper('d3', 0, 12, 40, 'wet', 'Sam'),
      diaper('d4', 1, 7, 25, 'dirty', 'Sam'),
      diaper('d5', 1, 11, 0, 'wet', 'Alex'),
      diaper('d6', 1, 15, 10, 'wet', 'Sam'),
      diaper('d7', 1, 19, 0, 'mixed', 'Alex'),
      diaper('d8', 1, 22, 20, 'dry', 'Alex'),
      diaper('d9', 2, 8, 20, 'wet', 'Sam'),
      diaper('d10', 2, 13, 0, 'dirty', 'Alex'),
      diaper('d11', 2, 17, 30, 'wet', 'Sam'),
      diaper('d12', 2, 21, 40, 'mixed', 'Alex'),
    ],
    pumpLogs: [
      pump('p1', 0, 1, 10, 40, 35, 18),
      pump('p2', 0, 4, 20, 45, 40, 20),
      pump('p3', 0, 7, 5, 38, 42, 16),
      pump('p4', 0, 10, 0, 50, 45, 22),
      pump('p5', 0, 13, 15, 35, 30, 15),
      pump('p6', 0, 16, 5, 40, 38, 18),
      pump('p7', 1, 6, 0, 42, 40, 20),
      pump('p8', 1, 10, 15, 36, 34, 16),
      pump('p9', 1, 14, 40, 48, 44, 21),
      pump('p10', 1, 21, 10, 30, 32, 14),
      pump('p11', 2, 7, 20, 40, 38, 18),
      pump('p12', 2, 18, 0, 44, 41, 19),
    ],
    journal: [
      { id: 'j1', babyId, category: 'first-eye-contact', title: 'First long look', description: 'Bean held eye contact for what felt like forever during the 6am feed.', entryDate: d(2), babyAgeDays: 22, authorId: DEMO_MOM, authorName: 'Sam', photoPath: null, createdAt: ts(2, 7), updatedAt: ts(2, 7) },
      { id: 'j2', babyId, category: 'bonding', title: 'First walk in the park', description: 'Ten minutes of fresh air. Bean slept the whole way and we felt human again.', entryDate: d(9), babyAgeDays: 15, authorId: DEMO_DAD, authorName: 'Alex', photoPath: null, createdAt: ts(9, 14), updatedAt: ts(9, 14) },
      { id: 'j3', babyId, category: 'custom', title: 'Welcome home, Bean', description: 'The first night at home. Nobody slept, everybody smiled.', entryDate: d(22), babyAgeDays: 2, authorId: DEMO_DAD, authorName: 'Alex', photoPath: null, createdAt: ts(22, 20), updatedAt: ts(22, 20) },
    ],
    events: [
      { id: 'e1', familyId, actorId: DEMO_DAD, actorName: 'Alex', kind: 'activity_completed', summary: 'Alex completed Chest-to-chest tummy time', createdAt: ts(0, 8) },
      { id: 'e2', familyId, actorId: DEMO_MOM, actorName: 'Sam', kind: 'observation_recorded', summary: 'Sam observed visual engagement', createdAt: ts(2, 8) },
      { id: 'e3', familyId, actorId: DEMO_MOM, actorName: 'Sam', kind: 'memory_added', summary: 'Sam added a memory: First long look', createdAt: ts(2, 7) },
      { id: 'e4', familyId, actorId: DEMO_DAD, actorName: 'Alex', kind: 'lesson_completed', summary: 'Alex completed the lesson “Gas, grunting and digestion”', createdAt: ts(1, 21) },
    ],
    invitations: [],
  };
}
