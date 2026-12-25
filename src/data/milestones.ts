// CDC "Learn the Signs. Act Early." milestone checklists (what most babies — 75% or more — do by each age).
// Copied verbatim from cdc.gov pages verified on 2026-12-04. Not a screening tool.
export interface MilestoneCheckpoint {
  months: number;
  referenceId: string;
  groups: { area: string; items: string[] }[];
}

export const milestoneCheckpoints: MilestoneCheckpoint[] = [
  {
    months: 2, referenceId: 'cdc-2m',
    groups: [
      { area: 'Social/Emotional', items: ['Calms down when spoken to or picked up', 'Looks at your face', 'Seems happy to see you when you walk up to her', 'Smiles when you talk to or smile at her'] },
      { area: 'Language/Communication', items: ['Makes sounds other than crying', 'Reacts to loud sounds'] },
      { area: 'Cognitive', items: ['Watches you as you move', 'Looks at a toy for several seconds'] },
      { area: 'Movement/Physical', items: ['Holds head up when on tummy', 'Moves both arms and both legs', 'Opens hands briefly'] },
    ],
  },
  {
    months: 4, referenceId: 'cdc-4m',
    groups: [
      { area: 'Social/Emotional', items: ['Smiles on his own to get your attention', 'Chuckles (not yet a full laugh) when you try to make him laugh', 'Looks at you, moves, or makes sounds to get or keep your attention'] },
      { area: 'Language/Communication', items: ['Makes sounds like “oooo”, “aahh” (cooing)', 'Makes sounds back when you talk to him', 'Turns head towards the sound of your voice'] },
      { area: 'Cognitive', items: ['If hungry, opens mouth when he sees breast or bottle', 'Looks at her hands with interest'] },
      { area: 'Movement/Physical', items: ['Holds head steady without support when you are holding him', 'Holds a toy when you put it in his hand', 'Uses his arm to swing at toys', 'Brings hands to mouth', 'Pushes up onto elbows/forearms when on tummy'] },
    ],
  },
  {
    months: 6, referenceId: 'cdc-6m',
    groups: [
      { area: 'Social/Emotional', items: ['Knows familiar people', 'Likes to look at self in a mirror', 'Laughs'] },
      { area: 'Language/Communication', items: ['Takes turns making sounds with you', 'Blows “raspberries” (sticks tongue out and blows)', 'Makes squealing noises'] },
      { area: 'Cognitive', items: ['Puts things in her mouth to explore them', 'Reaches to grab a toy she wants', 'Closes lips to show she doesn’t want more food'] },
      { area: 'Movement/Physical', items: ['Rolls from tummy to back', 'Pushes up with straight arms when on tummy', 'Leans on hands to support herself when sitting'] },
    ],
  },
];

export const ACT_EARLY_NOTE =
  'You know your child best. If your baby is not meeting one or more milestones, has lost skills they once had, or you have other concerns, talk with your pediatrician and ask about developmental screening. (CDC, Learn the Signs. Act Early.)';
