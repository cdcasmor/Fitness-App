# Supabase

Schema, RLS policies and the RLS test for `docs/04_DATA_MODEL.md`.

- `migrations/` — tables in dependency order; `…0500_rls.sql` applies the LOCKED "own rows" policy.
- `tests/rls.test.sql` — pgTAP. User B can't read, change or attach to user A's rows on any
  table; users can't write subscriptions or AI cost rows; anon sees nothing. Runs in CI (Gate 3).
- Local: `supabase start` then `pnpm test:rls` (needs Docker).
- Staging: `supabase link --project-ref <ref>` then `supabase db push`. The access token and
  DB password stay in your Keychain; never in this repo.
