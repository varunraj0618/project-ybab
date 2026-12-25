import type { SupabaseClient, RealtimeChannel } from '@supabase/supabase-js';
import type { Repository, InvitationStatus } from './repository';
import type {
  AdminOverview, Baby, DiaperInput, DiaperType, FamilyState, FeedInput, FeedType, FeedbackInput, JournalInput, ObservationStatus, OnboardingInput, ParentRole, FamilyEventKind, JournalCategory, PumpInput,
} from '../../types';
import { appRootUrl } from '../../lib/env';
import { calculateAge } from '../../lib/age';
import { uid } from '../../lib/ids';

type Row = Record<string, unknown>;
const s = (v: unknown) => (v == null ? '' : String(v));
const sn = (v: unknown) => (v == null ? null : String(v));

function check<T>(res: { data: T; error: { message: string } | null }): T {
  if (res.error) throw new Error(res.error.message);
  return res.data;
}

/**
 * Supabase-backed repository. All reads/writes go through the anon key + the user's JWT,
 * so Row Level Security in Postgres is the source of truth for authorization.
 */
export class SupabaseRepository implements Repository {
  readonly mode = 'cloud' as const;
  private familyId: string | null = null;
  private babyId: string | null = null;
  private dob: string | null = null;

  constructor(private sb: SupabaseClient, private userId: string) {}

