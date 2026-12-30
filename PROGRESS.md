# Progress

## Current status
- Task 5.4 PREPARED 2026-12-29, NOT done: final name Bubble Sky,
  package com.bishalaryal.bubblesky, version 1.0.0 (code 1),
  owner-selected logo 1 icon/adaptive/store assets, store listing
  draft + 8 screenshots, GitHub updater (Settings check + 6h
  auto-check, trusted-asset download with progress, installer
  fallback documented), export presets (AAB + APK, arm64,
  target SDK 36). Signed release APK Bubble-Sky_V1.0.0.apk built
  in VM via Godot 4.8 template route (gradle daemon cannot start
  in this VM sandbox; AAB still needs gradle on PC/CI) and
  verified: package/version/target 36/permissions incl.
  REQUEST_INSTALL_PACKAGES, cert SHA-256 starts 2d1e5e0b.
  Signing keystore created OUTSIDE repo
  (~/workspace/bubblepop-keystore/, ~100yr); backup to private
  arybishal/App-Keystores Bubble-Sky/ PENDING (gh not logged in
  in VM; verify private before upload). Remaining owner/parent:
  GitHub repo arybishal/Bubble-Sky push + v1.0.0 release with APK,
  keystore private backup, phone install/update test, Play
  Console + privacy URL + AdMob/billing + closed test.
  Tests: 629 passed.
- Phase 1 code complete (1.1-1.5). Phase 1 check "5 levels playable
  on a real phone" is PENDING owner phone test; do not claim the
  phase check passed until then.
- Phase 2 code complete (2.1-2.4). Phase 2 check "10 levels fun
  for 3 people who did not build it" is NOT done: only 5 levels
  exist and no outside playtest has happened. Honest status:
  code done, phase check pending levels + playtest.
- Task 3.1 Goals and stars done 2026-12-29 (see notes).
- Task 3.2 Special bubbles and ceiling done 2026-12-29 (see notes).
- Task 3.3 Boosters, coins, lives done 2026-12-29 (see notes).
- Task 3.4 World map, save, settings, shop UI done 2026-12-29
  (see notes). Phase 3 code complete. Phase 3 check "every
  mechanic has a test level; progress survives restart":
  mechanic levels 1-10 cover goals/specials/ceiling/boosters
  (test-verified), restart persistence verified by save-reload
  test; on-phone restart still PENDING owner test.
- Task 4.1 Validator and generator done 2026-12-29 (see notes).
- Task 4.2 Bot and report done 2026-12-29 (see notes).
- Task 4.3 Levels 1-100, playtest, tune done 2026-12-29
  (see notes). Bot-playtest only; human playtest PENDING.
- Task 4.4 Levels 101-500 done 2026-12-29 (see notes).
  Phase 4 code complete: all 500 levels validator+bot pass.
  Human playtest/fun still PENDING.
- Task 5.1 Ads and purchases (test IDs) done 2026-12-29
  (see notes).
- Task 5.2 Analytics, crash reports, consent, privacy
  policy done 2026-12-29 (see notes).
- Task 5.3 Performance and bug fixing done 2026-12-29
  (see notes).
- Next task: Phase 5, 5.4 Signed bundle, store listing,
  closed test (owner name/package/accounts needed).
  Owner gave full
  permission 2026-12-29 to follow all TASKS.md steps without asking;
  parent chains tasks.
- PC sync still pending: writing into `E:\BUBBLEPOP` from the agent
  machine is blocked, and zip extraction was not present on the PC when
  last verified (only `docs/` + `docs.zip`). Use the task 5.3 zip, which
  contains the full project including 1.1-4.3. Godot is not yet
  installed on the owner's PC.

## Task 5.3 notes (2026-12-29)
- Profiled with new tools/perf_probe.gd (VM/Xvfb numbers,
  NOT phone claims; see docs/PERFORMANCE.md). Big find:
  world map build ~9.9 s sync — symbol/emoji glyphs missing
  from Fredoka made each of 500 node buttons pay a ~20 ms
  system-font fallback scan. Fix: ASCII node text
  (star_row_ascii) + deferred per-world population
  (target world immediate, others one per frame):
  map build ~101 ms sync.
- Aim Trajectory.simulate ~2.16 ms -> ~1.01 ms avg (L475):
  contact window 5x5 -> 3x3, squared distances, row skip;
  same order/ties, bot + validator unchanged.
- HexGrid.occupied_cells() cached (was lambda-sorting every
  _draw); HUD/ceiling StyleBoxFlat cached (was per-frame
  allocs). Particles/audio/textures/levels audited, fine:
  project 7.2 MB vs 100 MB target, level load ~0.4 ms.
- Bug hunt: 600/600 tests (45 new regressions), validator
  500/500, screenshots home/map/map10/game/shop/consent
  checked; fixed version mismatch (now 0.5.3 everywhere)
  and deferred-map double button wiring. Benign VM-only
  Ogg leak warning on quit documented in PERFORMANCE.md.
- NOT verified: 60 FPS / cold start / map scroll on a real
  3 GB phone — owner device test still pending.

## Task 5.2 notes (2026-12-29)
- Consent: pure ConsentLogic (personalized ads / analytics
  / crash opt-ins, policy v1, re-prompt on version bump);
  first-launch Home popup (Accept all / Save choices /
  Decline all, toggles off by default), Settings re-open +
  privacy viewer; decline = fully playable, non-personalized
  ads, no analytics, crash log local only. ConsentService
  gates AdsService (undecided production blocked). Save v3
  persists consent version/date; reset keeps consent.
- AnalyticsService + CrashService interfaces: desktop fake
  local ring logs, guarded Android plugin stubs, NO account
  and NO data sent. Events allowlisted in AnalyticsLogic
  (level/booster/ad/purchase funnel, consent, app_open);
  PII/device-id/free-text params dropped. Wired level
  start/win/lose, booster used, ad shown/reward, purchase
  funnel. Crash ring log 50 entries sanitized, opt-in
  upload stub reports not_opted_in / no provider.
- Privacy: docs/PRIVACY_POLICY.md full draft + in-app
  scrollable viewer (embedded text) + docs/privacy-policy.html
  ready to host; [OWNER: ...] name/email/URL/provider
  placeholders. docs/DATA_SAFETY_CHECKLIST.md +
  docs/ANALYTICS_CRASH_SETUP.md owner steps (incl. UMP note).
