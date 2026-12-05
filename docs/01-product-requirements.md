# 01 — Product Requirements Document (PRD)

## 1. Product Summary

An Android-only, offline-first personal finance app built with Flutter that combines:
- **Expense & Income Tracking**
- **Multi-Wallet Balance Management** (Hand Cash, Bank, Mobile Banking, Cards, Custom Wallets)
- **Personal Debt & Lending Ledger** (Money you will get from others + Money others will get from you)

Because there is **no login**, the user starts using the app immediately after selecting their preferred currency and optional starter wallets.

---

## 2. Core Financial Concepts & Definitions

| Term | Meaning | Formula / Effect |
| :--- | :--- | :--- |
| **Liquid Balance (Total Wallets)** | Total money currently across all visible/active wallets | `SUM(wallet.currentBalance)` |
| **You'll Get (Receivable)** | Total net money owed *to you* by all people | `SUM(max(0, person.netBalance))` |
| **You Owe (Payable)** | Total net money *you owe* to all people | `SUM(abs(min(0, person.netBalance)))` |
| **Net Worth / Net Position** | True financial position including debts | `Liquid Balance + You'll Get - You Owe` |

> **Note:** Transfers between your own wallets and lending/borrowing transactions are **not** counted as Income or Expense in monthly cashflow reports—they move assets/liabilities rather than creating profit or spending.

---

## 3. Functional Requirements

### 3.1 Onboarding & Settings (No Login)
- **FR-01 Zero-Auth Start:** App launches straight into a lightweight 1-step setup on first run (pick Primary Currency + confirm or customize starter wallets: *Hand Cash*, *Bank Account*), then directly to Home.
- **FR-02 Primary Currency:** User selects currency code/symbol (e.g., `BDT ৳`, `USD $`, `INR ₹`, `EUR €`, `GBP £`, etc.) and formatting options in Settings.
- **FR-03 App Lock (Optional):** User can toggle local PIN (4–6 digits) and/or Android Biometric authentication (`local_auth`) to lock the app on launch or resume.
- **FR-04 Theme:** System default, Light Mode, and Dark Mode.

### 3.2 Wallets Management
- **FR-05 Custom Wallets:** User can create unlimited wallets with:
  - Name (e.g., *"Hand Cash"*, *"DBBL Bank"*, *"bKash"*, *"Emergency Jar"*)
  - Type (`cash`, `bank`, `mobile_wallet`, `card`, `savings`, `other`)
  - Initial / Opening Balance (defaults to `0`, can be positive or negative)
  - Icon & Accent Color
  - Optional note
- **FR-06 Always Active:** Wallets never auto-archive (even when balance reaches `0` or goes negative). Any active wallet can always receive income, transfers, or repayments.
- **FR-07 Negative Balance Handling:** Spending or transferring more than a wallet's current balance is **allowed** (useful for credit cards or delayed income logging), accompanied by a clear visual warning badge (`Overdrawn / Negative`).
- **FR-08 Wallet Transfers:** User can transfer money from `Wallet A` to `Wallet B` (e.g., ATM withdrawal from *Bank* to *Hand Cash*) with optional fee support.
- **FR-09 Manual Wallet Deletion Rules:**
  - If a wallet has **zero transactions**, it can be deleted immediately after confirmation.
  - If a wallet **has transaction history**, the user is offered two safe options:
    1. **Hide from active list** — Keeps historical reports and ledger accurate; hidden wallets can be restored anytime from Settings/Hidden Wallets.
    2. **Delete & Reassign** — Moves all linked transactions to another chosen wallet, recalculates balances atomically, and deletes the wallet.
- **FR-10 Balance Adjustment:** User can edit a wallet's opening balance or record a quick *Balance Adjustment* transaction if real-world cash differs slightly.

### 3.3 Expense & Income Tracking
- **FR-11 Quick Expense & Income:** Record an entry with:
  - Type: `Expense` or `Income`
  - Amount (must be `> 0`)
  - Wallet (required)
  - Category (required)
  - Date & Time (defaults to now, editable for past/future dates)
  - Note (optional free text)
  - Tags (optional multi-tag labels, e.g., `#office`, `#trip`, `#family`)
- **FR-12 Custom Categories:**
  - Preloaded starter categories for **Expense** (Food & Dining, Groceries, Transport, Bills & Utilities, Rent, Shopping, Health, Entertainment, Education, Gift, Other) and **Income** (Salary, Business, Freelance, Bonus, Profit/Interest, Gift, Other).
  - User can add, edit, reorder, or delete custom categories (with icon & color picker). Deleting a category with history requires picking a fallback category or archiving the category.
