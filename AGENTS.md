# AGENTS.md - Bubble Sky

Created in task 1.1 on 2026-12-29 because this file was missing from the project
folder. Rules below are taken from `docs/`; the owner may replace them.

## Workflow
- Read this file, `PROGRESS.md`, `docs/TASKS.md`, and the docs relevant to the task before starting.
- Do one numbered task from `docs/TASKS.md` at a time, in order. Test it, report, then stop and wait for owner approval.
- A phase ends only when its check passes and the owner approves.
- Do not add scope from a later phase. Park new ideas for owner approval.
- Update `docs/TASKS.md` and `PROGRESS.md` when a task is verified done. Never mark work done before it exists and is tested.
- For a bug: find and explain the cause first, fix only that, and add a test.
- For a visual change: follow `docs/UI_DESIGN.md`, change nothing else, and compare against a screenshot.

## Technical rules
- Godot 4.8 stable (pinned in task 1.1), GDScript with static typing, Compatibility renderer unless low-end phone testing proves Mobile is better.
- Android first, portrait 1080x1920, stretch `canvas_items`, aspect `expand`, respect safe areas.
- Core logic never calls UI. UI and effects listen to signals (see `docs/TECH_SPEC.md`).
- The aim guide must use the same trajectory function as the real shot.
- All randomness uses the level seed so results repeat.
- Hex grid: even rows 11 cells, odd rows 10; neighbours depend on row parity; keep parity when the ceiling drops.
- Save to `user://save.json` via temp file + rename, keep one backup, migrate by version.
- Ads, billing, analytics, and crash reporting sit behind interfaces in `scripts/services/` with fake versions for desktop.
- Naming: snake_case files, PascalCase classes, one main class per script.
- Targets: 60 FPS on a 3 GB RAM phone, cold start under 4 s, download under 100 MB.

## Product rules
- Offline play must work. Hide ad buttons when no ad is available.
- No level may require a booster to be won.
- Rewarded ads only by player choice. Interstitials: never during a level, none before level 20, at most one per 3 levels.
- Final game name Bubble Sky and package com.bishalaryal.bubblesky confirmed by owner 2026-12-29. Package name cannot change after first upload. Signing keystore lives outside the repo; never commit it.
- Only original or properly licensed art/audio. Every final asset is listed in `assets/CREDITS.md`.
- Never commit keystores, passwords, API keys, or other secrets.
