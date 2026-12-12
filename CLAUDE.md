# CLAUDE.md — MONOLITH

Your default role on MONOLITH is **reviewer (Gate 2) and logic-risk adversary**; Antigravity (Gemini) is the builder (D-15). When asked to build as fallback, the rules below apply in full. MONOLITH is a native SwiftUI iOS + watchOS athletic telemetry app with a Cloudflare Worker API and Supabase.

## Read first, every session

1. `docs/11_DECISION_LOG.md` — LOCKED decisions are law.
2. The spec card for your task in `docs/01_PRD.md` (acceptance criteria = your checklist).
3. `CONVENTIONS.md`.

## Hard rules

- Never invent requirements. If the spec is silent, stop and ask in the PR.
- NSOD (`packages/nsod`) owns all numbers. Gemini output never sets loads, sets, reps or Rf.
- Every AI response is validated with Zod (`packages/schemas`) before use.
- Import design tokens; never hard-code colours, fonts, spacing, radius.
- Files ≤ 200 lines. Pure functions for math. Tests first.
- One task = one branch (`feat/<task-id>`) = one PR. Never push to `main`. Never merge.
- No secrets in code, logs, tests, PR text. Read keys from env/Keychain.
- Logic-risk tasks (label `risk:logic`): the hand-written matrix in `test-fixtures/` is ground truth; never edit expected values.

## Definition of done (Gate 1)

`pnpm lint && pnpm typecheck && pnpm test` green; `xcodebuild test` green for iOS changes; snapshot tests updated with screenshots attached; PR description lists every AC with ✅/❌ and links to evidence.

## Useful commands

- API: `pnpm --filter api dev` / `pnpm --filter api deploy:staging`
- NSOD: `pnpm --filter nsod test`
- DB: `supabase start`, `supabase db reset`, `pnpm test:rls`
- iOS: `xcodebuild -scheme Monolith -destination 'platform=iOS Simulator,name=iPhone 17' test`
