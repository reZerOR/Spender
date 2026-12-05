# 04 — UI/UX & Screen Specifications

## 1. Visual Design System (`DESIGN.md` — Claude Warm Editorial + Material 3)

> **Single Source of Truth:** All colors, typography, spacing, radii, and surface tokens follow [DESIGN.md](../DESIGN.md) (`claude` template from `getdesign.md`).

- **Tone:** Warm, calm, editorial personal ledger built on Claude's tinted cream canvas and warm terracotta primary accent, with crisp dark-charcoal surfaces in Dark Mode.
- **Core Surface & Brand Tokens (`DESIGN.md`):**
  - **Primary Accent / CTA:** Terracotta `#cc785c` (active `#a9583e`, disabled `#e6dfd8`)
  - **Light Theme Surfaces:** Canvas `#faf9f5`, Soft Surface `#f5f0e8`, Card `#efe9de`, Strong Cream `#e8e0d2`, Hairline `#e6dfd8`
  - **Light Theme Text:** Ink `#141413`, Body `#3d3d3a`, Muted `#6c6a64`
  - **Dark Theme Surfaces:** Surface Dark `#181715`, Elevated `#252320`, Soft `#1f1e1b`, On-Dark `#faf9f5`, Muted `#a09d96`
- **Semantic Financial Colors (from `DESIGN.md`):**
  - **Income / "You'll get" (Receivable):** `#5db872` (`success`)
  - **Expense / "You owe" (Payable):** `#c64545` (`error`)
  - **Transfer / Neutral:** `#5db8a6` (`accent-teal`) or muted ink `#6c6a64`
  - **Overdue / Negative Wallet Warning:** `#d4a017` (`warning`) / `#e8a55a` (`accent-amber`)
- **Typography & Shapes:**
  - Editorial display headings (`Copernicus` / `Tiempos Headline` / serif fallback) paired with clean humanist sans (`Inter` / `StyreneB` fallback) for body & UI controls, plus `JetBrains Mono` / tabular numerals (`FontFeature.tabularFigures()`) on all currency amounts so columns and totals align cleanly.
  - Radii: `md: 8px` for buttons/inputs, `lg: 12px` / `xl: 16px` for cards & sheets, `pill` for filter chips.

---

## 2. Primary Navigation Shell

4 bottom tabs + 1 prominent center **`+` Quick Add** button:

```text
+-------------------------------------------------------+
|  [Screen Content]                                     |
|                                                       |
+-------------------------------------------------------+
|  Home   |  Txns  |  ( + )  |  People  |   Wallets     |
+-------------------------------------------------------+
```

---

## 3. Screen-by-Screen Specifications

### 3.1 First-Run Onboarding (1 Screen, Zero Login)
- **Step 1:** Choose Currency (searchable list with common presets: `BDT ৳`, `USD $`, `INR ₹`, `EUR €`, `GBP £`, etc.).
- **Step 2 (same screen or 2nd card):** Quick-start Wallets — toggle/set opening balance for *Hand Cash* and *Bank Account*, or add another wallet right away.
- **CTA:** *"Start Tracking"* → lands on **Home**.

---

### 3.2 Tab 1: Home Dashboard
Top App Bar: App title + quick icons for **Analytics** (bar chart) and **Settings** (gear).

```text
+-------------------------------------------------------+
|  My Money                          [Chart] [Settings] |
+-------------------------------------------------------+
|  NET POSITION                         ৳ 42,500.00     |
|  Total in Wallets: ৳ 38,000.00                        |
|  +------------------+   +------------------+          |
|  | You'll Get       |   | You Owe          |          |
|  | ৳ 7,500.00       |   | ৳ 3,000.00       |          |
|  +------------------+   +------------------+          |
+-------------------------------------------------------+
|  This Month (Nov)                                     |
|  Income: ৳ 50,000   |  Expense: ৳ 22,400              |
+-------------------------------------------------------+
|  Wallets                                  [See all]   |
|  [Hand Cash: ৳4,200] [DBBL Bank: ৳28,800] [bKash...]  |
+-------------------------------------------------------+
|  Due Soon / Overdue (if any)                          |
|  ! Rahim — You'll get ৳2,500 (Overdue 2 days)         |
+-------------------------------------------------------+
|  Recent Activity                          [See all]   |
|  - Groceries (Hand Cash)              - ৳ 850.00      |
|  - Lent to Karim (bKash)             -> ৳ 1,500.00    |
|  - Salary (DBBL Bank)                 + ৳ 50,000.00   |
+-------------------------------------------------------+
```

---

### 3.3 Quick Add Modal Bottom Sheet (`+` FAB)
4-segment mode selector at the top: **`Expense` | `Income` | `Transfer` | `People`**

