class_name Trajectory
extends RefCounted
## Shot trajectory simulation. Pure core logic: no UI calls.
##
## The aim guide and the real shot MUST use this exact function
## (docs/TECH_SPEC.md), and v1.0.5 the guide is no longer capped
## at 2 bounces: guide and shot both simulate unlimited bounces,
## so the dotted line always ends exactly where the shot lands.
##
## Exact swept collision (v1.0.5): each straight segment solves
## analytically for the earliest event along it - wall crossing,
## ceiling contact, or swept circle contact with a board bubble
## (centre distance == one diameter). No fixed sub-steps, so no
## overshoot into a bubble, no tunnelling through a gap, and the
## snap cell is chosen from the true contact point. That was the
## old divergence: 8 px steps stopped up to 8 px inside the hit
## bubble, which flipped the nearest-empty-neighbour choice at
## gap/edge shots so balls landed beside where the guide pointed.
##
## Portals: when the shot touches a portal cell it teleports to
## the paired portal and continues in the same direction, at
## most once per pair per shot. `teleport_segments` lists point
## indices whose incoming segment is the jump.

const MAX_ANGLE_DEG: float = 75.0 # from vertical; cannot aim downward
const GUIDE_MAX_BOUNCES: int = -1 # v1.0.5: guide == shot, unlimited
const MAX_SEGMENTS: int = 64 # safety cap, never reached in normal play
const SHOT_SPEED_PX_PER_SEC: float = 2400.0
const EPS: float = 0.001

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
##   points, bounce_count, hit_type, hit_cell, snap_cell,
##   end_position, angle, direction, teleport_count,
##   teleport_segments (see header).
static func simulate(grid: RefCounted, start: Vector2, angle_rad: float,
		max_bounces: int = -1, specials: RefCounted = null) -> Dictionary:
	return _simulate(grid, start, angle_rad, max_bounces, specials, false)


## Fireball booster path: same exact segments, wall reflection
## and portal teleport, but bubble contact does NOT stop the
## shot - it ploughs through until the ceiling. snap_cell is
## always (-1,-1): a fireball never lands.
static func simulate_piercing(grid: RefCounted, start: Vector2,
		angle_rad: float, max_bounces: int = -1,
		specials: RefCounted = null) -> Dictionary:
	return _simulate(grid, start, angle_rad, max_bounces, specials, true)


static func _simulate(grid: RefCounted, start: Vector2, angle_rad: float,
		max_bounces: int, specials: RefCounted,
		piercing: bool) -> Dictionary:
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

	for segment in range(MAX_SEGMENTS):
		# Earliest exact event along this straight segment.
		var best_t: float = INF
		var event: String = ""
		var event_cell := Vector2i(-1, -1)

		# Bubble contact (swept circle vs every occupied centre;
		# segments are few, so the full scan is cheap and exact).
		if not piercing or specials != null:
			var hit: Array = _earliest_bubble(grid, pos, direction,
					specials, piercing, used_portal_pairs)
			if not hit.is_empty() and float(hit[0]) < best_t:
				best_t = float(hit[0])
				event = "bubble"
				event_cell = hit[1]

		# Ceiling contact: centre reaches row-0 centre height.
		if direction.y < -EPS:
			var t_ceiling: float = (ceiling_y - pos.y) / direction.y
			if t_ceiling >= 0.0 and t_ceiling < best_t - EPS:
				best_t = t_ceiling
				event = "ceiling"
				event_cell = Vector2i(-1, -1)

		# Side wall crossing.
		var t_wall: float = INF
		if direction.x > EPS:
			t_wall = (right_wall_x - pos.x) / direction.x
		elif direction.x < -EPS:
			t_wall = (left_wall_x - pos.x) / direction.x
		if t_wall >= 0.0 and t_wall < best_t - EPS:
			best_t = t_wall
			event = "wall"
			event_cell = Vector2i(-1, -1)

		if event == "":
			break
		pos = pos + direction * best_t

		if event == "wall":
			if max_bounces >= 0 and bounce_count >= max_bounces:
				points.append(pos)
				hit_type = HIT_GUIDE_LIMIT
				break
			pos.x = clampf(pos.x, left_wall_x, right_wall_x)
			direction.x = -direction.x
			bounce_count += 1
			points.append(pos)
			# Nudge off the wall so the next segment starts clean.
			pos += direction * EPS
			continue

		if event == "ceiling":
			pos.y = ceiling_y
			hit_type = HIT_CEILING
			break

		# Bubble contact at the exact touch point.
		var contact: Vector2i = event_cell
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
		if piercing:
			# Non-portal bubble: plough through (only reachable
			# when specials exist; step past the contact).
			pos += direction * EPS
			continue
		hit_type = HIT_BUBBLE
		hit_cell = contact
		break

	if points[points.size() - 1] != pos:
		points.append(pos)

	var snap_cell := Vector2i(-1, -1)
	if not piercing:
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


## Earliest swept contact with an occupied bubble centre along
## the ray pos + t*direction: solves |pos + t*d - centre| ==
## diameter exactly. Returns [t, cell] or [] when nothing is hit.
## Piercing shots only stop for portal cells.
static func _earliest_bubble(grid: RefCounted, pos: Vector2,
		direction: Vector2, specials: RefCounted,
		piercing: bool, used_portal_pairs: Dictionary) -> Array:
	var diameter: float = grid.diameter
	var best_t: float = INF
	var best_cell := Vector2i(-1, -1)
	for row in range(grid.max_rows):
		# Centres far below the ray start cannot be hit first;
		# still scan all rows for exactness (board is small).
		for col in range(grid.row_width(row)):
			var cell := Vector2i(col, row)
			if not grid.is_occupied(cell):
				continue
			if piercing and (specials == null
					or specials.type_at(cell) != "portal"):
				continue
			if piercing and specials != null \
					and specials.type_at(cell) == "portal":
				var pair2: Vector2i = specials.portal_pair(cell)
				var key2: String = "%s|%s" % [str(cell), str(pair2)] \
						if str(cell) < str(pair2) else \
						"%s|%s" % [str(pair2), str(cell)]
				if used_portal_pairs.has(key2):
					continue
			var rel: Vector2 = pos - grid.cell_center(cell)
			var b: float = rel.dot(direction)
			var c: float = rel.length_squared() \
					- diameter * diameter
			var disc: float = b * b - c
			if disc < 0.0:
				continue
			var t: float = -b - sqrt(disc)
			if t < -EPS:
				# Already overlapping and moving away: no hit.
				# Overlapping and moving in: contact now.
				if c < 0.0 and b < 0.0:
					t = 0.0
				else:
					continue
			t = maxf(t, 0.0)
			if t < best_t - EPS:
				best_t = t
				best_cell = cell
	if best_cell == Vector2i(-1, -1):
		return []
	return [best_t, best_cell]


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
