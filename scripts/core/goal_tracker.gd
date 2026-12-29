class_name GoalTracker
extends RefCounted
## Goal progress for one level attempt (task 3.1). Pure core: no UI.
##
## Goal definitions (docs named the goals but not their rules; these
## are the pinned-down rules, kept separate from 3.2 special bubbles):
## - clear:    win when the board is empty.
## - rescue:   marked bubbles each trap a character. A character is
##             freed when its marked bubble pops OR drops (it floats
##             down safely). Win when every character is freed, even
##             if other bubbles remain.
## - balloons: marked target-balloon bubbles; win when every marked
##             balloon has popped or dropped, even if other bubbles
##             remain.
## - boss:     one marked boss bubble with HP. The boss bubble itself
##             is protected: it never pops or drops (MatchResolver
##             protected cells) and it anchors bubbles touching it.
##             It takes exactly 1 damage per shot resolution in which
##             at least one popped/dropped bubble is adjacent to it
##             (a match group that includes the boss counts: the rest
##             of the group pops and the boss is hit). Win at HP 0.
##             Note the docs ambiguity: "boss every 10 levels" is a
##             difficulty-cadence note, while boss as a goal type is
##             this HP bubble; a boss-goal level can sit on any level
##             number (level 5 showcases it early).
##
## Marked bubbles are otherwise ordinary coloured bubbles: they match,
## pop, drop and score exactly like the rest of the board.

const LevelDataScript := preload("res://scripts/core/level_data.gd")
const BubbleTypesScript := preload("res://scripts/core/bubble_types.gd")

var goal: String = LevelDataScript.GOAL_CLEAR
var targets_total: int = 0
var targets_done: int = 0
var boss_cell := Vector2i(-1, -1)
var boss_hp_total: int = 0
var boss_hp_left: int = 0
var initial_bubbles: int = 0 # clear-goal progress denominator

var _remaining: Dictionary = {} # Vector2i -> true (rescue/balloons)


func _init(level: RefCounted = null) -> void:
	if level == null:
		return
	goal = level.goal
	for cell in level.goal_targets:
		_remaining[cell] = true
	targets_total = _remaining.size()
	boss_cell = level.boss_cell
	boss_hp_total = level.boss_hp
	boss_hp_left = level.boss_hp
	# Clear progress excludes portals: fixed devices that never
	# pop/drop, so a clear level is won when only portals remain.
	initial_bubbles = level.bubble_count()
	for entry in level.specials:
		if String(entry["type"]) == "portal":
			initial_bubbles -= 1


func clone_tracker() -> RefCounted:
	var copy: RefCounted = get_script().new()
	copy.goal = goal
	copy.targets_total = targets_total
	copy.targets_done = targets_done
	copy.boss_cell = boss_cell
	copy.boss_hp_total = boss_hp_total
	copy.boss_hp_left = boss_hp_left
	copy.initial_bubbles = initial_bubbles
	copy._remaining = _remaining.duplicate()
	return copy


## Cells MatchResolver must never pop/drop (the boss bubble).
func protected_cells() -> Array[Vector2i]:
	var result: Array[Vector2i] = []
	if goal == LevelDataScript.GOAL_BOSS and boss_hp_left > 0:
		result.append(boss_cell)
	return result


## Still-uncollected marked cells (rescue/balloons), sorted.
func remaining_targets() -> Array[Vector2i]:
	var result: Array[Vector2i] = []
	for key in _remaining.keys():
		result.append(key)
	result.sort_custom(func(a: Vector2i, b: Vector2i) -> bool:
		return a.y < b.y or (a.y == b.y and a.x < b.x))
	return result


func is_target(cell: Vector2i) -> bool:
	return _remaining.has(cell)


func is_boss(cell: Vector2i) -> bool:
	return goal == LevelDataScript.GOAL_BOSS and cell == boss_cell \
			and boss_hp_left > 0


## Progress as [done, total] for HUD counters. Clear uses bubbles
## cleared, so it needs the grid; callers pass it when available.
func progress(grid: RefCounted = null) -> Array[int]:
	match goal:
		LevelDataScript.GOAL_RESCUE, LevelDataScript.GOAL_BALLOONS:
			return [targets_done, targets_total]
		LevelDataScript.GOAL_BOSS:
			return [boss_hp_total - boss_hp_left, boss_hp_total]
		_:
			if grid == null:
				return [0, initial_bubbles]
			return [initial_bubbles - _clearable_left(grid),
					initial_bubbles]


func is_complete(grid: RefCounted) -> bool:
	match goal:
		LevelDataScript.GOAL_RESCUE, LevelDataScript.GOAL_BALLOONS:
			return targets_total > 0 and targets_done >= targets_total
		LevelDataScript.GOAL_BOSS:
			return boss_hp_total > 0 and boss_hp_left <= 0
		_:
			return _clearable_left(grid) == 0


## Fold one shot resolution into goal progress. `grid` is used only
## for neighbour geometry (boss adjacency). Returns:
##   collected: Array[Vector2i] marked cells freed this resolution
##   boss_damage: int (0 or 1)
##   boss_hp_left, targets_done, targets_total, complete: bool
func apply_resolution(popped: Array, dropped: Array,
		grid: RefCounted) -> Dictionary:
	var collected: Array[Vector2i] = []
	if goal == LevelDataScript.GOAL_RESCUE \
			or goal == LevelDataScript.GOAL_BALLOONS:
		for cell in popped + dropped:
			if _remaining.has(cell):
				_remaining.erase(cell)
				targets_done += 1
				collected.append(cell)
	var damage: int = 0
	if goal == LevelDataScript.GOAL_BOSS and boss_hp_left > 0:
		var adjacent: Array[Vector2i] = grid.neighbours(boss_cell)
		for cell in popped + dropped:
			if cell == boss_cell or adjacent.has(cell):
				damage = 1
				break
		if damage > 0:
			boss_hp_left = maxi(boss_hp_left - damage, 0)
	return {
		"collected": collected,
		"boss_damage": damage,
		"boss_hp_left": boss_hp_left,
		"targets_done": targets_done,
		"targets_total": targets_total,
		"complete": is_complete(grid),
	}


## Bubbles that still have to go for a clear win (portals stay).
static func _clearable_left(grid: RefCounted) -> int:
	var count: int = 0
	for cell in grid.occupied_cells():
		if grid.get_cell(cell) != BubbleTypesScript.BubbleColor.PORTAL:
			count += 1
	return count
