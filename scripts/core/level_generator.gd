class_name LevelGenerator
extends RefCounted
## Seeded, pattern-based level generator (task 4.1). Pure core:
## no UI, no file access (tools/generate_levels.gd writes files).
##
## Deterministic: generate(id) always returns the same dictionary,
## on every machine, because all randomness comes from a
## RandomNumberGenerator seeded by the level seed. Boards are
## built from readable patterns (clusters / stripes / columns /
## diagonal / blocks / rings), never per-cell random noise, so
## same-colour groups a player can pop actually exist.
##
## Campaign rules (docs/LEVEL_GENERATION.md):
## - 500 levels, 10 worlds x 50; world colour counts and special
##   introduction worlds come from LevelValidator's tables.
## - Difficulty wave per block of 10: 1 easy, 2-4 medium, 5 hard,
##   6-8 medium, 9 hard, 10 boss.
## - Goal rotation per block of 10 (boss on the 10th).
## - Every candidate is run through LevelValidator; on errors the
##   generator retries with a derived seed (still deterministic).
## - No level requires a booster: shots/stars formulas below are
##   generous for booster-free play; bot proof is task 4.2.

const BubbleTypesScript := preload("res://scripts/core/bubble_types.gd")
const LevelValidatorScript := preload(
		"res://scripts/core/level_validator.gd")
const HexGridScript := preload("res://scripts/core/hex_grid.gd")

const PATTERNS: Array[String] = [
	"clusters", "stripes", "columns", "diagonal", "blocks", "rings",
]
## Goal by position in a block of 10 (index 0 = level x1).
const GOAL_ROTATION: Array[String] = [
	"clear", "clear", "rescue", "clear", "balloons",
	"clear", "rescue", "clear", "balloons", "boss",
]
const MAX_ATTEMPTS: int = 20


static func difficulty_for_level(level_id: int) -> String:
	var pos: int = (level_id - 1) % 10 + 1
	if pos == 1:
		return "easy"
	if pos == 10:
		return "boss"
	if pos == 5 or pos == 9:
		return "hard"
	return "medium"


static func goal_for_level(level_id: int) -> String:
	return GOAL_ROTATION[(level_id - 1) % 10]


static func colour_count_for_level(level_id: int) -> int:
	var world: int = LevelValidatorScript.world_for_level(level_id)
	match world:
		1:
			return 3 if level_id <= 20 else 4
		3:
			return 4 if level_id <= 125 else 5
		7:
			return 5 if level_id <= 325 else 6
		_:
			var allowed: Array = \
					LevelValidatorScript.WORLD_COLOUR_COUNTS[world]
			return int(allowed[allowed.size() - 1])


static func ceiling_for_level(level_id: int) -> int:
	var world: int = LevelValidatorScript.world_for_level(level_id)
	if world < LevelValidatorScript.CEILING_INTRO_WORLD:
		return 0
	# Galaxy mixes mechanics: ceiling on alternate levels only.
	if world == 10 and level_id % 2 == 1:
		return 0
	match difficulty_for_level(level_id):
		"easy":
			return 8
		"medium":
			return 7
		_:
			return 6


## Campaign parameters for a level, without generating the board.
static func params_for_level(level_id: int) -> Dictionary:
	return {
		"id": level_id,
		"world": LevelValidatorScript.world_for_level(level_id),
		"difficulty": difficulty_for_level(level_id),
		"goal": goal_for_level(level_id),
		"colour_count": colour_count_for_level(level_id),
		"ceiling_drop_every": ceiling_for_level(level_id),
	}


## Generate one level dictionary (JSON-ready). seed_override < 0
## uses the default seed 1000 + id (matching showcase levels).
static func generate(level_id: int, seed_override: int = -1) -> Dictionary:
	return generate_with_report(level_id, seed_override)["level"]


## Generate plus a report: pattern used, attempts needed, and the
## LevelValidator result for the accepted candidate.
static func generate_with_report(level_id: int,
		seed_override: int = -1) -> Dictionary:
	var base_seed: int = seed_override if seed_override >= 0 \
			else 1000 + level_id
	var best: Dictionary = {}
	for attempt in range(MAX_ATTEMPTS):
		var seed_value: int = base_seed + attempt * 7919
		var candidate: Dictionary = _generate_once(level_id, seed_value)
		var validation: Dictionary = \
				LevelValidatorScript.validate_dict(candidate["level"])
		candidate["attempts"] = attempt + 1
		candidate["validation"] = validation
		candidate["difficulty"] = difficulty_for_level(level_id)
		if bool(validation["ok"]):
			return candidate
		if best.is_empty() or validation["errors"].size() \
				< best["validation"]["errors"].size():
			best = candidate
	return best


