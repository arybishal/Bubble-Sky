class_name GameSession
extends RefCounted
## Shots / score / combo / stars / win / lose state for one level
## attempt (task 1.5). Pure core logic: no UI calls; the game layer
## listens to the signals below and draws the HUD/panels.
##
## Rules (docs):
## - Limited shots per level; a shot is spent only when actually
##   fired, never on a cancelled drag (the UI simply does not call
##   begin_shot() for a cancel).
## - Score: popped bubble 10, dropped bubble 20, multiplied by the
##   combo multiplier, plus 100 per unused shot on a win.
## - Combo definition (docs did not pin this down): combo counts the
##   immediately preceding consecutive shots that popped. The first
##   popping shot scores at x1.0, the next consecutive popping shot
##   at x1.1, and so on: multiplier = 1 + 0.1 * combo, capped at x2
##   (combo capped at 10). A shot that does not pop resets combo to 0.
## - Win depends on the level goal (task 3.1, see GoalTracker):
##   clear = board empty; rescue/balloons = every marked bubble
##   popped or dropped; boss = HP reaches 0 from adjacent pops/drops.
##   Non-clear goals can win with bubbles still on the board. Stars
##   still come from score thresholds for every goal.
## - Lose: shots run out, or any remaining bubble sits in or below
##   DANGER_ROW after a landing resolves.
## - Priority when several happen on the same (e.g. last) shot:
##   win first -- if that shot completes the goal it is a win even with
##   0 shots left and even if the landed bubble crossed the danger
##   line before popping. Otherwise danger-line lose, then
##   shots-out lose.
## - Current/next queue: colours drawn only from colours present on
##   the board, seeded from the level seed. Tap-next swap is free and
##   unlimited. If a queued colour leaves the board (its last bubbles
##   popped/dropped) it is redrawn from the remaining colours.
##
## DANGER_ROW is provisional (docs gave no position): with board
## origin y=200 and row height ~83 px the line sits at y~1364,
## leaving room above the launcher at y=1700. Tune after phone
## playtesting.
##
## Specials + ceiling (task 3.2, rules in SpecialBubbles): one
## shot resolves in this order — match/pop/drop (unmatchable
## specials excluded), adjacent-pop effects (ice thaw / chain
## unlock / hidden reveal), bomb timers tick + explosions +
## follow-up drops, changers cycle, then the descending ceiling
## drops if due (every level.ceiling_drop_every shots, parity
## preserved by HexGrid.drop_ceiling). The danger line is fixed
## on screen: a bubble crosses it when row + ceiling_drops
## reaches DANGER_ROW. Win still beats danger/shots-out, and the
## ceiling does not drop on a winning shot.

signal score_changed(score: int)
signal shots_changed(shots_left: int)
signal combo_changed(combo: int)
signal queue_changed(current_color: int, next_color: int)
signal goal_changed(done: int, total: int)
signal ceiling_changed(drops: int, shots_until_drop: int)
signal level_won(stars: int, score: int)
signal level_lost(reason: String)
signal booster_changed(armed_booster: String)

const BubbleTypesScript := preload("res://scripts/core/bubble_types.gd")
const MatchResolverScript := preload(
		"res://scripts/core/match_resolver.gd")
const NextBubblePickerScript := preload(
		"res://scripts/core/next_bubble_picker.gd")
const GoalTrackerScript := preload("res://scripts/core/goal_tracker.gd")
const SpecialBubblesScript := preload(
		"res://scripts/core/special_bubbles.gd")

const SCORE_PER_POPPED: int = 10
const SCORE_PER_DROPPED: int = 20
const SCORE_PER_UNUSED_SHOT: int = 100
const COMBO_STEP: float = 0.1
const COMBO_MAX: int = 10 # 1 + 0.1 * 10 = x2.0 cap
const DANGER_ROW: int = 14

const STATE_PLAYING: String = "playing"
const STATE_WON: String = "won"
const STATE_LOST: String = "lost"
const LOSE_SHOTS_OUT: String = "shots_out"
const LOSE_DANGER_LINE: String = "danger_line"

