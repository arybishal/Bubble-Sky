class_name LevelValidator
extends RefCounted
## Deep level validation (task 4.1), beyond LevelLoader's structural
## checks. Pure core: no UI, no file access.
##
## LevelLoader answers "is this JSON well-formed?"; this answers
## "is this a fair, winnable, campaign-legal level?":
## - every bubble connected to the ceiling row (no floating start)
## - colour count inside the world's range (data/worlds.json)
## - specials / descending ceiling only from their introduction
##   world onward (levels 1-10 are showcase levels and exempt,
##   see docs/LEVEL_GENERATION.md)
## - goal feasibility (targets collectable, boss damageable,
##   clear goal not blocked by a ceiling-anchored stone)
## - shots / star thresholds inside sane, achievable ranges
## - danger-line distance and ceiling-drop fairness
## - duplicate-board hash for batch checks
##
## Result: {"ok": bool, "errors": Array[String],
##          "warnings": Array[String], "stats": Dictionary}
## Errors must be fixed before a level ships; warnings are tuning
## smells a human may accept. Bot winnability is task 4.2, not here.

const HexGridScript := preload("res://scripts/core/hex_grid.gd")
const BubbleTypesScript := preload("res://scripts/core/bubble_types.gd")
const LevelLoaderScript := preload("res://scripts/core/level_loader.gd")

const TOTAL_LEVELS: int = 500
const LEVELS_PER_WORLD: int = 50
const TOTAL_WORLDS: int = 10
## Levels 1-10 showcase every goal/special/ceiling early (tasks
## 3.1-3.2) so players/testers see the mechanics; campaign
## introduction rules do not apply to them.
const SHOWCASE_MAX_LEVEL: int = 10
## Must match GameSession.DANGER_ROW (kept as a literal so the
## validator stays usable without a session).
const DANGER_ROW: int = 14
const MIN_ROWS: int = 3
const MAX_START_ROWS: int = 11

## Allowed distinct colour counts per world (data/worlds.json).
const WORLD_COLOUR_COUNTS: Dictionary = {
	1: [3, 4], 2: [4], 3: [4, 5], 4: [5], 5: [5],
	6: [5], 7: [5, 6], 8: [6], 9: [6], 10: [6],
}
## First world each special may appear in.
const SPECIAL_INTRO_WORLD: Dictionary = {
	"stone": 2, "ice": 3, "chain": 4, "hidden": 6,
	"bomb_timer": 7, "changer": 8, "portal": 9,
}
const CEILING_INTRO_WORLD: int = 5
## Colour specials that cannot match until unlocked/revealed.
const UNMATCHABLE_TYPES: Array[String] = ["ice", "chain", "hidden"]


static func world_for_level(level_id: int) -> int:
	if level_id < 1:
		return 1
	return mini(TOTAL_WORLDS, (level_id - 1) / LEVELS_PER_WORLD + 1)


static func is_showcase(level_id: int) -> bool:
	return level_id >= 1 and level_id <= SHOWCASE_MAX_LEVEL


## Validate a parsed LevelData (from LevelLoader.parse_level).
static func validate_level(level: RefCounted) -> Dictionary:
	var errors: Array[String] = []
	var warnings: Array[String] = []
	var stats: Dictionary = {}
	if level == null:
		errors.append("level is null (loader rejected it)")
		return _result(errors, warnings, stats)

	var showcase: bool = is_showcase(level.id)
	if level.id < 1 or level.id > TOTAL_LEVELS:
		errors.append("id %d outside campaign range 1..%d"
				% [level.id, TOTAL_LEVELS])
	var expected_world: int = world_for_level(level.id)
	if level.world != expected_world:
		errors.append("world %d does not match level %d (world %d)"
				% [level.world, level.id, expected_world])

	var grid: RefCounted = level.to_grid()
	var occupied: Array = grid.occupied_cells()
	var bubbles: int = occupied.size()
	var colours: Array = level.colours_used()
	var lowest_row: int = -1
	for cell in occupied:
		lowest_row = maxi(lowest_row, cell.y)
	stats["bubbles"] = bubbles
	stats["colours"] = colours.size()
	stats["rows"] = level.row_count()
	stats["lowest_row"] = lowest_row
	stats["specials"] = level.specials.size()
	stats["hash"] = board_hash(level)

	_check_shape(level, grid, occupied, lowest_row, errors, warnings)
	_check_colours(level, colours, showcase, errors, warnings)
	_check_specials(level, grid, showcase, errors, warnings)
	_check_goal(level, grid, errors, warnings)
	_check_shots_and_stars(level, bubbles, errors, warnings)
	_check_ceiling(level, lowest_row, showcase, errors, warnings)
	return _result(errors, warnings, stats)


