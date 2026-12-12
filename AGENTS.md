# AGENTS.md — MONOLITH (for Antigravity, Gemini and any other agent)

Same rules as `CLAUDE.md`; this file exists because different tools look for different filenames.

## Roles
| Role | Default agent | Scope |
|---|---|---|
| Builder | Claude Code | Implements one issue per PR |
| UI verifier | Antigravity 2.0 | Compares simulator screenshots with the Stitch screen named in the issue (via Stitch MCP) |
| Reviewer (Gate 2) | Gemini 4 Neon | Reviews the diff against the spec card + AC; flags bugs, missing tests, scope creep. Never pushes code |
| Adversary (logic-risk) | Gemini 4 Neon | Proposes scenarios the NSOD matrix misses; never edits expected values |

## Review output format (Gate 2)
```
VERDICT: PASS | CHANGES_REQUESTED
AC coverage: AC1 ✅ … ACn ❌ (reason)
Bugs: [file:line] description
Missing tests: …
Out of scope changes: …
Security notes: …
```