var level: RefCounted
var grid: RefCounted
var goal_tracker: RefCounted # GoalTracker (task 3.1)
var specials: RefCounted # SpecialBubbles (task 3.2)
var shots_fired: int = 0
var board_origin: Vector2 = Vector2(12.0, 200.0) # before ceiling drops
var state: String = STATE_PLAYING
var lose_reason: String = ""
var score: int = 0
var shots_left: int = 0
var combo: int = 0
var stars: int = 0
var unused_shot_bonus: int = 0
var current_color: int = BubbleTypesScript.BubbleColor.EMPTY
var next_color: int = BubbleTypesScript.BubbleColor.EMPTY
## Booster armed for the next shot (task 3.3): "rainbow" or
## "fireball", "" when none. Bomb/extra-shots act immediately
## and are never armed. Economy (paying) lives in Economy;
## the session only applies the effect.
var armed_booster: String = ""

var _picker: RefCounted
var _shot_in_flight: bool = false
var _fired_color: int = BubbleTypesScript.BubbleColor.EMPTY
var _fired_booster: String = ""


## Start (or restart) an attempt. `board_origin` positions the grid
## for rendering; core maths does not depend on it.
func start(p_level: RefCounted, p_board_origin: Vector2) -> void:
	level = p_level
	grid = level.to_grid()
	goal_tracker = GoalTrackerScript.new(level)
	specials = SpecialBubblesScript.new(level)
	board_origin = p_board_origin
	grid.origin = p_board_origin
	shots_fired = 0
	_picker = NextBubblePickerScript.new(level.seed_value)
	state = STATE_PLAYING
	lose_reason = ""
	score = 0
	shots_left = level.shots
	combo = 0
	stars = 0
	unused_shot_bonus = 0
	_shot_in_flight = false
	_fired_color = BubbleTypesScript.BubbleColor.EMPTY
	_fired_booster = ""
	armed_booster = ""
	current_color = _picker.pick(grid)
	next_color = _picker.pick(grid)
	score_changed.emit(score)
	shots_changed.emit(shots_left)
	combo_changed.emit(combo)
	queue_changed.emit(current_color, next_color)
	var progress: Array[int] = goal_tracker.progress(grid)
	goal_changed.emit(progress[0], progress[1])
	ceiling_changed.emit(grid.ceiling_drops,
			shots_until_ceiling_drop())


func is_playing() -> bool:
	return state == STATE_PLAYING


func can_shoot() -> bool:
	return is_playing() and not _shot_in_flight and shots_left > 0 \
			and current_color != BubbleTypesScript.BubbleColor.EMPTY


## Spend one shot and return the colour being fired, or EMPTY if the
## shot may not be fired. Called only on a real release-to-shoot.
func begin_shot() -> int:
	if not can_shoot():
		return BubbleTypesScript.BubbleColor.EMPTY
	_fired_color = current_color
	_fired_booster = armed_booster
	armed_booster = ""
	booster_changed.emit(armed_booster)
	current_color = BubbleTypesScript.BubbleColor.EMPTY
	_shot_in_flight = true
	shots_left -= 1
	shots_fired += 1
	shots_changed.emit(shots_left)
	queue_changed.emit(current_color, next_color)
	return _fired_color


## Free, unlimited swap of current and next (tap next bubble).
func swap() -> bool:
	if not is_playing() or _shot_in_flight:
		return false
	if current_color == BubbleTypesScript.BubbleColor.EMPTY \
			or next_color == BubbleTypesScript.BubbleColor.EMPTY:
		return false
	var held: int = current_color
	current_color = next_color
	next_color = held
	queue_changed.emit(current_color, next_color)
	return true


## Arm a shot booster (rainbow/fireball) for the next shot.
## Payment already happened in Economy; arming itself is free.
func arm_booster(booster: String) -> bool:
	if booster not in ["rainbow", "fireball"]:
		return false
	if not is_playing() or _shot_in_flight or armed_booster != "":
		return false
	armed_booster = booster
	booster_changed.emit(armed_booster)
	return true


## Disarm before firing. Returns the booster given back (""
## when none was armed) so the caller can refund inventory.
func disarm_booster() -> String:
	var held: String = armed_booster
	armed_booster = ""
	if held != "":
		booster_changed.emit(armed_booster)
	return held


