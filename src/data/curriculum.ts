import type { CurriculumWeek, IllustrationKey, Accent } from '../types';

// IMPORTANT: These are educational weekly themes, not scientifically established developmental
// "leaps" or deadlines. Every baby develops at their own pace. Content is general information
// drawn from the referenced public guidance (CDC, AAP/HealthyChildren.org, NIH, Nemours).

export const URGENT_BASELINE = [
  'Rectal temperature of 100.4°F (38°C) or higher in a baby younger than 3 months',
  'Trouble breathing, blue or gray lips, or pauses in breathing',
  'Unresponsive, very hard to wake, or unusually floppy',
  'Green or repeated forceful vomiting',
  'Markedly fewer wet diapers or refusing several feeds in a row',
];

export const CURRICULUM_DISCLAIMER =
  'Weekly chapters are educational themes, not developmental deadlines. Babies develop at their own pace, and corrected age may apply for babies born early.';

const published: CurriculumWeek[] = [
  {
    week: 1, status: 'published', chapter: 'The Newcomer', mascot: 'stars', accent: 'honey',
    intro: 'Welcome to the world, little one. This week is about rest, feeding, warmth and getting to know each other.',
    skill: {
      skillId: 'active-limb-movement', name: 'Active limb movement',
      whyItMatters: 'Newborn movements — kicking, waving, startling — are driven largely by reflexes and show a nervous system at work. Seeing both sides move is reassuring.',
      observe: ['Arms and legs moving on both sides', 'Startle (Moro) reflex to sudden sounds or movement', 'Rooting and sucking when the cheek is stroked'],
      encourage: ['Short periods of unswaddled awake time on a safe surface', 'Skin-to-skin cuddles while you are awake', 'Gentle talk and touch during diaper changes'],
      visualCue: 'Watch for symmetrical kicks — like pedaling a tiny bike.',
      videoReferences: ['cdc-2m'],
    },
    challenge: {
      title: 'Frequent feeding and cluster feeds',
      description: 'Newborns feed often and may want several feeds close together, especially in the evening.',
      whyItMayOccur: 'Tiny stomachs fill and empty quickly, and frequent feeding helps establish milk supply for breastfeeding families.',
      commonSigns: ['Wanting to feed again soon after a feed', 'Rooting and hands to mouth', 'Fussy evenings with many short feeds'],
      steps: ['Feed on cue rather than by the clock.', 'Set up a feeding station with water, snacks and a phone charger.', 'Share the load: one parent handles burping, diapers and settling.', 'Track feeds and diapers for your first pediatric visit.'],
      avoid: ['Giving water, juice or other drinks — babies are not ready for them in the first months.', 'Propping bottles.'],
      callPediatrician: ['Your baby is very sleepy and hard to wake for feeds', 'Few wet diapers, or yellowing of the skin or eyes that is increasing', 'Feeding is painful or your baby seems unable to latch or suck well'],
      urgentSigns: URGENT_BASELINE,
    },
    activityIds: ['skin-to-skin', 'face-time', 'sway-and-sing'],
    lessonIds: ['getting-enough-milk', 'understanding-hunger-cues', 'safe-newborn-sleep', 'understanding-newborn-movements'],
    references: ['hc-milestones-1m', 'kh-feeding', 'hc-enough-milk', 'hc-safe-sleep'],
  },
  {
    week: 2, status: 'published', chapter: 'The Snuggler', mascot: 'heart', accent: 'rose',
    intro: 'Your baby is learning that you mean comfort. Closeness, voices and touch are everything right now.',
    skill: {
      skillId: 'emotional-connection', name: 'Emotional connection',
      whyItMatters: 'Calming in response to a caregiver builds trust and security — the foundation for later emotional development.',
      observe: ['Settling when picked up or spoken to', 'Quieting at the sound of a familiar voice', 'Relaxing during skin-to-skin'],
      encourage: ['Respond to cries promptly — you cannot spoil a newborn', 'Hold, rock and talk softly', 'Use a consistent calming song'],
      visualCue: 'Notice the moment your baby’s body softens on your chest.',
      videoReferences: ['cdc-2m'],
    },
    challenge: {
      title: 'Newborn skin changes',
      description: 'Peeling, tiny white bumps, blotchy patches, baby acne and cradle cap are common in the early weeks.',
      whyItMayOccur: 'Newborn skin is adjusting to life outside the womb, and pregnancy hormones can cause temporary changes.',
      commonSigns: ['Dry, peeling skin', 'Small red or white bumps on the face', 'Greasy yellow scales on the scalp'],
      steps: ['Bathe gently with plain water or a mild cleanser.', 'Pat dry and use a fragrance-free moisturizer if needed.', 'Leave baby acne alone — it usually fades on its own.'],
      avoid: ['Scrubbing or picking at skin or scales', 'Adult lotions, oils or medicated creams without asking your pediatrician'],
      callPediatrician: ['Rash with fever or your baby seems unwell', 'Blisters, pus, oozing or crusting', 'Yellow skin that is spreading or increasing'],
      urgentSigns: URGENT_BASELINE,
    },
    activityIds: ['skin-to-skin', 'sway-and-sing', 'narrate-the-day'],
    lessonIds: ['cradle-cap-newborn-skin', 'understanding-newborn-crying', 'safe-newborn-sleep', 'getting-out-of-the-house'],
    references: ['hc-skin', 'hc-cradle-cap', 'mp-hormonal', 'hc-social-0-3'],
  },
  {
    week: 3, status: 'published', chapter: 'The Dreamer', mascot: 'moon', accent: 'lavender',
    intro: 'Sleep comes in short stretches around the clock. Gentle day and night cues can help over time.',
    skill: {
      skillId: 'hand-flexibility', name: 'Hand flexibility',
      whyItMatters: 'Newborn hands are often fisted because of the grasp reflex. Hands opening more over time is part of developing hand control.',
      observe: ['Fists relaxing when calm or asleep', 'Fingers opening briefly', 'Grasping your finger when you touch the palm'],
      encourage: ['Gently stroke the back of the hand to invite fingers to open', 'Offer your finger to grasp', 'Hand massage during calm moments'],
      visualCue: 'Look for little starfish hands during calm alert time.',
      videoReferences: ['cdc-2m'],
    },
    challenge: {
      title: 'Day–night confusion',
      description: 'Your baby may sleep a lot during the day and be more awake at night.',
      whyItMayOccur: 'The internal body clock is still developing; newborns do not yet distinguish day from night.',
      commonSigns: ['Long daytime naps', 'Wakeful, alert periods at night', 'Short sleep stretches'],
      steps: ['Bright, social daytimes with natural light.', 'Dark, quiet, boring night feeds.', 'A simple, repeatable bedtime routine.', 'Take turns with night duty so each parent gets a longer sleep block.'],
      avoid: ['Bright screens and play during night feeds', 'Unsafe sleep shortcuts such as couches, inclined products, or soft bedding'],
      callPediatrician: ['Your baby is unusually sleepy and difficult to wake for feeds', 'Noisy or labored breathing during sleep'],
      urgentSigns: URGENT_BASELINE,
    },
    activityIds: ['daylight-walk', 'hand-discovery', 'sway-and-sing'],
    lessonIds: ['day-and-night-rhythm', 'safe-newborn-sleep', 'understanding-newborn-movements', 'getting-enough-milk'],
    references: ['hc-getting-to-sleep', 'kh-sleep-newborn', 'mp-reflexes', 'hc-safe-sleep'],
  },
  {
    week: 4, status: 'published', chapter: 'The Wiggler', mascot: 'baby', accent: 'lavender',
    intro: 'Little wiggles, big effort. Your baby may be practicing short head lifts during tummy time.',
    skill: {
      skillId: 'early-head-control', name: 'Early head control',
      whyItMatters: 'Neck strength is the first step toward rolling, sitting and crawling. CDC lists “holds head up when on tummy” among things most babies do by 2 months.',
      observe: ['Brief head lifts during tummy time', 'Turning the head from side to side when on the tummy', 'Less wobble when held upright (still support the head!)'],
      encourage: ['Chest-to-chest tummy time several times a day', 'Get down to eye level during floor tummy time', 'Use your face and voice as motivation'],
      visualCue: 'A tiny push-up of the head — even for a second — counts.',
      videoReferences: ['cdc-2m'],
    },
    challenge: {
      title: 'Gas, grunting and digestive coordination',
      description: 'Your baby may grunt, strain, squirm and turn red before passing gas or stool.',
      whyItMayOccur: 'Babies are still learning to coordinate the muscles needed to pass stool; swallowed air adds to gassiness.',
      commonSigns: ['Grunting and straining, especially when lying down', 'Pulling legs up', 'Soft stool after a lot of effort'],
      steps: ['Burp during and after feeds.', 'Try gentle bicycle legs and tummy time while awake.', 'Hold your baby upright after feeds.', 'Keep notes of stools to share with your pediatrician.'],
      avoid: ['Rectal stimulation, herbal remedies, water or medicines unless your pediatrician recommends them'],
      callPediatrician: ['Hard, pellet-like stools, or blood in the stool', 'White, pale or very light gray stools', 'Straining with a firm, swollen belly or vomiting'],
      urgentSigns: URGENT_BASELINE,
    },
    activityIds: ['chest-tummy-time', 'bicycle-legs', 'face-time'],
    lessonIds: ['gas-grunting-digestion', 'tummy-time-progression', 'understanding-newborn-movements', 'getting-out-of-the-house'],
    references: ['hc-movement-0-3', 'kh-tummy-time', 'hc-constipation', 'cdc-2m'],
  },
  {
    week: 5, status: 'published', chapter: 'The Watcher', mascot: 'owl', accent: 'sky',
    intro: 'Those eyes are taking it all in. Faces are your baby’s favorite thing to look at.',
    skill: {
      skillId: 'visual-engagement', name: 'Visual engagement',
      whyItMatters: 'Looking at faces supports bonding, attention and early social learning. CDC lists “looks at your face” among things most babies do by 2 months.',
      observe: ['Studying your face up close', 'Brief eye contact during feeds', 'Interest in bold, contrasting patterns'],
      encourage: ['Face-to-face time at 8–12 inches', 'Short high-contrast card sessions', 'Narrate what you see together'],
      visualCue: 'That focused, wide-eyed stare is real work.',
      videoReferences: ['cdc-2m'],
    },
    challenge: {
      title: 'Increasing evening fussiness',
      description: 'Many babies have a fussy period in the late afternoon or evening.',
      whyItMayOccur: 'Crying commonly increases in the first weeks and often peaks in the evening before gradually improving.',
      commonSigns: ['Fussing or crying at similar times each evening', 'Wanting to be held constantly', 'Cluster feeding'],
      steps: ['Dim the lights and lower the noise in the evening.', 'Try holding, swaying, shushing and a walk.', 'Take turns — one parent rests while the other soothes.', 'If you feel overwhelmed, place baby safely in the crib and take a short break.'],
      avoid: ['Shaking a baby — never, under any circumstances', 'Adding stimulation when baby is already overwhelmed'],
      callPediatrician: ['Crying that seems unusual, high-pitched or inconsolable', 'Crying with fever, vomiting, poor feeding or unusual sleepiness'],
      urgentSigns: URGENT_BASELINE,
    },
    activityIds: ['face-time', 'high-contrast-cards', 'sway-and-sing'],
    lessonIds: ['newborn-vision', 'understanding-newborn-crying', 'recognizing-overstimulation', 'day-and-night-rhythm'],
    references: ['cdc-2m', 'hc-calming', 'hc-crying', 'hc-colic'],
  },
  {
    week: 6, status: 'published', chapter: 'The Listener', mascot: 'bunny', accent: 'mint',
    intro: 'Your voice is music. Your baby may quiet, startle or turn toward familiar sounds.',
    skill: {
      skillId: 'sound-awareness', name: 'Response to familiar voices',
      whyItMatters: 'Hearing is essential for language. Reacting to sounds is one of the 2-month CDC milestones (“reacts to loud sounds”).',
      observe: ['Startling or blinking to sudden sounds', 'Quieting when you speak', 'Turning toward your voice (more consistent over coming months)'],
      encourage: ['Talk, read and sing daily', 'Play “where’s the sound?” with a gentle rattle', 'Keep background noise low'],
      visualCue: 'Notice your baby “freeze” to listen when you start talking.',
      videoReferences: ['cdc-2m', 'cdc-4m'],
    },
    challenge: {
      title: 'Increased crying',
      description: 'Crying often reaches its peak in the first couple of months.',
      whyItMayOccur: 'Crying is communication, and many healthy babies go through a period of more crying that then improves.',
      commonSigns: ['Longer crying spells', 'Hard-to-soothe periods', 'Clenched fists or pulling legs up'],
      steps: ['Check basics: hunger, diaper, temperature, tiredness.', 'Use calming techniques — holding, rocking, white-noise-like shushing.', 'Make a “calm-down plan” with your partner, including taking breaks.', 'Remember: it gets better.'],
      avoid: ['Shaking a baby', 'Blaming yourself — crying is not a sign of bad parenting'],
      callPediatrician: ['Crying is unusual for your baby or lasts much longer than usual', 'Crying with fever, vomiting, diarrhea, poor feeding or breathing difficulty'],
      urgentSigns: URGENT_BASELINE,
    },
    activityIds: ['rattle-search', 'narrate-the-day', 'sway-and-sing'],
    lessonIds: ['understanding-newborn-crying', 'early-language-exposure', 'recognizing-overstimulation', 'preparing-pediatrician-visits'],
    references: ['hc-hearing', 'hc-cries', 'hc-calming', 'cdc-2m'],
  },
  {
    week: 7, status: 'published', chapter: 'The Smiler', mascot: 'flower', accent: 'rose',
    intro: 'Watch for those first responsive smiles — many babies smile at their parents around this age.',
    skill: {
      skillId: 'responsive-social-smiling', name: 'Responsive social smiling',
      whyItMatters: 'A social smile is a response to you — an early sign of social connection. CDC lists “smiles when you talk to or smile at her” by 2 months.',
      observe: ['A smile in response to your face or voice', 'Brightening when you approach', 'Smiling while awake (not only in sleep)'],
      encourage: ['Lots of face-to-face time', 'Smile, then pause and wait', 'Celebrate and record the first one!'],
      visualCue: 'Eyes and mouth smiling together, aimed at you.',
      videoReferences: ['cdc-2m'],
    },
    challenge: {
      title: 'Irregular sleep',
      description: 'Sleep can still be unpredictable, with short naps and varied night stretches.',
      whyItMayOccur: 'Sleep patterns are still maturing; growth and developmental changes can shift sleep.',
      commonSigns: ['Naps of very different lengths', 'Night waking that changes from day to day', 'Fighting sleep when overtired'],
      steps: ['Watch for sleepy cues (yawning, staring, fussing) and start winding down.', 'Keep a short, consistent bedtime routine.', 'Place baby on their back in their own sleep space for every sleep.'],
      avoid: ['Soft bedding, pillows or bumpers', 'Letting baby sleep on couches, armchairs or inclined products'],
      callPediatrician: ['Noisy breathing, long pauses in breathing, or snoring that worries you', 'Your baby is unusually sleepy or hard to wake'],
      urgentSigns: URGENT_BASELINE,
    },
    activityIds: ['mirror-play', 'face-time', 'coo-conversation'],
    lessonIds: ['social-vs-reflex-smiles', 'safe-newborn-sleep', 'day-and-night-rhythm', 'recognizing-overstimulation'],
    references: ['cdc-2m', 'hc-social-0-3', 'hc-safe-sleep', 'nih-safe-to-sleep'],
  },
  {
    week: 8, status: 'published', chapter: 'The Coo-er', mascot: 'bird', accent: 'sky',
    intro: 'Ooo and aah! Early sounds beyond crying are the beginning of conversation.',
    skill: {
      skillId: 'vocal-expansion', name: 'Early vocal communication',
      whyItMatters: 'Making sounds other than crying is a 2-month CDC milestone, and cooing (“oooo”, “aahh”) is listed by 4 months.',
      observe: ['Throaty sounds, sighs and gurgles', 'Early vowel-like coos', 'Sounds when you talk to your baby'],
      encourage: ['Copy your baby’s sounds and pause for a reply', 'Narrate your day', 'Sing simple songs with repetition'],
      visualCue: 'Lips shaped into a little “O” — a coo is coming.',
      videoReferences: ['cdc-2m', 'cdc-4m'],
    },
    challenge: {
      title: 'Variable appetite',
      description: 'Your baby may want more one day and less the next.',
      whyItMayOccur: 'Growth patterns, distraction and changing routines can all affect how much babies want to feed.',
      commonSigns: ['Some feeds shorter or longer than usual', 'Periods of more frequent feeding', 'Getting distracted during feeds'],
      steps: ['Follow hunger and fullness cues.', 'Feed in a calm, quiet space if baby is distractible.', 'Watch the bigger picture: diapers, contentment and growth at checkups.'],
      avoid: ['Forcing your baby to finish a bottle', 'Introducing solids, water or other drinks early'],
      callPediatrician: ['Feeding much less than usual for a day or more', 'Fewer wet diapers', 'Signs of illness such as fever, vomiting or lethargy'],
      urgentSigns: URGENT_BASELINE,
    },
    activityIds: ['coo-conversation', 'narrate-the-day', 'floor-tummy-time'],
    lessonIds: ['early-language-exposure', 'responsive-feeding', 'understanding-hunger-cues', 'preparing-pediatrician-visits'],
    references: ['cdc-2m', 'cdc-4m', 'hc-responsive-feeding', 'hc-hearing'],
  },
  {
    week: 9, status: 'published', chapter: 'The Explorer', mascot: 'fox', accent: 'honey',
    intro: 'Eyes follow you around the room now. The world is getting more interesting.',
    skill: {
      skillId: 'visual-tracking', name: 'Improving visual tracking',
      whyItMatters: 'Following movement supports attention and learning. CDC lists “watches you as you move” by 2 months.',
      observe: ['Eyes following your face side to side', 'Watching you walk across the room', 'Looking at a toy for several seconds'],
      encourage: ['Slow side-to-side tracking games', 'Move around while talking so baby can follow you', 'Bold toys at close range'],
      visualCue: 'Eyes gliding smoothly after your face.',
      videoReferences: ['cdc-2m', 'cdc-4m'],
    },
    challenge: {
      title: 'Spit-up and reflux',
      description: 'Spitting up after feeds is common in healthy babies.',
      whyItMayOccur: 'The muscle at the top of the stomach is still maturing, so milk can come back up easily.',
      commonSigns: ['Spit-up after feeds or burps', 'Wet burps', 'Spitting up more when very full or jostled'],
      steps: ['Burp often during feeds.', 'Offer smaller, more frequent feeds if your pediatrician agrees.', 'Keep baby upright after feeds.', 'Avoid tight waistbands or pressure on the tummy after feeds.'],
      avoid: ['Inclined sleepers, wedges or positioners — always sleep flat on the back', 'Changing formula repeatedly without talking to your pediatrician'],
      callPediatrician: ['Poor weight gain or refusing feeds', 'Spit-up with blood or that looks like coffee grounds', 'Spitting up that starts after 6 months or becomes forceful'],
      urgentSigns: URGENT_BASELINE,
    },
    activityIds: ['slow-tracking', 'floor-tummy-time', 'high-contrast-cards'],
    lessonIds: ['infant-reflux', 'newborn-vision', 'responsive-feeding', 'tummy-time-progression'],
    references: ['hc-reflux', 'kh-gerd', 'cdc-2m', 'cdc-4m'],
  },
  {
    week: 10, status: 'published', chapter: 'The Little Lifter', mascot: 'teddy', accent: 'honey',
    intro: 'Stronger every day. Tummy time is building neck and shoulder strength.',
    skill: {
      skillId: 'lifting-head-chest', name: 'Increasing neck strength',
      whyItMatters: 'Lifting the head on the tummy builds the strength needed for pushing up on forearms — listed by CDC around 4 months.',
      observe: ['Holding the head up longer during tummy time', 'Looking around while on the tummy', 'Beginning to push through the forearms'],
      encourage: ['Several short tummy-time sessions daily', 'Rolled towel under the chest for support (supervised)', 'Toys or a mirror at eye level'],
      visualCue: 'Head up, chin off the floor, looking around like a little lion.',
      videoReferences: ['cdc-2m', 'cdc-4m'],
    },
    challenge: {
      title: 'Tummy time frustration',
      description: 'Many babies protest tummy time at first.',
      whyItMayOccur: 'It is hard work for growing muscles, and the view is new.',
      commonSigns: ['Fussing after a short time', 'Face-planting into the mat', 'Rolling to the side'],
      steps: ['Start with chest-to-chest or lap tummy time.', 'Try short sessions after a diaper change, not right after a big feed.', 'Get down on the floor face-to-face.', 'Stop before tears, and try again later.'],
      avoid: ['Tummy time when baby is drowsy or unsupervised', 'Pushing through prolonged crying'],
      callPediatrician: ['Very floppy or very stiff muscle tone', 'Strong preference to turn the head to only one side, or a flat spot developing'],
      urgentSigns: URGENT_BASELINE,
    },
    activityIds: ['floor-tummy-time', 'chest-tummy-time', 'mirror-play'],
    lessonIds: ['tummy-time-progression', 'understanding-newborn-movements', 'getting-out-of-the-house', 'preparing-pediatrician-visits'],
    references: ['kh-tummy-time', 'hc-movement-0-3', 'cdc-4m'],
  },
  {
    week: 11, status: 'published', chapter: 'The Discoverer', mascot: 'elephant', accent: 'sky',
    intro: 'Hands are fascinating! Your baby may start noticing and exploring their own hands.',
    skill: {
      skillId: 'hand-awareness', name: 'Growing hand awareness',
      whyItMatters: 'Looking at hands and bringing them to the mouth are early steps toward reaching and grasping. CDC lists both by 4 months.',
      observe: ['Watching their hands', 'Bringing hands together', 'Sucking on fists or fingers'],
      encourage: ['Hand discovery play', 'Offer an easy-to-hold rattle briefly', 'Floor time with hands free'],
      visualCue: 'Hands held up in front of the face, being studied like treasure.',
      videoReferences: ['cdc-4m'],
    },
    challenge: {
      title: 'Confusing hunger cues',
      description: 'Hands to mouth can mean hunger — or just exploring and self-soothing.',
      whyItMayOccur: 'As babies discover their hands, sucking on fists becomes a way to explore and calm down, not only a sign of hunger.',
      commonSigns: ['Sucking on hands soon after a full feed', 'Fussing that does not settle with feeding', 'Shorter, distracted feeds'],
      steps: ['Look at the whole picture: time since last feed, rooting, lip smacking, fussiness.', 'Try comfort, a burp or a change if your baby just ate.', 'Offer a feed if early hunger cues continue.'],
      avoid: ['Assuming every fuss means hunger — or that none do', 'Forcing feeds'],
      callPediatrician: ['Feeding much less than usual', 'Concerns about weight gain or diapers'],
      urgentSigns: URGENT_BASELINE,
    },
    activityIds: ['hand-discovery', 'floor-tummy-time', 'coo-conversation'],
    lessonIds: ['understanding-hunger-cues', 'responsive-feeding', 'getting-enough-milk', 'early-language-exposure'],
    references: ['cdc-4m', 'hc-responsive-feeding', 'hc-enough-milk'],
  },
  {
    week: 12, status: 'published', chapter: 'The Chatterbox', mascot: 'duckling', accent: 'honey',
    intro: 'Let’s talk! Your baby may coo back when you speak — real back-and-forth.',
    skill: {
      skillId: 'conversation-turns', name: 'Back-and-forth interaction',
      whyItMatters: 'Taking turns with sounds builds the rhythm of conversation. CDC lists “makes sounds back when you talk to him” by 4 months.',
      observe: ['Cooing after you speak', 'Pausing as if waiting for you', 'Smiling and wiggling during “chats”'],
      encourage: ['Coo conversations with long pauses', 'Copy and expand on baby’s sounds', 'Read and sing daily'],
      visualCue: 'You talk, baby listens, baby coos, you answer — that’s a conversation!',
      videoReferences: ['cdc-4m'],
    },
    challenge: {
      title: 'Overstimulation',
      description: 'With more awareness comes more input — and sometimes it is too much.',
      whyItMayOccur: 'Babies are taking in more of the world but still need help managing stimulation.',
      commonSigns: ['Turning away, arching or yawning', 'Sudden fussiness during play', 'Trouble settling after visitors or outings'],
      steps: ['Watch for break signals and pause.', 'Move to a quiet, dim space and hold baby close.', 'Keep play sessions short and plan downtime after busy events.'],
      avoid: ['Passing baby around to many people when they are fussy', 'Loud, bright environments for long periods'],
      callPediatrician: ['Baby seems inconsolable for long periods', 'Changes in behavior along with fever, poor feeding or lethargy'],
      urgentSigns: URGENT_BASELINE,
    },
    activityIds: ['coo-conversation', 'narrate-the-day', 'mirror-play'],
    lessonIds: ['recognizing-overstimulation', 'early-language-exposure', 'social-vs-reflex-smiles', 'understanding-newborn-crying'],
    references: ['cdc-4m', 'hc-hearing', 'hc-calming'],
  },
  {
    week: 13, status: 'published', chapter: 'The Little Adventurer', mascot: 'lion', accent: 'honey',
    intro: 'Three months of wonders! Steadier head, bigger smiles and a growing personality.',
    skill: {
      skillId: 'steady-head', name: 'Increasing head stability',
      whyItMatters: 'A steadier head supports looking around, feeding and later sitting. CDC lists “holds head steady without support when you are holding him” by 4 months.',
      observe: ['Less head wobble when held upright', 'Looking around while on your shoulder', 'Pushing up on forearms during tummy time'],
      encourage: ['Upright cuddles facing outward (with support)', 'Daily floor and tummy time', 'Supported looking-around walks'],
      visualCue: 'Head held up proudly on your shoulder, scanning the room.',
      videoReferences: ['cdc-4m'],
    },
    challenge: {
      title: 'Changing sleep and awake patterns',
      description: 'Awake periods get longer and sleep patterns may shift.',
      whyItMayOccur: 'As babies become more alert and their body clocks mature, sleep and wake patterns naturally change.',
      commonSigns: ['Longer awake windows', 'Shifts in nap times', 'Some nights better, some worse'],
      steps: ['Keep a consistent bedtime routine.', 'Offer naps when you see sleepy cues.', 'Continue back-to-sleep in a bare crib or bassinet.', 'Check your baby is not showing signs of rolling if you swaddle — stop swaddling when they do.'],
      avoid: ['Swaddling once baby shows signs of trying to roll', 'Soft bedding or inclined sleep products'],
      callPediatrician: ['Loss of skills your baby had', 'Persistent concerns about sleep, breathing or feeding'],
      urgentSigns: URGENT_BASELINE,
    },
    activityIds: ['floor-tummy-time', 'daylight-walk', 'slow-tracking'],
    lessonIds: ['day-and-night-rhythm', 'safe-newborn-sleep', 'tummy-time-progression', 'preparing-pediatrician-visits'],
    references: ['cdc-4m', 'hc-milestones-3m', 'hc-safe-sleep'],
  },
];

