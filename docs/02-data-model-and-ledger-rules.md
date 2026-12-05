# 02 — Data Model & Ledger Rules

## 1. Monetary Representation

All amounts are stored as **64-bit signed integers (`INTEGER`) in minor units** (e.g., `100` = `1.00`, `25075` = `250.75` for 2-decimal currencies).

- Avoids IEEE-754 floating-point drift (`0.1 + 0.2 != 0.3`).
- `app_settings.decimal_digits` controls formatting (default `2`, supports `0` for JPY/KRW if desired).
- `transactions.amount` is always strictly positive (`> 0`). Direction is determined by `transactions.type`.

---

## 2. Entity-Relationship Overview

```mermaid
erDiagram
    WALLETS ||--o{ TRANSACTIONS : "source (wallet_id)"
    WALLETS ||--o{ TRANSACTIONS : "target transfer (to_wallet_id)"
    CATEGORIES ||--o{ TRANSACTIONS : "classifies"
    PEOPLE ||--o{ TRANSACTIONS : "counterparty (person_id)"
    TRANSACTIONS ||--o{ TRANSACTION_TAGS : "has"
    TAGS ||--o{ TRANSACTION_TAGS : "applied to"

    WALLETS {
        int id PK
        text name
        text type
        int initial_balance
        int current_balance
        int color_hex
        text icon_name
        bool is_hidden
        int sort_order
        datetime created_at
    }

    CATEGORIES {
        int id PK
        text name
        text kind
        int color_hex
        text icon_name
        bool is_default
        bool is_archived
        int sort_order
    }

    PEOPLE {
        int id PK
        text name
        text phone
        text note
        int net_balance
        datetime next_due_date
        datetime created_at
    }

    TRANSACTIONS {
        int id PK
        text type
        int amount
        int wallet_id FK
        int to_wallet_id FK
        int category_id FK
        int person_id FK
        bool skip_wallet
        datetime occurred_at
        datetime due_date
        text note
        datetime created_at
        datetime updated_at
    }

    TAGS {
        int id PK
        text name
        int color_hex
    }

    TRANSACTION_TAGS {
        int transaction_id PK, FK
        int tag_id PK, FK
    }
```

---

## 3. SQLite / Drift Table Definitions

### 3.1 `app_settings` (Single-Row Key/Value or Typed Config Table)
| Column | Type | Constraints | Notes |
| :--- | :--- | :--- | :--- |
| `id` | `INTEGER` | `PRIMARY KEY` | Always `1` |
| `currency_code` | `TEXT` | `NOT NULL DEFAULT 'BDT'` | ISO 4217 code (`BDT`, `USD`, `EUR`, etc.) |
| `currency_symbol` | `TEXT` | `NOT NULL DEFAULT '৳'` | Display symbol |
| `decimal_digits` | `INTEGER` | `NOT NULL DEFAULT 2` | `0` or `2` |
| `theme_mode` | `TEXT` | `NOT NULL DEFAULT 'system'` | `system` \| `light` \| `dark` |
| `app_lock_enabled` | `BOOLEAN` | `NOT NULL DEFAULT 0` | PIN / biometric lock toggle |
| `biometric_enabled` | `BOOLEAN` | `NOT NULL DEFAULT 0` | Fingerprint/face unlock |
| `onboarding_done` | `BOOLEAN` | `NOT NULL DEFAULT 0` | Skips first-run setup once `true` |

> **Security Note:** PIN hash + salt are **not** stored in SQLite; they live in `flutter_secure_storage` (Android Keystore-backed).

---

### 3.2 `wallets`
| Column | Type | Constraints | Notes |
| :--- | :--- | :--- | :--- |
| `id` | `INTEGER` | `PRIMARY KEY AUTOINCREMENT` | |
| `name` | `TEXT` | `NOT NULL` | e.g., `"Hand Cash"`, `"City Bank"` |
| `type` | `TEXT` | `NOT NULL` | `cash` \| `bank` \| `mobile_wallet` \| `card` \| `savings` \| `other` |
| `initial_balance` | `INTEGER` | `NOT NULL DEFAULT 0` | Opening balance in minor units |
| `current_balance` | `INTEGER` | `NOT NULL DEFAULT 0` | Materialized running balance (recomputable from ledger) |
| `color_hex` | `INTEGER` | `NOT NULL` | ARGB color int |
| `icon_name` | `TEXT` | `NOT NULL` | Material/Lucide icon identifier |
| `note` | `TEXT` | `NULL` | Optional memo (e.g., last 4 digits) |
| `is_hidden` | `BOOLEAN` | `NOT NULL DEFAULT 0` | Only set when user explicitly chooses *"Hide"* instead of deleting |
| `sort_order` | `INTEGER` | `NOT NULL DEFAULT 0` | Custom display order |
| `created_at` | `DATETIME` | `NOT NULL` | UTC timestamp |