## Booster on the shot currently in flight ("" for normal).
func fired_booster() -> String:
	return _fired_booster


## +5 Shots booster: usable during play, and as a continue
## after a shots-out loss (same attempt, queue advances to the
## next bubble). It cannot revive a danger-line loss — extra
## shots do not move bubbles back above the line.
func add_extra_shots(amount: int = 5) -> bool:
	if amount <= 0 or state == STATE_WON or _shot_in_flight:
		return false
	if state == STATE_LOST and lose_reason != LOSE_SHOTS_OUT:
		return false
	var reviving: bool = state == STATE_LOST
	shots_left += amount
	shots_changed.emit(shots_left)
	if reviving:
		state = STATE_PLAYING
		lose_reason = ""
		_advance_queue()
	return true


## Land the fired bubble in `cell`, resolve match/drop, score it and
## settle win/lose. Returns the MatchResolver result plus:
##   score_delta, combo (after), state, stars, lose_reason,
##   exploded/exploded_colors (bomb blast, scored as pops),
##   thawed/unlocked/revealed/changer_cells, bomb_timers,
##   ceiling_dropped, ceiling_drops, shots_until_ceiling_drop,
##   special_kinds (cell -> type snapshot from before resolution)
func _empty_result() -> Dictionary:
	return {
		"ok": false,
		"booster": "",
		"matched": false,
		"popped": [] as Array[Vector2i],
		"popped_colors": [] as Array[int],
		"dropped": [] as Array[Vector2i],
		"dropped_colors": [] as Array[int],
		"exploded": [] as Array[Vector2i],
		"exploded_colors": [] as Array[int],
		"thawed": [] as Array[Vector2i],
		"unlocked": [] as Array[Vector2i],
		"revealed": [] as Array[Vector2i],
		"changer_cells": [] as Array[Vector2i],
		"bomb_timers": {},
		"ceiling_dropped": false,
		"ceiling_drops": grid.ceiling_drops if grid != null else 0,
		"shots_until_ceiling_drop": shots_until_ceiling_drop(),
		"special_kinds": {},
		"score_delta": 0,
		"goal_collected": [] as Array[Vector2i],
		"boss_damage": 0,
		"boss_hp_left": goal_tracker.boss_hp_left if goal_tracker != null else 0,
		"goal_done": 0,
		"goal_total": 0,
		"combo": combo,
		"state": state,
		"stars": stars,
		"lose_reason": lose_reason,
	}


func _protected_cells() -> Array:
	var protected: Array = goal_tracker.protected_cells()
	for portal_cell in specials.protected_cells():
		if not protected.has(portal_cell):
			protected.append(portal_cell)
	return protected


func land_bubble(cell: Vector2i) -> Dictionary:
	var result: Dictionary = _empty_result()
	if not _shot_in_flight or not grid.is_valid_cell(cell):
		return result
	_shot_in_flight = false
	result["ok"] = true
	result["booster"] = _fired_booster
	result["special_kinds"] = specials.kinds_snapshot()
	# Rainbow booster: wild bubble takes the colour whose
	# connected group through the landing cell is largest, so
	# it can bridge two same-colour groups into one match.
	var landed_color: int = _fired_color
	if _fired_booster == "rainbow":
		landed_color = _rainbow_colour_for(cell, _fired_color)
	grid.set_cell(cell, landed_color)
	_fired_color = BubbleTypesScript.BubbleColor.EMPTY
	_fired_booster = ""

	var protected: Array = _protected_cells()
	var resolved: Dictionary = MatchResolverScript.resolve(
			grid, cell, protected, specials.unmatchable_cells())
	for key in resolved.keys():
		result[key] = resolved[key]
	specials.prune(result["popped"] + result["dropped"])
	return _finish_resolution(result, cell, true)


