import type { IllustrationKey } from '../types';

export interface HealthGuide {
  id: string;
  title: string;
  illustration: IllustrationKey;
  summary: string;
  oftenNormal: string[];
  tryAtHome: string[];
  callPediatrician: string[];
  seekUrgentCare: string[];
  references: string[];
}

export const EMERGENCY_SIGNS = [
  'Rectal temperature of 100.4°F (38°C) or higher in a baby younger than 3 months',
  'Green (bile-colored) vomit, or repeated forceful vomiting',
  'Difficulty breathing — working hard to breathe, grunting with every breath, or pauses in breathing',
  'Blue or gray lips, tongue or face',
  'Unresponsive, or very difficult to wake',
  'Significant feeding difficulties — refusing several feeds or too weak to feed',
  'Markedly reduced wet diapers',
  'Unusual lethargy or floppiness',
];

export const MEDICAL_DISCLAIMER =
  'Project YBAB provides general educational information only. It is not medical advice, does not diagnose conditions, and cannot rule out illness. Always contact your pediatrician with concerns. In an emergency, call 911 (or your local emergency number).';

export const healthGuides: HealthGuide[] = [
  {
    id: 'gas-grunting', title: 'Gas and grunting', illustration: 'bottle',
    summary: 'Grunting, squirming and passing gas are very common in young babies.',
    oftenNormal: ['Grunting or straining before gas or stool', 'Red face while pushing, followed by soft stool', 'More gas after feeds or crying'],
    tryAtHome: ['Burp during and after feeds', 'Supervised tummy time and gentle bicycle legs', 'Hold upright after feeds'],
    callPediatrician: ['Hard, pellet-like stools or blood in stool', 'Pale, white or gray stools', 'Poor feeding or fewer wet diapers'],
    seekUrgentCare: ['Firm, swollen belly with vomiting', 'Green or repeated forceful vomiting', 'Fever of 100.4°F+ (rectal) under 3 months'],
    references: ['hc-constipation', 'hc-colic', 'kh-colic'],
  },
  {
    id: 'constipation', title: 'Constipation', illustration: 'bunny',
    summary: 'Stool patterns vary a lot between babies. Constipation is about hard stools, not just how often.',
    oftenNormal: ['Breastfed babies may go several days between soft stools after the early weeks', 'Stool color varies — yellow, green or brown'],
    tryAtHome: ['Track stool frequency and consistency', 'Gentle bicycle legs and tummy massage', 'Ask your pediatrician before any remedy'],
    callPediatrician: ['Hard, dry, pellet-like stools', 'Blood in stool', 'Constipation in the first weeks of life', 'Pale or white stools'],
    seekUrgentCare: ['Swollen, hard belly with vomiting', 'Baby seems very unwell or lethargic'],
    references: ['hc-constipation', 'kh-constipation'],
  },
  {
    id: 'dyschezia', title: 'Straining with soft stools (infant dyschezia)', illustration: 'baby',
    summary: 'Some young babies strain and cry for several minutes before passing a soft stool. This is often a coordination issue that improves with time.',
    oftenNormal: ['Straining, crying or turning red for a few minutes, then a soft stool', 'Otherwise feeding well and growing'],
    tryAtHome: ['Give your baby time — they are learning to coordinate pushing and relaxing', 'Tummy time and bicycle legs during awake time', 'Avoid rectal stimulation unless your pediatrician advises it'],
    callPediatrician: ['Stools are hard or pellet-like', 'Blood in stool, or pale/white stools', 'Poor feeding or weight gain concerns'],
    seekUrgentCare: ['Swollen belly with vomiting', 'Fever of 100.4°F+ (rectal) under 3 months'],
    references: ['hc-constipation', 'kh-constipation', 'hc-colic'],
  },
  {
    id: 'reflux', title: 'Reflux and spit-up', illustration: 'fox',
    summary: 'Spitting up is common in healthy babies and usually improves with time.',
    oftenNormal: ['Small spit-ups after feeds or burps', 'Comfortable, growing baby who spits up (a “happy spitter”)'],
    tryAtHome: ['Burp often and avoid overfeeding', 'Keep upright after feeds', 'Always sleep flat on the back — no wedges or inclined sleepers'],
    callPediatrician: ['Poor weight gain or refusing feeds', 'Spit-up with blood or coffee-ground appearance', 'Persistent irritability with feeds'],
    seekUrgentCare: ['Green vomit', 'Repeated forceful (projectile) vomiting', 'Signs of dehydration: markedly fewer wet diapers, very sleepy'],
    references: ['hc-reflux', 'kh-gerd'],
  },
  {
    id: 'hiccups', title: 'Hiccups', illustration: 'duckling',
    summary: 'Hiccups are very common in babies and usually don’t bother them.',
    oftenNormal: ['Hiccups after feeds', 'Hiccups that stop on their own'],
    tryAtHome: ['Pause the feed and burp', 'Feed when calm, before baby is very hungry', 'Let them pass — most babies are not bothered'],
    callPediatrician: ['Hiccups that seem to interfere with feeding or sleep frequently', 'Hiccups with frequent spit-up and irritability'],
    seekUrgentCare: ['Any breathing difficulty'],
    references: ['kh-hiccup', 'hc-reflux'],
  },
  {
    id: 'crying', title: 'Crying', illustration: 'heart',
    summary: 'Crying is normal communication and often peaks in the first couple of months.',
    oftenNormal: ['Fussy periods in the evening', 'Crying that settles with feeding, holding or soothing'],
    tryAtHome: ['Check hunger, diaper, temperature and tiredness', 'Hold, rock, sway, shush, walk', 'Take breaks — place baby safely in the crib if you feel overwhelmed'],
    callPediatrician: ['Crying that is unusual, high-pitched or won’t stop', 'Crying with fever, vomiting or poor feeding'],
    seekUrgentCare: ['Inconsolable crying with fever under 3 months, lethargy, or breathing difficulty', 'Any possible injury or if anyone has shaken the baby'],
    references: ['hc-crying', 'hc-calming', 'hc-colic', 'hc-cries'],
  },
  {
    id: 'feeding-discomfort', title: 'Feeding discomfort', illustration: 'bottle',
    summary: 'Pulling off, fussing or arching during feeds can have many causes, from fast flow to swallowed air.',
    oftenNormal: ['Occasional fussiness during feeds', 'Pulling off to burp or look around'],
    tryAtHome: ['Burp mid-feed', 'Try paced bottle feeding or a calmer, darker room', 'Check latch and positioning; ask a lactation professional for help'],
    callPediatrician: ['Feeding much less than usual', 'Coughing or choking with most feeds', 'Pain with feeds or poor weight gain'],
    seekUrgentCare: ['Refusing several feeds in a row', 'Too weak or sleepy to feed', 'Markedly fewer wet diapers'],
    references: ['hc-responsive-feeding', 'hc-enough-milk', 'kh-feeding'],
  },
  {
    id: 'sleep-concerns', title: 'Sleep concerns', illustration: 'moon',
    summary: 'Newborn sleep is short and irregular. Safety matters more than schedules.',
    oftenNormal: ['Short sleep stretches day and night', 'Noisy, irregular breathing during sleep that settles', 'Day–night confusion in the early weeks'],
    tryAtHome: ['Back to sleep, on a firm, flat, bare surface, in your room', 'Bright days, dark nights', 'A short bedtime routine'],
    callPediatrician: ['Snoring, noisy breathing or pauses that worry you', 'Unusual sleepiness or difficulty waking for feeds'],
    seekUrgentCare: ['Pauses in breathing, blue/gray color, or baby is limp or unresponsive — call 911'],
    references: ['hc-safe-sleep', 'nih-safe-to-sleep', 'kh-sleep-newborn'],
  },
];
