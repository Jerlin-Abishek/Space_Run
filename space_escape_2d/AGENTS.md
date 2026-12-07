# Space Escape 2D — Project Rules (Orbital Scrapyard)

- **Stack & Viewport:** Flutter + Flame 1.38.2 endless runner locked to a `360x800` virtual canvas (`CameraComponent.withFixedResolution`) with 3 discrete lanes at `x = 60.0`, `180.0`, and `300.0`.
- **Pure-Dart Simulation & Fair Math:** Keep wave-spawning, phase-shift state, alien proximity tension (`chaseDistance`), and lane-collision math in pure Dart (`lib/simulation/`) with unit tests in `test/`. Never block all 3 lanes with solid obstacles on the same wave, and scale safe vertical wave gaps dynamically with scroll speed and lane-switch distance (1-lane vs 2-lane).
- **Zero-Allocation Frame Loop & Pooling:** Never allocate `Vector2`, `Paint`, `Rect`, or `Path` objects inside `update(dt)` or `render(canvas)`. Pre-allocate fields and recycle obstacles, shards, power-ups, and VFX particles using pre-sized pools.
- **Orbital Scrapyard Design System (Anti-Slop):**
  - Strictly enforce the 4-color gameplay palette (`#0B1021` Deep Space Navy, `#22D3EE` Electric Cyan, `#F59E0B` Warm Amber Gold, `#EF4444` Signal Crimson) + `#F8FAFC` Crisp Starlight text and `#161B2C` / `#2B3042` surface/outline tokens.
  - Use a single geometric sans-serif typography scale in Regular (400) and Bold (700) weights with `tabularFigures`, strict 8-point spacing grid (`8, 16, 24, 32`), 45-degree chamfered buttons, zero nested boxes/cards, zero pill badges, and zero raw emojis.
- **Policy-Safe Offline-First AdMob:** Keep zero ads on the active gameplay HUD. Place Anchored Adaptive Banners strictly inside a `SafeArea` fixed-height dock (`60dp`) separated by at least `24dp` non-clickable buffer and a `1px` divider on Main Menu and Game Over overlays only. Fail silently when offline (`OFFLINE MODE READY`) and use official AdMob test IDs in non-release builds.

