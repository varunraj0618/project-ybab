import { ExternalLink, PlayCircle } from 'lucide-react';
import { getReference } from '../data/references';

export function References({ ids, title = 'References' }: { ids: string[]; title?: string }) {
  const refs = ids.map(getReference).filter((r): r is NonNullable<typeof r> => !!r);
  if (!refs.length) return null;
  return (
    <div className="mt-4">
      <div className="eyebrow mb-2">{title}</div>
      <ul className="space-y-2">
        {refs.map((r) => (
          <li key={r.id}>
            <a href={r.url} target="_blank" rel="noopener noreferrer" className="flex items-start gap-2 rounded-2xl border border-white/10 bg-white/[.03] p-3 text-[13px] hover:border-lavender/50">
              {r.kind === 'milestones' ? <PlayCircle size={16} className="mt-0.5 shrink-0 text-sky" /> : <ExternalLink size={16} className="mt-0.5 shrink-0 text-sky" />}
              <span><span className="font-medium text-ivory">{r.title}</span><span className="block text-mist">{r.publisher}</span></span>
            </a>
          </li>
        ))}
      </ul>
    </div>
  );
}
