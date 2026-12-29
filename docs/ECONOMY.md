# Economy: boosters, coins, lives (task 3.3)

Pinned rules. Pure logic: `scripts/core/economy.gd` (no UI, file or
clock access — timestamps are passed in). Values come from
`data/config.json` (`economy`, `lives`). State is in-memory until
task 3.4 adds the save file. No ads yet: rewarded ads are task 5.1,
so there are no ad buttons and nothing is granted by a fake ad.

## Boosters

| Booster | Price | Rule |
|---|---|---|
| 🌈 Rainbow | 100 | Wild bubble: takes the colour whose connected group through its landing cell is largest (it can bridge two same-colour groups) and pops as that colour. If nothing pops it stays as that colour. |
| 💣 Bomb | 150 | Tap a bubble: it and its hex neighbours (radius 1, up to 7 cells) explode. Stone/ice/chain/hidden/changer/bomb-timer are destroyed (a caught bomb-timer does not chain); boss and portals survive, boss takes 1 goal damage. Floating bubbles drop. Not a shot: no shot spent, bomb timers/changers/ceiling do not tick. |
| 🔥 Fireball | 200 | Piercing shot: bounces off walls, teleports through portals, ends at the ceiling, never lands. Destroys every bubble whose centre is within 0.68 diameters of its path (portal jump segments excluded). Boss/portals survive, boss takes 1 goal damage. It is a fired shot, so timers/changers/ceiling tick. Aim guide uses the same piercing trajectory. |
| 🎯 +5 Shots | 120 | +5 shots immediately. On a shots-out loss it revives the same attempt (no extra life); it cannot revive a danger-line loss. |

- Spending order: inventory first, then coins. The UI always asks
  for confirmation before spending, and shows an insufficient-coins
  message instead of spending.
- Rainbow/Fireball arm for the next shot (one at a time); disarming
  before firing refunds to inventory. Bomb targeting and the
  pre-level pick charge only on confirm/Start.
- No level requires a booster: the bot still wins levels 1-10
  booster-free.
- Starting balance for playtesting: 500 coins and 2 of each booster
  (`economy.starting_coins`, `economy.starting_boosters`).

## Coins

- First completion of a level: 20 + 10 per star.
- Later star improvement: 10 per **new** star only.
- Replay with the same/fewer stars: 0 coins (no farming).

## Lives

- Starting an attempt consumes 1 life; winning refunds it (capped
  at max), losing does not. So failing costs a life, winning is free.
- The +5-shots continue is the same attempt: no extra life.
  Restart/replay/next level are new attempts.
- Max 5 lives, +1 every 20 minutes from when the timer started
  (`lives.max`, `lives.refill_minutes`); countdown shown on Home,
  in the HUD and on the lose popup.
- `lives.enabled: false` in config disables lives entirely
  (unlimited). Out of lives blocks starting, with the countdown
  shown instead of a fake ad offer.
