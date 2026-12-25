import { StrictMode } from 'react';
import { createRoot } from 'react-dom/client';
import { HashRouter } from 'react-router-dom';
import { MotionConfig } from 'motion/react';
import './styles/index.css';
import App from './App';
import { AppProvider } from './features/data/AppProvider';
import { ErrorBoundary } from './components/ErrorBoundary';
import { captureAuthRedirectError } from './features/auth/authRedirect';

captureAuthRedirectError();

createRoot(document.getElementById('root')!).render(
  <StrictMode>
    <ErrorBoundary>
      <MotionConfig reducedMotion="user">
        <HashRouter>
          <AppProvider>
            <App />
          </AppProvider>
        </HashRouter>
      </MotionConfig>
    </ErrorBoundary>
  </StrictMode>,
);

if ('serviceWorker' in navigator && import.meta.env.PROD) {
  window.addEventListener('load', () => {
    navigator.serviceWorker.register(`${import.meta.env.BASE_URL}sw.js`, { scope: import.meta.env.BASE_URL }).catch(() => {});
  });
}
