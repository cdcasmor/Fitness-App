# MONOLITH — Documentation Set (v6.6, 18 Dec 2026)

This folder is the **single source of truth** for building MONOLITH. It replaces every earlier PRD, roadmap and checklist (listed in `reference/SOURCE_INVENTORY.md`). Agents (Claude Code, Antigravity, Gemini) read this folder from the repo's `docs/` directory; humans read it here, in Notion, or in the Graph Atlas page.

> **Update 18 Dec 2026 (v6.6):** current status is in `07_ROADMAP.md`; decisions D-56–D-61 (coaching rules, Fitbit, cost control, prompt registry, program guards, exercise library). New docs: `21_COACHING_RULES.md`, `22_AI_PROMPTS.md`, `23_EXERCISE_LIBRARY.md`, `24_APP_MAP.md` (every screen and tap). Sections headed "Update 18 Dec" in 01, 03, 04, 05, 06, 10 describe what changed since v6.1; where they disagree with older text, they win.
>
> **Update 15 Dec 2026 (v6.2):** see the status table in `07_ROADMAP.md` and decisions D-36–D-41 (AI models + fallback, substitution flow, change-program flow, rounded-corner design, temporarily public repo, builder fallback). D-39 supersedes the 0 px corner rule below.
>
> **Status:** v6.1. Platform decisions **LOCKED** by the owner on 12 Dec 2026: native SwiftUI, Supabase, Cloudflare Workers, AI Studio archived, #CCFF00 with 0 px corners, Stitch experience bands, read-only Watch first, pricing at M9. All 28 decisions are now LOCKED, including: Antigravity (Gemini) builds and Claude reviews; min age 18; bundle ID `com.cdcasmor.monolith`. Five small questions remain open (`12_OPEN_QUESTIONS.md`), none blocking M0. Building starts at M0.

## How to read this set

| #     | Document                                                                                    | What it answers                                                        | Audience                |
| ----- | ------------------------------------------------------------------------------------------- | ---------------------------------------------------------------------- | ----------------------- |
| 00    | README (this file)                                                                          | What's here, what's authoritative                                      | Everyone                |
| 01    | `01_PRD.md`                                                                                 | What we're building and why; every feature with acceptance criteria    | The owner, all agents   |
| 02    | `02_DESIGN_SYSTEM.md`                                                                       | Look and feel: tokens, type, components, screen inventory              | UI agents, Stitch       |
| 03    | `03_ARCHITECTURE.md`                                                                        | Client, backend, hosting (Cloudflare reassessed), environments         | Builder agents          |
| 04    | `04_DATA_MODEL.md`                                                                          | Tables, fields, ownership, RLS                                         | Backend agents          |
| 05    | `05_NSOD_ENGINE_SPEC.md`                                                                    | Progression + readiness math, test matrix protocol                     | Logic agents, the owner |
| 06    | `06_AI_SPEC.md`                                                                             | Every Gemini call: model, prompt contract, guardrails, cost            | AI agents               |
| 07    | `07_ROADMAP.md`                                                                             | Milestones M0–M10, task graph, checkpoints                             | The owner, orchestrator |
| 08    | `08_TOOLCHAIN_AND_AUTOMATION.md`                                                            | Which tool builds what; the automated PR pipeline                      | The owner, orchestrator |
| 09    | `09_COMPLIANCE_SECURITY.md`                                                                 | HealthKit/App Store rules, UK GDPR, safety guardrails                  | Everyone                |
| 10    | `10_COST_MODEL.md`                                                                          | Running cost, cost per user, break-even                                | The owner               |
| 11    | `11_DECISION_LOG.md`                                                                        | Every architectural decision (ADR style), locked / proposed / reopened | Everyone                |
| 12    | `12_OPEN_QUESTIONS.md`                                                                      | What the owner still has to decide or provide                          | The owner               |
| 13–20 | Design QA, image prompts, Antigravity queue, email OTP, UX rounds, test plan, release guide | Working docs per round                                                 | As named                |
| 21    | `21_COACHING_RULES.md`                                                                      | Suggest-only coaching rules C1–C10 (D-56)                              | Logic agents            |
| 22    | `22_AI_PROMPTS.md`                                                                          | The prompt registry: every prompt, version and output schema (D-59)    | AI agents               |
| 23    | `23_EXERCISE_LIBRARY.md`                                                                    | Exercise + split library and rules-first generator (D-61)              | Builder agents          |
| 24    | `24_APP_MAP.md`                                                                             | Every screen, tap and choice in the app, with the flow chart           | Everyone, testers       |
| —     | `graphs/`                                                                                   | 16 Mermaid graphs (source) — rendered in the Graph Atlas page          | Everyone                |
| —     | `agent-context/`                                                                            | `CLAUDE.md`, `AGENTS.md`, `CONVENTIONS.md` to drop into the repo root  | Agents                  |
| —     | `reference/`                                                                                | Source inventory, Stitch DESIGN.md capture, conflict register          | Audit trail             |

## Source-of-truth hierarchy (when two things disagree)

1. `11_DECISION_LOG.md` (a LOCKED decision beats anything else)
2. `01_PRD.md` → feature intent and acceptance criteria
3. `05_NSOD_ENGINE_SPEC.md` + the hand-written test matrix → all math
4. `02_DESIGN_SYSTEM.md` → visual rules (Stitch is the **visual reference library**, not a build source)
5. Everything else, then chat history, then nothing. Agents never infer requirements that aren't written here.

See `graphs/14_source_of_truth.mmd`.

## Where each copy lives

| Copy           | Location                                                             | Edited by                   |
| -------------- | -------------------------------------------------------------------- | --------------------------- |
| Canonical      | GitHub `cdcasmor/Fitness-App` → `docs/`                              | PRs only                    |
| Working copy   | Mac `~/Documents/06 Projects/MONOLITH/docs`                          | Synced from repo            |
| Read-only copy | Google Drive folder "MONOLITH docs v6.1" (Google Docs)               | Re-uploaded on each version |
| Planning layer | Notion → Projects → MONOLITH, plus a "Docs v6.1" mirror page per doc | The owner + Claude          |
| Visual         | Stitch project "MONOLITH 1.0" (+ Stitch MCP)                         | Stitch, then tokens         |
| Graph Atlas    | Claude artifact page (renders `graphs/`)                             | Regenerated from `graphs/`  |

## What changed vs earlier docs (summary)

- **Merged**: PRD V4.0, V5.0, V1.2 ("New PRD"), the original Nov-2025 "Comprehensive Edition" PRD, Additional Features, Deployment Checklist, Working Doc, App Build Roadmap (14 stages), Notion "Ladder-style training app" requirements (now confirmed = MONOLITH), Stitch DESIGN.md "Tactical Precision", the AI Studio scaffold, and Claude project memory.
- **Reopened**: backend (Firebase vs Supabase) and hosting (Cloudflare added). Client platform re-examined (Next.js + Capacitor vs native SwiftUI vs Expo).
- **New**: architecture/infra graphs, data model, AI spec with cost, compliance/safety, cost model, automation pipeline, toolchain map (Gemini 4 Neon, Antigravity 2.0, Stitch MCP).
- **Fixed**: 16 contradictions, logged in `reference/CONFLICT_REGISTER.md`.
