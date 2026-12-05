import { describe, expect, it } from 'vitest';
import { evaluateSymptoms, symptomQuestions } from '../../src/features/health/symptomCheck';

const okAnswers = () => Object.fromEntries(symptomQuestions.map((q) => [q.id, q.options.find((o) => o.level === 'ok')?.value ?? q.options[0].value]));

describe('symptom observation tool', () => {
  it('covers every area the spec requires', () => {
    const ids = symptomQuestions.map((q) => q.id).join(' ');
    for (const k of ['abdomen', 'stool', 'vomiting', 'feeding', 'diaper', 'alert', 'breath', 'temperature']) expect(ids).toContain(k);
  });
  it('returns ok when nothing concerning is selected (never "rules out")', () => {
    expect(evaluateSymptoms(okAnswers(), 30).level).toBe('ok');
  });
  it('treats fever in a baby under 3 months as urgent', () => {
    const r = evaluateSymptoms({ ...okAnswers(), temperature: 'fever' }, 30);
    expect(r.level).toBe('urgent');
    expect(r.urgentReasons.join(' ')).toMatch(/100\.4/);
  });
  it('every urgent option escalates to urgent', () => {
    for (const q of symptomQuestions) for (const o of q.options.filter((x) => x.level === 'urgent')) {
      expect(evaluateSymptoms({ ...okAnswers(), [q.id]: o.value }, 120).level, `${q.id}:${o.value}`).toBe('urgent');
    }
  });
  it('urgent wins over call-level findings', () => {
    const call = symptomQuestions.flatMap((q) => q.options.filter((o) => o.level === 'call').map((o) => [q.id, o.value] as const));
    const urgent = symptomQuestions.flatMap((q) => q.options.filter((o) => o.level === 'urgent').map((o) => [q.id, o.value] as const));
    if (call.length && urgent.length && call[0][0] !== urgent[0][0]) {
      expect(evaluateSymptoms({ ...okAnswers(), [call[0][0]]: call[0][1], [urgent[0][0]]: urgent[0][1] }, 120).level).toBe('urgent');
    }
  });
});
