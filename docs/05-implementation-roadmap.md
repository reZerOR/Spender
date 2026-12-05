# 05 — Implementation Roadmap

## Milestone 1: Project Bootstrap & Core Foundation
- Initialize Flutter project (`android` only config, `minSdk 24`, Material 3 theme).
- Add core dependencies (`flutter_riverpod`, `drift`, `sqlite3_flutter_libs`, `go_router`, `fl_chart`, `local_auth`, `flutter_secure_storage`, `file_picker`, `share_plus`, `csv`, `intl`, `flutter_local_notifications`).
- Implement `MoneyFormatter` (integer minor-unit math, parsing, tabular formatting) + unit tests.
- Implement `AppTheme` (light & dark Material 3 themes + semantic money colors).

## Milestone 2: Database Schema & Ledger Engine (Test-First)
- Define Drift tables (`app_settings`, `wallets`, `categories`, `people`, `transactions`, `tags`, `transaction_tags`).
- Seed default categories (`Expense` & `Income`) on initial DB creation.
- Build `LedgerDao` / `LedgerRepository` with atomic SQLite transactions for:
  - `expense`, `income`, `transfer`, `adjustment`
  - `lend`, `borrow`, `repay_in`, `repay_out` (including `skip_wallet`)
  - Edit & delete reversal logic
  - Wallet hide / reassign & delete logic
  - Deterministic balance recalculation
- Write comprehensive in-memory Drift unit tests covering all accounting transitions and edge cases.

## Milestone 3: Navigation, Onboarding & Wallets Feature
- Configure `GoRouter` with 4-tab `StatefulShellRoute` (`Home`, `Transactions`, `People`, `Wallets`).
- Build 1-step **Onboarding** (pick currency + starter wallets: *Hand Cash*, *Bank Account*).
- Build **Wallets Tab** + **Add/Edit Wallet Sheet** + **Wallet Detail** + **Delete (Hide / Reassign) Dialog**.

## Milestone 4: Quick Add Sheet & Transactions Feature
- Build the **Quick Add Modal Bottom Sheet** (`Expense`, `Income`, `Transfer`, `People`) with overdraft warning and inline category/person creation.
- Build **Transactions Tab** with search, multi-filters, daily grouping, and **Edit/Delete Transaction** flow.

## Milestone 5: People Ledger & Due Reminders
- Build **People Tab** (`All`, `You'll Get`, `You Owe`, `Settled` filters + sorting).
- Build **Add/Edit Person** (manual + optional Android contact picker).
- Build **Person Detail Ledger** with partial/full **Settle Up** flow and running balance display.
- Wire optional `flutter_local_notifications` due-date reminders.

## Milestone 6: Home Dashboard & Analytics
- Build **Home Dashboard** (Net Position, Total Wallets, You'll Get, You Owe, Monthly summary, horizontal Wallet cards, Due Soon alerts, Recent Activity).
- Build **Analytics Screen** (`fl_chart` category donut chart + income/expense cashflow bar chart + drill-down).

## Milestone 7: Settings, Backup/Export & App Lock
- Build **Categories Manager**, **Tags Manager**, and **Hidden Wallets** screens.
- Build **JSON Backup & Restore** (with schema validation & restore preview) + **CSV Export**.
- Build **PIN / Biometric App Lock** (`AppLockService` + lifecycle observer + `/lock` screen).

## Milestone 8: QA, Performance & Release APK
- Run full unit, widget, and integration tests (including 10,000-row scroll performance check).
- Verify backup/restore round-trip and cold-start speed on physical Android device/emulator.
- Configure release signing, app icon, splash screen, and build release `.apk` / `.aab`.
