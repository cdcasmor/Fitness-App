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

## Design rules (approved 18 Dec 2026, D-64)

Every UI PR is checked against these, with screenshots in the PR.

1. **One job per screen, one main action.** Today = what to do now. Train = the program and exercises. Fuel = log food and stay on target. Progress = am I improving.
2. **Card budget.** Today has five blocks: rings + week, today's workout (readiness as one line), Coach, Fuel, Body. New features replace or slot into an existing block, never add a sixth.
3. **One Coach slot.** Insights (coach suggestions, plateaus, adaptive calories, milestones, patterns) share one prioritised Coach card showing the most important item first. Only actionable items go in.
4. **No data, no card.** No empty boxes or "coming soon" on main screens. A section appears once it has something to show.
5. **Progressive disclosure.** Summary on the card, detail one tap away.
6. **One visual language.** Same card anatomy (label · headline number · one line of context · optional action). The accent colour marks the single most important thing on a screen; green / amber / red only for status. Prefer sentence case over ALL-CAPS mono labels in new UI.
7. **Accessibility.** 44 pt tap targets, labels on icon buttons, text that survives large Dynamic Type.
