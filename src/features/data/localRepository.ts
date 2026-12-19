import type { Repository, InvitationStatus } from './repository';
import type { AdminOverview, DiaperInput, DiaperLog, FamilyEvent, FamilyEventKind, FamilyState, FeedInput, FeedLog, JournalEntry, ParentRole, PumpInput, PumpLog } from '../../types';
import { createDemoState, DEMO_DAD, DEMO_MOM } from './demoSeed';
import { uid, randomToken } from '../../lib/ids';
import { calculateAge, toISODate } from '../../lib/age';
import { activityById } from '../../data/activities';
import { lessonById } from '../../data/lessons';
import { skillById } from '../../data/skills';
import { appRootUrl } from '../../lib/env';

export const DEMO_KEY = 'ybab.demo.v5';
const PHOTO_KEY = 'ybab.demo.v5.photos';

interface DemoStore {
  state: FamilyState;
  actingAs: string;
  tokens: Record<string, { invitationId: string }>;
  feedback: unknown[];
  versions: AdminOverview['versions'];
  beta: AdminOverview['betaAccess'];
}

/** localStorage-backed repository for demo mode. Fictional data only; nothing leaves the device. */
export class LocalRepository implements Repository {
  readonly mode = 'demo' as const;
  constructor(private storage: Storage = window.localStorage, private now: () => Date = () => new Date()) {}

  private read(): DemoStore {
    const raw = this.storage.getItem(DEMO_KEY);
    if (raw) {
      try {
        const parsed = JSON.parse(raw) as DemoStore;
        parsed.state.feedLogs = parsed.state.feedLogs ?? [];
        parsed.state.diaperLogs = parsed.state.diaperLogs ?? [];
        parsed.state.pumpLogs = parsed.state.pumpLogs ?? [];
        return parsed;
      } catch { /* reseed below */ }
    }
    const fresh: DemoStore = {
      state: createDemoState(this.now()), actingAs: DEMO_DAD, tokens: {}, feedback: [],
      versions: [{ version: '5.0', notes: 'Family Cloud Edition — private family beta.', publishedAt: this.now().toISOString() }],
      beta: [
        { email: 'tester1@example.com', status: 'approved', createdAt: this.now().toISOString() },
        { email: 'tester2@example.com', status: 'invited', createdAt: this.now().toISOString() },
      ],
    };
    this.write(fresh);
    return fresh;
  }
  private write(s: DemoStore) { this.storage.setItem(DEMO_KEY, JSON.stringify(s)); }
  private mutate(fn: (s: DemoStore) => void) { const s = this.read(); fn(s); this.write(s); }
  private actor(s: DemoStore) { return s.state.members.find((m) => m.userId === s.actingAs) ?? s.state.members[0]; }
  private event(s: DemoStore, kind: FamilyEventKind, summary: string) {
    const a = this.actor(s);
    const e: FamilyEvent = { id: uid(), familyId: s.state.family.id, actorId: a.userId, actorName: a.displayName, kind, summary: `${a.displayName} ${summary}`, createdAt: this.now().toISOString() };
    s.state.events = [e, ...s.state.events].slice(0, 200);
  }

  /** Demo-only: switch which fictional parent is "using" the app, to preview partner sync. */
  setActingAs(userId: typeof DEMO_DAD | typeof DEMO_MOM) {
    this.mutate((s) => {
      s.actingAs = userId;
      const m = s.state.members.find((x) => x.userId === userId);
      if (m) s.state.profile = { id: m.userId, displayName: m.displayName, role: m.role };
    });
  }
  reset() { this.storage.removeItem(DEMO_KEY); this.storage.removeItem(PHOTO_KEY); }

  async load() { return this.read().state; }

  async createFamily() { /* demo family is pre-seeded */ }

  async updateBaby(patch: Parameters<Repository['updateBaby']>[0]) {
    this.mutate((s) => { s.state.baby = { ...s.state.baby, ...patch }; this.event(s, 'baby_updated', 'updated the baby profile'); });
  }

  async updateProfile(patch: { displayName?: string; role?: ParentRole }) {
    this.mutate((s) => {
      const a = this.actor(s);
      Object.assign(a, patch.displayName ? { displayName: patch.displayName } : {}, patch.role ? { role: patch.role } : {});
      s.state.profile = { id: a.userId, displayName: a.displayName, role: a.role };
    });
  }

