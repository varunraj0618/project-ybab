import { lazy, Suspense, type ComponentType, type ReactNode } from 'react';
import { Navigate, Route, Routes } from 'react-router-dom';
import { useApp } from './features/data/AppProvider';
import { AppLayout } from './layouts/AppLayout';
import { LoadingScreen, ErrorNote } from './components/ui';
import { WelcomePage } from './pages/WelcomePage';
import { TodayPage } from './pages/TodayPage';

// Route-level code splitting: only Welcome + Today ship in the entry chunk.
function page<K extends string>(load: () => Promise<Record<K, ComponentType>>, name: K) {
  return lazy(() => load().then((m) => ({ default: m[name] })));
}

const AuthPage = page(() => import('./pages/AuthPage'), 'AuthPage');
const JoinPage = page(() => import('./pages/JoinPage'), 'JoinPage');
const OnboardingPage = page(() => import('./pages/OnboardingPage'), 'OnboardingPage');
const StagesPage = page(() => import('./pages/StagesPage'), 'StagesPage');
const WeekDetailPage = page(() => import('./pages/WeekDetailPage'), 'WeekDetailPage');
const TrackingPage = page(() => import('./pages/TrackingPage'), 'TrackingPage');
const TrackerPage = page(() => import('./pages/TrackerPage'), 'TrackerPage');
const JournalPage = page(() => import('./pages/JournalPage'), 'JournalPage');
const LessonPage = page(() => import('./pages/LessonPage'), 'LessonPage');
const LibraryPage = page(() => import('./pages/LibraryPage'), 'LibraryPage');
const PlayPage = page(() => import('./pages/PlayPage'), 'PlayPage');
const HealthPage = page(() => import('./pages/HealthPage'), 'HealthPage');
const HealthGuidePage = page(() => import('./pages/HealthPage'), 'HealthGuidePage');
const SymptomCheckPage = page(() => import('./pages/SymptomCheckPage'), 'SymptomCheckPage');
const FamilyPage = page(() => import('./pages/FamilyPage'), 'FamilyPage');
const InstallPage = page(() => import('./pages/InstallPage'), 'InstallPage');
const FeedbackPage = page(() => import('./pages/FeedbackPage'), 'FeedbackPage');
const AdminPage = page(() => import('./pages/AdminPage'), 'AdminPage');
const PrivacyPage = page(() => import('./pages/PrivacyPage'), 'PrivacyPage');

function RequireFamily({ children }: { children: ReactNode }) {
  const { status, error, refresh } = useApp();
  if (status === 'loading') return <LoadingScreen />;
  if (status === 'signed_out') return <Navigate to="/welcome" replace />;
  if (status === 'needs_onboarding') return <Navigate to="/onboarding" replace />;
  if (status === 'error') return <div className="page"><ErrorNote message={error ?? 'Could not load your family.'} onRetry={refresh} /></div>;
  return <>{children}</>;
}

export default function App() {
  return (
    <Suspense fallback={<LoadingScreen />}>
      <Routes>
        <Route path="/welcome" element={<WelcomePage />} />
        <Route path="/auth/:mode" element={<AuthPage />} />
        <Route path="/join" element={<JoinPage />} />
        <Route path="/onboarding" element={<OnboardingPage />} />
        <Route path="/privacy" element={<PrivacyPage />} />
        <Route path="/install" element={<InstallPage />} />
        <Route element={<RequireFamily><AppLayout /></RequireFamily>}>
          <Route index element={<TodayPage />} />
          <Route path="stages" element={<StagesPage />} />
          <Route path="stages/:week" element={<WeekDetailPage />} />
          <Route path="tracking" element={<TrackingPage />} />
          <Route path="tracker" element={<TrackerPage />} />
          <Route path="journal" element={<JournalPage />} />
          <Route path="library" element={<LibraryPage />} />
          <Route path="lessons/:id" element={<LessonPage />} />
          <Route path="play" element={<PlayPage />} />
          <Route path="health" element={<HealthPage />} />
          <Route path="health/check" element={<SymptomCheckPage />} />
          <Route path="health/:id" element={<HealthGuidePage />} />
          <Route path="family" element={<FamilyPage />} />
          <Route path="feedback" element={<FeedbackPage />} />
          <Route path="admin" element={<AdminPage />} />
          <Route path="*" element={<Navigate to="/" replace />} />
        </Route>
      </Routes>
    </Suspense>
  );
}
