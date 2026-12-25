import { createContext, useCallback, useContext, useEffect, useMemo, useRef, useState, type ReactNode } from 'react';
import type { FamilyState } from '../../types';
import type { Repository } from './repository';
import { friendlyError } from './repository';
import { LocalRepository } from './localRepository';
import { env } from '../../lib/env';
import { getSupabase } from '../../lib/supabase';
import { SupabaseRepository } from './supabaseRepository';
import { calculateAge, type BabyAge } from '../../lib/age';

export type AppStatus = 'loading' | 'signed_out' | 'needs_onboarding' | 'ready' | 'error';
const SESSION_MODE_KEY = 'ybab.mode';

interface AppContextValue {
  status: AppStatus;
  mode: 'demo' | 'cloud' | null;
  repo: Repository | null;
  state: FamilyState | null;
  error: string | null;
  email: string | null;
  refresh: () => Promise<void>;
  run: <T>(fn: (repo: Repository) => Promise<T>) => Promise<T>;
  enterDemo: () => void;
  signOut: () => Promise<void>;
}

const Ctx = createContext<AppContextValue | null>(null);

export function AppProvider({ children }: { children: ReactNode }) {
  const [mode, setMode] = useState<'demo' | 'cloud' | null>(() => (localStorage.getItem(SESSION_MODE_KEY) === 'demo' ? 'demo' : env.cloudConfigured ? 'cloud' : null));
  const [status, setStatus] = useState<AppStatus>('loading');
  const [state, setState] = useState<FamilyState | null>(null);
  const [error, setError] = useState<string | null>(null);
  const [email, setEmail] = useState<string | null>(null);
  const [userId, setUserId] = useState<string | null>(null);
  const reqId = useRef(0);

  const repo = useMemo<Repository | null>(() => {
    if (mode === 'demo') return new LocalRepository();
    if (mode === 'cloud' && userId) return new SupabaseRepository(getSupabase(), userId);
    return null;
  }, [mode, userId]);

  // Cloud auth session tracking
  useEffect(() => {
    if (mode !== 'cloud') return;
    const sb = getSupabase();
    let active = true;
    sb.auth.getSession().then(({ data }) => {
      if (!active) return;
      setUserId(data.session?.user.id ?? null);
      setEmail(data.session?.user.email ?? null);
      if (!data.session) setStatus('signed_out');
    });
    const { data: sub } = sb.auth.onAuthStateChange((_evt, session) => {
      setUserId(session?.user.id ?? null);
      setEmail(session?.user.email ?? null);
      if (!session) { setState(null); setStatus('signed_out'); }
    });
    return () => { active = false; sub.subscription.unsubscribe(); };
  }, [mode]);

  useEffect(() => { if (mode === null) setStatus('signed_out'); }, [mode]);

  const refresh = useCallback(async () => {
    if (!repo) return;
    const id = ++reqId.current;
    try {
      const s = await repo.load();
      if (id !== reqId.current) return;
      setState(s);
      setError(null);
      setStatus(s ? 'ready' : 'needs_onboarding');
    } catch (e) {
      if (id !== reqId.current) return;
      setError(friendlyError(e));
      setStatus('error');
    }
  }, [repo]);

  useEffect(() => {
    if (!repo) return;
    setStatus((s) => (s === 'ready' ? s : 'loading'));
    void refresh();
    let t: ReturnType<typeof setTimeout> | undefined;
    const unsub = repo.subscribe(() => { clearTimeout(t); t = setTimeout(() => void refresh(), 250); });
    return () => { clearTimeout(t); unsub(); };
  }, [repo, refresh]);

  const run = useCallback(async <T,>(fn: (r: Repository) => Promise<T>) => {
    if (!repo) throw new Error('Not signed in');
    try {
      const out = await fn(repo);
      await refresh();
      return out;
    } catch (e) {
      throw new Error(friendlyError(e));
    }
  }, [repo, refresh]);

  const enterDemo = useCallback(() => {
    localStorage.setItem(SESSION_MODE_KEY, 'demo');
    setStatus('loading');
    setMode('demo');
  }, []);

  const signOut = useCallback(async () => {
    if (mode === 'cloud') await getSupabase().auth.signOut();
    localStorage.removeItem(SESSION_MODE_KEY);
    setState(null);
    setMode(env.cloudConfigured ? 'cloud' : null);
    setStatus('signed_out');
  }, [mode]);

  const value = useMemo(() => ({ status, mode, repo, state, error, email, refresh, run, enterDemo, signOut }), [status, mode, repo, state, error, email, refresh, run, enterDemo, signOut]);
  return <Ctx.Provider value={value}>{children}</Ctx.Provider>;
}

export function useApp() {
  const v = useContext(Ctx);
  if (!v) throw new Error('useApp must be used inside AppProvider');
  return v;
}

/** The loaded family state (only use on screens behind the ready guard). */
export function useFamily(): FamilyState & { age: BabyAge } {
  const { state } = useApp();
  if (!state) throw new Error('Family state not loaded');
  const age = calculateAge(state.baby.dateOfBirth, new Date(), state.baby.dueDate, state.baby.useCorrectedAge);
  return { ...state, age };
}