  async setObservation(skillId: string, status: Parameters<Repository['setObservation']>[1], notes: string, observedOn: string | null) {
    this.mutate((s) => {
      const a = this.actor(s);
      const existing = s.state.observations.find((o) => o.skillId === skillId && o.babyId === s.state.baby.id);
      const changed = !existing || existing.status !== status;
      const rec = { status, notes, observedOn, recordedBy: a.userId, recordedByName: a.displayName, updatedAt: this.now().toISOString() };
      if (existing) Object.assign(existing, rec);
      else s.state.observations.push({ id: uid(), babyId: s.state.baby.id, skillId, ...rec });
      const name = skillById[skillId]?.name.toLowerCase() ?? skillId;
      if (changed) this.event(s, 'observation_recorded', status === 'observed' ? `observed ${name}` : status === 'not_yet' ? `marked not yet: ${name}` : `is unsure about ${name}`);
    });
  }

  async setActivityDone(activityId: string, date: string, done: boolean, feedback = '') {
    this.mutate((s) => {
      const idx = s.state.activityCompletions.findIndex((c) => c.activityId === activityId && c.completedOn === date);
      if (done) {
        const a = this.actor(s);
        if (idx >= 0) { s.state.activityCompletions[idx].feedback = feedback || s.state.activityCompletions[idx].feedback; return; }
        s.state.activityCompletions.push({ id: uid(), babyId: s.state.baby.id, activityId, completedOn: date, feedback, completedBy: a.userId, completedByName: a.displayName, createdAt: this.now().toISOString() });
        this.event(s, 'activity_completed', `completed ${activityById[activityId]?.title ?? activityId}`);
      } else if (idx >= 0) {
        s.state.activityCompletions.splice(idx, 1);
      }
    });
  }

  async setLessonDone(lessonId: string, done: boolean) {
    this.mutate((s) => {
      const idx = s.state.lessonCompletions.findIndex((c) => c.lessonId === lessonId);
      if (done && idx < 0) {
        const a = this.actor(s);
        s.state.lessonCompletions.push({ id: uid(), babyId: s.state.baby.id, lessonId, completedBy: a.userId, completedByName: a.displayName, completedAt: this.now().toISOString() });
        this.event(s, 'lesson_completed', `completed the lesson “${lessonById[lessonId]?.title ?? lessonId}”`);
      } else if (!done && idx >= 0) s.state.lessonCompletions.splice(idx, 1);
    });
  }

  private photos(): Record<string, string> { try { return JSON.parse(this.storage.getItem(PHOTO_KEY) || '{}'); } catch { return {}; } }

  async saveJournal(input: Parameters<Repository['saveJournal']>[0], photo?: File | null, removePhoto?: boolean) {
    let photoData: string | null = null;
    if (photo) photoData = await downscaleToDataUrl(photo);
    this.mutate((s) => {
      const a = this.actor(s);
      const age = calculateAge(s.state.baby.dateOfBirth, new Date(input.entryDate + 'T12:00:00')).days;
      const nowIso = this.now().toISOString();
      let entry: JournalEntry | undefined = input.id ? s.state.journal.find((j) => j.id === input.id) : undefined;
      if (entry) Object.assign(entry, { ...input, babyAgeDays: age, updatedAt: nowIso });
      else {
        entry = { id: uid(), babyId: s.state.baby.id, ...input, babyAgeDays: age, authorId: a.userId, authorName: a.displayName, photoPath: null, createdAt: nowIso, updatedAt: nowIso };
        s.state.journal.unshift(entry);
        this.event(s, 'memory_added', `added a memory: ${input.title}`);
      }
      const photos = this.photos();
      if (removePhoto && entry.photoPath) { delete photos[entry.photoPath]; entry.photoPath = null; }
      if (photoData) { const path = `demo/${entry.id}`; photos[path] = photoData; entry.photoPath = path; }
      try { this.storage.setItem(PHOTO_KEY, JSON.stringify(photos)); } catch { /* storage quota: keep entry without photo */ entry.photoPath = null; }
      s.state.journal.sort((x, y) => y.entryDate.localeCompare(x.entryDate));
    });
  }

  async deleteJournal(id: string) {
    this.mutate((s) => {
      const e = s.state.journal.find((j) => j.id === id);
      if (e?.photoPath) { const p = this.photos(); delete p[e.photoPath]; this.storage.setItem(PHOTO_KEY, JSON.stringify(p)); }
      s.state.journal = s.state.journal.filter((j) => j.id !== id);
    });
  }

