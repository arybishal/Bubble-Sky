class_name UiLogic
extends RefCounted
## Pure UI-flow decisions for task 2.4 (HUD, popups, home): level
## unlocking, star progress, shots urgency, lose copy, safe-area
## insets and transition timing. No nodes, no drawing — screens
## ask here and render the answer, so every rule is unit-testable.
##
## Progression is sequential and in-memory only until the save
## system lands in task 3.4: level 1 is always unlocked, winning a
## level unlocks the next, stars keep the best result per level.

const TOTAL_LEVELS: int = 10 # fallback; real count is dynamic
# (LevelLoader.existing_level_ids, task 3.2) so new level files
# appear on Home without a code change.
const MIN_TOUCH_PX: float = 96.0 # docs: big touch targets
const SHOTS_LOW: int = 6
const SHOTS_CRITICAL: int = 3
const TRANSITION_SEC: float = 0.28
const TRANSITION_REDUCED_SEC: float = 0.05


## Level 1 always open; level N opens once N-1 is completed.
static func is_level_unlocked(level_id: int,
		highest_completed: int,
		total_levels: int = TOTAL_LEVELS) -> bool:
	if level_id < 1 or level_id > total_levels:
		return false
	return level_id <= highest_completed + 1


## Where the big Play button goes: the first uncompleted level,
## or the last level again once everything is completed.
static func play_target_level(highest_completed: int,
		total_levels: int = TOTAL_LEVELS) -> int:
	return clampi(highest_completed + 1, 1, total_levels)


## Record a win into a stars dictionary {level_id: best_stars}.
## Returns the updated highest_completed. Stars never go down.
static func record_win(stars_by_level: Dictionary, level_id: int,
		stars: int, highest_completed: int) -> int:
	var earned: int = clampi(stars, 0, 3)
	var previous: int = int(stars_by_level.get(level_id, 0))
	stars_by_level[level_id] = maxi(previous, earned)
	return maxi(highest_completed, level_id)


static func stars_for_level(stars_by_level: Dictionary,
		level_id: int) -> int:
	return clampi(int(stars_by_level.get(level_id, 0)), 0, 3)


## "★☆☆" style row for level buttons and popups.
static func star_row(stars: int) -> String:
	var earned: int = clampi(stars, 0, 3)
	return "★".repeat(earned) + "☆".repeat(3 - earned)


## ASCII star row for bulk UI (500 map nodes): "*" is in
## Fredoka, star glyphs are not (task 5.3 font-fallback cost).
static func star_row_ascii(stars: int) -> String:
	var earned: int = clampi(stars, 0, 3)
	return "*".repeat(earned) + "-".repeat(3 - earned)


## HUD star bar fill 0..1 toward the 3-star threshold.
static func star_progress(score: int, thresholds: Array) -> float:
	if thresholds.size() < 3 or int(thresholds[2]) <= 0:
		return 0.0
	return clampf(float(score) / float(int(thresholds[2])), 0.0, 1.0)


## Fraction along the bar where each star threshold sits (markers).
static func star_marker_fractions(thresholds: Array) -> Array[float]:
	var result: Array[float] = []
	if thresholds.size() < 3 or int(thresholds[2]) <= 0:
		return result
	for threshold in thresholds:
		result.append(clampf(
				float(int(threshold)) / float(int(thresholds[2])),
				0.0, 1.0))
	return result


## Points still needed for the next star, 0 when all 3 are earned.
static func points_to_next_star(score: int,
		thresholds: Array) -> int:
	for threshold in thresholds:
		if score < int(threshold):
			return int(threshold) - score
	return 0


## Shots counter urgency for HUD colour: normal / low / critical.
static func shots_urgency(shots_left: int) -> String:
	if shots_left <= SHOTS_CRITICAL:
		return "critical"
	if shots_left <= SHOTS_LOW:
		return "low"
	return "normal"


static func lose_title(reason: String) -> String:
	match reason:
		"shots_out":
			return "Out of Shots"
		"danger_line":
			return "Danger Line Crossed"
		_:
			return "Level Failed"


