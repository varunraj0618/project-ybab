import { useCallback, useEffect, useState, type FormEvent } from 'react';
import { ShieldCheck } from 'lucide-react';
import { useApp } from '../features/data/AppProvider';
import { friendlyError } from '../features/data/repository';
import type { AdminOverview } from '../types';
import { EmptyState, ErrorNote, GlassCard, LoadingScreen, PageHeader, SectionHeader, Chip } from '../components/ui';

export function AdminPage() {
  const { repo, mode } = useApp();
  const [allowed, setAllowed] = useState<boolean | null>(null);
  const [data, setData] = useState<AdminOverview | null>(null);
  const [error, setError] = useState<string | null>(null);
  const [email, setEmail] = useState('');
  const [version, setVersion] = useState('');
  const [notes, setNotes] = useState('');

  const load = useCallback(async () => {
    if (!repo) return;
    try {
      const ok = await repo.isAdmin();
      setAllowed(ok);
      if (ok) setData(await repo.adminOverview());
    } catch (e) { setError(friendlyError(e)); setAllowed(false); }
  }, [repo]);
  useEffect(() => { void load(); }, [load]);

  const act = async (fn: () => Promise<void>) => { setError(null); try { await fn(); await load(); } catch (e) { setError(friendlyError(e)); } };
  const invite = (e: FormEvent) => { e.preventDefault(); if (!email.includes('@')) return; void act(async () => { await repo!.adminSetBetaAccess(email.trim(), 'approved'); setEmail(''); }); };
  const publish = (e: FormEvent) => { e.preventDefault(); if (!version.trim()) return; void act(async () => { await repo!.adminPublishVersion(version.trim(), notes.trim()); setVersion(''); setNotes(''); }); };

  if (allowed === null) return <LoadingScreen />;
  if (!allowed) return <div className="page"><PageHeader back="/family" title="Admin" /><EmptyState illustration="owl" title="Admins only" body="This area is for the Little Bean beta administrator." /></div>;
  if (!data) return <LoadingScreen />;
  const stats = [['Families', data.families], ['Parents', data.parents], ['Babies', data.babies], ['Feedback', data.feedbackCount], ['Events (7d)', data.eventsLast7Days], ['Active families (7d)', data.activeFamiliesLast7Days]] as const;
  return (
    <div className="page">
      <PageHeader back="/family" eyebrow={mode === 'demo' ? 'Admin · demo data' : 'Admin'} title="Beta portal" />
      <GlassCard className="flex gap-3 !p-4 text-[13px] text-mist"><ShieldCheck className="shrink-0 text-mint" size={18} /> Aggregate counts and voluntary feedback only. Admins cannot see any family’s baby records, journal or photos.</GlassCard>
      {error && <div className="mt-3"><ErrorNote message={error} /></div>}
      <div className="mt-4 grid grid-cols-3 gap-2">
        {stats.map(([k, v]) => <GlassCard key={k} className="!p-3 text-center"><div className="text-[22px] font-semibold text-ivory">{v}</div><div className="text-[11px] text-mist">{k}</div></GlassCard>)}
      </div>
      <SectionHeader title="Beta access" eyebrow="Invitation-only" />
      <form onSubmit={invite} className="flex gap-2"><input className="input" type="email" placeholder="family@example.com" value={email} onChange={(e) => setEmail(e.target.value)} aria-label="Email to approve" /><button className="btn-primary shrink-0">Approve</button></form>
      <p className="mt-1 text-[12px] text-mist">Once any email is on this list, only approved emails can create a new family. Invited co-parents join through their partner’s link.</p>
      <div className="mt-3 space-y-2">
        {data.betaAccess.map((b) => (
          <div key={b.email} className="glass flex items-center gap-2 !rounded-2xl p-3">
            <div className="min-w-0 flex-1 truncate text-[14px] text-ivory">{b.email}</div>
            <Chip accent={b.status === 'approved' ? 'mint' : b.status === 'revoked' ? 'rose' : 'honey'}>{b.status}</Chip>
            {b.status !== 'revoked' ? <button className="text-[13px] font-semibold text-rose" onClick={() => void act(() => repo!.adminSetBetaAccess(b.email, 'revoked'))}>Revoke</button>
              : <button className="text-[13px] font-semibold text-mint" onClick={() => void act(() => repo!.adminSetBetaAccess(b.email, 'approved'))}>Approve</button>}
          </div>
        ))}
      </div>
      <SectionHeader title="Feedback" />
      {data.feedback.length === 0 ? <EmptyState title="No feedback yet" /> : (
        <div className="space-y-2">{data.feedback.map((f, i) => (
          <GlassCard key={i} className="!p-4"><div className="flex justify-between text-[13px]"><span className="font-semibold text-ivory">{f.feature}</span><span className="text-honey">{'★'.repeat(f.rating)}</span></div>
            {f.feedback && <p className="mt-1 text-[14px] text-mist">{f.feedback}</p>}{f.bugDescription && <p className="mt-1 text-[13px] text-rose">Bug: {f.bugDescription}</p>}
            <div className="mt-1 text-[11px] text-mist">{new Date(f.createdAt).toLocaleString()}</div></GlassCard>
        ))}</div>
      )}
      <SectionHeader title="Versions & curriculum updates" />
      <form onSubmit={publish} className="glass space-y-3 p-4">
        <input className="input" placeholder="Version (e.g. 5.1)" value={version} onChange={(e) => setVersion(e.target.value)} aria-label="Version" />
        <textarea className="input min-h-[70px] py-3" placeholder="Release notes / curriculum changes" value={notes} onChange={(e) => setNotes(e.target.value)} aria-label="Release notes" />
        <button className="btn-primary w-full">Publish version</button>
      </form>
      <div className="mt-3 space-y-2">{data.versions.map((v) => <div key={v.version} className="glass !rounded-2xl p-3 text-[13px]"><span className="font-semibold text-ivory">v{v.version}</span> <span className="text-mist">· {new Date(v.publishedAt).toLocaleDateString()} · {v.notes}</span></div>)}</div>
    </div>
  );
}
