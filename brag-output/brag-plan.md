# Spendar Launch Video Plan (Reference-Matched + 100% Actual UI)

## Visual Reference Alignment
Matched directly to the kinetic structure and beat pacing of `video ref/77b79f04eb85ccbe026d894d8f45410b.mp4` (`1920x1080`), re-themed authentically in **Spendar's** brand palette (crisp White `#ffffff`, Warm Cream `#faf9f5`, Matte Obsidian `#111111`, and Brand Gradient Grid `#1d6b5d` -> `#cc785c` -> `#e25a41`), using **100% actual rendered Flutter UI captures** (`1170×2532` screenshots directly from `build/web` with synthetic fictional placeholder data).

## Captured Real UI Screens (`brag-output/composition/assets/screens/`)
- `01_home_light.png` — Home overview (`8-day clarity streak`, `Net Position ৳81,735.00`, `You'll Get ৳3,400`, `You Owe ৳700`, `Wi-Fi Bill Pay`, `1-Tap Quick Log`, detached floating dock + `+` FAB)
- `02_transactions_light.png` — Transactions history (`Date Range`, `Type: All`, `Wallet: All`, `In ৳64,000 / Out ৳15,265`, Lucide category icons)
- `03_people_light.png` — People Udhar ledger (`Maya ৳2,500`, `Nadia ৳900`, `Tariq -৳700`)
- `04_wallets_light.png` — Wallets screen (`Hand Cash`, `City Bank`, `Pocket Pay`)
- `05_budgets_light.png` — Monthly Budgets (`৳390.16 safe to spend / day`, Food `60%`, Groceries `44%`, Transport `41%`, Bills `82%`)
- `06_goals_light.png` — Savings Goals (`Emergency Fund 76%`, `New Laptop 50%`)
- `08_quickadd_open.png`, `08_quickadd_1.png`, `08_quickadd_15.png`, `08b_quickadd_150.png` — Real live interactive Quick Add sheet keypad entry (`0 -> ৳1 -> ৳15 -> ৳150`)
- `08c_home_saved.png` — Live Home screen immediately after tapping `Save` showing real toast `"Logged ৳ 150.00 in seconds"`
- `09_analytics_light.png` — Analytics screen (`Net Savings +৳42,095.00`, `Savings rate 77%`, `Activity Heatmap`, `Cashflow`)
- `10_home_glass_dark.png`, `11_budgets_glass_dark.png`, `12_people_glass_dark.png`, `13_wallets_glass_dark.png` — Real **Liquid Glass (Dark)** theme screens

## 24.0s Kinetic Storyboard (30fps, 1920×1080)

| Window | Visual Canvas | Kinetic Action & Camera Choreography | Audio / Beat Sync |
|---|---|---|---|
| **0.0s – 2.2s** | White -> Gradient Grid | Kinetic beat hits: `"Ready"` (frame 0 visible) -> `"to track"` -> Gradient grid `"effortlessly?"` | `vol-11` opens + `impactSoft_medium_001` at `1.60s` |
| **2.2s – 4.5s** | Crisp White | `"Your [Spendar Logo]"` + vertical slot reel cycling `Budgets / Goals / Udhar / Money` | `card-slide-1` & `click` reel ticks |
| **4.5s – 8.0s** | Brand Gradient Grid | `"Track [3 Fanned Real UI Cards: Home, Budgets, People] what matters"` gliding in 3D perspective | `impactSoft_medium_004` on fan spread |
| **8.0s – 13.8s** | White -> Warm Cream 3D | Giant `"Log"` zoom whip into 3D phone zoomed (`scale 1.24`) on real `QuickAdd` keypad tapping `1 → 5 → 0` -> real saved toast (`08c_home_saved.png`) | Digit clicks at `10.0s`, `10.5s`, `11.0s`; `bong_001` on Save |
| **13.8s – 17.6s** | White -> Warm Cream 3D | `"৳ 390.16 / day"` animated upward SVG clarity curve -> 3D showcase of real Budgets, Savings Goals & Analytics | `impactSoft_medium_002` at `15.1s` |
| **17.6s – 21.0s** | Matte Dark `#111111` | `"Backed by real clarity"` centered while 4 angled real **Liquid Glass Dark** UI screens (`Home`, `Budgets`, `People`, `Wallets`) frame the 4 corners | `17.91s` strong beat hit (`switch_007`) |
| **21.0s – 24.0s** | Gradient Whip -> White | `"Get Started →"` gradient transition -> `"Track every taka, privately."` + glowing gradient CTA pill `"Try Spendar"` + animated cursor click | `impactBell_heavy_000` at `22.65s`, `click_003` at cursor click |