---

### 3.3 `categories`
| Column | Type | Constraints | Notes |
| :--- | :--- | :--- | :--- |
| `id` | `INTEGER` | `PRIMARY KEY AUTOINCREMENT` | |
| `name` | `TEXT` | `NOT NULL` | e.g., `"Food & Dining"`, `"Salary"` |
| `kind` | `TEXT` | `NOT NULL` | `expense` \| `income` |
| `color_hex` | `INTEGER` | `NOT NULL` | |
| `icon_name` | `TEXT` | `NOT NULL` | |
| `is_default` | `BOOLEAN` | `NOT NULL DEFAULT 0` | Seeded starter category |
| `is_archived` | `BOOLEAN` | `NOT NULL DEFAULT 0` | Hidden from new pickers while preserving history |
| `sort_order` | `INTEGER` | `NOT NULL DEFAULT 0` | |

---

### 3.4 `people`
| Column | Type | Constraints | Notes |
| :--- | :--- | :--- | :--- |
| `id` | `INTEGER` | `PRIMARY KEY AUTOINCREMENT` | |
| `name` | `TEXT` | `NOT NULL` | Display name |
| `phone` | `TEXT` | `NULL` | Optional phone number |
| `note` | `TEXT` | `NULL` | Optional note |
| `net_balance` | `INTEGER` | `NOT NULL DEFAULT 0` | `> 0` = **You'll get**; `< 0` = **You owe**; `0` = **Settled** |
| `next_due_date` | `DATETIME` | `NULL` | Earliest unsettled due date (for quick sorting/reminders) |
| `created_at` | `DATETIME` | `NOT NULL` | |

---

### 3.5 `transactions`
Unified ledger table so every financial event is auditable, searchable, and atomically reversible.

| Column | Type | Constraints | Notes |
| :--- | :--- | :--- | :--- |
| `id` | `INTEGER` | `PRIMARY KEY AUTOINCREMENT` | |
| `type` | `TEXT` | `NOT NULL` | `expense` \| `income` \| `transfer` \| `lend` \| `borrow` \| `repay_in` \| `repay_out` \| `adjustment` |
| `amount` | `INTEGER` | `NOT NULL CHECK(amount > 0)` | Always positive minor units |
| `wallet_id` | `INTEGER` | `NULL REFERENCES wallets(id)` | Source/target wallet; `NULL` **only** when `skip_wallet = true` |
| `to_wallet_id` | `INTEGER` | `NULL REFERENCES wallets(id)` | Destination wallet (`transfer` only; `to_wallet_id != wallet_id`) |
| `category_id` | `INTEGER` | `NULL REFERENCES categories(id)` | Required for `expense` and `income` |
| `person_id` | `INTEGER` | `NULL REFERENCES people(id)` | Required for `lend`, `borrow`, `repay_in`, `repay_out` |
| `skip_wallet` | `BOOLEAN` | `NOT NULL DEFAULT 0` | Valid for `lend` / `borrow` pre-existing debts |
| `adjustment_sign` | `INTEGER` | `NULL` | `+1` or `-1` for `adjustment` type only |
| `occurred_at` | `DATETIME` | `NOT NULL` | Transaction date/time |
| `due_date` | `DATETIME` | `NULL` | Optional due date for `lend` / `borrow` |
| `note` | `TEXT` | `NULL` | Free text memo |
| `created_at` | `DATETIME` | `NOT NULL` | |
| `updated_at` | `DATETIME` | `NOT NULL` | |

**Recommended Indexes:**
- `idx_tx_occurred_at` on `transactions(occurred_at DESC)`
- `idx_tx_wallet_id` on `transactions(wallet_id)`
- `idx_tx_to_wallet_id` on `transactions(to_wallet_id)`
- `idx_tx_person_id` on `transactions(person_id)`
- `idx_tx_type_occurred` on `transactions(type, occurred_at DESC)`

---

### 3.6 `tags` & `transaction_tags`
- `tags`: `id`, `name` (`UNIQUE COLLATE NOCASE`), `color_hex`
- `transaction_tags`: composite PK `(transaction_id, tag_id)` with `ON DELETE CASCADE`

---

## 4. Accounting & State Transition Rules

Every create, update, or delete operation runs inside `db.transaction(() async { ... })`.

### 4.1 Effect Table by Transaction Type

