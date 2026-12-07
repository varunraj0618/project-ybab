import type { DevelopmentalSkill, SkillCategory } from '../types';

export const skillCategories: Record<SkillCategory, string> = {
  physical: 'Physical development',
  cognitive: 'Cognitive development',
  'vision-hearing': 'Vision & hearing',
  communication: 'Communication',
  'social-emotional': 'Social & emotional',
  'fine-motor': 'Fine motor skills',
  'gross-motor': 'Gross motor skills',
};

// Observations are a family keepsake, not a clinical assessment or score.
export const skills: DevelopmentalSkill[] = [
  { id: 'active-limb-movement', name: 'Active limb movement', category: 'gross-motor', description: 'Moves both arms and both legs.', lookFor: 'Kicking and waving on both sides during awake time.' },
  { id: 'emotional-connection', name: 'Emotional connection', category: 'social-emotional', description: 'Calms when spoken to or picked up.', lookFor: 'Settling to your voice, touch or being held.' },
  { id: 'hand-flexibility', name: 'Hand flexibility', category: 'fine-motor', description: 'Opens hands briefly.', lookFor: 'Fists relaxing and fingers opening, especially when calm.' },
  { id: 'sound-awareness', name: 'Sound awareness', category: 'vision-hearing', description: 'Reacts to loud sounds; quiets or turns to familiar voices.', lookFor: 'Startles, blinks or stills to sounds; responds to your voice.' },
  { id: 'early-head-control', name: 'Early head control', category: 'gross-motor', description: 'Briefly lifts head during tummy time.', lookFor: 'Short head lifts or turning the head side to side on the tummy.' },
  { id: 'visual-engagement', name: 'Visual engagement', category: 'vision-hearing', description: 'Looks at your face.', lookFor: 'Studying faces up close; brief eye contact.' },
  { id: 'responsive-social-smiling', name: 'Responsive social smiling', category: 'social-emotional', description: 'Smiles when you talk to or smile at baby.', lookFor: 'A smile in response to you — not just in sleep.' },
  { id: 'vocal-expansion', name: 'Vocal expansion', category: 'communication', description: 'Makes sounds other than crying.', lookFor: 'Little throaty sounds, sighs and early coos.' },
  { id: 'visual-tracking', name: 'Visual tracking', category: 'cognitive', description: 'Watches you as you move.', lookFor: 'Eyes (and later head) following a face or toy.' },
  { id: 'lifting-head-chest', name: 'Lifting head on tummy', category: 'physical', description: 'Holds head up when on tummy.', lookFor: 'Head held up for longer stretches; pushing on forearms later.' },
  { id: 'hand-awareness', name: 'Hand awareness', category: 'cognitive', description: 'Looks at hands with interest.', lookFor: 'Watching or bringing hands together in front of the face.' },
  { id: 'conversation-turns', name: 'Back-and-forth sounds', category: 'communication', description: 'Makes sounds back when you talk.', lookFor: 'Coos in response to your voice, then pausing for you.' },
  { id: 'steady-head', name: 'Steadier head when held', category: 'physical', description: 'Holds head steady without support when held.', lookFor: 'Less wobble when held upright on your shoulder.' },
  { id: 'hands-to-mouth', name: 'Hands to mouth', category: 'fine-motor', description: 'Brings hands to mouth.', lookFor: 'Sucking on fists or fingers, exploring with hands.' },
  { id: 'swing-at-toys', name: 'Swinging at toys', category: 'gross-motor', description: 'Uses an arm to swing at toys.', lookFor: 'A swipe or bat toward a toy held nearby. Aim gets better later.' },
  { id: 'holds-offered-toy', name: 'Holding an offered toy', category: 'fine-motor', description: 'Holds a toy when you put it in their hand.', lookFor: 'Fingers closing around a rattle or ring placed in the palm.' },
  { id: 'early-chuckle', name: 'Early chuckles', category: 'social-emotional', description: 'Chuckles when you try to make them laugh.', lookFor: 'A little chuckle during play with you — not yet a full belly laugh.' },
  { id: 'smiles-for-attention', name: 'Smiles to get attention', category: 'social-emotional', description: 'Smiles on their own to get your attention.', lookFor: 'A smile aimed at you, as if inviting you into the game.' },
  { id: 'forearm-push', name: 'Pushing up on forearms', category: 'physical', description: 'Pushes up onto elbows or forearms during tummy time.', lookFor: 'Chest lifting off the floor, weight on the forearms, head up.' },
  { id: 'turns-to-voice', name: 'Turning toward a voice', category: 'vision-hearing', description: 'Turns the head toward the sound of your voice.', lookFor: 'Looking or turning when you speak from one side.' },
];

export const skillById = Object.fromEntries(skills.map((s) => [s.id, s])) as Record<string, DevelopmentalSkill>;
