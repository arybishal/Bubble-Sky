class_name HexGrid
extends RefCounted
## Pure hex-grid logic for the bubble board (task 1.2).
##
## Coordinates are Vector2i(col, row). Row 0 is the top (ceiling) row.
## Even rows hold 11 cells, odd rows hold 10 cells and are shifted right
## by half a bubble diameter, so bubbles nest in the gaps of the row above.
## Neighbours therefore depend on row parity.
##
## Ceiling drop: drop_ceiling() shifts the whole board down by one row
## height without renumbering rows, so every cell keeps its parity, width
## and neighbours (docs: "preserve parity when the ceiling drops").
##
## No UI calls, no shooting/trajectory maths (that is task 1.3).

const BubbleTypesScript := preload("res://scripts/core/bubble_types.gd")

const EVEN_ROW_WIDTH: int = 11
const ODD_ROW_WIDTH: int = 10
const DEFAULT_DIAMETER: float = 96.0 # px at 1080 design width
const DEFAULT_MAX_ROWS: int = 24

var diameter: float
var origin: Vector2 # top-left of the even-row board area, in pixels
var max_rows: int
var ceiling_drops: int = 0

var _cells: Dictionary = {} # Vector2i -> int (BubbleTypes.BubbleColor)
var _occupied_cache: Array[Vector2i] = []
var _occupied_dirty: bool = true


func _init(
		p_diameter: float = DEFAULT_DIAMETER,
		p_origin: Vector2 = Vector2(12.0, 0.0),
		p_max_rows: int = DEFAULT_MAX_ROWS) -> void:
	diameter = p_diameter
	origin = p_origin
	max_rows = p_max_rows


# --- Geometry -------------------------------------------------------------

static func row_width_for(row: int) -> int:
	return EVEN_ROW_WIDTH if row % 2 == 0 else ODD_ROW_WIDTH


func row_width(row: int) -> int:
	return row_width_for(row)


func radius() -> float:
	return diameter * 0.5


func row_height() -> float:
	return diameter * sqrt(3.0) * 0.5


func board_width() -> float:
	return EVEN_ROW_WIDTH * diameter


func is_valid_cell(cell: Vector2i) -> bool:
	if cell.y < 0 or cell.y >= max_rows:
		return false
	return cell.x >= 0 and cell.x < row_width(cell.y)


func cell_center(cell: Vector2i) -> Vector2:
	var x: float = origin.x + radius() + float(cell.x) * diameter
	if cell.y % 2 != 0:
		x += radius()
	var y: float = origin.y + radius() + float(cell.y) * row_height()
	return Vector2(x, y)


## Nearest valid cell to a pixel position (used later for snap in 1.3).
func pixel_to_cell(pos: Vector2) -> Vector2i:
	var approx_row: int = int(round((pos.y - origin.y - radius()) / row_height()))
	var best: Vector2i = Vector2i(0, 0)
	var best_dist: float = INF
	for row in range(maxi(0, approx_row - 1), mini(max_rows, approx_row + 2)):
		var shift: float = radius() if row % 2 != 0 else 0.0
		var approx_col: int = int(round(
				(pos.x - origin.x - radius() - shift) / diameter))
		for col in range(maxi(0, approx_col - 1),
				mini(row_width(row), approx_col + 2)):
			var cell := Vector2i(col, row)
			var dist: float = pos.distance_squared_to(cell_center(cell))
			if dist < best_dist:
				best_dist = dist
				best = cell
	return best


# --- Neighbours -----------------------------------------------------------

## Up to 6 neighbours: left/right in the same row, plus two in each
## adjacent row. Which two depends on this row's parity:
## - even row: odd rows above/below sit half a cell right, so the
##   neighbours are cols (col - 1) and col.
## - odd row: even rows above/below sit half a cell left, so the
##   neighbours are cols col and (col + 1).
func neighbours(cell: Vector2i) -> Array[Vector2i]:
	var result: Array[Vector2i] = []
	if not is_valid_cell(cell):
		return result
	var candidates: Array[Vector2i] = [
		Vector2i(cell.x - 1, cell.y),
		Vector2i(cell.x + 1, cell.y),
	]
	var other_cols: Array[int]
	if cell.y % 2 == 0:
		other_cols = [cell.x - 1, cell.x]
	else:
		other_cols = [cell.x, cell.x + 1]
	for other_row in [cell.y - 1, cell.y + 1]:
		for other_col in other_cols:
			candidates.append(Vector2i(other_col, other_row))
	for candidate in candidates:
		if is_valid_cell(candidate):
			result.append(candidate)
	return result


