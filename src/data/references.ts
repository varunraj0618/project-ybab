import type { Reference } from '../types';

// Every URL below was opened and confirmed live on the verification date (see docs/REFERENCES.md).
// Do not add references without opening them first. Do not invent citations or video links.
const V = '2026-12-04';
const HC = 'HealthyChildren.org (American Academy of Pediatrics)';

export const references: Record<string, Reference> = Object.fromEntries(
  (
    [
      ['cdc-2m', 'Milestones by 2 Months (with milestone photos & videos)', 'CDC — Learn the Signs. Act Early.', 'https://www.cdc.gov/act-early/milestones/2-months.html', 'milestones'],
      ['cdc-4m', 'Milestones by 4 Months (with milestone photos & videos)', 'CDC — Learn the Signs. Act Early.', 'https://www.cdc.gov/act-early/milestones/4-months.html', 'milestones'],
      ['cdc-6m', 'Milestones by 6 Months (with milestone photos & videos)', 'CDC — Learn the Signs. Act Early.', 'https://www.cdc.gov/act-early/milestones/6-months.html', 'milestones'],
      ['hc-safe-sleep', "A Parent's Guide to Safe Sleep", HC, 'https://www.healthychildren.org/English/ages-stages/baby/sleep/Pages/A-Parents-Guide-to-Safe-Sleep.aspx', 'article'],
      ['hc-sleep', 'Baby sleep (topic hub)', HC, 'https://www.healthychildren.org/English/ages-stages/baby/sleep/Pages/default.aspx', 'article'],
      ['hc-getting-to-sleep', 'Getting Your Baby to Sleep', HC, 'https://www.healthychildren.org/English/ages-stages/baby/sleep/Pages/Getting-Your-Baby-to-Sleep.aspx', 'article'],
      ['nih-safe-to-sleep', 'Safe to Sleep campaign', 'NIH — Eunice Kennedy Shriver NICHD', 'https://safetosleep.nichd.nih.gov/', 'article'],
      ['nichd-sids', 'Sudden Infant Death Syndrome (SIDS)', 'NIH — NICHD', 'https://www.nichd.nih.gov/health/topics/sids', 'article'],
      ['hc-crying', 'Crying & colic (topic hub)', HC, 'https://www.healthychildren.org/English/ages-stages/baby/crying-colic/Pages/default.aspx', 'article'],
      ['hc-calming', 'Calming a Fussy Baby', HC, 'https://www.healthychildren.org/English/ages-stages/baby/crying-colic/Pages/Calming-A-Fussy-Baby.aspx', 'article'],
      ['hc-colic', 'Colic', HC, 'https://www.healthychildren.org/English/ages-stages/baby/crying-colic/Pages/Colic.aspx', 'article'],
      ['hc-cries', "Responding to Your Baby's Cries", HC, 'https://www.healthychildren.org/English/ages-stages/baby/crying-colic/Pages/Responding-to-Your-Babys-Cries.aspx', 'article'],
      ['hc-fever', 'Fever and Your Baby', HC, 'https://www.healthychildren.org/English/health-issues/conditions/fever/Pages/Fever-and-Your-Baby.aspx', 'article'],
      ['hc-feeding', 'Feeding & nutrition (topic hub)', HC, 'https://www.healthychildren.org/English/ages-stages/baby/feeding-nutrition/Pages/default.aspx', 'article'],
      ['hc-breastfeeding', 'Breastfeeding (topic hub)', HC, 'https://www.healthychildren.org/English/ages-stages/baby/breastfeeding/Pages/default.aspx', 'article'],
      ['hc-enough-milk', 'How to Tell if Baby is Getting Enough Milk', HC, 'https://www.healthychildren.org/English/ages-stages/baby/breastfeeding/Pages/How-to-Tell-if-Baby-is-Getting-Enough-Milk.aspx', 'article'],
      ['hc-responsive-feeding', 'Is Your Baby Hungry or Full? Responsive Feeding Explained', HC, 'https://www.healthychildren.org/English/ages-stages/baby/feeding-nutrition/Pages/Is-Your-Baby-Hungry-or-Full-Responsive-Feeding-Explained.aspx', 'article'],
      ['hc-skin', 'Bathing & skin care (topic hub)', HC, 'https://www.healthychildren.org/English/ages-stages/baby/bathing-skin-care/Pages/default.aspx', 'article'],
      ['hc-cradle-cap', 'Cradle Cap', HC, 'https://www.healthychildren.org/English/ages-stages/baby/bathing-skin-care/Pages/Cradle-Cap.aspx', 'article'],
      ['hc-milestones-1m', 'Developmental Milestones: 1 Month', HC, 'https://www.healthychildren.org/English/ages-stages/baby/Pages/Developmental-Milestones-1-Month.aspx', 'article'],
      ['hc-milestones-3m', 'Developmental Milestones: 3 Months', HC, 'https://www.healthychildren.org/English/ages-stages/baby/Pages/Developmental-Milestones-3-Months.aspx', 'article'],
      ['hc-social-0-3', 'Emotional and Social Development: Birth to 3 Months', HC, 'https://www.healthychildren.org/English/ages-stages/baby/Pages/Emotional-and-Social-Development-Birth-to-3-Months.aspx', 'article'],
      ['hc-movement-0-3', 'Movement: Birth to 3 Months', HC, 'https://www.healthychildren.org/English/ages-stages/baby/Pages/Movement-Birth-to-Three-Months.aspx', 'article'],
      ['hc-hearing', 'Hearing and Making Sounds', HC, 'https://www.healthychildren.org/English/ages-stages/baby/Pages/Hearing-and-Making-Sounds.aspx', 'article'],
      ['hc-reflux', 'GERD & Reflux in Infants', HC, 'https://www.healthychildren.org/English/health-issues/conditions/abdominal/Pages/GERD-Reflux.aspx', 'article'],
      ['hc-constipation', 'Constipation', HC, 'https://www.healthychildren.org/English/health-issues/conditions/abdominal/Pages/Constipation.aspx', 'article'],
      ['hc-diapers', 'Diapers & clothing (topic hub)', HC, 'https://www.healthychildren.org/English/ages-stages/baby/diapers-clothing/Pages/default.aspx', 'article'],
      ['hc-well-child', 'Well-Child Care: A Check-Up for Success', HC, 'https://www.healthychildren.org/English/family-life/health-management/Pages/Well-Child-Care-A-Check-Up-for-Success.aspx', 'article'],
      ['hc-car-seats', 'Car Safety Seats: Information for Families', HC, 'https://www.healthychildren.org/English/safety-prevention/on-the-go/Pages/Car-Safety-Seats-Information-for-Families.aspx', 'article'],
      ['hc-baby', 'Baby (ages & stages hub)', HC, 'https://www.healthychildren.org/English/ages-stages/baby/Pages/default.aspx', 'article'],
      ['mp-reflexes', 'Infant reflexes', 'MedlinePlus (U.S. National Library of Medicine, NIH)', 'https://medlineplus.gov/ency/article/003292.htm', 'article'],
      ['mp-hormonal', 'Hormonal effects in newborns', 'MedlinePlus (NIH)', 'https://medlineplus.gov/ency/article/001911.htm', 'article'],
      ['mp-newborn-care', 'Infant and Newborn Care', 'MedlinePlus (NIH)', 'https://medlineplus.gov/infantandnewborncare.html', 'article'],
      ['kh-sleep-newborn', 'Sleep and Your Newborn', "Nemours KidsHealth (Nemours Children's Health)", 'https://kidshealth.org/en/parents/sleepnewborn.html', 'article'],
      ['kh-feeding', 'Feeding Your Newborn', 'Nemours KidsHealth', 'https://kidshealth.org/en/parents/feednewborn.html', 'article'],
      ['kh-tummy-time', 'Tummy Time', 'Nemours KidsHealth', 'https://kidshealth.org/en/parents/tummy-time.html', 'article'],
      ['kh-colic', 'Colic', 'Nemours KidsHealth', 'https://kidshealth.org/en/parents/colic.html', 'article'],
      ['kh-constipation', 'Constipation', 'Nemours KidsHealth', 'https://kidshealth.org/en/parents/constipation.html', 'article'],
      ['kh-cradle-cap', 'Cradle Cap', 'Nemours KidsHealth', 'https://kidshealth.org/en/parents/cradle-cap.html', 'article'],
      ['kh-fever', 'Fever', 'Nemours KidsHealth', 'https://kidshealth.org/en/parents/fever.html', 'article'],
      ['kh-gerd', 'Gastroesophageal Reflux (GER)', 'Nemours KidsHealth', 'https://kidshealth.org/en/parents/gerd-reflux.html', 'article'],
      ['kh-hiccup', 'What Causes Hiccups?', 'Nemours KidsHealth', 'https://kidshealth.org/en/parents/hiccup.html', 'article'],
      ['kh-sids', 'Sudden Infant Death Syndrome (SIDS)', 'Nemours KidsHealth', 'https://kidshealth.org/en/parents/sids.html', 'article'],
    ] as const
  ).map(([id, title, publisher, url, kind]) => [id, { id, title, publisher, url, kind, verifiedOn: V } satisfies Reference]),
);

export const ALLOWED_REFERENCE_HOSTS = ['www.cdc.gov', 'www.healthychildren.org', 'safetosleep.nichd.nih.gov', 'www.nichd.nih.gov', 'medlineplus.gov', 'kidshealth.org'];

export function getReference(id: string): Reference | undefined {
  return references[id];
}
