# Space Run (`Space Escape 2D`)

A fast, 60 FPS 3-lane 3D-styled orbital space endless runner built with **Flutter** and **Flame 1.38.2**, designed for smooth offline play on Android phones and desktop browsers.

## Highlights

- **3D Orbital Visuals & Zero-Lag Loop:** Pre-rendered 2x-supersampled 3D PBR sprites (Hero Starfighter in Cyan & Amber phases, single-lane trailing **3D UFO Chomper Bot** with animated magnet claws, 3D Crystal Meteors, 3D Gyro-Satellites, 3D Jewel Shards, and 3D Planet Horizon) running on a zero-allocation `360x800` virtual canvas.
- **One-Thumb & Keyboard Controls:**
  - **Swipe Left / Right** (`A`/`D` or `Left`/`Right` Arrows): Bank across 3 discrete orbital lanes (`x = 60, 180, 300`) and pull last-second **Close-Call** dodges.
  - **Quick Tap Anywhere** (`Space` / `W` / `Up` Arrow): **Phase-Shift** your starfighter between **Electric Cyan (`#22D3EE`)** and **Warm Amber Gold (`#F59E0B`)** to surge through matching Laser Gates.
- **Progression & Replayability:**
  - **Orbital Contracts & Pilot Ranks:** Complete live flight missions to earn Shard bounties and rank up from `SCRAP RUNNER` to `ORBITAL LEGEND`.
  - **Starfighter Hangar Bay:** Upgrade **Overdrive Reactor**, **Thruster Turbine**, and **3D Aegis Generator** (auto-shield on launch).
  - **100% Offline-Ready & Policy-Safe AdMob:** Offline persistence via `SharedPreferencesWithCache`, pooled procedural WAV synth audio (`flame_audio`), and an offline-safe `SafeArea` adaptive banner dock strictly on Main Menu & Game Over screens.

## Quick Start

```bash
cd space_escape_2d
flutter pub get

# Run in Chrome (PC preview):
flutter run -d chrome --release

# Run on a USB-connected Android phone (60 FPS profile mode):
flutter run --profile

# Run unit & widget tests:
flutter test
```