| `type` | Meaning | `wallet_id` Balance | `to_wallet_id` Balance | `person.net_balance` | Included in Income/Expense Analytics? |
| :--- | :--- | :---: | :---: | :---: | :--- |
| `expense` | You spent money | `- amount` | — | — | **Yes (Expense)** |
| `income` | You earned money | `+ amount` | — | — | **Yes (Income)** |
| `transfer` | Move money between your wallets | `- amount` | `+ amount` | — | **No** (internal move) |
| `lend` (`skip_wallet=0`) | You gave money to Person (they owe you) | `- amount` | — | `+ amount` | **No** |
| `lend` (`skip_wallet=1`) | Pre-existing debt Person owes you | *(unchanged)* | — | `+ amount` | **No** |
| `borrow` (`skip_wallet=0`) | You took money from Person (you owe them) | `+ amount` | — | `- amount` | **No** |
| `borrow` (`skip_wallet=1`) | Pre-existing debt you owe Person | *(unchanged)* | — | `- amount` | **No** |
| `repay_in` | Person paid you back | `+ amount` | — | `- amount` | **No** |
| `repay_out` | You paid Person back | `- amount` | — | `+ amount` | **No** |
| `adjustment` | Manual wallet correction | `± amount` | — | — | **No** |

### 4.2 Sign Convention Proof (`person.net_balance`)
Suppose you **lend 1,000** (`net_balance` becomes `+1000` → *"You'll get 1,000"*):
1. Person pays back **400** (`repay_in`) → `net_balance = +1000 - 400 = +600` (*"You'll get 600"*).
2. Later you **borrow 1,000** from the same person (`borrow`) → `net_balance = +600 - 1000 = -400` (*"You owe 400"*).
3. You pay back **400** (`repay_out`) → `net_balance = -400 + 400 = 0` (*"Settled"*).

The running net balance is exact, commutative, and unambiguous.

### 4.3 Editing or Deleting a Transaction
1. Fetch the existing `Transaction` row inside the SQLite transaction.
2. **Reverse** its old deltas on `wallets` and `people`.
3. If editing: validate new constraints, update the row, and **apply** the new deltas.
4. If deleting: delete the row (`transaction_tags` cascades automatically).
5. Recompute `people.next_due_date` if `person_id != null`.

### 4.4 Wallet Deletion & Reassignment Rules
When the user taps **Delete Wallet** on `Wallet W`:
- **Case A (`txCount == 0`):** Delete `W` directly.
- **Case B (`txCount > 0`):** Present two choices:
  1. **Hide Wallet:** Set `W.is_hidden = true`. All past transactions and analytics remain intact; `W` is excluded from active wallet pickers until unhidden, while its balance remains part of historical/total balance (or toggleable).
  2. **Delete & Reassign to `Wallet T` (`T.id != W.id`):** Inside one DB transaction:
     - Handle edge case where a `transfer` has `wallet_id = W` and `to_wallet_id = T` (or vice versa): convert/delete self-transfer or warn user; simplest clean rule: self-transfers between `W` and `T` are deleted (with net-zero balance adjustment) or disallowed by reassigning only non-self transfers and removing `W ↔ T` internal transfers before deleting `W`.
     - Update all remaining `transactions` referencing `W` to point to `T`.
     - Recompute `T.current_balance` deterministically from `T.initial_balance + SUM(all ledger deltas for T)`.
     - Delete `W`.

### 4.5 Deterministic Balance Recalculation (Self-Healing)
As a safeguard (used after backup restore, wallet reassignment, or a "Recalculate Balances" diagnostic action in Settings):
- Every wallet's `current_balance` equals `initial_balance` + sum of all signed ledger effects where `skip_wallet = false`.
- Every person's `net_balance` equals the sum of all signed `lend`/`borrow`/`repay_in`/`repay_out` effects.

---

## 5. JSON Backup Schema (`v1`)

Backups export a deterministic UTF-8 JSON file (`expence_track_backup_YYYYMMDD_HHmmss.json`):

```json
{
  "schemaVersion": 1,
  "appVersion": "1.0.0",
  "exportedAt": "2026-11-30T05:30:00Z",
  "settings": {
    "currencyCode": "BDT",
    "currencySymbol": "৳",
    "decimalDigits": 2,
    "themeMode": "system"
  },
  "wallets": [],
  "categories": [],
  "people": [],
  "tags": [],
  "transactions": [],
  "transactionTags": []
}
```

**Restore Rules:**
1. Validate `schemaVersion` and required arrays before touching local DB.
2. Parse and show a preview sheet (`X wallets, Y people, Z transactions`).
3. On confirmation, execute `DELETE` + `INSERT` inside a single SQLite transaction, preserving IDs, and run deterministic balance verification.
