# Project YBAB — Version 5.0 · Family Cloud Edition

*Little moments. Big beginnings.*

A private, installable (PWA) newborn and infant development companion for two parents. Built with React + TypeScript + Vite + Tailwind, backed by Supabase (Postgres + Row Level Security, Auth magic links, private Storage, Realtime) and hosted for free on GitHub Pages.

- **Live:** https://varunraj0618.github.io/project-ybab/
- **Today** – age, this week's chapter, today's activities, family feed, urgent signs
- **Stages** – 52-week timeline (weeks 1–20 published, 21–52 planned) with week guides
- **Tracker** – feeds & diapers (time since last feed, one-tap logging, 24-hour timeline, history, daily/7-day summaries)
- **Tracking** – developmental observations (observed / not yet / unsure) and CDC milestone checkpoints
- **Journal (Magic Memories)** – shared memories with private photos
- **Library, Play studio** (high-contrast cards, full-screen viewer, print), **Health center** + symptom observation tool
- **Family** – invite your partner (two parents, equal access), live sync, export, delete, sign out
- **Beta** – invitation-only access, feedback form, admin portal (aggregates only)

> Educational information only — not medical advice. In an emergency call 911.

## Quick start

```bash
npm ci
npm run dev          # http://localhost:5173 — demo mode unless .env.local has Supabase values
npm run verify       # typecheck + lint + unit & RLS tests + build + security scan
```

Without `VITE_SUPABASE_URL` / `VITE_SUPABASE_ANON_KEY` the app runs in **demo mode**: a fictional sample family stored only in the browser's localStorage.

## Docs

- [docs/SETUP.md](docs/SETUP.md) – Supabase project, migrations, auth URLs, first admin
- [docs/DEPLOY.md](docs/DEPLOY.md) – GitHub Pages workflow and repository variables
- [docs/SECURITY.md](docs/SECURITY.md) – privacy model, RLS, keys, service worker
- [docs/BETA.md](docs/BETA.md) – beta testing checklist
- [docs/REFERENCES.md](docs/REFERENCES.md) – pediatric sources used in the content

## Project layout

```
src/            app (pages, components, data/curriculum, features, lib)
supabase/       migrations (9, in order), functions/delete-account (Edge Function)
ios/            native SwiftUI app with Live Activities (see ios/README.md)
tests/unit      Vitest unit + component tests
tests/sql       PGlite tests that run the real migrations and prove family isolation
scripts/        icon/illustration generators, seed SQL generator, screenshots, security scan
.github/        Pages deploy workflow
```
