# Spendar — Architecture & Core Specification

> **App:** Spendar (`expense_track`)  
> **Platforms:** Android (Release APK) & Web  
> **Mode:** 100% Offline-First, Zero Login  
> **Visual & UI System:** [DESIGN.md](../DESIGN.md) • `lucide_icons_flutter` • Floating Pill Nav Dock • 6 Themes (Light, Dark, Midnight OLED, Forest Emerald, Liquid Glass Light/Dark)

---

## 1. Product Pillars & Core Financial Rules

1. **Expenses & Income** — Daily spending and earnings organized by custom categories and `#tags`.
2. **Multi-Wallet Balances** — Unlimited wallets (`cash`, `bank`, `mobile_wallet`, `card`, `savings`, `other`) with transfers, negative-balance warning (allowed), balance adjustments, and Hide / Reassign-on-Delete safety.
3. **People Udhar Ledger** — Running `netBalance` per person (`You'll get` `+`, `You owe` `-`, `Settled` `0`) across `lend`, `borrow`, `repay_in`, and `repay_out`, with optional **Skip Wallet (pre-existing debt)** and due dates.

### Ledger Math & Invariants
- **Monetary storage:** 64-bit signed integers in minor units (`100` = `1.00`), formatted with tabular figures (`MoneyFormatter` / `MoneyText`).
- **Strictly positive `transactions.amount` (`> 0`):** Direction is encoded by `TxType` (or `adjustmentSign` for `adjustment`).
- **ACID mutations:** Every create/edit/delete/reassign/restore runs inside `AppDatabase.transaction(...)` inside [ledger_dao.dart](../lib/core/database/daos/ledger_dao.dart).
- **Net Worth formula:** `SUM(active wallets) + SUM(max(0, person.netBalance)) - SUM(abs(min(0, person.netBalance)))`.
- **Transfers & People loans** do **not** inflate monthly Income/Expense cashflow reports.

---

## 2. Database Schema (`AppDatabase`, `schemaVersion = 1`)

Defined in [tables.dart](../lib/core/database/tables/tables.dart) & [app_database.dart](../lib/core/database/app_database.dart):

| Table | Key Columns | Purpose |
| :--- | :--- | :--- |
| `AppSettings` | `id=1`, `currencyCode`, `currencySymbol`, `decimalDigits`, `themeMode`, `appLockEnabled`, `biometricEnabled`, `onboardingDone` | Single-row app preferences (PIN hash/salt stored separately in `flutter_secure_storage`) |
| `Wallets` | `id`, `name`, `type`, `initialBalance`, `currentBalance`, `colorHex`, `iconName`, `note`, `isHidden`, `sortOrder` | Asset accounts with materialized running balances |
| `Categories` | `id`, `name`, `kind` (`expense`\|`income`), `colorHex`, `iconName`, `isDefault`, `isArchived`, `sortOrder` | Income & expense classification |
| `People` | `id`, `name`, `phone`, `note`, `netBalance`, `nextDueDate` | Counterparties for receivables/payables |
| `Transactions` | `id`, `type`, `amount`, `walletId`, `toWalletId`, `categoryId`, `personId`, `skipWallet`, `adjustmentSign`, `occurredAt`, `dueDate`, `note` | Full immutable-style ledger entries |
| `Tags` / `TransactionTags` | `id`, `name`, `colorHex` / (`transactionId`, `tagId`) | Cross-category labels |

DAOs: `LedgerDao`, `AnalyticsDao`, `BackupDao`.

---

## 3. Architecture & Code Map

```text
lib/
├── main.dart / app.dart                # Entry point, LiquidGlassBackdrop wrapper, lock lifecycle observer
├── core/
│   ├── constants/                      # currencies.dart, default_categories.dart, icon_catalog.dart (Lucide)
│   ├── database/                       # app_database.dart, tables/, daos/, connection/ (native & web)
│   ├── providers/app_providers.dart    # Riverpod streams & service providers
│   ├── router/app_router.dart          # GoRouter (4-tab StatefulShellRoute + floating dock + detached FAB)
│   ├── security/app_lock_service.dart  # SHA-256 + 16-byte salt PIN + local_auth biometrics
│   ├── services/                       # backup_service.dart, csv_export_service.dart, notification_service.dart
│   ├── theme/app_theme.dart            # 6 presets + SemanticMoneyColors extension
│   ├── utils/money_formatter.dart      # Minor-unit parser & tabular formatter
│   └── widgets/                        # liquid_glass_surface.dart, slide_date_range_sheet.dart, option_picker_sheet.dart, money_text.dart
└── features/
    ├── onboarding/                     # 1-step currency, starter wallets & daily check-in setup
    ├── home/                           # Net Position, Monthly In/Out, Streaks, Quick Presets, Wallets strip, Due Soon, Recent Activity
    ├── transactions/                   # Search, slideable Date Range, picker sheets, daily grouped ledger, QuickAddSheet
    ├── people/                         # Directory (filters + sort sheet), PersonDetailScreen settle/lend/borrow flows
    ├── wallets/                        # Total liquid card, WalletFormSheet, WalletDetailScreen, Hide/Reassign dialog
    ├── analytics/                      # Month/Year toggle, fl_chart cashflow & donut breakdown, 52-week ActivityHeatmapGrid
    ├── engagement/                     # v2_engagement_service.dart, v2_widgets.dart, share_card_sheet.dart (PNG Clarity Card)
    └── settings/                       # Currency, Theme, Check-in reminder, Categories, Tags, Hidden Wallets, Backup/CSV, App Lock
```

---

## 4. Navigation, UI & Shipped Engagement System

- **Navigation (`GoRouter`):** `/lock`, `/onboarding`, 4-tab shell (`/home`, `/transactions`, `/people`, `/wallets`) with a unified floating capsule navbar + detached circular `+` FAB across all themes, plus pushed routes (`/people/:id`, `/wallets/:id`, `/analytics`, `/settings/*`). Every main tab exposes **Settings** in its top-right AppBar; all modal bottom sheets open via `useRootNavigator: true`.
- **Liquid Glass Performance:** `LiquidGlassSurface` / `LiquidGlassCard` uses a `RepaintBoundary` + gradient fill + single `drawRRect` specular rim stroke (zero per-frame `BackdropFilter` or mesh generation).
- **Shipped Engagement Levers (`v2_engagement_service.dart`):**
  1. **Itch:** Configurable offline daily check-in notification (`Morning 9 AM`, `Lunch 2 PM`, `Evening 9 PM`).
  2. **Lazy Thumb:** Detached thumb-zone `+` button, quick amount chips, 1-Tap Quick Log presets on Home, and 1-log-per-day streak credit.
  3. **Paved Path:** Auto pre-selects last-used wallet & category.
  4. **Slot Machine:** `V2RewardGenerator` rotates variable post-save snackbar insights (7-day average comparison, streak milestones, unsettled person nudge, top category).
  5. **Bottomless Pit:** Contextual next steps in reward banner, empty search *"Log '<query>'"*, empty Analytics CTA, and Home `V2NextStepCard`.
  6. **Piggy Bank:** 7-day streak card, 52-week GitHub-style `ActivityHeatmapGrid`, and PNG `ShareSummarySheet`.

---

## 5. Verification Commands

```powershell
flutter analyze
flutter test
flutter build web
flutter build apk --release --split-per-abi
```