## Validate a raw level dictionary: loader structure first, then deep.
static func validate_dict(data: Dictionary) -> Dictionary:
	var loader: RefCounted = LevelLoaderScript.new()
	var level: RefCounted = loader.parse_level(data)
	if level == null:
		var errors: Array[String] = []
		for message in loader.last_errors:
			errors.append(String(message))
		return _result(errors, [], {})
	return validate_level(level)


## Stable identity of a board layout: rows + specials (sorted).
## Goal/shots/stars/seed are tuning, not board identity, so two
## levels with the same layout hash equal even if tuned differently.
static func board_hash(level: RefCounted) -> String:
	var parts: Array[String] = []
	for row in level.rows:
		var text: String = ""
		for color in row:
			text += BubbleTypesScript.color_to_code(int(color))
		parts.append(text)
	var special_parts: Array[String] = []
	for entry in level.specials:
		var cell: Vector2i = entry["cell"]
		var part: String = "%s@%d,%d" % [String(entry["type"]),
				cell.x, cell.y]
		if String(entry["type"]) == "bomb_timer":
			part += "t%d" % int(entry["timer"])
		if String(entry["type"]) == "portal":
			var pair: Vector2i = entry["pair"]
			part += ">%d,%d" % [pair.x, pair.y]
		special_parts.append(part)
	special_parts.sort()
	return ("|".join(parts) + "#" + ";".join(special_parts)).md5_text()


## hash -> [level ids] for boards appearing more than once.
static func find_duplicates(levels: Array) -> Dictionary:
	var by_hash: Dictionary = {}
	for level in levels:
		if level == null:
			continue
		var hash_value: String = board_hash(level)
		if not by_hash.has(hash_value):
			by_hash[hash_value] = []
		by_hash[hash_value].append(level.id)
	var duplicates: Dictionary = {}
	for hash_value in by_hash.keys():
		if by_hash[hash_value].size() > 1:
			duplicates[hash_value] = by_hash[hash_value]
	return duplicates


static func _result(errors: Array, warnings: Array,
		stats: Dictionary) -> Dictionary:
	return {"ok": errors.is_empty(), "errors": errors,
			"warnings": warnings, "stats": stats}


static func _check_shape(level: RefCounted, grid: RefCounted,
		occupied: Array, lowest_row: int,
		errors: Array[String], warnings: Array[String]) -> void:
	if level.row_count() < MIN_ROWS:
		errors.append("only %d starting rows (min %d)"
				% [level.row_count(), MIN_ROWS])
	if level.row_count() > MAX_START_ROWS:
		errors.append("%d starting rows (max %d, danger row %d)"
				% [level.row_count(), MAX_START_ROWS, DANGER_ROW])
	if occupied.is_empty():
		errors.append("board has no bubbles")
		return
	# Trailing empty rows are dead weight in the file.
	var last_row: Array = level.rows[level.row_count() - 1]
	var last_has_bubble: bool = false
	for color in last_row:
		if int(color) != BubbleTypesScript.BubbleColor.EMPTY:
			last_has_bubble = true
	if not last_has_bubble:
		warnings.append("last row is empty")
	# Connectivity: BFS from every occupied ceiling-row cell.
	var reached: Dictionary = {}
	var queue: Array[Vector2i] = []
	for cell in occupied:
		if cell.y == 0:
			reached[cell] = true
			queue.append(cell)
	if queue.is_empty():
		errors.append("no bubble touches the ceiling row")
	while not queue.is_empty():
		var cell: Vector2i = queue.pop_back()
		for neighbour in grid.neighbours(cell):
			if grid.is_occupied(neighbour) \
					and not reached.has(neighbour):
				reached[neighbour] = true
				queue.append(neighbour)
	var floating: int = occupied.size() - reached.size()
	if floating > 0:
		errors.append("%d bubble(s) float with no path to the ceiling"
				% floating)
	# Danger distance at start.
	if lowest_row >= DANGER_ROW:
		errors.append("lowest bubble row %d is at/past danger row %d"
				% [lowest_row, DANGER_ROW])
	elif lowest_row >= DANGER_ROW - 3:
		warnings.append("lowest bubble row %d leaves only %d rows "
				% [lowest_row, DANGER_ROW - lowest_row]
				+ "before the danger line")