  async saveFeed(input: FeedInput) {
    this.mutate((s) => {
      const a = this.actor(s);
      const nowIso = this.now().toISOString();
      let duration = input.durationSeconds ?? null;
      if (duration == null && input.endedAt) {
        duration = Math.max(0, Math.round((new Date(input.endedAt).getTime() - new Date(input.startedAt).getTime()) / 1000));
      }
      const existing = input.id ? s.state.feedLogs.find((f) => f.id === input.id) : undefined;
      if (existing) {
        Object.assign(existing, {
          startedAt: input.startedAt, endedAt: input.endedAt ?? null, durationSeconds: duration,
          feedType: input.feedType, quantityMl: input.quantityMl ?? null, notes: input.notes ?? '', updatedAt: nowIso,
        });
      } else {
        const rec: FeedLog = {
          id: uid(), babyId: s.state.baby.id, createdBy: a.userId, createdByName: a.displayName,
          startedAt: input.startedAt, endedAt: input.endedAt ?? null, durationSeconds: duration,
          feedType: input.feedType, quantityMl: input.quantityMl ?? null, notes: input.notes ?? '',
          createdAt: nowIso, updatedAt: nowIso,
        };
        s.state.feedLogs.unshift(rec);
        this.event(s, 'feed_logged', `logged a feed`);
      }
      s.state.feedLogs.sort((x, y) => y.startedAt.localeCompare(x.startedAt));
    });
  }

  async deleteFeed(id: string) {
    this.mutate((s) => { s.state.feedLogs = s.state.feedLogs.filter((f) => f.id !== id); });
  }

  async saveDiaper(input: DiaperInput) {
    this.mutate((s) => {
      const a = this.actor(s);
      const nowIso = this.now().toISOString();
      const existing = input.id ? s.state.diaperLogs.find((d) => d.id === input.id) : undefined;
      if (existing) {
        Object.assign(existing, { changedAt: input.changedAt, diaperType: input.diaperType, notes: input.notes ?? '', updatedAt: nowIso });
      } else {
        const rec: DiaperLog = {
          id: uid(), babyId: s.state.baby.id, createdBy: a.userId, createdByName: a.displayName,
          changedAt: input.changedAt, diaperType: input.diaperType, notes: input.notes ?? '',
          createdAt: nowIso, updatedAt: nowIso,
        };
        s.state.diaperLogs.unshift(rec);
        this.event(s, 'diaper_logged', `logged a ${input.diaperType} diaper`);
      }
      s.state.diaperLogs.sort((x, y) => y.changedAt.localeCompare(x.changedAt));
    });
  }

  async deleteDiaper(id: string) {
    this.mutate((s) => { s.state.diaperLogs = s.state.diaperLogs.filter((d) => d.id !== id); });
  }

  async savePump(input: PumpInput) {
    this.mutate((s) => {
      const a = this.actor(s);
      const nowIso = this.now().toISOString();
      let duration = input.durationSeconds ?? null;
      if (duration == null && input.endedAt) {
        duration = Math.max(0, Math.round((new Date(input.endedAt).getTime() - new Date(input.startedAt).getTime()) / 1000));
      }
      const leftMl = input.leftMl ?? null;
      const rightMl = input.rightMl ?? null;
      const totalMl = input.totalMl ?? (leftMl != null || rightMl != null ? (leftMl ?? 0) + (rightMl ?? 0) : null);
      const existing = input.id ? s.state.pumpLogs.find((p) => p.id === input.id) : undefined;
      if (existing) {
        Object.assign(existing, {
          startedAt: input.startedAt, endedAt: input.endedAt ?? null, durationSeconds: duration,
          leftMl, rightMl, totalMl, notes: input.notes ?? '', updatedAt: nowIso,
        });
      } else {
        const rec: PumpLog = {
          id: uid(), babyId: s.state.baby.id, createdBy: a.userId, createdByName: a.displayName,
          startedAt: input.startedAt, endedAt: input.endedAt ?? null, durationSeconds: duration,
          leftMl, rightMl, totalMl, notes: input.notes ?? '',
          createdAt: nowIso, updatedAt: nowIso,
        };
        s.state.pumpLogs.unshift(rec);
        this.event(s, 'pump_logged', 'logged a pump session');
      }
      s.state.pumpLogs.sort((x, y) => y.startedAt.localeCompare(x.startedAt));
    });
  }

  async deletePump(id: string) {
    this.mutate((s) => { s.state.pumpLogs = s.state.pumpLogs.filter((p) => p.id !== id); });
  }

  async photoUrl(path: string) { return this.photos()[path] ?? null; }