## Shared resolution tail for a landed shot, a fireball shot
## and a bomb booster: adjacent-pop effects, bomb timers /
## changers / ceiling (fired shots only — the bomb booster is
## not a shot), scoring/combo, goal, settle win/lose, queue.
func _finish_resolution(result: Dictionary,
		landed_cell: Vector2i, is_shot: bool) -> Dictionary:
	# Adjacent-pop effects: ice thaws, chain unlocks, hidden
	# reveals (hidden also reveals on an adjacent landing).
	var effects: Dictionary = specials.apply_adjacent_effects(
			grid, result["popped"], landed_cell)
	result["thawed"] = effects["thawed"]
	result["unlocked"] = effects["unlocked"]
	result["revealed"] = effects["revealed"]

	# Bomb timers tick once per fired shot; explosions clear a
	# radius and drop whatever is left floating. No instant lose.
	if is_shot:
		var blast: Dictionary = specials.tick_bombs(
				grid, goal_tracker.protected_cells())
		result["exploded"] = blast["exploded"]
		result["exploded_colors"] = blast["exploded_colors"]
		result["bomb_timers"] = blast["timers"]
		if not blast["dropped"].is_empty():
			var dropped: Array[Vector2i] = result["dropped"]
			var dropped_colors: Array[int] = \
					result["dropped_colors"]
			dropped.append_array(blast["dropped"])
			dropped_colors.append_array(blast["dropped_colors"])
			result["dropped"] = dropped
			result["dropped_colors"] = dropped_colors
		# Changers cycle after every fired shot.
		result["changer_cells"] = specials.cycle_changers(
				grid, level.colours_used())

	# Score with the combo built by previous consecutive popping
	# shots, then update the streak. Exploded bubbles score as
	# pops; every drop (match or blast) scores as a drop.
	var popped_count: int = result["popped"].size() \
			+ result["exploded"].size()
	var dropped_count: int = result["dropped"].size()
	var delta: int = score_for(popped_count, dropped_count, combo)
	if popped_count > 0:
		combo = mini(combo + 1, COMBO_MAX)
	else:
		combo = 0
	if delta > 0:
		score += delta
		score_changed.emit(score)
	combo_changed.emit(combo)
	result["score_delta"] = delta
	result["combo"] = combo

	# Goal progress from this resolution (task 3.1). Blast cells
	# count like pops for rescue/balloons/boss adjacency.
	var goal_popped: Array = result["popped"].duplicate()
	goal_popped.append_array(result["exploded"])
	var goal_result: Dictionary = goal_tracker.apply_resolution(
			goal_popped, result["dropped"], grid)
	result["goal_collected"] = goal_result["collected"]
	result["boss_damage"] = goal_result["boss_damage"]
	result["boss_hp_left"] = goal_result["boss_hp_left"]
	var progress: Array[int] = goal_tracker.progress(grid)
	result["goal_done"] = progress[0]
	result["goal_total"] = progress[1]
	goal_changed.emit(progress[0], progress[1])

	# Descending ceiling drops after the shot resolves, unless
	# that shot just won the level.
	if is_shot and level.ceiling_drop_every > 0 \
			and shots_fired % level.ceiling_drop_every == 0 \
			and not goal_tracker.is_complete(grid):
		grid.drop_ceiling()
		result["ceiling_dropped"] = true
	result["ceiling_drops"] = grid.ceiling_drops
	result["shots_until_ceiling_drop"] = shots_until_ceiling_drop()
	ceiling_changed.emit(grid.ceiling_drops,
			shots_until_ceiling_drop())

	_settle_end_state()
	result["state"] = state
	result["stars"] = stars
	result["lose_reason"] = lose_reason

	if is_playing():
		if is_shot:
			_advance_queue()
		else:
			_refresh_queue_colours()
	return result


## Rainbow wild colour: the board colour whose connected group
## through the landing cell would be largest (bridging counts).
## Falls back to the fired colour on an empty board.
func _rainbow_colour_for(cell: Vector2i, fallback: int) -> int:
	var best_color: int = fallback
	var best_size: int = 0
	for colour in grid.colours_present():
		grid.set_cell(cell, colour)
		var group: Array[Vector2i] = \
				MatchResolverScript.connected_group(
						grid, cell, specials.unmatchable_cells())
		if group.size() > best_size:
			best_size = group.size()
			best_color = colour
	grid.clear_cell(cell)
	return best_color


