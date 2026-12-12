# MONOLITH — Decision Log (ADR) v6.1

Status: **LOCKED** (decided, don't relitigate without a new ADR) · **PROPOSED** (Claude's recommendation, awaiting Cesar) · **REOPENED** · **SUPERSEDED**.

| ID | Decision | Status | Why | Supersedes |
|---|---|---|---|---|
| D-01 | MONOLITH = the "Ladder-style training app" from Ideas V2; one product, one spec | LOCKED (12 Dec 2026, Cesar) | Confirmed in chat | Separate Notion entry |
| D-02 | Client = **native SwiftUI** for iOS + watchOS | LOCKED (12 Dec 2026, Cesar) | Watch must be Swift anyway; native HealthKit background delivery; Ladder-grade UX; Stitch is reference-only in every option | V4/V5 Next.js + Capacitor; AI Studio Next.js web |
| D-03 | Data/auth/storage = **Supabase** (Postgres + RLS + Auth + Storage) | LOCKED (12 Dec 2026, Cesar) | Relational training data, SQL aggregates, RLS testability, portability | Oct-2026 "Firebase" lock |
| D-04 | NSOD owns all math; Gemini owns language and perception only; all AI output Zod-validated | LOCKED | Mixing them causes unpredictable behaviour | — |
| D-05 | Refine: Gemini classifies text → typed intent; NSOD applies deterministic deltas; explicit user text weighted 1.5× for reductions | LOCKED (refined) | Methodical, testable, safe | V5 "1.5× weight" alone |
| D-06 | NSOD phased: v1 RPE-only, v2 biometric Rf after HealthKit | LOCKED | Biometrics need infrastructure first | V5 single phase |
| D-07 | Auth deferred to M7; dev user with `user_id` on every table from day one | LOCKED | Doesn't block other work; one-field migration | V5 Phase 1 auth |
| D-08 | Stitch = visual reference library; tokens file enforces constants; no Stitch-UUID→code mapping | LOCKED | UUID mapping too brittle | V5 §1.2 |
| D-09 | Photos via URL-pass (direct upload to private storage, signed URL to AI) | LOCKED | Avoids base64 memory spikes | — |
| D-10 | File limit 200 lines (not 100) | LOCKED | 100 was overly restrictive | V4/V5 100-line rule |
| D-11 | Primary `#CCFF00`, radius 0 px, Space Grotesk italic display + Inter body + mono readouts | LOCKED (12 Dec 2026, Cesar) | Matches rendered Stitch screens | `#C3FF00`, Inter Black + JetBrains Mono |
| D-12 | API on **Cloudflare Workers** + AI Gateway; marketing/legal site on Cloudflare Pages | LOCKED (12 Dec 2026, Cesar) | Cheap, fast, fits pure-TS NSOD, AI cost visibility; Cesar already uses Cloudflare | Heroku/docker, Vercel |
| D-13 | Monorepo in `cdcasmor/Fitness-App` (currently only a README); `docs/` is canonical | LOCKED (12 Dec 2026, Cesar) | One place for agents to read | Drive docs as SSOT |
| D-14 | AI Studio "Monolith" app archived as codebase; AI Studio used for prompt prototyping only | LOCKED (12 Dec 2026, Cesar) | Lost files once; wrong stack; buggy NSOD | AI Studio as build env |
| D-15 | Builder = **Antigravity 2.0 (Gemini 4 Neon) on the Mac**; reviewer (Gate 2) and logic-risk adversary = **Claude** (Claude Code GitHub Action) | LOCKED (12 Dec 2026, Cesar) | Cesar's Gemini quota is larger; reviewing diffs uses far less Claude quota; different model families catch more | Claude builds / Gemini reviews (v6.0 proposal); Gemini CLI (retired) |
| D-16 | Age captured as DOB; legal/compliance checklist is part of requirements | LOCKED | Regulatory | — |
| D-17 | Bodybuilding Prep Mode is premium, post-launch, 18+, behind a safety review | LOCKED (12 Dec 2026, Cesar) | Physiological risk; Additional Features doc said not MVP | Roadmap Stage 13 in MVP |
| D-18 | Schemas in Zod → JSON Schema → Swift Codable (generated) | LOCKED (engineering default; Cesar delegated) | Prevents iOS/API/DB drift | Hand-written types |
| D-19 | NSOD load step per load jump: Beginner +5%, Intermediate +2.5%, Advanced +1.25%, rounded to equipment, min one increment | LOCKED (12 Dec 2026, Cesar) | Resolve conflicting multipliers | "3–5% / 1–2.5% / 0.5–1% weekly" |
| D-20 | Experience bands: Beginner 0–1 yr, Intermediate 1–3 yrs, Advanced 3+ yrs (Stitch S09, gap closed) | LOCKED (12 Dec 2026, Cesar) | More realistic for lifters | PRD 0–6 mo / 6–12 mo / 1+ yr |
| D-21 | Apple Watch v1: read-only today's session + live HR in M5; set logging by M8 | LOCKED (12 Dec 2026, Cesar) | Keeps M5 small | Full logging in v1 |
| D-22 | Pricing decided at M9 with real cost data | LOCKED (12 Dec 2026, Cesar) | Cost model needs `ai_calls` data first | $9.99 default |
| D-23 | Docs canonical in GitHub `docs/`, mirrored to Mac `06 Projects/MONOLITH/docs`, Google Drive and Notion | LOCKED (12 Dec 2026, Cesar) | Agents read the repo; Cesar reads anywhere | Drive PRDs |

| D-24 | Minimum age 18 everywhere | LOCKED (12 Dec 2026, Cesar) | Health data, body photos, Prep Mode | 16 (proposal) |
| D-25 | App name MONOLITH, bundle ID `com.cdcasmor.monolith` | LOCKED (12 Dec 2026, Cesar) | Permanent after first upload | — |
| D-26 | Command Center = Stitch v1; v2 is a duplicate (kept, not deleted) | LOCKED (12 Dec 2026, Cesar) | Frames identical at full zoom | — |
| D-27 | Block 2 (Accessory) target RPE 9–10, NSOD hold cap 10 | LOCKED (12 Dec 2026, Cesar) | Keeps near-failure hypertrophy intent | — |
| D-28 | Exercise demos: stills + cues at launch; Cesar films his own demos during beta | LOCKED (12 Dec 2026, Cesar) | Ladder-style demos; footage doubles as content | Licensed library |

## Template for new decisions
```
### D-xx <title>
Status: PROPOSED | Date: | Owner:
Context: …
Options considered: …
Decision: …
Consequences: …
```