  async createInvitation(email?: string) {
    const token = randomToken();
    const expiresAt = new Date(this.now().getTime() + 72 * 3600_000).toISOString();
    this.mutate((s) => {
      s.state.invitations.forEach((i) => { if (!i.acceptedAt && !i.revokedAt) i.revokedAt = this.now().toISOString(); });
      const id = uid();
      s.state.invitations.unshift({ id, familyId: s.state.family.id, email: email || null, expiresAt, acceptedAt: null, revokedAt: null, createdAt: this.now().toISOString() });
      s.tokens[token] = { invitationId: id };
    });
    return { token, url: `${appRootUrl()}#/join?token=${token}`, expiresAt };
  }

  async revokeInvitation(id: string) {
    this.mutate((s) => { const i = s.state.invitations.find((x) => x.id === id); if (i && !i.acceptedAt) i.revokedAt = this.now().toISOString(); });
  }

  async checkInvitation(token: string): Promise<{ status: InvitationStatus; familyName: string | null }> {
    const s = this.read();
    const t = s.tokens[token];
    const inv = t && s.state.invitations.find((i) => i.id === t.invitationId);
    if (!inv) return { status: 'invalid', familyName: null };
    if (inv.revokedAt) return { status: 'revoked', familyName: null };
    if (inv.acceptedAt) return { status: 'used', familyName: null };
    if (new Date(inv.expiresAt) < this.now()) return { status: 'expired', familyName: null };
    return { status: 'valid', familyName: s.state.family.name };
  }

  async acceptInvitation(token: string) {
    const r = await this.checkInvitation(token);
    if (r.status !== 'valid') throw new Error(`This invitation is ${r.status}.`);
    this.mutate((s) => { const inv = s.state.invitations.find((i) => i.id === s.tokens[token].invitationId); if (inv) inv.acceptedAt = this.now().toISOString(); });
  }

  async submitFeedback(input: Parameters<Repository['submitFeedback']>[0]) {
    this.mutate((s) => { s.feedback.unshift({ feature: input.feature, rating: input.rating, feedback: input.feedback, bugDescription: input.bugDescription, createdAt: this.now().toISOString() }); });
  }

  async exportAll() {
    const s = this.read();
    return { app: 'Project YBAB', version: '5.0', mode: 'demo', exportedAt: this.now().toISOString(), ...s.state };
  }

  async deleteFamilyData() { this.reset(); return 'family_deleted'; }
  async isAdmin() { return true; }
  async adminOverview(): Promise<AdminOverview> {
    const s = this.read();
    return {
      families: 5, parents: 9, babies: 5, feedbackCount: s.feedback.length + 3, eventsLast7Days: s.state.events.length + 41, activeFamiliesLast7Days: 4,
      betaAccess: s.beta,
      feedback: [...(s.feedback as AdminOverview['feedback']), { feature: 'Stages timeline', rating: 5, feedback: 'Love the YOU ARE HERE card.', bugDescription: '', createdAt: this.now().toISOString() }],
      versions: s.versions,
    };
  }
  async adminSetBetaAccess(email: string, status: 'invited' | 'approved' | 'revoked') {
    this.mutate((s) => {
      const e = s.beta.find((b) => b.email === email.toLowerCase());
      if (e) e.status = status; else s.beta.unshift({ email: email.toLowerCase(), status, createdAt: this.now().toISOString() });
    });
  }
  async adminPublishVersion(version: string, notes: string) {
    this.mutate((s) => { s.versions.unshift({ version, notes, publishedAt: this.now().toISOString() }); });
  }

  subscribe(onChange: () => void) {
    const h = (e: StorageEvent) => { if (e.key === DEMO_KEY) onChange(); };
    window.addEventListener('storage', h);
    return () => window.removeEventListener('storage', h);
  }
}

export function todayISO() { return toISODate(new Date()); }

async function downscaleToDataUrl(file: File, max = 900): Promise<string> {
  const url = URL.createObjectURL(file);
  try {
    const img = await new Promise<HTMLImageElement>((res, rej) => { const i = new Image(); i.onload = () => res(i); i.onerror = rej; i.src = url; });
    const scale = Math.min(1, max / Math.max(img.width, img.height));
    const c = document.createElement('canvas');
    c.width = Math.round(img.width * scale); c.height = Math.round(img.height * scale);
    c.getContext('2d')?.drawImage(img, 0, 0, c.width, c.height);
    return c.toDataURL('image/jpeg', 0.8);
  } finally { URL.revokeObjectURL(url); }
}
