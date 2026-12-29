class_name LevelLoader
extends RefCounted
## Loads and validates level JSON from data/levels/ (task 1.2).
##
## Level JSON format:
## {
##   "id": 1, "world": 1, "goal": "clear", "shots": 20,
##   "star_thresholds": [300, 600, 900], "seed": 1001,
##   "rows": ["RRBBGGYYRRB", "RRBBGGYYRR", ...]  // 11/10 chars, '.' = empty
## }
## Colour codes: R B G Y P O (see BubbleTypes).
## Goals (task 3.1): "goal" plus optional "goal_params":
##   clear:    no goal_params.
##   rescue:   {"targets": [[col, row], ...]} character bubbles.
##   balloons: {"targets": [[col, row], ...]} target balloons.
##   boss:     {"cell": [col, row], "hp": 1..20} boss bubble.
## Marked cells must hold a bubble in "rows". See GoalTracker for
## the exact win rules.
## Specials (task 3.2): optional "specials" overlay array and
## "ceiling_drop_every" (0 = never, else 2..20 shots per drop).
##   {"cell": [c, r], "type": "stone"|"ice"|"chain"|"hidden"|
##    "changer"} / bomb adds "timer": 1..10 / portal adds
##    "pair": [c, r] and needs a reciprocal portal entry.
## Colour specials (ice/chain/hidden/changer) must sit on a colour
## code; stone/bomb_timer/portal must sit on '.'. See
## SpecialBubbles + docs/SPECIALS_AND_CEILING.md for the rules.
##
## Validation returns a list of human-readable errors; an empty list means
## valid. No UI calls: callers decide how to present errors.

const HexGridScript := preload("res://scripts/core/hex_grid.gd")
const LevelDataScript := preload("res://scripts/core/level_data.gd")
const BubbleTypesScript := preload("res://scripts/core/bubble_types.gd")
const SpecialBubblesScript := preload(
		"res://scripts/core/special_bubbles.gd")

const LEVELS_DIR: String = "res://data/levels"
const MAX_WORLD: int = 10
const MAX_GOAL_TARGETS: int = 20
const MAX_BOSS_HP: int = 20
const MAX_SPECIALS: int = 60
const MIN_CEILING_DROP_EVERY: int = 2
const MAX_CEILING_DROP_EVERY: int = 20

var last_errors: Array[String] = []


func level_path(level_id: int) -> String:
	return "%s/level_%03d.json" % [LEVELS_DIR, level_id]


## Ids of level files that exist today, sorted. Home/game use this
## so new levels appear without a code change (task 3.2; the real
## world map is 3.4).
func existing_level_ids() -> Array[int]:
	var ids: Array[int] = []
	var dir: DirAccess = DirAccess.open(LEVELS_DIR)
	if dir == null:
		return ids
	for file_name in dir.get_files():
		if file_name.begins_with("level_") \
				and file_name.ends_with(".json"):
			var digits: String = file_name.trim_prefix("level_") \
					.trim_suffix(".json")
			if digits.is_valid_int():
				ids.append(int(digits))
	ids.sort()
	return ids


## Load by id from data/levels/. Returns LevelData or null (see last_errors).
func load_level_by_id(level_id: int) -> RefCounted:
	return load_level(level_path(level_id))


func load_level(path: String) -> RefCounted:
	last_errors = []
	if not FileAccess.file_exists(path):
		last_errors.append("Level file not found: %s" % path)
		return null
	var text: String = FileAccess.get_file_as_string(path)
	var parsed: Variant = JSON.parse_string(text)
	if typeof(parsed) != TYPE_DICTIONARY:
		last_errors.append("Level file is not a JSON object: %s" % path)
		return null
	return parse_level(parsed)


