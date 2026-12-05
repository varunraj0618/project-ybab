import { useEffect, useState } from 'react';
import type { ObservationStatus } from '../types';
import { useApp } from '../features/data/AppProvider';
import { cx } from './ui';
import { toISODate } from '../lib/age';

const options: { value: ObservationStatus; label: string; cls: string }[] = [
  { value: 'observed', label: 'Observed', cls: 'bg-mint text-night border-mint' },
  { value: 'not_yet', label: 'Not yet', cls: 'bg-honey text-night border-honey' },
  { value: 'unsure', label: 'Unsure', cls: 'bg-sky text-night border-sky' },
];

export function ObservationControl({ skillId, label }: { skillId: string; label: string }) {
  const { state, run } = useApp();
  const obs = state?.observations.find((o) => o.skillId === skillId);
  const [notes, setNotes] = useState(obs?.notes ?? '');
  const [busy, setBusy] = useState(false);
  const [msg, setMsg] = useState<string | null>(null);
  useEffect(() => { setNotes(obs?.notes ?? ''); }, [obs?.notes]);

  const save = async (status: ObservationStatus, n = notes) => {
    setBusy(true); setMsg(null);
    try {
      await run((r) => r.setObservation(skillId, status, n.trim(), status === 'observed' ? obs?.observedOn ?? toISODate(new Date()) : null));
      setMsg('Saved');
    } catch (e) { setMsg((e as Error).message); } finally { setBusy(false); }
  };

  return (
    <div className="rounded-2xl border border-white/10 bg-white/[.03] p-4">
      <div className="mb-2 text-[13px] font-medium text-mist" id={`obs-${skillId}`}>Have you noticed {label.toLowerCase()}?</div>
      <div className="grid grid-cols-3 gap-2" role="radiogroup" aria-labelledby={`obs-${skillId}`}>
        {options.map((o) => (
          <button key={o.value} type="button" role="radio" aria-checked={obs?.status === o.value} disabled={busy} onClick={() => save(o.value)}
            className={cx('min-h-[44px] rounded-xl border text-[13px] font-semibold transition', obs?.status === o.value ? o.cls : 'border-white/15 text-ivory hover:border-white/30')}>
            {o.label}
          </button>
        ))}
      </div>
      <textarea className="input mt-3 min-h-[72px] py-3 text-[14px]" placeholder="Optional notes…" value={notes} maxLength={2000} onChange={(e) => setNotes(e.target.value)} aria-label="Observation notes" />
      <div className="mt-2 flex items-center justify-between text-[12px] text-mist">
        <span>{obs ? `Last updated by ${obs.recordedByName}${obs.observedOn ? ` · observed ${obs.observedOn}` : ''}` : 'Not recorded yet'}</span>
        <button type="button" className="font-semibold text-lavender disabled:opacity-40" disabled={busy || !obs || notes === (obs?.notes ?? '')} onClick={() => obs && save(obs.status)}>Save notes</button>
      </div>
      {msg && <div className="mt-1 text-[12px] text-mint" role="status">{msg}</div>}
    </div>
  );
}
