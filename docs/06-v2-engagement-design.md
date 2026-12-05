# 06 — Engagement Design Specification

> **Unified Product:** Expense Track now ships solely with the Engagement Design system baked in (v1 flavor removed).

---

## 1. Step 0 — Foundation

- **The feeling answered:** *"Money anxiety & 'where did my cash go / who still owes me?'"* → replaced by calm daily clarity.
- **The core action:** **Log one money movement** (spend, earn, transfer, or lend/borrow) in seconds from the thumb zone.

---

## 2. How the Six Levers Are Implemented

| Lever | Concrete Implementation |
| :--- | :--- |
| **1. The Itch** | Onboarding & Settings let users anchor a daily offline check-in to a real moment (`Evening Wrap-up 9:00 PM`, `Midday Lunch 2:00 PM`, `Morning Commute 9:00 AM`, or `Off`). Notifications and empty states speak to the user's feeling (*"Before today ends — 10 seconds to keep Hand Cash & Bank in sync"*). |
| **2. The Lazy Thumb** | Pinned bottom thumb-zone Quick Add dock (Mode tabs + Amount + Save) **plus** quick amount chips (`+50 / +100 / +500 / +1000` or `+10 / +20 / +50 / +100`), uniform **1-Tap Quick Log** pills on Home, and **"1 log = day counted"** streak credit. |
| **3. The Paved Path** | Quick Add pre-selects the user's **most recently used Wallet & Category** automatically; Onboarding pre-selects primary currency, starter wallets, and Evening Check-in so users reach Home in one tap. |
| **4. The Slot Machine** | After saving an entry, `V2RewardGenerator` surfaces variable real-data insights (7-day average comparison, streak celebrations, pending people reminders, top category milestone) instead of static confirmation text. |
| **5. The Bottomless Pit** | Dead ends replaced with contextual next steps: post-save reward banner offers **"Log Another"** or **Analytics/People**, empty search offers **"Log '<query>' now"** & **"Clear Filters"**, empty Analytics offers **"Log Entry Now"**, and Home ends with a contextual **Next Step Card**. |
| **6. The Piggy Bank** | **GitHub-style Activity Heatmap** (`ActivityHeatmapGrid`) on Home (20 weeks) & Analytics (52 weeks) lights up brighter as more logs/expenses are added on a day (`0..4+` intensity levels, `Less ... More` legend, tap-to-inspect day details). Users can also generate & share a **Month / Year Clarity Card PNG** (`ShareSummarySheet`) showing total expense, days logged vs. missed, peak logging day, and embedded heatmap. |

---

## 3. Engagement Notes & What to Measure

- **Build Command:** `flutter build apk --release --split-per-abi`
- **Key Metrics to Track:**
  1. Time-to-first-logged-transaction after onboarding.
  2. Day-1 / Day-7 / Day-30 streak retention (`>= 1` log per day).
  3. 1-Tap Quick Log preset share vs. full Quick Add sheet opens.
  4. Share Clarity Card PNG exports per active monthly user.
