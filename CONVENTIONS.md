# CONVENTIONS.md — MONOLITH

## Languages

- iOS/watchOS: Swift 6, SwiftUI, Swift Concurrency, SwiftData for local cache. Feature modules as local SwiftPM packages (`DesignSystem`, `Core`, `Features/*`).
- API: TypeScript (strict), Hono on Cloudflare Workers, Zod for every boundary.
- DB: SQL migrations in `supabase/migrations`, one RLS policy per user table, RLS tests in CI.

## Architecture

- Views have no business logic; view models call `Core` services; math lives in `packages/nsod` (server).
- Offline-first session logging: write local first, sync with idempotent `client_id`.
- Units: store SI; convert at the UI edge.
- AI: prompts in `services/api/src/prompts/*.md`; model IDs from env; responses Zod-validated.

## Style

- Files ≤ 200 lines; functions ≤ 40 lines where practical. Generated data files (`*.generated.*`, e.g. the exercise library) are exempt; edit their source and regenerate.
- Doc comments (`///` in Swift, TSDoc in TS) explain _why_ and boundaries.
- Naming: `FeatureNameView`, `FeatureNameViewModel`; TS files kebab-case.
- Tokens only: `Color.mono.primary`, `Font.mono.display`, `Spacing.s16`.

## Git

- Branch `feat|fix|chore/<task-id>-slug`; conventional commits; PR template with AC checklist and gate results.
- ADR required for any change to a LOCKED decision.