- **FR-13 Search & Filters:** Filter transactions by keyword (note/person/tag), date range (Today, This Week, This Month, Custom), type (Expense, Income, Transfer, Lend/Borrow), wallet, category, or person.
- **FR-14 Edit & Delete Transactions:** Editing or deleting any transaction atomically reverses its old effect and applies the new effect to the affected wallet(s) and/or person ledger.

### 3.4 People Ledger (Money To Get & Money To Give)
- **FR-15 People Directory:** User can add people manually (Name, optional Phone Number, optional Note) or optionally pick a contact name/number from phone contacts (with user permission, never required).
- **FR-16 Running Net Balance per Person:**
  - Positive balance (`+`) → **"You'll get ৳X"** (green indicator)
  - Negative balance (`-`) → **"You owe ৳X"** (red/orange indicator)
  - Zero balance (`0`) → **"Settled"** (neutral muted indicator)
- **FR-17 Four Person Transaction Actions:**
  1. **I Gave / Lent Money (`lend`):** Increases what they owe you (`+`). Deducts from chosen Wallet *(unless "Pre-existing / Skip Wallet" is toggled on)*.
  2. **I Took / Borrowed Money (`borrow`):** Increases what you owe them (`-`). Adds to chosen Wallet *(unless "Pre-existing / Skip Wallet" is toggled on)*.
  3. **They Paid Me Back (`repay_in`):** Decreases what they owe you (`-`). Adds to chosen Wallet.
  4. **I Paid Them Back (`repay_out`):** Decreases what you owe them (`+`). Deducts from chosen Wallet.
- **FR-18 Pre-existing / Opening Debt Toggle:** When recording `lend` or `borrow`, user can toggle **"Don't affect wallet balance (pre-existing debt)"** so existing debts from before installing the app don't distort current Bank/Hand Cash balances.
- **FR-19 Partial Repayments & Settle Up:**
  - Supports partial payments of any amount (e.g., lent `1,000`, received `400`, remaining `600`).
  - One-tap **"Settle Full Balance"** pre-fills the exact remaining net amount and direction.
- **FR-20 Due Dates & Local Reminders:**
  - Optional due date on any `lend` or `borrow` entry (or person target).
  - Person card shows **"Due in X days"** or **"Overdue by X days"**.
  - Optional local Android notification on the due date morning (if notification permission granted).

### 3.5 Analytics & Reporting
- **FR-21 Monthly & Custom Period Overview:**
  - Total Income, Total Expense, Net Savings (`Income - Expense`) for the selected period.
  - Category Breakdown (Donut/Pie chart + ranked list with percentages) for Expenses and Income.
  - Cashflow Trend (Bar chart comparing Income vs Expense across days or months).
  - Wallet & People snapshot.

### 3.6 Backup, Restore & Export
- **FR-22 JSON Backup & Restore:**
  - Export full database snapshot (`wallets`, `categories`, `people`, `transactions`, `tags`, `settings`) to a portable `.json` file via Android Storage Access Framework / Share sheet.
  - Restore from `.json` backup with schema version check and preview summary before overwriting local data.
- **FR-23 CSV Export:**
  - Export filtered or full transactions (including People ledger entries) to `.csv` for opening in Excel / Google Sheets.

---

## 4. Non-Functional Requirements

- **NFR-01 100% Offline:** Zero required internet permissions for core usage. All reads/writes execute locally on SQLite.
- **NFR-02 Data Integrity:** All multi-record changes (e.g., transaction + wallet balance update + person balance update) must run inside a single ACID SQLite transaction.
- **NFR-03 Precision:** All monetary values stored as **integer minor units** (e.g., `100` = `1.00`, `5050` = `50.50`) to eliminate floating-point rounding bugs.
- **NFR-04 Performance:** Cold start `< 1.5s`; Quick Add transaction save `< 100ms`; smooth 60fps scrolling on lists of 10,000+ transactions.
- **NFR-05 Android Compatibility:** Target Android API 34/35, minSdk 24 (Android 7.0+).

---

## 5. Out of Scope for v1 (Planned for Phase 2)

- Monthly category budgets & overspend alerts
- Recurring transactions / auto-scheduled salary & rent
- Receipt image attachments (local camera/gallery storage)
- Home screen Android widget for 1-tap Expense entry
- Optional PIN-encrypted backup files (`.enc`)