# --- Storage --------------------------------------------------------------

func set_cell(cell: Vector2i, color: int) -> bool:
	if not is_valid_cell(cell):
		return false
	if color == BubbleTypesScript.BubbleColor.EMPTY:
		_cells.erase(cell)
	elif BubbleTypesScript.is_valid_color(color) \
			or BubbleTypesScript.is_special_occupancy(color):
		_cells[cell] = color
	else:
		return false
	_occupied_dirty = true
	return true


func get_cell(cell: Vector2i) -> int:
	return int(_cells.get(cell, BubbleTypesScript.BubbleColor.EMPTY))


func clear_cell(cell: Vector2i) -> void:
	_cells.erase(cell)
	_occupied_dirty = true


func clear() -> void:
	_cells.clear()
	_occupied_dirty = true


func is_occupied(cell: Vector2i) -> bool:
	return _cells.has(cell)


func is_empty(cell: Vector2i) -> bool:
	return is_valid_cell(cell) and not _cells.has(cell)


## Sorted occupied cells, cached (task 5.3): _draw() calls
## this every frame; re-sorting with a lambda each time was
## pure waste. Callers must not mutate the returned array.
func occupied_cells() -> Array[Vector2i]:
	if _occupied_dirty:
		_occupied_cache.clear()
		for key in _cells.keys():
			_occupied_cache.append(key)
		_occupied_cache.sort_custom(
				func(a: Vector2i, b: Vector2i) -> bool:
					return a.y < b.y or (a.y == b.y and a.x < b.x))
		_occupied_dirty = false
	return _occupied_cache


func bubble_count() -> int:
	return _cells.size()


## Colours currently on the board (next-bubble colour pool, later tasks).
func colours_present() -> Array[int]:
	var seen: Dictionary = {}
	for color in _cells.values():
		# Special occupancy (stone/bomb/portal) is not a colour and
		# never enters the next-bubble pool (task 3.2).
		if BubbleTypesScript.is_valid_color(int(color)):
			seen[int(color)] = true
	var result: Array[int] = []
	for color in seen.keys():
		result.append(int(color))
	result.sort()
	return result


# --- Snap helpers (grid side only; trajectory is task 1.3) ----------------

## Nearest empty valid cell to a pixel position, or (-1, -1) if none.
func nearest_empty_cell(pos: Vector2) -> Vector2i:
	var best := Vector2i(-1, -1)
	var best_dist: float = INF
	for row in range(max_rows):
		for col in range(row_width(row)):
			var cell := Vector2i(col, row)
			if _cells.has(cell):
				continue
			var dist: float = pos.distance_squared_to(cell_center(cell))
			if dist < best_dist:
				best_dist = dist
				best = cell
	return best


## Nearest empty neighbour of a cell (snap target next to a hit bubble),
## or (-1, -1) if every neighbour is occupied/invalid.
func nearest_empty_neighbour(pos: Vector2, cell: Vector2i) -> Vector2i:
	var best := Vector2i(-1, -1)
	var best_dist: float = INF
	for neighbour in neighbours(cell):
		if _cells.has(neighbour):
			continue
		var dist: float = pos.distance_squared_to(cell_center(neighbour))
		if dist < best_dist:
			best_dist = dist
			best = neighbour
	return best


# --- Ceiling --------------------------------------------------------------

## Move the ceiling (and whole board) down one row height. Row numbers,
## parity, widths and neighbours are unchanged by design.
func drop_ceiling() -> void:
	ceiling_drops += 1
	origin.y += row_height()


## Deep copy (geometry, ceiling drops and cells) for bot evaluation.
func clone_grid() -> RefCounted:
	var copy: RefCounted = get_script().new(diameter, origin, max_rows)
	copy.ceiling_drops = ceiling_drops
	copy._cells = _cells.duplicate()
	return copy