- **Large Amount Keypad / Input** focused immediately on open.
- **Expense / Income Mode:**
  - Wallet chip selector (shows current balance under each wallet)
  - Category grid/chip selector (with `+ New Category` shortcut)
  - Date & Time chip (`Today`, `Yesterday`, or Date Picker)
  - Note input + Tag chips
- **Transfer Mode:**
  - `From Wallet` → `To Wallet` (swap button between them)
  - Date & Note
- **People Mode (Lend / Borrow / Repay):**
  - Action toggle: `I Gave (They owe me)` | `I Took (I owe them)` | `They Paid Back` | `I Paid Back`
  - Person picker (searchable + `+ New Person` inline)
  - Wallet picker *(disabled with explanation when `"Pre-existing debt (skip wallet)"` toggle is ON — available on Gave/Took)*
  - Optional Due Date chip + Note
- **Overdraft Hint:** If an Expense / Transfer / Lend / Repay Out makes the selected wallet negative, show a subtle amber inline note (`"Hand Cash will become -৳200"`), still allowing save.

---

### 3.4 Tab 2: Transactions
- Search bar (matches note, category name, person name, or `#tag`).
- Horizontal filter chips: **Date Range** (`This Month`, `Last 30 Days`, `Custom`), **Type**, **Wallet**, **Category**, **Person**.
- Summary strip for active filter (`Count • In • Out`).
- Grouped daily list (`Today`, `Yesterday`, `28 Nov 2026`) with daily net badge.
- Tap any row → **Transaction Detail / Edit Sheet** (Edit or Delete with confirmation).

---

### 3.5 Tab 3: People (Money To Get & Money To Give)
- Top summary banner: **You'll Get** total vs **You Owe** total.
- Filter tabs: `All` | `You'll Get` | `You Owe` | `Settled`.
- Sort options: `Highest Amount`, `Due Date`, `Recently Active`, `Name`.
- Person list card shows: Avatar initial, Name, Due/Overdue pill (if set), and net balance (`You'll get ৳2,500` in green or `You owe ৳1,000` in red).
- **`+ Add Person`** button (manual entry or optional *"Import from Contacts"*).

#### Person Detail Screen (`/people/:id`)
- Header card: Net balance (`You'll get ৳2,500` or `You owe ৳1,000` or `Settled`).
- Quick Action Row:
  - **`Settle / Repay`** (auto-prefills exact remaining balance & correct direction; user can edit amount for partial repayment!)
  - **`Give More (Lend)`**
  - **`Take More (Borrow)`**
- Chronological ledger for that person showing every entry, whether a wallet was used (`via DBBL Bank`) or skipped (`Pre-existing debt`), running balance after each entry, and due date.

---

### 3.6 Tab 4: Wallets
- Header showing **Total Liquid Balance** across active wallets.
- Cards/list for every wallet (e.g., *Hand Cash*, *Bank*, *Mobile Wallet*, custom wallets):
  - Icon, custom color accent, wallet type badge, current balance (with amber badge if negative).
  - Quick actions: **`+ Income`**, **`Transfer`**, **`Edit`**.
- **`+ Add Wallet`** button.

#### Wallet Detail Screen (`/wallets/:id`)
- Current balance, opening balance, monthly In/Out for this wallet.
- Filtered transaction history for this wallet.
- Overflow menu: **Edit Wallet**, **Adjust Balance**, **Delete Wallet** (shows *"Hide from active list"* vs *"Delete & move transactions to another wallet"* if history exists).

---

### 3.7 Analytics (`/analytics`)
- Period switcher: `Month` (`< Nov 2026 >`), `Year`, `Custom`.
- KPI Row: `Income`, `Expense`, `Net Savings`, `Savings Rate %`.
- **Expense by Category** Donut Chart (`fl_chart`) + ranked category progress bars (tapping a category drills into its transactions).
- **Income vs Expense Cashflow** Bar Chart (daily bars for month view, monthly bars for year view).
- **Income by Category** breakdown toggle.

---

### 3.8 Settings (`/settings`)
- **Primary Currency** (code, symbol, decimals)
- **Categories Manager** (Expense & Income custom categories)
- **Tags Manager**
- **Hidden Wallets** (view & unhide any wallet previously hidden)
- **Backup & Export:**
  - *Export JSON Backup*
  - *Restore from JSON Backup* (with preview)
  - *Export Transactions to CSV*
- **Security:** *App Lock (PIN / Fingerprint)* toggle & change PIN
- **Appearance:** *System / Light / Dark*
- **Diagnostics:** *Recalculate All Balances*
