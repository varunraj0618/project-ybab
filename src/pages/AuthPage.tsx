import { useState, type FormEvent } from 'react';
import { Link, useNavigate, useParams, useSearchParams } from 'react-router-dom';
import { Mail } from 'lucide-react';
import { env } from '../lib/env';
import { useApp } from '../features/data/AppProvider';
import { Illustration, PageHeader, ErrorNote, Disclaimer } from '../components/ui';
import { isValidEmail, sendMagicLink } from '../features/auth/magicLink';
import { PENDING_INVITE_KEY } from '../features/auth/authRedirect';
import { friendlyError } from '../features/data/repository';

export function AuthPage() {
  const { mode } = useParams();
  const [params] = useSearchParams();
  const next = params.get('next') || (mode === 'signup' ? '/onboarding' : '/');
  const { enterDemo, status } = useApp();
  const nav = useNavigate();
  const [email, setEmail] = useState('');
  const [sent, setSent] = useState(false);
  const [busy, setBusy] = useState(false);
  const [error, setError] = useState<string | null>(null);
  const isSignup = mode === 'signup';

  const submit = async (e: FormEvent) => {
    e.preventDefault();
    if (!isValidEmail(email)) { setError('Enter a valid email address.'); return; }
    setBusy(true); setError(null);
    try {
      const token = sessionStorage.getItem(PENDING_INVITE_KEY);
      await sendMagicLink(email, token ? `/join?token=${token}` : next);
      setSent(true);
    } catch (err) { setError(friendlyError(err)); } finally { setBusy(false); }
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
            <h2 className="h-title mt-3">Check your email</h2>
            <p className="body mt-2">We sent a sign-in link to <strong className="text-ivory">{email}</strong>. Open it on this phone. The link expires and can only be used once.</p>
            <button className="btn-ghost mt-4 w-full" onClick={() => setSent(false)}>Use a different email</button>
          </div>
        ) : (
          <form onSubmit={submit} className="glass space-y-4 p-5">
            {error && <ErrorNote message={error} />}
            {status === 'ready' && <p className="text-[14px] text-mint">You’re already signed in.</p>}
            <div>
              <label className="label" htmlFor="email">Email</label>
              <input id="email" className="input" type="email" autoComplete="email" inputMode="email" required value={email} onChange={(e) => setEmail(e.target.value)} placeholder="you@example.com" />
            </div>
            <p className="text-[13px] text-mist">We’ll email you a magic link — no password. By continuing you agree to the <Link to="/privacy" className="text-lavender">privacy notice</Link>.</p>
            <button className="btn-primary w-full" disabled={busy}>{busy ? 'Sending…' : isSignup ? 'Email me a sign-up link' : 'Email me a sign-in link'}</button>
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
