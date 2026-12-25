import { Share, PlusSquare, Smartphone, CheckCircle2 } from 'lucide-react';
import { PageHeader, GlassCard, Illustration } from '../components/ui';
import { appRootUrl } from '../lib/env';

const steps = [
  { icon: Smartphone, title: 'Open in Safari', body: 'On your iPhone, open the Little Bean link in Safari (not inside another app’s browser).' },
  { icon: Share, title: 'Tap Share', body: 'Tap the Share button — the square with an arrow pointing up — in Safari’s toolbar.' },
  { icon: PlusSquare, title: 'Add to Home Screen', body: 'Scroll down and tap “Add to Home Screen”. Keep the name “Little Bean” and tap Add.' },
  { icon: CheckCircle2, title: 'Open from your Home Screen', body: 'Tap the teddy bear icon. Little Bean opens full screen, like an app. Sign in once with your email link.' },
];

export function InstallPage() {
  const standalone = typeof window !== 'undefined' && (window.matchMedia?.('(display-mode: standalone)').matches || (navigator as Navigator & { standalone?: boolean }).standalone);
  return (
    <div className="relative min-h-screen">
      <div className="ambient" aria-hidden />
      <div className="page">
        <PageHeader back eyebrow="iPhone" title="Install Little Bean" />
        <div className="mb-4 flex justify-center"><Illustration name="teddy" size={112} decorative /></div>
        {standalone && <GlassCard className="mb-4 text-center text-mint">You’re already using the installed app. ✨</GlassCard>}
        <ol className="space-y-3">
          {steps.map((s, i) => (
            <li key={s.title} className="glass flex gap-4 p-4">
              <div className="flex h-11 w-11 shrink-0 items-center justify-center rounded-2xl bg-lavender/15 text-lavender"><s.icon size={22} aria-hidden /></div>
              <div><div className="text-[15px] font-semibold text-ivory">{i + 1}. {s.title}</div><p className="text-[14px] text-mist">{s.body}</p></div>
            </li>
          ))}
        </ol>
        <GlassCard className="mt-4">
          <div className="text-[14px] font-semibold text-ivory">Your link</div>
          <p className="mt-1 break-all text-[13px] text-lavender">{appRootUrl()}</p>
          <p className="mt-2 text-[12px] text-mist">Tip: open the sign-in email on the same iPhone. If the link opens in Safari instead of the installed app, sign in there once and then return to the Home Screen app — or request a new link from inside the installed app.</p>
        </GlassCard>
      </div>
    </div>
  );
}
