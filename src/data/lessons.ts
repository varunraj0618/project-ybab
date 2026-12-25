import type { LessonCategory, ParentingLesson } from '../types';

export const lessonCategories: Record<LessonCategory, string> = {
  feeding: 'Feeding & nutrition',
  digestion: 'Gas & digestion',
  sleep: 'Sleep & routines',
  physical: 'Physical development',
  'vision-hearing': 'Vision & hearing',
  emotional: 'Emotional development',
  language: 'Language & communication',
  skin: 'Newborn skin care',
  safety: 'Infant safety',
  wellbeing: 'Caregiver wellbeing',
};

// Educational summaries written in plain language from the cited public guidance.
// They are general information, not individual medical advice.
export const lessons: ParentingLesson[] = [
  {
    id: 'gas-grunting-digestion', title: 'Gas, grunting and digestion', category: 'digestion', readMinutes: 4, cover: 'bottle', accent: 'mint',
    summary: 'Why newborns grunt, strain and seem gassy — and gentle ways to help.',
    explanation: [
      'Young babies are still learning to coordinate the muscles used to pass gas and stool. Grunting, going red in the face and squirming before a bowel movement are very common in the first months, even when the stool that follows is soft.',
      'Swallowed air during feeding or crying can add to gassiness. Most babies grow out of this as their digestive system and coordination mature.',
    ],
    guidance: [
      'Burp during and after feeds — try over the shoulder, sitting upright supported, or across your lap.',
      'Check the latch or bottle position; pausing mid-feed can reduce swallowed air.',
      'Offer supervised tummy time while awake and gentle “bicycle legs” to help your baby move.',
      'Keep notes on feeds and diapers to share with your pediatrician if you are worried.',
    ],
    safety: [
      'Do not give herbal remedies, teas, water or medicines unless your pediatrician recommends them.',
      'Call your pediatrician if straining comes with hard, pellet-like stools, blood, a swollen hard belly, vomiting, or poor feeding.',
    ],
    references: ['hc-constipation', 'kh-colic', 'hc-colic'],
  },
  {
    id: 'getting-out-of-the-house', title: 'Getting out of the house', category: 'wellbeing', readMinutes: 4, cover: 'bird', accent: 'sky',
    summary: 'Short, low-pressure outings — car seat basics, packing and timing.',
    explanation: [
      'Fresh air and a change of scenery can help parents feel more like themselves. Short, simple outings are a good start.',
      'Plan around feeds rather than the clock, and give yourself extra time — leaving the house takes longer with a newborn.',
    ],
    guidance: [
      'Pack a small bag the night before: diapers, wipes, a change of clothes, burp cloth and feeding supplies.',
      'Use a rear-facing car safety seat for every car ride, installed according to the seat and vehicle manuals.',
      'Dress your baby in about one more layer than you are comfortable in, and avoid bulky coats under car seat straps.',
      'Choose places where you can sit, feed and change comfortably; keep the first trips short.',
    ],
    safety: [
      'Babies should not sleep for long periods in car seats outside the car; move them to a flat, firm sleep surface when you arrive.',
      'Keep young babies out of direct sun and away from people who are sick; ask your pediatrician about crowds in the early weeks.',
    ],
    references: ['hc-car-seats', 'hc-safe-sleep'],
  },
  {
    id: 'understanding-newborn-crying', title: 'Understanding newborn crying', category: 'emotional', readMinutes: 5, cover: 'heart', accent: 'rose',
    summary: 'Crying is communication. Many babies cry more in the first weeks, often in the evening.',
    explanation: [
      'Crying is how babies communicate hunger, tiredness, discomfort, or a need to be close. Crying often increases in the first weeks and is commonly worse in the late afternoon and evening, then gradually improves.',
      'Responding to your baby does not spoil them — it helps them feel safe.',
    ],
    guidance: [
      'Run through the basics: hunger, diaper, temperature, burping, tiredness, need for closeness.',
      'Try calming techniques: holding close, gentle rocking or swaying, shushing or white-noise-like sounds, a walk, or a pacifier.',
      'Reduce stimulation — dim lights, quieter room.',
      'If you feel overwhelmed, put your baby down safely on their back in the crib and take a few minutes to calm down. Ask for help.',
    ],
    safety: [
      'Never shake a baby. If you are frustrated, place the baby in a safe sleep space and step away briefly.',
      'Call your pediatrician if crying is unusual for your baby, high-pitched, inconsolable for long periods, or comes with fever, poor feeding, vomiting or unusual sleepiness.',
    ],
    references: ['hc-crying', 'hc-calming', 'hc-cries', 'cdc-2m'],
  },
  {
    id: 'cradle-cap-newborn-skin', title: 'Cradle cap and newborn skin', category: 'skin', readMinutes: 3, cover: 'bunny', accent: 'honey',
    summary: 'Flaky scalp, baby acne and peeling skin are common and usually harmless.',
    explanation: [
      'Newborn skin goes through many changes. Peeling, small white bumps, baby acne (sometimes linked to hormones from pregnancy) and cradle cap — greasy, yellowish scales on the scalp — are common.',
      'Most of these settle on their own over weeks to months with gentle care.',
    ],
    guidance: [
      'Bathe with plain water or a mild baby cleanser; a few baths a week is usually enough in the early weeks.',
      'For cradle cap, gently wash the scalp and loosen scales with a soft brush. Ask your pediatrician before using oils or medicated shampoos.',
      'Pat skin dry, and use a fragrance-free moisturizer for dry areas if needed.',
    ],
    safety: [
      'Never leave a baby alone in or near bath water, even for a moment.',
      'Call your pediatrician for rashes with fever, blisters, oozing or crusting, rashes that spread quickly, or if your baby seems unwell.',
    ],
    references: ['hc-cradle-cap', 'kh-cradle-cap', 'hc-skin', 'mp-hormonal'],
  },
  {
    id: 'tummy-time-progression', title: 'Tummy time progression', category: 'physical', readMinutes: 4, cover: 'teddy', accent: 'honey',
    summary: 'Short, frequent, supervised tummy time builds neck, shoulder and core strength.',
    explanation: [
      'Babies sleep on their backs, so awake time on the tummy gives them practice lifting the head, pushing up and moving. It also helps reduce flat spots on the back of the head.',
      'Start early with short sessions a few times a day and build up as your baby gets stronger.',
    ],
    guidance: [
      'Begin with chest-to-chest time on a reclined parent or across your lap.',
      'Try short sessions after diaper changes or naps, when your baby is awake and alert.',
      'Get down at eye level — your face is the best motivator. Add a baby-safe mirror or high-contrast card.',
      'Stop when your baby is tired or upset, and try again later.',
    ],
    safety: [
      'Tummy time is only for when your baby is awake and supervised.',
      'If your baby gets sleepy, place them on their back in a safe sleep space.',
    ],
    references: ['kh-tummy-time', 'hc-movement-0-3', 'cdc-2m'],
  },
  {
    id: 'understanding-newborn-movements', title: 'Understanding newborn movements', category: 'physical', readMinutes: 4, cover: 'baby', accent: 'lavender',
    summary: 'Startles, jerky arms and tight fists are part of normal newborn reflexes.',
    explanation: [
      'Newborns are born with reflexes such as the startle (Moro) reflex, rooting, sucking and grasping. Movements can look jerky or trembly because the nervous system is still maturing.',
      'Over the first months, many reflexes fade and movements become smoother and more purposeful.',
    ],
    guidance: [
      'Give your baby floor time on a safe surface to stretch and kick.',
      'Notice whether both arms and legs move — share anything one-sided with your pediatrician.',
      'Swaddling can calm startles in young babies; stop swaddling once your baby shows signs of starting to roll.',
    ],
    safety: [
      'Call your pediatrician if movements seem rhythmic and repetitive and you cannot stop them by gently holding the limb, if your baby is unusually floppy or stiff, or if one side moves much less than the other.',
    ],
    references: ['mp-reflexes', 'hc-movement-0-3', 'hc-safe-sleep'],
  },
  {
    id: 'getting-enough-milk', title: 'Getting enough milk', category: 'feeding', readMinutes: 5, cover: 'bottle', accent: 'mint',
    summary: 'Wet diapers, stools, weight checks and contentment after feeds are helpful signs.',
    explanation: [
      'It is hard to see how much a breastfed baby drinks, so parents look at other signs: regular wet and dirty diapers, steady weight gain at checkups, and a baby who seems satisfied after most feeds.',
      'Newborns feed often — commonly 8 or more times in 24 hours in the early weeks — and feeding patterns change as babies grow.',
    ],
    guidance: [
      'Feed on cue rather than by the clock in the early weeks.',
      'Track diapers for a few days if you are unsure; your pediatrician can tell you what to expect for your baby’s age.',
      'Ask for help from a lactation professional or your pediatrician if feeding is painful or difficult.',
    ],
    safety: [
      'Call your pediatrician promptly if your baby has markedly fewer wet diapers, is very sleepy and hard to wake for feeds, seems weak while feeding, or has yellowing skin that is increasing.',
    ],
    references: ['hc-enough-milk', 'hc-breastfeeding', 'kh-feeding'],
  },
  {
    id: 'day-and-night-rhythm', title: 'Day and night rhythm', category: 'sleep', readMinutes: 4, cover: 'moon', accent: 'lavender',
    summary: 'Newborns don’t know day from night yet — gentle cues help their rhythm develop.',
    explanation: [
      'Newborns sleep in short stretches around the clock. Their internal body clock develops over the first months.',
      'Light, activity and routine during the day — and calm, dim, quiet nights — help babies gradually tell the difference.',
    ],
    guidance: [
      'Keep daytime bright and social: open curtains, talk and play during awake times.',
      'Keep night feeds calm: low light, quiet voices, minimal play.',
      'Start a short, simple bedtime routine — for example a bath or diaper change, feed, song, then bed.',
    ],
    safety: [
      'Always place your baby on their back to sleep, on a firm, flat surface with no pillows, blankets, bumpers or soft toys.',
    ],
    references: ['hc-getting-to-sleep', 'kh-sleep-newborn', 'hc-safe-sleep'],
  },
  {
    id: 'newborn-vision', title: 'Newborn vision', category: 'vision-hearing', readMinutes: 3, cover: 'owl', accent: 'sky',
    summary: 'Newborns see best up close and love faces and bold contrast.',
    explanation: [
      'At birth babies see most clearly at close range — about the distance to a parent’s face while feeding. They are drawn to faces and to bold, high-contrast patterns.',
      'Over the first months, focusing and following moving objects improve.',
    ],
    guidance: [
      'Spend face-to-face time close up and let your baby study your expressions.',
      'Show simple black-and-white or bold patterns for short periods — printed cards work well.',
      'Slowly move your face or a toy side to side to encourage tracking.',
    ],
    safety: [
      'Mention to your pediatrician if your baby does not seem to look at faces, if eyes appear cloudy or white in photos, or if eyes consistently turn in or out after the early months.',
    ],
    references: ['hc-milestones-1m', 'cdc-2m', 'cdc-4m'],
  },
  {
    id: 'early-language-exposure', title: 'Early language exposure', category: 'language', readMinutes: 4, cover: 'duckling', accent: 'honey',
    summary: 'Talking, reading and singing every day builds the foundations of language.',
    explanation: [
      'Babies learn language long before they speak. Hearing your voice, watching your face and taking turns “talking” all build early communication skills.',
      'Responding to coos and sounds teaches the rhythm of conversation.',
    ],
    guidance: [
      'Narrate your day: “Now we’re changing your diaper.”',
      'Pause after you speak so your baby has a turn; copy their sounds back.',
      'Read and sing daily, even to newborns.',
      'Limit background TV; screen time is not recommended for children under 2 except video calls with loved ones.',
    ],
    safety: [
      'Babies should startle or react to loud sounds. If your baby does not seem to respond to sounds, ask your pediatrician about a hearing check.',
    ],
    references: ['hc-hearing', 'cdc-2m', 'cdc-4m'],
  },
  {
    id: 'safe-newborn-sleep', title: 'Safe newborn sleep', category: 'safety', readMinutes: 5, cover: 'moon', accent: 'lavender',
    summary: 'Back to sleep, on a firm flat surface, in your room, with nothing else in the crib.',
    explanation: [
      'Following safe sleep guidance lowers the risk of sudden infant death syndrome (SIDS) and other sleep-related deaths.',
      'The core message: babies sleep alone, on their backs, in a crib, bassinet or play yard with a firm, flat mattress and fitted sheet.',
    ],
    guidance: [
      'Place your baby on their back for every sleep — naps and nights.',
      'Keep the sleep area bare: no pillows, blankets, bumpers or soft toys.',
      'Room-share (baby in their own sleep space in your room), ideally for at least the first 6 months.',
      'Avoid overheating, and keep your baby’s environment smoke-free.',
    ],
    safety: [
      'Do not let your baby sleep on a couch, armchair, or inclined product, or routinely in car seats, swings or carriers outside of travel.',
      'If you feed your baby in your bed, move them back to their own sleep space before you fall asleep.',
    ],
    references: ['hc-safe-sleep', 'nih-safe-to-sleep', 'nichd-sids', 'kh-sids'],
  },
  {
    id: 'understanding-hunger-cues', title: 'Understanding hunger cues', category: 'feeding', readMinutes: 3, cover: 'bottle', accent: 'mint',
    summary: 'Hands to mouth, rooting and lip smacking come before crying.',
    explanation: [
      'Babies show early hunger cues such as bringing hands to mouth, turning toward the breast or bottle (rooting), and smacking or licking lips. Crying is a late hunger cue.',
      'Fullness cues include slowing down, closing the mouth, turning away and relaxed hands.',
    ],
    guidance: [
      'Try feeding at early cues — a calm baby feeds more easily.',
      'Remember that not every fuss is hunger: try comfort, burping or a diaper change too.',
      'Let your baby stop when they show fullness cues.',
    ],
    safety: ['Call your pediatrician if your baby is often too sleepy to feed, refuses feeds, or you are worried about intake.'],
    references: ['hc-responsive-feeding', 'cdc-2m', 'cdc-4m'],
  },
  {
    id: 'recognizing-overstimulation', title: 'Recognizing overstimulation', category: 'emotional', readMinutes: 3, cover: 'elephant', accent: 'sky',
    summary: 'Looking away, yawning and fussing can mean “I need a break.”',
    explanation: [
      'Babies can only take in so much at once. When they have had enough, they may turn their head away, yawn, arch, frown, or become fussy.',
      'Learning these signals helps you know when to play and when to wind down.',
    ],
    guidance: [
      'When you see “break” signals, pause: lower your voice, dim the lights, hold your baby close.',
      'Keep play sessions short and follow your baby’s lead.',
      'Plan quieter time after busy outings or visits.',
    ],
    safety: ['If your baby is persistently inconsolable or this is unusual behavior, contact your pediatrician.'],
    references: ['cdc-2m', 'hc-calming'],
  },
  {
    id: 'social-vs-reflex-smiles', title: 'Social smiles versus reflex smiles', category: 'emotional', readMinutes: 3, cover: 'flower', accent: 'rose',
    summary: 'Early sleepy smiles are reflexes; responsive smiles often appear by around 2 months.',
    explanation: [
      'Newborns often smile in their sleep or randomly — these are reflexive. A social smile is a response to you: your face, voice or smile.',
      'CDC lists “smiles when you talk to or smile at her” among things most babies do by 2 months. Every baby has their own timing.',
    ],
    guidance: [
      'Give lots of face-to-face time, smile and talk warmly.',
      'Pause and wait — give your baby time to respond.',
      'Record the first responsive smile in Magic Memories!',
    ],
    safety: ['If you have concerns about your baby’s social responses, talk with your pediatrician and ask about developmental screening.'],
    references: ['cdc-2m', 'hc-social-0-3'],
  },
  {
    id: 'infant-reflux', title: 'Infant reflux', category: 'digestion', readMinutes: 4, cover: 'fox', accent: 'honey',
    summary: 'Spit-up is common in healthy babies; know when it needs a doctor.',
    explanation: [
      'Many healthy babies spit up because the muscle between the esophagus and stomach is still maturing. A baby who spits up but is growing well and seems comfortable is often called a “happy spitter.”',
      'Spitting up usually improves as babies grow, often by around their first birthday.',
    ],
    guidance: [
      'Burp often and avoid overfeeding.',
      'Hold your baby upright for a while after feeds.',
      'Keep a burp cloth handy and keep notes to share with your pediatrician.',
    ],
    safety: [
      'Keep putting your baby to sleep on their back on a flat surface — do not use wedges or inclined sleepers for reflux.',
      'Seek care for green or bloody vomit, forceful or repeated vomiting, poor weight gain, refusing feeds, or signs of dehydration.',
    ],
    references: ['hc-reflux', 'kh-gerd', 'hc-safe-sleep'],
  },
  {
    id: 'responsive-feeding', title: 'Responsive feeding', category: 'feeding', readMinutes: 4, cover: 'heart', accent: 'mint',
    summary: 'Following your baby’s hunger and fullness signals builds trust and healthy habits.',
    explanation: [
      'Responsive feeding means watching your baby’s cues and responding: feeding when they are hungry and stopping when they are full.',
      'It applies to breast milk and formula feeding, and later to solid foods.',
    ],
    guidance: [
      'Hold your baby close and make eye contact during feeds.',
      'For bottle feeding, try paced feeding: hold the bottle more horizontally and pause regularly.',
      'Don’t push your baby to finish a bottle if they show fullness cues.',
      'Babies are not ready for other foods, water or drinks for about the first 6 months — ask your pediatrician.',
    ],
    safety: ['Never prop a bottle or leave a baby alone while feeding.'],
    references: ['hc-responsive-feeding', 'cdc-2m', 'hc-feeding'],
  },
  {
    id: 'preparing-pediatrician-visits', title: 'Preparing for pediatrician visits', category: 'wellbeing', readMinutes: 3, cover: 'stars', accent: 'lavender',
    summary: 'Bring questions, notes and observations — you know your baby best.',
    explanation: [
      'Well-baby visits track growth and development, provide vaccines and give you time to ask questions.',
      'Your observations matter. Notes on feeding, sleep, diapers and new skills help the visit go well.',
    ],
    guidance: [
      'Write your questions down before the visit (Little Bean’s Developmental Passport can help).',
      'Share any concerns — including loss of skills — and ask about developmental screening.',
      'Bring the diaper bag, a change of clothes and something to feed.',
    ],
    safety: ['Between visits, call your pediatrician whenever you are worried. For emergencies, call 911.'],
    references: ['hc-well-child', 'cdc-2m', 'cdc-4m'],
  },
  {
    id: 'batting-and-reaching', title: 'Batting and early reaching', category: 'physical', readMinutes: 4, cover: 'bunny', accent: 'mint',
    summary: 'Swinging at a toy is purposeful movement, even when the hand misses.',
    explanation: [
      'By about 4 months, CDC lists “uses his arm to swing at toys” and “holds a toy when you put it in his hand” among things most babies do. Reaching out and grabbing on purpose is listed later, around 6 months.',
      'A miss still counts. Your baby is learning where their arm is and how far the toy sits.',
    ],
    guidance: [
      'Offer a light toy just within reach during awake floor time, then the other side.',
      'Place a toy in the palm and let your baby hold it. If it drops, offer it again once.',
      'Celebrate the swipe. Accuracy is not the goal yet.',
    ],
    safety: [
      'Stay with your baby. Use toys that are too big to choke on and have no small or loose parts.',
      'Do not hang toys over the crib or tie anything to the sleep space.',
    ],
    references: ['cdc-4m', 'cdc-6m', 'hc-movement-0-3'],
  },
  {
    id: 'rolling-safety', title: 'Rolling and safe surfaces', category: 'safety', readMinutes: 4, cover: 'elephant', accent: 'sky',
    summary: 'Babies can roll earlier than you expect. Treat every surface as if a roll could happen today.',
    explanation: [
      'CDC lists rolling from tummy to back among things most babies do by 6 months. Some babies roll sooner, sometimes during tummy time, with little warning.',
      'A baby who can roll needs a sleep space where rolling is safe: flat on the back, in their own crib or bassinet, with nothing soft around them.',
    ],
    guidance: [
      'Stop swaddling as soon as your baby shows signs of rolling or trying to roll.',
      'Keep one hand on your baby during diaper changes. Never leave them on a bed, couch, or changing table.',
      'If they roll during tummy time, that session is done — place them on their back to rest.',
    ],
    safety: [
      'Back to sleep, every sleep, on a firm flat surface with no pillows, blankets, bumpers, or positioners.',
      'Do not use wedges or inclined products to “keep them from rolling.”',
    ],
    references: ['cdc-6m', 'hc-safe-sleep', 'nih-safe-to-sleep'],
  },
  {
    id: 'safe-toys-and-mouthing', title: 'Safe toys once hands get busy', category: 'safety', readMinutes: 4, cover: 'owl', accent: 'sky',
    summary: 'A stronger grasp means toys go to the mouth. Choose them as if they will.',
    explanation: [
      'Holding a toy, bringing hands to the mouth, and later putting objects in the mouth are how babies learn. CDC lists holding an offered toy and hands-to-mouth by about 4 months, and mouthing objects to explore by about 6 months.',
      'Anything your baby can grab should be safe to mouth.',
    ],
    guidance: [
      'Pick light rattles and teethers made for infants, too large to fit entirely in the mouth.',
      'Check for cracks, loose pieces, long strings, and small parts before every play.',
      'Wash toys that have been mouthed.',
    ],
    safety: [
      'Skip amber necklaces, teething jewelry, and anything that can break into pieces.',
      'Never leave your baby alone with a toy.',
    ],
    references: ['cdc-4m', 'cdc-6m', 'mp-newborn-care'],
  },
  {
    id: 'chuckles-and-social-play', title: 'Chuckles and social play', category: 'emotional', readMinutes: 3, cover: 'bird', accent: 'sky',
    summary: 'A little chuckle is a conversation. Full laughs often come a bit later.',
    explanation: [
      'CDC lists two social milestones around 4 months: smiling on their own to get your attention, and chuckling — not yet a full laugh — when you try to make them laugh. Laughing is listed by about 6 months.',
      'Your baby may also look, move, or make a sound to keep you playing. That is them running the game.',
    ],
    guidance: [
      'Try one gentle game at a time: peek-a-boo, a silly face, or copying their sound.',
      'Pause after your turn so they can answer with a smile, wiggle, or chuckle.',
      'If they look away, the game is over for now. Try again when they are fresh.',
    ],
    safety: ['Keep play gentle. If you feel frustrated by crying, put your baby safely in the crib and take a short break. Never shake a baby.'],
    references: ['cdc-4m', 'cdc-6m', 'hc-social-0-3'],
  },
  {
    id: 'four-month-well-visit', title: 'The 4-month well visit', category: 'wellbeing', readMinutes: 4, cover: 'fox', accent: 'honey',
    summary: 'This visit is for growth, development questions, and the vaccines your pediatrician recommends — plus your questions.',
    explanation: [
      'Around 4 months, most families have a well-baby visit. Your pediatrician looks at growth, feeding, sleep, and development, and offers the vaccines on your baby’s schedule.',
      'CDC’s 4-month milestone list is a guide to what most babies do by this age, not a test your baby has to pass on a birthday.',
    ],
    guidance: [
      'Bring notes: feeds, diapers, sleep, new sounds, and anything that worries you.',
      'Ask about skills you have not seen yet, and about any skill your baby used to do and has stopped.',
      'Ask when to call about fever now that your baby is past the newborn months.',
    ],
    safety: ['Call your pediatrician between visits if you are worried. If your baby is struggling to breathe, unresponsive, or looks very ill, call 911.'],
    references: ['cdc-4m', 'hc-well-child', 'hc-fever'],
  },
  {
    id: 'drooling-and-chewing', title: 'Drooling and chewing on hands', category: 'physical', readMinutes: 3, cover: 'duckling', accent: 'honey',
    summary: 'Wet chins and fist-chewing are common long before the first tooth.',
    explanation: [
      'Bringing hands to the mouth is a 4-month CDC milestone. Extra drool often shows up in these months as babies mouth their hands and, later, toys. It does not always mean a tooth is coming.',
      'First teeth often arrive later. Your pediatrician can look if you are unsure.',
    ],
    guidance: [
      'Offer a clean finger or a solid infant teether to mouth while you watch.',
      'Pat drool dry so the chin does not get sore. A fragrance-free balm is fine if the skin looks irritated.',
      'Keep feeds and the bigger picture in mind: drool alone is not a reason to start other foods or drinks.',
    ],
    safety: [
      'Do not use numbing gels, amber necklaces, or home remedies unless your pediatrician recommends them.',
      'Babies are not ready for water, juice, or solid foods for about the first 6 months — ask your pediatrician before offering anything besides breast milk or formula.',
    ],
    references: ['cdc-4m', 'hc-responsive-feeding', 'hc-feeding'],
  },
  {
    id: 'finding-your-voice', title: 'Turning toward your voice', category: 'vision-hearing', readMinutes: 3, cover: 'teddy', accent: 'honey',
    summary: 'Looking for the person who is talking is a listening milestone, not a party trick.',
    explanation: [
      'CDC lists “turns head towards the sound of your voice” among things most babies do by 4 months, along with cooing and making sounds back when you talk.',
      'Some babies turn consistently earlier, some later. A baby who does not startle to sounds, or who has stopped responding to voices, deserves a conversation with your pediatrician.',
    ],
    guidance: [
      'Talk from the side during calm, alert time and watch for a still, a look, or a turn.',
      'Keep everyday noise down so your voice is easy to find. Narrate what you are doing.',
      'Read and sing even when your baby does not “answer” yet. Hearing language still counts.',
    ],
    safety: ['Use ordinary voices. Very loud sounds close to the ear are not a test and can be uncomfortable.'],
    references: ['cdc-4m', 'hc-hearing', 'cdc-2m'],
  },
];

export const lessonById = Object.fromEntries(lessons.map((l) => [l.id, l])) as Record<string, ParentingLesson>;
