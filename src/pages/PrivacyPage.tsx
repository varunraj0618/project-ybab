import { PageHeader, GlassCard } from '../components/ui';

const sections: [string, string[]][] = [
  ['What we collect', ['Your email address (for sign-in with a password or a magic link), your display name and role.', 'Your baby’s nickname, date of birth and optional due date — a nickname is fine; you don’t need to use a legal name.', 'What you choose to record: observations, activities, lessons, journal entries, optional photos, and feeds & diaper changes.']],
  ['Who can see it', ['Only the parents in your family workspace (at most two) can read your baby’s records. This is enforced by the database itself (Row Level Security), not just the app.', 'Photos are stored in a private bucket and shown only through short-lived signed links.', 'Beta administrators see only aggregate counts and feedback you choose to send — never your baby’s records, journal or photos.']],
  ['What we don’t do', ['No advertising, no third-party analytics or behavioral tracking.', 'No selling or sharing of data.', 'No sending your baby’s information to AI services.']],
  ['Your controls', ['Export everything as a JSON file from Family settings at any time.', 'Leave the family (co-parent) or delete the whole family workspace (owner).', 'Delete your account entirely; this removes your sign-in and profile.']],
  ['Medical information', ['Project YBAB is educational only and is not medical advice. It does not diagnose and cannot rule out illness. Contact your pediatrician with concerns; in an emergency call 911.']],
  ['Terms of use (private beta)', ['This is a private beta offered free of charge to invited families, provided as-is. Features may change. Please report problems with the feedback form. Use synthetic or minimal information if you prefer.']],
];

export function PrivacyPage() {
  return (
    <div className="relative min-h-screen">
      <div className="ambient" aria-hidden />
      <div className="page">
        <PageHeader back eyebrow="Version 5.0 · Family Cloud Edition" title="Privacy & terms" />
        <div className="space-y-3">
          {sections.map(([title, items]) => (
            <GlassCard key={title}>
              <h2 className="text-[16px] font-semibold text-ivory">{title}</h2>
              <ul className="mt-2 space-y-1.5 text-[14px] leading-relaxed text-mist">{items.map((s) => <li key={s}>• {s}</li>)}</ul>
            </GlassCard>
          ))}
        </div>
        <p className="mt-4 text-center text-[12px] text-mist">Last updated December 4, 2026.</p>
      </div>
    </div>
  );
}