// Extensible structure for weeks 14–52: chapters are "planned" until curriculum content is published
// (via a data update or the curriculum_weeks table). Mascots rotate through the illustration set.
const rotation: { mascot: IllustrationKey; accent: Accent }[] = [
  { mascot: 'bunny', accent: 'mint' }, { mascot: 'owl', accent: 'sky' }, { mascot: 'bird', accent: 'sky' },
  { mascot: 'fox', accent: 'honey' }, { mascot: 'elephant', accent: 'sky' }, { mascot: 'duckling', accent: 'honey' },
  { mascot: 'teddy', accent: 'honey' }, { mascot: 'flower', accent: 'rose' }, { mascot: 'lion', accent: 'honey' },
];

const planned: CurriculumWeek[] = Array.from({ length: 52 - 13 }, (_, i) => {
  const week = 14 + i;
  const r = rotation[i % rotation.length];
  return {
    week, status: 'planned', chapter: `Chapter ${week}`, mascot: r.mascot, accent: r.accent,
    intro: 'This chapter is being written. Meanwhile, use the CDC milestone checkpoints and play ideas in the library.',
    activityIds: [], lessonIds: [], references: [week <= 26 ? (week <= 17 ? 'cdc-4m' : 'cdc-6m') : 'cdc-6m'],
  };
});

export const curriculum: CurriculumWeek[] = [...published, ...planned];
export const TOTAL_WEEKS = 52;
export const PUBLISHED_WEEKS = published.length;

export function getWeek(week: number): CurriculumWeek | undefined {
  return curriculum.find((w) => w.week === week);
}

export function clampWeek(week: number): number {
  return Math.min(TOTAL_WEEKS, Math.max(1, week));
}
