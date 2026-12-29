class_name SpecialBubbles
extends RefCounted
## Special bubbles + descending-ceiling state (task 3.2).
## Pure core logic: no UI calls. Full rules in
## docs/SPECIALS_AND_CEILING.md; summary of the pinned rules:
##
## - stone:   grey blocker, no colour. Never matches/pops. Drops
##            only when disconnected from the ceiling. Scores as a
##            dropped bubble. Introduced world 2 (Candy Valley).
## - ice:     coloured bubble frozen in ice. Does not match/pop
##            while frozen. An adjacent pop thaws it into a normal
##            bubble of its colour. Drops if disconnected.
##            World 3 (Ocean Deep).
## - chain:   coloured bubble locked by a chain. Same rule as ice:
##            no match/pop until an adjacent pop unlocks it.
##            Drops if disconnected. World 4 (Jungle).
## - hidden:  colour is covered (drawn as a dark "?" bubble). Does
##            not match/pop while hidden. Revealed by an adjacent
##            pop OR by a bubble landing next to it. Then normal.
##            Drops if disconnected. World 6 (Snow Peak).
## - bomb_timer: black bomb with a countdown. The timer ticks down
##            by 1 after every fired shot. At 0 it explodes,
##            clearing itself and every neighbouring bubble (stone
##            included; boss and portals survive), then floating
##            bubbles drop. Exploded bubbles score as pops, the
##            follow-up drops score as drops. There is NO instant
##            lose: the blast is a tool the player plans around.
##            A bomb that drops before exploding is defused and
##            scores as a drop. Neighbouring bombs chain-explode.
##            World 7 (Volcano).
## - changer: coloured bubble that cycles to the next colour used
##            by the level after every fired shot. Matches/pops
##            normally in its current colour. World 8 (Neon City).
## - portal:  fixed paired device, no colour. A shot touching a
##            portal exits the paired portal continuing in the same
##            direction (Trajectory.simulate, so the aim guide
##            shows it too). Each pair teleports at most once per
##            shot. Portals never pop/drop and anchor bubbles
##            touching them, so the pair stays usable. World 9
##            (Crystal Cave).
##
## Level JSON overlay (see LevelLoader):
##   "specials": [
##     {"cell": [4, 2], "type": "stone"},
##     {"cell": [5, 2], "type": "ice"},
##     {"cell": [6, 2], "type": "bomb_timer", "timer": 3},
##     {"cell": [1, 3], "type": "portal", "pair": [9, 3]},
##     {"cell": [9, 3], "type": "portal", "pair": [1, 3]}]
## Colour specials (ice/chain/hidden/changer) sit on a colour code
## in "rows"; stone/bomb_timer/portal sit on '.' and occupy the
## cell themselves.

const BubbleTypesScript := preload("res://scripts/core/bubble_types.gd")
const MatchResolverScript := preload(
		"res://scripts/core/match_resolver.gd")

const TYPE_STONE: String = "stone"
const TYPE_ICE: String = "ice"
const TYPE_CHAIN: String = "chain"
const TYPE_HIDDEN: String = "hidden"
const TYPE_BOMB: String = "bomb_timer"
const TYPE_CHANGER: String = "changer"
const TYPE_PORTAL: String = "portal"
const VALID_TYPES: Array[String] = [
	TYPE_STONE, TYPE_ICE, TYPE_CHAIN, TYPE_HIDDEN,
	TYPE_BOMB, TYPE_CHANGER, TYPE_PORTAL,
]
## Types that keep a real colour in "rows".
const COLOUR_TYPES: Array[String] = [
	TYPE_ICE, TYPE_CHAIN, TYPE_HIDDEN, TYPE_CHANGER,
]
## Types that occupy a '.' cell with a pseudo-colour in the grid.
const OCCUPANCY_TYPES: Array[String] = [
	TYPE_STONE, TYPE_BOMB, TYPE_PORTAL,
]
const MAX_BOMB_TIMER: int = 10