static func _generate_once(level_id: int, seed_value: int) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value * 1000003 + level_id * 97
	var world: int = LevelValidatorScript.world_for_level(level_id)
	var difficulty: String = difficulty_for_level(level_id)
	var goal: String = goal_for_level(level_id)
	var colour_count: int = colour_count_for_level(level_id)
	var ceiling: int = ceiling_for_level(level_id)
	var pattern: String = PATTERNS[rng.randi_range(0,
			PATTERNS.size() - 1)]

	var palette: Array[int] = []
	var all_colours: Array[int] = [0, 1, 2, 3, 4, 5]
	_shuffle(all_colours, rng)
	for i in range(colour_count):
		palette.append(all_colours[i])

	var row_count: int = _row_count(difficulty, world, ceiling, rng)
	var board: Dictionary = _build_board(pattern, row_count, palette, rng)
	_trim_density(board, difficulty, rng)
	_prune_floating(board)
	board = _trim_empty_bottom(board)
	_ensure_colour_counts(board, palette, rng)

	var goal_cells: Dictionary = {}
	var goal_params: Dictionary = {}
	var boss_hp: int = 0
	if goal == "rescue" or goal == "balloons":
		var want: int = 3 if goal == "rescue" else 5
		if difficulty == "hard":
			want += 1
		var targets: Array = _pick_targets(board, want, rng)
		var target_pairs: Array = []
		for cell in targets:
			goal_cells[cell] = true
			target_pairs.append([cell.x, cell.y])
		goal_params = {"targets": target_pairs}
	elif goal == "boss":
		var boss_cell: Vector2i = _pick_boss_cell(board, rng)
		goal_cells[boss_cell] = true
		boss_hp = mini(12, 3 + world)
		goal_params = {"cell": [boss_cell.x, boss_cell.y], "hp": boss_hp}

	var specials: Array = _place_specials(board, world, difficulty,
			goal_cells, rng)
	var rows: Array[String] = _board_to_rows(board)
	var bubbles: int = board.size()
	var portals: int = 0
	for entry in specials:
		if String(entry["type"]) == "portal":
			portals += 1
	var shots: int = _shots_for(bubbles - portals, difficulty, goal,
			boss_hp, ceiling)
	var level: Dictionary = {
		"id": level_id,
		"world": world,
		"goal": goal,
		"shots": shots,
		"star_thresholds": _stars_for(bubbles, shots),
		"seed": seed_value,
		"rows": rows,
	}
	if not goal_params.is_empty():
		level["goal_params"] = goal_params
	if ceiling > 0:
		level["ceiling_drop_every"] = ceiling
	if not specials.is_empty():
		level["specials"] = specials
	return {"level": level, "pattern": pattern}


static func _row_count(difficulty: String, world: int, ceiling: int,
		rng: RandomNumberGenerator) -> int:
	var rows: int = 6
	match difficulty:
		"easy":
			rows = 5
		"medium":
			rows = 6
		"hard", "boss":
			rows = 7
	if world >= 6 and difficulty != "easy":
		rows += 1
	if difficulty == "medium" and rng.randi_range(0, 2) == 0:
		rows += 1
	# Ceiling levels stay shorter so drops cannot reach the
	# danger line before a fair number of shots.
	if ceiling > 0:
		rows = mini(rows, 7)
	return clampi(rows, 5, 8)


