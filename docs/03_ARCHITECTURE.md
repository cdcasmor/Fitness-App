# MONOLITH — Architecture & Infrastructure v6.1

Graphs: `graphs/01_system_context.mmd`, `02_infrastructure.mmd`, `04_core_loop_sequence.mmd`, `10_healthkit_sync_state.mmd`, `15_environments.mmd`.

## 1. The three decisions that shape everything

### 1.1 Client platform: re-examined (D-02, LOCKED)

Every earlier doc assumed a different client: the Nov-2025 PRD said native SwiftUI + SPM; V4/V5 said Next.js wrapped in Capacitor; AI Studio built a Next.js web app. MONOLITH's must-haves decide it: Apple Watch, HealthKit **background delivery**, camera capture, and a Ladder-grade fluid UI.

**LOCKED 12 Dec 2026: Option A.** Backend Supabase and hosting Cloudflare also LOCKED (D-03, D-12).

| Option                                | HealthKit background                                                               | Apple Watch                                | UI feel                                        | AI-agent build support                                                    | Verdict           |
| ------------------------------------- | ---------------------------------------------------------------------------------- | ------------------------------------------ | ---------------------------------------------- | ------------------------------------------------------------------------- | ----------------- |
| **A. Native SwiftUI (iOS + watchOS)** | Native `HKObserverQuery` + `enableBackgroundDelivery`                              | Same codebase (watchOS target)             | Best (native)                                  | Strong: Antigravity / Claude Code run `xcodebuild`, simulator screenshots | **Chosen (D-02)** |
| B. Expo / React Native (TypeScript)   | Via community bridges (`@kingstinct/react-native-healthkit`); background is fiddly | Needs a separate Swift watch target anyway | Very good                                      | Strong; TS matches the backend                                            | Fallback          |
| C. Next.js + Capacitor (V5)           | Needs custom native plugin for observers                                           | Separate Swift target                      | Web-in-a-shell; hardest to make "Ladder-grade" | Good                                                                      | Not recommended   |

Why A: the watch app must be Swift regardless, background HealthKit is first-class only natively, and the Stitch → code path is "reference + tokens" in every option (D-08), so the web-stack advantage disappears. The math engine stays in TypeScript on the server (below), so nothing from the V5 logic work is lost.

### 1.2 Backend: reopened, Firebase vs Supabase (D-03, LOCKED)

The Oct-2026 "Firebase" lock only resolved a PRD contradiction; it wasn't a full evaluation. Re-scored for MONOLITH's data (relational: users → programs → sessions → blocks → sets; weekly volume per muscle group; trend queries):

| Criterion                                       | Supabase (Postgres)                                                       | Firebase (Firestore)                              |
| ----------------------------------------------- | ------------------------------------------------------------------------- | ------------------------------------------------- |
| Fit for relational training data and aggregates | ✅ SQL, views, window functions                                           | ⚠️ Denormalise; aggregates need Functions         |
| Security model                                  | RLS policies in SQL (testable)                                            | Security Rules                                    |
| Auth (Sign in with Apple)                       | ✅                                                                        | ✅                                                |
| Photo storage                                   | ✅ Storage + signed URLs                                                  | ✅ Cloud Storage                                  |
| iOS SDK maturity / offline                      | Good (supabase-swift); offline is our own sync queue                      | ✅ Best-in-class offline cache                    |
| Portability / lock-in                           | ✅ Plain Postgres                                                         | ⚠️ Proprietary                                    |
| Free tier caveat                                | Free projects pause after 7 idle days → use Pro ($25/mo) once beta starts | Generous Spark tier                               |
| Already in the owner's world                    | Used in V5 + AI Studio scaffold                                           | Locked in Oct; AI Studio has Firebase integration |

**Chosen: Supabase** for data, auth and storage (D-03).

### 1.3 Hosting: Cloudflare (D-12, LOCKED)

Cloudflare is a good fit for the **API and web edge**, not as the database:

| Layer                                                                          | Choice                                           | Why                                                                                                                           |
| ------------------------------------------------------------------------------ | ------------------------------------------------ | ----------------------------------------------------------------------------------------------------------------------------- |
| API (NSOD, program generation, Refine, food/body-comp orchestration, webhooks) | **Cloudflare Workers** (TypeScript, Hono router) | Cheap, fast cold starts, global; NSOD is pure TS so it runs here unchanged; the owner already runs a site on Cloudflare Pages |
| AI egress                                                                      | **Cloudflare AI Gateway** in front of Gemini     | Per-call logs, caching, rate limits, spend visibility, provider fallback                                                      |
| Scheduled jobs                                                                 | Workers Cron Triggers + Queues                   | Nightly readiness recompute, weekly insights, cleanup of deleted accounts                                                     |
| Marketing site, privacy policy, support page, App Store links                  | **Cloudflare Pages**                             | Free static hosting                                                                                                           |
| Database, auth, photo storage                                                  | **Supabase** (not D1)                            | D1 is SQLite with no built-in auth; Postgres + RLS fits better                                                                |
| Optional later                                                                 | R2 for large media (no egress fees)              | If photo volume grows                                                                                                         |

Rejected: Vercel (no Next.js app anymore), Heroku/docker (original PRD; no longer needed), all-Firebase (see 1.2).

## 2. Component view

