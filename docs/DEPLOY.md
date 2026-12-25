# Deploy (GitHub Pages)

The workflow `.github/workflows/deploy.yml` runs on every push to `main`:
typecheck → lint → tests (incl. PGlite RLS tests) → `vite build` → security scan → `actions/deploy-pages`.

## Repository variables (Settings → Secrets and variables → Actions → Variables)
| Name | Value |
| --- | --- |
| `VITE_SUPABASE_URL` | `https://ubyikxxofaydkstwmcrf.supabase.co` |
| `VITE_SUPABASE_ANON_KEY` | the project's publishable/anon key (public by design) |
| `VITE_SITE_URL` (optional) | `https://varunraj0618.github.io/project-ybab/` |
| `VITE_BASE` (optional) | defaults to `/<repo-name>/`; use `/` for a custom domain |

These are *variables*, not secrets, because they are public and end up in the browser bundle. If they are missing the site builds in **demo mode**.

## Pages
Settings → Pages → Source: **GitHub Actions**. Or: `gh api -X POST repos/OWNER/project-ybab/pages -f build_type=workflow`.

## Routing
The app uses hash routes (`/#/stages`), so deep links work on GitHub Pages without a 404 fallback. The service worker (`public/sw.js`) caches only same-origin static assets.

## Native iPhone app
`.github/workflows/ios-build.yml` builds an unsigned IPA on `macos-latest` (manual run or `ios/` changes). It reuses the same `VITE_SUPABASE_URL` and `VITE_SUPABASE_ANON_KEY` repository variables. Sideload instructions: [ios/README.md](../ios/README.md).