var _specials: Dictionary = {} # Vector2i -> {type, timer, pair}


func _init(level: RefCounted = null) -> void:
	if level == null:
		return
	for entry in level.specials:
		_specials[entry["cell"]] = {
			"type": String(entry["type"]),
			"timer": int(entry.get("timer", 0)),
			"pair": entry.get("pair", Vector2i(-1, -1)),
		}


func clone_tracker() -> RefCounted:
	var copy: RefCounted = get_script().new()
	copy._specials = _specials.duplicate(true)
	return copy


## Put stone/bomb/portal occupancy into the grid (colour specials
## are already there from "rows").
func apply_to_grid(grid: RefCounted) -> void:
	for cell in _specials.keys():
		match String(_specials[cell]["type"]):
			TYPE_STONE:
				grid.set_cell(cell, BubbleTypesScript.BubbleColor.STONE)
			TYPE_BOMB:
				grid.set_cell(cell, BubbleTypesScript.BubbleColor.BOMB)
			TYPE_PORTAL:
				grid.set_cell(cell, BubbleTypesScript.BubbleColor.PORTAL)


func has(cell: Vector2i) -> bool:
	return _specials.has(cell)


func type_at(cell: Vector2i) -> String:
	if not _specials.has(cell):
		return ""
	return String(_specials[cell]["type"])


func timer_at(cell: Vector2i) -> int:
	if not _specials.has(cell):
		return 0
	return int(_specials[cell]["timer"])


func cells() -> Array[Vector2i]:
	var result: Array[Vector2i] = []
	for key in _specials.keys():
		result.append(key)
	result.sort_custom(func(a: Vector2i, b: Vector2i) -> bool:
		return a.y < b.y or (a.y == b.y and a.x < b.x))
	return result


func cells_of_type(type: String) -> Array[Vector2i]:
	var result: Array[Vector2i] = []
	for cell in cells():
		if type_at(cell) == type:
			result.append(cell)
	return result


func types_present() -> Array[String]:
	var seen: Dictionary = {}
	for cell in _specials.keys():
		seen[type_at(cell)] = true
	var result: Array[String] = []
	for type in VALID_TYPES:
		if seen.has(type):
			result.append(type)
	return result


## Cells that must not join a match group right now. Changer is
## matchable in its current colour; thawed/unlocked/revealed
## bubbles have their overlay removed, so they match normally.
func unmatchable_cells() -> Array[Vector2i]:
	var result: Array[Vector2i] = []
	for cell in cells():
		if type_at(cell) != TYPE_CHANGER:
			result.append(cell)
	return result


## Portals are fixed devices: never pop/drop, anchor neighbours.
func protected_cells() -> Array[Vector2i]:
	return cells_of_type(TYPE_PORTAL)


func portal_pair(cell: Vector2i) -> Vector2i:
	if type_at(cell) != TYPE_PORTAL:
		return Vector2i(-1, -1)
	return _specials[cell]["pair"]


## cell -> type snapshot for animation/HUD before a resolution
## mutates the tracker.
func kinds_snapshot() -> Dictionary:
	var result: Dictionary = {}
	for cell in _specials.keys():
		result[cell] = type_at(cell)
	return result


## Forget overlays whose bubbles left the board (popped, dropped
## or exploded). Portals never leave, so they stay.
func prune(cells_gone: Array) -> void:
	for cell in cells_gone:
		if type_at(cell) != TYPE_PORTAL:
			_specials.erase(cell)


