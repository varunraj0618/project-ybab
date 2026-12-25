import type {
  AdminOverview, CreatedInvitation, DiaperInput, FamilyState, FeedInput, FeedbackInput, JournalInput, ObservationStatus, OnboardingInput, ParentRole, Baby, PumpInput,
} from '../../types';

export type InvitationStatus = 'valid' | 'expired' | 'used' | 'revoked' | 'invalid';

/** Storage-agnostic data access. Implemented by the local demo repository and the Supabase repository. */
export interface Repository {
  readonly mode: 'demo' | 'cloud';
  load(): Promise<FamilyState | null>;
  createFamily(input: OnboardingInput): Promise<void>;
  updateBaby(patch: Partial<Pick<Baby, 'nickname' | 'dateOfBirth' | 'dueDate' | 'useCorrectedAge'>>): Promise<void>;
  updateProfile(patch: { displayName?: string; role?: ParentRole }): Promise<void>;
  setObservation(skillId: string, status: ObservationStatus, notes: string, observedOn: string | null): Promise<void>;
  setActivityDone(activityId: string, date: string, done: boolean, feedback?: string): Promise<void>;
  setLessonDone(lessonId: string, done: boolean): Promise<void>;
  saveJournal(entry: JournalInput, photo?: File | null, removePhoto?: boolean): Promise<void>;
  deleteJournal(id: string): Promise<void>;
  saveFeed(input: FeedInput): Promise<void>;
  deleteFeed(id: string): Promise<void>;
  saveDiaper(input: DiaperInput): Promise<void>;
  deleteDiaper(id: string): Promise<void>;
  savePump(input: PumpInput): Promise<void>;
  deletePump(id: string): Promise<void>;
  photoUrl(path: string): Promise<string | null>;
  createInvitation(email?: string): Promise<CreatedInvitation>;
  revokeInvitation(id: string): Promise<void>;
  checkInvitation(token: string): Promise<{ status: InvitationStatus; familyName: string | null }>;
  acceptInvitation(token: string, displayName: string, role: ParentRole): Promise<void>;
  submitFeedback(input: FeedbackInput): Promise<void>;
  exportAll(): Promise<Record<string, unknown>>;
  deleteFamilyData(): Promise<string>;
  isAdmin(): Promise<boolean>;
  adminOverview(): Promise<AdminOverview>;
  adminSetBetaAccess(email: string, status: 'invited' | 'approved' | 'revoked'): Promise<void>;
  adminPublishVersion(version: string, notes: string): Promise<void>;
  subscribe(onChange: () => void): () => void;
}

/** Turn backend/database errors into calm, human messages. */
export function friendlyError(e: unknown): string {
  const msg = e instanceof Error ? e.message : typeof e === 'object' && e && 'message' in e ? String((e as { message: unknown }).message) : String(e);
  if (/Failed to fetch|NetworkError|network/i.test(msg)) return 'We couldn’t reach the server. Check your connection and try again — nothing was lost.';
  if (/JWT|not signed in|session/i.test(msg)) return 'Your session has ended. Please sign in again.';
  if (/beta list/i.test(msg)) return 'This email isn’t on the private beta list yet. Ask the Little Bean admin to approve it.';
  if (/row-level security|permission|not allowed|42501/i.test(msg)) return 'You don’t have access to that. If this seems wrong, sign out and back in.';
  return msg || 'Something went wrong. Please try again.';
}
