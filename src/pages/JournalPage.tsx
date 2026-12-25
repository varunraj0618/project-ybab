import { useEffect, useMemo, useState, type FormEvent } from 'react';
import { Plus, Pencil, Trash2, Download, ImagePlus } from 'lucide-react';
import { useFamily, useApp } from '../features/data/AppProvider';
import { TopBar } from '../layouts/AppLayout';
import { GlassCard, EmptyState, SectionHeader, Disclaimer } from '../components/ui';
import type { JournalCategory, JournalEntry, JournalInput } from '../types';
import { describeAge, calculateAge, toISODate } from '../lib/age';
import { downloadJson } from '../lib/download';

const categories: { id: JournalCategory; label: string }[] = [
  { id: 'first-smile', label: 'First smile' },
  { id: 'first-coo', label: 'First coo' },
  { id: 'first-head-lift', label: 'First head lift' },
  { id: 'first-eye-contact', label: 'First eye contact' },
  { id: 'bonding', label: 'Bonding' },
  { id: 'observation', label: 'Observation' },
  { id: 'custom', label: 'Custom' },
];

export function JournalPage() {
  const fam = useFamily();
  const { run, repo } = useApp();
  const [editing, setEditing] = useState<Partial<JournalInput> | 'new' | null>(null);
  const [busy, setBusy] = useState(false);
  const [error, setError] = useState<string | null>(null);
  const entries = useMemo(() => [...fam.journal].sort((a, b) => b.entryDate.localeCompare(a.entryDate) || b.createdAt.localeCompare(a.createdAt)), [fam.journal]);

  const startNew = (cat?: JournalCategory) => setEditing({ category: cat ?? 'custom', title: categories.find((c) => c.id === (cat ?? 'custom'))?.label ?? '', description: '', entryDate: toISODate(new Date()) });

  return (
    <div className="page">
      <TopBar />
      <div className="flex items-start justify-between gap-3">
        <div>
          <div className="eyebrow">Shared journal</div>
          <h1 className="h-display mt-1">Magic Memories</h1>
          <p className="body mt-2">{entries.length} {entries.length === 1 ? 'memory' : 'memories'} with {fam.baby.nickname}.</p>
        </div>
        <button type="button" className="btn-primary !px-4" onClick={() => startNew()} aria-label="Add a memory"><Plus size={18} /> Add</button>
      </div>

      <div className="no-scrollbar -mx-[18px] mt-4 flex gap-2 overflow-x-auto px-[18px]">
        {categories.slice(0, 5).map((c) => (
          <button key={c.id} type="button" className="chip shrink-0 !py-2" onClick={() => startNew(c.id)}>{c.label}</button>
        ))}
      </div>

      {editing && <MemoryForm initial={editing === 'new' ? undefined : editing} babyDob={fam.baby.dateOfBirth} busy={busy} error={error}
        onCancel={() => { setEditing(null); setError(null); }}
        onSave={async (input, photo, removePhoto) => {
          setBusy(true); setError(null);
          try { await run((r) => r.saveJournal(input, photo, removePhoto)); setEditing(null); }
          catch (e) { setError((e as Error).message); } finally { setBusy(false); }
        }} />}

      <SectionHeader title="Timeline" action={<button type="button" className="text-[13px] font-semibold text-lavender" onClick={() => downloadJson(`little-bean-memories-${toISODate(new Date())}.json`, entries)}><Download size={14} className="mr-1 inline" />Export</button>} />
      {entries.length === 0 ? (
        <EmptyState illustration="heart" title="No memories yet" body="Capture a first smile, a coo, or an ordinary Tuesday that felt extraordinary." action={<button className="btn-primary" onClick={() => startNew()}>Add a memory</button>} />
      ) : (
        <ol className="relative space-y-3">
          {entries.map((e) => (
            <li key={e.id}><MemoryCard entry={e} repo={repo} onEdit={() => setEditing({ id: e.id, category: e.category, title: e.title, description: e.description, entryDate: e.entryDate })}
              onDelete={async () => { if (confirm('Delete this memory? This can’t be undone.')) await run((r) => r.deleteJournal(e.id)); }} /></li>
          ))}
        </ol>
      )}
      <Disclaimer className="mt-6">Photos stay private to your family. In the cloud they are stored with signed, short-lived links — never in a public folder or the service worker cache.</Disclaimer>
    </div>
  );
}

