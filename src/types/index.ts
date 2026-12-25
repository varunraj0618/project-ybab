export type ParentRole = 'Dad' | 'Mom' | 'Guardian' | 'Caregiver';
export type MemberRole = 'owner' | 'parent';
export type ObservationStatus = 'observed' | 'not_yet' | 'unsure';
export type IllustrationKey =
  | 'baby' | 'teddy' | 'bunny' | 'owl' | 'duckling' | 'elephant' | 'fox'
  | 'lion' | 'bird' | 'flower' | 'moon' | 'stars' | 'heart' | 'bottle';
export type Accent = 'lavender' | 'mint' | 'honey' | 'rose' | 'sky';

export interface Reference {
  id: string;
  title: string;
  publisher: string;
  url: string;
  kind: 'article' | 'milestones' | 'video';
  verifiedOn: string;
}

export type LessonCategory =
  | 'feeding' | 'digestion' | 'sleep' | 'physical' | 'vision-hearing'
  | 'emotional' | 'language' | 'skin' | 'safety' | 'wellbeing';

export interface ParentingLesson {
  id: string;
  title: string;
  category: LessonCategory;
  readMinutes: number;
  cover: IllustrationKey;
  accent: Accent;
  summary: string;
  explanation: string[];
  guidance: string[];
  safety: string[];
  references: string[];
}

export type PlayCategory = 'tummy-time' | 'face-to-face' | 'visual-tracking' | 'gentle-movement' | 'talk-sing' | 'skin-to-skin' | 'high-contrast';

export interface ActivityDefinition {
  id: string;
  title: string;
  category: PlayCategory;
  benefit: string;
  duration: string;
  steps: string[];
  safety: string[];
  illustration: IllustrationKey;
  accent: Accent;
}

export type SkillCategory = 'physical' | 'cognitive' | 'vision-hearing' | 'communication' | 'social-emotional' | 'fine-motor' | 'gross-motor';

export interface DevelopmentalSkill {
  id: string;
  name: string;
  category: SkillCategory;
  description: string;
  lookFor: string;
}

export interface WeekChallenge {
  title: string;
  description: string;
  whyItMayOccur: string;
  commonSigns: string[];
  steps: string[];
  avoid: string[];
  callPediatrician: string[];
  urgentSigns: string[];
}

export interface WeekSkill {
  skillId: string;
  name: string;
  whyItMatters: string;
  observe: string[];
  encourage: string[];
  visualCue: string;
  videoReferences: string[];
}

export interface CurriculumWeek {
  week: number;
  status: 'published' | 'planned';
  chapter: string;
  mascot: IllustrationKey;
  accent: Accent;
  intro: string;
  skill?: WeekSkill;
  challenge?: WeekChallenge;
  activityIds: string[];
  lessonIds: string[];
  references: string[];
}

export interface Profile {
  id: string;
  displayName: string;
  role: ParentRole;
}

export interface Family {
  id: string;
  name: string;
  createdAt: string;
}

export interface FamilyMember {
  userId: string;
  familyId: string;
  displayName: string;
  role: ParentRole;
  memberRole: MemberRole;
  joinedAt: string;
}

export interface Baby {
  id: string;
  familyId: string;
  nickname: string;
  dateOfBirth: string; // YYYY-MM-DD
  dueDate: string | null; // YYYY-MM-DD
  useCorrectedAge: boolean;
}

export interface Observation {
  id: string;
  babyId: string;
  skillId: string;
  status: ObservationStatus;
  observedOn: string | null;
  notes: string;
  recordedBy: string;
  recordedByName: string;
  updatedAt: string;
}

export interface ActivityCompletion {
  id: string;
  babyId: string;
  activityId: string;
  completedOn: string; // YYYY-MM-DD
  feedback: string;
  completedBy: string;
  completedByName: string;
  createdAt: string;
}

export interface LessonCompletion {
  id: string;
  babyId: string;
  lessonId: string;
  completedBy: string;
  completedByName: string;
  completedAt: string;
}

export type JournalCategory = 'first-smile' | 'first-coo' | 'first-head-lift' | 'first-eye-contact' | 'bonding' | 'observation' | 'custom';

