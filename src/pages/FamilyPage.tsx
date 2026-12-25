import { useEffect, useState, type FormEvent } from 'react';
import { Link, useNavigate } from 'react-router-dom';
import { Copy, Download, HeartHandshake, LogOut, MessageSquare, ShieldCheck, Smartphone, Stethoscope, Trash2, UserPlus, Lock, ChevronRight } from 'lucide-react';
import { useApp, useFamily } from '../features/data/AppProvider';
import { LocalRepository } from '../features/data/localRepository';
import { DEMO_DAD, DEMO_MOM } from '../features/data/demoSeed';
import { getSupabase } from '../lib/supabase';
import { downloadJson } from '../lib/download';
import { relativeTime } from '../lib/greeting';
import { APP_EDITION, APP_VERSION } from '../lib/env';
import type { CreatedInvitation, ParentRole } from '../types';
import { ErrorNote, GlassCard, PageHeader, SectionHeader, Chip, cx } from '../components/ui';

const roles: ParentRole[] = ['Dad', 'Mom', 'Guardian', 'Caregiver'];
const MAX_PARENTS = 2;

function Row({ to, icon: Icon, label, onClick, danger }: { to?: string; icon: typeof Copy; label: string; onClick?: () => void; danger?: boolean }) {
  const inner = <><Icon size={19} className={danger ? 'text-rose' : 'text-lavender'} aria-hidden /><span className={cx('flex-1 text-[15px]', danger ? 'text-rose' : 'text-ivory')}>{label}</span>{to && <ChevronRight size={18} className="text-mist" aria-hidden />}</>;
  const cls = 'flex min-h-[52px] w-full items-center gap-3 px-4 text-left border-b border-white/5 last:border-0';
  return to ? <Link to={to} className={cls}>{inner}</Link> : <button type="button" onClick={onClick} className={cls}>{inner}</button>;
}

