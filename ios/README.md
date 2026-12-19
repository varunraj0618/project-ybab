# Project YBAB for iPhone

Native SwiftUI companion for the Project YBAB family cloud. It uses the **same Supabase project**, the same dedicated family logins, and the same feeds, pumps & diapers records as the web Tracker tab. The UI uses Liquid Glass (`glassEffect` on iOS 26, frosted material fallback on iOS 17–18).

Live Activities on the Lock Screen and Dynamic Island show **time since last feed**. The timer uses SwiftUI `Text(date, style: .timer)`, so iOS keeps ticking without push notifications, App Groups, iCloud, or a paid Apple Developer account.

## What you need

- An iPhone on iOS 17 or later
- The Project YBAB Supabase URL and **anon / publishable** key (the same public values as the website). Never use the service-role key.
- Either a Mac with Xcode, **or** a sideload tool (SideStore, AltStore, or Sideloadly) and the unsigned `.ipa` from GitHub Actions

Apply Supabase migrations `20261219000900_feed_diaper_tracker.sql` and `20261219001000_pump_logs.sql` before using the app against the live project.

## Sign in

Use **email + password** — the same dedicated login as the website. Magic links still work on the web; password sign-in does not need a custom URL scheme, which keeps the $0 / free Apple ID path simple.

If the Supabase project has “Confirm email” turned on, confirm once from the email, then sign in with the password.

Family sharing: create an invitation on the web Family page or in the iOS Settings screen, then the partner signs in and pastes the token (or opens the web join link).

The first launch may ask for the anon key in **Settings** if it was not baked into the build. GitHub Actions injects `VITE_SUPABASE_URL` and `VITE_SUPABASE_ANON_KEY` repository variables when they are set.

## A. $0 sideloading (no Mac required)

1. Open the GitHub repo → **Actions** → **iOS unsigned IPA** → **Run workflow**.
2. When it finishes, download the `YBAB-unsigned-ipa` artifact and unzip it to get `YBAB-unsigned.ipa`.
3. Install a sideload app on the iPhone:
   - [SideStore](https://sidestore.io) (recommended: can refresh over Wi-Fi)
   - [AltStore](https://altstore.io)
   - [Sideloadly](https://sideloadly.io) (installs from a computer)
4. In SideStore or AltStore, sign in with a **free Apple ID** and install `YBAB-unsigned.ipa`. The tool re-signs the app with that free ID.
5. On the iPhone: **Settings → General → VPN & Device Management** → trust the developer certificate if asked.
6. Open **YBAB**, paste the anon key if Settings asks, then sign in.

### Keep the free signature alive (7-day limit)

Free Apple IDs expire after 7 days. SideStore can refresh automatically:

1. Install SideStore and enable its Wi-Fi / LocalDevVPN refresh path (follow SideStore’s current guide).
2. Leave SideStore installed; it re-signs YBAB before the 7-day window ends.
3. If the app stops opening, open SideStore and tap Refresh.

AltStore needs a computer on the same Wi-Fi running AltServer to refresh. Sideloadly is a manual reinstall.

Live Activities work with this free-ID install because they are started by the app itself (`Activity.request` / `update`), not by Apple Push Notification service.

## B. Build on a Mac with a free Apple ID

1. Install Xcode 15 or later.
2. Open `ios/YBAB.xcodeproj` (or run `xcodegen` in `ios/` if you prefer `project.yml`).
3. Select the **YBAB** target → **Signing & Capabilities**:
   - Team: your free Personal Team
   - Bundle identifier: change `app.ybab.tracker` (and the widget’s `app.ybab.tracker.widget`) if Xcode says the ID is taken
   - Do **not** add Push Notifications, iCloud, or App Groups
4. Plug in the iPhone, trust the computer, select the device, press Run.
5. On the phone, trust the developer certificate if asked.
6. If the anon key is empty, open Settings in the app and paste the public anon key.

Free-ID installs from Xcode also expire after 7 days. Re-run from Xcode to renew.

## Live Activities

- After a feed is logged or the app refreshes, YBAB starts or updates a Live Activity when the Settings toggle is on.
- While a nursing timer is running, the Live Activity switches to **active feed** and then returns to **since last feed** after save.
- Settings has **Start Live Activity** and **End Live Activity**.
- Lock Screen, Dynamic Island compact/minimal/expanded layouts all show the ticking clock.

If Live Activities do not appear: Settings → YBAB → Live Activities, and iOS Settings → Face ID & Passcode is not required, but **Settings → YBAB → Live Activities** on the system page must be allowed. Low Power Mode can pause updates until the app is opened again; opening the app refreshes from Supabase.

## Project layout

```
ios/YBAB.xcodeproj     ready-to-open Xcode project
ios/project.yml        optional XcodeGen spec
ios/YBAB/              SwiftUI app (auth, tracker, WebView curriculum)
ios/YBABWidget/        Live Activity widget extension
ios/Shared/            ActivityAttributes compiled into both targets
```

Regenerate the Xcode project after adding Swift files:

```bash
python3 ios/scripts/generate_xcodeproj.py
```

## Privacy

The app talks only to your Project YBAB Supabase project with the public anon key and the signed-in user’s session. Row Level Security keeps each family’s feeds, pumps and diapers isolated.
