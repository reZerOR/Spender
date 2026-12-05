# 03 — Flutter Architecture & Tech Stack (Android)

## 1. Core Stack & Packages

| Concern | Package / Choice | Rationale |
| :--- | :--- | :--- |
| **Framework** | Flutter (Dart 3.x, Material 3) | Android-only target, fast native rendering |
| **State Management** | `flutter_riverpod` (`riverpod_annotation`) | Compile-safe reactive streams from Drift, clean DI & testing |
| **Local Database** | `drift` + `sqlite3_flutter_libs` | Type-safe SQLite queries, migrations, reactive `watch*` streams, ACID transactions |
| **Navigation** | `go_router` | Declarative tabs (`StatefulShellRoute`), deep links, lock-screen redirect |
| **Charts** | `fl_chart` | Donut/pie category breakdowns & monthly cashflow bar charts |
| **App Lock / Crypto** | `local_auth`, `flutter_secure_storage`, `crypto` | Biometric + salted SHA-256 PIN lock stored in Android Keystore |
| **Backup / Export** | `file_picker`, `share_plus`, `path_provider`, `csv` | JSON backup/restore & CSV export via Android SAF / share sheet |
| **Due Reminders** | `flutter_local_notifications`, `timezone` | Offline local Android notifications for People due dates |
| **Formatting** | `intl` | Currency & localized date formatting |
| **Codegen** | `build_runner`, `drift_dev`, `riverpod_generator`, `freezed` *(optional)* | Eliminates boilerplate for DB & providers |

---

## 2. Project Folder Structure (Feature-First)

```text
lib/
├── main.dart
├── app.dart                        # MaterialApp.router, theme, lock lifecycle observer
├── core/
│   ├── constants/
│   │   ├── default_categories.dart
│   │   ├── currencies.dart
│   │   └── icon_catalog.dart
│   ├── database/
│   │   ├── app_database.dart       # Drift database + schemaVersion + migrations
│   │   ├── tables/                 # wallets.dart, categories.dart, people.dart, transactions.dart, tags.dart, settings.dart
│   │   └── daos/                   # ledger_dao.dart, analytics_dao.dart, backup_dao.dart
│   ├── router/
│   │   └── app_router.dart         # GoRouter + StatefulShellRoute (4 tabs) + Lock guard
│   ├── security/
│   │   └── app_lock_service.dart   # PIN hashing, Keystore storage, biometric prompt
│   ├── services/
│   │   ├── backup_service.dart     # JSON export/import + schema validation
│   │   ├── csv_export_service.dart
│   │   └── notification_service.dart
│   ├── theme/
│   │   └── app_theme.dart          # Material 3 ColorScheme (light & dark), semantic money colors
│   └── utils/
│       └── money_formatter.dart    # Minor-unit <-> display string & input parser
└── features/
    ├── onboarding/                 # First-run currency + starter wallets setup
    ├── home/                       # Dashboard summary cards, wallet strip, due alerts, recent list
    ├── transactions/               # Full transaction list, filters, Quick Add sheet, detail/edit
    ├── people/                     # People list (To Get / To Give), person ledger detail, settle flow
    ├── wallets/                    # Wallets grid/list, add/edit wallet, wallet detail, hide/reassign
    ├── analytics/                  # Monthly charts, category breakdown, cashflow bars
    └── settings/                   # Currency, categories manager, tags, backup/export, app lock, hidden wallets
```

---

## 3. Data Flow & State Architecture

1. **Drift Reactive Streams as Single Source of Truth:**
   - Repositories expose `Stream<T>` backed by Drift `.watch()` queries (e.g., `watchActiveWallets()`, `watchPeopleBalances()`, `watchFilteredTransactions(filter)`).
   - Riverpod `StreamProvider`s subscribe to these streams so every screen (`Home`, `Wallets`, `People`, `Transactions`, `Analytics`) updates instantaneously whenever a transaction is added, edited, or deleted.