## board: Dictionary Vector2i -> colour int, occupied cells only.
static func _build_board(pattern: String, row_count: int,
		palette: Array[int], rng: RandomNumberGenerator) -> Dictionary:
	var shape: int = rng.randi_range(0, 3) # 0 full 1 pyramid 2 arch 3 steps
	var occupied: Array[Vector2i] = []
	for row in range(row_count):
		var width: int = HexGridScript.row_width_for(row)
		for col in range(width):
			if _shape_has_cell(shape, col, row, width, row_count):
				occupied.append(Vector2i(col, row))
	var board: Dictionary = {}
	if pattern == "clusters":
		_fill_clusters(board, occupied, palette, rng)
	else:
		var offset: int = rng.randi_range(0, palette.size() - 1)
		var band_width: int = rng.randi_range(2, 3)
		for cell in occupied:
			var index: int = 0
			match pattern:
				"stripes":
					index = cell.y / 2 + offset
				"columns":
					index = cell.x / band_width + cell.y / 4 + offset
				"diagonal":
					index = (cell.x + cell.y) / 2 + offset
				"blocks":
					index = cell.x / 2 + (cell.y / 2) * 2 + offset
				"rings":
					index = maxi(absi(cell.x - 5), cell.y) + offset
			board[cell] = palette[index % palette.size()]
		# A little jitter so bands are not perfectly mechanical.
		for cell in occupied:
			if rng.randf() < 0.06:
				board[cell] = palette[rng.randi_range(0,
						palette.size() - 1)]
	return board


static func _shape_has_cell(shape: int, col: int, row: int,
		width: int, row_count: int) -> bool:
	if row < 3:
		return true
	var depth: int = row - 2 # 1 on row 3, growing downward
	match shape:
		1: # pyramid: margins grow toward the bottom
			return col >= depth and col < width - depth
		2: # arch: centre hole in the bottom rows
			if row >= row_count - 2:
				var centre: int = width / 2
				return absi(col - centre) > 1
			return true
		3: # steps: one side recedes
			return col < width - depth
		_:
			return true


static func _fill_clusters(board: Dictionary,
		occupied: Array[Vector2i], palette: Array[int],
		rng: RandomNumberGenerator) -> void:
	var occupied_set: Dictionary = {}
	for cell in occupied:
		occupied_set[cell] = true
	var unassigned: Array[Vector2i] = occupied.duplicate()
	var colour_order: Array[int] = palette.duplicate()
	_shuffle(colour_order, rng)
	var colour_index: int = 0
	var grid: RefCounted = HexGridScript.new()
	while not unassigned.is_empty():
		var start: Vector2i = unassigned[rng.randi_range(0,
				unassigned.size() - 1)]
		var colour: int = colour_order[colour_index
				% colour_order.size()]
		colour_index += 1
		var target_size: int = rng.randi_range(3, 6)
		var frontier: Array[Vector2i] = [start]
		var grown: int = 0
		while not frontier.is_empty() and grown < target_size:
			var pick: int = rng.randi_range(0, frontier.size() - 1)
			var cell: Vector2i = frontier[pick]
			frontier.remove_at(pick)
			if board.has(cell):
				continue
			board[cell] = colour
			unassigned.erase(cell)
			grown += 1
			for neighbour in grid.neighbours(cell):
				if occupied_set.has(neighbour) \
						and not board.has(neighbour):
					frontier.append(neighbour)


## Cap board size by difficulty (full 7-8 row boards are 74-84
## bubbles, a slog): remove cells from the lowest rows first.
static func _trim_density(board: Dictionary, difficulty: String,
		rng: RandomNumberGenerator) -> void:
	var cap: int = 58
	match difficulty:
		"easy":
			cap = 48
		"hard", "boss":
			cap = 66
	while board.size() > cap:
		var lowest: int = 0
		for cell in board.keys():
			lowest = maxi(lowest, cell.y)
		var candidates: Array[Vector2i] = []
		for cell in board.keys():
			if cell.y >= lowest - 1 and cell.y >= 3:
				candidates.append(cell)
		if candidates.is_empty():
			return
		board.erase(candidates[rng.randi_range(0,
				candidates.size() - 1)])


static func _prune_floating(board: Dictionary) -> void:
	var grid: RefCounted = HexGridScript.new()
	var reached: Dictionary = {}
	var queue: Array[Vector2i] = []
	for cell in board.keys():
		if cell.y == 0:
			reached[cell] = true
			queue.append(cell)
	while not queue.is_empty():
		var cell: Vector2i = queue.pop_back()
		for neighbour in grid.neighbours(cell):
			if board.has(neighbour) and not reached.has(neighbour):
				reached[neighbour] = true
				queue.append(neighbour)
	for cell in board.keys():
		if not reached.has(cell):
			board.erase(cell)