static func lose_tip(reason: String) -> String:
	match reason:
		"shots_out":
			return "Tip: drop big clusters from below — " \
					+ "dropped bubbles score double."
		"danger_line":
			return "Tip: clear the lowest bubbles first " \
					+ "to stay above the red line."
		_:
			return "Tip: tap the next bubble to swap colours."


## Safe-area insets (left, top, right, bottom) in viewport pixels,
## from the display safe rect in window pixels. Always at least
## `minimum` on every side so content never hugs the edge.
static func safe_insets(viewport_size: Vector2,
		window_size: Vector2, safe_rect: Rect2,
		minimum: float = 40.0) -> Vector4:
	if window_size.x <= 0.0 or window_size.y <= 0.0 \
			or safe_rect.size.x <= 0.0 or safe_rect.size.y <= 0.0:
		return Vector4(minimum, minimum, minimum, minimum)
	var scale_x: float = viewport_size.x / window_size.x
	var scale_y: float = viewport_size.y / window_size.y
	var left: float = safe_rect.position.x * scale_x
	var top: float = safe_rect.position.y * scale_y
	var right: float = viewport_size.x \
			- (safe_rect.position.x + safe_rect.size.x) * scale_x
	var bottom: float = viewport_size.y \
			- (safe_rect.position.y + safe_rect.size.y) * scale_y
	return Vector4(maxf(left, minimum), maxf(top, minimum),
			maxf(right, minimum), maxf(bottom, minimum))


static func transition_sec(reduced_motion: bool) -> float:
	return TRANSITION_REDUCED_SEC if reduced_motion \
			else TRANSITION_SEC


## Toggle button label, e.g. "Music: On".
static func toggle_label(name: String, enabled: bool) -> String:
	return "%s: %s" % [name, "On" if enabled else "Off"]


# --- Goals (task 3.1) -----------------------------------------------------
# Pure copy/icon decisions for goal HUD, Home buttons and popups.
# Icons are text glyphs (no new art assets); the board draws the
# matching procedural overlays (face / balloon / crown).

static func goal_icon(goal: String) -> String:
	match goal:
		"rescue":
			return "☺"
		"balloons":
			return "🎈"
		"boss":
			return "♛"
		_:
			return "●"


static func goal_label(goal: String) -> String:
	match goal:
		"rescue":
			return "Rescue"
		"balloons":
			return "Balloon" # singular fits Home buttons
		"boss":
			return "Boss"
		_:
			return "Clear"


## One-line instruction shown when a goal level starts.
static func goal_instruction(goal: String, total: int) -> String:
	match goal:
		"rescue":
			return "Rescue %d friends! Pop or drop their bubbles" % total
		"balloons":
			return "Pop or drop all %d target balloons!" % total
		"boss":
			return "Defeat the boss! Pop bubbles next to it (%d HP)" % total
		_:
			return "Clear every bubble!"


## R2 level-start objective card title (owner order 30 Dec 2026):
## one bold uppercase line in the reference's magenta card, e.g.
## "POP ALL BUBBLES" / "RESCUE 3 FRIENDS".
static func goal_card_title(goal: String, total: int) -> String:
	match goal:
		"rescue":
			return "RESCUE %d FRIENDS" % total
		"balloons":
			return "POP %d BALLOONS" % total
		"boss":
			return "DEFEAT THE BOSS"
		_:
			return "POP ALL BUBBLES"


## HUD counter text. Clear counts bubbles left; the others count
## progress toward the goal total.
static func goal_hud_text(goal: String, done: int, total: int,
		bubbles_left: int) -> String:
	match goal:
		"rescue":
			return "☺ Rescue %d/%d" % [done, total]
		"balloons":
			return "🎈 Balloons %d/%d" % [done, total]
		"boss":
			return "♛ Boss HP %d/%d" % [total - done, total]
		_:
			return "● Clear: %d left" % bubbles_left


