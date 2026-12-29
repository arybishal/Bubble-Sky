class_name BotPlayer
extends RefCounted
## Greedy booster-free bot (task 4.2). Pure core: no UI, no files.
##
## Plays the real GameSession (seeded queue, goals, specials,
## ceiling) through the real Trajectory. For each shot it tries
## the current and swapped colours over a bounded fan of angles,
## dedupes identical landing cells (the old simulate_levels bot
## re-evaluated the same cell for every angle), clones the session
## per distinct candidate, and picks the best value. Boosters are
## never armed: a bot win proves the level needs no booster.
##
## Hard caps everywhere (a previous unbounded sim hung): shots,
## angles, evaluations per shot, evaluations per level, and a
## wall-clock budget per level. Hitting a cap is reported in the
## result (capped / timeout), never a hang. Deterministic: fixed
## iteration order, strict-greater tie break, seeded queue; the
## only nondeterminism is a wall-clock timeout abort.

const TrajectoryScript := preload("res://scripts/core/trajectory.gd")
const GameSessionScript := preload("res://scripts/core/game_session.gd")
const LevelGeneratorScript := preload(
		"res://scripts/core/level_generator.gd")

const LAUNCHER := Vector2(540.0, 1700.0)
const ORIGIN := Vector2(12.0, 236.0)

const DEFAULT_ANGLE_MIN: int = -70
const DEFAULT_ANGLE_MAX: int = 70
const DEFAULT_ANGLE_STEP: int = 2
const DEFAULT_MAX_EVALS_PER_SHOT: int = 400
const DEFAULT_MAX_TOTAL_EVALS: int = 8000
const DEFAULT_MAX_TIME_MS: int = 10000
## Absolute shot ceiling even if a level/option asks for more.
const HARD_MAX_SHOTS: int = 200
const HARD_MAX_ANGLES: int = 361


## Play one parsed LevelData. Options (all optional, all clamped):
## max_shots, angle_min, angle_max, angle_step,
## max_evals_per_shot, max_total_evals, max_time_ms.
## Returns a JSON-ready result dictionary.
static func play(level: RefCounted, options: Dictionary = {}) -> Dictionary:
	var started_ms: int = Time.get_ticks_msec()
	var max_shots: int = clampi(
			int(options.get("max_shots", level.shots)), 0, HARD_MAX_SHOTS)
	var max_time_ms: int = maxi(0,
			int(options.get("max_time_ms", DEFAULT_MAX_TIME_MS)))
	var max_total_evals: int = maxi(0, int(options.get(
			"max_total_evals", DEFAULT_MAX_TOTAL_EVALS)))
	var session: RefCounted = GameSessionScript.new()
	session.start(level, ORIGIN)
	var moves: Array = []
	var evals: int = 0
	var capped: bool = false
	var timed_out: bool = false
	var no_move: bool = false
	# Bounded loop: at most max_shots iterations, each bounded below.
	for _shot in range(max_shots):
		if not session.is_playing() or not session.can_shoot():
			break
		if _over_time(started_ms, max_time_ms):
			timed_out = true
			break
		if evals >= max_total_evals:
			capped = true
			break
		var budget: int = mini(
				int(options.get("max_evals_per_shot",
						DEFAULT_MAX_EVALS_PER_SHOT)),
				max_total_evals - evals)
		var move: Dictionary = _best_move(session, options, budget,
				started_ms, max_time_ms)
		evals += int(move["evals"])
		capped = capped or bool(move["capped"])
		if bool(move["timeout"]):
			timed_out = true
			break
		if not bool(move["found"]):
			no_move = true
			break
		if bool(move["swap"]):
			session.swap()
		session.begin_shot()
		session.land_bubble(move["cell"])
		moves.append({
			"swap": bool(move["swap"]),
			"angle": int(move["angle"]),
			"cell": [int(move["cell"].x), int(move["cell"].y)],
		})
	var won: bool = session.state == GameSessionScript.STATE_WON
	var progress: Array[int] = session.goal_tracker.progress(session.grid)
	var lose_reason: String = session.lose_reason
	if not won and lose_reason == "":
		if timed_out:
			lose_reason = "timeout"
		elif capped:
			lose_reason = "eval_cap"
		elif no_move:
			lose_reason = "no_move"
		elif moves.size() >= max_shots and max_shots < level.shots:
			lose_reason = "shot_cap"
	return {
		"level_id": level.id,
		"world": level.world,
		"goal": level.goal,
		"difficulty": LevelGeneratorScript.difficulty_for_level(level.id),
		"won": won,
		"lose_reason": lose_reason,
		"shots_used": moves.size(),
		"shots_allowed": level.shots,
		"score": session.score,
		"stars": session.stars,
		"unused_shot_bonus": session.unused_shot_bonus,
		"bubbles_left": session.grid.bubble_count(),
		"goal_done": progress[0],
		"goal_total": progress[1],
		"evals": evals,
		"capped": capped,
		"timeout": timed_out,
		"elapsed_ms": Time.get_ticks_msec() - started_ms,
		"moves": moves,
	}