## Adjacent-pop effects after a match resolution: ice thaws,
## chain unlocks, hidden reveals. A hidden bubble also reveals
## when a bubble simply lands next to it (friendlier than pop
## only; ice/chain still need a real pop). Returns the cells
## changed, by kind.
func apply_adjacent_effects(grid: RefCounted, popped: Array,
		landed_cell: Vector2i) -> Dictionary:
	var thawed: Array[Vector2i] = []
	var unlocked: Array[Vector2i] = []
	var revealed: Array[Vector2i] = []
	var pop_neighbours: Dictionary = {}
	for cell in popped:
		for neighbour in grid.neighbours(cell):
			pop_neighbours[neighbour] = true
	for cell in cells():
		if not grid.is_occupied(cell):
			continue
		match type_at(cell):
			TYPE_ICE:
				if pop_neighbours.has(cell):
					_specials.erase(cell)
					thawed.append(cell)
			TYPE_CHAIN:
				if pop_neighbours.has(cell):
					_specials.erase(cell)
					unlocked.append(cell)
			TYPE_HIDDEN:
				if pop_neighbours.has(cell) \
						or grid.neighbours(landed_cell).has(cell):
					_specials.erase(cell)
					revealed.append(cell)
	return {"thawed": thawed, "unlocked": unlocked,
			"revealed": revealed}


## Tick every bomb timer down by one shot and explode the ones
## that reach 0 (chain-exploding neighbouring bombs). Mutates the
## grid. `extra_protected` is the boss cell when present; portals
## always survive. Returns exploded cells/colours (score as pops),
## follow-up floating drops (score as drops) and the remaining
## bomb timers for the HUD.
func tick_bombs(grid: RefCounted,
		extra_protected: Array = []) -> Dictionary:
	var exploded: Array[Vector2i] = []
	var exploded_colors: Array[int] = []
	var dropped: Array[Vector2i] = []
	var dropped_colors: Array[int] = []
	var queue: Array[Vector2i] = []
	for cell in cells_of_type(TYPE_BOMB):
		if not grid.is_occupied(cell):
			continue
		_specials[cell]["timer"] = timer_at(cell) - 1
		if timer_at(cell) <= 0:
			queue.append(cell)
	var protected: Array = extra_protected.duplicate()
	for cell in protected_cells():
		if not protected.has(cell):
			protected.append(cell)
	var blasted: Dictionary = {}
	while not queue.is_empty():
		var bomb: Vector2i = queue.pop_front()
		if blasted.has(bomb) or not grid.is_occupied(bomb):
			continue
		var targets: Array[Vector2i] = [bomb]
		for neighbour in grid.neighbours(bomb):
			if grid.is_occupied(neighbour) \
					and not protected.has(neighbour):
				targets.append(neighbour)
		for cell in targets:
			if blasted.has(cell):
				continue
			# A neighbouring bomb caught in the blast goes off too
			# (queued unmarked so its own blast still runs).
			if cell != bomb and type_at(cell) == TYPE_BOMB:
				queue.append(cell)
				continue
			blasted[cell] = true
			exploded.append(cell)
			exploded_colors.append(grid.get_cell(cell))
			grid.clear_cell(cell)
	if not exploded.is_empty():
		prune(exploded)
		dropped = MatchResolverScript.floating_cells(grid, protected)
		for cell in dropped:
			dropped_colors.append(grid.get_cell(cell))
			grid.clear_cell(cell)
		prune(dropped)
	var timers: Dictionary = {}
	for cell in cells_of_type(TYPE_BOMB):
		if grid.is_occupied(cell):
			timers[cell] = timer_at(cell)
	return {"exploded": exploded, "exploded_colors": exploded_colors,
			"dropped": dropped, "dropped_colors": dropped_colors,
			"timers": timers}


## Cycle every surviving changer to the next colour the level
## uses (so it always stays matchable). Returns changed cells.
func cycle_changers(grid: RefCounted,
		level_colours: Array) -> Array[Vector2i]:
	var changed: Array[Vector2i] = []
	if level_colours.size() < 2:
		return changed
	for cell in cells_of_type(TYPE_CHANGER):
		if not grid.is_occupied(cell):
			continue
		var current: int = grid.get_cell(cell)
		var index: int = level_colours.find(current)
		var next: int = int(level_colours[
				(index + 1) % level_colours.size()]) \
				if index >= 0 else int(level_colours[0])
		if next != current:
			grid.set_cell(cell, next)
			changed.append(cell)
	return changed
