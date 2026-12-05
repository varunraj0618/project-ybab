# Beta testing checklist (≈5 families)

Before inviting testers
- [ ] Migrations applied; advisors show no critical security findings
- [ ] Auth Site URL + redirect URLs set; custom SMTP configured if > ~3 sign-ups/hour expected
- [ ] You are in `app_admins`; tester emails approved in Admin → Beta access
- [ ] Privacy & terms page reviewed

Each family (parent 1)
- [ ] Open the link in iPhone Safari → Add to Home Screen → open the teddy icon
- [ ] Create family account with magic link → onboarding (nickname is fine)
- [ ] Today shows correct week; mark an activity done; record an observation; add a memory with a photo
- [ ] Family → Invite partner → share link

Parent 2
- [ ] Open invite link → sign in with magic link → join; sees the same baby and records
- [ ] Both parents see each other's changes within a few seconds (realtime)
- [ ] A third invite is refused (two parents only)

Privacy checks
- [ ] A second test family cannot see the first family's data
- [ ] Export downloads JSON; Delete/leave works; Delete account signs out and removes the login
- [ ] Send feedback (with and without screenshot); appears in Admin portal

Known limits: Supabase free tier pauses after 7 days of inactivity; free email sending is rate-limited.
