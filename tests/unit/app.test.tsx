import { describe, expect, it } from 'vitest';
import { render, screen } from '@testing-library/react';
import { HashRouter } from 'react-router-dom';
import App from '../../src/App';
import { AppProvider } from '../../src/features/data/AppProvider';

function renderAt(hash: string) {
  window.location.hash = hash;
  return render(<AppProvider><HashRouter><App /></HashRouter></AppProvider>);
}

describe('app shell (demo mode)', () => {
  it('shows the welcome screen when signed out', async () => {
    localStorage.clear();
    renderAt('#/');
    expect(await screen.findByText(/Little moments/i)).toBeInTheDocument();
  });
  it('renders the Today screen for the demo family', async () => {
    localStorage.clear();
    localStorage.setItem('ybab.mode', 'demo');
    renderAt('#/');
    expect(await screen.findByText(/Demo mode/i, {}, { timeout: 5000 })).toBeInTheDocument();
  });
  it('renders the health center with emergency signs first', async () => {
    localStorage.setItem('ybab.mode', 'demo');
    renderAt('#/health');
    expect(await screen.findByText(/Emergency signs come first/i, {}, { timeout: 5000 })).toBeInTheDocument();
  });
});