static func _check_colours(level: RefCounted, colours: Array,
		showcase: bool, errors: Array[String],
		warnings: Array[String]) -> void:
	if colours.size() < 2:
		errors.append("board uses %d colour(s); a level needs at "
				% colours.size() + "least 2")
	var allowed: Array = WORLD_COLOUR_COUNTS.get(level.world, [])
	if not showcase and not allowed.has(colours.size()):
		errors.append("%d colours, world %d allows %s"
				% [colours.size(), level.world, str(allowed)])
	var counts: Dictionary = {}
	var total: int = 0
	for row in level.rows:
		for color in row:
			if BubbleTypesScript.is_valid_color(int(color)):
				counts[int(color)] = int(counts.get(int(color), 0)) + 1
				total += 1
	for color in counts.keys():
		var count: int = int(counts[color])
		if count <= 2:
			warnings.append("colour %s appears only %d time(s); "
					% [BubbleTypesScript.color_name(color), count]
					+ "hard to pop, clogs the next-bubble pool")
		if total > 0 and float(count) / float(total) > 0.55:
			warnings.append("colour %s is %d%% of the board"
					% [BubbleTypesScript.color_name(color),
					int(round(100.0 * float(count) / float(total)))])


static func _check_specials(level: RefCounted, grid: RefCounted,
		showcase: bool, errors: Array[String],
		warnings: Array[String]) -> void:
	var bubbles: int = maxi(1, grid.bubble_count())
	if level.specials.size() > bubbles * 2 / 5:
		errors.append("%d specials on %d bubbles is over 40%%"
				% [level.specials.size(), bubbles])
	elif level.specials.size() > bubbles / 4:
		warnings.append("%d specials on %d bubbles is over 25%%"
				% [level.specials.size(), bubbles])
	for entry in level.specials:
		var type: String = String(entry["type"])
		var cell: Vector2i = entry["cell"]
		if not showcase:
			var intro: int = int(SPECIAL_INTRO_WORLD.get(type, 1))
			if level.world < intro:
				errors.append("%s at %s appears in world %d, "
						% [type, str(cell), level.world]
						+ "introduced in world %d" % intro)
		match type:
			"stone":
				# A stone anchored to the ceiling can never pop or
				# drop; on a clear goal that makes the level
				# unwinnable without a booster (banned by docs).
				if level.goal == "clear" and cell.y == 0:
					errors.append("stone at %s sits on the ceiling "
							% str(cell)
							+ "row of a clear level; it can never "
							+ "be removed")
			"ice", "chain", "hidden":
				if not _has_plain_colour_neighbour(level, grid, cell):
					warnings.append("%s at %s has no plain colour "
							% [type, str(cell)]
							+ "neighbour to unlock/reveal it")
			"bomb_timer":
				var timer: int = int(entry["timer"])
				if timer < 3:
					warnings.append("bomb_timer at %s explodes in "
							% str(cell) + "%d shot(s); very urgent"
							% timer)
				if timer > level.shots:
					warnings.append("bomb_timer at %s (timer %d) "
							% [str(cell), timer]
							+ "never explodes within %d shots"
							% level.shots)
			"portal":
				var pair: Vector2i = entry["pair"]
				if absi(pair.x - cell.x) + absi(pair.y - cell.y) <= 1:
					warnings.append("portal pair %s/%s is adjacent; "
							% [str(cell), str(pair)]
							+ "teleport gains nothing")


## True when a neighbour is a matchable colour bubble (not itself
## ice/chain/hidden, not stone/bomb/portal occupancy).
static func _has_plain_colour_neighbour(level: RefCounted,
		grid: RefCounted, cell: Vector2i) -> bool:
	var unmatchable: Dictionary = {}
	for entry in level.specials:
		if UNMATCHABLE_TYPES.has(String(entry["type"])):
			unmatchable[entry["cell"]] = true
	for neighbour in grid.neighbours(cell):
		if BubbleTypesScript.is_valid_color(grid.get_cell(neighbour)) \
				and not unmatchable.has(neighbour):
			return true
	return false


