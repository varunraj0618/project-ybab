import type { FamilyState } from '../../types';
import { addDays, toISODate } from '../../lib/age';

// Fictional sample family for demo mode only. No real people or babies.
export const DEMO_DAD = 'demo-parent-alex';
export const DEMO_MOM = 'demo-parent-sam';

export function createDemoState(today: Date = new Date()): FamilyState {
  const dob = addDays(today, -24); // 24 days old → week 4, "The Wiggler"
  const d = (n: number) => toISODate(addDays(today, -n));
  const ts = (daysAgo: number, h = 9) => { const x = addDays(today, -daysAgo); x.setHours(h, 15, 0, 0); return x.toISOString(); };
  const familyId = 'demo-family';
  const babyId = 'demo-baby';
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
