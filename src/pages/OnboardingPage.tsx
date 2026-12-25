import { useState, type FormEvent } from 'react';
import { useNavigate } from 'react-router-dom';
import { useApp } from '../features/data/AppProvider';
import { Illustration, PageHeader, ErrorNote, Disclaimer } from '../components/ui';
import type { OnboardingInput, ParentRole } from '../types';
import { toISODate } from '../lib/age';

const roles: ParentRole[] = ['Dad', 'Mom', 'Guardian', 'Caregiver'];

export function OnboardingPage() {
  const { run, status, signOut } = useApp();
  const nav = useNavigate();
  const [form, setForm] = useState<OnboardingInput>({
    displayName: '', role: 'Dad', familyName: '', babyNickname: '',
    dateOfBirth: toISODate(new Date()), dueDate: null, useCorrectedAge: false,
  });
  const [busy, setBusy] = useState(false);
  const [error, setError] = useState<string | null>(null);
  const set = <K extends keyof OnboardingInput>(k: K, v: OnboardingInput[K]) => setForm((f) => ({ ...f, [k]: v }));

  const submit = async (e: FormEvent) => {
    e.preventDefault();
    if (!form.displayName.trim() || !form.familyName.trim() || !form.babyNickname.trim()) { setError('Please fill in the highlighted fields.'); return; }
    setBusy(true); setError(null);
    try { await run((r) => r.createFamily(form)); nav('/'); }
    catch (err) { setError((err as Error).message); } finally { setBusy(false); }
  };

  return (
    <div className="relative min-h-screen">
      <div className="ambient" aria-hidden />
      <div className="page">
        <PageHeader back={false} eyebrow="Your family" title="A few details" />
        <div className="mb-4 flex justify-center"><Illustration name="baby" size={96} decorative /></div>
        <p className="body mb-4">We only ask for what’s needed to personalize this week’s chapter. No medical history required.</p>
        {status === 'ready' && <p className="mb-3 text-[14px] text-mint">Your family is already set up.</p>}
        <form onSubmit={submit} className="space-y-4">
          {error && <ErrorNote message={error} />}
          <div className="glass space-y-4 p-5">
            <Field label="Your name" value={form.displayName} onChange={(v) => set('displayName', v)} required max={60} autoComplete="name" />
            <fieldset>
              <legend className="label">Your role</legend>
              <div className="grid grid-cols-2 gap-2">
                {roles.map((r) => (
                  <button key={r} type="button" onClick={() => set('role', r)} className={`min-h-[44px] rounded-2xl border text-[14px] font-semibold ${form.role === r ? 'border-lavender bg-lavender text-night' : 'border-white/15 text-ivory'}`}>{r}</button>
                ))}
              </div>
            </fieldset>
            <Field label="Family name" value={form.familyName} onChange={(v) => set('familyName', v)} required max={80} placeholder="The Bean Team" />
          </div>
          <div className="glass space-y-4 p-5">
            <Field label="Baby’s nickname" value={form.babyNickname} onChange={(v) => set('babyNickname', v)} required max={40} />
            <div>
              <label className="label" htmlFor="dob">Date of birth</label>
              <input id="dob" className="input" type="date" required value={form.dateOfBirth} max={toISODate(new Date())} onChange={(e) => set('dateOfBirth', e.target.value)} />
            </div>
            <div>
              <label className="label" htmlFor="due">Expected due date <span className="font-normal text-mist">(optional, for babies born early)</span></label>
              <input id="due" className="input" type="date" value={form.dueDate ?? ''} onChange={(e) => set('dueDate', e.target.value || null)} />
            </div>
            {form.dueDate && form.dueDate > form.dateOfBirth && (
              <label className="flex items-start gap-3 text-[14px] text-ivory">
                <input type="checkbox" className="mt-1 h-5 w-5" checked={form.useCorrectedAge} onChange={(e) => set('useCorrectedAge', e.target.checked)} />
                <span>Use corrected age for weekly chapters (weeks are counted from the due date, not the birth date).</span>
              </label>
            )}
          </div>
          <button className="btn-primary w-full" disabled={busy}>{busy ? 'Creating…' : 'Create our family'}</button>
        </form>
        <button className="btn-ghost mt-3 w-full" onClick={() => signOut()}>Sign out</button>
        <Disclaimer className="mt-6" />
      </div>
    </div>
  );
}

function Field({ label, value, onChange, required, max, placeholder, autoComplete }: { label: string; value: string; onChange: (v: string) => void; required?: boolean; max?: number; placeholder?: string; autoComplete?: string }) {
  const id = label.toLowerCase().replace(/\s+/g, '-');
  return (
    <div>
      <label className="label" htmlFor={id}>{label}</label>
      <input id={id} className="input" required={required} maxLength={max} value={value} placeholder={placeholder} autoComplete={autoComplete} onChange={(e) => onChange(e.target.value)} />
    </div>
  );
}
