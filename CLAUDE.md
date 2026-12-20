# Kufr Malik Transit

React/Vite web (admin-only now) in `src/`, Flutter phone app in `mobile/`, Supabase backend in `supabase/`.

## Commands
- Web: `bun install --frozen-lockfile`, `bun run dev`, `bun run lint` (tsc), `bun test src/utils`, `bun run build`
- Mobile (in `mobile/`): `flutter pub get --enforce-lockfile`, `flutter analyze`, `flutter test`
- SQL tests: `supabase start`, then `psql "$DB_URL" -v ON_ERROR_STOP=1 -f supabase/tests/<file>.sql`

## Rules
- Vite base path and PWA manifest must stay `/fordat-kufr-malik/`.
- Migrations are append-only: add a new timestamped file, never edit an applied one.
- Only public/publishable keys in the repo. Never add service-role keys, driver codes or admin codes. Private handover files live outside the repo.
- `roster.json` / `initialDrivers.ts` hold real driver phone numbers: do not add more personal data.
- Keep Arabic and English strings in step.