export function FamilyPage() {
  const { run, repo, mode, signOut, email } = useApp();
  const st = useFamily();
  const nav = useNavigate();
  const me = st.members.find((m) => m.userId === st.profile.id);
  const isOwner = me?.memberRole === 'owner';
  const [name, setName] = useState(st.profile.displayName);
  const [role, setRole] = useState<ParentRole>(st.profile.role);
  const [baby, setBaby] = useState({ nickname: st.baby.nickname, dateOfBirth: st.baby.dateOfBirth, dueDate: st.baby.dueDate ?? '', useCorrectedAge: st.baby.useCorrectedAge });
  const [invite, setInvite] = useState<CreatedInvitation | null>(null);
  const [inviteEmail, setInviteEmail] = useState('');
  const [msg, setMsg] = useState<string | null>(null);
  const [error, setError] = useState<string | null>(null);
  const [busy, setBusy] = useState(false);
  const [isAdmin, setIsAdmin] = useState(false);
  const [confirm, setConfirm] = useState<'family' | 'account' | null>(null);
  const [confirmText, setConfirmText] = useState('');

  useEffect(() => { repo?.isAdmin().then(setIsAdmin).catch(() => setIsAdmin(false)); }, [repo]);

  const act = async (fn: () => Promise<void>, ok?: string) => {
    setBusy(true); setError(null); setMsg(null);
    try { await fn(); if (ok) setMsg(ok); } catch (e) { setError((e as Error).message); } finally { setBusy(false); }
  };
  const openInvites = st.invitations.filter((i) => !i.acceptedAt && !i.revokedAt && new Date(i.expiresAt) > new Date());
  const full = st.members.length >= MAX_PARENTS;

  const saveProfile = (e: FormEvent) => { e.preventDefault(); void act(() => run((r) => r.updateProfile({ displayName: name.trim(), role })), 'Profile saved.'); };
  const saveBaby = (e: FormEvent) => { e.preventDefault(); void act(() => run((r) => r.updateBaby({ nickname: baby.nickname.trim(), dateOfBirth: baby.dateOfBirth, dueDate: baby.dueDate || null, useCorrectedAge: baby.useCorrectedAge })), 'Baby profile saved.'); };
  const createInvite = () => act(async () => { setInvite(await run((r) => r.createInvitation(inviteEmail.trim() || undefined))); });
  const share = async () => {
    if (!invite) return;
    const text = `Join our family on Little Bean: ${invite.url}`;
    if (navigator.share) { try { await navigator.share({ title: 'Little Bean invitation', text, url: invite.url }); return; } catch { /* fall back to copy */ } }
    await navigator.clipboard?.writeText(invite.url); setMsg('Invitation link copied.');
  };
  const exportData = () => act(async () => { const data = await run((r) => r.exportAll()); downloadJson(`little-bean-export-${new Date().toISOString().slice(0, 10)}.json`, data); }, 'Export downloaded.');
  const switchParent = (id: string) => act(async () => { (repo as LocalRepository).setActingAs(id as typeof DEMO_DAD); await run(async () => undefined); });

  const doDelete = () => act(async () => {
    if (confirm === 'family') {
      await run((r) => r.deleteFamilyData());
      if (mode === 'demo') { await signOut(); nav('/welcome'); }
    } else if (confirm === 'account') {
      if (mode === 'cloud') {
        await run((r) => r.deleteFamilyData());
        const { error: fnErr } = await getSupabase().functions.invoke('delete-account', { method: 'POST' });
        if (fnErr) throw new Error('Your family data was removed, but deleting the sign-in failed. Please try again or contact the beta admin.');
      } else { await run((r) => r.deleteFamilyData()); }
      await signOut(); nav('/welcome');
    }
    setConfirm(null); setConfirmText('');
  });

  return (
    <div className="page">
      <PageHeader back="/" eyebrow={st.family.name} title="Family & settings" />
      {msg && <div className="mb-3 rounded-2xl border border-mint/30 bg-mint/10 p-3 text-[14px] text-mint" role="status">{msg}</div>}
      {error && <div className="mb-3"><ErrorNote message={error} /></div>}

      <SectionHeader title="Parents" eyebrow={`${st.members.length} of ${MAX_PARENTS}`} />
      <div className="space-y-2">
        {st.members.map((m) => (
          <GlassCard key={m.userId} className="flex items-center gap-3 !p-4">
            <div className="flex h-11 w-11 items-center justify-center rounded-full bg-lavender/20 text-[16px] font-semibold text-lavender">{m.displayName.slice(0, 1).toUpperCase()}</div>
            <div className="min-w-0 flex-1"><div className="text-[15px] font-semibold text-ivory">{m.displayName}{m.userId === st.profile.id && <span className="text-mist"> (you)</span>}</div><div className="text-[12px] text-mist">{m.role} · joined {new Date(m.joinedAt).toLocaleDateString()}</div></div>
            <Chip accent={m.memberRole === 'owner' ? 'lavender' : 'mint'}>{m.memberRole === 'owner' ? 'Owner' : 'Co-parent'}</Chip>
          </GlassCard>
        ))}
      </div>
      {mode === 'demo' && repo instanceof LocalRepository && (
        <GlassCard className="mt-3 !p-4">
          <div className="text-[13px] text-mist">Demo: preview partner sync by switching which fictional parent is using the app.</div>
          <div className="mt-2 flex gap-2">{[DEMO_DAD, DEMO_MOM].map((id) => { const m = st.members.find((x) => x.userId === id); return m ? <button key={id} className={cx('btn-glass flex-1 !min-h-[40px] text-[13px]', st.profile.id === id && '!bg-lavender !text-night')} onClick={() => void switchParent(id)}>{m.displayName}</button> : null; })}</div>
        </GlassCard>
      )}

      <SectionHeader title="Invite your partner" />
      {full ? (
        <GlassCard className="flex gap-3 !p-4 text-[14px] text-mist"><HeartHandshake className="shrink-0 text-mint" size={20} /> Both parents are here. Little Bean families have two parents with equal access.</GlassCard>
      ) : (
        <GlassCard className="space-y-3">
          <p className="text-[14px] text-mist">Your partner joins as a co-parent with equal access to everything for {st.baby.nickname}. Links expire in 72 hours and work once.</p>
          {invite ? (
            <>
              <div className="break-all rounded-2xl border border-white/10 bg-night-2/80 p-3 text-[13px] text-lavender">{invite.url}</div>
              <div className="flex gap-2"><button className="btn-primary flex-1" onClick={() => void share()}><UserPlus size={18} /> Share link</button><button className="btn-glass" aria-label="Copy link" onClick={() => { void navigator.clipboard?.writeText(invite.url); setMsg('Invitation link copied.'); }}><Copy size={18} /></button></div>
              <p className="text-[12px] text-mist">Expires {new Date(invite.expiresAt).toLocaleString()}.</p>
            </>
          ) : (
            <>
              <div><label className="label" htmlFor="inv-email">Partner’s email (optional — restricts the link to them)</label><input id="inv-email" className="input" type="email" value={inviteEmail} onChange={(e) => setInviteEmail(e.target.value)} placeholder="partner@example.com" /></div>
              <button className="btn-primary w-full" disabled={busy} onClick={() => void createInvite()}><UserPlus size={18} /> Create invitation link</button>
            </>
          )}
          {openInvites.length > 0 && !invite && openInvites.map((i) => (
            <div key={i.id} className="flex items-center justify-between text-[13px] text-mist"><span>Open invite{i.email ? ` for ${i.email}` : ''} · expires {new Date(i.expiresAt).toLocaleDateString()}</span><button className="font-semibold text-rose" onClick={() => void act(() => run((r) => r.revokeInvitation(i.id)), 'Invitation revoked.')}>Revoke</button></div>
          ))}
        </GlassCard>
      )}

      <SectionHeader title="Recent family activity" />
      <GlassCard className="!p-0">
        {st.events.length === 0 ? <p className="p-4 text-[14px] text-mist">Nothing yet — completed activities, lessons and memories will appear here for both parents.</p> :
          st.events.slice(0, 12).map((ev) => (
            <div key={ev.id} className="flex items-start gap-3 border-b border-white/5 px-4 py-3 last:border-0">
              <div className="mt-0.5 flex h-8 w-8 shrink-0 items-center justify-center rounded-full bg-white/5 text-[13px] font-semibold text-lavender">{ev.actorName.slice(0, 1)}</div>
              <div className="min-w-0 flex-1"><div className="text-[14px] text-ivory">{ev.summary}</div><div className="text-[12px] text-mist">{relativeTime(ev.createdAt)}</div></div>
            </div>
          ))}
      </GlassCard>

      <SectionHeader title="Your profile" />
      <form onSubmit={saveProfile} className="glass space-y-3 p-5">
        {email && <div className="text-[13px] text-mist">Signed in as <span className="text-ivory">{email}</span></div>}
        <div><label className="label" htmlFor="p-name">Display name</label><input id="p-name" className="input" maxLength={60} required value={name} onChange={(e) => setName(e.target.value)} /></div>
        <div><label className="label" htmlFor="p-role">Role</label><select id="p-role" className="input" value={role} onChange={(e) => setRole(e.target.value as ParentRole)}>{roles.map((r) => <option key={r}>{r}</option>)}</select></div>
        <button className="btn-glass w-full" disabled={busy}>Save profile</button>
      </form>

      <SectionHeader title="Baby profile" />
      <form onSubmit={saveBaby} className="glass space-y-3 p-5">
        <div><label className="label" htmlFor="b-nick">Nickname</label><input id="b-nick" className="input" maxLength={40} required value={baby.nickname} onChange={(e) => setBaby({ ...baby, nickname: e.target.value })} /></div>
        <div className="grid grid-cols-2 gap-3">
          <div><label className="label" htmlFor="b-dob">Date of birth</label><input id="b-dob" className="input" type="date" required value={baby.dateOfBirth} onChange={(e) => setBaby({ ...baby, dateOfBirth: e.target.value })} /></div>
          <div><label className="label" htmlFor="b-due">Due date</label><input id="b-due" className="input" type="date" value={baby.dueDate} onChange={(e) => setBaby({ ...baby, dueDate: e.target.value })} /></div>
        </div>
        <label className="flex items-center gap-3 text-[14px] text-ivory"><input type="checkbox" className="h-5 w-5 accent-lavender" checked={baby.useCorrectedAge} onChange={(e) => setBaby({ ...baby, useCorrectedAge: e.target.checked })} /> Use corrected age (born early)</label>
        <button className="btn-glass w-full" disabled={busy}>Save baby profile</button>
      </form>

      <SectionHeader title="More" />
      <GlassCard className="!p-0">
        <Row to="/health" icon={Stethoscope} label="Health & comfort center" />
        <Row to="/install" icon={Smartphone} label="Install on iPhone" />
        <Row to="/feedback" icon={MessageSquare} label="Send beta feedback" />
        <Row to="/privacy" icon={Lock} label="Privacy & terms" />
        {isAdmin && <Row to="/admin" icon={ShieldCheck} label="Admin portal" />}
      </GlassCard>

      <SectionHeader title="Your data" />
      <GlassCard className="!p-0">
        <Row icon={Download} label="Export all family data (JSON)" onClick={() => void exportData()} />
        <Row icon={Trash2} danger label={isOwner ? 'Delete family workspace' : 'Leave this family'} onClick={() => setConfirm('family')} />
        <Row icon={Trash2} danger label="Delete my account" onClick={() => setConfirm('account')} />
        <Row icon={LogOut} label="Sign out" onClick={() => void signOut().then(() => nav('/welcome'))} />
      </GlassCard>

      {confirm && (
        <div className="fixed inset-0 z-50 flex items-end justify-center bg-black/60 p-4" role="dialog" aria-modal="true" aria-labelledby="confirm-title">
          <div className="glass-strong w-full max-w-[420px] p-5">
            <h2 id="confirm-title" className="h-title">{confirm === 'account' ? 'Delete your account?' : isOwner ? 'Delete the family workspace?' : 'Leave this family?'}</h2>
            <p className="body mt-2">{confirm === 'account'
              ? (isOwner ? 'This permanently deletes the whole family workspace (baby profile, records, journal and photos for both parents) and your sign-in.' : 'This removes you from the family and deletes your sign-in. Shared records stay with your partner.')
              : isOwner ? 'This permanently deletes the baby profile, all records, journal entries and photos for both parents.' : 'You will lose access. Shared records stay with your partner.'} Consider exporting first.</p>
            <label className="label mt-3" htmlFor="confirm-text">Type DELETE to confirm</label>
            <input id="confirm-text" className="input" value={confirmText} onChange={(e) => setConfirmText(e.target.value)} autoCapitalize="characters" />
            <div className="mt-4 flex gap-2"><button className="btn-glass flex-1" onClick={() => { setConfirm(null); setConfirmText(''); }}>Cancel</button>
              <button className="btn flex-1 bg-rose text-night" disabled={confirmText !== 'DELETE' || busy} onClick={() => void doDelete()}>{busy ? 'Deleting…' : 'Delete'}</button></div>
          </div>
        </div>
      )}
      <p className="mt-6 text-center text-[12px] text-mist">Little Bean · Version {APP_VERSION} · {APP_EDITION} · {mode === 'demo' ? 'Demo mode' : 'Cloud'}</p>
    </div>
  );
}