## Bomb booster: explode the tapped bubble and its neighbours
## (hex radius 1). Stone/ice/chain/hidden/changer/bomb-timer
## bubbles are destroyed (a caught bomb-timer does not chain);
## boss and portals survive, boss takes goal damage from the
## adjacent pops. Floating bubbles then drop. Not a shot: no
## shot spent, bomb timers/changers/ceiling do not tick.
## Payment already happened in Economy.
func apply_bomb_booster(cell: Vector2i) -> Dictionary:
	var result: Dictionary = _empty_result()
	result["booster"] = "bomb"
	if not is_playing() or _shot_in_flight \
			or not grid.is_valid_cell(cell) \
			or not grid.is_occupied(cell):
		return result
	var protected: Array = _protected_cells()
	if protected.has(cell):
		return result
	result["ok"] = true
	result["matched"] = true
	result["special_kinds"] = specials.kinds_snapshot()
	var targets: Array[Vector2i] = [cell]
	for neighbour in grid.neighbours(cell):
		if grid.is_occupied(neighbour) \
				and not protected.has(neighbour):
			targets.append(neighbour)
	var popped: Array[Vector2i] = []
	var popped_colors: Array[int] = []
	for target in targets:
		popped.append(target)
		popped_colors.append(grid.get_cell(target))
		grid.clear_cell(target)
	result["popped"] = popped
	result["popped_colors"] = popped_colors
	var dropped: Array[Vector2i] = \
			MatchResolverScript.floating_cells(grid, protected)
	var dropped_colors: Array[int] = []
	for drop_cell in dropped:
		dropped_colors.append(grid.get_cell(drop_cell))
		grid.clear_cell(drop_cell)
	result["dropped"] = dropped
	result["dropped_colors"] = dropped_colors
	specials.prune(popped + dropped)
	return _finish_resolution(result, Vector2i(-1, -1), false)


## Fireball booster shot: destroy every bubble whose centre is
## within FIREBALL_RADIUS_FACTOR diameters of the flight path
## (portal jump segments excluded), then floating bubbles
## drop. Boss/portals survive (boss takes goal damage). This
## IS a fired shot: bomb timers, changers and the ceiling tick
## via the shared resolution tail.
const FIREBALL_RADIUS_FACTOR: float = 0.68

func apply_fireball(points: PackedVector2Array,
		teleport_segments: Array = []) -> Dictionary:
	var result: Dictionary = _empty_result()
	result["booster"] = "fireball"
	if not _shot_in_flight or _fired_booster != "fireball" \
			or points.size() < 2:
		return result
	_shot_in_flight = false
	_fired_color = BubbleTypesScript.BubbleColor.EMPTY
	_fired_booster = ""
	result["ok"] = true
	result["matched"] = true
	result["special_kinds"] = specials.kinds_snapshot()
	var protected: Array = _protected_cells()
	var reach: float = grid.diameter * FIREBALL_RADIUS_FACTOR
	var popped: Array[Vector2i] = []
	var popped_colors: Array[int] = []
	for cell in grid.occupied_cells():
		if protected.has(cell):
			continue
		if _distance_to_path(grid.cell_center(cell), points,
				teleport_segments) <= reach:
			popped.append(cell)
			popped_colors.append(grid.get_cell(cell))
	for cell in popped:
		grid.clear_cell(cell)
	result["popped"] = popped
	result["popped_colors"] = popped_colors
	var dropped: Array[Vector2i] = \
			MatchResolverScript.floating_cells(grid, protected)
	var dropped_colors: Array[int] = []
	for drop_cell in dropped:
		dropped_colors.append(grid.get_cell(drop_cell))
		grid.clear_cell(drop_cell)
	result["dropped"] = dropped
	result["dropped_colors"] = dropped_colors
	specials.prune(popped + dropped)
	return _finish_resolution(result, Vector2i(-1, -1), true)


static func _distance_to_path(point: Vector2,
		points: PackedVector2Array,
		teleport_segments: Array) -> float:
	var best: float = INF
	for i in range(1, points.size()):
		if teleport_segments.has(i):
			continue
		var a: Vector2 = points[i - 1]
		var b: Vector2 = points[i]
		var ab: Vector2 = b - a
		var length_sq: float = ab.length_squared()
		var t: float = 0.0
		if length_sq > 0.0:
			t = clampf((point - a).dot(ab) / length_sq, 0.0, 1.0)
		best = minf(best, point.distance_to(a + ab * t))
	return best


