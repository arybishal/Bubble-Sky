class_name Trajectory
extends RefCounted
## Shot trajectory simulation (task 1.3). Pure core logic: no UI calls.
##
## The aim guide and the real shot MUST use this exact function
## (docs/TECH_SPEC.md). The guide calls simulate() with
## max_bounces = GUIDE_MAX_BOUNCES so its dotted line stops after
## 2 wall bounces; the real shot calls it with max_bounces = -1
## (unlimited, safety-capped). For any angle whose shot bounces
## at most twice, guide path and shot path are identical.
##
## The shot moves in small sub-steps, reflects off the side walls,
## and stops at the first contact: a board bubble (centre distance
## <= one diameter) or the ceiling (centre reaches row-0 height).
## It then snaps to the nearest empty cell: a row-0 cell for a
## ceiling hit, an empty neighbour of the hit bubble otherwise.
##
## Portals (task 3.2): when the shot touches a portal cell it
## teleports to the paired portal and continues in the same
## direction, at most once per pair per shot. The guide uses the
## same simulate(), so the dotted line shows the teleport too;
## `teleport_segments` lists point indices whose incoming segment
## is the jump (draw/flight code must not interpolate across it).

const MAX_ANGLE_DEG: float = 75.0 # from vertical; cannot aim downward
const GUIDE_MAX_BOUNCES: int = 2
const STEP_PX: float = 8.0 # sub-step length (diameter / 12)
const MAX_STEPS: int = 4000 # safety cap, never reached in normal play
const SHOT_SPEED_PX_PER_SEC: float = 2400.0 # provisional, tune in 1.5/2.x

const HIT_CEILING: String = "ceiling"
const HIT_BUBBLE: String = "bubble"
const HIT_GUIDE_LIMIT: String = "guide_limit"
const HIT_NONE: String = "none"


static func clamp_angle(angle_rad: float) -> float:
	var limit: float = deg_to_rad(MAX_ANGLE_DEG)
	return clampf(angle_rad, -limit, limit)


## Angle from vertical for aiming from `from` toward `toward`, clamped.
static func angle_from_points(from: Vector2, toward: Vector2) -> float:
	var delta: Vector2 = toward - from
	return clamp_angle(atan2(delta.x, -delta.y))


static func direction_for_angle(angle_rad: float) -> Vector2:
	var angle: float = clamp_angle(angle_rad)
	return Vector2(sin(angle), -cos(angle))


## Releasing the drag below the launcher cancels the shot.
static func is_cancelled(release_pos: Vector2, launcher_pos: Vector2) -> bool:
	return release_pos.y > launcher_pos.y


