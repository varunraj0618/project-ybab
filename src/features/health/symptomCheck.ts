// Interactive symptom OBSERVATION tool. It never diagnoses and never rules out illness.
// It only highlights when answers match commonly published "call the doctor" or "urgent" signs.

export type Level = 'ok' | 'call' | 'urgent';

export interface SymptomOption { value: string; label: string; level: Level; reason?: string }
export interface SymptomQuestion { id: string; label: string; help?: string; options: SymptomOption[] }

export const symptomQuestions: SymptomQuestion[] = [
  { id: 'breathing', label: 'Breathing', options: [
    { value: 'normal', label: 'Breathing comfortably', level: 'ok' },
    { value: 'stuffy', label: 'Stuffy nose but otherwise comfortable', level: 'ok' },
    { value: 'labored', label: 'Working hard to breathe, grunting with each breath, or pauses', level: 'urgent', reason: 'Difficulty breathing' },
    { value: 'blue', label: 'Blue or gray lips, tongue or face', level: 'urgent', reason: 'Blue or gray color' },
  ] },
  { id: 'alertness', label: 'Alertness', options: [
    { value: 'normal', label: 'Usual alertness and responsiveness', level: 'ok' },
    { value: 'sleepier', label: 'Sleepier or fussier than usual', level: 'call', reason: 'Change in alertness' },
    { value: 'lethargic', label: 'Very hard to wake, floppy, or unresponsive', level: 'urgent', reason: 'Unusual lethargy or unresponsiveness' },
  ] },
  { id: 'temperature', label: 'Temperature', help: 'For babies under 3 months, a rectal reading is the most accurate.', options: [
    { value: 'not_measured', label: 'Not measured / seems normal', level: 'ok' },
    { value: 'normal', label: 'Measured below 100.4°F (38°C)', level: 'ok' },
    { value: 'fever', label: 'Rectal 100.4°F (38°C) or higher', level: 'call', reason: 'Fever' },
  ] },
  { id: 'vomiting', label: 'Vomiting pattern', options: [
    { value: 'none', label: 'None, or small spit-ups as usual', level: 'ok' },
    { value: 'more', label: 'Spitting up more than usual', level: 'call', reason: 'Increased spit-up' },
    { value: 'green', label: 'Green (bile-colored) vomit', level: 'urgent', reason: 'Green vomit' },
    { value: 'forceful', label: 'Repeated forceful (projectile) vomiting', level: 'urgent', reason: 'Repeated forceful vomiting' },
  ] },
  { id: 'feeding', label: 'Feeding behavior', options: [
    { value: 'normal', label: 'Feeding as usual', level: 'ok' },
    { value: 'less', label: 'Feeding less than usual', level: 'call', reason: 'Reduced feeding' },
    { value: 'refusing', label: 'Refusing several feeds or too weak to feed', level: 'urgent', reason: 'Significant feeding difficulty' },
  ] },
  { id: 'diapers', label: 'Wet diapers', options: [
    { value: 'normal', label: 'About the usual number', level: 'ok' },
    { value: 'fewer', label: 'Somewhat fewer than usual', level: 'call', reason: 'Fewer wet diapers' },
    { value: 'very_few', label: 'Markedly fewer, or dry for many hours', level: 'urgent', reason: 'Markedly reduced wet diapers' },
  ] },
  { id: 'abdomen', label: 'Abdomen', options: [
    { value: 'soft', label: 'Soft, baby comfortable when touched', level: 'ok' },
    { value: 'gassy', label: 'Soft but gassy or squirmy', level: 'ok' },
    { value: 'firm', label: 'Firm, swollen, or seems painful to touch', level: 'call', reason: 'Firm or swollen belly' },
  ] },
  { id: 'stool', label: 'Stool consistency', options: [
    { value: 'normal', label: 'Soft / usual for my baby', level: 'ok' },
    { value: 'hard', label: 'Hard, dry or pellet-like', level: 'call', reason: 'Hard stools' },
    { value: 'watery', label: 'Very watery or much more frequent', level: 'call', reason: 'Diarrhea' },
    { value: 'blood_pale', label: 'Blood in stool, or white / pale / gray stool', level: 'call', reason: 'Blood or pale stool' },
  ] },
];

export interface SymptomResult { level: Level; reasons: string[]; urgentReasons: string[] }

export function evaluateSymptoms(answers: Record<string, string>, ageDays: number): SymptomResult {
  const reasons: string[] = [];
  const urgentReasons: string[] = [];
  for (const q of symptomQuestions) {
    const opt = q.options.find((o) => o.value === answers[q.id]);
    if (!opt || opt.level === 'ok') continue;
    let level = opt.level;
    // Any fever of 100.4°F+ in a baby younger than 3 months (≈ 90 days) needs immediate medical attention.
    if (q.id === 'temperature' && opt.value === 'fever' && ageDays < 90) level = 'urgent';
    // A firm, swollen belly together with vomiting is an urgent combination.
    if (q.id === 'abdomen' && opt.value === 'firm' && ['green', 'forceful', 'more'].includes(answers.vomiting ?? '')) level = 'urgent';
    const reason = opt.reason ?? q.label;
    if (level === 'urgent') urgentReasons.push(q.id === 'temperature' ? 'Fever of 100.4°F+ in a baby under 3 months' : reason);
    else reasons.push(reason);
  }
  const level: Level = urgentReasons.length ? 'urgent' : reasons.length ? 'call' : 'ok';
  return { level, reasons, urgentReasons };
}