  async load(): Promise<FamilyState | null> {
    const membership = check(await this.sb.from('family_members').select('family_id').eq('user_id', this.userId).order('joined_at').limit(1));
    if (!membership || membership.length === 0) return null;
    const familyId = String((membership[0] as Row).family_id);
    this.familyId = familyId;

    const [fam, members, babies, obs, acts, lessons, journal, attachments, events, invites, feeds, diapers, pumps] = await Promise.all([
      this.sb.from('families').select('id,name,created_at').eq('id', familyId).single(),
      this.sb.from('family_members').select('user_id,family_id,member_role,joined_at,profiles(display_name,role)').eq('family_id', familyId),
      this.sb.from('baby_profiles').select('*').eq('family_id', familyId).order('created_at').limit(1),
      this.sb.from('developmental_observations').select('*').eq('family_id', familyId),
      this.sb.from('activity_completions').select('*').eq('family_id', familyId).order('completed_on', { ascending: false }).limit(500),
      this.sb.from('lesson_completions').select('*').eq('family_id', familyId),
      this.sb.from('journal_entries').select('*').eq('family_id', familyId).order('entry_date', { ascending: false }),
      this.sb.from('journal_attachments').select('journal_entry_id,storage_path').eq('family_id', familyId),
      this.sb.from('family_activity_events').select('*').eq('family_id', familyId).order('created_at', { ascending: false }).limit(50),
      this.sb.from('family_invitations').select('id,family_id,email,expires_at,accepted_at,revoked_at,created_at').eq('family_id', familyId).order('created_at', { ascending: false }).limit(10),
      this.sb.from('feed_logs').select('*').eq('family_id', familyId).order('started_at', { ascending: false }).limit(1000),
      this.sb.from('diaper_logs').select('*').eq('family_id', familyId).order('changed_at', { ascending: false }).limit(1000),
      this.sb.from('pump_logs').select('*').eq('family_id', familyId).order('started_at', { ascending: false }).limit(1000),
    ]);
    const f = check(fam) as Row;
    const memberRows = (check(members) ?? []) as Row[];
    const babyRows = (check(babies) ?? []) as Row[];
    if (babyRows.length === 0) return null;
    const b = babyRows[0];
    this.babyId = String(b.id);
    this.dob = String(b.date_of_birth);

    const nameOf = new Map<string, string>();
    const mapped = memberRows.map((m) => {
      const p = (Array.isArray(m.profiles) ? m.profiles[0] : m.profiles) as Row | null;
      nameOf.set(String(m.user_id), s(p?.display_name) || 'Parent');
      return { userId: String(m.user_id), familyId, displayName: s(p?.display_name) || 'Parent', role: (s(p?.role) || 'Caregiver') as ParentRole, memberRole: m.member_role as 'owner' | 'parent', joinedAt: s(m.joined_at) };
    });
    const me = mapped.find((m) => m.userId === this.userId);
    const photoByEntry = new Map(((check(attachments) ?? []) as Row[]).map((a) => [String(a.journal_entry_id), String(a.storage_path)]));
    const who = (id: unknown) => nameOf.get(String(id)) ?? 'A parent';

    return {
      profile: { id: this.userId, displayName: me?.displayName ?? 'Parent', role: me?.role ?? 'Caregiver' },
      family: { id: familyId, name: s(f.name), createdAt: s(f.created_at) },
      members: mapped,
      baby: { id: String(b.id), familyId, nickname: s(b.nickname), dateOfBirth: s(b.date_of_birth), dueDate: sn(b.due_date), useCorrectedAge: Boolean(b.use_corrected_age) },
      observations: ((check(obs) ?? []) as Row[]).map((o) => ({ id: s(o.id), babyId: s(o.baby_id), skillId: s(o.skill_slug), status: o.status as ObservationStatus, observedOn: sn(o.observed_on), notes: s(o.notes), recordedBy: s(o.recorded_by), recordedByName: who(o.recorded_by), updatedAt: s(o.updated_at) })),
      activityCompletions: ((check(acts) ?? []) as Row[]).map((a) => ({ id: s(a.id), babyId: s(a.baby_id), activityId: s(a.activity_slug), completedOn: s(a.completed_on), feedback: s(a.feedback), completedBy: s(a.completed_by), completedByName: who(a.completed_by), createdAt: s(a.created_at) })),
      lessonCompletions: ((check(lessons) ?? []) as Row[]).map((l) => ({ id: s(l.id), babyId: s(l.baby_id), lessonId: s(l.lesson_slug), completedBy: s(l.completed_by), completedByName: who(l.completed_by), completedAt: s(l.completed_at) })),
      journal: ((check(journal) ?? []) as Row[]).map((j) => ({ id: s(j.id), babyId: s(j.baby_id), category: j.category as JournalCategory, title: s(j.title), description: s(j.description), entryDate: s(j.entry_date), babyAgeDays: Number(j.baby_age_days ?? 0), authorId: s(j.author_id), authorName: who(j.author_id), photoPath: photoByEntry.get(s(j.id)) ?? null, createdAt: s(j.created_at), updatedAt: s(j.updated_at) })),
      feedLogs: ((check(feeds) ?? []) as Row[]).map((f) => ({
        id: s(f.id), babyId: s(f.baby_id), createdBy: s(f.created_by), createdByName: who(f.created_by),
        startedAt: s(f.started_at), endedAt: sn(f.ended_at), durationSeconds: f.duration_seconds == null ? null : Number(f.duration_seconds),
        feedType: f.feed_type as FeedType, quantityMl: f.quantity_ml == null ? null : Number(f.quantity_ml),
        notes: s(f.notes), createdAt: s(f.created_at), updatedAt: s(f.updated_at),
      })),
      diaperLogs: ((check(diapers) ?? []) as Row[]).map((d) => ({
        id: s(d.id), babyId: s(d.baby_id), createdBy: s(d.created_by), createdByName: who(d.created_by),
        changedAt: s(d.changed_at), diaperType: d.diaper_type as DiaperType, notes: s(d.notes),
        createdAt: s(d.created_at), updatedAt: s(d.updated_at),
      })),
      pumpLogs: ((check(pumps) ?? []) as Row[]).map((p) => ({
        id: s(p.id), babyId: s(p.baby_id), createdBy: s(p.created_by), createdByName: who(p.created_by),
        startedAt: s(p.started_at), endedAt: sn(p.ended_at), durationSeconds: p.duration_seconds == null ? null : Number(p.duration_seconds),
        leftMl: p.left_ml == null ? null : Number(p.left_ml), rightMl: p.right_ml == null ? null : Number(p.right_ml),
        totalMl: p.total_ml == null ? null : Number(p.total_ml), notes: s(p.notes),
        createdAt: s(p.created_at), updatedAt: s(p.updated_at),
      })),
      events: ((check(events) ?? []) as Row[]).map((e) => ({ id: s(e.id), familyId, actorId: s(e.actor_id), actorName: who(e.actor_id), kind: e.kind as FamilyEventKind, summary: s(e.summary), createdAt: s(e.created_at) })),
      invitations: ((check(invites) ?? []) as Row[]).map((i) => ({ id: s(i.id), familyId, email: sn(i.email), expiresAt: s(i.expires_at), acceptedAt: sn(i.accepted_at), revokedAt: sn(i.revoked_at), createdAt: s(i.created_at) })),
    };
  }