## Simulate a shot. Returns a Dictionary:
##   points: PackedVector2Array (start, bounce points, end)
##   bounce_count: int
##   hit_type: HIT_CEILING / HIT_BUBBLE / HIT_GUIDE_LIMIT / HIT_NONE
##   hit_cell: Vector2i (bubble hit, or (-1,-1))
##   snap_cell: Vector2i (empty cell to land in, or (-1,-1))
##   end_position: Vector2
##   angle: float (clamped angle actually used)
##   direction: Vector2 (initial direction)
##   teleport_count: int
##   teleport_segments: Array[int] (point index ending a jump)
static func simulate(grid: RefCounted, start: Vector2, angle_rad: float,
		max_bounces: int = -1, specials: RefCounted = null) -> Dictionary:
	var angle: float = clamp_angle(angle_rad)
	var direction: Vector2 = direction_for_angle(angle)
	var radius: float = grid.radius()
	var left_wall_x: float = grid.origin.x + radius
	var right_wall_x: float = grid.origin.x + grid.board_width() - radius
	var ceiling_y: float = grid.origin.y + radius

	var points := PackedVector2Array([start])
	var pos: Vector2 = start
	var bounce_count: int = 0
	var hit_type: String = HIT_NONE
	var hit_cell := Vector2i(-1, -1)
	var teleport_segments: Array[int] = []
	var used_portal_pairs: Dictionary = {}

	for step in range(MAX_STEPS):
		pos += direction * STEP_PX

		# Side walls: reflect, keeping the overshoot.
		if pos.x < left_wall_x or pos.x > right_wall_x:
			if max_bounces >= 0 and bounce_count >= max_bounces:
				pos.x = clampf(pos.x, left_wall_x, right_wall_x)
				points.append(pos)
				hit_type = HIT_GUIDE_LIMIT
				break
			if pos.x < left_wall_x:
				pos.x = left_wall_x + (left_wall_x - pos.x)
			else:
				pos.x = right_wall_x - (pos.x - right_wall_x)
			direction.x = -direction.x
			bounce_count += 1
			points.append(pos)

		# First bubble contact wins.
		var contact: Vector2i = _contact_cell(grid, pos)
		if contact != Vector2i(-1, -1):
			# Portal: exit the paired portal, same direction.
			if specials != null \
					and specials.type_at(contact) == "portal":
				var pair: Vector2i = specials.portal_pair(contact)
				var pair_key: String = "%s|%s" % [
						str(contact), str(pair)] \
						if str(contact) < str(pair) else "%s|%s" % [
						str(pair), str(contact)]
				if pair != Vector2i(-1, -1) \
						and not used_portal_pairs.has(pair_key):
					used_portal_pairs[pair_key] = true
					points.append(pos)
					pos = grid.cell_center(pair) \
							+ direction * grid.diameter * 0.62
					pos.x = clampf(pos.x, left_wall_x, right_wall_x)
					points.append(pos)
					teleport_segments.append(points.size() - 1)
					continue
			hit_type = HIT_BUBBLE
			hit_cell = contact
			break

		# Ceiling contact: centre reaches row-0 centre height.
		if pos.y <= ceiling_y:
			pos.y = ceiling_y
			hit_type = HIT_CEILING
			break

	if points[points.size() - 1] != pos:
		points.append(pos)

	var snap_cell := Vector2i(-1, -1)
	if hit_type == HIT_CEILING:
		snap_cell = _nearest_empty_in_row(grid, pos, 0)
	elif hit_type == HIT_BUBBLE:
		snap_cell = grid.nearest_empty_neighbour(pos, hit_cell)
	if (hit_type == HIT_CEILING or hit_type == HIT_BUBBLE) \
			and snap_cell == Vector2i(-1, -1):
		snap_cell = grid.nearest_empty_cell(pos)

	return {
		"points": points,
		"bounce_count": bounce_count,
		"hit_type": hit_type,
		"hit_cell": hit_cell,
		"snap_cell": snap_cell,
		"end_position": pos,
		"angle": angle,
		"direction": direction_for_angle(angle),
		"teleport_count": teleport_segments.size(),
		"teleport_segments": teleport_segments,
	}