```
iPhone app (SwiftUI)  ── HealthKit, Camera, SwiftData cache, sync queue
Apple Watch (SwiftUI) ── WorkoutKit/HKWorkoutSession, WatchConnectivity → iPhone
        │  HTTPS (JWT from Supabase Auth, App Attest token)
        ▼
Cloudflare Worker API ── /v1/program, /v1/session, /v1/nsod/next, /v1/refine,
        │                 /v1/food/analyze, /v1/bodycomp/analyze, /v1/readiness
        ├── packages/nsod (pure TS) ── test matrix fixtures (JSON)
        ├── AI Gateway → Gemini API (gemini-4-neon / hydrogen tiers)
        └── Supabase (Postgres + RLS, Auth, Storage)
Cloudflare Pages ── monolith landing, /privacy, /terms, /support
```

**Boundaries (LOCKED, D-04):** NSOD owns every number (load, sets, reps, deltas, Rf). Gemini owns only language and perception (exercise selection proposals, Refine classification, food/photo estimation, summaries). Every Gemini output is JSON validated by Zod before use.

## 3. Repository layout (monorepo, `cdcasmor/Fitness-App`)

```
/docs                     ← this folder (source of truth)
/apps/ios                 ← Xcode project: MonolithApp (iOS) + MonolithWatch (watchOS)
   /Packages/DesignSystem ← DesignTokens.swift (generated from tokens.json), components
   /Packages/Core         ← models, API client, sync queue
   /Packages/Features/*   ← Onboarding, CommandCenter, Library, Session, Nutrition, BodyComp, Settings
/services/api             ← Cloudflare Worker (Hono), wrangler.toml
/packages/nsod            ← pure TS engine + tests
/packages/schemas         ← Zod schemas → generated JSON Schema → Swift Codable models
/packages/tokens          ← tokens.json (from Stitch DESIGN.md)
/supabase                 ← migrations, RLS policies, seed, RLS tests
/test-fixtures/nsod       ← hand-written matrix (the owner) as JSON
/.github/workflows        ← CI gates (see 08)
CLAUDE.md · AGENTS.md · CONVENTIONS.md
```

Schemas are written once in Zod; JSON Schema is generated and Swift `Codable` types are generated from it (quicktype), so iOS, API and DB can't drift.

## 4. Environments

| Env     | API                           | DB                              | iOS build           |
| ------- | ----------------------------- | ------------------------------- | ------------------- |
| local   | `wrangler dev`                | Supabase local (Docker)         | Simulator           |
| staging | `api-staging.<domain>` Worker | Supabase branch/staging project | TestFlight internal |
| prod    | `api.<domain>` Worker         | Supabase prod (Pro)             | App Store           |

Secrets: Gemini key, Supabase service role, AI Gateway token live in Cloudflare/Supabase secret stores and macOS Keychain locally. Never in the repo, chat or Notion.

## 5. Data flows (detail in graphs)

- **Readiness:** HealthKit observer wakes app → reads new HRV/sleep → POST `/v1/readiness` → Worker computes z-scores → stores Rf → Command Center ring.
- **Session:** set rows written to SwiftData first (instant UI) → queue → POST `/v1/session/sets` → on finish, Worker runs NSOD → next-session targets stored → shown greyed next time.
- **Photos (URL-pass):** client uploads to Supabase Storage (private bucket `user_media/{uid}/…`) → sends object path → Worker signs short-lived URL → Gemini → smoothing → store.

## 6. Observability

Workers Logs + AI Gateway logs (cost per call); Supabase logs; Sentry (or Xcode Organizer + MetricKit) for crashes. Weekly cost digest to Notion (scheduled task).

Sources checked 12 Dec 2026: Cloudflare pricing/rates pages, Supabase pricing, Gemini 4 Neon launch posts, Apple developer forums on HealthKit background delivery.

## Update 18 Dec 2026

- **AI gate (D-58).** `/v1/ai/*` runs `aiGate`: one `ai_budget_state` RPC, then `decide()` (tier, monthly and daily budget, free allowances, global daily ceiling), then each Gemini call is priced from its real token usage and written to `ai_calls`. Production fails closed if metering can't be read. A shared Cloudflare rate limiter (`AI_LIMITER`) caps per-user calls.
- **Prompt registry (D-59).** `services/api/src/prompts.ts` holds every prompt (id, version, Zod output schema). Every call sends the schema as `responseJsonSchema`; `parseAiOutput` repairs harmless drift once, then rejects; logs name `prompt@version` and failing fields only.
- **Program guards (D-60).** `program-guards.ts` (server) and `ProgramGuards` (app) limit sessions to one exercise per movement pattern and a count that fits the session length.
- **Exercise library (D-61).** `packages/exercises/src/library.json` generates the app catalogue (`ExerciseLibrary.generated.swift`) and the server's (`catalog.generated.ts`). Apps send `catalogVersion`; the server only offers exercises the app knows.
- **Programs on device.** AI programs are stored as built (`ProgramBuilder`), never merged into the template. `ProgramSchedule` (UserDefaults) holds the active program's sessions and is the one source for session names, counts and the "today" rotation on every screen and widget.
- **Live Activity lifecycle.** Ended on finish, discard (including the resume banner) and at launch when no workout is saved; stale after 20 minutes without updates; Lock Screen buttons with no workout open end the activity. Widget fonts ship inside the extension.
- **Watch link.** WatchConnectivity is activated at launch; `startWatchApp` no longer waits for it.
