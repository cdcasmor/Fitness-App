# Conflict register — contradictions found across sources, and resolution

| #   | Topic                      | Source A                                     | Source B                                                 | Resolution                                          |
| --- | -------------------------- | -------------------------------------------- | -------------------------------------------------------- | --------------------------------------------------- |
| C1  | Backend                    | Firebase (V4, Oct decision, roadmap)         | Supabase (V5, checklist, AI Studio)                      | Reopened → Supabase LOCKED (D-03)                   |
| C2  | Client                     | Native SwiftUI + SPM (original PRD)          | Next.js + Capacitor (V4/V5); Next.js web (AI Studio)     | Native SwiftUI LOCKED (D-02)                        |
| C3  | Hosting                    | Heroku + docker (original)                   | Vercel (checklist)                                       | Cloudflare Workers + Pages LOCKED (D-12)            |
| C4  | File size                  | 100 lines (V4/V5, AI Studio)                 | 200 lines (Oct decision)                                 | 200 (D-10, locked)                                  |
| C5  | Primary colour             | #C3FF00 (PRDs); #C3F400 (Mar-2026 DESIGN.md) | #CCFF00 (Stitch DESIGN.md); #D4FF00 (Stitch seed)        | #CCFF00 LOCKED (D-11)                               |
| C6  | Corner radius              | 0 px (PRDs)                                  | "moderate (2)" (Stitch DESIGN.md)                        | 0 px LOCKED (D-11)                                  |
| C7  | Fonts                      | Inter Black + JetBrains Mono (V1.2)          | Space Grotesk italic + Inter (Stitch)                    | Stitch wins (02 §3)                                 |
| C8  | Stitch usage               | Every view maps to a Stitch UUID (V5)        | Reference library + token file (Oct decision)            | Reference library (D-08)                            |
| C9  | Auth timing                | Phase 1 (V5)                                 | Stage 11 (roadmap)                                       | M7 (D-07)                                           |
| C10 | Deload trigger             | ">1.5 SD from the mean" (V4)                 | ">1.5 SD below the mean" (V5)                            | Only poor readiness, Rf_z ≤ −1.5 (05 §3)            |
| C11 | Progression %              | Weekly 3–5 / 1–2.5 / 0.5–1% (spec.md)        | Per-load-jump 2.5% (V4/V5); multiplier ranges (original) | Step per load jump 5 / 2.5 / 1.25% (D-19, proposed) |
| C12 | Accessory RPE vs hold rule | Accessory RPE 9–10 (V4)                      | Hold at RPE ≥ 9.5 (code)                                 | Block-specific caps (05 §2)                         |
| C13 | Experience bands           | 0–6 mo / 6–12 mo / 1+ yr (PRDs)              | 0–1 / 1–3 / 5+ yrs (Stitch S09)                          | Stitch bands, 3+ for advanced (D-20)                |
| C14 | Prep Mode timing           | MVP stage 13 (roadmap)                       | Not MVP, premium (Additional Features)                   | Premium, post-launch, safety review (D-17)          |
| C15 | Units                      | lbs in BF prompt (V5)                        | kg + metric/imperial toggle (Stitch)                     | Store SI, convert at UI (01 §5)                     |
| C16 | "Ladder app" vs MONOLITH   | Separate Notion entry                        | MONOLITH project                                         | Same product (D-01, the owner)                      |
