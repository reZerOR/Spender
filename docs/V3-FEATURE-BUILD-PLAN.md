# Spendar — V3 Feature & Engagement Build Plan

> **Scope:** Implements all approved **Part 1 (Real Utility Features)** and **Part 2 (`/engagement-design` Upgrades)**.  
> **Explicitly Excluded:** Split Bill / Shared Expense is **out of scope** and must **not** be implemented.  
> **Baseline:** Builds on `schemaVersion = 1` ([SPENDAR-ARCHITECTURE.md](./SPENDAR-ARCHITECTURE.md)).

---

## 1. Feature Inventory & Scope

### A. Real Utility Features (Part 1 — Excluding Split Bill)
| ID | Feature | Summary |
| :--- | :--- | :--- |
| **F1** | **Monthly Category Budgets & Daily Safe-to-Spend** | Overall monthly budget + per-category monthly limits, live progress bars (`75%` warning, `100%` alert), and one Home number: *"৳X safe to spend today"*. |
| **F2** | **Recurring Bills, Subscriptions & Salary (1-Tap Pay)** | Scheduled recurring `expense`, `income`, or `transfer` rules (`weekly`, `monthly`, `yearly`), morning due notification, and a Home **"Due Bills"** 1-tap confirm strip (never auto-mutates ledger silently). |
| **F3** | **One-Tap Polite Udhar Reminder (Share)** | Button on `PersonDetailScreen` (when `netBalance > 0`) composing a clean summary message with balance + optional due date via `share_plus`. |
| **F4** | **Savings Goals (Target Pots)** | Named target pots (`Emergency Fund`, `New Phone`, etc.) with target minor units, deadline, optional linked wallet, contribution/withdrawal tracking, and circular/bar progress. |
| **F5** | **Receipt / Cash Memo Photo Attachment** | Attach camera/gallery photo to any transaction, stored compressed in app-private `receipts/`, previewed/zoomed in `QuickAddSheet` (edit mode) and transaction detail, deleted cleanly on transaction removal. |