static func goal_win_title(goal: String, level_id: int) -> String:
	match goal:
		"rescue":
			return "Everyone Rescued!"
		"balloons":
			return "All Balloons Popped!"
		"boss":
			return "Boss Defeated!"
		_:
			return "Level %d Complete!" % level_id


static func goal_lose_tip(goal: String, reason: String) -> String:
	match goal:
		"rescue":
			return "Tip: marked bubbles free their friend when they " \
					+ "pop OR drop — dropping the cluster counts."
		"balloons":
			return "Tip: you only need the marked balloons — " \
					+ "ignore the rest of the board."
		"boss":
			return "Tip: the boss takes 1 damage per shot when a " \
					+ "bubble next to it pops or drops."
		_:
			return lose_tip(reason)


# --- Specials + ceiling (task 3.2) --------------------------------
# Pure copy decisions; the board draws matching procedural
# overlays (stone grey, ice frost, chain links, hidden "?",
# bomb + timer, changer rainbow ring, portal swirl).

static func special_icon(type: String) -> String:
	match type:
		"stone": return "◆"
		"ice": return "❄"
		"chain": return "⛓"
		"hidden": return "?"
		"bomb_timer": return "💣"
		"changer": return "↻"
		"portal": return "◎"
		_: return "✦"


static func special_label(type: String) -> String:
	match type:
		"stone": return "Stone"
		"ice": return "Ice"
		"chain": return "Chain"
		"hidden": return "Hidden"
		"bomb_timer": return "Bomb"
		"changer": return "Changer"
		"portal": return "Portal"
		_: return "Special"


## Short tag for a Home level button: the first special mechanic
## (or ceiling) the level showcases, else its goal label.
static func level_tag(special_types: Array, ceiling_drop_every: int,
		goal: String) -> String:
	if not special_types.is_empty():
		return special_label(String(special_types[0]))
	if ceiling_drop_every > 0:
		return "Ceiling"
	return goal_label(goal)


## One-line special/ceiling instruction for level start, or "".
static func special_instruction(special_types: Array,
		ceiling_drop_every: int) -> String:
	var parts: Array[String] = []
	for type in special_types:
		match String(type):
			"stone":
				parts.append("Stone only drops when disconnected")
			"ice":
				parts.append("Pop next to ice to thaw it")
			"chain":
				parts.append("Pop next to a chain to unlock it")
			"hidden":
				parts.append("Land or pop next to ? to reveal it")
			"bomb_timer":
				parts.append("Bombs explode at 0 and clear a ring")
			"changer":
				parts.append("↻ bubbles change colour each shot")
			"portal":
				parts.append("Shoot a portal to exit its pair")
	if ceiling_drop_every > 0:
		parts.append("Ceiling drops every %d shots"
				% ceiling_drop_every)
	return " • ".join(parts)


## HUD ceiling warning. Empty when the ceiling never drops.
static func ceiling_hud_text(shots_until_drop: int) -> String:
	if shots_until_drop < 0:
		return ""
	if shots_until_drop == 1:
		return "⬇ Ceiling drops next shot!"
	return "⬇ Ceiling in %d" % shots_until_drop


## How-to-play lines explaining every special + the ceiling.
static func special_howto_lines() -> Array[String]:
	return [
		"◆ Stone never pops — drop it by disconnecting it.",
		"❄ Ice and ⛓ chain bubbles cannot match until a pop " \
				+ "next to them thaws / unlocks them.",
		"? Hidden bubbles reveal their colour when you land " \
				+ "or pop next to them.",
		"💣 Bomb timers tick down each shot. At 0 the bomb " \
				+ "explodes and clears its neighbours — no " \
				+ "instant lose, plan around the blast!",
		"↻ Changer bubbles cycle colour after every shot.",
		"◎ Shoot into a portal and your bubble exits the " \
				+ "paired portal in the same direction.",
		"⬇ On ceiling levels the whole board drops one row " \
				+ "every few shots — watch the warning and " \
				+ "keep bubbles above the red line.",
	]