static func _trim_empty_bottom(board: Dictionary) -> Dictionary:
	var lowest: int = 0
	for cell in board.keys():
		lowest = maxi(lowest, cell.y)
	# Rows are rebuilt from the board, so trimming is implicit;
	# this only guards a board that pruned to almost nothing.
	if lowest < 2:
		return board
	return board


static func _ensure_colour_counts(board: Dictionary,
		palette: Array[int], rng: RandomNumberGenerator) -> void:
	for colour in palette:
		var guard: int = 0
		while _count_colour(board, colour) < 4 and guard < 40:
			guard += 1
			var donor: int = _most_common_colour(board, palette)
			if donor == colour or _count_colour(board, donor) <= 4:
				break
			var cells: Array = []
			for cell in board.keys():
				if int(board[cell]) == donor and cell.y >= 1:
					cells.append(cell)
			if cells.is_empty():
				break
			board[cells[rng.randi_range(0, cells.size() - 1)]] = colour


static func _count_colour(board: Dictionary, colour: int) -> int:
	var count: int = 0
	for cell in board.keys():
		if int(board[cell]) == colour:
			count += 1
	return count


static func _most_common_colour(board: Dictionary,
		palette: Array[int]) -> int:
	var best: int = palette[0]
	var best_count: int = -1
	for colour in palette:
		var count: int = _count_colour(board, colour)
		if count > best_count:
			best_count = count
			best = colour
	return best


static func _pick_targets(board: Dictionary, want: int,
		rng: RandomNumberGenerator) -> Array[Vector2i]:
	var lowest: int = 0
	for cell in board.keys():
		lowest = maxi(lowest, cell.y)
	var candidates: Array[Vector2i] = []
	for cell in board.keys():
		if cell.y >= maxi(2, lowest / 2):
			candidates.append(cell)
	_shuffle_cells(candidates, rng)
	var picked: Array[Vector2i] = []
	for cell in candidates:
		if picked.size() >= want:
			break
		var spaced: bool = true
		for other in picked:
			if absi(other.x - cell.x) < 2 and other.y == cell.y:
				spaced = false
		if spaced:
			picked.append(cell)
	# Relax spacing if the board is small.
	for cell in candidates:
		if picked.size() >= want:
			break
		if not picked.has(cell):
			picked.append(cell)
	return picked


static func _pick_boss_cell(board: Dictionary,
		rng: RandomNumberGenerator) -> Vector2i:
	var candidates: Array[Vector2i] = []
	for cell in board.keys():
		if cell.y == 1 and cell.x >= 3 and cell.x <= 6:
			candidates.append(cell)
	if candidates.is_empty():
		for cell in board.keys():
			if cell.y <= 1:
				candidates.append(cell)
	_shuffle_cells(candidates, rng)
	return candidates[0]


static func _place_specials(board: Dictionary, world: int,
		difficulty: String, goal_cells: Dictionary,
		rng: RandomNumberGenerator) -> Array:
	var available: Array[String] = []
	for type in LevelValidatorScript.SPECIAL_INTRO_WORLD.keys():
		if int(LevelValidatorScript.SPECIAL_INTRO_WORLD[type]) <= world:
			available.append(String(type))
	if available.is_empty():
		return []
	var rate: float = 0.07
	match difficulty:
		"easy":
			rate = 0.04
		"hard":
			rate = 0.10
		"boss":
			rate = 0.09
	var target_count: int = clampi(int(round(
			float(board.size()) * rate)), 1, 14)
	# Newest mechanic first so its introduction world shows it,
	# then round-robin through the rest (shuffled).
	available.sort_custom(func(a: String, b: String) -> bool:
		return int(LevelValidatorScript.SPECIAL_INTRO_WORLD[a]) \
				> int(LevelValidatorScript.SPECIAL_INTRO_WORLD[b]))
	var queue: Array[String] = []
	var index: int = 0
	while queue.size() < target_count:
		queue.append(available[index % available.size()])
		index += 1

	var candidates: Array[Vector2i] = []
	for cell in board.keys():
		if cell.y >= 1 and not goal_cells.has(cell):
			candidates.append(cell)
	_shuffle_cells(candidates, rng)
	var used: Dictionary = {}
	var specials: Array = []
	var cursor: int = 0
	for type in queue:
		if type == "portal":
			var pair: Array[Vector2i] = _pick_portal_pair(candidates,
					used, cursor)
			if pair.size() != 2:
				continue
			for i in range(2):
				var cell: Vector2i = pair[i]
				var other: Vector2i = pair[1 - i]
				used[cell] = true
				board.erase(cell) # occupancy: '.' in rows
				specials.append({"cell": [cell.x, cell.y],
						"type": "portal",
						"pair": [other.x, other.y]})
			continue
		var cell: Vector2i = Vector2i(-1, -1)
		while cursor < candidates.size():
			var next_cell: Vector2i = candidates[cursor]
			cursor += 1
			if not used.has(next_cell) and board.has(next_cell):
				cell = next_cell
				break
		if cell == Vector2i(-1, -1):
			break
		used[cell] = true
		if type in ["stone", "bomb_timer"]:
			board.erase(cell) # occupancy: '.' in rows
		var entry: Dictionary = {"cell": [cell.x, cell.y], "type": type}
		if type == "bomb_timer":
			entry["timer"] = rng.randi_range(5, 8)
		specials.append(entry)
	return specials