  private ids() {
    if (!this.familyId || !this.babyId) throw new Error('Family not loaded yet');
    return { family_id: this.familyId, baby_id: this.babyId };
  }

  async createFamily(i: OnboardingInput) {
    check(await this.sb.rpc('create_family_with_baby', {
      p_display_name: i.displayName, p_role: i.role, p_family_name: i.familyName, p_baby_nickname: i.babyNickname,
      p_date_of_birth: i.dateOfBirth, p_due_date: i.dueDate, p_use_corrected_age: i.useCorrectedAge,
    }));
  }

  async updateBaby(patch: Partial<Pick<Baby, 'nickname' | 'dateOfBirth' | 'dueDate' | 'useCorrectedAge'>>) {
    const row: Row = {};
    if (patch.nickname !== undefined) row.nickname = patch.nickname;
    if (patch.dateOfBirth !== undefined) row.date_of_birth = patch.dateOfBirth;
    if (patch.dueDate !== undefined) row.due_date = patch.dueDate;
    if (patch.useCorrectedAge !== undefined) row.use_corrected_age = patch.useCorrectedAge;
    check(await this.sb.from('baby_profiles').update(row).eq('id', this.ids().baby_id));
  }

  async updateProfile(patch: { displayName?: string; role?: ParentRole }) {
    const row: Row = {};
    if (patch.displayName) row.display_name = patch.displayName;
    if (patch.role) row.role = patch.role;
    check(await this.sb.from('profiles').update(row).eq('id', this.userId));
  }

  async setObservation(skillId: string, status: ObservationStatus, notes: string, observedOn: string | null) {
    // Upsert on (baby_id, skill_slug): simultaneous edits by both parents converge on a single row.
    check(await this.sb.from('developmental_observations').upsert({ ...this.ids(), skill_slug: skillId, status, notes, observed_on: observedOn }, { onConflict: 'baby_id,skill_slug' }));
  }

  async setActivityDone(activityId: string, date: string, done: boolean, feedback = '') {
    if (done) {
      check(await this.sb.from('activity_completions').upsert({ ...this.ids(), activity_slug: activityId, completed_on: date, feedback }, { onConflict: 'baby_id,activity_slug,completed_on', ignoreDuplicates: !feedback }));
    } else {
      check(await this.sb.from('activity_completions').delete().eq('baby_id', this.ids().baby_id).eq('activity_slug', activityId).eq('completed_on', date));
    }
  }

  async setLessonDone(lessonId: string, done: boolean) {
    if (done) check(await this.sb.from('lesson_completions').upsert({ ...this.ids(), lesson_slug: lessonId }, { onConflict: 'baby_id,lesson_slug', ignoreDuplicates: true }));
    else check(await this.sb.from('lesson_completions').delete().eq('baby_id', this.ids().baby_id).eq('lesson_slug', lessonId));
  }

