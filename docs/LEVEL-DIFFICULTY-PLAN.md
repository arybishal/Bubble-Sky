# Bubble Sky — Level Difficulty Plan (500 levels / 10 worlds)

Status: **applied** in `scripts/core/level_generator.gd`
(`difficulty_for_level`, `goal_for_level`,
`colour_count_for_level`, `ceiling_for_level`,
`params_for_level`) and in the shipped 500 level files.
Levels were NOT regenerated for v1.0.9: the existing boards
are bot-proven booster-free, and regenerating would break
that proof and players' star progress. New parameters only
apply if levels are ever regenerated with a fresh bot proof.

## Difficulty wave (every block of 10)

| Position in block | Difficulty | Rows | Bubble cap | Specials rate |
|---|---|---|---|---|
| x1 | Easy | 5 | 48 | 4% |
| x2–x4 | Medium | 6 (–7) | 58 | 7% |
| x5 | Hard | 7 | 66 | 10% |
| x6–x8 | Medium | 6 (–7) | 58 | 7% |
| x9 | Hard | 7 | 66 | 10% |
| x10 | **Boss** | 7 | 66 | 9% |

World 6+ adds one row (except Easy); ceiling levels cap at
7 rows so drops stay fair. Boss every 10 levels (10, 20, …,
500); levels 1–10 are hand-tuned showcase levels with an
early boss at level 5. Boss HP = 3 + world, capped at 12.

## Goal rotation (every block of 10)

Clear, Clear, Rescue (3 targets), Clear, Balloons (5),
Clear, Rescue, Clear, Balloons, Boss. Hard rescue/balloon
levels add one target.

## Worlds: colours + new mechanic

| World | Levels | Colours | New mechanic |
|---|---|---|---|
| 1 Sky Garden | 1–50 | 3 (1–20) → 4 | Basics + wall bounce |
| 2 Candy Valley | 51–100 | 4 | Stone |
| 3 Ocean Deep | 101–150 | 4 (→125) → 5 | Ice |
| 4 Jungle | 151–200 | 5 | Chain |
| 5 Desert | 201–250 | 5 | Descending ceiling |
| 6 Snow Peak | 251–300 | 5 | Hidden |
| 7 Volcano | 301–350 | 5 (→325) → 6 | Bomb timer |
| 8 Neon City | 351–400 | 6 | Changer |
| 9 Crystal Cave | 401–450 | 6 | Portal / moving rows |
| 10 Galaxy | 451–500 | 6 | Mixed (all mechanics) |

Specials from earlier worlds stay in the mix after their
introduction; the newest mechanic is placed first so its
introduction world actually shows it. Special count is
1–14 per level by board size × difficulty rate.

## Ceiling drop (world 5+)

Drop every N shots: Easy 8, Medium 7, Hard/Boss 6.
World 10 mixes: ceiling on alternate levels only.
Danger line warning shows when a drop is within 2 shots.

## Shots & stars

Shots are computed from board size, difficulty, goal, boss
HP and ceiling pressure (`_shots_for`), generous enough
that **no level requires a booster** (bot proof in tests:
showcase + boss sample in every world won booster-free).
Star thresholds scale with bubbles and shots (`_stars_for`).

## Rules that must not break

- One new mechanic per world; colours rise 3 → 6 gradually.
- Easy level after every boss (x1) so players breathe.
- Never regenerate shipped levels without re-running the
  bot proof and checking save/star compatibility.