export interface JournalEntry {
  id: string;
  babyId: string;
  category: JournalCategory;
  title: string;
  description: string;
  entryDate: string; // YYYY-MM-DD
  babyAgeDays: number;
  authorId: string;
  authorName: string;
  photoPath: string | null;
  createdAt: string;
  updatedAt: string;
}

export type FeedType =
  | 'breast_nursing_left'
  | 'breast_nursing_right'
  | 'breast_nursing_both'
  | 'breast_milk_bottle'
  | 'formula_bottle';

export type DiaperType = 'wet' | 'dirty' | 'mixed' | 'dry';
export type VolumeUnit = 'ml' | 'oz';
export type PumpSide = 'left' | 'right' | 'both';

export interface FeedLog {
  id: string;
  babyId: string;
  createdBy: string;
  createdByName: string;
  startedAt: string;
  endedAt: string | null;
  durationSeconds: number | null;
  feedType: FeedType;
  quantityMl: number | null;
  notes: string;
  createdAt: string;
  updatedAt: string;
}

export interface DiaperLog {
  id: string;
  babyId: string;
  createdBy: string;
  createdByName: string;
  changedAt: string;
  diaperType: DiaperType;
  notes: string;
  createdAt: string;
  updatedAt: string;
}

export interface FeedInput {
  id?: string;
  startedAt: string;
  endedAt?: string | null;
  durationSeconds?: number | null;
  feedType: FeedType;
  quantityMl?: number | null;
  notes?: string;
}

export interface DiaperInput {
  id?: string;
  changedAt: string;
  diaperType: DiaperType;
  notes?: string;
}

export interface PumpLog {
  id: string;
  babyId: string;
  createdBy: string;
  createdByName: string;
  startedAt: string;
  endedAt: string | null;
  durationSeconds: number | null;
  leftMl: number | null;
  rightMl: number | null;
  totalMl: number | null;
  notes: string;
  createdAt: string;
  updatedAt: string;
}

export interface PumpInput {
  id?: string;
  startedAt: string;
  endedAt?: string | null;
  durationSeconds?: number | null;
  leftMl?: number | null;
  rightMl?: number | null;
  totalMl?: number | null;
  notes?: string;
}

export type FamilyEventKind = 'activity_completed' | 'lesson_completed' | 'observation_recorded' | 'memory_added' | 'member_joined' | 'baby_updated' | 'feed_logged' | 'diaper_logged' | 'pump_logged';

export interface FamilyEvent {
  id: string;
  familyId: string;
  actorId: string;
  actorName: string;
  kind: FamilyEventKind;
  summary: string;
  createdAt: string;
}

export interface Invitation {
  id: string;
  familyId: string;
  email: string | null;
  expiresAt: string;
  acceptedAt: string | null;
  revokedAt: string | null;
  createdAt: string;
}

export interface FamilyState {
  profile: Profile;
  family: Family;
  members: FamilyMember[];
  baby: Baby;
  observations: Observation[];
  activityCompletions: ActivityCompletion[];
  lessonCompletions: LessonCompletion[];
  journal: JournalEntry[];
  feedLogs: FeedLog[];
  diaperLogs: DiaperLog[];
  pumpLogs: PumpLog[];
  events: FamilyEvent[];
  invitations: Invitation[];
}

export interface OnboardingInput {
  displayName: string;
  role: ParentRole;
  familyName: string;
  babyNickname: string;
  dateOfBirth: string;
  dueDate: string | null;
  useCorrectedAge: boolean;
}

export interface JournalInput {
  id?: string;
  category: JournalCategory;
  title: string;
  description: string;
  entryDate: string;
}

export interface FeedbackInput {
  feature: string;
  rating: number;
  feedback: string;
  bugDescription: string;
  screenshot?: File | null;
}

export interface CreatedInvitation {
  token: string;
  url: string;
  expiresAt: string;
}

export interface AdminOverview {
  families: number;
  parents: number;
  babies: number;
  feedbackCount: number;
  eventsLast7Days: number;
  activeFamiliesLast7Days: number;
  betaAccess: { email: string; status: 'invited' | 'approved' | 'revoked'; createdAt: string }[];
  feedback: { feature: string; rating: number; feedback: string; bugDescription: string; createdAt: string }[];
  versions: { version: string; notes: string; publishedAt: string }[];
}