  async saveJournal(input: JournalInput, photo?: File | null, removePhoto?: boolean) {
    const ids = this.ids();
    const ageDays = this.dob ? calculateAge(this.dob, new Date(`${input.entryDate}T12:00:00`)).days : 0;
    const row = { ...ids, category: input.category, title: input.title, description: input.description, entry_date: input.entryDate, baby_age_days: ageDays };
    let entryId = input.id;
    if (entryId) check(await this.sb.from('journal_entries').update(row).eq('id', entryId));
    else entryId = String((check(await this.sb.from('journal_entries').insert(row).select('id').single()) as Row).id);

    if (removePhoto || photo) {
      const existing = (check(await this.sb.from('journal_attachments').select('id,storage_path').eq('journal_entry_id', entryId)) ?? []) as Row[];
      if (existing.length) {
        await this.sb.storage.from('family-photos').remove(existing.map((e) => String(e.storage_path)));
        check(await this.sb.from('journal_attachments').delete().eq('journal_entry_id', entryId));
      }
    }
    if (photo) {
      const ext = (photo.name.split('.').pop() || 'jpg').toLowerCase().replace(/[^a-z0-9]/g, '');
      const path = `${ids.family_id}/${entryId}/${uid()}.${ext}`;
      const up = await this.sb.storage.from('family-photos').upload(path, photo, { contentType: photo.type || 'image/jpeg', upsert: false, cacheControl: '3600' });
      if (up.error) throw new Error(up.error.message);
      check(await this.sb.from('journal_attachments').insert({ family_id: ids.family_id, journal_entry_id: entryId, storage_path: path, mime_type: photo.type || 'image/jpeg' }));
    }
  }

  async deleteJournal(id: string) {
    const att = (check(await this.sb.from('journal_attachments').select('storage_path').eq('journal_entry_id', id)) ?? []) as Row[];
    if (att.length) await this.sb.storage.from('family-photos').remove(att.map((a) => String(a.storage_path)));
    check(await this.sb.from('journal_entries').delete().eq('id', id));
  }

  async saveFeed(input: FeedInput) {
    const row = {
      ...this.ids(),
      started_at: input.startedAt,
      ended_at: input.endedAt ?? null,
      duration_seconds: input.durationSeconds ?? null,
      feed_type: input.feedType,
      quantity_ml: input.quantityMl ?? null,
      notes: input.notes ?? '',
    };
    if (input.id) check(await this.sb.from('feed_logs').update(row).eq('id', input.id));
    else check(await this.sb.from('feed_logs').insert(row));
  }

  async deleteFeed(id: string) {
    check(await this.sb.from('feed_logs').delete().eq('id', id));
  }

  async saveDiaper(input: DiaperInput) {
    const row = { ...this.ids(), changed_at: input.changedAt, diaper_type: input.diaperType, notes: input.notes ?? '' };
    if (input.id) check(await this.sb.from('diaper_logs').update(row).eq('id', input.id));
    else check(await this.sb.from('diaper_logs').insert(row));
  }

  async deleteDiaper(id: string) {
    check(await this.sb.from('diaper_logs').delete().eq('id', id));
  }

  async savePump(input: PumpInput) {
    const row = {
      ...this.ids(),
      started_at: input.startedAt,
      ended_at: input.endedAt ?? null,
      duration_seconds: input.durationSeconds ?? null,
      left_ml: input.leftMl ?? null,
      right_ml: input.rightMl ?? null,
      total_ml: input.totalMl ?? null,
      notes: input.notes ?? '',
    };
    if (input.id) check(await this.sb.from('pump_logs').update(row).eq('id', input.id));
    else check(await this.sb.from('pump_logs').insert(row));
  }

  async deletePump(id: string) {
    check(await this.sb.from('pump_logs').delete().eq('id', id));
  }

  /** Short-lived signed URL (10 minutes). Photos are never public. */
  async photoUrl(path: string) {
    const { data, error } = await this.sb.storage.from('family-photos').createSignedUrl(path, 600);
    return error ? null : data.signedUrl;
  }