function MemoryCard({ entry, repo, onEdit, onDelete }: { entry: JournalEntry; repo: ReturnType<typeof useApp>['repo']; onEdit: () => void; onDelete: () => void }) {
  const [src, setSrc] = useState<string | null>(null);
  useEffect(() => { let live = true; if (entry.photoPath && repo) repo.photoUrl(entry.photoPath).then((u) => live && setSrc(u)); return () => { live = false; }; }, [entry.photoPath, repo]);
  const cat = categories.find((c) => c.id === entry.category)?.label ?? 'Memory';
  return (
    <GlassCard className="!p-0 overflow-hidden">
      {src && <img src={src} alt="" className="h-48 w-full object-cover" />}
      <div className="p-4">
        <div className="flex items-center justify-between gap-2 text-[12px] text-mist">
          <span className="eyebrow !normal-case !tracking-normal">{cat} · {entry.entryDate} · {entry.babyAgeDays} days old</span>
          <span>{entry.authorName}</span>
        </div>
        <h3 className="mt-1 text-[17px] font-semibold text-ivory">{entry.title}</h3>
        {entry.description && <p className="body mt-1 !text-[14px]">{entry.description}</p>}
        <div className="mt-3 flex gap-2">
          <button type="button" className="btn-glass min-h-[40px] px-3 text-[13px]" onClick={onEdit}><Pencil size={14} /> Edit</button>
          <button type="button" className="btn-glass min-h-[40px] px-3 text-[13px] text-rose" onClick={onDelete}><Trash2 size={14} /> Delete</button>
        </div>
      </div>
    </GlassCard>
  );
}

function MemoryForm({ initial, babyDob, busy, error, onCancel, onSave }: {
  initial?: Partial<JournalInput>; babyDob: string; busy: boolean; error: string | null;
  onCancel: () => void; onSave: (i: JournalInput, photo?: File | null, remove?: boolean) => Promise<void>;
}) {
  const [category, setCategory] = useState<JournalCategory>(initial?.category ?? 'custom');
  const [title, setTitle] = useState(initial?.title ?? '');
  const [description, setDescription] = useState(initial?.description ?? '');
  const [entryDate, setEntryDate] = useState(initial?.entryDate ?? toISODate(new Date()));
  const [photo, setPhoto] = useState<File | null>(null);
  const [removePhoto, setRemovePhoto] = useState(false);
  const age = calculateAge(babyDob, new Date(entryDate + 'T12:00:00'));
  const submit = (e: FormEvent) => { e.preventDefault(); if (!title.trim()) return; void onSave({ id: initial?.id, category, title: title.trim(), description: description.trim(), entryDate }, photo, removePhoto); };
  return (
    <form onSubmit={submit} className="glass mt-5 space-y-3 p-5">
      <h2 className="text-[17px] font-semibold text-ivory">{initial?.id ? 'Edit memory' : 'New memory'}</h2>
      {error && <p className="text-[13px] text-rose">{error}</p>}
      <div>
        <label className="label" htmlFor="cat">Category</label>
        <select id="cat" className="input" value={category} onChange={(e) => setCategory(e.target.value as JournalCategory)}>{categories.map((c) => <option key={c.id} value={c.id}>{c.label}</option>)}</select>
      </div>
      <div><label className="label" htmlFor="t">Title</label><input id="t" className="input" required maxLength={120} value={title} onChange={(e) => setTitle(e.target.value)} /></div>
      <div><label className="label" htmlFor="d">What happened</label><textarea id="d" className="input min-h-[96px] py-3" maxLength={5000} value={description} onChange={(e) => setDescription(e.target.value)} /></div>
      <div><label className="label" htmlFor="dt">Date</label><input id="dt" className="input" type="date" required max={toISODate(new Date())} value={entryDate} onChange={(e) => setEntryDate(e.target.value)} />
        <div className="mt-1 text-[12px] text-mist">{famAge(age)} old</div></div>
      <label className="btn-glass w-full cursor-pointer">
        <ImagePlus size={16} /> {photo ? photo.name : 'Add a photo (optional)'}
        <input type="file" accept="image/*" className="sr-only" onChange={(e) => { setPhoto(e.target.files?.[0] ?? null); setRemovePhoto(false); }} />
      </label>
      {initial?.id && <label className="flex items-center gap-2 text-[13px] text-mist"><input type="checkbox" checked={removePhoto} onChange={(e) => setRemovePhoto(e.target.checked)} /> Remove existing photo</label>}
      <div className="flex gap-2"><button className="btn-primary flex-1" disabled={busy}>{busy ? 'Saving…' : 'Save memory'}</button><button type="button" className="btn-glass" onClick={onCancel}>Cancel</button></div>
    </form>
  );
}
function famAge(age: ReturnType<typeof calculateAge>) { return describeAge(age); }
