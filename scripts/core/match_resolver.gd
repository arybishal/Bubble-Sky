class_name MatchResolver
extends RefCounted
## Match / pop / floating-drop logic (task 1.4). Pure core: no UI.
##
## After a bubble lands, resolve() checks the connected same-colour
## group containing the landed cell. A group of MIN_MATCH or more pops.
## Then every bubble with no path (through neighbours, any colour) to
## the ceiling row 0 is floating and drops.
##
## No cascade: dropping never triggers a new match check. Only the
## landed bubble can start a pop, which is the standard rule and what
## the docs describe (match on land, then floating bubbles fall).
##
## Protected cells (task 3.1 boss bubble) never pop or drop: a match
## group containing one pops the rest of the group, and a protected
## bubble anchors itself and everything connected through it.
##
## Unmatchable cells (task 3.2 stone/bomb/portal occupancy and
## ice/chain/hidden overlays) never join a match group, so a group
## must reach MIN_MATCH without them. They can still drop when they
## lose their path to the ceiling (except protected portals).
##
## Scoring is task 1.5; this returns popped/dropped cells and colours
## so the game layer can score and animate. Popped cells are ordered
## by BFS distance from the landed cell so the UI can stagger the pop
## chain by POP_CHAIN_DELAY_MS per step (docs: 40 ms).

const BubbleTypesScript := preload("res://scripts/core/bubble_types.gd")

const MIN_MATCH: int = 3
const POP_CHAIN_DELAY_MS: int = 40


## Connected same-colour group containing `cell`, ordered by distance
## from `cell` (landed cell first). Empty if the cell is empty/invalid.
static func connected_group(grid: RefCounted, cell: Vector2i,
		unmatchable_cells: Array = []) -> Array[Vector2i]:
	var result: Array[Vector2i] = []
	if not grid.is_valid_cell(cell):
		return result
	var color: int = grid.get_cell(cell)
	if color == BubbleTypesScript.BubbleColor.EMPTY \
			or unmatchable_cells.has(cell):
		return result
	var visited: Dictionary = {cell: true}
	var queue: Array[Vector2i] = [cell]
	var head: int = 0
	while head < queue.size():
		var current: Vector2i = queue[head]
		head += 1
		result.append(current)
		for neighbour in grid.neighbours(current):
			if visited.has(neighbour):
				continue
			if grid.get_cell(neighbour) == color \
					and not unmatchable_cells.has(neighbour):
				visited[neighbour] = true
				queue.append(neighbour)
	return result


## Occupied cells with no neighbour path to ceiling row 0, sorted
## top-to-bottom, left-to-right.
static func floating_cells(grid: RefCounted,
		protected_cells: Array = []) -> Array[Vector2i]:
	var anchored: Dictionary = {}
	var queue: Array[Vector2i] = []
	for col in range(grid.row_width(0)):
		var cell := Vector2i(col, 0)
		if grid.is_occupied(cell):
			anchored[cell] = true
			queue.append(cell)
	# Protected bubbles (boss) anchor themselves wherever they sit.
	for cell in protected_cells:
		if grid.is_occupied(cell) and not anchored.has(cell):
			anchored[cell] = true
			queue.append(cell)
	var head: int = 0
	while head < queue.size():
		var current: Vector2i = queue[head]
		head += 1
		for neighbour in grid.neighbours(current):
			if anchored.has(neighbour):
				continue
			if grid.is_occupied(neighbour):
				anchored[neighbour] = true
				queue.append(neighbour)
	var result: Array[Vector2i] = []
	for cell in grid.occupied_cells(): # already sorted row, then col
		if not anchored.has(cell):
			result.append(cell)
	return result


## Resolve a landing. Mutates the grid: removes popped and dropped
## bubbles. Returns a Dictionary:
##   matched: bool
##   popped: Array[Vector2i]  (chain order, landed cell first)
##   popped_colors: Array[int] (parallel to popped)
##   dropped: Array[Vector2i]
##   dropped_colors: Array[int] (parallel to dropped)
## If the group is smaller than MIN_MATCH nothing is removed, and no
## floating check runs (floating bubbles can only be created by a pop).
static func resolve(grid: RefCounted, landed_cell: Vector2i,
		protected_cells: Array = [],
		unmatchable_cells: Array = []) -> Dictionary:
	var result: Dictionary = {
		"matched": false,
		"popped": [] as Array[Vector2i],
		"popped_colors": [] as Array[int],
		"dropped": [] as Array[Vector2i],
		"dropped_colors": [] as Array[int],
	}
	var group: Array[Vector2i] = connected_group(
			grid, landed_cell, unmatchable_cells)
	if group.size() < MIN_MATCH:
		return result
	result["matched"] = true
	var popped: Array[Vector2i] = []
	var popped_colors: Array[int] = []
	for cell in group:
		if protected_cells.has(cell):
			continue # boss bubble survives its own match group
		popped.append(cell)
		popped_colors.append(grid.get_cell(cell))
		grid.clear_cell(cell)
	result["popped"] = popped
	result["popped_colors"] = popped_colors
	var dropped: Array[Vector2i] = floating_cells(grid, protected_cells)
	var dropped_colors: Array[int] = []
	for cell in dropped:
		dropped_colors.append(grid.get_cell(cell))
		grid.clear_cell(cell)
	result["dropped"] = dropped
	result["dropped_colors"] = dropped_colors
	return result