## Fireball booster path (task 3.3): same sub-steps, wall
## reflection and portal teleport as simulate(), but bubble
## contact does NOT stop the shot — it ploughs through the
## board until it reaches the ceiling. The aim guide calls this
## with max_bounces = GUIDE_MAX_BOUNCES, the real shot with -1,
## so guide and shot agree exactly as with normal shots.
## snap_cell is always (-1,-1): a fireball never lands.
static func simulate_piercing(grid: RefCounted, start: Vector2,
		angle_rad: float, max_bounces: int = -1,
		specials: RefCounted = null) -> Dictionary:
	var angle: float = clamp_angle(angle_rad)
	var direction: Vector2 = direction_for_angle(angle)
	var radius: float = grid.radius()
	var left_wall_x: float = grid.origin.x + radius
	var right_wall_x: float = grid.origin.x + grid.board_width() - radius
	var ceiling_y: float = grid.origin.y + radius
	var points := PackedVector2Array([start])
	var pos: Vector2 = start
	var bounce_count: int = 0
	var hit_type: String = HIT_NONE
	var teleport_segments: Array[int] = []
	var used_portal_pairs: Dictionary = {}
	for step in range(MAX_STEPS):
		pos += direction * STEP_PX
		if pos.x < left_wall_x or pos.x > right_wall_x:
			if max_bounces >= 0 and bounce_count >= max_bounces:
				pos.x = clampf(pos.x, left_wall_x, right_wall_x)
				points.append(pos)
				hit_type = HIT_GUIDE_LIMIT
				break
			if pos.x < left_wall_x:
				pos.x = left_wall_x + (left_wall_x - pos.x)
			else:
				pos.x = right_wall_x - (pos.x - right_wall_x)
			direction.x = -direction.x
			bounce_count += 1
			points.append(pos)
		# Portals still teleport a fireball (once per pair).
		if specials != null:
			var contact: Vector2i = _contact_cell(grid, pos)
			if contact != Vector2i(-1, -1) \
					and specials.type_at(contact) == "portal":
				var pair: Vector2i = specials.portal_pair(contact)
				var pair_key: String = "%s|%s" % [
						str(contact), str(pair)] \
						if str(contact) < str(pair) else "%s|%s" % [
						str(pair), str(contact)]
				if pair != Vector2i(-1, -1) \
						and not used_portal_pairs.has(pair_key):
					used_portal_pairs[pair_key] = true
					points.append(pos)
					pos = grid.cell_center(pair) \
							+ direction * grid.diameter * 0.62
					pos.x = clampf(pos.x, left_wall_x, right_wall_x)
					points.append(pos)
					teleport_segments.append(points.size() - 1)
					continue
		if pos.y <= ceiling_y:
			pos.y = ceiling_y
			hit_type = HIT_CEILING
			break
	if points[points.size() - 1] != pos:
		points.append(pos)
	return {
		"points": points,
		"bounce_count": bounce_count,
		"hit_type": hit_type,
		"hit_cell": Vector2i(-1, -1),
		"snap_cell": Vector2i(-1, -1),
		"end_position": pos,
		"angle": angle,
		"direction": direction_for_angle(angle),
		"teleport_count": teleport_segments.size(),
		"teleport_segments": teleport_segments,
	}


static func _contact_cell(grid: RefCounted, pos: Vector2) -> Vector2i:
	# Only centres within one diameter can touch, so only a small
	# window around the position needs checking (task 4.2: the bot
	# simulates ~71 angles per shot; scanning every occupied cell
	# per 8px sub-step made that seconds per shot). Row/col order
	# and <= tie-breaking match the old full scan exactly.
	# Window is 3x3 (task 5.3): centres two rows/cols away are
	# >= 1.29 diameters away, so they can never touch. Squared
	# distances, same order and <= tie-breaking as before.
	var best := Vector2i(-1, -1)
	var best_dist_sq: float = grid.diameter * grid.diameter
	var radius: float = grid.radius()
	var row_height: float = grid.row_height()
	var approx_row: int = int(round(
			(pos.y - grid.origin.y - radius) / row_height))
	for row in range(maxi(0, approx_row - 1),
			mini(grid.max_rows, approx_row + 2)):
		var shift: float = radius if row % 2 != 0 else 0.0
		var approx_col: int = int(round(
				(pos.x - grid.origin.x - radius - shift)
				/ grid.diameter))
		var centre_y: float = grid.origin.y + radius \
				+ float(row) * row_height
		var dy: float = pos.y - centre_y
		if dy * dy > best_dist_sq:
			continue
		for col in range(maxi(0, approx_col - 1),
				mini(grid.row_width(row), approx_col + 2)):
			var cell := Vector2i(col, row)
			if not grid.is_occupied(cell):
				continue
			var centre_x: float = grid.origin.x + radius + shift \
					+ float(col) * grid.diameter
			var dx: float = pos.x - centre_x
			var dist_sq: float = dx * dx + dy * dy
			if dist_sq <= best_dist_sq:
				best_dist_sq = dist_sq
				best = cell
	return best


static func _nearest_empty_in_row(grid: RefCounted, pos: Vector2,
		row: int) -> Vector2i:
	var best := Vector2i(-1, -1)
	var best_dist: float = INF
	for col in range(grid.row_width(row)):
		var cell := Vector2i(col, row)
		if grid.is_occupied(cell):
			continue
		var dist: float = pos.distance_squared_to(grid.cell_center(cell))
		if dist < best_dist:
			best_dist = dist
			best = cell
	return best
