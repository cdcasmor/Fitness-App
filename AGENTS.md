# AGENTS.md — MONOLITH (for Antigravity, Gemini and any other agent)

Same rules as `CLAUDE.md`; this file exists because different tools look for different filenames.

## Roles

| Role                   | Default agent                   | Scope                                                                                                                             |
| ---------------------- | ------------------------------- | --------------------------------------------------------------------------------------------------------------------------------- |
| Builder                | Antigravity 2.0 (Gemini 4 Neon) | Implements one issue per PR; verifies UI against the Stitch screen named in the issue (via Stitch MCP) with simulator screenshots |
| Reviewer (Gate 2)      | Claude (GitHub Action)          | Reviews the diff against the spec card + AC; flags bugs, missing tests, scope creep. Never pushes code                            |
| Adversary (logic-risk) | Claude                          | Proposes scenarios the NSOD matrix misses; never edits expected values                                                            |
| Fallback builder       | Claude Code                     | Only when the builder is out of quota or stuck after 3 loops                                                                      |

## Review output format (Gate 2)

```
VERDICT: PASS | CHANGES_REQUESTED
AC coverage: AC1 ✅ … ACn ❌ (reason)
Bugs: [file:line] description
Missing tests: …
Out of scope changes: …
Security notes: …
```

## Privacy rule (the owner, 12 Dec 2026, non-negotiable)

- Never put API keys, tokens, passwords, personal names, emails, addresses, locations, health or user data in code, commits, PR/issue text, logs, test fixtures, screenshots or any public place.
- Test data uses obviously fake values (`test-user-1`, `athlete@example.com`).
- Commits use the GitHub noreply email, never a personal address.
- If anything sensitive is ever committed: stop, tell the owner, rotate the secret, and scrub history.
