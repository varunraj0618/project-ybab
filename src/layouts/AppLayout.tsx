import { NavLink, Outlet, Link, useLocation } from 'react-router-dom';
import { Home, Map, Activity, BookHeart, Users, Milk } from 'lucide-react';
import { motion } from 'motion/react';
import { useApp } from '../features/data/AppProvider';
import { cx } from '../components/ui';
import { useEffect } from 'react';

const tabs = [
  { to: '/', label: 'Today', icon: Home, end: true },
  { to: '/tracker', label: 'Tracker', icon: Milk },
  { to: '/stages', label: 'Stages', icon: Map },
  { to: '/tracking', label: 'Track', icon: Activity },
  { to: '/journal', label: 'Journal', icon: BookHeart },
];

export function TopBar() {
  const { state, mode } = useApp();
  const initial = state?.profile.displayName.slice(0, 1).toUpperCase() ?? '?';
  return (
    <div className="mb-4 flex items-center justify-between">
      <div className="flex items-center gap-2">
        <span className="text-[15px] font-bold tracking-tight text-ivory">YBAB</span>
        {mode === 'demo' && <span className="chip !py-0.5 text-honey" style={{ borderColor: '#F6D49E44', background: '#F6D49E14' }}>Demo</span>}
      </div>
      <Link to="/family" aria-label="Profile & family settings" className="glass flex h-11 w-11 items-center justify-center !rounded-full text-[15px] font-semibold text-lavender">
        {state ? initial : <Users size={18} />}
      </Link>
    </div>
  );
}

export function AppLayout() {
  const { mode } = useApp();
  const loc = useLocation();
  useEffect(() => { window.scrollTo({ top: 0 }); }, [loc.pathname]);
  return (
    <>
      <div className="ambient" aria-hidden />
      {mode === 'demo' && (
        <div className="no-print relative z-10 mx-auto max-w-[560px] px-4 pt-[calc(env(safe-area-inset-top)+6px)]">
          <div className="rounded-full border border-honey/30 bg-honey/10 px-3 py-1.5 text-center text-[12px] font-medium text-honey" role="status">
            Demo mode · fictional sample family stored only on this device
          </div>
        </div>
      )}
      <main id="main">
        <Outlet />
      </main>
      <nav className="dock-wrap no-print" aria-label="Primary">
        <div className="glass-strong pointer-events-auto mx-auto flex max-w-[460px] items-center justify-between !rounded-[28px] p-1.5">
          {tabs.map(({ to, label, icon: Icon, end }) => (
            <NavLink key={to} to={to} end={end} className={({ isActive }) => cx('relative flex min-h-[54px] flex-1 flex-col items-center justify-center gap-0.5 rounded-[22px] text-[10px] font-semibold transition-colors', isActive ? 'text-night' : 'text-mist hover:text-ivory')}>
              {({ isActive }) => (
                <>
                  {isActive && <motion.span layoutId="dock-pill" className="absolute inset-0 rounded-[22px] bg-lavender" transition={{ type: 'spring', stiffness: 420, damping: 34 }} />}
                  <Icon size={21} className="relative" aria-hidden />
                  <span className="relative">{label}</span>
                </>
              )}
            </NavLink>
          ))}
        </div>
      </nav>
    </>
  );
}
