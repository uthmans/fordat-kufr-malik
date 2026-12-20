# Architecture and runbook

## Parts
- `src/` React/Vite web app. Public passenger/driver use has moved to the phone app;
  only the owner tools at `/#/admin` still load the full build (GitHub Pages).
- `mobile/` Flutter phone app (Android/iOS). Reads/publishes driver status through
  Supabase; uses the `driver-session` and `driver-security` Edge Functions.
- `supabase/` migrations (append-only), Edge Functions, SQL regression tests.
- Private schema `private_transit` holds credentials and sessions. It has row-level
  security with no policies on purpose: browsers cannot touch it, only the functions.

## Checks (what CI runs)
- Web: `bun install --frozen-lockfile`, `bun run lint`, `bun test src/utils`, `bun run build`
- Mobile: `flutter analyze`, `flutter test` (Flutter 3.50.0), then debug APK / unsigned iOS build
- Supabase: local stack + every file in `supabase/tests/` (access-codes test first, on an empty credentials table)
- Secret scan: gitleaks with `.gitleaks.toml` (public key and storage key name allowlisted)

## Access codes (never commit these)
- Handover files live **outside** the repo in `../outputs/private-transit/`
  (`admin-access.json`, `driver-access-codes.json`) and are git-ignored there.
- `bun scripts/prepare-admin-code.ts` and `bun scripts/prepare-driver-codes.ts` create
  a file only if none exists; they never rotate or overwrite codes.
- Give each driver only their own code. Drivers can then pick a 6–8 digit PIN in the app.
- Rotating a server-side code is a separate trusted operation done directly against the
  database; it bumps the credential version, which invalidates old sessions and passkeys.
- Read-only deployed checks: `bun scripts/verify-driver-code-login.ts`,
  `bun scripts/verify-device-security.ts` (need the handover file; they do not change PINs).

## Deploying the backend
1. Add a new timestamped migration; never edit an applied one.
2. Open a PR; CI runs the SQL tests.
3. Deploy via **Actions → Supabase checks → Run workflow → deploy** (needs repo secrets
   `SUPABASE_ACCESS_TOKEN`, `SUPABASE_DB_PASSWORD` and approval on the `production` environment).

## Releasing a test build of the phone app
Push a tag like `v0.1.0-pilot1`; the **Pilot release** workflow builds a debug APK and
attaches it to a GitHub pre-release. Install it per `mobile/TESTING.md`. iPhone builds
stay unsigned until Apple signing is set up.

## Driver phone numbers
Numbers currently ship in `mobile/assets/roster.json` and `src/data/initialDrivers.ts`.
Moving them to the backend so they are not in the public repo is planned work.
