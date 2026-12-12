# MONOLITH — Running Cost & Break-even v6.1

Estimates as of 12 Dec 2026. Re-run after M6 with real `ai_calls` data. Answers Ideas V2: "How to deploy? What's the running cost? How many users at what price to break even?"

## 1. Fixed monthly cost (beta → launch)

| Item                                    | Beta                                | Launch    | Note                           |
| --------------------------------------- | ----------------------------------- | --------- | ------------------------------ |
| Apple Developer Program                 | $8.25                               | $8.25     | $99/yr                         |
| Supabase                                | $0 (Free; pauses after 7 idle days) | $25       | Pro plan; spend cap on         |
| Cloudflare Workers + AI Gateway + Pages | $0                                  | ≈ $5      | Workers Paid; verify at signup |
| Domain                                  | ≈ $1                                | ≈ $1      |                                |
| Crash reporting                         | $0                                  | $0        | Free tier / Xcode Organizer    |
| **Total**                               | **≈ $9**                            | **≈ $40** |                                |

## 2. Variable AI cost per active user / month (estimate)

Gemini 4 Neon: $3 in / $15 out per 1M tokens. Hydrogen assumed ≈ half (verify).

| Call                    | Uses/mo | Tokens in/out (each) | Model    | $/mo        |
| ----------------------- | ------- | -------------------- | -------- | ----------- |
| A3 food photo           | 20      | 2,100 / 400          | Neon     | 0.25        |
| A4 body comp (3 photos) | 4       | 4,500 / 300          | Neon     | 0.07        |
| A1 program              | 1       | 6,000 / 3,000        | Neon     | 0.06        |
| A2 refine               | 4       | 3,000 / 500          | Hydrogen | 0.03        |
| A5 weekly insights      | 4       | 8,000 / 400          | Neon     | 0.12        |
| **Total**               |         |                      |          | **≈ $0.55** |

Levers: prompt caching (cached input is 95% cheaper on Neon), Hydrogen for vision if the eval holds, cap food photos per day.

## 3. Break-even

Users needed = fixed cost ÷ (price × (1 − App Store fee) − AI cost). App Store Small Business Program fee = 15%.

| Monthly price | Net per user | Users to cover $40 |
| ------------- | ------------ | ------------------ |
| $4.99         | $3.69        | 11                 |
| $9.99         | $7.94        | 6                  |
| $14.99        | $12.19       | 4                  |

Annual plans and a free tier (no AI features) change this; Prep Mode as a premium add-on is upside. Price decision = Q-05.

## 4. Budget guardrails (feed Gate 4)

- AI cost per active user ≤ 15% of net price.
- Per-user daily AI cap (e.g. 15 calls) enforced in the Worker.
- Alert in the weekly Notion digest when monthly AI spend > $20 during beta.
