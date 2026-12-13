# MONOLITH — Open Questions for Cesar (v6.1)

## Still open (none block M0)

| ID   | Question                                                                                                                                                    | Default if no answer                                                              | Needed by |
| ---- | ----------------------------------------------------------------------------------------------------------------------------------------------------------- | --------------------------------------------------------------------------------- | --------- |
| Q-04 | Who is beta tester #2 (needs an Apple ID for TestFlight)?                                                                                                   | —                                                                                 | M8        |
| Q-08 | Add the "easy-session accelerator" NSOD rule (two easy sessions in a row → add weight early)?                                                               | No, revisit in v1.1                                                               | M3        |
| Q-11 | NSOD set cap per block (docs/05 rule 6 never defines it). Also: rule 6 as written fires on most load jumps, because the rep reset alone cuts workload >20%. | 5 sets in block 1, 4 in blocks 2–3 (matrix A5); revisit after first real sessions | M3        |
| Q-11 | Do you have InBody/DEXA results with matching photos for the body-comp accuracy test?                                                                       | Collect during beta                                                               | M6        |
| Q-13 | Budget for a one-off privacy/legal review before launch?                                                                                                    | Template policy for beta, lawyer before launch                                    | M9        |
| Q-17 | Price point and model                                                                                                                                       | Decide at M9 (D-22)                                                               | M9        |

## Answered 12 Dec 2026

| ID   | Answer                                                                                                                                                | Decision               |
| ---- | ----------------------------------------------------------------------------------------------------------------------------------------------------- | ---------------------- |
| Q-00 | Platform: native SwiftUI, Supabase, Cloudflare Workers, AI Studio archived                                                                            | D-02, D-03, D-12, D-14 |
| Q-01 | `#CCFF00`, 0 px corners                                                                                                                               | D-11                   |
| Q-02 | Command Center v1; v2 is a duplicate                                                                                                                  | D-26                   |
| Q-03 | MONOLITH, `com.cdcasmor.monolith`                                                                                                                     | D-25                   |
| Q-06 | Stitch experience bands (0–1 / 1–3 / 3+ yrs)                                                                                                          | D-20                   |
| Q-07 | Block 2 RPE 9–10, cap 10                                                                                                                              | D-27                   |
| Q-09 | Minimum age 18 everywhere                                                                                                                             | D-24                   |
| Q-10 | Watch read-only first, logging by M8                                                                                                                  | D-21                   |
| Q-12 | No Apple Developer account or Xcode yet: Claude enrols and installs via computer control in M0, prompting Cesar for payment, Apple ID sign-in and 2FA | T0.9a                  |
| Q-14 | Push access to Fitness-App granted                                                                                                                    | —                      |
| Q-15 | Supabase only, no Firebase prototype                                                                                                                  | D-03                   |
| Q-16 | Stills + cues at launch, film own demos in beta                                                                                                       | D-28                   |
| —    | Builder: Antigravity (Gemini) builds, Claude reviews                                                                                                  | D-15                   |
| —    | Prep Mode: post-launch, paid, 18+, safety review                                                                                                      | D-17                   |
| —    | NSOD steps +5% / +2.5% / +1.25%                                                                                                                       | D-19                   |
| —    | Docs live in repo + Mac + Drive + Notion                                                                                                              | D-23                   |