- Tests: 555 passed / 0 failed (514 prior + 41 consent/
  analytics/crash/privacy/save-v3). Screenshots consent +
  privacy rendered/checked (settings re-checked with new
  buttons). Headless import + main clean.
- NOT verified: real Firebase/AdMob/UMP on device, hosted
  policy URL, Data Safety form (owner accounts), PC sync.

## Task 5.1 notes (2026-12-29)
- Service interfaces in `scripts/services/`: AdsService
  (rewarded + interstitial), BillingService (coin packs /
  remove_ads / restore), ConsentService hook for 5.2. Pure
  rules in `scripts/core/ads_logic.gd`. Backends: Android
  plugin singleton detection (Engine.has_singleton, guarded
  stubs), desktop/test fake ONLY while config test_mode is
  true (UI labelled Test / TEST MODE), otherwise unavailable
  (buttons hidden / Coming soon, nothing granted).
- Config: Google sample test ad units, production ids empty
  placeholders, billing product ids bubble_sky_*, rewards
  +5 shots / +50 coins / lives refill to full.
- Rules: rewarded only by player choice (lose-popup revive
  once per attempt, shop coins, pre-level lives), reward only
  on earned (skipped/failed grants nothing), interstitial
  only leaving a finished level, none before level 20, max
  1 per 3 levels, remove_ads kills interstitials only,
  offline/no-fill hides offer buttons.
- Shop coin packs/remove ads/restore call BillingService with
  confirm (test confirm says no money moves); grants only on
  ok callback. Save v2: entitlements + ad_state counters,
  v1 remove_ads migrated; reset keeps remove_ads.
- Setup steps for owner accounts in docs/ADS_PURCHASES.md.
  NO real SDK/account connected; production fake never grants.
- Tests: 514 passed / 0 failed (476 prior + 38 ads/billing/
  consent/save-v2). Screenshots shop + lose rewarded (test
  mode) rendered and checked. Headless import + main clean.
- NOT verified: real AdMob/Play Billing on device (needs
  owner accounts + plugins), consent flow (5.2), PC sync.

## Task 4.4 notes (2026-12-29)
- Levels 101-500 written in 8 world chunks with the 4.3
  tuning pipeline (668 candidate attempts, 10 fallbacks on
  late boss levels, all verification replays WON). Worlds:
  W3 ice, W4 chain, W5 descending ceiling (all 50), W6
  hidden, W7 bomb_timer, W8 changer, W9 portal, W10 mixed
  (portal/changer/bomb/hidden/chain/ice/stone, ceiling on
  25). Goals overall: 252 clear / 99 rescue / 99 balloons /
  50 boss. Tuned shots 7-44.
- Final bot report on shipped files
  `reports/bot_report_4.4-levels-1-500.md/.json/.csv`:
  500/500 won booster-free, flags 491 fair / 9 too_easy
  (hand-made showcase 1-10) / 0 tight / 0 fail, validator
  0 errors / 74 warnings, no duplicate boards (test).
  Phase 4 check met in code: all 500 pass validator + bot.
- Map: all 10 worlds playable, 500 nodes, auto-scrolls to
  next level; screenshots map at level 475 + level 475
  board (capture modes `map_world10`, `level475`); fixed
  long mixed-special status line overflowing the screen.
  Project 6.6 MB total, well under 100 MB target.
- Tests: 476 passed / 0 failed (474 prior + mechanic-per-
  world and world-10 mix checks; stale 1-100 expectations
  updated to 1-500). Headless import + main run exit 0.
- NOT verified: human playtest/difficulty/fun, 500-node map
  scroll performance on low-end phone, PC sync/Godot
  install still pending.