## Validate + build from an already-parsed dictionary.
## Returns LevelData or null (see last_errors).
func parse_level(data: Dictionary) -> RefCounted:
	last_errors = validate(data)
	if not last_errors.is_empty():
		return null
	var level: RefCounted = LevelDataScript.new()
	level.id = _as_int(data["id"])
	level.world = _as_int(data["world"])
	level.goal = String(data["goal"])
	level.shots = _as_int(data["shots"])
	level.seed_value = _as_int(data["seed"])
	for threshold in data["star_thresholds"]:
		level.star_thresholds.append(_as_int(threshold))
	for row_text in data["rows"]:
		var row: Array[int] = []
		var text: String = String(row_text)
		for i in range(text.length()):
			row.append(BubbleTypesScript.code_to_color(text[i]))
		level.rows.append(row)
	var params: Dictionary = data.get("goal_params", {})
	level.goal_params = params.duplicate(true)
	if level.goal == LevelDataScript.GOAL_RESCUE \
			or level.goal == LevelDataScript.GOAL_BALLOONS:
		for entry in params.get("targets", []):
			level.goal_targets.append(
					Vector2i(_as_int(entry[0]), _as_int(entry[1])))
	elif level.goal == LevelDataScript.GOAL_BOSS:
		var cell: Array = params.get("cell", [-1, -1])
		level.boss_cell = Vector2i(_as_int(cell[0]), _as_int(cell[1]))
		level.boss_hp = _as_int(params.get("hp", 0))
	level.ceiling_drop_every = _as_int(data.get("ceiling_drop_every", 0))
	for entry in data.get("specials", []):
		var normalised: Dictionary = {
			"cell": _as_cell(entry.get("cell", null)),
			"type": String(entry.get("type", "")),
			"timer": _as_int(entry.get("timer", 0)),
			"pair": _as_cell(entry.get("pair", null)),
		}
		level.specials.append(normalised)
	return level


func validate(data: Dictionary) -> Array[String]:
	var errors: Array[String] = []

	for field in ["id", "world", "goal", "shots", "star_thresholds",
			"seed", "rows"]:
		if not data.has(field):
			errors.append("Missing required field: %s" % field)
	if not errors.is_empty():
		return errors

	if not _is_int_like(data["id"]) or _as_int(data["id"]) <= 0:
		errors.append("id must be a positive integer")
	if not _is_int_like(data["world"]) \
			or _as_int(data["world"]) < 1 \
			or _as_int(data["world"]) > MAX_WORLD:
		errors.append("world must be an integer from 1 to %d" % MAX_WORLD)
	if typeof(data["goal"]) != TYPE_STRING \
			or not LevelDataScript.VALID_GOALS.has(String(data["goal"])):
		errors.append("goal must be one of: %s"
				% ", ".join(LevelDataScript.VALID_GOALS))
	if not _is_int_like(data["shots"]) or _as_int(data["shots"]) <= 0:
		errors.append("shots must be a positive integer")
	if not _is_int_like(data["seed"]):
		errors.append("seed must be an integer")

	_validate_stars(data["star_thresholds"], errors)
	_validate_rows(data["rows"], errors, data.get("specials", []))
	_validate_goal_params(data, errors)
	_validate_specials(data, errors)
	var ceiling: Variant = data.get("ceiling_drop_every", 0)
	if not _is_int_like(ceiling) or (_as_int(ceiling) != 0
			and (_as_int(ceiling) < MIN_CEILING_DROP_EVERY
					or _as_int(ceiling) > MAX_CEILING_DROP_EVERY)):
		errors.append("ceiling_drop_every must be 0 or %d..%d"
				% [MIN_CEILING_DROP_EVERY, MAX_CEILING_DROP_EVERY])
	return errors


func _validate_stars(value: Variant, errors: Array[String]) -> void:
	if typeof(value) != TYPE_ARRAY or value.size() != 3:
		errors.append("star_thresholds must be an array of exactly 3 numbers")
		return
	var previous: int = 0
	for i in range(3):
		if not _is_int_like(value[i]) or _as_int(value[i]) <= 0:
			errors.append("star_thresholds[%d] must be a positive integer" % i)
			return
		if _as_int(value[i]) <= previous:
			errors.append("star_thresholds must be strictly ascending")
			return
		previous = _as_int(value[i])


