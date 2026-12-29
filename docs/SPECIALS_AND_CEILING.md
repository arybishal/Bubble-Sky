# Special bubbles and descending ceiling (task 3.2)

The design docs named the special bubbles and their introduction
worlds but not their exact rules. These are the pinned rules,
implemented in `scripts/core/special_bubbles.gd` (state),
`scripts/core/game_session.gd` (shot resolution order),
`scripts/core/trajectory.gd` (portal teleport) and validated by
`scripts/core/level_loader.gd`.

## Level JSON

Specials are an overlay on top of `rows`, like `goal_params`:

```json
"specials": [
  {"cell": [4, 2], "type": "stone"},
  {"cell": [1, 1], "type": "ice"},
  {"cell": [5, 4], "type": "bomb_timer", "timer": 5},
  {"cell": [0, 3], "type": "portal", "pair": [9, 3]},
  {"cell": [9, 3], "type": "portal", "pair": [0, 3]}
],
"ceiling_drop_every": 4
```

- Colour specials (`ice`, `chain`, `hidden`, `changer`) must sit
  on a colour code in `rows`; they keep that colour.
- Occupancy specials (`stone`, `bomb_timer`, `portal`) must sit
  on a `.` cell; they occupy the cell and block shots.
- `timer` is bomb-only, 1..10. `pair` is portal-only and must be
  reciprocal. No duplicate cells, no clash with goal marks.
- `ceiling_drop_every` is 0 (never) or 2..20.

## Rules

| Special | World | Rule |
| --- | --- | --- |
| Stone ◆ | 2 Candy Valley | Grey blocker, no colour. Never matches or pops. Drops only when disconnected from the ceiling; scores as a dropped bubble. |
| Ice ❄ | 3 Ocean Deep | Frozen coloured bubble. Does not match/pop while frozen (does not count toward a match). A pop next to it thaws it into a normal bubble. Drops if disconnected. |
| Chain ⛓ | 4 Jungle | Locked coloured bubble. Same as ice: no match/pop until a pop next to it unlocks it. Drops if disconnected. |
| Hidden ? | 6 Snow Peak | Colour covered. Does not match/pop while hidden. Revealed by a pop next to it **or** by a bubble landing next to it. Then normal. Drops if disconnected. |
| Bomb 💣 | 7 Volcano | Timer ticks down 1 after every fired shot. At 0 it explodes, clearing itself and every neighbouring bubble (stone included; boss and portals survive), then floating bubbles drop. Exploded bubbles score as pops (10), follow-up drops as drops (20). **No instant lose** — the blast is a tool to plan around. A bomb that drops first is defused. Neighbouring bombs chain-explode. |
| Changer ↻ | 8 Neon City | Cycles to the next colour used by the level after every fired shot. Matches/pops normally in its current colour. |
| Portal ◎ | 9 Crystal Cave | Fixed paired device. A shot touching a portal exits the paired portal continuing in the same direction; the aim guide shows the same path. Each pair teleports at most once per shot. Portals never pop/drop and anchor bubbles touching them. A clear level is won when only portals remain. |

Shot resolution order: match/pop/drop (unmatchable specials
excluded) → adjacent-pop effects (thaw/unlock/reveal) → bomb
timers and explosions (+ follow-up drops) → changers cycle →
ceiling drop if due → win/lose settle (win beats danger line and
shots-out; the ceiling does not drop on a winning shot).

## Descending ceiling (world 5, Desert)

- `ceiling_drop_every: N` drops the whole board one row height
  after every N fired shots. Row numbers do not change, so hex
  parity, widths and neighbours are preserved.
- The danger line is fixed on screen. A bubble crosses it when
  `row + ceiling_drops >= DANGER_ROW` (14), checked after the
  drop, so a drop can lose the level.
- HUD warns `⬇ Ceiling in N`, turning red with
  `⬇ Ceiling drops next shot!` on the last shot before a drop;
  the ceiling bar also turns red with chevrons.

## Showcase levels

Levels 6–10 are mechanic test levels (the campaign introduces
each special in its world later, Phase 4): 6 stone+ice,
7 chain+hidden, 8 bomb+changer, 9 portal, 10 mixed specials +
ceiling every 3 shots. Home lists every level file that exists
(dynamic, sequential unlocking); the world map is task 3.4.
