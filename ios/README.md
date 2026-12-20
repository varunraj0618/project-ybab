# Little Bean for iPhone (Project YBAB)

Native SwiftUI app for the Project YBAB family cloud. The Home Screen, Live Activity, and Siri name is **Little Bean**. Internal Xcode targets stay `YBAB`, `YBABWidget`, and `YBABTests`. The app talks only to your Supabase project with the public anon key and the signed-in user’s session.

Live Activities on the Lock Screen and Dynamic Island show **time since last feed**. The timer uses SwiftUI `Text(date, style: .timer)`, so iOS keeps ticking without push notifications, App Groups, iCloud, or a paid Apple Developer account.

Preset pills on the Live Activity (`+60 mL` / `+90 mL` / `+120 mL`, or `+2 oz` / `+3 oz` / `+4 oz`) log a bottle immediately. A **BM / Formula** pill switches milk type, and **Nurse / Stop feed** starts or saves a nursing timer. Customize the three or four presets and default milk type in Tracker or Family → **Siri & Live Activity Presets**.

In the app, breast-milk bottles, formula bottles, and pump left/right/total volumes use a slider (0–300 mL in 5 mL steps, or 0–10 oz in 0.5 oz steps) plus the same quick-tap presets. Tapping a preset snaps the slider and highlights that pill.

Siri and the Shortcuts app can log without opening Little Bean, for example “Hey Siri, log a feed in Little Bean”, “log breastmilk in Little Bean”, “start a right feed in Little Bean”, “finish feed in Little Bean”, “log a wet diaper in Little Bean”, “log a pump session in Little Bean”, “start sleep in Little Bean”, “end sleep in Little Bean”, “log a solid meal in Little Bean”, “start tummy time in Little Bean”, and “log an activity in Little Bean”. If a phrase leaves out amount, milk type, side, unit, food, or activity, Siri asks a follow-up. App Intents need no Siri entitlement.

Tracker also logs solids from a 100 First Foods library, tracks Top 9 allergen exposures, and predicts the next ideal nap window from the baby’s date of birth. These wake windows are educational only.

WHO growth charts cover weight, length, and head circumference from birth to 24 months, with lb/oz or kg and inches or centimetres. Tummy time has a daily minute goal plus bath, story time, outdoor walk, skin-to-skin, and play timers. Health logs cover Vitamin D, medicine, temperature (°F / °C, with a fever highlight at 100.4°F / 38.0°C), a CDC infant vaccine checklist, and a 20-tooth teething map. Optional local reminders for Vitamin D, the next feed, and the next ideal nap window use on-device notifications only.

Siri can also start tummy time and log an activity, for example “Hey Siri, start tummy time in Little Bean”.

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
6. Open **Little Bean**, paste the anon key if Settings asks, then sign in or use Demo Mode.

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
ios/Shared/            ActivityAttributes, Liquid Glass, presets, and App Intents compiled into both targets
```

Regenerate the Xcode project after adding Swift files:

```bash
python3 ios/scripts/generate_xcodeproj.py
```

## Privacy

Row Level Security keeps each family’s records isolated. Photos stay in the private `family-photos` bucket.
