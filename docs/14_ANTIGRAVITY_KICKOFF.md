# 14 — Antigravity kickoff: M1 fidelity pass (paste into Antigravity)

You are the MONOLITH builder (D-15). Read AGENTS.md, CONVENTIONS.md, docs/11_DECISION_LOG.md and
docs/13_DESIGN_QA.md first. Claude reviews every PR; the owner approves.

Task: make the iOS app match the Stitch project "MONOLITH 1.0" 1:1, one screen per PR.
Order: G2 tab bar + G3 back button + G4 top bar → Command Center → Library → Workout Details →
Active Session → Nutrition → Profile/Settings → Onboarding (Goal Selection, Athlete Setup, Sign In).

For each screen:

1. Spec: docs/reference/stitch/<screen>/code.html + screen.png (exported 13 Dec), else pull from Stitch via MCP (Command Center, Library, Nutrition Hub, Workout Details, Active Session, Goal Selection, Athlete Setup aren't in the export yet). Download any lh3.googleusercontent.com images into Assets.xcassets.
2. Implement in SwiftUI under apps/ios/Monolith/UI using only DesignSystem tokens and MonoFont.
   Keep all existing logic (NSOD calls, check-ins, swap, SwiftData models): restyle, don't rewrite.
3. Images: use assets in apps/ios/Monolith/Assets.xcassets (one image set per asset; no remote URLs).
4. Branch feat/M1-<screen>, files ≤ 200 lines, then run
   xcodebuild -project apps/ios/Monolith.xcodeproj -scheme Monolith -destination 'platform=iOS Simulator,name=iPhone 17' test
5. Open a PR with the Stitch screenshot and a simulator screenshot side by side, and tick the QA items.

Never push to main, never merge, never commit secrets or personal data. If unsure, stop and ask in the PR.
