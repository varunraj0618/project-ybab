import { useState } from 'react';
import { useNavigate } from 'react-router-dom';
import { Sparkles, LogIn, UserPlus, Users } from 'lucide-react';
import { motion, useReducedMotion } from 'motion/react';
import { useApp } from '../features/data/AppProvider';
import { Illustration, ErrorNote } from '../components/ui';
import { env, APP_TAGLINE, APP_VERSION, APP_EDITION } from '../lib/env';
import { takeAuthError } from '../features/auth/authRedirect';

export function WelcomePage() {
  const { enterDemo } = useApp();
  const nav = useNavigate();
  const reduce = useReducedMotion();
  const [authError] = useState(() => takeAuthError());

  const startDemo = () => { enterDemo(); nav('/'); };

  return (
    <div className="relative min-h-screen overflow-hidden">
      <div className="ambient" aria-hidden />
      <div className="page flex min-h-screen flex-col !pb-[calc(env(safe-area-inset-bottom)+24px)]">
        <div className="flex items-center justify-between">
          <span className="text-[15px] font-bold tracking-tight">Project YBAB</span>
          <span className="chip">v{APP_VERSION} · {APP_EDITION}</span>
        </div>
        <div className="relative mx-auto mt-8 flex h-[230px] w-[230px] items-center justify-center">
          <div className="absolute inset-0 rounded-full bg-lavender/20 blur-3xl" aria-hidden />
          <motion.div animate={reduce ? undefined : { y: [0, -8, 0] }} transition={{ duration: 5, repeat: Infinity, ease: 'easeInOut' }}>
            <Illustration name="teddy" size={200} />
          </motion.div>
          <Illustration name="moon" size={64} decorative className="absolute -left-2 top-2 opacity-90" />
          <Illustration name="stars" size={48} decorative className="absolute -right-1 top-10" />
        </div>
        <h1 className="mt-6 text-[40px] font-bold leading-[1.02] tracking-tight text-ivory">{APP_TAGLINE.split('. ')[0]}.<br /><span className="text-lavender">{APP_TAGLINE.split('. ')[1]}</span></h1>
        <p className="body mt-3">A calm, private companion for your baby’s first year — what’s happening this week, what to watch for, how to play, and when to call the doctor. Built for two parents, together.</p>
        {authError && <div className="mt-4"><ErrorNote message={authError} /></div>}
        <div className="mt-auto space-y-3 pt-8">
          <button className="btn-primary w-full" onClick={() => nav(env.cloudConfigured ? '/auth/signup' : '/auth/signup')}><UserPlus size={18} /> Create family account</button>
          <button className="btn-glass w-full" onClick={() => nav('/auth/signin')}><LogIn size={18} /> Sign in</button>
          <button className="btn-glass w-full" onClick={() => nav('/join')}><Users size={18} /> Join your partner’s family</button>
          <button className="btn-ghost w-full" onClick={startDemo}><Sparkles size={18} /> Explore demo</button>
          {!env.cloudConfigured && <p className="text-center text-[12px] text-mist">Cloud sync isn’t configured on this build yet, so accounts are unavailable. The demo works fully on this device.</p>}
        </div>
      </div>
    </div>
  );
}
