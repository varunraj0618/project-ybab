# Project YBAB for iPhone

Native SwiftUI app for the Project YBAB family cloud. It talks only to your Supabase project with the public anon key and the signed-in user’s session.

Live Activities on the Lock Screen and Dynamic Island show **time since last feed**. The timer uses SwiftUI `Text(date, style: .timer)`, so iOS keeps ticking without push notifications, App Groups, iCloud, or a paid Apple Developer account.

The app is universal (`TARGETED_DEVICE_FAMILY = 1,2`), supports portrait and landscape, and adapts with size classes so iPhone Duo’s unfolded inner display opens edge-to-edge.

## What you need

- An iPhone on iOS 17 or later (standard or iPhone Duo)
- The Project YBAB Supabase URL and **anon / publishable** key. Never use the service-role key.
- Either a Mac with Xcode, **or** a sideload tool (SideStore, AltStore, or Sideloadly) and the unsigned `.ipa` from GitHub Actions

Apply every file in `supabase/migrations/` in order before using the app against the live project.

## Sign in

Use **email + password**. Password sign-in does not need a custom URL scheme, which keeps the $0 / free Apple ID path simple.

If “Confirm email” is on, confirm once, then sign in with the password.

**Demo Mode** is on the sign-in screen and in Family settings. It stores a fictional family on the device so every tab works before Supabase is configured.

Family sharing: create an invitation token in Family, then the partner signs in and pastes the token on the Join screen. Friends who create their own family get isolated data.

## A. $0 sideloading (no Mac required)

1. Open the GitHub repo → **Actions** → **iOS unsigned IPA** → **Run workflow**.
2. When it finishes, download the `YBAB-unsigned-ipa` artifact and unzip it to get `YBAB-unsigned.ipa`.
3. Install a sideload app on the iPhone:
   - [SideStore](https://sidestore.io) (recommended: can refresh over Wi-Fi)
   - [AltStore](https://altstore.io)
   - [Sideloadly](https://sideloadly.io) (installs from a computer)
4. In SideStore or AltStore, sign in with a **free Apple ID** and install `YBAB-unsigned.ipa`.
5. On the iPhone: **Settings → General → VPN & Device Management** → trust the developer certificate if asked.
6. Open **YBAB**, paste the anon key if Settings asks, then sign in or use Demo Mode.

Free Apple IDs expire after 7 days. SideStore can refresh automatically.

Live Activities work with this free-ID install because they are started by the app itself (`Activity.request` / `update`), not by Apple Push Notification service.

## B. Build on a Mac with a free Apple ID

1. Install Xcode 15 or later.
2. Open `ios/YBAB.xcodeproj` (or run `xcodegen` in `ios/` if you prefer `project.yml`).
3. Select the **YBAB** target → **Signing & Capabilities**:
   - Team: your free Personal Team
   - Bundle identifier: change `app.ybab.tracker` (and the widget’s `app.ybab.tracker.widget`) if Xcode says the ID is taken
   - Do **not** add Push Notifications, iCloud, or App Groups
4. Plug in the iPhone, trust the computer, select the device, press Run.

## Project layout

```
ios/YBAB.xcodeproj     ready-to-open Xcode project
ios/project.yml        optional XcodeGen spec
ios/YBAB/              SwiftUI app
ios/YBAB/Resources/    bundled curriculum, lessons, skills, health content
ios/YBABWidget/        Live Activity widget extension
ios/YBABTests/         Swift unit tests
ios/Shared/            ActivityAttributes and Liquid Glass compiled into both targets
```

Regenerate the Xcode project after adding Swift files:

```bash
python3 ios/scripts/generate_xcodeproj.py
```

## Privacy

Row Level Security keeps each family’s records isolated. Photos stay in the private `family-photos` bucket.