func _validate_rows(value: Variant, errors: Array[String],
		specials: Variant = []) -> void:
	if typeof(value) != TYPE_ARRAY or value.is_empty():
		errors.append("rows must be a non-empty array of strings")
		return
	var bubbles: int = 0
	for row_index in range(value.size()):
		if typeof(value[row_index]) != TYPE_STRING:
			errors.append("rows[%d] must be a string" % row_index)
			continue
		var text: String = String(value[row_index])
		var expected: int = HexGridScript.row_width_for(row_index)
		if text.length() != expected:
			errors.append("rows[%d] has length %d, expected %d (%s row)"
					% [row_index, text.length(), expected,
					"even" if row_index % 2 == 0 else "odd"])
			continue
		for i in range(text.length()):
			var code: String = text[i]
			if not BubbleTypesScript.is_valid_code(code):
				errors.append(
						"rows[%d] has invalid colour code '%s' at col %d"
						% [row_index, code, i])
			elif BubbleTypesScript.is_colour_code(code):
				bubbles += 1
	if bubbles == 0 and errors.is_empty():
		# Stone/bomb/portal occupancy also fills the board (3.2).
		var occupancy: int = 0
		if typeof(specials) == TYPE_ARRAY:
			for entry in specials:
				if typeof(entry) == TYPE_DICTIONARY and String(
						entry.get("type", "")) in [
						"stone", "bomb_timer", "portal"]:
					occupancy += 1
		if occupancy == 0:
			errors.append("rows contain no bubbles")


## Goal parameters must match the goal type and point at bubbles
## that exist in rows (task 3.1).
func _validate_goal_params(data: Dictionary, errors: Array[String]) -> void:
	var goal: String = String(data.get("goal", ""))
	if not LevelDataScript.VALID_GOALS.has(goal):
		return # goal error already reported
	var params: Variant = data.get("goal_params", {})
	if typeof(params) != TYPE_DICTIONARY:
		errors.append("goal_params must be an object")
		return
	var rows: Variant = data.get("rows", [])
	match goal:
		LevelDataScript.GOAL_CLEAR:
			if not params.is_empty():
				errors.append("clear goal takes no goal_params")
		LevelDataScript.GOAL_RESCUE, LevelDataScript.GOAL_BALLOONS:
			for key in params.keys():
				if key != "targets":
					errors.append(
							"unknown goal_params key for %s: %s"
								% [goal, String(key)])
			_validate_targets(params.get("targets", null), rows, errors)
		LevelDataScript.GOAL_BOSS:
			for key in params.keys():
				if key != "cell" and key != "hp":
					errors.append(
							"unknown goal_params key for boss: %s"
								% String(key))
			var cell: Variant = _as_cell(params.get("cell", null))
			if cell == Vector2i(-1, -1):
				errors.append(
						"boss goal_params.cell must be [col, row]")
			elif not _cell_has_bubble(rows, cell):
				errors.append(
						"boss cell %s holds no bubble" % str(cell))
			var hp: Variant = params.get("hp", null)
			if not _is_int_like(hp) or _as_int(hp) < 1 \
					or _as_int(hp) > MAX_BOSS_HP:
				errors.append("boss hp must be an integer from 1 to %d"
						% MAX_BOSS_HP)


func _validate_targets(value: Variant, rows: Variant,
		errors: Array[String]) -> void:
	if typeof(value) != TYPE_ARRAY or value.is_empty():
		errors.append(
				"goal_params.targets must be a non-empty array of [col, row]")
		return
	if value.size() > MAX_GOAL_TARGETS:
		errors.append("goal_params.targets has more than %d entries"
				% MAX_GOAL_TARGETS)
	var seen: Dictionary = {}
	for entry in value:
		var cell: Vector2i = _as_cell(entry)
		if cell == Vector2i(-1, -1):
			errors.append("goal target %s is not [col, row]" % str(entry))
			continue
		if seen.has(cell):
			errors.append("duplicate goal target %s" % str(cell))
			continue
		seen[cell] = true
		if not _cell_has_bubble(rows, cell):
			errors.append("goal target %s holds no bubble" % str(cell))



