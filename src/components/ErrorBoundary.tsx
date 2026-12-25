import { Component, type ReactNode } from 'react';

export class ErrorBoundary extends Component<{ children: ReactNode }, { error: Error | null }> {
  state = { error: null as Error | null };
  static getDerivedStateFromError(error: Error) { return { error }; }
  render() {
    if (!this.state.error) return this.props.children;
    return (
      <div className="page flex min-h-screen flex-col items-center justify-center text-center">
        <h1 className="h-title">Something went wrong</h1>
        <p className="body mt-2 max-w-sm">Your family records are safe. Reload the app to continue.</p>
        <button className="btn-primary mt-6" onClick={() => window.location.reload()}>Reload</button>
      </div>
    );
  }
}
