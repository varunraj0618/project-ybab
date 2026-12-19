import { useEffect, useState, type FormEvent } from 'react';
import { Link, useNavigate, useSearchParams } from 'react-router-dom';
import { useApp } from '../features/data/AppProvider';
import { env } from '../lib/env';
import { Illustration, PageHeader, ErrorNote } from '../components/ui';
import { isValidEmail, sendMagicLink } from '../features/auth/magicLink';
import { isValidPassword, signInWithPassword, signUpWithPassword } from '../features/auth/password';
import { PENDING_INVITE_KEY } from '../features/auth/authRedirect';
import { isValidTokenFormat } from '../lib/ids';
import { LocalRepository } from '../features/data/localRepository';
import { SupabaseRepository } from '../features/data/supabaseRepository';
import { getSupabase } from '../lib/supabase';
import type { InvitationStatus } from '../features/data/repository';
import { friendlyError } from '../features/data/repository';
import type { ParentRole } from '../types';

const roles: ParentRole[] = ['Dad', 'Mom', 'Guardian', 'Caregiver'];

export function JoinPage() {
  const [params] = useSearchParams();
  const token = params.get('token') || '';
  const { status, run, enterDemo } = useApp();
  const nav = useNavigate();
  const [info, setInfo] = useState<{ status: InvitationStatus; familyName: string | null } | null>(null);
  const [name, setName] = useState('');
  const [role, setRole] = useState<ParentRole>('Mom');
  const [email, setEmail] = useState('');
  const [password, setPassword] = useState('');
  const [authMethod, setAuthMethod] = useState<'password' | 'magic'>('password');
  const [sent, setSent] = useState(false);
  const [confirmNeeded, setConfirmNeeded] = useState(false);
  const [busy, setBusy] = useState(false);
  const [error, setError] = useState<string | null>(null);

  useEffect(() => {
    if (!isValidTokenFormat(token)) { setInfo({ status: 'invalid', familyName: null }); return; }
    sessionStorage.setItem(PENDING_INVITE_KEY, token);
    const repo = env.cloudConfigured ? new SupabaseRepository(getSupabase(), 'pending') : new LocalRepository();
    repo.checkInvitation(token).then(setInfo).catch((e) => setError(friendlyError(e)));
  }, [token]);

  const accept = async (e: FormEvent) => {
    e.preventDefault();
    if (!name.trim()) { setError('Please enter your name.'); return; }
    setBusy(true); setError(null);
    try {
      await run((r) => r.acceptInvitation(token, name.trim(), role));
      sessionStorage.removeItem(PENDING_INVITE_KEY);
      nav('/');
    } catch (err) { setError((err as Error).message); } finally { setBusy(false); }
  };

  const requestLink = async (e: FormEvent) => {
    e.preventDefault();
    if (!isValidEmail(email)) { setError('Enter a valid email address.'); return; }
    setBusy(true); setError(null);
    try {
      sessionStorage.setItem(PENDING_INVITE_KEY, token);
      if (authMethod === 'magic') {
        await sendMagicLink(email, `/join?token=${token}`);
        setSent(true);
      } else {
        if (!isValidPassword(password)) { setError('Use a password of at least 8 characters.'); setBusy(false); return; }
        try {
          await signInWithPassword(email, password);
        } catch {
          const { needsConfirmation } = await signUpWithPassword(email, password);
          if (needsConfirmation) { setConfirmNeeded(true); setSent(true); }
        }
      }
    } catch (err) { setError(friendlyError(err)); } finally { setBusy(false); }
  };

  return (
    <div className="relative min-h-screen">
      <div className="ambient" aria-hidden />
      <div className="page">
        <PageHeader back="/welcome" eyebrow="Family invitation" title="Join your partner" />
        <div className="mb-4 flex justify-center"><Illustration name="heart" size={96} decorative /></div>
        {error && <div className="mb-3"><ErrorNote message={error} /></div>}
        {!isValidTokenFormat(token) || info?.status === 'invalid' ? (
          <div className="glass p-5"><p className="body">This invitation link isn’t valid. Ask your partner to send a new one from Family settings.</p></div>
        ) : info?.status === 'expired' ? (
          <div className="glass p-5"><p className="body">This invitation has expired. Ask your partner to create a new one — invitations last 72 hours.</p></div>
        ) : info?.status === 'used' || info?.status === 'revoked' ? (
          <div className="glass p-5"><p className="body">This invitation {info.status === 'used' ? 'was already used' : 'was revoked'}. Ask your partner for a new link.</p></div>
        ) : !info ? (
          <p className="body">Checking invitation…</p>
        ) : status === 'ready' ? (
          <div className="glass p-5"><p className="body">You’re already in a family workspace on this device.</p><Link to="/" className="btn-primary mt-4 block text-center">Go to Today</Link></div>
        ) : status === 'needs_onboarding' || status === 'loading' && env.cloudConfigured ? (
          // signed in, no family yet — or still loading; show accept form when needs_onboarding
          status === 'needs_onboarding' ? (
            <form onSubmit={accept} className="glass space-y-4 p-5">
              <p className="body">You’ve been invited to join <strong className="text-ivory">{info.familyName}</strong> as a co-parent, with the same access to {info.familyName ? 'your baby’s' : 'the'} records.</p>
              <div><label className="label" htmlFor="n">Your name</label><input id="n" className="input" required value={name} onChange={(e) => setName(e.target.value)} maxLength={60} /></div>
              <fieldset>
                <legend className="label">Your role</legend>
                <div className="grid grid-cols-2 gap-2">{roles.map((r) => <button key={r} type="button" onClick={() => setRole(r)} className={`min-h-[44px] rounded-2xl border text-[14px] font-semibold ${role === r ? 'border-lavender bg-lavender text-night' : 'border-white/15 text-ivory'}`}>{r}</button>)}</div>
              </fieldset>
              <button className="btn-primary w-full" disabled={busy}>{busy ? 'Joining…' : 'Join family'}</button>
            </form>
          ) : <p className="body">Loading…</p>
        ) : !env.cloudConfigured ? (
          <div className="glass space-y-3 p-5">
            <p className="body">This invitation is for the live family cloud. This build is running in demo mode, so you can explore a fictional sample family instead.</p>
            <button className="btn-primary w-full" onClick={() => { enterDemo(); nav('/'); }}>Explore demo</button>
          </div>
        ) : sent ? (
          <div className="glass p-5 text-center"><h2 className="h-title">Check your email</h2><p className="body mt-2">{confirmNeeded ? `Confirm ${email}, then sign in with your password to finish joining ${info.familyName}.` : `Open the link we sent to ${email} on this phone to finish joining ${info.familyName}.`}</p></div>
        ) : (
          <form onSubmit={requestLink} className="glass space-y-4 p-5">
            <p className="body">You’ve been invited to join <strong className="text-ivory">{info.familyName ?? 'a family'}</strong> as a co-parent. Sign in with the email your partner invited, then we’ll add you.</p>
            <div className="flex rounded-full border border-white/10 p-0.5 text-[13px] font-semibold">
              <button type="button" className={`flex-1 rounded-full py-2 ${authMethod === 'password' ? 'bg-lavender text-night' : 'text-mist'}`} onClick={() => setAuthMethod('password')}>Email & password</button>
              <button type="button" className={`flex-1 rounded-full py-2 ${authMethod === 'magic' ? 'bg-lavender text-night' : 'text-mist'}`} onClick={() => setAuthMethod('magic')}>Magic link</button>
            </div>
            <div><label className="label" htmlFor="e">Your email</label><input id="e" className="input" type="email" required value={email} onChange={(e) => setEmail(e.target.value)} /></div>
            {authMethod === 'password' && <div><label className="label" htmlFor="jp">Password</label><input id="jp" className="input" type="password" autoComplete="current-password" required minLength={8} value={password} onChange={(e) => setPassword(e.target.value)} /></div>}
            <button className="btn-primary w-full" disabled={busy}>{busy ? 'Please wait…' : authMethod === 'magic' ? 'Email me a sign-in link' : 'Continue'}</button>
          </form>
        )}
      </div>
    </div>
  );
}
