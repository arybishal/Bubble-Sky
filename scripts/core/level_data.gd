class_name LevelData
extends RefCounted
## Typed, validated level definition (task 1.2). Built by LevelLoader.
## Pure core data: no UI calls.

const HexGridScript := preload("res://scripts/core/hex_grid.gd")
const BubbleTypesScript := preload("res://scripts/core/bubble_types.gd")

const GOAL_CLEAR: String = "clear"
const GOAL_RESCUE: String = "rescue"
const GOAL_BALLOONS: String = "balloons"
const GOAL_BOSS: String = "boss"
const VALID_GOALS: Array[String] = [
	GOAL_CLEAR, GOAL_RESCUE, GOAL_BALLOONS, GOAL_BOSS,
]

var id: int = 0
var world: int = 1
var goal: String = GOAL_CLEAR
var shots: int = 0
var star_thresholds: Array[int] = [] # exactly 3, ascending
var seed_value: int = 0 # all level randomness derives from this
## Goal parameters (task 3.1), normalised by LevelLoader from the
## optional "goal_params" JSON object:
## - rescue / balloons: {"targets": [[col, row], ...]} marked bubbles
## - boss: {"cell": [col, row], "hp": int}
## - clear: no parameters.
var goal_params: Dictionary = {}
var goal_targets: Array[Vector2i] = [] # rescue/balloons marked cells
var boss_cell := Vector2i(-1, -1) # boss goal only
var boss_hp: int = 0 # boss goal only
## Special-bubble overlay (task 3.2), normalised by LevelLoader
## from the optional "specials" JSON array. Each entry:
## {"cell": Vector2i, "type": String, "timer": int (bomb only),
##  "pair": Vector2i (portal only)}. See SpecialBubbles rules.
var specials: Array[Dictionary] = []
## Descending ceiling (task 3.2): drop the ceiling one row every
## N fired shots. 0 = ceiling never drops.
var ceiling_drop_every: int = 0
## rows[row][col] = BubbleTypes.BubbleColor (EMPTY for '.')
var rows: Array = []


func row_count() -> int:
	return rows.size()


func bubble_count() -> int:
	var count: int = 0
	for row in rows:
		for color in row:
			if int(color) != BubbleTypesScript.BubbleColor.EMPTY:
				count += 1
	for entry in specials:
		if String(entry["type"]) in ["stone", "bomb_timer", "portal"]:
			count += 1
	return count


func colours_used() -> Array[int]:
	var seen: Dictionary = {}
	for row in rows:
		for color in row:
			if int(color) != BubbleTypesScript.BubbleColor.EMPTY:
				seen[int(color)] = true
	var result: Array[int] = []
	for color in seen.keys():
		result.append(int(color))
	result.sort()
	return result


## Distinct special types used by this level, in docs order.
func special_types() -> Array[String]:
	var seen: Dictionary = {}
	for entry in specials:
		seen[String(entry["type"])] = true
	var result: Array[String] = []
	for type in ["stone", "ice", "chain", "hidden", "bomb_timer",
			"changer", "portal"]:
		if seen.has(type):
			result.append(type)
	return result


## Build a fresh HexGrid populated with this level's bubbles,
## including stone/bomb/portal occupancy from the overlay.
func to_grid() -> RefCounted:
	var grid: RefCounted = HexGridScript.new()
	for row_index in range(rows.size()):
		var row: Array = rows[row_index]
		for col_index in range(row.size()):
			var color: int = int(row[col_index])
			if color != BubbleTypesScript.BubbleColor.EMPTY:
				grid.set_cell(Vector2i(col_index, row_index), color)
	for entry in specials:
		match String(entry["type"]):
			"stone":
				grid.set_cell(entry["cell"],
						BubbleTypesScript.BubbleColor.STONE)
			"bomb_timer":
				grid.set_cell(entry["cell"],
						BubbleTypesScript.BubbleColor.BOMB)
			"portal":
				grid.set_cell(entry["cell"],
						BubbleTypesScript.BubbleColor.PORTAL)
	return grid