## Special overlay must be well-formed, sit on the right kind of
## cell, not clash with goal marks, and portals must pair up.
func _validate_specials(data: Dictionary, errors: Array[String]) -> void:
	var value: Variant = data.get("specials", [])
	if typeof(value) != TYPE_ARRAY:
		errors.append("specials must be an array")
		return
	if value.size() > MAX_SPECIALS:
		errors.append("specials has more than %d entries" % MAX_SPECIALS)
	var rows: Variant = data.get("rows", [])
	var goal_cells: Dictionary = {}
	var params: Variant = data.get("goal_params", {})
	if typeof(params) == TYPE_DICTIONARY:
		for entry in params.get("targets", []):
			goal_cells[_as_cell(entry)] = true
		goal_cells[_as_cell(params.get("cell", null))] = true
	var seen: Dictionary = {}
	var portals: Dictionary = {} # cell -> pair cell
	for entry in value:
		if typeof(entry) != TYPE_DICTIONARY:
			errors.append("special entry %s is not an object" % str(entry))
			continue
		for key in entry.keys():
			if key not in ["cell", "type", "timer", "pair"]:
				errors.append("unknown special key: %s" % String(key))
		var cell: Vector2i = _as_cell(entry.get("cell", null))
		var type: String = String(entry.get("type", ""))
		if cell == Vector2i(-1, -1):
			errors.append("special cell must be [col, row]")
			continue
		if not SpecialBubblesScript.VALID_TYPES.has(type):
			errors.append("unknown special type: %s" % type)
			continue
		if seen.has(cell):
			errors.append("duplicate special at %s" % str(cell))
			continue
		seen[cell] = true
		if goal_cells.has(cell):
			errors.append(
					"special at %s clashes with a goal mark" % str(cell))
		if not _cell_in_rows(rows, cell):
			errors.append("special at %s is outside the board rows"
					% str(cell))
			continue
		var on_bubble: bool = _cell_has_bubble(rows, cell)
		if SpecialBubblesScript.COLOUR_TYPES.has(type) and not on_bubble:
			errors.append("%s at %s must sit on a colour bubble"
					% [type, str(cell)])
		if SpecialBubblesScript.OCCUPANCY_TYPES.has(type) and on_bubble:
			errors.append("%s at %s must sit on an empty '.' cell"
					% [type, str(cell)])
		if type == SpecialBubblesScript.TYPE_BOMB:
			var timer: Variant = entry.get("timer", null)
			if not _is_int_like(timer) or _as_int(timer) < 1 \
					or _as_int(timer) \
						> SpecialBubblesScript.MAX_BOMB_TIMER:
				errors.append("bomb_timer at %s needs timer 1..%d"
						% [str(cell),
							SpecialBubblesScript.MAX_BOMB_TIMER])
		elif entry.has("timer"):
			errors.append("only bomb_timer takes a timer (%s)" % str(cell))
		if type == SpecialBubblesScript.TYPE_PORTAL:
			var pair: Vector2i = _as_cell(entry.get("pair", null))
			if pair == Vector2i(-1, -1) or pair == cell:
				errors.append(
						"portal at %s needs a different pair cell"
						% str(cell))
			else:
				portals[cell] = pair
		elif entry.has("pair"):
			errors.append("only portal takes a pair (%s)" % str(cell))
	for cell in portals.keys():
		var pair: Vector2i = portals[cell]
		if not portals.has(pair) or portals[pair] != cell:
			errors.append("portal at %s has no reciprocal pair at %s"
					% [str(cell), str(pair)])


## True when [col, row] is inside the declared rows rectangle
## (parity width included).
static func _cell_in_rows(rows: Variant, cell: Vector2i) -> bool:
	if typeof(rows) != TYPE_ARRAY or cell.y >= rows.size():
		return false
	if cell.x >= HexGridScript.row_width_for(cell.y):
		return false
	var row: Variant = rows[cell.y]
	return typeof(row) == TYPE_STRING \
			and cell.x < String(row).length()

## [col, row] JSON pair -> Vector2i, or (-1, -1) if malformed.
static func _as_cell(value: Variant) -> Vector2i:
	if typeof(value) != TYPE_ARRAY or value.size() != 2:
		return Vector2i(-1, -1)
	if not _is_int_like(value[0]) or not _is_int_like(value[1]):
		return Vector2i(-1, -1)
	var cell := Vector2i(int(value[0]), int(value[1]))
	if cell.x < 0 or cell.y < 0:
		return Vector2i(-1, -1)
	return cell


## True when rows[row][col] exists and is a colour code.
static func _cell_has_bubble(rows: Variant, cell: Vector2i) -> bool:
	if typeof(rows) != TYPE_ARRAY or cell.y >= rows.size():
		return false
	var row: Variant = rows[cell.y]
	if typeof(row) != TYPE_STRING or cell.x >= String(row).length():
		return false
	return BubbleTypesScript.is_colour_code(String(row)[cell.x])


static func _is_int_like(value: Variant) -> bool:
	if typeof(value) == TYPE_INT:
		return true
	if typeof(value) == TYPE_FLOAT:
		return value == floor(value)
	return false


static func _as_int(value: Variant) -> int:
	return int(value)