## After a non-shot resolution (bomb booster) the queue does
## not advance, but a queued colour that just left the board
## is redrawn so it stays matchable.
func _refresh_queue_colours() -> void:
	var present: Array[int] = grid.colours_present()
	if present.is_empty():
		return
	if not present.has(current_color):
		current_color = _picker.pick(grid)
	if not present.has(next_color):
		next_color = _picker.pick(grid)
	queue_changed.emit(current_color, next_color)


## Shots remaining before the next ceiling drop, or -1 when this
## level's ceiling never drops. 1 means: the next fired shot
## drops the ceiling (HUD warning).
func shots_until_ceiling_drop() -> int:
	if level == null or level.ceiling_drop_every <= 0:
		return -1
	return level.ceiling_drop_every \
			- (shots_fired % level.ceiling_drop_every)


## Deep-enough copy for greedy-bot evaluation: same board,
## specials, goal and counters; queue/RNG are not shared.
func clone_for_evaluation() -> RefCounted:
	var copy: RefCounted = get_script().new()
	copy.level = level
	copy.grid = grid.clone_grid()
	copy.goal_tracker = goal_tracker.clone_tracker()
	copy.specials = specials.clone_tracker()
	copy.state = state
	copy.lose_reason = lose_reason
	copy.score = score
	copy.shots_left = shots_left
	copy.shots_fired = shots_fired
	copy.combo = combo
	copy.stars = stars
	copy.current_color = current_color
	copy.next_color = next_color
	copy.armed_booster = armed_booster
	copy.board_origin = board_origin
	copy._picker = NextBubblePickerScript.new(level.seed_value)
	return copy


func _settle_end_state() -> void:
	# Win first: completing the goal on the last shot is a win.
	if goal_tracker.is_complete(grid):
		state = STATE_WON
		unused_shot_bonus = shots_left * SCORE_PER_UNUSED_SHOT
		if unused_shot_bonus > 0:
			score += unused_shot_bonus
			score_changed.emit(score)
		stars = stars_for_score(score, level.star_thresholds)
		level_won.emit(stars, score)
		return
	if _crosses_danger_line():
		state = STATE_LOST
		lose_reason = LOSE_DANGER_LINE
		level_lost.emit(lose_reason)
		return
	if shots_left <= 0:
		state = STATE_LOST
		lose_reason = LOSE_SHOTS_OUT
		level_lost.emit(lose_reason)


func _crosses_danger_line() -> bool:
	# Ceiling drops move the board down without renumbering rows,
	# so the effective row includes the drops (task 3.2).
	for cell in grid.occupied_cells():
		if cell.y + grid.ceiling_drops >= DANGER_ROW:
			return true
	return false


## Pixel y of the danger line: fixed on screen from the original
## board origin, so a descending ceiling visibly approaches it.
func danger_line_y() -> float:
	return board_origin.y + float(DANGER_ROW) * grid.row_height()


func _advance_queue() -> void:
	current_color = next_color
	next_color = _picker.pick(grid)
	# A queued colour whose last bubbles just left the board is
	# redrawn so the player is never handed an unmatchable colour.
	var present: Array[int] = grid.colours_present()
	if not present.has(current_color):
		current_color = _picker.pick(grid)
	if not present.has(next_color):
		next_color = _picker.pick(grid)
	queue_changed.emit(current_color, next_color)


static func combo_multiplier(combo_value: int) -> float:
	return 1.0 + COMBO_STEP * float(clampi(combo_value, 0, COMBO_MAX))


static func score_for(popped: int, dropped: int, combo_value: int) -> int:
	var base: int = popped * SCORE_PER_POPPED \
			+ dropped * SCORE_PER_DROPPED
	return int(round(float(base) * combo_multiplier(combo_value)))


static func stars_for_score(score_value: int,
		thresholds: Array) -> int:
	var earned: int = 0
	for threshold in thresholds:
		if score_value >= int(threshold):
			earned += 1
	return earned
