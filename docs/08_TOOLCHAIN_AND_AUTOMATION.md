# MONOLITH — Toolchain & Automation Plan v6.0

Graphs: `graphs/12_tool_routing.mmd`, `13_automation_pipeline.mmd`.

## 1. Where each kind of work is best done

| Work | Best tool | Why | Not here |
|---|---|---|---|
| Planning, docs, decisions, graphs, orchestration, scheduled check-ins | **Claude (this app)** + Notion | Reads Drive, Notion, GitHub, your Mac; runs scheduled tasks | Long code sessions |
| Visual design of new screens, design-system edits | **Stitch** (design agent) | MONOLITH 1.0 lives there; DESIGN.md + MCP export | Production code |
| Design → code handoff | **Stitch MCP** connected to Claude Code and Antigravity | Agents read live screens and tokens instead of stale exports | Copy-pasting HTML |
| Primary builder (repo-wide changes, tests, PRs) | **Claude Code** (Opus 5.5) on the Mac, plus the Claude Code GitHub Action for issue-driven tasks | Strong at multi-file TS/Swift, runs `xcodebuild`, branch → PR | — |
| UI stages with visual verification, parallel agents | **Antigravity 2.0** (Gemini 4 Neon) desktop app / Antigravity CLI | Agent manager, browser + simulator verification, Stitch export target | Logic-risk stages (use as critic there) |
| Independent reviewer (Gate 2) and adversary (stage 7c) | **Gemini 4 Neon** via API in a GitHub Action (or Antigravity) | Different model family than the builder, 1M context reads the whole repo | Building the same PR it reviews |
| Prompt prototyping for in-app AI (A1–A6) | **Google AI Studio** (prompt playground only) | Fast iteration on Gemini prompts with images | App code (see §3) |
| Research corpus (exercise science, NSOD rationale) | **Gemini Notebook** "MONOLITH 2.0 – Business Notebook" + Gemini app (Deep Research) | Source-grounded answers, already holds your PRDs and prep protocols | Specs (they live in `docs/`) |
| Second opinion on plans | Gemini app (Neon) | Cheap cross-check | — |
| Status, stages, decisions, open questions, content pipeline | **Notion** | Your planning home; scheduled tasks write here | Specs and code |
| Canonical docs and code | **GitHub** `cdcasmor/Fitness-App` | Agents read `docs/`; every change is a PR | — |

**Rule:** one model builds, a different model reviews (Build Playbook). Default pairing: Claude Code builds, Gemini 4 Neon reviews. For UI-heavy M1/M2 you may flip it (Antigravity builds against Stitch, Claude reviews). Compare cost per merged PR after M2 and lock the pairing.

**Playbook correction:** Google retired consumer access to the Gemini CLI on 18 Jun 2026 in favour of the **Antigravity CLI**. The Build Playbook in Notion should say "Antigravity CLI", not "Gemini CLI".

## 2. Google AI Studio "Monolith" app: verdict = scrap as codebase
Reviewed 12 Dec 2026: Next.js + Supabase scaffold (spec.md, data-model.md, `nsod.ts`, `metabolic.ts`, `biometrics.ts`, a heatmap component). It lost most files once (restored from a 21 Mar snapshot), contradicts the native-iOS direction (D-02), and its `nsod.ts` has 7 defects (`05_NSOD_ENGINE_SPEC.md` §4).
- **Keep:** the original "Comprehensive Edition" PRD text (captured in `reference/`), the heatmap idea (28-day, 7-column grid), and the TDEE formula (Mifflin-St Jeor).
- **Drop:** the code. Archive the app (don't delete) and rename it "Monolith (archived – prompt lab)". Use AI Studio for prompts only.
- "Kinetic.sys" (another AI Studio app, Mar 2026) is an older mock; archive as well.

## 3. The automated build pipeline

```
Notion Stage → GitHub Issue (from task DAG, labelled agent:claude / agent:antigravity, risk:logic|ui)
  → builder agent creates branch feat/<task-id> → writes tests first → code → opens PR
  → Gate 1 Self-check (CI): lint, typecheck, unit + NSOD matrix, RLS test, xcodebuild test, snapshot tests
  → Gate 2 Independent review: Gemini 4 Neon Action reviews diff vs spec card + AC; posts findings
  → Builder fixes until Gate 1+2 pass (max 3 loops, then escalate to Cesar)
  → Gate 3 Security: gitleaks, npm/SwiftPM audit, permission diff (Info.plist, entitlements, RLS)
  → Gate 4 Cost/perf: bundle size, AI calls per feature vs budget (10_COST_MODEL), API p95
  → Gate 5 Cesar approves (summary comment with every gate's result + screenshots)
  → merge → deploy: wrangler deploy (staging), supabase db push (staging), Xcode Cloud → TestFlight
  → post-merge: Journey Log entry + content cascade draft (scheduled)
```

Nothing merges or deploys to prod without Cesar's OK in chat (Build Playbook rule, kept).

### What runs automatically vs what needs Cesar
| Automatic | Needs Cesar |
|---|---|
| Issue creation from the task DAG | Accepting decisions, writing the NSOD matrix |
| Branch, code, tests, PR, Gates 1–4 | Gate 5 approval and merge |
| Staging deploys and TestFlight internal builds | Prod deploy, App Store submission |
| Weekly status + cost digest to Notion (scheduled task, Sundays) | Stitch design approvals |
| Content cascade drafts from merged PRs | Editing and posting content |

## 4. Setup checklist (M0)
1. Gemini API key → macOS Keychain + GitHub Actions secret `GEMINI_API_KEY` (never in chat or Notion).
2. Anthropic key for the Claude Code Action → GitHub secret.
3. Stitch API key → Keychain; add Stitch MCP to Claude Code (`.mcp.json`, key from env) and Antigravity.
4. Cloudflare API token (Workers + AI Gateway scopes) → GitHub secret.
5. Supabase access token → GitHub secret.
6. Apple: developer account, App Store Connect API key for Xcode Cloud/fastlane.
7. Grant this Claude project push access to `Fitness-App` (for PRs from chat).

## 5. Build-in-public automation (kept from the content cascade)
GitHub is the continuous signal. A weekly scheduled task reads merged PRs + the Journey Log, drafts a Substack stage note, and adapts it for LinkedIn/X/IG; Cesar adds the lived insight (~10 min) and posts. Paid artifacts accumulate: test matrices, CLAUDE.md, prompt templates, the docs set itself.
