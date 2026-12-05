import { Navigate, Route, Routes } from 'react-router-dom';
import type { ReactNode } from 'react';
import { useApp } from './features/data/AppProvider';
import { AppLayout } from './layouts/AppLayout';
import { LoadingScreen, ErrorNote } from './components/ui';
import { WelcomePage } from './pages/WelcomePage';
import { TodayPage } from './pages/TodayPage';
import { StagesPage } from './pages/StagesPage';
import { WeekDetailPage } from './pages/WeekDetailPage';
import { Placeholder } from './pages/Placeholder';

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
    <Routes>
      <Route path="/welcome" element={<WelcomePage />} />
      <Route path="/auth/:mode" element={<Placeholder title="Sign in" />} />
      <Route path="/join" element={<Placeholder title="Join family" />} />
      <Route path="/onboarding" element={<Placeholder title="Onboarding" />} />
      <Route element={<RequireFamily><AppLayout /></RequireFamily>}>
        <Route index element={<TodayPage />} />
        <Route path="stages" element={<StagesPage />} />
        <Route path="stages/:week" element={<WeekDetailPage />} />
        <Route path="tracking" element={<Placeholder title="Tracking" />} />
        <Route path="journal" element={<Placeholder title="Magic Memories" />} />
        <Route path="*" element={<Navigate to="/" replace />} />
      </Route>
    </Routes>
  );
}