static func _over_time(started_ms: int, max_time_ms: int) -> bool:
	return max_time_ms > 0 \
			and Time.get_ticks_msec() - started_ms > max_time_ms


## Best distinct (swap, landing cell) by cloned-session value.
## At most HARD_MAX_ANGLES trajectory sims and `budget` evaluations.
static func _best_move(session: RefCounted, options: Dictionary,
		budget: int, started_ms: int, max_time_ms: int) -> Dictionary:
	var angle_min: int = clampi(int(options.get("angle_min",
			DEFAULT_ANGLE_MIN)), -75, 75)
	var angle_max: int = clampi(int(options.get("angle_max",
			DEFAULT_ANGLE_MAX)), angle_min, 75)
	var angle_step: int = maxi(1, int(options.get("angle_step",
			DEFAULT_ANGLE_STEP)))
	# Collect distinct candidates first (deterministic order:
	# no-swap before swap, angles ascending, first angle wins).
	var candidates: Array = []
	var seen: Dictionary = {}
	var angle_count: int = 0
	# Trajectory does not depend on colour: simulate each angle
	# once (with specials, so portals teleport), then offer the
	# landing cell to both the current and swapped colours.
	var angle: int = angle_min
	while angle <= angle_max and angle_count < HARD_MAX_ANGLES:
		angle_count += 1
		var sim: Dictionary = TrajectoryScript.simulate(
				session.grid, LAUNCHER, deg_to_rad(float(angle)),
				-1, session.specials)
		var cell: Vector2i = sim["snap_cell"]
		if cell != Vector2i(-1, -1) and not seen.has(cell):
			seen[cell] = true
			for use_swap in [false, true]:
				candidates.append({"swap": use_swap, "cell": cell,
						"angle": angle})
		angle += angle_step
	var best: Dictionary = {"found": false, "swap": false,
			"cell": Vector2i(-1, -1), "angle": 0, "value": -INF,
			"evals": 0, "capped": false, "timeout": false}
	var evals: int = 0
	for candidate in candidates:
		if evals >= budget:
			best["capped"] = true
			break
		if _over_time(started_ms, max_time_ms):
			best["timeout"] = true
			break
		var color: int = session.next_color if bool(candidate["swap"]) \
				else session.current_color
		var value: float = _evaluate(session, candidate["cell"], color)
		evals += 1
		if value > float(best["value"]):
			best = {"found": true, "swap": bool(candidate["swap"]),
					"cell": candidate["cell"],
					"angle": int(candidate["angle"]), "value": value,
					"evals": evals, "capped": bool(best["capped"]),
					"timeout": false}
	best["evals"] = evals
	return best


## Value of landing `color` in `cell`, by real rules on a clone:
## score, goal collections and boss damage dominate; thaw/unlock/
## reveal help; losing is terrible; keep the board high and small;
## setup bonuses beside marked targets / the boss.
static func _evaluate(session: RefCounted, cell: Vector2i,
		color: int) -> float:
	var grid: RefCounted = session.grid
	var copy: RefCounted = session.clone_for_evaluation()
	copy.current_color = color
	copy.shots_left = maxi(copy.shots_left, 1)
	copy.begin_shot()
	var result: Dictionary = copy.land_bubble(cell)
	var value: float = float(result["score_delta"])
	value += float(result["goal_collected"].size()) * 5000.0
	value += float(result["boss_damage"]) * 3000.0
	value += float(result["thawed"].size()
			+ result["unlocked"].size()
			+ result["revealed"].size()) * 80.0
	if copy.state == GameSessionScript.STATE_WON:
		value += 10000.0
	elif copy.state == GameSessionScript.STATE_LOST:
		value -= 10000.0
	for target in session.goal_tracker.remaining_targets():
		if grid.neighbours(cell).has(target) \
				and grid.get_cell(target) == color:
			value += 60.0
	if session.goal_tracker.is_boss(session.goal_tracker.boss_cell) \
			and grid.neighbours(cell).has(
					session.goal_tracker.boss_cell):
		value += 60.0
	var lowest_row: int = 0
	for occupied in copy.grid.occupied_cells():
		lowest_row = maxi(lowest_row,
				occupied.y + copy.grid.ceiling_drops)
	value -= float(lowest_row) * 2.0
	value -= float(copy.grid.bubble_count()) * 0.1
	for neighbour in grid.neighbours(cell):
		if grid.get_cell(neighbour) == color:
			value += 1.0
	return value
