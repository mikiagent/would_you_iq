# App Store Connect Submission Pack — WouldYouIQ (SwiftUI Rebuild)

## 1. App Record & Classification
- **App Name:** `WouldYouIQ`
- **Subtitle:** `Turn priorities into action`
- **Apple ID:** `6808812894`
- **Bundle ID:** `com.milankinzy.wouldyouiq`
- **SKU:** `EX1788562167210`
- **Primary Category:** `Productivity` (`PRODUCTIVITY`)
- **Secondary Category:** `Education` (`EDUCATION`)
- **Age Rating:** `4+` (`FOUR_PLUS`)
- **Pricing:** Free (No In-App Purchases, No Subscriptions, No Ads)
- **App Privacy:** Data Not Collected (`NSPrivacyTracking = false`, `NSPrivacyCollectedDataTypes = []`)
- **Export Compliance:** `ITSAppUsesNonExemptEncryption = false` (no custom cryptography)

## 2. Version 1.0.0 (Build 8) Metadata
- **Version ID:** `95b8044c-2292-4736-865f-9d29ec102a0b`
- **Localization ID (`en-US`):** `872fb365-b3d6-4db7-83a5-c0a17421b28e`
- **Copyright:** `2026 Milan Kinzy`
- **Release Type:** `MANUAL`
- **Privacy Policy URL:** `https://mikiagent.github.io/would_you_iq/privacy/`
- **Support URL:** `https://mikiagent.github.io/would_you_iq/support/`
- **Marketing URL:** `https://mikiagent.github.io/would_you_iq/`
- **Keywords (`80/100` chars):** `priority planner,tasks,to-do,focus,productivity,ELO,decision,budget,habits,goals`
- **Promotional Text (`130/170` chars):** `Stop guessing what to do next. Compare tasks, build a personal ELO priority ranking, and focus on one meaningful action at a time.`
- **Description:**
```text
WouldYouIQ turns an overwhelming task list into one clear next move.

Static priority labels go stale. WouldYouIQ uses quick, two-choice comparisons to learn what matters to you right now. Each decision updates a personal ELO ranking, so your task list adapts as your priorities change.

Use WouldYouIQ to:

• Compare tasks, projects, and budget choices in seconds
• See task and project ELO boards ranked by importance
• Get one focused "For You" recommendation instead of another endless list
• Run a built-in Focus Timer with step-by-step action checklists
• Organize tasks into projects, steps, lists, and boards
• Track a monthly budget alongside a Priority Alignment score

WouldYouIQ is 100% private and on-device—no account, no cloud sync, no ads, and no tracking. Export a JSON backup or delete all local data anytime in Settings.
```

## 3. Screenshots (6.9-inch iPhone / `APP_IPHONE_67`, `1320x2868` RGB)
All 6 screenshots uploaded and `COMPLETE` on App Store Connect:
1. `01_arena.png` — Pairwise "Would You?" comparison arena (Tasks / Projects / Budget)
2. `02_tasks.png` — Tasks grouped by project with Essential pins & ELO scores
3. `03_elo.png` — Live Task & Project ELO leaderboard
4. `04_for_you.png` — Focused "For You" single-action recommendation
5. `05_focus_runner.png` — Built-in Focus Runner timer & step-by-step checklist
6. `06_budget.png` — Monthly spending donut chart & Priority Alignment score

## 4. App Review Notes (Guideline 2.1 — Copy into App Store Connect)
```text
1. Purpose & Audience:
   WouldYouIQ is a 100% on-device priority discovery and focus app for iPhone. Users rank tasks, projects, and flexible budget items through quick two-choice ("Would You?") comparisons that update a personal ELO ranking, then act on their #1 priority in the For You focus runner.

2. Setup & Feature Walkthrough (No Login Required):
   - WouldYouIQ requires no account, login, or demo credentials.
   - On first launch, tap "Try with Sample Data" on the welcome screen (or complete the 4-step onboarding: name, pick >= 4 priorities, 3-round mini-tournament, Priority DNA reveal).
   - Would You? Tab: Switch between Tasks, Projects, and Budget at the top. Swipe or tap YES/NO/SKIP/ESSENTIAL to update ELO rankings. Completing 3 rounds triggers the Daily Calibration Complete ceremony and increments the streak.
   - Tasks Tab: Switch between Tasks (List/Board + filters + quick-add), ELO (Task ELO & Project ELO leaderboards), and Insights (actionable priority signals).
   - For You Tab: View the #1 prioritized task, tap "Start Focus" to open the Focus Runner countdown timer, or tap Done/Skip.
   - Budget Tab: Inspect the spending donut chart, edit Monthly Income, add/edit expenses, or tap "Rank Budget" to compare flexible spending against personal values.
   - Settings Tab: Export local data as JSON, load sample data, replay onboarding, delete all local data, or open Privacy Policy / Support.

3. External Services & SDKs:
   None. All data is stored locally in the app sandbox (Application Support/WouldYouIQ/state.json). There are no third-party analytics, ads, tracking SDKs, AI APIs, or In-App Purchases.

4. Regional & Legal Consistency:
   English (U.S.) metadata, screenshots, and linked support/privacy pages match the in-app experience.

5. Intellectual Property:
   100% original SwiftUI codebase, app icon, and sample data created by Milan Kinzy.

6. Regulated Claims:
   Budgeting tools are for personal planning only; no regulated financial, banking, or medical advice is provided.
```

## 5. Human Actions Required Before Clicking "Submit for Review"
1. **Push updated legal docs to GitHub Pages** (`/Users/milankinzy/Documents/would_you_iq`):
   `git -C /Users/milankinzy/Documents/would_you_iq status` then commit & `git push` `docs/` so the live `https://mikiagent.github.io/would_you_iq/privacy/` reflects the 100% on-device SwiftUI v1.0 release (no Supabase/Google/OpenRouter).
2. **Attach Build 8 (1.0.0)** to Version `1.0` once Apple finishes processing (or verify `asc builds list --app 6808812894`).
3. **Complete App Privacy ("Data Not Collected")** in App Store Connect to match `PrivacyInfo.xcprivacy`.
4. **Confirm Free Pricing & Storefronts** in App Store Connect Pricing and Availability.
5. **Enter App Review Contact Phone Number & Review Notes** (from Section 4 above) in App Store Connect.
6. **Confirm Export Compliance (`ITSAppUsesNonExemptEncryption = false`)** on Build 8 if prompted.
