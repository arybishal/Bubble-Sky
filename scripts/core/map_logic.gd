class_name MapLogic
extends RefCounted
## World-map maths (task 3.4): parse data/worlds.json, label
## each world's new mechanic, decide which worlds are playable
## (only worlds whose level files exist — Worlds 1-2, levels
## 1-100 since task 4.3; the rest unlock as Phase 4 ships),
## and place winding path nodes. Pure logic, headless-tested.

const MECHANIC_LABELS: Dictionary = {
	"basics_wall_bounce": "Basics + wall bounce",
	"stone": "New: Stone bubbles",
	"ice": "New: Ice bubbles",
	"chain": "New: Chained bubbles",
	"descending_ceiling": "New: Descending ceiling",
	"hidden": "New: Hidden bubbles",
	"bomb_timer": "New: Bomb timers",
	"changer": "New: Colour changers",
	"portal_moving_rows": "New: Portals + moving rows",
	"rotating_board_mixed": "New: Rotating board",
}

const NODE_SPACING_Y: float = 230.0
const NODE_SWING_X: float = 255.0
## Radians of swing per node: about one full S-bend every
## six nodes, so a screenful winds like the reference.
const NODE_SWING_STEP: float = 1.0


static func parse_worlds(raw: Variant) -> Array[Dictionary]:
	var worlds: Array[Dictionary] = []
	if not (raw is Dictionary):
		return worlds
	var list: Variant = raw.get("worlds", [])
	if not (list is Array):
		return worlds
	for entry in list:
		if entry is Dictionary and entry.has("id"):
			worlds.append(entry)
	worlds.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return int(a["id"]) < int(b["id"]))
	return worlds


static func load_worlds() -> Array[Dictionary]:
	var text: String = FileAccess.get_file_as_string(
			"res://data/worlds.json")
	return parse_worlds(JSON.parse_string(text))


static func mechanic_label(world: Dictionary) -> String:
	var key: String = str(world.get("new_mechanic", ""))
	return str(MECHANIC_LABELS.get(key, key.replace("_", " ")))


static func level_range_label(world: Dictionary) -> String:
	return "Levels %d–%d" % [int(world.get("level_start", 0)),
			int(world.get("level_end", 0))]


## A world is playable only when level files exist inside its
## range. `existing_ids` comes from the level loader, so the
## map opens up automatically as Phase 4 adds levels.
static func world_playable(world: Dictionary,
		existing_ids: Array) -> bool:
	var start: int = int(world.get("level_start", 0))
	var end: int = int(world.get("level_end", 0))
	for level_id in existing_ids:
		if int(level_id) >= start and int(level_id) <= end:
			return true
	return false


static func playable_levels_in_world(world: Dictionary,
		existing_ids: Array) -> Array[int]:
	var result: Array[int] = []
	var start: int = int(world.get("level_start", 0))
	var end: int = int(world.get("level_end", 0))
	for level_id in existing_ids:
		var id: int = int(level_id)
		if id >= start and id <= end:
			result.append(id)
	result.sort()
	return result


## Continuous winding path: at parameter t (in node units)
## the trail centre sits on a sine swing around the centre
## line, marching downwards. x is an offset from centre.
## Nodes sit exactly on this curve at integer t, and the
## trail is drawn by sampling it densely, so the path bends
## smoothly through every node like a winding S-curve road
## instead of straight diagonal segments between nodes.
static func curve_offset(t: float) -> Vector2:
	var swing: float = sin(t * NODE_SWING_STEP) * NODE_SWING_X
	return Vector2(swing, t * NODE_SPACING_Y)


static func node_offset(index: int) -> Vector2:
	return curve_offset(float(index))


static func path_height(node_count: int) -> float:
	if node_count <= 0:
		return 0.0
	return float(node_count - 1) * NODE_SPACING_Y
