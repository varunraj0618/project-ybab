import { useMemo, useState } from 'react';
import { Phone, RotateCcw } from 'lucide-react';
import { useFamily } from '../features/data/AppProvider';
import { evaluateSymptoms, symptomQuestions } from '../features/health/symptomCheck';
import { MEDICAL_DISCLAIMER, EMERGENCY_SIGNS } from '../data/health';
import { Disclaimer, GlassCard, PageHeader, UrgentCard, cx } from '../components/ui';

export function SymptomCheckPage() {
  const { age, baby } = useFamily();
  const [answers, setAnswers] = useState<Record<string, string>>({});
  const answered = Object.keys(answers).length;
  const result = useMemo(() => evaluateSymptoms(answers, age.days), [answers, age.days]);
  const complete = answered === symptomQuestions.length;

  return (
    <div className="page">
      <PageHeader back="/health" eyebrow="Symptom observation tool" title={`How is ${baby.nickname} doing?`} />
      <p className="body">Answer what you can. This tool never diagnoses and can’t rule out illness — it only helps you decide when to call. If you’re worried, call your pediatrician anyway.</p>

      {result.level === 'urgent' && (
        <div className="sticky top-2 z-20 mt-4">
          <div className="rounded-3xl border border-rose bg-[#3a1f2a] p-5 shadow-soft" role="alert" aria-live="assertive">
            <div className="text-[17px] font-semibold text-rose">Seek medical care now</div>
            <ul className="mt-2 space-y-1 text-[14px] text-ivory">{result.urgentReasons.map((r) => <li key={r}>• {r}</li>)}</ul>
            <a href="tel:911" className="btn mt-3 min-h-[44px] w-full bg-rose text-night"><Phone size={16} /> Call 911</a>
            <p className="mt-2 text-[12px] text-mist">Or call your pediatrician’s after-hours line right away.</p>
          </div>
        </div>
      )}

      <div className="mt-4 space-y-3">
        {symptomQuestions.map((q) => (
          <GlassCard key={q.id} className="!p-4">
            <fieldset>
              <legend className="text-[15px] font-semibold text-ivory">{q.label}</legend>
              {q.help && <p className="mt-0.5 text-[12px] text-mist">{q.help}</p>}
              <div className="mt-3 flex flex-wrap gap-2">
                {q.options.map((o) => {
                  const on = answers[q.id] === o.value;
                  return (
                    <button key={o.value} type="button" aria-pressed={on} onClick={() => setAnswers((a) => ({ ...a, [q.id]: o.value }))}
                      className={cx('min-h-[40px] rounded-2xl border px-3 text-[13px] font-medium transition', on ? (o.level === 'urgent' ? 'border-rose bg-rose text-night' : o.level === 'call' ? 'border-honey bg-honey text-night' : 'border-lavender bg-lavender text-night') : 'border-white/10 bg-white/5 text-ivory')}>
                      {o.label}
                    </button>
                  );
                })}
              </div>
            </fieldset>
          </GlassCard>
        ))}
      </div>

      <div className="mt-5" aria-live="polite">
        {result.level === 'call' && (
          <GlassCard className="border border-honey/40">
            <div className="text-[17px] font-semibold text-honey">Call your pediatrician</div>
            <p className="body mt-1">Based on what you noted, it’s a good idea to check in with your pediatrician today:</p>
            <ul className="mt-2 space-y-1 text-[14px] text-ivory">{result.reasons.map((r) => <li key={r}>• {r}</li>)}</ul>
          </GlassCard>
        )}
        {result.level === 'ok' && complete && (
          <GlassCard>
            <div className="text-[17px] font-semibold text-mint">Nothing you noted is on the warning list</div>
            <p className="body mt-1">That doesn’t rule out illness. Trust your instincts — if your baby seems unwell or you’re worried, call your pediatrician.</p>
          </GlassCard>
        )}
        {result.level === 'ok' && !complete && <p className="text-center text-[13px] text-mist">{answered} of {symptomQuestions.length} answered</p>}
      </div>
      {answered > 0 && <button type="button" className="btn-ghost mt-3 w-full" onClick={() => setAnswers({})}><RotateCcw size={16} /> Start over</button>}
      <div className="mt-5"><UrgentCard signs={EMERGENCY_SIGNS} compact /></div>
      <Disclaimer className="mt-4">{MEDICAL_DISCLAIMER}</Disclaimer>
    </div>
  );
}