static func _pick_portal_pair(candidates: Array[Vector2i],
		used: Dictionary, cursor: int) -> Array[Vector2i]:
	var first: Vector2i = Vector2i(-1, -1)
	for i in range(cursor, candidates.size()):
		if not used.has(candidates[i]):
			first = candidates[i]
			break
	if first == Vector2i(-1, -1):
		return []
	for i in range(candidates.size() - 1, -1, -1):
		var other: Vector2i = candidates[i]
		if not used.has(other) and other != first \
				and absi(other.x - first.x) >= 5:
			return [first, other]
	return []


static func _board_to_rows(board: Dictionary) -> Array[String]:
	var lowest: int = 0
	for cell in board.keys():
		lowest = maxi(lowest, cell.y)
	# Occupancy specials were erased from the board; their rows
	# still need to exist, but they never sit below the lowest
	# colour row by more than the shape allows, and specials are
	# placed on former colour cells, so lowest colour row is the
	# board bottom unless the whole bottom row was converted.
	var rows: Array[String] = []
	for row in range(lowest + 1):
		var text: String = ""
		for col in range(HexGridScript.row_width_for(row)):
			var cell := Vector2i(col, row)
			if board.has(cell):
				text += BubbleTypesScript.color_to_code(
						int(board[cell]))
			else:
				text += BubbleTypesScript.EMPTY_CODE
		rows.append(text)
	return rows


## Shots formula (docs/LEVEL_GENERATION.md): a fraction of the
## clearable bubbles by difficulty, fewer for target goals (the
## board need not be cleared), plus boss/ceiling headroom.
## Booster-free by construction; bot proof is task 4.2.
static func _shots_for(clearable: int, difficulty: String,
		goal: String, boss_hp: int, ceiling: int) -> int:
	var factor: float = 0.50
	match difficulty:
		"easy":
			factor = 0.58
		"hard":
			factor = 0.44
		"boss":
			factor = 0.52
	var shots: float = float(clearable) * factor
	if goal == "rescue" or goal == "balloons":
		shots *= 0.82
	if goal == "boss":
		shots += float(boss_hp) / 2.0
	if ceiling > 0:
		shots += 2.0
	return clampi(int(round(shots)), 12, 40)


## Stars from the validator's good-play estimate
## (bubbles*12 + shots*50): 38% / 62% / 85%, rounded to 50.
static func _stars_for(bubbles: int, shots: int) -> Array[int]:
	var estimate: int = bubbles * 12 + shots * 50
	var stars: Array[int] = []
	for fraction in [0.38, 0.62, 0.85]:
		var value: int = int(round(
				float(estimate) * fraction / 50.0)) * 50
		stars.append(maxi(100, value))
	for i in range(1, 3):
		if stars[i] < stars[i - 1] + 100:
			stars[i] = stars[i - 1] + 100
	return stars


static func _shuffle(values: Array, rng: RandomNumberGenerator) -> void:
	for i in range(values.size() - 1, 0, -1):
		var j: int = rng.randi_range(0, i)
		var tmp: Variant = values[i]
		values[i] = values[j]
		values[j] = tmp


static func _shuffle_cells(values: Array[Vector2i],
		rng: RandomNumberGenerator) -> void:
	for i in range(values.size() - 1, 0, -1):
		var j: int = rng.randi_range(0, i)
		var tmp: Vector2i = values[i]
		values[i] = values[j]
		values[j] = tmp
