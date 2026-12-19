import { useState, type FormEvent } from 'react';
import { Link, useNavigate, useParams, useSearchParams } from 'react-router-dom';
import { Mail } from 'lucide-react';
import { env } from '../lib/env';
import { useApp } from '../features/data/AppProvider';
import { Illustration, PageHeader, ErrorNote, Disclaimer } from '../components/ui';
import { isValidEmail, sendMagicLink } from '../features/auth/magicLink';
import { isValidPassword, sendPasswordReset, signInWithPassword, signUpWithPassword } from '../features/auth/password';
import { PENDING_INVITE_KEY } from '../features/auth/authRedirect';
import { friendlyError } from '../features/data/repository';

type Method = 'password' | 'magic';

export function AuthPage() {
  const { mode } = useParams();
  const [params] = useSearchParams();
  const next = params.get('next') || (mode === 'signup' ? '/onboarding' : '/');
  const { enterDemo, status } = useApp();
  const nav = useNavigate();
  const [email, setEmail] = useState('');
  const [password, setPassword] = useState('');
  const [method, setMethod] = useState<Method>('password');
  const [sent, setSent] = useState<'magic' | 'reset' | 'confirm' | null>(null);
  const [busy, setBusy] = useState(false);
  const [error, setError] = useState<string | null>(null);
  const isSignup = mode === 'signup';

  const goNext = () => {
    const token = sessionStorage.getItem(PENDING_INVITE_KEY);
    nav(token ? `/join?token=${token}` : next);
  };

  const submit = async (e: FormEvent) => {
    e.preventDefault();
    if (!isValidEmail(email)) { setError('Enter a valid email address.'); return; }
    setBusy(true); setError(null);
    try {
      const token = sessionStorage.getItem(PENDING_INVITE_KEY);
      const dest = token ? `/join?token=${token}` : next;
      if (method === 'magic') {
        await sendMagicLink(email, dest);
        setSent('magic');
      } else if (isSignup) {
        if (!isValidPassword(password)) { setError('Use a password of at least 8 characters.'); setBusy(false); return; }
        const { needsConfirmation } = await signUpWithPassword(email, password);
        if (needsConfirmation) setSent('confirm');
        else goNext();
      } else {
        if (!password) { setError('Enter your password.'); setBusy(false); return; }
        await signInWithPassword(email, password);
        goNext();
      }
    } catch (err) { setError(friendlyError(err)); } finally { setBusy(false); }
  };

  const reset = async () => {
    if (!isValidEmail(email)) { setError('Enter your email first, then tap Forgot password.'); return; }
    setBusy(true); setError(null);
    try { await sendPasswordReset(email); setSent('reset'); }
    catch (err) { setError(friendlyError(err)); } finally { setBusy(false); }
  };

  return (
    <div className="relative min-h-screen">
      <div className="ambient" aria-hidden />
      <div className="page">
        <PageHeader back="/welcome" eyebrow={isSignup ? 'Create family account' : 'Welcome back'} title={isSignup ? 'Let’s get started' : 'Sign in'} />
        <div className="mx-auto mb-4 flex justify-center"><Illustration name="moon" size={96} decorative /></div>
        {!env.cloudConfigured ? (
          <div className="glass space-y-3 p-5">
            <p className="body">Cloud accounts aren’t configured on this build yet. The demo is fully usable on this device, with a fictional sample family.</p>
            <button className="btn-primary w-full" onClick={() => { enterDemo(); nav('/'); }}>Explore demo</button>
          </div>
        ) : sent ? (
          <div className="glass p-5 text-center">
            <Mail className="mx-auto text-lavender" size={28} />
            <h2 className="h-title mt-3">{sent === 'reset' ? 'Check your email' : sent === 'confirm' ? 'Confirm your email' : 'Check your email'}</h2>
            <p className="body mt-2">
              {sent === 'reset' && <>We sent a password reset link to <strong className="text-ivory">{email}</strong>.</>}
              {sent === 'confirm' && <>We sent a confirmation link to <strong className="text-ivory">{email}</strong>. After you confirm, sign in with your password on the web or in the iPhone app.</>}
              {sent === 'magic' && <>We sent a sign-in link to <strong className="text-ivory">{email}</strong>. Open it on this phone. The link expires and can only be used once.</>}
            </p>
            <button className="btn-ghost mt-4 w-full" onClick={() => setSent(null)}>Back</button>
          </div>
        ) : (
          <form onSubmit={submit} className="glass space-y-4 p-5">
            {error && <ErrorNote message={error} />}
            {status === 'ready' && <p className="text-[14px] text-mint">You’re already signed in.</p>}
            <div className="flex rounded-full border border-white/10 p-0.5 text-[13px] font-semibold">
              <button type="button" className={`flex-1 rounded-full py-2 ${method === 'password' ? 'bg-lavender text-night' : 'text-mist'}`} onClick={() => setMethod('password')}>Email & password</button>
              <button type="button" className={`flex-1 rounded-full py-2 ${method === 'magic' ? 'bg-lavender text-night' : 'text-mist'}`} onClick={() => setMethod('magic')}>Magic link</button>
            </div>
            <div>
              <label className="label" htmlFor="email">Email</label>
              <input id="email" className="input" type="email" autoComplete="email" inputMode="email" required value={email} onChange={(e) => setEmail(e.target.value)} placeholder="you@example.com" />
            </div>
            {method === 'password' && (
              <div>
                <label className="label" htmlFor="password">Password</label>
                <input id="password" className="input" type="password" autoComplete={isSignup ? 'new-password' : 'current-password'} required minLength={isSignup ? 8 : 1} value={password} onChange={(e) => setPassword(e.target.value)} />
              </div>
            )}
            <p className="text-[13px] text-mist">
              {method === 'password'
                ? <>Use the same email and password on the web and the iPhone app. By continuing you agree to the <Link to="/privacy" className="text-lavender">privacy notice</Link>.</>
                : <>We’ll email you a magic link — no password. By continuing you agree to the <Link to="/privacy" className="text-lavender">privacy notice</Link>.</>}
            </p>
            <button className="btn-primary w-full" disabled={busy}>
              {busy ? 'Please wait…' : method === 'magic' ? (isSignup ? 'Email me a sign-up link' : 'Email me a sign-in link') : (isSignup ? 'Create account' : 'Sign in')}
            </button>
            {method === 'password' && !isSignup && (
              <button type="button" className="btn-ghost w-full" disabled={busy} onClick={() => void reset()}>Forgot password</button>
            )}
          </form>
        )}
        <p className="mt-5 text-center text-[13px] text-mist">
          {isSignup ? <>Already have an account? <Link className="text-lavender" to="/auth/signin">Sign in</Link></> : <>New here? <Link className="text-lavender" to="/auth/signup">Create a family account</Link></>}
        </p>
        <Disclaimer className="mt-6" />
      </div>
    </div>
  );
}
