---
name: "Orbital Scrapyard"
description: "High-contrast 2D top-down arcade space chase design system with a locked 4-color palette, chamfered sci-fi geometry, and zero-clutter mobile HUD."
---

## Overview

**Orbital Scrapyard** is a crisp, urgent, tactile 2D top-down arcade space runner UI system designed for Android mobile portrait (`360x800` logical viewport). Generous Deep Space Navy breathing room ensures fast-moving hazards, laser gates, and collectible shards read instantaneously at a glance.

- **Style:** High-Contrast / Bold Indie Sci-Fi Arcade
- **Anti-Slop Rules:**
  - NO nested boxes or cards-inside-cards (no web dashboard layouts).
  - NO muddy rainbow gradients or generic glowing HTML "cyberslop" boxes.
  - NO rounded pill-shaped status tags with heavy colored borders.
  - NO raw emojis anywhere in the UI; use crisp sci-fi vector SVG icons only.
  - Strictly ZERO ads or banners on the Active Gameplay HUD screen.

## Colors

Strictly locked 4-color palette plus Crisp Starlight (`#F8FAFC`) for high-contrast readability and derived neutral/surface steps for dividers and translucent overlays.

- **Deep Space Navy (`#0B1021`):** Background canvas, 3-lane highway backdrop, full-screen menu base, and non-clickable bottom ad dock base.
- **Electric Cyan (`#22D3EE`):** Player & Safety (Phase A) — player spaceship, thruster trails, Gravity Shield aura, Overdrive Warp bar, Cyan Phase-Shift laser gates, and secondary button outlines.
- **Warm Amber Gold (`#F59E0B`):** Rewards & Primary Action (Phase B) — collectible energy shards, Amber Phase-Shift laser gates, "NEW BEST" accent, and primary CTA buttons (`PLAY`, `RETRY`).
- **Signal Crimson (`#EF4444`):** Danger & Urgency — asteroids, broken satellites, mismatched gate warnings, giant chasing alien eyes, "CAUGHT!" heading, and bottom-edge proximity danger pulse.
- **Crisp Starlight (`#F8FAFC`):** High-contrast text for score numbers, main titles, and secondary button labels.

```yaml
colors:
  deep-space-navy: "#0B1021"
  electric-cyan: "#22D3EE"
  warm-amber-gold: "#F59E0B"
  signal-crimson: "#EF4444"
  crisp-starlight: "#F8FAFC"
  surface: "#0B1021"
  surface-container: "#161B2C"
  on-surface: "#F8FAFC"
  on-surface-muted: "#A6AAC1"
  outline: "#2B3042"
  primary: "#F59E0B"
  on-primary: "#0B1021"
  secondary: "#22D3EE"
  on-secondary: "#0B1021"
  danger: "#EF4444"
  on-danger: "#0B1021"
```

## Typography

One clean geometric sci-fi sans-serif font (**Albert Sans**) with strictly two weights: **Bold (700)** for hero numbers, titles, and primary actions; **Regular (400)** for body copy and uppercase micro-labels. All numeric scores and counters use `tabular-nums`.

Icons: Inline SVG

```yaml
typography:
  display-lg:
    fontFamily: "Albert Sans"
    fontSize: 40px
    fontWeight: 700
    lineHeight: 44px
    letterSpacing: -0.5px
  display-lg-mobile:
    fontFamily: "Albert Sans"
    fontSize: 32px
    fontWeight: 700
    lineHeight: 36px
    letterSpacing: -0.25px
  headline-md:
    fontFamily: "Albert Sans"
    fontSize: 24px
    fontWeight: 700
    lineHeight: 28px
    letterSpacing: 0px
  label-lg:
    fontFamily: "Albert Sans"
    fontSize: 16px
    fontWeight: 700
    lineHeight: 20px
    letterSpacing: 1.2px
  body-md:
    fontFamily: "Albert Sans"
    fontSize: 16px
    fontWeight: 400
    lineHeight: 24px
    letterSpacing: 0px
  label-sm:
    fontFamily: "Albert Sans"
    fontSize: 12px
    fontWeight: 400
    lineHeight: 16px
    letterSpacing: 1.5px
```

