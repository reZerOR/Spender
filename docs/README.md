# Personal Expense, Wallet & People Ledger App — Documentation

> **Platform:** Android (Flutter, Material 3)  
> **Mode:** 100% Offline-First, No Login / No Account Required  
> **Architecture:** Feature-First Clean Architecture + Riverpod + Drift (SQLite) + GoRouter

---

## 1. Vision & Core Idea

A fast, private, offline Android app for tracking all personal money movement in one unified ledger:

1. **Expenses & Income** — Daily spending and earnings organized by custom categories and tags.
2. **Custom Wallets** — Track money across *Hand Cash*, *Bank Accounts*, *Mobile Wallets*, *Cards*, or any custom wallet the user creates, including transfers between wallets.
3. **Money With People (Receivables & Payables)** — Track money **you will get from someone** (lent / receivable) and money **someone will get from you** (borrowed / payable), directly connected to your wallets with support for partial repayments, due dates, and pre-existing debts.

No sign-up, no cloud dependency, no ads — all data lives on the user's phone with optional PIN/Biometric lock and manual JSON/CSV backup & export.

---

## 2. Agreed Product & Technical Decisions

| Area | Decision |
| :--- | :--- |
| **Target Platform** | Android only (phone-first Material 3 UI, APK / Play Store target) |
| **Authentication** | **No login** — opens directly into the app; optional local PIN / Biometric app lock |
| **Currency Model** | Single primary currency chosen in Settings (e.g., BDT `৳`, USD `$`, EUR `€`), stored in integer minor units |
| **Wallets** | Starter presets + unlimited custom wallets; transfers supported; negative balance allowed with warning; always active for adding income/transfers; manual delete with history offers *Hide* or *Reassign & Delete* |
| **People Ledger** | Running net balance per person (`You'll get` vs `You owe` vs `Settled`), partial repayments, optional due dates |
| **Wallet ↔ People Link** | Wallet-linked by default (lending deducts wallet, borrowing adds to wallet, repayments reverse), plus a **"Skip wallet (pre-existing debt)"** toggle |
| **v1 Expense/Income Scope** | Custom categories, search & filters, notes & tags, monthly analytics charts (category breakdown + income vs expense cashflow) |
| **Backup & Export** | Local JSON backup & restore + CSV transaction export |
| **Flutter Stack** | Feature-first Clean Architecture, `flutter_riverpod`, `drift` (SQLite), `go_router`, `fl_chart`, `local_auth` |
| **Visual Design System** | Claude design system ([DESIGN.md](../DESIGN.md) via `getdesign.md`) — warm cream canvas `#faf9f5`, terracotta `#cc785c`, dark surface `#181715` |

---

## 3. Documentation Index

| Document | Purpose |
| :--- | :--- |
| [DESIGN.md](../DESIGN.md) | Visual design tokens (Claude warm editorial palette, typography, radii, spacing, components) |
| [01-product-requirements.md](./01-product-requirements.md) | Full PRD: user stories, functional & non-functional requirements, edge cases, and Phase 2 scope |
| [02-data-model-and-ledger-rules.md](./02-data-model-and-ledger-rules.md) | Drift/SQLite database schema, accounting math, atomic state transitions, and backup JSON format |
| [03-architecture-and-tech-stack.md](./03-architecture-and-tech-stack.md) | Flutter folder structure, Riverpod & Drift patterns, routing, security lock, and testing plan |
| [04-ui-ux-and-screens.md](./04-ui-ux-and-screens.md) | Navigation map, screen specifications, wireframes, Quick Add flow, and Material 3 design system |
| [05-implementation-roadmap.md](./05-implementation-roadmap.md) | Phased engineering milestones from project bootstrap to release APK |
| [06-v2-engagement-design.md](./06-v2-engagement-design.md) | Version 2 Engagement Design (6-lever behavioral system & separate v1/v2 build flavors) |
