# Tasks

Do them in order. A phase ends only when its check passes and the owner approves.

## Phase 1: core prototype
- [x] 1.1 Project setup and folders
- [x] 1.2 Hex grid and level loader
- [x] 1.3 Aim, shoot, bounce, snap
- [x] 1.4 Match, pop, floating drop, with tests
- [x] 1.5 Shots, score, win and lose; 5 test levels
Check: 5 levels playable on a real phone.

## Phase 2: feel and UI
- [x] 2.1 Bubble art and theme
- [x] 2.2 Pop effects and animations
- [x] 2.3 Audio and vibration
- [x] 2.4 HUD, popups, home
Check: 10 levels fun for 3 people who did not build it.

## Phase 3: systems
- [x] 3.1 Goals and stars
- [x] 3.2 Special bubbles and ceiling
- [x] 3.3 Boosters, coins, lives
- [x] 3.4 World map, save, settings, shop UI
Check: every mechanic has a test level; progress survives restart.

## Phase 4: levels
- [x] 4.1 Validator and generator
- [x] 4.2 Bot and report
- [x] 4.3 Levels 1-100, playtest, tune
- [x] 4.4 Levels 101-500
Check: all 500 pass validator and bot.

## Phase 5: release
- [x] 5.1 Ads and purchases (test IDs first)
- [x] 5.2 Analytics, crash reports, consent, privacy policy
- [x] 5.3 Performance and bug fixing
- [ ] 5.4 Signed bundle, store listing, closed test (12+ testers for 14 days if a new personal account)

## Phase 6: reference-match look (owner order 30 Dec 2026)
Match the reference app "Bubble Shooter" screen by screen using
only our own original art. One R-task at a time: test +
screenshot, report, owner approval before the next.
- [x] R1 In-level HUD restructure: dark top band with hamburger
  top-left, star pill centre, score pill right; solid light-blue
  arrow aim guide (same simulate() as the shot); simplified
  launcher (no cloud platform, seat ring, tap ring or bands)
  with curved swap arrows around the NEXT bubble; small indigo
  shots pill by the launcher; the two old pill rows removed;
  DANGER line only when a ceiling drop is close
- [x] R2 Level-start objective card ("RESCUE 3 FRIENDS" style
  replacing the bottom hint pills): white sunburst card over
  the playfield with bold magenta uppercase title (goal-specific
  via UiLogic.goal_card_title), glossy bubbles overlapping the
  rim, entrance pop; first tap dismisses it and flows straight
  into aiming; status pill hidden while the card is up
- [x] R3 Pause as side icon strip: hamburger toggles a left-edge
  vertical strip of five icon buttons (restart, settings, music
  mute/unmute, how-to, home) over the live board with no dim;
  tap outside the strip resumes; settings/how-to open as panels
  from the strip (procedural icons, original art)
- [x] R4 Fix unlabeled purple watch-ad heart row + restyle the
  pre-level popup: lives-ad button now has a real default label
  ("Watch ad: +1 life", with Test tag in test mode) stored by
  ref (no fragile node-path-only refresh); row hides/resizes
  when lives are full or ad unavailable
- [x] R5 Light-blue theme with plain glossy world-tinted bubbles:
  replaced symbol bubble PNGs with original plain glossy
  procedural bubbles (no icons); lightened in-level sky to airy
  light-blue with subtle per-world tint; removed heavy frame /
  in-field clouds / dots; normal ceiling drawn as a subtle line
  (ceiling-drop warning bar kept). Owner review pending.
Check: side-by-side screenshots read as the same game as the
reference, and the headless test suite still passes. Owner review pending.