## Layout & Spacing

- **Target Surface:** Android mobile portrait (`360x800` logical viewport, responsive across budget and tall phones).
- **Spacing System:** Strict 8-point spacing grid (`8px`, `16px`, `24px`, `32px`). Minimum `16px` horizontal screen padding.
- **Three-Lane Highway Geometry:** Full vertical screen divided into three equal `120px` lanes (centers at `60px`, `180px`, `300px`) with subtle vertical rail markers.
- **One Primary Action Per Screen:** Keep every menu focused on a single obvious CTA button positioned comfortably in the lower-middle thumb zone—well above the padded ad dock.
- **Offline & Safe-Area Compliance:** Wrap top HUD and bottom ad dock inside safe-area insets. On offline state, the reserved 60px ad dock shows clean empty navy space or a quiet `12px` `"OFFLINE MODE READY"` caption with zero layout shifting, separated from all buttons by a subtle 1px line and at least `24px` of empty, non-clickable space.

```yaml
spacing:
  gutter-xs: 8px
  gutter-sm: 16px
  gutter-md: 24px
  gutter-lg: 32px
  page-margin: 16px
  dock-buffer: 24px
```

## Elevation & Depth

Flat high-contrast layering without drop-shadow muddiness or glassmorphic blur cards. Depth is communicated through parallax starfield layers, crisp 1px rail/divider lines (`outline`), translucent dark navy scrims (`#0B1021` at 90% opacity for Game Over), and targeted emissive vector glow on active gameplay entities (thruster trails, laser gates, alien eyes).

## Shapes

Sharp, mechanical, beveled sci-fi geometry. Primary and secondary action buttons use 45-degree chamfered corners (`clip-path: polygon(...)`) with a minimum `52px` tap height rather than generic rounded pills. Icon buttons are frameless `44x44px` tap targets.

```yaml
rounded:
  none: 0px
  sm: 2px
  DEFAULT: 4px
  full: 9999px
```

## Motion & Micro-interaction

Snappy, arcade-responsive feedback. Button presses depress immediately (`80ms`), lane banking tilts smoothly (`120ms`), and overlays enter cleanly without sluggish easing.

```yaml
motion:
  state-change:
    duration: 80ms
    delay: 0ms
    timingFunction: ease-out
  surface-enter:
    duration: 200ms
    delay: 0ms
    timingFunction: cubic-bezier(0.2, 0, 0, 1)
  surface-exit:
    duration: 120ms
    delay: 0ms
    timingFunction: cubic-bezier(0.3, 0, 1, 1)
```

## Voice & Content Strategy

- **Tone:** Urgent, concise, arcade-direct. Zero filler copy or marketing fluff.
- **Capitalisation:** All-caps for primary/secondary button labels (`PLAY`, `RETRY`, `MENU`), micro-labels (`SCORE`, `SHARDS`, `BEST`, `NEW BEST`, `OFFLINE MODE READY`), and major game states (`SPACE ESCAPE`, `CAUGHT!`).
- **Numbers:** Tabular numerals (`tabular-nums`) with comma thousands separators (`12,480`, `8,450`).

## Components

Component implementations live as individual HTML sticker sheet files in
`components/`. Each file contains the canonical, styled HTML components with
`<!-- COMPONENT: name -->` comment markers. Read each file before use.

- **Banner** → `@components/banner.html` — `banner-info`, `banner-with-action`, `banner-dismissible`
- **Button** → `@components/button.html` — `button-primary`, `button-icon`, `button-with-icon`
- **Typography** → `@components/typography.html` — `typography-display`, `typography-body`, `typography-label`
