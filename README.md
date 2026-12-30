# Bubble Sky

A portrait Android bubble shooter built with Godot 4.8 (GDScript,
Compatibility renderer). Aim, bounce and pop through **500 levels
across 10 worlds** — clear boards, rescue friends, pop target
balloons and defeat boss bubbles, with special bubbles (stone,
ice, chains, hidden, bomb timers, changers, portals), boosters,
coins, lives and a winding world map. Plays fully offline.

- Package: `com.bishalaryal.bubblesky`
- Version: 1.0.5
- Download: see [Releases](../../releases) for the signed APK.
  The app checks GitHub Releases for updates (Settings →
  Check for updates, plus a throttled auto-check on launch).

## Build
Godot 4.8 stable, export presets in `export_presets.cfg`
(Android AAB for Play, APK for GitHub; arm64, target SDK 36).
Signing keystore is **not** in this repo — fill the keystore
fields locally at export time. See `docs/RELEASE_5.4.md`.

## Tests
```
godot --headless --path . --script res://tests/run_tests.gd
```

Original art, music and code; fonts Fredoka + Nunito (SIL OFL).
See `assets/CREDITS.md`.
