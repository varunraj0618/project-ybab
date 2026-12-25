import { useState, type FormEvent } from 'react';
import { Star } from 'lucide-react';
import { useApp } from '../features/data/AppProvider';
import { ErrorNote, GlassCard, PageHeader, cx } from '../components/ui';

const features = ['Today', 'Stages timeline', 'Week guides', 'Tracking', 'Magic Memories journal', 'Play studio', 'Health center', 'Partner invite & sync', 'Install on iPhone', 'Other'];

export function FeedbackPage() {
  const { run } = useApp();
  const [feature, setFeature] = useState(features[0]);
  const [rating, setRating] = useState(0);
  const [feedback, setFeedback] = useState('');
  const [bug, setBug] = useState('');
  const [file, setFile] = useState<File | null>(null);
  const [busy, setBusy] = useState(false);
  const [done, setDone] = useState(false);
  const [error, setError] = useState<string | null>(null);

  const submit = async (e: FormEvent) => {
    e.preventDefault();
    if (!rating) { setError('Please choose a rating.'); return; }
    if (file && file.size > 5 * 1024 * 1024) { setError('Screenshots must be under 5 MB.'); return; }
    setBusy(true); setError(null);
    try { await run((r) => r.submitFeedback({ feature, rating, feedback: feedback.trim(), bugDescription: bug.trim(), screenshot: file })); setDone(true); }
    catch (err) { setError((err as Error).message); } finally { setBusy(false); }
  };

  if (done) return (
    <div className="page"><PageHeader back="/family" title="Thank you!" />
      <GlassCard className="text-center"><p className="body">Your feedback helps shape Little Bean for every family in the beta.</p>
        <button className="btn-primary mt-4 w-full" onClick={() => { setDone(false); setFeedback(''); setBug(''); setRating(0); setFile(null); }}>Send more feedback</button></GlassCard>
    </div>
  );

  return (
    <div className="page">
      <PageHeader back="/family" eyebrow="Private beta" title="Send feedback" />
      <form onSubmit={submit} className="glass space-y-4 p-5">
        {error && <ErrorNote message={error} />}
        <div><label className="label" htmlFor="fb-feature">Feature</label>
          <select id="fb-feature" className="input" value={feature} onChange={(e) => setFeature(e.target.value)}>{features.map((f) => <option key={f}>{f}</option>)}</select></div>
        <div><span className="label">Rating</span>
          <div className="flex gap-1" role="radiogroup" aria-label="Rating">
            {[1, 2, 3, 4, 5].map((n) => (
              <button key={n} type="button" role="radio" aria-checked={rating === n} aria-label={`${n} star${n > 1 ? 's' : ''}`} onClick={() => setRating(n)} className="flex h-11 w-11 items-center justify-center">
                <Star size={28} className={cx(n <= rating ? 'fill-honey text-honey' : 'text-mist')} />
              </button>
            ))}
          </div></div>
        <div><label className="label" htmlFor="fb-text">Feedback</label><textarea id="fb-text" className="input min-h-[110px] py-3" maxLength={4000} value={feedback} onChange={(e) => setFeedback(e.target.value)} placeholder="What do you love? What’s confusing?" /></div>
        <div><label className="label" htmlFor="fb-bug">Bug description (optional)</label><textarea id="fb-bug" className="input min-h-[80px] py-3" maxLength={4000} value={bug} onChange={(e) => setBug(e.target.value)} placeholder="What happened, and what did you expect?" /></div>
        <div><label className="label" htmlFor="fb-shot">Screenshot (optional)</label><input id="fb-shot" type="file" accept="image/png,image/jpeg,image/webp" className="block w-full text-[13px] text-mist" onChange={(e) => setFile(e.target.files?.[0] ?? null)} />
          <p className="mt-1 text-[12px] text-mist">Please make sure screenshots don’t show your baby’s photos unless you’re comfortable sharing them with the beta admin.</p></div>
        <button className="btn-primary w-full" disabled={busy}>{busy ? 'Sending…' : 'Send feedback'}</button>
      </form>
    </div>
  );
}
