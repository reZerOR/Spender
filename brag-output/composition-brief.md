# Spendar Composition Brief (Reference-Matched Real UI)

- **Format:** `1920x1080`, `30fps`, `24.0s` (`720` frames)
- **Visual Direction:** Alternates Crisp White (`#ffffff`), Spendar Gradient Grid (`#1d6b5d` teal -> `#cc785c` terracotta -> `#e25a41` coral + architectural square-node grid), Warm Cream (`#faf9f5`), and Matte Obsidian (`#111111`) matching the kinetic rhythm of `video ref/77b79f04eb85ccbe026d894d8f45410b.mp4`.
- **UI Authenticity:** 100% genuine Flutter Web renders (`1170x2532` captures from `build/web`) mounted inside 3D CSS `perspective(1900px)` phone frames and floating cards (`assets/screens/*.png`), zero fake HTML screen clones.
- **Audio:**
  - Music: `assets/music/happy-beats-business-moves-vol-11-by-ende-dot-app.mp3` (`data-start="0"`, `data-duration="24.0"`, `data-volume="0.34"`, `data-fade-in="0.25"`, `data-fade-out="1.2"`)
  - Beat SFX (`assets/sfx/*.ogg`): synced to word drops (`1.60s`), slot reel ticks (`2.8s`, `3.3s`), 3-card fan (`4.6s`), keypad digit taps (`10.0s`, `10.5s`, `11.0s`), Save toast (`11.8s`), Budgets/Goals zoom (`15.1s`), Dark Glass 4-corner impact (`17.91s`), Outro bell & cursor click (`22.65s`, `23.15s`).
- **Accessibility & Check Gates:** Every visible text block >= `28px` and >= `4.5:1` WCAG AA contrast; all GSAP animations stay strictly on non-`.clip` targets; zero unresolved font families (`Inter`, `Georgia`, `JetBrains Mono`).