## Task 4.3 notes (2026-12-29)
- Levels 11-100 written (World 1 11-50 plain campaign, World 2
  51-100 stone on every level; showcase 1-10 unchanged). New
  pure `scripts/core/level_tuning.gd` + `tools/tune_levels.gd`:
  generate -> deep-validate -> booster-free bot at the generous
  generated allowance -> apply 4.2 recommendation (shots =
  ceil(bot used x 1.8/1.6/1.45/1.35 by wave, min bot+3; stars
  45/70/90% of verification bot score) -> verification replay
  at the tuned allowance. Candidates the bot failed (5), won
  trivially (38), or won only near the whole generous
  allowance (19, >65% usage) were rejected and retried with
  another seed: 152 attempts for 90 levels, max 7 on one
  level, 0 fallbacks. Reports:
  `reports/tuning_4.3-levels-11-100.md/.json`.
- Final bot report on shipped files
  `reports/bot_report_4.3-levels-1-100.md/.json/.csv`:
  100/100 won booster-free, flags 91 fair / 9 too_easy (the
  hand-made showcase 1-10, kept generous; all 90 tuned levels
  fair), 0 tight/fail, validator 0 errors / 21 warnings
  (mostly 3-star slightly above the good-play estimate; the
  bot scores above that estimate, so 3 stars is achievable
  but demanding). No duplicate boards in 1-100. Tuned shots
  7-29. Goals: 52 clear / 19 rescue / 19 balloons / 10 boss.
- World map now shows Worlds 1-2 with 50 nodes each (dynamic
  from level files, World 3+ locked) and opens scrolled to
  the next level to play. Screenshots map auto-scrolled to
  level 75 + level 75 stone/balloons board rendered/checked
  (capture modes `map_world2`, `level75`).
- Tests: 474 passed / 0 failed (457 prior + 17 tuning/levels/
  map: rejection rules, fallback ranking, star formula,
  bonus-adjusted recommendation, exactly 1-100 load +
  deep-validate + distinct, 50/50 worlds, stone across W2,
  plain W1 campaign, boss every 10th, map 50+50 nodes,
  bot sample 25/50/75/100). Headless import + main run exit 0.
- NOT verified: human playtest/difficulty/fun (bot-playtest
  only — owner + outside playtesters still pending, so the
  Phase 2 fun check also remains open), map scroll feel and
  100-node performance on a low-end phone, PC sync/Godot
  install still pending.

## Task 4.2 notes (2026-12-29)
- Bot `scripts/core/bot_player.gd`: greedy, booster-free, plays
  real GameSession/Trajectory (goals/specials/ceiling/portals),
  angle fan deduped by landing cell, session-clone evaluation.
  Hard caps everywhere (shots <=200, angles <=361, evals
  400/shot + 8000/level, 10s/level wall clock; cap hits are
  reported, never hang). Deterministic unless timeout aborts.
  Trajectory contact now checks only the touching cell window
  (same results/order/ties), ~4.5x faster bot. simulate_levels
  is a thin wrapper over the bot.
- Report `scripts/core/bot_report.gd` + `tools/bot_report.gd`
  (--from/--to, --ids ranges, --source auto/files/generated):
  reports/bot_report_<label>.md/.json/.csv, per-level win/lose,
  shots, score, stars, bubbles left, difficulty flag
  (too_easy/fair/tight/fail vs wave bands), validator
  errors/warnings, summary by world/goal. Tuning recommendation
  documented in docs/BOT_AND_REPORT.md (suggested shots =
  ceil(bot used x 1.8/1.6/1.45/1.35 by wave, min bot+3; stars
  45/70/90% of bot score); applied in 4.3, levels not tuned here.
- Sample report reports/bot_report_4.2-sample.*: levels 1-30
  (1-10 files, 11-30 generated) + boss sample per world 2-10.
  38/39 won booster-free; 28 too_easy, 9 fair, 1 tight (460),
  1 fail (generated 21 shots-out: regenerate/add shots in 4.3);
  validator 0 errors / 3 warnings. Generated shots formula is
  generous; 4.3 should cut toward recommendation.
- Tests: 457 passed / 0 failed (445 prior + 12 bot/report:
  showcase 1-10 bot wins, determinism, shot/eval/time caps,
  flags, recommendation, summary, md/csv/json). Headless import
  + main run exit 0. NOT verified: human difficulty/fun (bot is
  near-optimal), phone/PC pending. Levels 11+ still not written.

## Task 4.1 notes (2026-12-29)
- Deep validator `scripts/core/level_validator.gd` beyond loader
  structure: ceiling connectivity (no floating start), world
  colour counts, specials/ceiling only from introduction world
  (showcase 1-10 exempt, documented), goal feasibility (clear
  blocked by ceiling stone, boss hp vs shots/neighbours, target
  colour counts), shots/star sanity vs max/estimated score,
  danger-row distance + ceiling cadence/projection, special
  density caps, duplicate-board MD5 hash + find_duplicates.
  Errors vs warnings; stats returned.
- Seeded generator `scripts/core/level_generator.gd`:
  deterministic per id (seed 1000+id), pattern boards
  (clusters/stripes/columns/diagonal/blocks/rings, shapes,
  density caps, floating pruned, each colour >=4), difficulty
  wave 1 easy/2-4 medium/5 hard/6-8 medium/9 hard/10 boss,
  goal rotation with boss every 10th, world colours/specials/
  ceiling rules, shots/stars formulas documented in
  `docs/LEVEL_GENERATION.md`; candidates deep-validated with
  deterministic seed retry. No booster required by construction.
- CLI `tools/generate_levels.gd`: dry-run report default,
  --write/--force/--out, --validate=FROM-TO; refuses showcase
  1-10 and overwrites without --force; duplicate check vs batch
  and existing files. Levels 11+ NOT written yet (4.3/4.4);
  data/levels still only 1-10, unchanged.
- Tests: 445 passed / 0 failed (424 prior + 21 validator/
  generator: showcase pass, floating/early-special/early-ceiling/
  colour-count/ceiling-stone/absurd-shots-stars/boss-hp rejects,
  duplicate hash, determinism, wave/goal/colour/ceiling params,
  pattern variety, ALL levels 11-500 generate + deep-validate
  with 490 distinct boards + all 4 goals). Headless import +
  main run exit 0. CLI verified: validate 1-10 (0 errors,
  2 warnings), dry-run, write to temp folder, overwrite refusal,
  --force, showcase refusal.
- NOT verified: bot/human winnability + difficulty feel (4.2 bot
  report, 4.3 playtest/tune); PC sync/Godot install still pending.

## Task 3.4 notes (2026-12-29)
- Save: pure `scripts/core/save_system.gd`, user://save.json
  via temp file + verify + rotate previous into one backup
  (save.json.bak) + rename; version 1 with sanitize/migrate
  (v0 partial data gains fields, values clamped, unknown keys
  dropped). Corrupt main -> backup -> defaults, never crash.
  Persists stars/unlock, coins, booster inventory, lives +
  refill timestamp, settings (toggles + music/SFX volumes),
  remove_ads placeholder false. ProgressStore autosaves on
  win/life/settings/economy mutations once ensure_loaded()
  runs (Home/Map/Game); tests/screenshots reset() disables
  persistence so they never touch the real save. Reset
  progress keeps settings + remove-ads, saves immediately.
- World map (`scenes/screens/world_map.tscn`): scrollable,
  all 10 worlds from worlds.json; World 1 winding dotted path
  nodes 1-10 (stars, goal/special tags, sequential lock,
  next-level highlight, tap starts level, out-of-lives
  message); Worlds 2-10 locked cards (range + mechanic,
  "coming soon") that open automatically when Phase 4 level
  files exist (MapLogic checks file existence). Home Play
  continues; Home also links Map/Shop/Settings; level grid
  and inline toggles removed from Home.
- Settings popup: toggles, music/SFX volume sliders (live +
  persisted), reset progress with confirm, credits, honest
  privacy placeholder (offline, on-device save, full policy
  before release), version v0.3.4.
- Shop popup: boosters buyable with coins x1 / x3 bundle
  (10% off, tidy prices, pure ShopLogic, insufficient-coins
  safe); coin packs ($0.99/$4.99/$9.99 placeholders) and
  remove ads ($2.99) disabled "Coming soon" — billing 5.1,
  no fake purchases/grants.
- Tests: 424 passed / 0 failed (399 prior + 25 save/shop/map:
  round-trip, backup rotation, corrupt fallbacks, migration
  clamps, restart reload survival, reset persistence, bundle
  pricing/purchase/insufficient, real-money not purchasable,
  10 worlds/labels/playability/path, mechanic-level coverage).
  Headless import + main run clean. Screenshots map (staged
  stars/path), settings, shop, home rendered + checked;
  fixed staged-state overwrite by real save, map scroll
  height, clipped node labels.
- NOT verified: on-phone save/restart, map scroll feel,
  slider touch; PC sync/Godot install still pending.

## Task 3.3 notes (2026-12-29)
- Rules pinned in `docs/ECONOMY.md`: Rainbow wild bubble (largest
  connected colour through landing cell, bridges groups), Bomb
  tap-target radius-1 explosion (not a shot; boss/portals survive),
  Fireball piercing shot (0.68-diameter path destruction, guide ==
  shot via `Trajectory.simulate_piercing`), +5 Shots (also revives
  shots-out loss, never danger-line). Prices 100/150/200/120;
  inventory spent before coins; confirm popup before every spend;
  insufficient-coins message; no fake ads (5.1).
- Coins: first completion 20 + 10/star, improvement 10/new star,
  replay 0 (no farming). Starting 500 coins + 2 of each booster
  for playtesting (config).
- Lives: attempt consumes 1, win refunds, lose does not; max 5,
  +1/20 min timestamp refill; `lives.enabled` config switch
  (off = unlimited). Out of lives blocks start with countdown.
- UI: in-game booster bar (count or coin price, ARMED/TAP TARGET
  highlight), coins/lives HUD, Home wallet + inventory row,
  minimal pre-level Rainbow/Fireball pick (charged on Start),
  lose-popup +5 continue, how-to economy lines. Procedural
  rainbow/fireball bubble drawing, no new assets.
- Pure core `scripts/core/economy.gd`; session booster methods in
  `game_session.gd` sharing the resolution tail with normal shots.
  Economy in-memory until 3.4 save.
- Verified: 399/399 headless tests (362 prior + 37 new), bot wins
  levels 1-10 booster-free, screenshots booster bar (rainbow
  armed) + shots-out lose popup with +5 continue + Home wallet.
  Not phone-verified; PC sync/Godot install still pending.

## Task 3.2 notes (2026-12-29)
- Rules pinned in `docs/SPECIALS_AND_CEILING.md` (docs named the
  specials/worlds only): stone unpoppable, drops disconnected;
  ice/chain no match until adjacent pop thaws/unlocks; hidden
  no match, revealed by adjacent pop OR landing; bomb_timer
  ticks per shot, explodes clearing neighbours (stone yes,
  boss/portal survive), chain-explodes, dropped bomb defused,
  NO instant lose, blast scores as pops; changer cycles level
  colours per shot; portal pair teleports the shot in
  Trajectory.simulate (guide shows it, once per pair per shot),
  portals fixed/anchoring, clear wins with only portals left.
  Descending ceiling: `ceiling_drop_every` N shots, parity
  preserved, danger line fixed on screen (row + drops >= 14),
  HUD + red bar/chevron warning, no drop on winning shot.
- Level JSON "specials" overlay like goal_params (colour
  specials on colour codes, stone/bomb/portal on '.'), full
  validator (types, duplicates, timer/pair rules, goal clash,
  ceiling 0 or 2..20). Pure core `special_bubbles.gd`;
  MatchResolver unmatchable cells; GameSession resolution order
  match -> thaw/unlock/reveal -> bombs -> changers -> ceiling
  -> settle. Levels 1-5 unchanged behaviour.
- Showcase levels 6-10 (campaign world introduction is Phase 4):
  6 stone+ice, 7 chain+hidden, 8 bomb+changer, 9 portal,
  10 mixed + ceiling every 3. Home lists level files dynamically
  (5-col grid, sequential unlock, special tags); how-to explains
  all specials + ceiling (scrollable popup); procedural overlays
  distinct per special, bomb timer number, ceiling HUD warning.
- Tests: 362 passed / 0 failed (311 existing + 51 specials/
  ceiling/validator/portal/ceiling-danger/copy). Greedy bot
  (session-clone evaluation, special-aware) wins all 10:
  L6 4/24, L7 4/24, L8 4/24, L9 4/24 (2 portals left),
  L10 8/30 with ceiling drops. Headless import + main clean.
  Screenshots specials/ceiling/portal/home/howto rendered and
  checked; fixed status overflow, how-to overflow, clipped
  Home tags, ceiling bar hidden behind HUD.
- NOT verified: special/ceiling feel on owner's phone; PC sync
  and Godot install on PC still pending. Boosters untouched (3.3).

## Task 3.1 notes (2026-12-29)
- Goal system: level JSON "goal" + "goal_params" (clear: none;
  rescue/balloons: {"targets": [[col,row],...]}; boss:
  {"cell": [col,row], "hp": 1..20}). Validator checks params match
  the goal, targets unique/on real bubbles, boss cell/HP valid,
  unknown keys rejected. Pure core `scripts/core/goal_tracker.gd`
  owns progress; GameSession emits goal_changed and result fields
  goal_collected/boss_damage/goal_done/goal_total. Stars still from
  score thresholds (+ unused-shot bonus) for every goal.
- Pinned rules (docs named goals only): rescue/balloon marked
  bubbles are ordinary coloured bubbles, collected when they pop OR
  drop; win when all collected, other bubbles may remain. Boss
  bubble is protected (MatchResolver protected cells: never pops/
  drops, anchors connected bubbles), takes exactly 1 damage per
  shot resolution with a popped/dropped bubble adjacent to it
  (match group including boss pops the rest and hits it); win at
  HP 0. "Boss every 10 levels" treated as difficulty cadence, not
  a placement rule — boss goal can sit on any level (L5 showcase).
  Special bubbles remain 3.2, untouched.
- Levels: L1/L2 clear, L3 rescue (3 targets, 16 shots, stars
  500/900/1300), L4 balloons (5 targets, 18 shots, 600/1050/1500),
  L5 boss (cell [5,1], HP 5, 24 shots, 600/1000/1500). Greedy bot
  is goal-aware (clones GoalTracker in evaluation) and wins all 5:
  L1 4/20, L2 6/22, L3 4/16 (23 bubbles left), L4 6/18,
  L5 14/24 (16 left). Bot near-optimal; human tuning after phone
  playtest.
- UI: HUD goal counter row (board origin moved y200->236), goal
  instruction on level start, procedural overlays (rescue face in
  ring, balloon icon, boss crown/angry face/HP pips + HUD HP),
  collected/boss-hit popups, goal win titles and lose tips, Home
  level buttons show goal icon+label, how-to explains goals.
  Screenshots rescue/balloons/boss/home rendered and checked;
  fixed Home level-row overflow and boss HP bar overlap (pips).
- Tests: 311 passed / 0 failed (282 existing + 29 goals: shipped
  goal mix, validator goal-param rejects, rescue pop win with
  bubbles remaining + stars, balloon drop collect, partial
  progress, boss protected/damage/no-damage/drop-damage/last-shot
  win/anchoring, goal copy). Headless import + main run clean.
- NOT verified: goal feel/difficulty on owner's phone; PC sync and
  Godot install on PC still pending.

## Task 2.4 notes (2026-12-29)
- Home is now the main scene (`scenes/screens/home.tscn` +
  `scripts/screens/home_screen.gd`; placeholder `scenes/main.tscn`
  removed): Bubble Sky title (working title), symbol bubble row,
  big Play (continues at first uncompleted level), level select
  1-5 with best stars and sequential locking (locked = disabled),
  how-to-play popup, settings toggles. Safe-area margins, all
  touch targets >= 96 px, Fredoka via theme.
- Game HUD polished in `game_board.gd` draw: level, score, star
  progress bar with threshold markers (gold when earned),
  prominent shots counter (orange <= 6, red <= 3), combo pill in
  the strip, 96 px pause button top-right. Dev level buttons,
  restart/swap buttons and dev footer removed (level select on
  Home, restart in pause, swap is tap-NEXT).
- Popups via shared `scripts/ui/ui_kit.gd` (dim + cream panel,
  fade/slide-in, press squash, screen fades; reduced motion =
  quick fade only): Pause (resume/restart/home + music/SFX/
  vibration/reduced-motion toggles, freezes flight/fx/input),
  Win (stars pop-in with pale unearned slots, score, unused-shot
  bonus line, Next/Replay/Home, confetti), Lose (reason title,
  score, per-reason tip, Try Again/Home, gentle shake + tint).
  No coins/economy shown (3.3).
- Pure rules in `scripts/core/ui_logic.gd` (unlocking, play
  target, best stars, star bar/markers, shots urgency, lose
  copy, safe insets, transition timing). In-memory progression +
  settings in `scripts/game/progress_store.gd` (static, survives
  scene changes, seeded once from AudioManager/config) —
  NOT persisted; save system is 3.4, UI says session-only.
  Gameplay logic untouched.
- Tests: 282 passed / 0 failed (262 existing + 20 ui_logic/store:
  unlocking bounds, play target, best-stars, star bar/markers,
  urgency, lose copy, safe insets + fallback, transitions,
  store flow/seed-once/toggle). Headless import + main run
  (Home) clean. Screenshots rendered and checked: home (staged
  progress L1 3 stars/L2 2/L3 open/4-5 locked), game HUD, win
  popup, pause, how-to via capture tool modes home/game/win/
  pause/howto. Fixed autowrap-label minimum-height stretching
  popup panels off-screen (found by screenshot).
- NOT verified: phone layout/safe areas on a real notch device,
  touch feel, transitions on device. Phase 2 check not done
  (see Current status).

## Task 2.3 notes (2026-12-29)
- SFX: owner's realistic v2 pack copied to `assets/audio/sfx/`
  renamed to docs names (aim_stretch bow draw, click, drop_chime,
  fanfare, land light, game_lose, pop/pop_2/pop_3 balloon burst,
  shoot, game_win). Music: original procedural loop
  `assets/audio/music/sky_festival_loop.ogg` via
  `tools/generate_music.py` (19.2 s, 8 bars, 100 BPM, C major
  C-Am-F-G, wrap-rendered tails = seamless; world 1/menu, other
  worlds later). All listed in CREDITS.md.
- `default_bus_layout.tres`: separate Music (-8 dB) / SFX buses.
  AudioManager autoload (`scripts/autoload/audio_manager.gd`):
  pooled 16 SFX players, pop variants rotate with pitch ladder by
  chain+combo staggered 40 ms (cap 12 sounds), aim-stretch loop
  pitch by pull, shoot/bounce-tick/land/swap/button-click,
  drop chime, win fanfare+celebration (covers star pop-in, no
  separate star ding in pack), lose, music ducks -14 dB under
  win/lose. Pure rules in `scripts/core/audio_logic.gd`.
- Settings flags in config `audio` (music_on/sfx_on/vibration_on
  + volumes); setters ready for 3.4 settings UI. Vibration
  Android-only guarded (`Input.vibrate_handheld`): pop 15 ms,
  big pop 30, big drop 45, win 80, lose 50; off when
  vibration_on false or reduced motion.
- Tests: 262 passed / 0 failed (234 existing + 28 audio: asset
  load/lengths, separate buses, settings defaults/config/clamp,
  pop count/pitch/variant/stagger, aim pitch, duck, vibration
  gating). Headless import + main run clean (exit stops
  playbacks, no leak). Screenshot rendered and checked.
- NOT verified: actual sound/vibration on owner's phone, music
  taste/loop feel, volume balance. Tune after phone playtest.

## Task 2.2 notes (2026-12-29)
- Feel/animation only; gameplay logic untouched. New pure
  `scripts/core/fx_logic.gd`: particle cap 300 (docs), burst
  budgeting, score popup values (+10 pop / +20 drop, combo-scaled,
  cap x2), micro-shake thresholds (pop 6+ / drop 4+, max 7px),
  ease-out-back, pop squash-stretch curve, reduced-motion + cap
  read from `data/config.json` (`accessibility.reduced_motion`,
  `effects.particle_cap`; settings UI is 3.4, board exposes
  `set_reduced_motion()`).
- `game_board.gd`: preallocated particle pool (300) + popup pool
  (48), no per-frame allocation; pop = squash-stretch + ring flash
  + 12 coloured droplets + 6 sparkles per bubble staggered by the
  40 ms chain delay; floating +10/+20 popups; landing squash +
  neighbour wobble; launcher recoil; aim stretch with elastic
  bands; swap arc animation; falling bubbles spin/drift/fade; win
  confetti (130) + star pop-in (ease-out-back, staggered); lose
  panel gentle shake + desaturated tint; button press scale;
  subtle world-only micro-shake on big pop/drop. Reduced motion:
  2 particles/bubble, no confetti/shake/spin/swap-arc, gentle pop.
  Effects RNG seeded from level seed.
- Tests: 234 passed / 0 failed (209 existing + 25 fx_logic: cap
  enforcement, reduced-motion budgets, shake thresholds, popup
  values/combo cap, config flag, easing/squash). Headless import +
  main run pass. Deterministic mid-pop screenshot via
  `tools/capture_screenshot.gd -- <path> pop`
  (`debug_trigger_pop_effect`, fixed seed/age) rendered and
  checked: droplets/sparkles/rings/popups/spinning falls visible.
- No new assets (all effects drawn procedurally), so CREDITS.md
  unchanged. Not yet verified on owner's PC/phone; feel tuning
  after phone playtest.

## Task 2.1 notes (2026-12-29)
- Original procedural art via `tools/generate_art.py` (PIL, no external
  assets): 6 glossy symbol bubbles 192px in `assets/art/bubbles/`
  (red heart #F0444F, blue drop #2F80ED, green leaf #27AE60, yellow
  star #F2C94C, purple moon #9B51E0, orange sun #F2994A; radial gloss,
  rim, white symbol + shadow), sky festival background 1080x1920
  (gradient, clouds, bunting, subtle edge balloons), launcher base
  (cloud + coral ring), new 512px `icon.png` replacing placeholder
  icon.svg (project.godot updated).
- Fonts really bundled: Fredoka + Nunito variable TTFs from Google
  Fonts with SIL OFL 1.1 licence texts in `assets/fonts/`.
- Theme `assets/art/ui/bubble_sky_theme.tres` built by
  `tools/generate_theme.gd`: cream calm panels, rounded toy buttons
  (coral pressed), Fredoka buttons/numbers, Nunito body, ink text.
- `game_board.gd` rendering only: bubble textures everywhere (board,
  current, next, flying, popping, falling), background, launcher/next
  pedestals, themed buttons/panel, HUD cream strip, outlined guide
  dots. Gameplay logic untouched.
- Tests: 209 passed / 0 failed (197 existing + 12 asset load/size/
  theme/font checks). Headless import + main run pass; screenshot
  rendered and checked: symbols distinct, text readable, no overlap.
- Not yet verified on the owner's PC or phone.

## Task 1.5 notes (2026-12-29)
- `scripts/core/game_session.gd`: pure core session state, no UI.
  Limited shots (spent only on a fired shot, never a cancel),
  score popped 10 / dropped 20 / unused shot on win 100, stars from
  per-level thresholds, signals score_changed / shots_changed /
  combo_changed / queue_changed / level_won / level_lost.
- Combo definition (docs did not pin it): combo = immediately
  preceding consecutive popping shots; multiplier 1 + 0.1*combo,
  capped x2 at combo 10; a non-popping shot resets it.
- Win = clear goal board empty. Lose = shots out or a remaining
  bubble at/below DANGER_ROW 14 (provisional; line y~1364 with board
  origin y=200, launcher y=1700). Priority on one shot: win first
  (last-shot clear wins; danger-row pop that clears wins), then
  danger line, then shots out.
- Current/next queue seeded from level seed, colours only from the
  board; tap-next swap free/unlimited; queued colour redrawn if it
  leaves the board.
- `scripts/game/game_board.gd`: HUD placeholder (level/score/shots/
  combo), level-select buttons 1-5, restart + swap buttons, dashed
  danger line, win/lose panel with score/stars/reason + restart and
  next-level buttons. All 5 test levels playable end-to-end.
- Star thresholds raised to account for unused-shot bonus
  (L1 600/1050/1450 ... L5 700/1250/1750); shot counts unchanged.
  Greedy-bot check `tools/simulate_levels.gd` (real trajectory,
  resolver, seeded queue, swap allowed) wins all 5: L1 4/20 shots
  score 2145, L2 6/22 2248, L3 11/24 2070, L4 6/26 2597,
  L5 21/28 1687. Bot is near-optimal; human tuning after phone test.
- Tests: 197 passed / 0 failed (163 existing + 34 new: score maths,
  combo cap/streak/reset, dropped scoring, star boundaries, win +
  bonus + signal, last-shot win, shots-out lose, danger lose,
  danger-pop win priority, swap free, cancel costs no shot, no
  double-spend mid-flight, queue redraw, all 5 levels start).
  Headless import + main run pass; screenshot rendered and checked.
- Not yet verified on the owner's PC or phone. Phase 1 phone check
  pending; feel, danger-line position and difficulty untested.

## Task 1.4 notes (2026-12-29)
- `scripts/core/match_resolver.gd`: pure core, no UI. Connected
  same-colour group from the landed cell (BFS, chain order = distance
  from landed cell), pops at 3+, then bubbles with no neighbour path
  to ceiling row 0 drop. No cascade: a drop never triggers a new
  match; only the landed bubble starts a pop. Returns popped/dropped
  cells + parallel colours for scoring (1.5) and animation. Pop chain
  delay constant 40 ms per docs.
- `scripts/game/game_board.gd`: after snap, resolves match/drop,
  signals `bubbles_popped` / `bubbles_dropped`, placeholder pop
  animation (scale up + fade, 40 ms stagger) and gravity fall off
  screen for dropped bubbles; input locked during the animation,
  next bubble drawn from remaining colours afterwards.
- Tests: 163 passed / 0 failed (136 existing + 27 new: exact 3 pops,
  2 does not, group of 5, hex connectivity across parity rows,
  non-neighbour diagonal, colour break, empty/invalid board, floating
  cluster drop, ceiling-connected stays, no cascade). Headless editor
  import and main-scene run pass; board screenshot rendered and
  checked visually on the agent machine.
- Not yet verified on the owner's PC or phone; pop/fall feel untested.

## Task 1.3 notes (2026-12-29)
- `scripts/core/trajectory.gd`: pure shot simulation, 8 px sub-steps,
  wall reflection, first bubble/ceiling contact, snap to nearest empty
  cell (row 0 for ceiling, empty neighbour for bubble). Angle clamped
  to +/-75 degrees from vertical; release below launcher cancels.
  Aim guide and real shot call the same `simulate()`; guide passes
  max_bounces = 2, shot is unlimited.
- `scripts/core/next_bubble_picker.gd`: next colour drawn only from
  colours present on the board, RNG seeded from the level seed.
- `scripts/game/game_board.gd` + `scenes/game/game.tscn` (now the main
  scene): placeholder circles with letters, launcher at (540, 1700),
  board origin (12, 120), drag aim with dotted guide, release to shoot
  animated at 2400 px/s along the simulated path, snap on landing,
  signals `shot_fired` / `bubble_landed`. No match/pop (1.4), no
  score/shots/win-lose (1.5). Geometry/speed provisional, tune at 1.5.
- `tools/capture_screenshot.gd`: Xvfb screenshot tool; task 1.3 board
  screenshot verified visually on the agent machine.
- Tests: 136 passed / 0 failed (91 from 1.2 + 45 new: ceiling snap,
  wall bounce, guide == shot path, guide 2-bounce limit, bubble
  contact snap, angle clamp, cancel zone, seeded picker). Headless
  editor import and main-scene run also pass.
- Not yet verified on the owner's PC or phone; drag feel untested.

## Task 1.2 notes (2026-12-29)
- `scripts/core/bubble_types.gd`: colour enum + level-file codes
  (R B G Y P O, `.` = empty).
- `scripts/core/hex_grid.gd`: pure grid logic. Vector2i(col, row), even
  rows 11 cells, odd rows 10 shifted half a diameter right, 96 px bubbles,
  parity-dependent neighbours, cell<->pixel conversion, storage,
  nearest-empty snap helpers, ceiling drop that shifts the board down
  without renumbering rows (parity preserved). No UI, no trajectory (1.3).
- `scripts/core/level_data.gd` + `scripts/core/level_loader.gd`: typed
  level data; JSON loader/validator with human-readable error list (row
  lengths by parity, colour codes, shots > 0, 3 ascending star thresholds,
  seed required, goal in clear/rescue/balloons/boss).
- `data/levels/level_001.json` .. `level_005.json`: hand-made world-1
  test levels, 5 starting rows, 3-4 colours, clear goal.
- `tests/run_tests.gd`: headless tests, 91 passed / 0 failed with
  `godot --headless --path . --script res://tests/run_tests.gd`
  (Godot 4.8 stable). Headless editor import and main-scene run also pass.
- Not yet verified on the owner's PC or phone.

## Task 1.1 notes
- `AGENTS.md` and `PROGRESS.md` were missing from `E:\BUBBLEPOP`; both were created from the rules in `docs/`.
- `docs/TASKS.md` previously marked tasks 1.2-1.5 and 2.1-2.3 as done, but no project/code existed in the folder. Those checkboxes were reset so progress matches reality; only 1.1 is checked.
- Godot version pinned: 4.8 stable. Renderer: Compatibility (for low-end phones; revisit after device testing).
- Working title "Bubble Sky" and package placeholder remain unconfirmed.
- Godot is not yet installed on the owner's PC (checked 2026-12-29). Project was validated headless with Godot 4.8 on the agent machine; see task report.

- v1.0.1 portrait fix: orientation=1 integer (string parsed as landscape), stretch keep_width, versionCode 2.
- v1.0.2 Design-1 3D home + popups (owner-approved references):
  procedural home art (tools/generate_home_3d.py), chunky glossy
  3D buttons/pills, extruded title, floating bubble cluster,
  drifting clouds, Play pulse, stagger pop-in, press squash;
  shared UiKit 3D popup panel (tan rim, depth slab, bunting,
  bounce pop-in/out, reduced-motion off) for pre-level/pause/
  win/lose/settings/shop/consent/howto; pre-level matches popup
  reference (Level + green number, goal pill, booster cards with
  check badge, purple watch-ad, grey Cancel); tofu coin glyph
  removed. Tests 639 passed. Signed APK Bubble-Sky_V1.0.2.apk
  (versionCode 3, same key, portrait). Motion verified in code +
  settled screenshots only; on-phone motion feel pending owner.
- v1.0.3 home 37-error fix (owner order "just fix 37 error
  directly", 2026-12-30): white labelled Coins/Lives pills (big
  plus only for coins, FULL badge when lives full, refill
  countdown caption), bunting/clipped islands/foreground clouds
  removed, centred title with nothing over the letters, five
  whole labelled daytime bubbles in one row, real World/Level/
  stars/progress card from save + worlds.json, single
  "Play Level N" primary (Continue duplicate removed), World Map
  secondary + quiet white Shop/Settings/How to Play with one
  navy icon style, booster tiles with icon+name+count badge
  (tap opens Shop), version footer removed from home (still in
  Settings), hills/trees filling the bottom, tall 1080x2400
  background never cropped. Art: tools/generate_home_v103.py.
  Version 1.0.3 / code 4 on every surface; updater prefers
  BubbleSky-v*.apk. Tests 645 passed. Home screenshots verified
  at 1080x1920 and 1080x2400 (staged progress). Unsigned APK
  exported via template route on the Hanuman VM and verified
  (package/version/zipalign); same-key signing + GitHub
  push/release pending the keystore side (key not on that VM,
  binary art cannot go through the GitHub connector).
- v1.0.4 game-look fix (owner order, 30 Dec 2026): all 84
  phone-screenshot issues across gameplay/Settings/Shop/How to
  Play/World Map/Home fixed directly + animated Bubble Sky
  logo/loading splash (custom boot splash + splash scene,
  real threaded loading, reduced-motion fade). Chunky solid
  UiKit buttons, switch rows, title rows/Close X, invisible
  scrollbars, strong dim, viewport-centred popups. Version
  1.0.4 / code 5 on every surface. Tests 656 passed.
  Screenshots verified 1080x2400 + 1080x1920 (splash/home/
  gameplay/settings/shop/howto/map). Unsigned APK exported via
  template route (package/version verified); same-key signing +
  GitHub push/release pending the keystore side. Not
  phone-proven; owner device test pending.
- v1.0.5 owner fixes (30 Dec 2026): bubble-hit vibration
  restored/added (land 30ms, pop 35/55ms; v1.0.4 had no
  landing haptic, only 15ms pop), SFX pack v2 fresh-copied
  from zip + natural pitch/audible volume (pitch ladder and
  pitch-shifted click reuse removed), simple splash (one
  clean 3D logo + loading bar only), aim ghost removed,
  smoothed aim angle, exact swept trajectory (guide == shot,
  unlimited bounces, no 8px overshoot). Version 1.0.5 /
  code 6. Tests 672 passed. Signed with App-Keystores key
  (fingerprint matches v1.0.4). Not phone-proven.
- R1 reference-match in-level HUD (owner order 30 Dec 2026,
  plan R1-R5 approved one task at a time): dark navy header
  band, procedural hamburger menu button top-left (opens the
  pause popup), centre star pill (earned/pending stars), right
  score pill; both old HUD pill rows removed (level/coins/
  combo/star-bar/shots-in-row), shots count moved to a small
  indigo pill left of the launcher; aim guide changed from
  dots to one solid periwinkle arrow + V tip through the same
  TrajectoryScript.simulate() path; launcher simplified (cloud
  platform, red seat ring, tap ring, elastic bands removed,
  bubble scaled to 1.5) with two curved white swap arrows
  around the NEXT bubble; "NEXT ⇅ TAP" pill removed; DANGER
  line + tag now drawn only when a ceiling drop is within 2
  shots. tools/capture_screenshot.gd renders through a fixed
  1080x1920 SubViewport (desktop windows get clamped to the
  1080p screen) and gained an "aim" mode via
  debug_stage_aim(). Tests 672 passed; game/aim/rescue
  screenshots verified side-by-side against the reference
  captures. Not phone-proven; owner review pending.
- R2 level-start objective card (owner approval 30 Dec 2026):
  UiLogic.goal_card_title() gives the one-line uppercase title
  per goal ("POP ALL BUBBLES" / "RESCUE 3 FRIENDS" / "POP N
  BALLOONS" / "DEFEAT THE BOSS"); game_board draws the card at
  level start — white rounded panel (x85-995, y765-1240) with
  light-periwinkle rim, procedural 14-ray sunburst + white
  bloom + fixed sparkle dots, Fredoka-variation magenta title
  (rgb 193,0,216), seven glossy bubbles straddling the rim,
  0.26 s entrance pop (reduced-motion skips it); first tap in
  _unhandled_input dismisses it and flows into the aim gesture;
  status pill hidden while the card is up (special notes appear
  after dismissal); goal_instruction text no longer set at load.
  capture_screenshot.gd: "game"/"card" stage the card,
  "card_rescue" stages it on level 3, all other game modes
  dismiss it first. Tests 673 passed (new goal_card_title
  check). Screenshots R2-ours-card{,-rescue}.png, R2-ours-play/
  aim.png + two comparison JPGs in screenshots/. Uncommitted,
  owner review pending.
- R3 pause as side icon strip (owner approval 30 Dec 2026):
  replaced the centred "Paused" card with the reference layout —
  hamburger now toggles a left-edge vertical strip (5 square-ish
  3D buttons, 30px radius): green restart, blue settings, blue
  music (dims when off), blue how-to, blue exit-to-home. Icons
  are procedural/original (circular arrow, gear, beamed notes,
  question mark, door+arrow) — no font glyphs. No dim overlay;
  a transparent full-screen grabber resumes on tap outside the
  strip; hamburger also toggles closed. Settings grid and a short
  in-game how-to open as UiKit popups from the strip. Added
  capture modes pause/pause_settings/pause_help +
  debug_show_pause_panel(). Tests 674 passed (source check:
  _build_pause_strip present, no "Paused" string). Screenshots
  R3-ours-pause-{strip,settings,help}.png +
  R3-compare-strip-vs-ref.jpg in screenshots/. Uncommitted,
  owner review pending.
- R4 pre-level lives-ad row fix (owner approval 30 Dec 2026):
  root cause of "unlabeled purple watch-ad heart row" was the
  button being created with empty text and relying on a
  post-build CenteredLabel node-path refresh; fixed by giving
  the button a real default label ("Watch ad: +1 life") and
  storing the CenteredLabel ref (_prelevel_lives_ad_label),
  refreshed with a "(Test)" tag when ads are in test mode.
  Panel resize still hides the row when lives are full / ad
  unavailable. Added capture modes prelevel (drains 1 life so
  the row shows) and prelevel_full. Tests 674 passed.
  Screenshots R4-ours-prelevel-ad-row.png /
  R4-ours-prelevel-full-lives.png / R4-ours-prelevel-crop.png.
  Uncommitted, owner review pending.
- R5 light-blue theme + plain glossy world-tinted bubbles
  (owner approval 30 Dec 2026): replaced the 6 symbol bubble
  textures with original plain glossy procedural PNGs (no heart/
  drop/leaf/star icons) and reimported; added a very subtle
  per-world bubble tint in _draw_bubble/_draw_bubble_xy (color
  identity preserved) and a light per-world sky tint. In-level
  theme pass: sky lightened to airy blue gradient, removed the
  heavy playfield frame + in-field clouds + dot pattern, normal
  ceiling softened to a subtle line (ceiling-drop warning bar
  unchanged). CREDITS.md updated. Tests 674 passed.
  Screenshots R5-ours-{play,aim,rescue,level75,ceiling}.png +
  R5-compare-vs-ref.jpg. Uncommitted, owner review pending.
- 5.4 release prep started (30 Dec 2026): bumped version to
  v1.0.6 (versionCode 7) in project.godot, export_presets.cfg
  (AAB+APK), progress_store APP_VERSION, and version-pin tests;
  updated docs/RELEASE_5.4.md with current checklist/blockers.
  Tests 674 passed. NOT complete: signing keystore is outside
  repo (owner-only), signed AAB/APK not built, GitHub/Play
  upload + closed test (12 testers/14 days) are owner actions.
  R1-R5 code changes also remain uncommitted.