static func _check_goal(level: RefCounted, grid: RefCounted,
		errors: Array[String], warnings: Array[String]) -> void:
	match level.goal:
		"clear":
			var clearable: int = 0
			for cell in grid.occupied_cells():
				if grid.get_cell(cell) \
						!= BubbleTypesScript.BubbleColor.PORTAL:
					clearable += 1
			if clearable == 0:
				errors.append("clear goal but nothing clearable "
						+ "(only portals)")
		"rescue", "balloons":
			var targets: Array = level.goal_targets
			if level.goal == "rescue" and targets.size() > 6:
				warnings.append("rescue has %d targets (usual 2-6)"
						% targets.size())
			if level.goal == "balloons" and targets.size() > 8:
				warnings.append("balloons has %d targets (usual 3-8)"
						% targets.size())
			var colour_counts: Dictionary = {}
			for row in level.rows:
				for color in row:
					if BubbleTypesScript.is_valid_color(int(color)):
						colour_counts[int(color)] = \
								int(colour_counts.get(int(color), 0)) + 1
			for cell in targets:
				var color: int = grid.get_cell(cell)
				if int(colour_counts.get(color, 0)) < 3:
					warnings.append("target at %s: its colour "
							% str(cell)
							+ "appears <3 times, so it can only be "
							+ "collected by dropping")
		"boss":
			if level.boss_hp > level.shots:
				errors.append("boss hp %d exceeds %d shots; "
						% [level.boss_hp, level.shots]
						+ "unwinnable (max 1 damage per shot)")
			elif level.boss_hp * 2 > level.shots:
				warnings.append("boss hp %d needs damage on over "
						% level.boss_hp
						+ "half of %d shots" % level.shots)
			var occupied_neighbours: int = 0
			for neighbour in grid.neighbours(level.boss_cell):
				if grid.is_occupied(neighbour):
					occupied_neighbours += 1
			if occupied_neighbours == 0:
				errors.append("boss at %s has no occupied "
						% str(level.boss_cell)
						+ "neighbour; nothing can damage it")
			elif occupied_neighbours < 2:
				warnings.append("boss at %s has only %d occupied "
						% [str(level.boss_cell), occupied_neighbours]
						+ "neighbour(s) to damage it through")


static func _check_shots_and_stars(level: RefCounted, bubbles: int,
		errors: Array[String], warnings: Array[String]) -> void:
	# A perfect shot pops/drops at most ~15 bubbles in practice;
	# fewer shots than bubbles/15 cannot clear a clear-goal board.
	if level.goal == "clear" \
			and level.shots * 15 < bubbles:
		errors.append("%d shots cannot clear %d bubbles"
				% [level.shots, bubbles])
	if level.shots > bubbles:
		warnings.append("%d shots for %d bubbles is very generous"
				% [level.shots, bubbles])
	elif level.goal == "clear" and level.shots * 6 < bubbles:
		warnings.append("%d shots for %d bubbles is very tight"
				% [level.shots, bubbles])
	if level.star_thresholds.size() != 3:
		return # loader already reported this
	# Absolute ceiling: every bubble drops (20) + every shot unused
	# (100). Above that, 3 stars are mathematically impossible.
	var absolute_max: int = bubbles * 20 + level.shots * 100
	# Realistic good-play estimate (see docs/LEVEL_GENERATION.md):
	# ~12 pts/bubble with combo, ~50 pts/shot of unused-shot bonus.
	var estimate: int = bubbles * 12 + level.shots * 50
	var star1: int = level.star_thresholds[0]
	var star2: int = level.star_thresholds[1]
	var star3: int = level.star_thresholds[2]
	if star3 > absolute_max:
		errors.append("3-star threshold %d exceeds maximum "
				% star3 + "possible score %d" % absolute_max)
	elif star3 > estimate:
		warnings.append("3-star threshold %d above estimated "
				% star3 + "good-play score %d" % estimate)
	if star1 > int(estimate * 0.6):
		warnings.append("1-star threshold %d is over 60%% of "
				% star1 + "estimated score %d" % estimate)
	if star2 - star1 < 100 or star3 - star2 < 100:
		warnings.append("star thresholds %s are cramped (<100 apart)"
				% str(level.star_thresholds))


static func _check_ceiling(level: RefCounted, lowest_row: int,
		showcase: bool, errors: Array[String],
		warnings: Array[String]) -> void:
	var every: int = level.ceiling_drop_every
	if every == 0:
		return
	if not showcase and level.world < CEILING_INTRO_WORLD:
		errors.append("descending ceiling in world %d, introduced "
				% level.world + "in world %d" % CEILING_INTRO_WORLD)
	if every < 3:
		errors.append("ceiling drops every %d shots; minimum fair "
				% every + "cadence is 3")
	# Worst case: player uses every shot; the winning shot does not
	# drop the ceiling, so drops = floor((shots - 1) / every).
	var drops: int = (level.shots - 1) / every
	if lowest_row + drops >= DANGER_ROW:
		warnings.append("ceiling drops %d times over %d shots; "
				% [drops, level.shots]
				+ "lowest row %d would reach danger row %d "
				% [lowest_row, DANGER_ROW]
				+ "unless bubbles are cleared first")