2. **Write Path via `LedgerRepository`:**
   - UI controllers never mutate wallet or person balances directly.
   - All mutations call `LedgerRepository` methods (`createTransaction`, `updateTransaction`, `deleteTransaction`, `reassignAndDeleteWallet`, `restoreBackup`), which wrap every read-modify-write inside `appDatabase.transaction(...)`.
3. **Validation Layer:**
   - Domain validators enforce invariants before touching SQLite:
     - `amount > 0`
     - `transfer` requires `walletId != toWalletId`
     - `expense` / `income` require `categoryId != null` and `walletId != null`
     - `lend` / `borrow` require `personId != null`, and `walletId != null` unless `skipWallet == true`
     - `repay_in` / `repay_out` require `personId != null` and `walletId != null`

---

## 4. Navigation & Routing (`GoRouter`)

```text
/lock                       # Shown when app_lock_enabled & locked
/onboarding                 # Shown once when onboarding_done == false
/                           # StatefulShellRoute (4 persistent tabs)
  ├── /home                 # Tab 1: Home Dashboard
  ├── /transactions         # Tab 2: Transactions & Search/Filters
  ├── /people               # Tab 3: People (To Get / To Give)
  └── /wallets              # Tab 4: Wallets
/people/:id                 # Person Ledger Detail & Settle Up
/wallets/:id                # Wallet Detail & Ledger
/analytics                  # Monthly Charts & Breakdown
/settings                   # App Settings
  ├── /settings/categories  # Custom Expense & Income Categories
  ├── /settings/hidden-wallets
  └── /settings/backup      # JSON Backup / Restore & CSV Export
```

- **Center `+` FAB** is anchored in the bottom shell scaffold and opens the **Quick Add Modal Bottom Sheet** from any of the 4 main tabs, optionally pre-selecting context (e.g., tapping `+` inside `/wallets/:id` pre-selects that wallet; tapping `Lend/Settle` inside `/people/:id` pre-selects that person).

---

## 5. Security & Lifecycle (`No Login`, Optional Lock)

- **PIN Storage:** When the user sets a PIN, generate a 16-byte random salt, compute `SHA-256(salt + pin)`, and store both in `flutter_secure_storage` (Android `EncryptedSharedPreferences` / Keystore).
- **App Lifecycle Guard:** `WidgetsBindingObserver` watches `AppLifecycleState.paused` / `resumed`. If `app_lock_enabled == true`, lock state triggers after a configurable grace period (e.g., immediate or 30 seconds in background) and redirects via `GoRouter` to `/lock`.
- **Biometrics:** `local_auth` offers fingerprint/face prompt on `/lock`, with PIN fallback always available.

---

## 6. Android Permissions & Manifest Notes

- **Required:** None beyond standard Flutter runtime (offline DB lives in app-private storage).
- **Optional (Requested only when user uses the feature):**
  - `USE_BIOMETRIC` — only if user enables Biometric Lock.
  - `POST_NOTIFICATIONS` / `SCHEDULE_EXACT_ALARM` (or inexact daily check via `flutter_local_notifications`) — only if user sets a due-date reminder on a People entry.
  - `READ_CONTACTS` — only if user taps *"Pick from Contacts"* when adding a person (manual entry works with zero permissions).
  - Storage export/import uses Android **Storage Access Framework (`file_picker`)**, avoiding broad legacy storage permissions.

---

## 7. Testing Strategy

| Layer | What to Test | Tools |
| :--- | :--- | :--- |
| **Unit Tests** | `MoneyFormatter` parsing/formatting, transaction validation rules, CSV & JSON serialization | `flutter_test` |
| **Database / Ledger Tests** | Every accounting transition (`expense`, `income`, `transfer`, `lend`, `borrow`, `repay_in`, `repay_out`, `skip_wallet`, edit, delete, wallet reassign, deterministic balance recalculation) using Drift `NativeDatabase.memory()` | `flutter_test` + `drift` |
| **Widget Tests** | Quick Add sheet tab switching & validation, Person settle flow, Home summary totals | `flutter_test` + `ProviderScope` overrides |
| **Integration Test** | End-to-end onboarding → add wallet → expense → lend → partial repay → JSON backup & restore | `integration_test` |