  async createInvitation(email?: string) {
    const data = check(await this.sb.rpc('create_family_invitation', { p_family_id: this.ids().family_id, p_email: email || null, p_valid_hours: 72 })) as Row[] | Row;
    const r = (Array.isArray(data) ? data[0] : data) as Row;
    const token = String(r.token);
    return { token, url: `${appRootUrl()}#/join?token=${token}`, expiresAt: String(r.expires_at) };
  }

  async revokeInvitation(id: string) { check(await this.sb.rpc('revoke_family_invitation', { p_invitation_id: id })); }

  async checkInvitation(token: string) {
    const data = check(await this.sb.rpc('check_family_invitation', { p_token: token })) as Row[] | Row;
    const r = (Array.isArray(data) ? data[0] : data) as Row | undefined;
    return { status: (r?.status as InvitationStatus) ?? 'invalid', familyName: sn(r?.family_name) };
  }

  async acceptInvitation(token: string, displayName: string, role: ParentRole) {
    check(await this.sb.rpc('accept_family_invitation', { p_token: token, p_display_name: displayName, p_role: role }));
  }

  async submitFeedback(input: FeedbackInput) {
    let screenshot_path: string | null = null;
    if (input.screenshot) {
      const path = `${this.userId}/${uid()}.${(input.screenshot.name.split('.').pop() || 'png').toLowerCase()}`;
      const up = await this.sb.storage.from('beta-screenshots').upload(path, input.screenshot, { contentType: input.screenshot.type });
      if (up.error) throw new Error(up.error.message);
      screenshot_path = path;
    }
    check(await this.sb.from('beta_feedback').insert({ user_id: this.userId, feature: input.feature, rating: input.rating, feedback: input.feedback, bug_description: input.bugDescription, screenshot_path, app_version: '5.0' }));
  }

  async exportAll() {
    const state = await this.load();
    return { app: 'Project YBAB', version: '5.0', mode: 'cloud', exportedAt: new Date().toISOString(), note: 'Photos are referenced by storage path; download them from the Journal while signed in.', ...state };
  }

  async deleteFamilyData() {
    const st = await this.load();
    const owner = st?.members.find((m) => m.userId === this.userId)?.memberRole === 'owner';
    if (st && owner) {
      // Remove private photos first (Storage objects are not deleted by Postgres cascades).
      const paths = st.journal.map((j) => j.photoPath).filter((p): p is string => !!p);
      if (paths.length) await this.sb.storage.from('family-photos').remove(paths);
    }
    return String(check(await this.sb.rpc('delete_my_family_data')));
  }

  async isAdmin() {
    const { data, error } = await this.sb.rpc('is_app_admin');
    return !error && data === true;
  }
  async adminOverview() { return check(await this.sb.rpc('admin_overview')) as AdminOverview; }
  async adminSetBetaAccess(email: string, status: 'invited' | 'approved' | 'revoked') { check(await this.sb.rpc('admin_set_beta_access', { p_email: email, p_status: status })); }
  async adminPublishVersion(version: string, notes: string) { check(await this.sb.rpc('admin_publish_version', { p_version: version, p_notes: notes })); }

  subscribe(onChange: () => void) {
    if (!this.familyId) {
      // Load hasn't resolved yet; subscribe once it has.
      let unsub = () => {};
      let cancelled = false;
      const poll = setInterval(() => { if (this.familyId && !cancelled) { clearInterval(poll); unsub = this.subscribe(onChange); } }, 500);
      return () => { cancelled = true; clearInterval(poll); unsub(); };
    }
    const filter = `family_id=eq.${this.familyId}`;
    const ch: RealtimeChannel = this.sb.channel(`family-${this.familyId}`);
    for (const table of ['family_activity_events', 'developmental_observations', 'activity_completions', 'lesson_completions', 'journal_entries', 'baby_profiles', 'family_members', 'feed_logs', 'diaper_logs', 'pump_logs']) {
      ch.on('postgres_changes', { event: '*', schema: 'public', table, filter }, onChange);
    }
    ch.subscribe();
    return () => { void this.sb.removeChannel(ch); };
  }
}
