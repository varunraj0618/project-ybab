import type { ActivityDefinition, PlayCategory } from '../types';

export const playCategories: Record<PlayCategory, string> = {
  'tummy-time': 'Supervised tummy time',
  'face-to-face': 'Face-to-face interaction',
  'visual-tracking': 'Visual tracking',
  'gentle-movement': 'Gentle movement',
  'talk-sing': 'Talking & singing',
  'skin-to-skin': 'Awake skin-to-skin bonding',
  'high-contrast': 'High-contrast stimulation',
};

const SUPERVISE = 'Stay with your baby the whole time and keep the activity calm and gentle.';
const STOP = 'Stop if your baby looks away, fusses or seems tired — that means “break, please.”';

export const activities: ActivityDefinition[] = [
  {
    id: 'chest-tummy-time', title: 'Chest-to-chest tummy time', category: 'tummy-time', illustration: 'teddy', accent: 'honey',
    benefit: 'Early head lifting and neck strength, with the comfort of being close.', duration: '1–3 minutes, a few times a day',
    steps: ['Recline comfortably and lay your baby tummy-down on your chest.', 'Talk or sing so your baby wants to lift their head to see you.', 'Support the head if it wobbles, and let your baby rest between tries.'],
    safety: [SUPERVISE, 'Only while you are fully awake — move your baby to their back in their own sleep space if they get sleepy.', STOP],
  },
  {
    id: 'floor-tummy-time', title: 'Floor tummy time with a friend', category: 'tummy-time', illustration: 'lion', accent: 'honey',
    benefit: 'Strengthens neck, shoulders and arms for pushing up later.', duration: '2–5 minutes, several times a day as tolerated',
    steps: ['Lay a blanket on the floor and place your baby on their tummy.', 'Lie down face-to-face, or place a baby-safe mirror or high-contrast card in front.', 'Cheer for tiny head lifts. End before your baby gets upset.'],
    safety: [SUPERVISE, 'Use a firm, clean surface away from pets, stairs and edges.', STOP],
  },
  {
    id: 'face-time', title: 'Face-to-face gazing', category: 'face-to-face', illustration: 'heart', accent: 'rose',
    benefit: 'Visual engagement and emotional connection.', duration: '2–5 minutes',
    steps: ['Hold your baby about 8–12 inches from your face in good light.', 'Make slow, exaggerated expressions — smile, open your mouth, raise your eyebrows.', 'Pause and watch. Copy any expression your baby makes.'],
    safety: [SUPERVISE, STOP],
  },
  {
    id: 'slow-tracking', title: 'Slow side-to-side tracking', category: 'visual-tracking', illustration: 'owl', accent: 'sky',
    benefit: 'Practices following movement with the eyes, and later the head.', duration: '1–3 minutes',
    steps: ['With your baby on their back or held upright, show your face or a bold toy at close range.', 'When your baby focuses, move it slowly to one side, then back to the center.', 'Repeat a few times in each direction, then rest.'],
    safety: [SUPERVISE, 'Use toys with no small parts and nothing that can come loose.', STOP],
  },
  {
    id: 'bicycle-legs', title: 'Gentle bicycle legs', category: 'gentle-movement', illustration: 'bunny', accent: 'mint',
    benefit: 'Body awareness and movement; many parents find it comforting for a gassy baby.', duration: '1–2 minutes',
    steps: ['Lay your baby on their back on a safe surface.', 'Hold the lower legs and slowly move them in a gentle cycling motion.', 'Add a song and watch your baby’s reactions.'],
    safety: [SUPERVISE, 'Move slowly and never force a limb.', STOP],
  },
  {
    id: 'sway-and-sing', title: 'Sway and sing', category: 'gentle-movement', illustration: 'moon', accent: 'lavender',
    benefit: 'Calming rhythm, bonding and early listening.', duration: '3–5 minutes',
    steps: ['Hold your baby securely, head and neck supported.', 'Sway gently side to side while singing or humming a simple song.', 'Use the same song at calm-down times to build a soothing routine.'],
    safety: ['Keep movements smooth and gentle — never shake a baby.', STOP],
  },
  {
    id: 'narrate-the-day', title: 'Narrate your day', category: 'talk-sing', illustration: 'duckling', accent: 'honey',
    benefit: 'Language exposure and familiarity with your voice.', duration: 'Anytime — 5 minutes or more',
    steps: ['Talk to your baby about what you are doing: changing, dressing, cooking.', 'Use a warm, sing-song voice and look at your baby as you speak.', 'Pause often to give your baby a “turn.”'],
    safety: ['Keep background TV off so your voice is the star.'],
  },
  {
    id: 'coo-conversation', title: 'Coo conversations', category: 'talk-sing', illustration: 'bird', accent: 'sky',
    benefit: 'Back-and-forth communication — the foundation of conversation.', duration: '2–5 minutes',
    steps: ['Wait for your baby to make a sound.', 'Copy it back with a smile, then pause.', 'See how many “turns” you can take together.'],
    safety: [STOP],
  },
  {
    id: 'rattle-search', title: 'Where’s the sound?', category: 'talk-sing', illustration: 'elephant', accent: 'sky',
    benefit: 'Sound awareness and turning toward sounds.', duration: '1–2 minutes',
    steps: ['With your baby calm and alert, gently shake a soft rattle to one side of their head, out of view.', 'Watch whether your baby stills, blinks or looks toward the sound.', 'Repeat on the other side.'],
    safety: ['Use gentle sounds — never right next to the ear.', STOP],
  },
  {
    id: 'skin-to-skin', title: 'Awake skin-to-skin cuddle', category: 'skin-to-skin', illustration: 'baby', accent: 'rose',
    benefit: 'Bonding, calming and warmth.', duration: '10–20 minutes',
    steps: ['Undress your baby down to the diaper and hold them upright on your bare chest.', 'Cover your baby’s back with a light blanket.', 'Relax, breathe slowly and talk or hum softly.'],
    safety: ['Only while you are awake and alert; keep your baby’s face visible and airway clear.', 'If you feel drowsy, move your baby to their own safe sleep space.'],
  },
  {
    id: 'high-contrast-cards', title: 'High-contrast card time', category: 'high-contrast', illustration: 'stars', accent: 'lavender',
    benefit: 'Bold patterns are easy for young babies to see and focus on.', duration: '1–3 minutes (printed cards preferred)',
    steps: ['Print a card from the Play Studio or show one briefly on screen.', 'Hold it 8–12 inches from your baby’s face.', 'Switch patterns when interest fades, then return to real-world play.'],
    safety: ['Keep screen time brief — printed cards and your face are best.', STOP],
  },
  {
    id: 'hand-discovery', title: 'Hand discovery play', category: 'face-to-face', illustration: 'fox', accent: 'honey',
    benefit: 'Hand awareness and bringing hands together.', duration: '2–4 minutes',
    steps: ['Gently open your baby’s hands and stroke the palms.', 'Bring the hands together at the midline and clap softly.', 'Offer a light, easy-to-grasp rattle to hold briefly.'],
    safety: [SUPERVISE, 'Use toys that are too large to fit in the mouth and have no loose parts.', STOP],
  },
  {
    id: 'mirror-play', title: 'Mirror smiles', category: 'face-to-face', illustration: 'flower', accent: 'rose',
    benefit: 'Visual engagement and social smiling.', duration: '2–3 minutes',
    steps: ['Hold your baby in front of a baby-safe mirror or prop an unbreakable mirror for tummy time.', 'Smile and talk about the faces you see.', 'Wait for a response — a smile, coo or wiggle.'],
    safety: ['Use shatterproof baby mirrors only.', STOP],
  },
  {
    id: 'daylight-walk', title: 'Daytime outdoor stroll', category: 'gentle-movement', illustration: 'bird', accent: 'mint',
    benefit: 'Daylight and new sights may support day–night rhythm; fresh air for you too.', duration: '10–20 minutes',
    steps: ['Choose a mild part of the day and dress your baby appropriately.', 'Point out and name things you see.', 'Keep your baby shaded from direct sun.'],
    safety: ['Use a stroller or carrier according to the manufacturer’s instructions, keeping your baby’s face visible.'],
  },
  {
    id: 'toy-batting', title: 'Bat the toy', category: 'visual-tracking', illustration: 'bunny', accent: 'mint',
    benefit: 'Practices swinging an arm toward something interesting — aim comes later.', duration: '2–3 minutes',
    steps: ['Lay your baby on their back on a firm, safe surface.', 'Hold a light, colorful toy just within reach, off to one side.', 'Wait for a swipe. Cheer softly, then offer the other side.'],
    safety: [SUPERVISE, 'Use a toy too big to fit in the mouth, with no small or loose parts.', 'Do not tie toys to the crib or leave anything over the sleep space.', STOP],
  },
  {
    id: 'offered-rattle', title: 'Offer a rattle', category: 'gentle-movement', illustration: 'owl', accent: 'sky',
    benefit: 'Holding a toy placed in the hand builds grasp and attention.', duration: '1–3 minutes',
    steps: ['Choose a light rattle or ring your baby can wrap fingers around.', 'Place it in the palm and let your baby hold it — do not force a grip.', 'If it drops, that is part of the game. Offer it again once or twice, then rest.'],
    safety: [SUPERVISE, 'Toys should be too large to choke on and free of strings, buttons and loose pieces.', STOP],
  },
  {
    id: 'chuckle-play', title: 'Try for a chuckle', category: 'face-to-face', illustration: 'bird', accent: 'sky',
    benefit: 'Silly faces and gentle peek-a-boo invite early chuckles and back-and-forth play.', duration: '2–4 minutes',
    steps: ['Get face to face when your baby is calm and alert.', 'Try one gentle game: a slow peek-a-boo, a raspberry sound, or a silly face.', 'Pause and watch. A smile or little chuckle is a full reply — copy it and take another turn.'],
    safety: [SUPERVISE, 'Keep it gentle. Loud surprises and vigorous bouncing are not needed.', STOP],
  },
  {
    id: 'forearm-tummy', title: 'Forearm push practice', category: 'tummy-time', illustration: 'elephant', accent: 'sky',
    benefit: 'Builds the shoulder and chest strength used to push up on elbows.', duration: '1–3 minutes, a few times a day',
    steps: ['Place your baby on their tummy on a firm mat.', 'Lie in front and talk so they want to look up.', 'A small rolled towel under the chest can help them rest on their forearms. Remove it as they get stronger.'],
    safety: [SUPERVISE, 'Only while your baby is awake. If they roll or tire, move them to their back.', 'Stop swaddling for sleep once your baby is rolling or trying to roll.', STOP],
  },
  {
    id: 'safe-mouthing', title: 'Supervised mouthing', category: 'gentle-movement', illustration: 'duckling', accent: 'honey',
    benefit: 'Hands and safe teethers are how babies explore texture — a learning activity, not a problem to stop.', duration: '2–5 minutes',
    steps: ['Wash your hands and offer a clean finger or a solid teether made for infants.', 'Let your baby bring it to their mouth. Name what they feel: “cold,” “bumpy,” “smooth.”', 'Take it away when the session ends and wash it.'],
    safety: [SUPERVISE, 'No amber necklaces, numbing gels, small parts, or anything that can break off.', 'Do not offer water, juice, ice, or foods unless your pediatrician has said your baby is ready.', STOP],
  },
  {
    id: 'voice-beside', title: 'Voice from the side', category: 'talk-sing', illustration: 'teddy', accent: 'honey',
    benefit: 'Turning toward a familiar voice is an early listening skill.', duration: '1–2 minutes',
    steps: ['With your baby calm, speak softly from one side, just out of view.', 'Use their name and a short phrase: “Hi, I am over here.”', 'Watch for a still, a look, or a head turn. Then switch sides.'],
    safety: ['Use a normal, gentle voice — never a loud sound next to the ear.', STOP],
  },
];

export const activityById = Object.fromEntries(activities.map((a) => [a.id, a])) as Record<string, ActivityDefinition>;
