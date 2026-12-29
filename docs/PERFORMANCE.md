# Performance report (task 5.3, 2026-12-29)

Targets (docs): 60 FPS on a 3 GB RAM phone, cold start < 4 s,
download < 100 MB.

**Honesty note:** all numbers below were measured in the build
VM (Godot 4.8 headless / Xvfb software rendering, shared CPU).
They prove relative wins and catch algorithmic blow-ups; they
are **not** phone measurements. Xvfb frame times (~100 ms at
1080x1920) are software-rasteriser bound and say nothing about
the phone GPU. Real 60 FPS / cold-start proof needs the
owner's Redmi 15 (or a 3 GB device) once Godot is installed.

Reproduce: `xvfb-run godot --path . --resolution 1080x1920
--script res://tools/perf_probe.gd`

## Measured (VM)

| Metric | Before 5.3 | After 5.3 |
|---|---|---|
| World map build (500 nodes, sync) | ~9,937 ms | ~101 ms |
| Aim `Trajectory.simulate` avg (L475) | ~2,161 us | ~1,011 us |
| Level load, one level | ~0.36 ms | ~0.40 ms (noise) |
| Level load, all 500 | ~111 ms | ~248 ms (VM noise) |
| Home build (sync) | ~152 ms | ~124-280 ms (noise) |
| Game L475 build (sync) | ~185 ms | ~231 ms (noise) |
| Headless startup to first frames | ~1.05 s total process | same |
| Project size | 7.2 MB | 7.2 MB (target < 100 MB) |

VM run-to-run variance is large (shared CPU); only the map
and aim wins are far outside noise.

## Root causes fixed

1. **Map 10 s build — font fallback.** Node text used
   symbol/emoji glyphs (stars, goal/special icons, lock) that
   are missing from Fredoka. Each of the 500 buttons paid a
   ~20 ms system-font fallback scan in the VM. Fix: ASCII
   node text (`475 / Ice / ---`, `476 / Locked`) via
   `UiLogic.star_row_ascii`, plus deferred population: the
   play-target world builds immediately, other worlds one
   per frame, so opening the map never blocks on 500 buttons.
   Regression test asserts map node text stays ASCII.
   (Single emoji labels elsewhere are one scan each and
   Android ships an emoji font; left as is.)
2. **Aim simulate 2.2 ms/call**, called every `_draw()` while
   aiming. Contact window shrunk 5x5 -> 3x3 cells (centres
   two rows/cols away are >= 1.29 diameters away and can
   never touch), squared distances, row pre-skip. Same scan
   order and tie-breaking; bot/validator/tests unchanged.
3. **`occupied_cells()` re-sorted every `_draw()`** with a
   lambda. Now cached, invalidated on set/clear/clear_cell;
   callers must not mutate the returned array (all iterate).
4. **StyleBoxFlat allocated per frame** in HUD/ceiling draw.
   Now cached by colour/radius/shadow in `_stylebox()`.

## Audited, no change needed

- Particles: pooled, hard cap 300 (2.2), no per-frame allocs.
- Audio: 11 SFX + 1 music OGG, 564 KB total, pooled players.
- Textures: background 1080x1920, bubbles 192x192, lossless
  import; VRAM ~8 MB background + ~1 MB bubbles. ETC2/ASTC
  import is enabled in project settings; switching the
  background to VRAM compression would save VRAM but risks
  banding — revisit only if phone profiling shows pressure.
- Levels: 500 JSON, 2.0 MB, ~0.4 ms load each.
- Fonts: Fredoka + Nunito variable TTFs, 452 KB.
- Idle game screen redraws at 2 Hz (lives countdown), not
  per frame; `_process` early-outs when paused.

## Bug hunt (5.3)

- Full test suite: 600 passed / 0 failed (555 + 45 new).
- Validator over all 500 levels: 0 failures.
- Screenshots checked: home, map, map world 10, game, shop,
  consent — no overflow found after the map text change.
- Fixed: app version mismatch (project 0.5.1 vs in-app
  0.5.2; both now 0.5.3, regression-tested).
- Fixed: deferred map worlds would have double-wired press
  squash/click on the target world; wiring is now once-only.
- Known benign: quitting while music plays logs 4 leaked
  Ogg playback instances in the VM (dummy audio driver;
  `_exit_tree` already stops all players). Re-check on
  device; not a gameplay bug.
- No TODO/FIXME in game code. Remaining placeholders are
  intentional and owner-gated: privacy `[OWNER: ...]`
  fields, ad/analytics/billing provider IDs, game/package
  name, store listing (5.4).

## Still unverified (owner/device)

- 60 FPS and cold start on a real 3 GB phone.
- 500-node map scroll smoothness on device.
- Aim-guide feel at 1 ms/sim on device CPU.
