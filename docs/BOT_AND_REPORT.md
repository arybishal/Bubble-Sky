# Bot and report (task 4.2)

`scripts/core/bot_player.gd` is a greedy, booster-free bot. It plays
the real `GameSession` (seeded queue, goals, specials, descending
ceiling) through the real `Trajectory` (portals teleport). Per shot
it simulates a bounded angle fan (-70..70 degrees, step 2) once,
dedupes landing cells, offers each cell to the current and swapped
colours, clones the session per candidate, and picks the best value
(score, goal collections, boss damage, thaw/unlock/reveal, win/lose,
board height/size, setup bonuses beside targets/boss).

Boosters are never armed, so a bot win proves the level does not
require a booster. The bot is greedy and near-optimal: it proves
winnability, not human difficulty or fun.

## Hard caps (never hang)

- Shots: level allowance, absolute ceiling 200.
- Angles: at most 361 simulations per shot.
- Evaluations: 400 per shot, 8000 per level by default.
- Wall clock: 10 s per level by default.
- Hitting a cap is reported (`capped` / `timeout` / lose reason),
  not a hang. Deterministic (fixed order, strict-greater ties,
  seeded queue) unless a wall-clock timeout aborts a run.

Trajectory contact checks only the cell window that can touch the
shot instead of scanning every bubble per sub-step; same results,
much faster bot (and cheaper aim guide).

## Report tool

    godot --headless --path . --script res://tools/bot_report.gd -- --from=1 --to=10
    godot --headless --path . --script res://tools/bot_report.gd -- --ids=1-30,60,110 --label=sample
    godot --headless --path . --script res://tools/bot_report.gd -- --from=11 --to=30 --source=generated

`--source=auto` uses the level file when present, else the seeded
generator. Writes `reports/bot_report_<label>.md/.json/.csv` with
per-level result, shots used/allowed, score, stars, bubbles left,
difficulty flag, validator errors/warnings, and summaries by world
and goal. Exit code is nonzero if any level is lost or has validator
errors. Run big ranges in chunks under an outer `timeout`.

`tools/simulate_levels.gd` is now a thin wrapper over the bot for
the level files on disk.

## Difficulty flags and tuning recommendation

Flags compare bot shot usage to the allowance, per difficulty wave
(too_easy below / tight above): easy 0.30/0.65, medium 0.40/0.75,
hard 0.50/0.85, boss 0.55/0.90. A bot loss is `fail`.

Recommendation (applied in 4.3 via `tools/tune_levels.gd`): suggested shots =
ceil(bot shots used x factor), at least bot + 3, with human-margin
factors easy 1.8, medium 1.6, hard 1.45, boss 1.35. Suggested stars
= 45% / 70% / 90% of bot score, rounded to 50s. `too_easy`: cut
shots toward the suggestion. `tight`/`fail`: add shots or soften /
regenerate the board; no level may require a booster.

## Sample run (2026-12-29)

`reports/bot_report_4.2-sample.*`: levels 1-30 (1-10 files, 11-30
generated) plus one boss level per world 2-10 (60, 110, ..., 460).
38/39 won booster-free; flags 28 too_easy, 9 fair, 1 tight
(level 460, won on the last shot), 1 fail (generated level 21,
shots out — regenerate or add shots in 4.3). Validator: 0 errors,
3 warnings. Most generated levels are too_easy by these bands: the
4.1 shots formula is generous, so 4.3 should cut shots toward the
recommendation before human playtesting.

## Levels 1-100 final run (task 4.3)

`reports/bot_report_4.3-levels-1-100.*`: shipped files, 100/100
won booster-free, 91 fair / 9 too_easy (showcase 1-10), 0
validator errors / 21 warnings. Tuning detail in
`reports/tuning_4.3-levels-11-100.md`. Bot-playtest only;
human playtest pending.