### B. Engagement Design Upgrades (Part 2 — 6-Lever Framework)
| Lever | Feature | Concrete UX & Trigger |
| :--- | :--- | :--- |
| **1. Itch** | **Smart Stakes Notifications** | Upgrade daily reminder copy with real stakes: current `safeToSpendToday`, due recurring bills, or due People balances; add optional Sunday Evening **"Weekly Money Snapshot"** trigger. |
| **2. Lazy Thumb** | **Amount-First Keypad + Pinned Templates + Home Widget** | Built-in thumb-friendly numeric keypad directly inside `QuickAddSheet` (`7-8-9`, `+100 / +500`, instant Save), user-pinned custom Quick Log buttons (`Cha ৳20`, `Rickshaw ৳40`), and Android Home-Screen **`+ Expense`** widget deep-linking to `/home?quickAdd=expense`. |
| **3. Paved Path** | **Time-of-Day Pre-Selection & Weekly Cash Check-In** | Default expense category by hour (`6–11 AM` → Transport, `11 AM–3 PM` → Food, `5–10 PM` → Groceries/Shopping when user hasn't picked), Wallet/Person route context pre-fill, plus 7-day `"Still have ৳X in Hand Cash?"` 1-tap `Adjustment` card. |
| **4. Slot Machine** | **Rich Variable Celebrations & Weekly Mystery Audit** | Replace plain post-save toast with a crisp micro-celebration banner/card featuring new variable insights (zero-spend streaks, week-over-week category drop %, ahead-of-last-month savings pace) + Sunday **"Weekly Mystery Audit"** card on Home/Analytics (e.g., total spent on small purchases `< ৳100`). |
| **5. Bottomless Pit** | **Post-Save & Empty-State Next Actions** | Post-save prompt links contextually (*"Log transfer fee?"* after transfer, *"Send confirmation?"* after settle); empty Analytics offers **"Copy Last Month's Budgets"** / **"Jump to Last Active Month"**; settled `৳0` person screen offers **"Add New Entry"** or **"View History"**. |
| **6. Piggy Bank** | **Streak Shield + Money Memory + Monthly Wrapped** | **Monthly Streak Shield** (1 automatic freeze/grace pass per month after a `7+` day streak), visible **"Money Memory"** stats (`X entries • Y months • Z settled`), and an upgraded Instagram-story-style **Monthly Wrapped Clarity Card** in `ShareSummarySheet`. |

---

## 2. Database & Backup Schema Plan (`schemaVersion` `1 → 2`)

Add a proper `onUpgrade(m, from, to)` migration in [app_database.dart](../lib/core/database/app_database.dart) so existing user data upgrades losslessly.

### 2.1 Altered Tables
1. **`Transactions`**
   - `receiptPath`: `TextColumn().nullable()` — relative path inside `<appDocsDir>/receipts/` (e.g., `rcpt_<id>_<ts>.jpg`). Never store absolute sandbox paths in backups.
2. **`AppSettings`**
   - `monthlyBudgetMinor`: `IntColumn().withDefault(const Constant(0))()` (`0` = unset)
   - `budgetAlertPercent`: `IntColumn().withDefault(const Constant(80))()`
   - `weeklyDigestEnabled`: `BoolColumn().withDefault(const Constant(true))()`

### 2.2 New Drift Tables (`lib/core/database/tables/tables.dart`)
1. **`Budgets`**
   - `id` PK autoincrement
   - `categoryId` FK → `Categories.id` (nullable = overall monthly cap if needed, or per-category non-null unique per month/default template)
   - `monthKey` (`TEXT`, e.g. `'default'` for recurring monthly budget or `'2026-12'` override)
   - `limitAmount` (`INTEGER > 0`)
   - `createdAt`, `updatedAt`
2. **`RecurringRules`**
   - `id` PK autoincrement
   - `title` (`TEXT`, e.g., `"Wi-Fi Bill"`, `"Monthly Salary"`)
   - `type` (`TEXT`: `'expense' | 'income' | 'transfer'`)
   - `amount` (`INTEGER > 0`)
   - `walletId` FK → `Wallets.id`
   - `toWalletId` FK → `Wallets.id` (nullable, for transfers)
   - `categoryId` FK → `Categories.id` (nullable)
   - `frequency` (`TEXT`: `'weekly' | 'monthly' | 'yearly'`)
   - `nextDueDate` (`DATETIME`)
   - `isActive` (`BOOLEAN DEFAULT 1`)
   - `lastPaidAt` (`DATETIME NULL`)
3. **`SavingsGoals`**
   - `id` PK autoincrement
   - `name` (`TEXT`, e.g., `"Emergency Fund"`)
   - `targetAmount` (`INTEGER > 0`)
   - `currentAmount` (`INTEGER DEFAULT 0`)
   - `walletId` FK → `Wallets.id` (nullable optional linked wallet)
   - `targetDate` (`DATETIME NULL`)
   - `colorHex`, `iconName` (`Lucide` key)
   - `isCompleted` (`BOOLEAN DEFAULT 0`)
   - `createdAt`
4. **`QuickTemplates`** *(user-pinned Lazy Thumb presets)*
   - `id` PK autoincrement
   - `label` (`TEXT`)
   - `type` (`TEXT`: `'expense' | 'income'`)
   - `amount` (`INTEGER > 0`)
   - `walletId` FK → `Wallets.id`
   - `categoryId` FK → `Categories.id`
   - `sortOrder` (`INTEGER DEFAULT 0`)
5. **Local Engagement State (`prefs_store`)**
   - Extend JSON prefs stored via `prefs_store_native.dart` / `prefs_store_web.dart`:
     - `shieldMonthKey` (`"2026-12"`) & `shieldUsedCount` (1 auto-shield per month once streak >= 7)
     - `lastCashCheckAt` (timestamp for 7-day Hand Cash check-in dismissal/completion)
     - `lastWeeklyAuditShownWeek` (ISO week string)

### 2.3 Backup & Export Compatibility
- Update `BackupDao` & `BackupService` (`backupVersion: 2`) to export/restore `budgets`, `recurringRules`, `savingsGoals`, `quickTemplates`, plus `Transactions.receiptPath` (with backward-compatible import for `backupVersion: 1` JSON files).

---

## 3. Navigation, Packages & Android Manifest

### 3.1 New Routes (`lib/core/router/app_router.dart`)
Keep the 4-tab floating bottom dock uncluttered (`Home`, `Txns`, `People`, `Wallets` + `+` FAB), and mount new management screens cleanly from Home cards / Analytics / Settings:
- `/budgets` — Monthly Budgets & Category Caps screen
- `/recurring` — Recurring Bills & Subscriptions manager
- `/goals` — Savings Goals / Target Pots screen
- `/templates` (or sheet inside Quick Add / Settings) — Pinned Quick Log Templates manager
- Deep-link support on `/home?quickAdd=expense` for Android Home-Screen Widget launch.

### 3.2 Candidate Packages (`pubspec.yaml`)
- `image_picker` *(only for Receipt Photo Attachment; optional `flutter_image_compress` or resize via `image_picker`'s `maxWidth: 1280, imageQuality: 78` to keep app lean)*
- `home_widget` *(Android Home-Screen `+ Expense` quick capture widget)*
- All other needs (`share_plus`, `flutter_local_notifications`, `fl_chart`, `lucide_icons_flutter`, `drift`) are **already installed**.

### 3.3 Android Manifest (`android/app/src/main/AndroidManifest.xml`)
- Add `<receiver>` for the Android `AppWidgetProvider` (no new runtime permissions needed for gallery/camera intents via `image_picker` / Android Photo Picker or for home-screen widgets).

---

## 4. Detailed Feature Specifications

### Phase 1 — Budgets & Daily Safe-to-Spend (`F1` + Itch + Bottomless Pit)
1. **Budgets DAO & Providers:** `watchMonthBudgetsWithSpend(year, month)` joining `Budgets` with monthly `expense` totals per `categoryId`.
2. **Safe-to-Spend Calculation:**
   - Base monthly limit = `overallBudget > 0 ? overallBudget : sum(categoryBudgets)`.
   - `remaining = max(0, baseMonthlyLimit - monthExpenseTotal)`.
   - `safePerDay = remaining ~/ remainingDaysInMonthIncludingToday`.
3. **Home Card:** Compact `LiquidGlassCard` showing `"৳420 safe today"` + remaining monthly bar; tap opens `/budgets`.
4. **Alerts:** Highlight `>= 75%` in amber warning and `>= 100%` in expense red; trigger local check notification if user crosses `80%` or `100%` on save.
5. **Bottomless Pit:** Empty budget month view includes **"Copy Last Month's Budgets"** CTA.

### Phase 2 — Recurring Bills & Subscriptions (`F2` + Itch)
1. **Due Bills Provider:** Watches active `RecurringRules` where `nextDueDate <= endOf(today + 3 days)`.
2. **Home "Due Soon" Strip:** Shows due/overdue recurring bills with a **1-Tap `Pay` / `Log`** button that executes `createTransaction(...)` AND advances `nextDueDate` by 1 cycle atomically inside `AppDatabase.transaction(...)`.
3. **Notifications:** Reschedule upcoming bill due-morning reminders alongside daily check-in reminders in `NotificationService`.
4. **Snooze / Skip:** Swipe or tap **"Skip This Cycle"** to advance `nextDueDate` without logging.

### Phase 3 — Udhar Reminder Share & Settled Next-Steps (`F3` + Bottomless Pit)
1. **Person Detail Action:** On `PersonDetailScreen`, when `person.netBalance > 0`, show **"Send Reminder"** (`LucideIcons.send` / `share2`) using `SharePlus.instance.share(...)` with clean text:
   > *"Hi `<Name>`, quick reminder about the `৳<Amount>` balance recorded in Spendar (`Due: <Date>` if set). Let me know when works for you!"*
2. **Settled Dead-End Fix:** When `netBalance == 0`, display clear **"All Settled • Add New Entry"** CTA instead of a static badge.

### Phase 4 — Savings Goals (`F4` + Piggy Bank)
1. **Goals Screen (`/goals`) & Home Preview:** Create goals (`name`, `targetAmount`, optional `walletId`, `targetDate`, Lucide icon + accent color).
2. **Contribute / Withdraw Flow:** Modal sheet lets user add funds (`+৳500`, `+৳1,000`, custom) which atomically increments `SavingsGoals.currentAmount` (and optionally logs a wallet `transfer` if source & target wallets differ).
3. **Milestone Visuals:** Animated progress bar + completion celebration badge when `currentAmount >= targetAmount`.

### Phase 5 — Receipt / Cash Memo Attachments (`F5`)
1. **Capture & Storage:** Inside `QuickAddSheet`, add a compact **"Receipt"** chip (`LucideIcons.camera` / `LucideIcons.image`) offering Camera or Gallery (`image_picker` with `maxWidth: 1280, imageQuality: 78`). Save copy under `<appDocDir>/receipts/`.
2. **Preview & Cleanup:** Show thumbnail chip inside `QuickAddSheet` and full-screen interactive viewer (`InteractiveViewer`) on tap; when a transaction is deleted or its receipt replaced, delete the old file safely from disk.
3. **Web Guard:** Disable camera capture gracefully or show web-unsupported hint on `kIsWeb` where local file paths don't persist.

### Phase 6 — Lazy Thumb & Paved Path Upgrades (Quick Add & Home)
1. **Built-In Amount-First Numeric Keypad (`QuickAddSheet`):**
   - Replace slow OS text-field typing delay with an optional/default custom crisp keypad (`0-9`, `.`, `⌫`, `+100`, `+500`, `Done/Save`) positioned in the bottom thumb zone (with a tap-to-use-system-keyboard toggle if desired).
2. **Pinned Quick Templates + Auto-Learned Presets (`V2QuickPresetsStrip`):**
   - Render user-pinned `QuickTemplates` first (editable/pinnable via `"Pin as Quick Log"` toggle when saving in `QuickAddSheet`), followed by top auto-learned `V2HabitSnapshot.presets`.
3. **Time-of-Day Smart Category Pre-Selection (`Paved Path`):**
   - On fresh Expense creation (not edit), infer category if user hasn't picked one yet:
     - `06:00–10:59` → Transport (fallback: Groceries/Other)
     - `11:00–15:59` → Food
     - `17:00–21:59` → Groceries / Shopping
     - Otherwise → `lastExpenseCategoryId`.
4. **7-Day Hand Cash Check-In (`Paved Path`):**
   - If a `cash` wallet exists and hasn't had an `adjustment` or check-in in `>= 7` days, show a dismissible compact card on Home: *"Still have ৳1,250 in Hand Cash?"* → `Yes (Exact)` resets timer; `Adjust` opens quick actual-balance dialog creating a single `TxType.adjustment`.
5. **Android Home-Screen Quick Expense Widget (`Lazy Thumb`):**
   - Small `2x1` / `4x1` Glance/AppWidget displaying today's spend + **`+ Expense`** CTA that launches `/home?quickAdd=expense`.

### Phase 7 — Slot Machine, Piggy Bank & Wrapped Upgrades
1. **Expanded `V2RewardGenerator`:**
   - Add **Zero-Spend Streak**, **Category Week-over-Week Drop %**, **Month-vs-Last-Month Savings Pace**, **Budget Under-Cap Praise**, and contextual post-save actions (*"Log Transfer Fee?"*, *"Share Confirmation?"*).
2. **Sunday Weekly Mystery Audit Card:**
   - Computes 1 surprising metric from the past 7 days (e.g. count & total of micro-spends `< ৳100`, peak spend weekday, or top tag `#coffee`) inside a sleek dismissible Home/Analytics insight card.
3. **Monthly Streak Shield:**
   - When computing streak in `v2_engagement_service.dart`, if `yesterday` was missed (`1`-day gap) and `streak >= 7` and `shieldUsedCount == 0` for the current `YYYY-MM`, preserve the streak and show a `"Shield Active — log today to keep your X-day streak"` pill on `V2StreakPiggyBankCard`.
4. **Money Memory & Monthly Wrapped (`ShareSummarySheet`):**
   - Show cumulative stored-value summary (`X entries • Y active months • Z people settled`) on Home/Settings.
   - Add a **"Monthly Wrapped"** toggle/layout in `ShareSummarySheet` highlighting Top Spend Category, Best Zero/Low-Spend Day, Active Streak, and Net Savings Rate as a shareable PNG.

---

## 5. Recommended Execution Order & Verification

Build in 3 clean milestones, verifying after each milestone:
1. **Milestone A (Schema + Budgets + Recurring + Goals):** Drift `schemaVersion = 2` migration, `BackupService v2`, `/budgets`, `/recurring`, `/goals`, plus Home Safe-to-Spend & Due Bills cards.
2. **Milestone B (Receipts + Udhar Reminder + Quick Add UX):** `QuickAddSheet` numeric keypad + pinned `QuickTemplates` + time-of-day category default + receipt attachments + `PersonDetailScreen` share reminder + 7-day Hand Cash check-in.
3. **Milestone C (Retention Polish + Android Widget):** Streak Shield, Weekly Mystery Audit, expanded `V2RewardGenerator`, Bottomless Pit dead-end CTAs, Monthly Wrapped card, and Android Home-Screen Widget.

### Verification Gate (Per Milestone)
- Unit tests in `test/`: migration `v1 → v2`, `Budgets` spend math, `RecurringRules` next-due advancement, `SavingsGoals` balance transitions, Streak Shield 1-day gap logic, and `BackupService v1/v2` backward-compatible restore.
- Widget tests in `test/`: `QuickAddSheet` keypad & pinned template save, Budget card progress, Safe-to-Spend calculation.
- Build gates:
  ```powershell
  flutter analyze
  flutter test
  flutter build web
  flutter build apk --release --split-per-abi
  ```
