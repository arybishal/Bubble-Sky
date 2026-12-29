# Level validation and generation (task 4.1)

Campaign: 500 levels, 10 worlds × 50. Levels 1–10 are hand-made
showcase levels (every goal/special/ceiling early, tasks 3.1–3.2);
the generator owns 11–500 and refuses to overwrite 1–10.

## Tools

- `scripts/core/level_validator.gd` — deep validation beyond the
  loader's structural checks. Returns errors (must fix), warnings
  (tuning smells), and stats including a duplicate-board hash.
- `scripts/core/level_generator.gd` — seeded, deterministic,
  pattern-based generation for any level 11–500.
- `tools/generate_levels.gd` — CLI:
  - dry-run report: `-- --from=11 --to=100`
  - write files: `-- --from=11 --to=100 --write` (`--force` to
    overwrite; existing boards in the output folder are checked
    for duplicates)
  - deep-validate files: `-- --validate=1-10`

Level files for 11–100 were written and bot-tuned in task 4.3
(see `reports/tuning_4.3-levels-11-100.md`); 101–500 are
written in 4.4 with the same pipeline.

## Campaign rules enforced by the validator

| World | Levels | Colours | New mechanic |
|---|---|---|---|
| 1 Sky Garden | 1–50 | 3–4 | basics / wall bounce |
| 2 Candy Valley | 51–100 | 4 | stone |
| 3 Ocean Deep | 101–150 | 4–5 | ice |
| 4 Jungle | 151–200 | 5 | chain |
| 5 Desert | 201–250 | 5 | descending ceiling |
| 6 Snow Peak | 251–300 | 5 | hidden |
| 7 Volcano | 301–350 | 5–6 | bomb_timer |
| 8 Neon City | 351–400 | 6 | changer |
| 9 Crystal Cave | 401–450 | 6 | portal |
| 10 Galaxy | 451–500 | 6 | mixed |

- Specials/ceiling only from their introduction world onward.
  Showcase levels 1–10 are exempt (documented exception).
- Every bubble must connect to the ceiling row (no floating start).
- Clear goal: no stone on the ceiling row (it could never be
  removed without a booster, and no level may require a booster).
- Boss HP ≤ shots (max 1 damage per shot); boss needs occupied
  neighbours to damage it through.
- Shots: a clear board needs at least bubbles/15 shots.
- Stars: 3-star threshold must not exceed the maximum possible
  score (bubbles×20 + shots×100); warning above the good-play
  estimate bubbles×12 + shots×50.
- Danger row 14: starting bubbles must stay above it; ceiling
  cadence minimum every 3 shots, warning when projected drops
  would push the lowest row to the danger line.
- Specials over 40% of bubbles is an error, over 25% a warning.
- Duplicate boards detected by MD5 of rows + specials (goal,
  shots, stars, seed are tuning, not board identity).

## Generator design

- Deterministic: seed defaults to `1000 + id`; all randomness from
  one seeded RNG, so the same id always generates the same level.
  Candidates that fail deep validation retry with a derived seed
  (`seed + attempt×7919`, max 20 attempts) — still deterministic.
- Difficulty wave per block of 10: 1 easy, 2–4 medium, 5 hard,
  6–8 medium, 9 hard, 10 boss.
- Goal rotation per block of 10: clear, clear, rescue, clear,
  balloons, clear, rescue, clear, balloons, boss.
- Colour count: world range, stepping up mid-world where the
  world allows two counts (W1: 3→4 at 21, W3: 4→5 at 126,
  W7: 5→6 at 326). Palette is a seeded shuffle of the 6 colours.
- Boards: 5–8 rows by difficulty/world (ceiling levels capped at
  7), shape full/pyramid/arch/steps, density capped by difficulty
  (easy 48, medium 58, hard/boss 66 bubbles), floating cells
  pruned, every palette colour guaranteed ≥4 bubbles.
- Patterns (never per-cell noise): clusters (grown blobs of 3–6),
  stripes, columns, diagonal, blocks, rings, with 6% jitter.
- Specials: from the introduction world onward, newest mechanic
  first then round-robin; density 4% easy / 7% medium / 10% hard /
  9% boss of bubbles, max 14; portals in far-apart pairs; bomb
  timers 5–8; never on goal cells, never on the ceiling row.
- Ceiling: world 5+, every 8 easy / 7 medium / 6 hard+boss shots;
  Galaxy (world 10) mixes it on alternate levels only.
- Boss HP: `min(12, 3 + world)`, cell near top centre.
- Rescue targets 3 (hard 4), balloons 5 (hard 6), picked spaced
  from the lower half of the board.

## Shots and stars formulas

- Shots = clearable bubbles × factor (easy 0.58, medium 0.50,
  hard 0.44, boss 0.52), ×0.82 for rescue/balloons (board need
  not be cleared), + boss HP/2, +2 on ceiling levels, clamped
  12–40. Generous for booster-free play; the 4.2 bot report will
  measure actual shots used and 4.3 tuning may tighten these.
- Stars from the good-play estimate `bubbles×12 + shots×50`:
  1★ 38%, 2★ 62%, 3★ 85%, rounded to 50, minimum 100 apart.
  (Calibration: showcase level 1, 42 bubbles/20 shots, estimates
  1504 → 550/950/1300 vs its hand-tuned 600/1050/1450.)

## Verified in 4.1

- Levels 1–10 deep-validate with 0 errors (2 warnings: level 4
  3-star above estimate, level 10 ceiling projection).
- All generated levels 11–500 deep-validate with 0 errors and
  490 distinct board hashes (unit test).
- Not yet proven: bot/human winnability and difficulty feel —
  that is 4.2 (bot + report) and 4.3 (playtest/tune).
