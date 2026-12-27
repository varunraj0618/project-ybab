# Little Bean

*Little moments. Big beginnings.*

**Little Bean** is a private family companion for two parents. This repository holds the **web app** (React, hosted on GitHub Pages), the **native SwiftUI iOS app**, and the Supabase schema that stores family data for both.

- **Live web app:** https://varunraj0618.github.io/project-ybab/

The app was formerly called Project YBAB. The repository, web address, Supabase project, Xcode targets, bundle identifiers and browser storage keys keep the old name on purpose: changing them would break links or sign people out.

The iPhone app includes:

- **Tracker** — nursing L/R, breast-milk and formula bottles, pump sessions, diapers, solids and first foods, sleep timer with a free age-based wake-window predictor, Lock Screen and Dynamic Island Live Activities with preset bottle buttons, plus Siri and Shortcuts. Bottle and pump volume use a unit-aware slider with quick-tap presets.
- **Reports** — Day | Week | List | Summary with a 7-day calendar strip and hourly timeline, including sleep and solids cards
- **Develop** — 52-week curriculum (weeks 1–20 published), activities, parenting lessons, skills observations, play studio, health guides
- **Journal** — Magic Memories with create, edit, delete, and optional private photos
- **Family** — email + password login, baby profile, partner invite/join, isolated families for friends, activity feed
- **Demo Mode** — explore every tab offline with a fictional sample family

The UI uses Liquid Glass (`.glassEffect()` on iOS 26, frosted material fallback on iOS 17–18) and adaptive layouts for standard iPhones and unfolded iPhone Duo / wide screens.

On the Home Screen the app appears as **Little Bean**. Lock Screen Live Activities can log preset bottles without opening the app, and Siri phrases use that same name, for example “Hey Siri, log a feed in Little Bean”.

> Educational information only — not medical advice. In an emergency call 911.

## Web app

```bash
npm ci
npm run dev          # demo mode unless .env.local has Supabase values
npm run verify       # typecheck, lint, tests, build, security scan
```

Every push to `main` deploys to GitHub Pages. See [docs/SETUP.md](docs/SETUP.md), [docs/DEPLOY.md](docs/DEPLOY.md) and [docs/SECURITY.md](docs/SECURITY.md). The web app does not have the solids and sleep trackers yet.

## iPhone app

The current Little Bean for iPhone is in [iphone/](iphone/README.md). The section below is about the older SwiftUI app.

## iOS app

Open `ios/YBAB.xcodeproj` in Xcode, or sideload the unsigned IPA from GitHub Actions.

See [ios/README.md](ios/README.md) for SideStore / AltStore / Xcode install with a free Apple ID ($0, no paid entitlements).

The app is universal (`TARGETED_DEVICE_FAMILY = 1,2`), supports portrait and landscape, and uses size classes so it fills iPhone Duo’s inner display edge-to-edge.

## Supabase

Apply the SQL migrations in `supabase/migrations/` **in order**:

1. `20261204000100_helpers.sql`
2. `20261204000200_core_schema.sql`
3. `20261204000300_rls_policies.sql`
4. `20261204000400_functions_and_triggers.sql`
5. `20261204000500_storage.sql`
6. `20261204000600_realtime.sql`
7. `20261204000700_seed_curriculum.sql`
8. `20261204000800_advisor_fixes.sql`
9. `20261219000900_feed_diaper_tracker.sql`
10. `20261219001000_pump_logs.sql`
11. `20261220001100_solids_and_sleep.sql`

The iOS client uses the public project URL and **anon / publishable** key only. Never ship the service-role key.

GitHub Actions injects `VITE_SUPABASE_URL` and `VITE_SUPABASE_ANON_KEY` repository variables into the IPA when they are set. You can also paste the anon key in the app.

Enable email + password in Supabase Auth. Partners share one family; a new account that creates its own family stays isolated.

## CI

**Actions → iOS unsigned IPA** builds on `macos-latest`, runs Swift unit tests, and uploads `YBAB-unsigned.ipa`.

## Layout

```
src/                     web app (React + TypeScript)
public/                  web icons, manifest, service worker
tests/                   web unit tests and database access-rule tests
iphone/                  current Little Bean as an iPhone app, see iphone/README.md
ios/                     older SwiftUI app, Live Activities widget, unit tests, project.yml
supabase/migrations/     schema, RLS, curriculum seed, tracker tables
.github/workflows/       web deploy and iOS unsigned IPA workflows
```
