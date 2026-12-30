extends SceneTree
## Headless test runner (task 1.2).
## Run: godot --headless --path . --script res://tests/run_tests.gd
## Prints pass/fail counts; exits nonzero if any check fails.

const HexGridScript := preload("res://scripts/core/hex_grid.gd")
const LevelLoaderScript := preload("res://scripts/core/level_loader.gd")
const BubbleTypesScript := preload("res://scripts/core/bubble_types.gd")
const TrajectoryScript := preload("res://scripts/core/trajectory.gd")
const NextBubblePickerScript := preload(
		"res://scripts/core/next_bubble_picker.gd")
const GameSessionScript := preload("res://scripts/core/game_session.gd")
const FxLogicScript := preload("res://scripts/core/fx_logic.gd")
const AudioLogicScript := preload("res://scripts/core/audio_logic.gd")
const UiLogicScript := preload("res://scripts/core/ui_logic.gd")
const ProgressStoreScript := preload(
		"res://scripts/game/progress_store.gd")
const EconomyScript := preload("res://scripts/core/economy.gd")
const SaveSystemScript := preload("res://scripts/core/save_system.gd")
const ShopLogicScript := preload("res://scripts/core/shop_logic.gd")
const MapLogicScript := preload("res://scripts/core/map_logic.gd")
const LevelValidatorScript := preload(
		"res://scripts/core/level_validator.gd")
const LevelGeneratorScript := preload(
		"res://scripts/core/level_generator.gd")
const BotPlayerScript := preload("res://scripts/core/bot_player.gd")
const BotReportScript := preload("res://scripts/core/bot_report.gd")
const LevelTuningScript := preload("res://scripts/core/level_tuning.gd")
const AdsLogicScript := preload("res://scripts/core/ads_logic.gd")
const AdsServiceScript := preload(
		"res://scripts/services/ads_service.gd")
const BillingServiceScript := preload(
		"res://scripts/services/billing_service.gd")
const ConsentServiceScript := preload(
		"res://scripts/services/consent_service.gd")
const ConsentLogicScript := preload(
		"res://scripts/core/consent_logic.gd")
const AnalyticsLogicScript := preload(
		"res://scripts/core/analytics_logic.gd")
const AnalyticsServiceScript := preload(
		"res://scripts/services/analytics_service.gd")
const CrashServiceScript := preload(
		"res://scripts/services/crash_service.gd")
const PrivacyPolicyTextScript := preload(
		"res://scripts/core/privacy_policy_text.gd")
const UpdateLogicScript := preload(
		"res://scripts/core/update_logic.gd")

const LAUNCHER := Vector2(540.0, 1700.0)

var _passed: int = 0
var _failed: int = 0


func _init() -> void:
	_test_row_widths_and_validity()
	_test_neighbours()
	_test_pixel_round_trip()
	_test_storage_and_snap()
	_test_ceiling_drop_parity()
	_test_loader_loads_levels()
	_test_validator_rejects_bad_levels()
	_test_trajectory_ceiling_and_snap()
	_test_trajectory_bounce_and_guide()
	_test_trajectory_bubble_contact()
	_test_angle_clamp_and_cancel()
	_test_next_bubble_picker()
	_test_match_pop()
	_test_floating_drop()
	_test_session_scoring()
	_test_session_win_lose()
	_test_session_queue_and_shots()
	_test_art_assets()
	_test_fx_logic()
	_test_audio()
	_test_ui_logic()
	_test_goals()
	_test_specials_ceiling()
	_test_economy_boosters_lives()
	_test_save_system()
	_test_progress_persistence()
	_test_shop_logic()
	_test_map_logic()
	_test_level_validator_generator()
	_test_bot_and_report()
	_test_levels_1_100_and_tuning()
	_test_ads_and_purchases()
	_test_analytics_consent_privacy()
	_test_performance_regressions()
	_test_update_logic_and_release_prep()
	_test_v104_game_look()
	_test_v105_fixes()
	_test_v109()
	print("TESTS: %d passed, %d failed" % [_passed, _failed])
	quit(1 if _failed > 0 else 0)


func _check(condition: bool, name: String) -> void:
	if condition:
		_passed += 1
	else:
		_failed += 1
		print("FAIL: ", name)


func _check_cells(actual: Array, expected: Array, name: String) -> void:
	var a: Array = actual.duplicate()
	var e: Array = expected.duplicate()
	var by_pos := func(p: Vector2i, q: Vector2i) -> bool:
		return p.y < q.y or (p.y == q.y and p.x < q.x)
	a.sort_custom(by_pos)
	e.sort_custom(by_pos)
	_check(a == e, "%s (got %s, expected %s)" % [name, str(a), str(e)])


func _test_row_widths_and_validity() -> void:
	var grid: RefCounted = HexGridScript.new()
	_check(grid.row_width(0) == 11, "even row width 11")
	_check(grid.row_width(1) == 10, "odd row width 10")
	_check(grid.row_width(2) == 11, "row 2 width 11")
	_check(grid.row_width(3) == 10, "row 3 width 10")
	_check(grid.is_valid_cell(Vector2i(10, 0)), "col 10 valid on even row")
	_check(not grid.is_valid_cell(Vector2i(10, 1)), "col 10 invalid on odd row")
	_check(grid.is_valid_cell(Vector2i(9, 1)), "col 9 valid on odd row")
	_check(not grid.is_valid_cell(Vector2i(-1, 0)), "negative col invalid")
	_check(not grid.is_valid_cell(Vector2i(0, -1)), "negative row invalid")
	_check(not grid.is_valid_cell(Vector2i(0, grid.max_rows)),
			"row at max_rows invalid")


func _test_neighbours() -> void:
	var grid: RefCounted = HexGridScript.new()
	# Interior even row: adjacent odd rows contribute cols col-1 and col.
	_check_cells(grid.neighbours(Vector2i(5, 2)), [
		Vector2i(4, 2), Vector2i(6, 2),
		Vector2i(4, 1), Vector2i(5, 1),
		Vector2i(4, 3), Vector2i(5, 3),
	], "even-row interior neighbours")
	# Interior odd row: adjacent even rows contribute cols col and col+1.
	_check_cells(grid.neighbours(Vector2i(5, 3)), [
		Vector2i(4, 3), Vector2i(6, 3),
		Vector2i(5, 2), Vector2i(6, 2),
		Vector2i(5, 4), Vector2i(6, 4),
	], "odd-row interior neighbours")
	# Corners and edges.
	_check_cells(grid.neighbours(Vector2i(0, 0)), [
		Vector2i(1, 0), Vector2i(0, 1),
	], "top-left corner neighbours")
	_check_cells(grid.neighbours(Vector2i(10, 0)), [
		Vector2i(9, 0), Vector2i(9, 1),
	], "top-right corner neighbours")
	_check_cells(grid.neighbours(Vector2i(0, 1)), [
		Vector2i(1, 1), Vector2i(0, 0), Vector2i(1, 0),
		Vector2i(0, 2), Vector2i(1, 2),
	], "odd-row left edge neighbours")
	_check_cells(grid.neighbours(Vector2i(9, 1)), [
		Vector2i(8, 1), Vector2i(9, 0), Vector2i(10, 0),
		Vector2i(9, 2), Vector2i(10, 2),
	], "odd-row right edge neighbours")
	_check_cells(grid.neighbours(Vector2i(10, 2)), [
		Vector2i(9, 2), Vector2i(9, 1), Vector2i(9, 3),
	], "even-row right edge neighbours")
	_check(grid.neighbours(Vector2i(10, 1)).is_empty(),
			"invalid cell has no neighbours")
	# Neighbour relation is symmetric for every cell in the first 6 rows.
	var symmetric: bool = true
	for row in range(6):
		for col in range(grid.row_width(row)):
			var cell := Vector2i(col, row)
			for neighbour in grid.neighbours(cell):
				if not grid.neighbours(neighbour).has(cell):
					symmetric = false
	_check(symmetric, "neighbour relation symmetric (rows 0-5)")


func _test_pixel_round_trip() -> void:
	var grid: RefCounted = HexGridScript.new()
	var ok: bool = true
	for row in range(8):
		for col in range(grid.row_width(row)):
			var cell := Vector2i(col, row)
			if grid.pixel_to_cell(grid.cell_center(cell)) != cell:
				ok = false
	_check(ok, "pixel round-trip for all cells in rows 0-7")
	# Odd rows are shifted half a diameter right.
	var dx: float = grid.cell_center(Vector2i(0, 1)).x \
			- grid.cell_center(Vector2i(0, 0)).x
	_check(is_equal_approx(dx, grid.radius()), "odd row shifted by radius")
	# Adjacent-row neighbours are one diameter away (touching bubbles).
	var centre: Vector2 = grid.cell_center(Vector2i(5, 2))
	var touching: bool = true
	for neighbour in grid.neighbours(Vector2i(5, 2)):
		if not is_equal_approx(
				centre.distance_to(grid.cell_center(neighbour)),
				grid.diameter):
			touching = false
	_check(touching, "all neighbours exactly one diameter away")


func _test_storage_and_snap() -> void:
	var grid: RefCounted = HexGridScript.new()
	var red: int = BubbleTypesScript.BubbleColor.RED
	var blue: int = BubbleTypesScript.BubbleColor.BLUE
	_check(grid.set_cell(Vector2i(5, 2), red), "set_cell valid")
	_check(grid.get_cell(Vector2i(5, 2)) == red, "get_cell returns colour")
	_check(grid.is_occupied(Vector2i(5, 2)), "cell occupied after set")
	_check(not grid.set_cell(Vector2i(10, 1), red),
			"set_cell rejects invalid cell")
	_check(not grid.set_cell(Vector2i(0, 0), 99),
			"set_cell rejects invalid colour")
	grid.set_cell(Vector2i(6, 2), blue)
	_check(grid.bubble_count() == 2, "bubble_count")
	_check(grid.colours_present() == [red, blue], "colours_present sorted")
	# Snap: nearest empty neighbour of an occupied cell.
	var target: Vector2 = grid.cell_center(Vector2i(5, 3))
	_check(grid.nearest_empty_neighbour(target, Vector2i(5, 2))
			== Vector2i(5, 3), "nearest_empty_neighbour picks closest")
	_check(grid.nearest_empty_cell(grid.cell_center(Vector2i(0, 0)))
			== Vector2i(0, 0), "nearest_empty_cell finds empty cell")
	grid.clear_cell(Vector2i(5, 2))
	_check(grid.is_empty(Vector2i(5, 2)), "clear_cell empties cell")


func _test_ceiling_drop_parity() -> void:
	var grid: RefCounted = HexGridScript.new()
	var cell := Vector2i(10, 2) # col 10 only exists on even rows
	grid.set_cell(cell, BubbleTypesScript.BubbleColor.GREEN)
	var neighbours_before: Array = grid.neighbours(cell)
	var centre_before: Vector2 = grid.cell_center(cell)
	grid.drop_ceiling()
	_check(grid.row_width(2) == 11, "row width unchanged after ceiling drop")
	_check(grid.is_valid_cell(cell), "cell still valid after ceiling drop")
	_check(grid.neighbours(cell) == neighbours_before,
			"neighbours unchanged after ceiling drop")
	var centre_after: Vector2 = grid.cell_center(cell)
	_check(is_equal_approx(centre_after.x, centre_before.x),
			"ceiling drop does not shift x (parity preserved)")
	_check(is_equal_approx(centre_after.y - centre_before.y,
			grid.row_height()), "ceiling drop shifts board down one row")
	_check(grid.ceiling_drops == 1, "ceiling_drops counted")


func _test_loader_loads_levels() -> void:
	var loader: RefCounted = LevelLoaderScript.new()
	for level_id in range(1, 6):
		var level: RefCounted = loader.load_level_by_id(level_id)
		_check(level != null, "level %d loads (%s)"
				% [level_id, str(loader.last_errors)])
		if level == null:
			continue
		_check(level.id == level_id, "level %d id" % level_id)
		_check(level.world == 1, "level %d world 1" % level_id)
		_check(level.row_count() == 5, "level %d has 5 starting rows"
				% level_id)
		_check(level.shots > 0, "level %d shots positive" % level_id)
		_check(level.star_thresholds.size() == 3,
				"level %d has 3 star thresholds" % level_id)
		var colours: int = level.colours_used().size()
		_check(colours >= 3 and colours <= 4,
				"level %d uses 3-4 colours (got %d)" % [level_id, colours])
		var grid: RefCounted = level.to_grid()
		_check(grid.bubble_count() == level.bubble_count(),
				"level %d grid bubble count matches" % level_id)
	_check(loader.load_level_by_id(999) == null,
			"missing level returns null")
	_check(not loader.last_errors.is_empty(),
			"missing level reports an error")


func _valid_level_dict() -> Dictionary:
	return {
		"id": 99, "world": 1, "goal": "clear", "shots": 20,
		"star_thresholds": [300, 600, 900], "seed": 42,
		"rows": ["RRRBBBGGGYY", "RRRBBBGGGY", "RRRBBBGGGYY"],
	}


func _test_validator_rejects_bad_levels() -> void:
	var loader: RefCounted = LevelLoaderScript.new()
	_check(loader.validate(_valid_level_dict()).is_empty(),
			"validator accepts a valid level")

	var bad: Dictionary = _valid_level_dict()
	bad["rows"] = ["RRRBBBGGGYY", "RRRBBBGGGYY"] # odd row must be 10
	_check(not loader.validate(bad).is_empty(),
			"validator rejects wrong odd-row length")

	bad = _valid_level_dict()
	bad["rows"] = ["RRRBBBGGG", "RRRBBBGGGY"] # even row must be 11
	_check(not loader.validate(bad).is_empty(),
			"validator rejects wrong even-row length")

	bad = _valid_level_dict()
	bad["rows"] = ["RRRBBBGGGZX", "RRRBBBGGGY"]
	_check(not loader.validate(bad).is_empty(),
			"validator rejects invalid colour code")

	bad = _valid_level_dict()
	bad["star_thresholds"] = [900, 600, 300]
	_check(not loader.validate(bad).is_empty(),
			"validator rejects descending star thresholds")

	bad = _valid_level_dict()
	bad["star_thresholds"] = [300, 300, 900]
	_check(not loader.validate(bad).is_empty(),
			"validator rejects equal star thresholds")

	bad = _valid_level_dict()
	bad["shots"] = 0
	_check(not loader.validate(bad).is_empty(),
			"validator rejects zero shots")

	bad = _valid_level_dict()
	bad.erase("seed")
	_check(not loader.validate(bad).is_empty(),
			"validator rejects missing seed")

	bad = _valid_level_dict()
	bad["goal"] = "destroy"
	_check(not loader.validate(bad).is_empty(),
			"validator rejects unknown goal")

	bad = _valid_level_dict()
	bad["rows"] = ["...........", ".........."]
	_check(not loader.validate(bad).is_empty(),
			"validator rejects level with no bubbles")

	_check(loader.parse_level(bad) == null,
			"parse_level returns null for invalid level")


func _test_trajectory_ceiling_and_snap() -> void:
	var grid: RefCounted = HexGridScript.new()
	# Straight up from x=540 (centre of col 5) on an empty board.
	var result: Dictionary = TrajectoryScript.simulate(grid, LAUNCHER, 0.0)
	_check(result["hit_type"] == TrajectoryScript.HIT_CEILING,
			"straight shot hits ceiling")
	_check(result["bounce_count"] == 0, "straight shot has no bounces")
	_check(result["snap_cell"] == Vector2i(5, 0),
			"straight shot snaps to row 0 col 5 (got %s)"
			% str(result["snap_cell"]))
	_check(is_equal_approx(result["end_position"].y,
			grid.origin.y + grid.radius()),
			"ceiling contact at row-0 centre height")
	# Angled shot on empty board still lands in row 0.
	result = TrajectoryScript.simulate(grid, LAUNCHER, deg_to_rad(20.0))
	_check(result["hit_type"] == TrajectoryScript.HIT_CEILING,
			"angled empty-board shot hits ceiling")
	_check(result["snap_cell"].y == 0, "angled shot snaps into row 0")
	_check(grid.is_empty(result["snap_cell"]),
			"ceiling snap cell is empty")


func _test_trajectory_bounce_and_guide() -> void:
	var grid: RefCounted = HexGridScript.new()
	# -60 degrees: must bounce off the left wall and still land row 0.
	var result: Dictionary = TrajectoryScript.simulate(
			grid, LAUNCHER, deg_to_rad(-60.0))
	_check(result["bounce_count"] >= 1, "steep shot bounces off wall")
	_check(result["hit_type"] == TrajectoryScript.HIT_CEILING,
			"bounced shot reaches ceiling")
	_check(result["snap_cell"].y == 0, "bounced shot snaps into row 0")
	var left_x: float = grid.origin.x + grid.radius()
	var right_x: float = grid.origin.x + grid.board_width() - grid.radius()
	var inside: bool = true
	for point in result["points"]:
		if point.x < left_x - 0.01 or point.x > right_x + 0.01:
			inside = false
	_check(inside, "shot path stays inside walls")
	# Aim guide equals real shot when bounces <= 2 (same function).
	for degrees in [-45.0, -30.0, 0.0, 25.0, 55.0]:
		var shot: Dictionary = TrajectoryScript.simulate(
				grid, LAUNCHER, deg_to_rad(degrees))
		var guide: Dictionary = TrajectoryScript.simulate(
				grid, LAUNCHER, deg_to_rad(degrees),
				TrajectoryScript.GUIDE_MAX_BOUNCES)
		_check(shot["bounce_count"] <= 2,
				"angle %s bounces at most twice" % str(degrees))
		_check(guide["points"] == shot["points"]
				and guide["snap_cell"] == shot["snap_cell"],
				"guide path equals shot path at %s degrees" % str(degrees))
	# Guide stops after 2 bounces on a very steep shot; real shot goes on.
	var steep_shot: Dictionary = TrajectoryScript.simulate(
			grid, LAUNCHER, deg_to_rad(75.0))
	var steep_guide: Dictionary = TrajectoryScript.simulate(
			grid, LAUNCHER, deg_to_rad(75.0),
			TrajectoryScript.GUIDE_MAX_BOUNCES)
	_check(steep_shot["bounce_count"] > 2,
			"75-degree shot bounces more than twice")
	_check(steep_guide["bounce_count"] == steep_shot["bounce_count"]
			and steep_guide["points"] == steep_shot["points"]
			and steep_guide["snap_cell"] == steep_shot["snap_cell"],
			"v1.0.5: guide equals shot even past 2 bounces")


func _test_trajectory_bubble_contact() -> void:
	var grid: RefCounted = HexGridScript.new()
	grid.set_cell(Vector2i(5, 2), BubbleTypesScript.BubbleColor.RED)
	var result: Dictionary = TrajectoryScript.simulate(grid, LAUNCHER, 0.0)
	_check(result["hit_type"] == TrajectoryScript.HIT_BUBBLE,
			"shot stops at first bubble contact")
	_check(result["hit_cell"] == Vector2i(5, 2), "hit cell is the bubble")
	var snap: Vector2i = result["snap_cell"]
	_check(grid.neighbours(Vector2i(5, 2)).has(snap),
			"snap cell neighbours the hit bubble (got %s)" % str(snap))
	_check(grid.is_empty(snap), "bubble snap cell is empty")
	_check(snap == Vector2i(4, 3) or snap == Vector2i(5, 3),
			"head-on shot snaps below the hit bubble")
	# Shot must not pass through: end is below the hit bubble centre.
	_check(result["end_position"].y
			> grid.cell_center(Vector2i(5, 2)).y,
			"shot ends before passing the bubble")
	# Level 1 board: a real shot lands in a valid empty cell.
	var loader: RefCounted = LevelLoaderScript.new()
	var level: RefCounted = loader.load_level_by_id(1)
	var board: RefCounted = level.to_grid()
	board.origin = Vector2(12.0, 120.0)
	result = TrajectoryScript.simulate(board, LAUNCHER, deg_to_rad(10.0))
	_check(result["hit_type"] == TrajectoryScript.HIT_BUBBLE,
			"level 1 shot hits a bubble")
	_check(board.is_empty(result["snap_cell"]),
			"level 1 snap cell valid and empty")


func _test_angle_clamp_and_cancel() -> void:
	var limit: float = deg_to_rad(TrajectoryScript.MAX_ANGLE_DEG)
	_check(is_equal_approx(TrajectoryScript.clamp_angle(deg_to_rad(120.0)),
			limit), "angle clamped at +75 degrees")
	_check(is_equal_approx(TrajectoryScript.clamp_angle(deg_to_rad(-120.0)),
			-limit), "angle clamped at -75 degrees")
	_check(is_equal_approx(TrajectoryScript.clamp_angle(0.3), 0.3),
			"angle inside limits unchanged")
	# Aiming downward is clamped to the limit, never downward.
	var down_angle: float = TrajectoryScript.angle_from_points(
			LAUNCHER, LAUNCHER + Vector2(300, 400))
	_check(is_equal_approx(down_angle, limit),
			"aiming down-right clamps to +75 degrees")
	_check(TrajectoryScript.direction_for_angle(down_angle).y < 0.0,
			"clamped direction still points up")
	_check(is_equal_approx(TrajectoryScript.angle_from_points(
			LAUNCHER, LAUNCHER + Vector2(0, -500)), 0.0),
			"aiming straight up is angle 0")
	# Cancel zone: release below launcher cancels, above does not.
	_check(TrajectoryScript.is_cancelled(
			LAUNCHER + Vector2(0, 50), LAUNCHER),
			"release below launcher cancels")
	_check(not TrajectoryScript.is_cancelled(
			LAUNCHER + Vector2(0, -50), LAUNCHER),
			"release above launcher shoots")
	_check(not TrajectoryScript.is_cancelled(LAUNCHER, LAUNCHER),
			"release at launcher height shoots")


func _test_next_bubble_picker() -> void:
	var grid: RefCounted = HexGridScript.new()
	grid.set_cell(Vector2i(0, 0), BubbleTypesScript.BubbleColor.RED)
	grid.set_cell(Vector2i(1, 0), BubbleTypesScript.BubbleColor.BLUE)
	var picker: RefCounted = NextBubblePickerScript.new(1001)
	var only_present: bool = true
	var sequence_a: Array[int] = []
	for i in range(50):
		var color: int = picker.pick(grid)
		sequence_a.append(color)
		if color != BubbleTypesScript.BubbleColor.RED \
				and color != BubbleTypesScript.BubbleColor.BLUE:
			only_present = false
	_check(only_present, "next colour only from colours present")
	# Same seed repeats the same sequence.
	var picker_b: RefCounted = NextBubblePickerScript.new(1001)
	var sequence_b: Array[int] = []
	for i in range(50):
		sequence_b.append(picker_b.pick(grid))
	_check(sequence_a == sequence_b, "seeded picker sequence repeats")
	# Empty board yields EMPTY.
	var empty_grid: RefCounted = HexGridScript.new()
	_check(picker.pick(empty_grid) == BubbleTypesScript.BubbleColor.EMPTY,
			"empty board picks EMPTY")


# --- Task 1.4: match, pop, floating drop --------------------------------

const MatchResolverScript := preload(
		"res://scripts/core/match_resolver.gd")


func _grid_with(entries: Array) -> RefCounted:
	# entries: Array of [Vector2i cell, String colour code]
	var grid: RefCounted = HexGridScript.new()
	for entry in entries:
		grid.set_cell(entry[0],
				BubbleTypesScript.code_to_color(entry[1]))
	return grid


func _test_match_pop() -> void:
	# Exactly 3 connected pops, landed cell first in chain order.
	var grid: RefCounted = _grid_with([
		[Vector2i(0, 0), "R"], [Vector2i(1, 0), "R"],
		[Vector2i(2, 0), "R"]])
	var result: Dictionary = MatchResolverScript.resolve(
			grid, Vector2i(2, 0))
	_check(bool(result["matched"]), "exactly 3 pops")
	_check_cells(result["popped"],
			[Vector2i(0, 0), Vector2i(1, 0), Vector2i(2, 0)],
			"exactly 3 popped cells")
	_check(result["popped"][0] == Vector2i(2, 0),
			"pop chain order starts at landed cell")
	_check(result["popped_colors"].size() == 3,
			"popped colours parallel to popped cells")
	_check(grid.bubble_count() == 0, "board empty after exact-3 pop")
	_check(result["dropped"].is_empty(), "nothing drops after exact-3")

	# Two connected does not pop and nothing is removed.
	grid = _grid_with([[Vector2i(0, 0), "R"], [Vector2i(1, 0), "R"]])
	result = MatchResolverScript.resolve(grid, Vector2i(1, 0))
	_check(not bool(result["matched"]), "2 connected does not pop")
	_check(grid.bubble_count() == 2, "2 connected stay on board")

	# Larger group pops all of it, other colours untouched.
	grid = _grid_with([
		[Vector2i(0, 0), "R"], [Vector2i(1, 0), "R"],
		[Vector2i(2, 0), "R"], [Vector2i(3, 0), "R"],
		[Vector2i(2, 1), "R"], [Vector2i(5, 0), "B"]])
	result = MatchResolverScript.resolve(grid, Vector2i(2, 1))
	_check(result["popped"].size() == 5, "group of 5 all pops")
	_check(grid.bubble_count() == 1
			and grid.get_cell(Vector2i(5, 0))
					== BubbleTypesScript.BubbleColor.BLUE,
			"unrelated bubble survives group pop")

	# Hex connectivity across parity rows: (5,0)-(5,1)-(6,2) chain.
	grid = _grid_with([
		[Vector2i(5, 0), "R"], [Vector2i(5, 1), "R"],
		[Vector2i(6, 2), "R"]])
	result = MatchResolverScript.resolve(grid, Vector2i(6, 2))
	_check(bool(result["matched"]) and result["popped"].size() == 3,
			"diagonal chain across parity rows pops")
	# (6,1) is NOT a neighbour of (5,0): only 2 connect, no pop.
	grid = _grid_with([
		[Vector2i(5, 0), "R"], [Vector2i(6, 1), "R"],
		[Vector2i(6, 2), "R"]])
	# (6,1)-(6,2) connect (odd row neighbours cols 6,7 below), (5,0)
	# touches neither, so landing at (6,2) sees a group of 2.
	result = MatchResolverScript.resolve(grid, Vector2i(6, 2))
	_check(not bool(result["matched"]),
			"non-neighbour diagonal does not connect")
	_check(grid.bubble_count() == 3, "non-connected group stays")

	# Different colour in between breaks the group.
	grid = _grid_with([
		[Vector2i(0, 0), "R"], [Vector2i(1, 0), "B"],
		[Vector2i(2, 0), "R"], [Vector2i(3, 0), "R"]])
	result = MatchResolverScript.resolve(grid, Vector2i(3, 0))
	_check(not bool(result["matched"]),
			"other colour breaks connection")

	# Empty board / empty landed cell / invalid cell: safe no-op.
	grid = HexGridScript.new()
	result = MatchResolverScript.resolve(grid, Vector2i(0, 0))
	_check(not bool(result["matched"]) and result["popped"].is_empty()
			and result["dropped"].is_empty(),
			"empty board resolve is a no-op")
	result = MatchResolverScript.resolve(grid, Vector2i(-1, -1))
	_check(not bool(result["matched"]), "invalid landed cell is a no-op")

	# Single landed bubble below ceiling with no match stays put
	# (floating check only runs after a pop).
	grid = _grid_with([[Vector2i(5, 3), "R"]])
	result = MatchResolverScript.resolve(grid, Vector2i(5, 3))
	_check(not bool(result["matched"]) and grid.bubble_count() == 1,
			"single unmatched bubble stays")


func _test_floating_drop() -> void:
	# Cluster hanging only from the popped group drops with it.
	var grid: RefCounted = _grid_with([
		[Vector2i(0, 0), "R"], [Vector2i(1, 0), "R"],
		[Vector2i(2, 0), "R"],
		[Vector2i(0, 1), "B"], [Vector2i(1, 1), "B"],
		[Vector2i(0, 2), "G"]])
	var result: Dictionary = MatchResolverScript.resolve(
			grid, Vector2i(2, 0))
	_check_cells(result["dropped"],
			[Vector2i(0, 1), Vector2i(1, 1), Vector2i(0, 2)],
			"floating cluster drops after support pops")
	_check(result["dropped_colors"].size() == 3,
			"dropped colours parallel to dropped cells")
	_check(grid.bubble_count() == 0, "board cleared by pop + drop")

	# Ceiling-connected bubbles stay while the floating cluster drops.
	grid = _grid_with([
		[Vector2i(0, 0), "R"], [Vector2i(1, 0), "R"],
		[Vector2i(2, 0), "R"],
		[Vector2i(0, 1), "B"],
		[Vector2i(5, 0), "B"], [Vector2i(5, 1), "B"],
		[Vector2i(6, 2), "G"]])
	result = MatchResolverScript.resolve(grid, Vector2i(2, 0))
	_check_cells(result["dropped"], [Vector2i(0, 1)],
			"only unsupported bubble drops")
	_check(grid.bubble_count() == 3
			and grid.is_occupied(Vector2i(5, 0))
			and grid.is_occupied(Vector2i(5, 1))
			and grid.is_occupied(Vector2i(6, 2)),
			"ceiling-connected cluster stays")

	# No cascade: a pre-existing 3-group elsewhere is NOT popped by
	# this landing, and dropped bubbles trigger no new match.
	grid = _grid_with([
		[Vector2i(0, 0), "R"], [Vector2i(1, 0), "R"],
		[Vector2i(2, 0), "R"],
		[Vector2i(0, 1), "Y"],
		[Vector2i(5, 0), "Y"], [Vector2i(6, 0), "Y"],
		[Vector2i(7, 0), "Y"]])
	result = MatchResolverScript.resolve(grid, Vector2i(2, 0))
	_check(result["popped"].size() == 3,
			"no cascade pop of other group")
	_check_cells(result["dropped"], [Vector2i(0, 1)],
			"dropped bubble does not cascade")
	_check(grid.bubble_count() == 3,
			"other 3-group remains for a future landing")

	# floating_cells alone: row-0 anchored vs detached.
	grid = _grid_with([
		[Vector2i(3, 0), "R"], [Vector2i(3, 1), "B"],
		[Vector2i(8, 4), "G"], [Vector2i(8, 5), "G"]])
	_check_cells(MatchResolverScript.floating_cells(grid),
			[Vector2i(8, 4), Vector2i(8, 5)],
			"floating_cells finds detached cluster only")
	_check(MatchResolverScript.floating_cells(
			HexGridScript.new()).is_empty(),
			"floating_cells on empty board is empty")


# --- Task 1.5: shots, score, win and lose --------------------------------

func _session_for(rows: Array, shots: int, stars: Array) -> RefCounted:
	var loader: RefCounted = LevelLoaderScript.new()
	var level: RefCounted = loader.parse_level({
		"id": 99, "world": 1, "goal": "clear", "shots": shots,
		"star_thresholds": stars, "seed": 7, "rows": rows,
	})
	var session: RefCounted = GameSessionScript.new()
	session.start(level, Vector2(12.0, 200.0))
	return session


func _fire_and_land(session: RefCounted, color: int,
		cell: Vector2i) -> Dictionary:
	session.current_color = color
	session.begin_shot()
	return session.land_bubble(cell)


func _test_session_scoring() -> void:
	# Score maths: popped 10, dropped 20, combo multiplier capped x2.
	_check(GameSessionScript.score_for(3, 0, 0) == 30,
			"3 popped at combo 0 scores 30")
	_check(GameSessionScript.score_for(3, 2, 0) == 70,
			"3 popped + 2 dropped scores 70")
	_check(GameSessionScript.score_for(3, 2, 1) == 77,
			"combo 1 multiplies by 1.1")
	_check(GameSessionScript.score_for(3, 0, 10) == 60,
			"combo 10 reaches x2 cap")
	_check(GameSessionScript.score_for(3, 0, 99) == 60,
			"combo beyond 10 stays capped at x2")
	_check(is_equal_approx(
			GameSessionScript.combo_multiplier(0), 1.0),
			"combo 0 multiplier is 1.0")
	# Star thresholds: boundary scores earn the star.
	var thresholds: Array = [600, 1050, 1450]
	_check(GameSessionScript.stars_for_score(599, thresholds) == 0,
			"below first threshold earns 0 stars")
	_check(GameSessionScript.stars_for_score(600, thresholds) == 1,
			"at first threshold earns 1 star")
	_check(GameSessionScript.stars_for_score(1449, thresholds) == 2,
			"below third threshold earns 2 stars")
	_check(GameSessionScript.stars_for_score(1450, thresholds) == 3,
			"at third threshold earns 3 stars")
	# Combo streak across shots: pop, pop (x1.1), miss resets.
	var session: RefCounted = _session_for(
			["RR.BB......"], 10, [100, 200, 300])
	var result: Dictionary = _fire_and_land(session,
			BubbleTypesScript.BubbleColor.RED, Vector2i(2, 0))
	_check(int(result["score_delta"]) == 30 and session.combo == 1,
			"first popping shot scores x1.0, combo becomes 1")
	result = _fire_and_land(session,
			BubbleTypesScript.BubbleColor.BLUE, Vector2i(5, 0))
	_check(int(result["score_delta"]) == 33 and session.combo == 2,
			"second consecutive pop scores x1.1, combo becomes 2")
	# Board now empty would have won; use a fresh session for miss.
	session = _session_for(["RR.BB......"], 10, [100, 200, 300])
	_fire_and_land(session, BubbleTypesScript.BubbleColor.RED,
			Vector2i(2, 0))
	result = _fire_and_land(session,
			BubbleTypesScript.BubbleColor.YELLOW, Vector2i(8, 0))
	_check(int(result["score_delta"]) == 0 and session.combo == 0,
			"non-popping shot scores 0 and resets combo")
	# Dropped bubbles score 20 each inside a session.
	session = _session_for(["RRR........", "B........."], 10,
			[100, 200, 300])
	result = _fire_and_land(session,
			BubbleTypesScript.BubbleColor.RED, Vector2i(3, 0))
	_check(result["popped"].size() == 4
			and result["dropped"].size() == 1
			and int(result["score_delta"]) == 60,
			"4 popped + 1 dropped scores 60 in session")


func _test_session_win_lose() -> void:
	# Win on clear, unused-shot bonus 100 each, stars from thresholds.
	var session: RefCounted = _session_for(
			["RR........."], 5, [100, 400, 431])
	var won_events: Array = []
	session.level_won.connect(
			func(stars: int, score: int) -> void:
				won_events.append([stars, score]))
	var result: Dictionary = _fire_and_land(session,
			BubbleTypesScript.BubbleColor.RED, Vector2i(2, 0))
	_check(session.state == GameSessionScript.STATE_WON,
			"clearing the board wins")
	_check(session.unused_shot_bonus == 400 and session.score == 430,
			"unused-shot bonus is 100 per shot left")
	_check(session.stars == 2, "win stars follow thresholds")
	_check(won_events.size() == 1
			and int(won_events[0][0]) == 2
			and int(won_events[0][1]) == 430,
			"level_won signal carries stars and score")
	_check(not session.can_shoot(), "cannot shoot after winning")
	# Last shot clears the board: win beats shots-out.
	session = _session_for(["RR........."], 1, [10, 20, 30])
	_fire_and_land(session, BubbleTypesScript.BubbleColor.RED,
			Vector2i(2, 0))
	_check(session.state == GameSessionScript.STATE_WON
			and session.shots_left == 0
			and session.unused_shot_bonus == 0,
			"last-shot clear is a win, not a loss")
	# Shots run out without clearing: lose.
	session = _session_for(["RR........."], 1, [10, 20, 30])
	var lost_events: Array = []
	session.level_lost.connect(
			func(reason: String) -> void: lost_events.append(reason))
	_fire_and_land(session, BubbleTypesScript.BubbleColor.BLUE,
			Vector2i(5, 0))
	_check(session.state == GameSessionScript.STATE_LOST
			and session.lose_reason
			== GameSessionScript.LOSE_SHOTS_OUT,
			"running out of shots loses")
	_check(lost_events == [GameSessionScript.LOSE_SHOTS_OUT],
			"level_lost signal carries shots_out reason")
	# Bubble remaining at/below danger row: lose, even with shots left.
	session = _session_for(["R.........."], 5, [10, 20, 30])
	session.grid.set_cell(
			Vector2i(0, GameSessionScript.DANGER_ROW),
			BubbleTypesScript.BubbleColor.RED)
	_fire_and_land(session, BubbleTypesScript.BubbleColor.BLUE,
			Vector2i(5, 0))
	_check(session.state == GameSessionScript.STATE_LOST
			and session.lose_reason
			== GameSessionScript.LOSE_DANGER_LINE
			and session.shots_left == 4,
			"bubble on danger row loses with shots remaining")
	# Crossing bubble pops and clears: win beats danger line.
	session = _session_for(["R.........."], 5, [10, 20, 30])
	session.grid.clear()
	session.grid.set_cell(
			Vector2i(0, GameSessionScript.DANGER_ROW),
			BubbleTypesScript.BubbleColor.RED)
	session.grid.set_cell(
			Vector2i(1, GameSessionScript.DANGER_ROW),
			BubbleTypesScript.BubbleColor.RED)
	_fire_and_land(session, BubbleTypesScript.BubbleColor.RED,
			Vector2i(2, GameSessionScript.DANGER_ROW))
	_check(session.state == GameSessionScript.STATE_WON,
			"danger-row pop that clears the board still wins")


func _test_session_queue_and_shots() -> void:
	var loader: RefCounted = LevelLoaderScript.new()
	var level: RefCounted = loader.load_level_by_id(1)
	var session: RefCounted = GameSessionScript.new()
	session.start(level, Vector2(12.0, 200.0))
	_check(session.shots_left == level.shots and session.score == 0
			and session.is_playing(),
			"session starts with level shots and zero score")
	var present: Array[int] = session.grid.colours_present()
	_check(present.has(session.current_color)
			and present.has(session.next_color),
			"current and next drawn from board colours")
	# Swap is free and unlimited.
	var first_current: int = session.current_color
	var first_next: int = session.next_color
	_check(session.swap()
			and session.current_color == first_next
			and session.next_color == first_current
			and session.shots_left == level.shots,
			"swap exchanges current/next and costs no shot")
	_check(session.swap()
			and session.current_color == first_current,
			"swap again restores the queue")
	# Cancelled drag spends no shot: the UI never calls begin_shot.
	_check(TrajectoryScript.is_cancelled(
			Vector2(540.0, 1800.0), LAUNCHER)
			and session.shots_left == level.shots,
			"cancelled drag leaves shots unchanged")
	# Fired shot spends exactly one; no double-spend mid-flight.
	var fired: int = session.begin_shot()
	_check(fired == first_current
			and session.shots_left == level.shots - 1,
			"fired shot spends exactly one shot")
	_check(session.begin_shot()
			== BubbleTypesScript.BubbleColor.EMPTY
			and session.shots_left == level.shots - 1,
			"second begin_shot mid-flight spends nothing")
	_check(not session.swap(), "cannot swap mid-flight")
	# Queued colour that leaves the board is redrawn.
	session = _session_for(["RR.B......."], 5, [10, 20, 30])
	session.next_color = BubbleTypesScript.BubbleColor.RED
	_fire_and_land(session, BubbleTypesScript.BubbleColor.RED,
			Vector2i(2, 0))
	_check(session.current_color
			== BubbleTypesScript.BubbleColor.BLUE
			and session.next_color
			== BubbleTypesScript.BubbleColor.BLUE,
			"queue redrawn when its colour leaves the board")
	# All 5 test levels start a playable session.
	var all_playable: bool = true
	for level_id in range(1, 6):
		var each_level: RefCounted = loader.load_level_by_id(level_id)
		var each: RefCounted = GameSessionScript.new()
		each.start(each_level, Vector2(12.0, 200.0))
		if not each.can_shoot() or each.shots_left <= 0:
			all_playable = false
	_check(all_playable, "all 5 test levels start playable")


func _test_art_assets() -> void:
	# Task 2.1: every bubble colour has a loadable 256px texture.
	var names: Array[String] = ["red", "blue", "green", "yellow",
			"purple", "orange"]
	for name in names:
		var path := "res://assets/art/bubbles/bubble_%s.png" % name
		var texture: Texture2D = load(path)
		_check(texture != null and texture.get_width() == 256
				and texture.get_height() == 256,
				"bubble texture loads at 256px: " + name)
	var background: Texture2D = load(
			"res://assets/art/backgrounds/sky_festival.png")
	_check(background != null and background.get_width() == 1080
			and background.get_height() == 1920,
			"sky background loads at 1080x1920")
	var launcher: Texture2D = load(
			"res://assets/art/ui/launcher_base.png")
	_check(launcher != null and launcher.get_width() == 360
			and launcher.get_height() == 240,
			"launcher base art loads")
	var icon: Texture2D = load("res://icon.png")
	_check(icon != null and icon.get_width() == 512,
			"app icon loads at 512px")
	var theme: Theme = load("res://assets/art/ui/bubble_sky_theme.tres")
	_check(theme != null
			and theme.has_stylebox("normal", "Button")
			and theme.has_stylebox("pressed", "Button")
			and theme.has_stylebox("panel", "PanelContainer"),
			"theme has button and panel styles")
	_check(theme != null and theme.get_font("font", "Button") != null
			and theme.get_font("font", "Label") != null,
			"theme fonts load (Fredoka buttons, Nunito body)")
	_check(load("res://assets/fonts/Fredoka.ttf") != null
			and load("res://assets/fonts/Nunito.ttf") != null,
			"bundled Fredoka and Nunito font files load")


func _test_fx_logic() -> void:
	# Task 2.2: particle cap is hard, whatever the burst asks for.
	_check(FxLogicScript.PARTICLE_CAP == 300,
			"particle cap is 300 per docs")
	_check(FxLogicScript.particles_allowed(50, 0) == 50,
			"burst under cap fully allowed")
	_check(FxLogicScript.particles_allowed(50, 280) == 20,
			"burst truncated at cap")
	_check(FxLogicScript.particles_allowed(50, 300) == 0,
			"no particles spawn at cap")
	_check(FxLogicScript.particles_allowed(10000, 0) == 300,
			"huge burst clamped to cap")
	# A full-board pop still fits the budget calculation.
	var per_bubble: int = FxLogicScript.particles_per_pop(false)
	_check(per_bubble == 18, "18 particles per popped bubble")
	_check(FxLogicScript.particles_allowed(per_bubble * 20, 0) == 300,
			"20-bubble pop cannot exceed cap")
	# Reduced motion: minimal particles, no confetti, no shake.
	_check(FxLogicScript.particles_per_pop(true) == 2,
			"reduced motion drops to 2 particles per bubble")
	_check(FxLogicScript.confetti_count(true) == 0
			and FxLogicScript.confetti_count(false) > 0,
			"reduced motion disables confetti")
	_check(FxLogicScript.shake_strength(12, 8, true) == 0.0,
			"reduced motion disables screen shake")
	# Shake only on big resolutions, subtle and capped.
	_check(FxLogicScript.shake_strength(3, 0, false) == 0.0,
			"ordinary pop does not shake")
	_check(FxLogicScript.shake_strength(6, 0, false) > 0.0,
			"big pop micro-shakes")
	_check(FxLogicScript.shake_strength(0, 4, false) > 0.0,
			"big drop micro-shakes")
	_check(FxLogicScript.shake_strength(40, 40, false)
			<= FxLogicScript.SHAKE_MAX_PX,
			"shake strength capped subtle")
	# Score popups: +10 pop / +20 drop, combo-scaled.
	var popups: Array[Dictionary] = FxLogicScript.score_popups(3, 2, 0)
	_check(popups.size() == 5
			and int(popups[0]["value"]) == 10
			and int(popups[3]["value"]) == 20,
			"popups +10 per pop, +20 per drop at combo 0")
	popups = FxLogicScript.score_popups(1, 1, 1)
	_check(int(popups[0]["value"]) == 11
			and int(popups[1]["value"]) == 22,
			"popups scale with combo multiplier x1.1")
	popups = FxLogicScript.score_popups(1, 0, 99)
	_check(int(popups[0]["value"]) == 20,
			"popup combo multiplier caps at x2")
	_check(FxLogicScript.score_popups(0, 0, 0).is_empty(),
			"no popups without pop or drop")
	# Reduced-motion flag + cap read from config content.
	_check(FxLogicScript.reduced_motion_from_config(
			{"accessibility": {"reduced_motion": true}}),
			"reduced motion flag reads true from config")
	_check(not FxLogicScript.reduced_motion_from_config({}),
			"reduced motion defaults off without config")
	_check(FxLogicScript.particle_cap_from_config(
			{"effects": {"particle_cap": 9999}}) == 300,
			"config particle cap clamped to docs cap")
	var config_text: String = FileAccess.get_file_as_string(
			"res://data/config.json")
	var config: Variant = JSON.parse_string(config_text)
	_check(config is Dictionary
			and not FxLogicScript.reduced_motion_from_config(config)
			and FxLogicScript.particle_cap_from_config(config) == 300,
			"shipped config: reduced motion off, cap 300")
	# Easing / squash maths stay sane.
	_check(is_zero_approx(FxLogicScript.ease_out_back(0.0))
			and is_equal_approx(FxLogicScript.ease_out_back(1.0), 1.0)
			and FxLogicScript.ease_out_back(0.7) > 1.0,
			"ease-out-back overshoots then settles at 1")
	var squash: Vector2 = FxLogicScript.pop_scale(0.35, false)
	var stretch: Vector2 = FxLogicScript.pop_scale(1.0, false)
	_check(squash.x > 1.0 and squash.y < 1.0
			and stretch.y > 1.0 and stretch.x < 1.0,
			"pop squashes wide then stretches tall")
	var reduced_scale: Vector2 = FxLogicScript.pop_scale(1.0, true)
	_check(reduced_scale.x < 1.15 and reduced_scale.y < 1.15,
			"reduced motion pop scale stays gentle")


func _test_audio() -> void:
	# Task 2.3: every shipped SFX + music asset loads with length.
	var sfx_names: Array[String] = ["aim_stretch", "click",
			"drop_chime", "fanfare", "land", "game_lose", "pop",
			"pop_2", "pop_3", "shoot", "game_win"]
	for sfx_name in sfx_names:
		var stream: AudioStream = load(
				"res://assets/audio/sfx/%s.ogg" % sfx_name)
		_check(stream != null and stream.get_length() > 0.05,
				"sfx loads with length: " + sfx_name)
	var music: AudioStream = load(
			"res://assets/audio/music/sky_festival_loop.ogg")
	_check(music != null and music.get_length() > 18.0
			and music.get_length() < 20.0,
			"music loop loads at ~19.2s (8 bars, 100 BPM)")
	# Separate Music/SFX buses from the default bus layout.
	var layout: AudioBusLayout = load(
			"res://default_bus_layout.tres")
	_check(layout != null, "default bus layout resource loads")
	_check(AudioServer.get_bus_index("Music") >= 0
			and AudioServer.get_bus_index("SFX") >= 0
			and AudioServer.get_bus_index("Music")
			!= AudioServer.get_bus_index("SFX"),
			"Music and SFX are separate buses")
	# Settings flags: defaults on, config honoured, volumes clamped.
	var defaults: Dictionary = AudioLogicScript.settings_from_config({})
	_check(bool(defaults["music_on"]) and bool(defaults["sfx_on"])
			and bool(defaults["vibration_on"]),
			"audio settings default on")
	var custom: Dictionary = AudioLogicScript.settings_from_config(
			{"audio": {"music_on": false, "vibration_on": false,
			"music_volume_db": -99.0}})
	_check(not bool(custom["music_on"]) and bool(custom["sfx_on"])
			and not bool(custom["vibration_on"])
			and float(custom["music_volume_db"]) == -40.0,
			"audio settings read config, volume clamped")
	var config_text: String = FileAccess.get_file_as_string(
			"res://data/config.json")
	var config: Variant = JSON.parse_string(config_text)
	var shipped: Dictionary = AudioLogicScript.settings_from_config(
			config if config is Dictionary else {})
	_check(bool(shipped["music_on"]) and bool(shipped["sfx_on"])
			and bool(shipped["vibration_on"]),
			"shipped config: music/sfx/vibration on")
	# Pop chain: capped count, pitch ladder rises and caps,
	# variants rotate through all three balloon bursts.
	_check(AudioLogicScript.pop_sound_count(3) == 3
			and AudioLogicScript.pop_sound_count(50)
			== AudioLogicScript.MAX_POP_SOUNDS
			and AudioLogicScript.pop_sound_count(0) == 0,
			"pop sound count capped")
	_check(AudioLogicScript.pop_pitch(0, 0) == 1.0
			and AudioLogicScript.pop_pitch(1, 0)
			> AudioLogicScript.pop_pitch(0, 0)
			and AudioLogicScript.pop_pitch(0, 5)
			> AudioLogicScript.pop_pitch(0, 0),
			"pop pitch rises with chain and combo")
	_check(AudioLogicScript.pop_pitch(100, 100)
			== AudioLogicScript.POP_PITCH_MAX,
			"pop pitch hard-capped")
	var variants: Array[int] = [
			AudioLogicScript.pop_variant(0, 0),
			AudioLogicScript.pop_variant(0, 1),
			AudioLogicScript.pop_variant(0, 2),
			AudioLogicScript.pop_variant(0, 3)]
	_check(variants == [0, 1, 2, 0], "pop variants rotate 0,1,2,0")
	_check(AudioLogicScript.POP_STAGGER_SEC == 0.04,
			"pop stagger is docs 40 ms")
	# Aim pitch + ducking maths.
	_check(AudioLogicScript.aim_pitch(0.0) < 1.0
			and AudioLogicScript.aim_pitch(deg_to_rad(75.0)) > 1.2
			and AudioLogicScript.aim_pitch(deg_to_rad(200.0))
			== AudioLogicScript.aim_pitch(deg_to_rad(75.0)),
			"aim stretch pitch rises with pull, clamped")
	_check(AudioLogicScript.ducked_music_db(-8.0) == -22.0
			and AudioLogicScript.ducked_music_db(-40.0) == -40.0,
			"music ducks 14 dB, floored")
	# Vibration v1.0.5 restored: land/pop/drop hit feel, gated.
	_check(AudioLogicScript.vibration_ms("land", 1, true, false)
			== AudioLogicScript.VIBRATE_LAND_MS
			and AudioLogicScript.vibration_ms("pop", 3, true, false)
			== AudioLogicScript.VIBRATE_POP_MS
			and AudioLogicScript.vibration_ms("pop", 8, true, false)
			> AudioLogicScript.VIBRATE_POP_MS
			and AudioLogicScript.vibration_ms("drop", 5, true, false)
			== AudioLogicScript.VIBRATE_BIG_DROP_MS,
			"v1.0.5: bubble hit/pop/drop vibration restored")
	_check(AudioLogicScript.vibration_ms("land", 1, false, false) == 0
			and AudioLogicScript.vibration_ms("land", 1, true, true) == 0,
			"v1.0.5: vibration toggle/reduced motion gates hit")
	_check(AudioLogicScript.vibration_ms("win", 0, true, false)
			== AudioLogicScript.VIBRATE_WIN_MS
			and AudioLogicScript.vibration_ms("lose", 0, true, false)
			> 0,
			"win/lose vibrate")
	_check(AudioLogicScript.vibration_ms("win", 0, false, false) == 0
			and AudioLogicScript.vibration_ms("pop", 8, true, true) == 0,
			"vibration off / reduced motion silences haptics")


## Task 2.4: pure UI-flow rules (unlocking, star bar, urgency,
## lose copy, safe insets, transitions) + in-memory store.
func _test_ui_logic() -> void:
	# Sequential unlocking: level 1 always, next after a win.
	_check(UiLogicScript.is_level_unlocked(1, 0),
			"level 1 unlocked at start")
	_check(not UiLogicScript.is_level_unlocked(2, 0),
			"level 2 locked before level 1 win")
	_check(UiLogicScript.is_level_unlocked(2, 1)
			and not UiLogicScript.is_level_unlocked(3, 1),
			"winning level 1 unlocks only level 2")
	_check(UiLogicScript.is_level_unlocked(10, 9)
			and not UiLogicScript.is_level_unlocked(11, 10)
			and not UiLogicScript.is_level_unlocked(0, 10),
			"unlock bounds respect total levels")
	_check(UiLogicScript.play_target_level(0) == 1
			and UiLogicScript.play_target_level(2) == 3
			and UiLogicScript.play_target_level(10) == 10,
			"play target is first uncompleted, capped at last")
	# Best stars kept, never downgraded.
	var stars: Dictionary = {}
	var highest: int = UiLogicScript.record_win(stars, 1, 2, 0)
	highest = UiLogicScript.record_win(stars, 1, 1, highest)
	_check(highest == 1
			and UiLogicScript.stars_for_level(stars, 1) == 2,
			"replay with fewer stars keeps best")
	highest = UiLogicScript.record_win(stars, 1, 3, highest)
	_check(UiLogicScript.stars_for_level(stars, 1) == 3
			and UiLogicScript.star_row(2) == "★★☆"
			and UiLogicScript.star_row(0) == "☆☆☆",
			"stars improve and star row renders")
	# Star progress bar maths.
	var thresholds: Array = [600, 1050, 1450]
	_check(UiLogicScript.star_progress(0, thresholds) == 0.0
			and is_equal_approx(
					UiLogicScript.star_progress(725, thresholds), 0.5)
			and UiLogicScript.star_progress(9999, thresholds) == 1.0,
			"star progress 0 / half / capped")
	var markers: Array[float] = \
			UiLogicScript.star_marker_fractions(thresholds)
	_check(markers.size() == 3 and markers[2] == 1.0
			and markers[0] < markers[1],
			"star markers ascending, last at bar end")
	_check(UiLogicScript.points_to_next_star(500, thresholds) == 100
			and UiLogicScript.points_to_next_star(1450, thresholds)
					== 0,
			"points to next star")
	# Shots urgency thresholds.
	_check(UiLogicScript.shots_urgency(20) == "normal"
			and UiLogicScript.shots_urgency(6) == "low"
			and UiLogicScript.shots_urgency(3) == "critical"
			and UiLogicScript.shots_urgency(0) == "critical",
			"shots urgency normal/low/critical")
	# Lose copy per reason.
	_check(UiLogicScript.lose_title("shots_out") == "Out of Shots"
			and UiLogicScript.lose_title("danger_line")
					== "Danger Line Crossed"
			and UiLogicScript.lose_tip("shots_out") != ""
			and UiLogicScript.lose_tip("danger_line")
					!= UiLogicScript.lose_tip("shots_out"),
			"lose title/tip per reason")
	# Safe insets: notch top respected, minimums enforced.
	var insets: Vector4 = UiLogicScript.safe_insets(
			Vector2(1080, 1920), Vector2(1080, 1920),
			Rect2(0, 90, 1080, 1780))
	_check(insets.y == 90.0 and insets.x == 40.0
			and insets.w == 50.0,
			"safe insets from display rect with minimums")
	_check(UiLogicScript.safe_insets(Vector2(1080, 1920),
			Vector2.ZERO, Rect2()) == Vector4(40, 40, 40, 40),
			"safe insets fallback when window unknown")
	# Transitions + toggle labels + touch target floor.
	_check(UiLogicScript.transition_sec(true)
			< UiLogicScript.transition_sec(false)
			and UiLogicScript.toggle_label("Music", true)
					== "Music: On"
			and UiLogicScript.MIN_TOUCH_PX >= 96.0,
			"reduced-motion transition shorter, labels, touch size")
	# In-memory store flow (persistence is 3.4).
	ProgressStoreScript.reset()
	_check(ProgressStoreScript.is_unlocked(1)
			and not ProgressStoreScript.is_unlocked(2)
			and ProgressStoreScript.play_target() == 1,
			"store starts at level 1")
	ProgressStoreScript.record_win(1, 2)
	_check(ProgressStoreScript.is_unlocked(2)
			and ProgressStoreScript.stars_for(1) == 2
			and ProgressStoreScript.play_target() == 2,
			"store win unlocks next, keeps stars")
	ProgressStoreScript.seed_settings(false, true, false, true)
	_check(not ProgressStoreScript.get_setting("music_on")
			and ProgressStoreScript.get_setting("reduced_motion"),
			"store seeds settings once")
	ProgressStoreScript.seed_settings(true, true, true, false)
	_check(not ProgressStoreScript.get_setting("music_on"),
			"store settings seed only once")
	ProgressStoreScript.set_setting("music_on", true)
	_check(ProgressStoreScript.get_setting("music_on"),
			"store toggle flips setting")
	ProgressStoreScript.reset()


func _goal_session(rows: Array, shots: int, stars: Array,
		goal: String, params: Dictionary) -> RefCounted:
	var loader: RefCounted = LevelLoaderScript.new()
	var level: RefCounted = loader.parse_level({
		"id": 99, "world": 1, "goal": goal, "goal_params": params,
		"shots": shots, "star_thresholds": stars, "seed": 7,
		"rows": rows,
	})
	var session: RefCounted = GameSessionScript.new()
	session.start(level, Vector2(12.0, 236.0))
	return session


func _test_goals() -> void:
	# Task 3.1: shipped levels showcase every goal.
	var loader: RefCounted = LevelLoaderScript.new()
	var goals: Array[String] = []
	for level_id in range(1, 6):
		goals.append(loader.load_level_by_id(level_id).goal)
	_check(goals == ["clear", "clear", "rescue", "balloons", "boss"],
			"levels 1-5 goals clear/clear/rescue/balloons/boss")
	var rescue_level: RefCounted = loader.load_level_by_id(3)
	_check(rescue_level.goal_targets.size() == 3,
			"rescue level has 3 marked targets")
	_check(loader.load_level_by_id(4).goal_targets.size() == 5,
			"balloons level has 5 marked targets")
	var boss_level: RefCounted = loader.load_level_by_id(5)
	_check(boss_level.boss_hp == 5
			and boss_level.boss_cell == Vector2i(5, 1),
			"boss level cell and HP parsed")
	# Validator: goal params must match goal and point at bubbles.
	var bad: Dictionary = _valid_level_dict()
	bad["goal"] = "rescue"
	_check(not loader.validate(bad).is_empty(),
			"validator rejects rescue without targets")
	bad = _valid_level_dict()
	bad["goal"] = "rescue"
	bad["goal_params"] = {"targets": [[0, 0], [0, 0]]}
	_check(not loader.validate(bad).is_empty(),
			"validator rejects duplicate goal target")
	bad["goal_params"] = {"targets": [[10, 1]]} # odd row has 10 cols
	_check(not loader.validate(bad).is_empty(),
			"validator rejects out-of-board goal target")
	bad = _valid_level_dict()
	bad["rows"] = ["RR.BB......"]
	bad["goal"] = "balloons"
	bad["goal_params"] = {"targets": [[2, 0]]} # empty cell
	_check(not loader.validate(bad).is_empty(),
			"validator rejects target on empty cell")
	bad["goal_params"] = {"targets": []}
	_check(not loader.validate(bad).is_empty(),
			"validator rejects empty balloon targets")
	bad["goal_params"] = {"targets": [[0, 0]], "speed": 2}
	_check(not loader.validate(bad).is_empty(),
			"validator rejects unknown goal_params key")
	bad = _valid_level_dict()
	bad["goal_params"] = {"targets": [[0, 0]]}
	_check(not loader.validate(bad).is_empty(),
			"validator rejects goal_params on clear goal")
	bad = _valid_level_dict()
	bad["goal"] = "boss"
	bad["goal_params"] = {"cell": [0, 0], "hp": 0}
	_check(not loader.validate(bad).is_empty(),
			"validator rejects boss hp 0")
	bad["goal_params"] = {"cell": [0, 0], "hp": 21}
	_check(not loader.validate(bad).is_empty(),
			"validator rejects boss hp above cap")
	bad["rows"] = ["RR.BB......"]
	bad["goal_params"] = {"cell": [2, 0], "hp": 3}
	_check(not loader.validate(bad).is_empty(),
			"validator rejects boss on empty cell")
	bad["goal_params"] = {"cell": [0, 0], "hp": 3}
	_check(loader.validate(bad).is_empty(),
			"validator accepts a valid boss level")
	# Rescue: popping the marked bubble frees the character and wins
	# with other bubbles still on the board; stars from score.
	var session: RefCounted = _goal_session(
			["RR.BB......"], 5, [100, 400, 1000], "rescue",
			{"targets": [[0, 0]]})
	var goal_events: Array = []
	session.goal_changed.connect(
			func(done: int, total: int) -> void:
				goal_events.append([done, total]))
	var result: Dictionary = _fire_and_land(session,
			BubbleTypesScript.BubbleColor.RED, Vector2i(2, 0))
	_check(session.state == GameSessionScript.STATE_WON
			and session.grid.bubble_count() == 2,
			"rescue win with bubbles remaining")
	_check(result["goal_collected"] == [Vector2i(0, 0)]
			and int(result["goal_done"]) == 1
			and int(result["goal_total"]) == 1,
			"rescue collection reported in result")
	_check(goal_events == [[1, 1]], "goal_changed signal on rescue")
	_check(session.score == 430 and session.stars == 2,
			"rescue stars still from score thresholds + bonus")
	# Balloons: dropping the marked bubble also collects it.
	session = _goal_session(["RRR........", "B........."], 5,
			[10, 20, 30], "balloons", {"targets": [[0, 1]]})
	result = _fire_and_land(session,
			BubbleTypesScript.BubbleColor.RED, Vector2i(3, 0))
	_check(result["dropped"] == [Vector2i(0, 1)]
			and session.state == GameSessionScript.STATE_WON,
			"dropped balloon is collected and wins")
	# Partial rescue progress does not win.
	session = _goal_session(["RR.BB......"], 5, [10, 20, 30],
			"rescue", {"targets": [[0, 0], [3, 0]]})
	_fire_and_land(session, BubbleTypesScript.BubbleColor.RED,
			Vector2i(2, 0))
	_check(session.is_playing()
			and session.goal_tracker.targets_done == 1
			and session.goal_tracker.remaining_targets()
					== [Vector2i(3, 0)],
			"partial rescue keeps playing with target remaining")
	# Boss: match group including the boss pops the rest, boss
	# survives and takes exactly 1 damage.
	session = _goal_session(
			["....PP.....", "B....P...."], 5, [10, 20, 30], "boss",
			{"cell": [5, 1], "hp": 2})
	result = _fire_and_land(session,
			BubbleTypesScript.BubbleColor.PURPLE, Vector2i(6, 0))
	_check(result["popped"].size() == 3
			and session.grid.is_occupied(Vector2i(5, 1)),
			"boss bubble survives its own match group")
	_check(int(result["boss_damage"]) == 1
			and session.goal_tracker.boss_hp_left == 1
			and session.is_playing(),
			"adjacent pop damages boss by exactly 1")
	# Boss: non-adjacent pop does no damage.
	session = _goal_session(
			["RR.....PP..", ".....P...."], 5, [10, 20, 30], "boss",
			{"cell": [5, 1], "hp": 2})
	result = _fire_and_land(session,
			BubbleTypesScript.BubbleColor.RED, Vector2i(2, 0))
	_check(int(result["boss_damage"]) == 0
			and session.goal_tracker.boss_hp_left == 2,
			"non-adjacent pop does not damage boss")
	# Boss: adjacent drop damages; HP 0 wins with bubbles remaining,
	# even on the last shot.
	session = _goal_session(
			["RRR........", "B...P....."], 1, [10, 20, 30], "boss",
			{"cell": [4, 1], "hp": 1})
	# Move boss next to the dropping blue for this check.
	session.grid.clear_cell(Vector2i(4, 1))
	session.grid.set_cell(Vector2i(1, 1),
			BubbleTypesScript.BubbleColor.PURPLE)
	session.goal_tracker.boss_cell = Vector2i(1, 1)
	result = _fire_and_land(session,
			BubbleTypesScript.BubbleColor.RED, Vector2i(3, 0))
	_check(int(result["boss_damage"]) == 1
			and session.state == GameSessionScript.STATE_WON
			and session.shots_left == 0
			and session.grid.bubble_count() > 0,
			"boss HP 0 wins on last shot with bubbles remaining")
	# Boss anchors itself and bubbles connected through it.
	var grid: RefCounted = _grid_with([
		[Vector2i(5, 2), "P"], [Vector2i(6, 2), "B"],
		[Vector2i(0, 3), "G"]])
	var floating: Array = MatchResolverScript.floating_cells(
			grid, [Vector2i(5, 2)])
	_check(floating == [Vector2i(0, 3)],
			"protected boss anchors connected bubbles")
	# Goal copy helpers.
	_check(UiLogicScript.goal_label("rescue") == "Rescue"
			and UiLogicScript.goal_label("boss") == "Boss"
			and UiLogicScript.goal_icon("balloons") != "",
			"goal labels and icons")
	_check(UiLogicScript.goal_hud_text("rescue", 1, 3, 20)
				.contains("1/3")
			and UiLogicScript.goal_hud_text("boss", 2, 5, 20)
				.contains("HP 3/5")
			and UiLogicScript.goal_hud_text("clear", 4, 10, 6)
				.contains("6 left"),
			"goal HUD counter text per goal")
	_check(UiLogicScript.goal_win_title("boss", 5) == "Boss Defeated!"
			and UiLogicScript.goal_instruction("balloons", 5)
				.contains("5"),
			"goal win title and instruction")
	# R2 objective card titles (reference style, one uppercase line).
	_check(UiLogicScript.goal_card_title("clear", 0)
				== "POP ALL BUBBLES"
			and UiLogicScript.goal_card_title("rescue", 3)
				== "RESCUE 3 FRIENDS"
			and UiLogicScript.goal_card_title("balloons", 5)
				== "POP 5 BALLOONS"
			and UiLogicScript.goal_card_title("boss", 5)
				== "DEFEAT THE BOSS",
			"R2 objective card titles per goal")


func _special_session(rows: Array, specials: Array, shots: int = 10,
		ceiling_every: int = 0) -> RefCounted:
	var loader: RefCounted = LevelLoaderScript.new()
	var level: RefCounted = loader.parse_level({
		"id": 99, "world": 1, "goal": "clear", "shots": shots,
		"star_thresholds": [10, 20, 30], "seed": 7, "rows": rows,
		"specials": specials, "ceiling_drop_every": ceiling_every,
	})
	var session: RefCounted = GameSessionScript.new()
	session.start(level, Vector2(12.0, 236.0))
	return session


## Task 3.2: special bubbles + descending ceiling.
func _test_specials_ceiling() -> void:
	var loader: RefCounted = LevelLoaderScript.new()
	# Shipped showcase levels 6-10 + dynamic discovery.
	var expected_ids: Array[int] = []
	for level_id in range(1, 501):
		expected_ids.append(level_id)
	_check(loader.existing_level_ids() == expected_ids,
			"existing levels discovered dynamically 1-500")
	_check(loader.load_level_by_id(6).special_types() == ["stone", "ice"],
			"level 6 showcases stone + ice")
	_check(loader.load_level_by_id(7).special_types()
			== ["chain", "hidden"], "level 7 showcases chain + hidden")
	_check(loader.load_level_by_id(8).special_types()
			== ["bomb_timer", "changer"],
			"level 8 showcases bomb + changer")
	_check(loader.load_level_by_id(9).special_types() == ["portal"],
			"level 9 showcases portals")
	var level10: RefCounted = loader.load_level_by_id(10)
	_check(level10.ceiling_drop_every == 3
			and level10.special_types().size() >= 5,
			"level 10 showcases ceiling + mixed specials")
	var plain: bool = true
	for level_id in range(1, 6):
		var each: RefCounted = loader.load_level_by_id(level_id)
		if not each.specials.is_empty() or each.ceiling_drop_every != 0:
			plain = false
	_check(plain, "levels 1-5 unchanged: no specials, no ceiling")
	var playable: bool = true
	for level_id in range(6, 11):
		var each_session: RefCounted = GameSessionScript.new()
		each_session.start(loader.load_level_by_id(level_id),
				Vector2(12.0, 236.0))
		if not each_session.can_shoot():
			playable = false
	_check(playable, "showcase levels 6-10 start playable")
	ProgressStoreScript.reset()
	_check(ProgressStoreScript.total_levels() == 500
			and not ProgressStoreScript.is_unlocked(6),
			"home total is dynamic (500), level 6 locked at start")
	ProgressStoreScript.highest_completed = 5
	_check(ProgressStoreScript.is_unlocked(6)
			and not ProgressStoreScript.is_unlocked(7),
			"sequential unlock reaches showcase levels")
	ProgressStoreScript.reset()
	# Validator rejects bad overlays.
	var bad: Dictionary = _valid_level_dict()
	bad["specials"] = [{"cell": [0, 0], "type": "laser"}]
	_check(not loader.validate(bad).is_empty(),
			"validator rejects unknown special type")
	bad = _valid_level_dict()
	bad["rows"] = ["RR.BB......"]
	bad["specials"] = [{"cell": [0, 0], "type": "stone"}]
	_check(not loader.validate(bad).is_empty(),
			"validator rejects stone on a colour bubble")
	bad["specials"] = [{"cell": [2, 0], "type": "ice"}]
	_check(not loader.validate(bad).is_empty(),
			"validator rejects ice on an empty cell")
	bad["specials"] = [{"cell": [2, 0], "type": "stone"},
			{"cell": [2, 0], "type": "stone"}]
	_check(not loader.validate(bad).is_empty(),
			"validator rejects duplicate special cell")
	bad["specials"] = [{"cell": [2, 0], "type": "bomb_timer"}]
	_check(not loader.validate(bad).is_empty(),
			"validator rejects bomb without timer")
	bad["specials"] = [{"cell": [2, 0], "type": "bomb_timer",
			"timer": 11}]
	_check(not loader.validate(bad).is_empty(),
			"validator rejects bomb timer above cap")
	bad["specials"] = [{"cell": [0, 0], "type": "ice", "timer": 3}]
	_check(not loader.validate(bad).is_empty(),
			"validator rejects timer on non-bomb")
	bad["specials"] = [{"cell": [2, 0], "type": "portal",
			"pair": [5, 0]}]
	_check(not loader.validate(bad).is_empty(),
			"validator rejects portal without reciprocal pair")
	bad["specials"] = [{"cell": [2, 0], "type": "portal",
			"pair": [2, 0]}]
	_check(not loader.validate(bad).is_empty(),
			"validator rejects portal paired with itself")
	bad["rows"] = ["RR.BB......", ".........."]
	bad["specials"] = [{"cell": [2, 0], "type": "portal",
			"pair": [5, 0]}, {"cell": [5, 0], "type": "portal",
			"pair": [2, 0]}]
	_check(loader.validate(bad).is_empty(),
			"validator accepts a reciprocal portal pair")
	bad = _valid_level_dict()
	bad["specials"] = [{"cell": [0, 9], "type": "ice"}]
	_check(not loader.validate(bad).is_empty(),
			"validator rejects special outside board rows")
	bad = _valid_level_dict()
	bad["goal"] = "rescue"
	bad["goal_params"] = {"targets": [[0, 0]]}
	bad["specials"] = [{"cell": [0, 0], "type": "ice"}]
	_check(not loader.validate(bad).is_empty(),
			"validator rejects special clashing with goal mark")
	bad = _valid_level_dict()
	bad["ceiling_drop_every"] = 1
	_check(not loader.validate(bad).is_empty(),
			"validator rejects ceiling_drop_every 1")
	bad["ceiling_drop_every"] = 21
	_check(not loader.validate(bad).is_empty(),
			"validator rejects ceiling_drop_every above cap")
	bad["ceiling_drop_every"] = 4
	_check(loader.validate(bad).is_empty(),
			"validator accepts ceiling_drop_every 4")
	# Stone: never pops, drops only when disconnected.
	var session: RefCounted = _special_session(
			["RRR........", ".B........"],
			[{"cell": [0, 1], "type": "stone"}])
	var result: Dictionary = _fire_and_land(session,
			BubbleTypesScript.BubbleColor.RED, Vector2i(3, 0))
	_check(result["popped"].size() == 4
			and result["dropped"].has(Vector2i(0, 1)),
			"stone drops when disconnected, never pops")
	# Ice: excluded from match, thaws on adjacent pop.
	session = _special_session(["R..........", ".R........"],
			[{"cell": [1, 1], "type": "ice"}])
	result = _fire_and_land(session,
			BubbleTypesScript.BubbleColor.RED, Vector2i(2, 0))
	_check(not bool(result["matched"])
			and session.specials.type_at(Vector2i(1, 1)) == "ice",
			"frozen ice does not count toward a match")
	session = _special_session(["RR.B.......", ".RB......."],
			[{"cell": [1, 1], "type": "ice"}])
	result = _fire_and_land(session,
			BubbleTypesScript.BubbleColor.RED, Vector2i(2, 0))
	_check(result["thawed"] == [Vector2i(1, 1)]
			and session.grid.get_cell(Vector2i(1, 1))
				== BubbleTypesScript.BubbleColor.RED
			and session.specials.type_at(Vector2i(1, 1)) == "",
			"adjacent pop thaws ice into a normal bubble")
	# Chain: same unlock rule.
	session = _special_session(["RR.B.......", ".RB......."],
			[{"cell": [1, 1], "type": "chain"}])
	result = _fire_and_land(session,
			BubbleTypesScript.BubbleColor.RED, Vector2i(2, 0))
	_check(result["unlocked"] == [Vector2i(1, 1)]
			and session.specials.type_at(Vector2i(1, 1)) == "",
			"adjacent pop unlocks chain")
	# Hidden: no match while covered; adjacent landing reveals.
	session = _special_session(["R..........", ".R........"],
			[{"cell": [1, 1], "type": "hidden"}])
	result = _fire_and_land(session,
			BubbleTypesScript.BubbleColor.RED, Vector2i(2, 0))
	_check(not bool(result["matched"])
			and result["revealed"] == [Vector2i(1, 1)],
			"hidden excluded from match, revealed by adjacent landing")
	# Bomb: ticks each shot, explodes clearing neighbours, no lose.
	session = _special_session(["RR.BB......"],
			[{"cell": [2, 0], "type": "bomb_timer", "timer": 2}])
	result = _fire_and_land(session,
			BubbleTypesScript.BubbleColor.GREEN, Vector2i(6, 0))
	_check(result["exploded"].is_empty()
			and session.specials.timer_at(Vector2i(2, 0)) == 1,
			"bomb timer ticks down after a shot")
	result = _fire_and_land(session,
			BubbleTypesScript.BubbleColor.GREEN, Vector2i(7, 0))
	_check(result["exploded"].has(Vector2i(2, 0))
			and result["exploded"].has(Vector2i(1, 0))
			and result["exploded"].has(Vector2i(3, 0))
			and session.is_playing(),
			"bomb explodes at 0 clearing neighbours, no instant lose")
	_check(int(result["score_delta"]) == 30,
			"exploded bubbles score as pops (3 x 10)")
	# Chain explosion: neighbouring bomb goes off too.
	session = _special_session(["R...B......"],
			[{"cell": [1, 0], "type": "bomb_timer", "timer": 1},
			 {"cell": [2, 0], "type": "bomb_timer", "timer": 9}])
	result = _fire_and_land(session,
			BubbleTypesScript.BubbleColor.GREEN, Vector2i(6, 0))
	_check(result["exploded"].has(Vector2i(1, 0))
			and result["exploded"].has(Vector2i(2, 0)),
			"blast chain-explodes neighbouring bomb")
	# Bomb that drops is defused.
	session = _special_session(["RRR........", ".........."],
			[{"cell": [0, 1], "type": "bomb_timer", "timer": 1}])
	result = _fire_and_land(session,
			BubbleTypesScript.BubbleColor.RED, Vector2i(3, 0))
	_check(result["dropped"].has(Vector2i(0, 1))
			and result["exploded"].is_empty(),
			"dropped bomb is defused, does not explode")
	# Changer cycles through level colours each shot.
	session = _special_session(["R.B........"],
			[{"cell": [0, 0], "type": "changer"}])
	_fire_and_land(session, BubbleTypesScript.BubbleColor.BLUE,
			Vector2i(3, 0))
	_check(session.grid.get_cell(Vector2i(0, 0))
			== BubbleTypesScript.BubbleColor.BLUE,
			"changer cycles red -> blue after a shot")
	_fire_and_land(session, BubbleTypesScript.BubbleColor.BLUE,
			Vector2i(4, 0))
	_check(session.grid.get_cell(Vector2i(0, 0))
			== BubbleTypesScript.BubbleColor.RED,
			"changer cycles back after next shot")
	# Portal: trajectory teleports, guide shows the same path.
	session = _special_session(
			[".....R.....", "..........", "...........", ".B........"],
			[{"cell": [0, 3], "type": "portal", "pair": [9, 3]},
			 {"cell": [9, 3], "type": "portal", "pair": [0, 3]}])
	var portal_center: Vector2 = session.grid.cell_center(Vector2i(0, 3))
	var angle: float = TrajectoryScript.angle_from_points(
			LAUNCHER, portal_center)
	var sim: Dictionary = TrajectoryScript.simulate(
			session.grid, LAUNCHER, angle, -1, session.specials)
	_check(int(sim["teleport_count"]) == 1,
			"shot touching portal teleports to its pair")
	var guide: Dictionary = TrajectoryScript.simulate(
			session.grid, LAUNCHER, angle,
			TrajectoryScript.GUIDE_MAX_BOUNCES, session.specials)
	_check(int(guide["teleport_count"]) == 1
			and guide["snap_cell"] == sim["snap_cell"],
			"aim guide shows portal teleport, same landing")
	# Clear win with only portals remaining.
	session = _special_session(
			["RR.........", "..........", ".B........."],
			[{"cell": [0, 2], "type": "portal", "pair": [9, 2]},
			 {"cell": [9, 2], "type": "portal", "pair": [0, 2]}])
	# Remove the blue so only reds + portals remain.
	session.grid.clear_cell(Vector2i(1, 2))
	result = _fire_and_land(session,
			BubbleTypesScript.BubbleColor.RED, Vector2i(2, 0))
	_check(session.state == GameSessionScript.STATE_WON
			and session.grid.bubble_count() == 2,
			"clear win when only portals remain")
	# Ceiling: drops every N shots, parity preserved, warning.
	session = _special_session(["RR.BB......"], [], 10, 2)
	_check(session.shots_until_ceiling_drop() == 2,
			"ceiling countdown starts at drop interval")
	var origin_y: float = session.grid.origin.y
	var neighbours_before: Array = session.grid.neighbours(Vector2i(5, 2))
	result = _fire_and_land(session,
			BubbleTypesScript.BubbleColor.GREEN, Vector2i(6, 0))
	_check(not bool(result["ceiling_dropped"])
			and session.shots_until_ceiling_drop() == 1,
			"ceiling warning: drops next shot")
	result = _fire_and_land(session,
			BubbleTypesScript.BubbleColor.GREEN, Vector2i(7, 0))
	_check(bool(result["ceiling_dropped"])
			and session.grid.ceiling_drops == 1
			and is_equal_approx(session.grid.origin.y - origin_y,
					session.grid.row_height()),
			"ceiling drops one row after N shots")
	_check(session.grid.neighbours(Vector2i(5, 2)) == neighbours_before
			and session.grid.row_width(2) == 11,
			"ceiling drop preserves parity and neighbours")
	_check(is_equal_approx(session.danger_line_y(),
			236.0 + float(GameSessionScript.DANGER_ROW)
				* session.grid.row_height()),
			"danger line stays fixed while ceiling descends")
	# Ceiling drop can cross the danger line and lose.
	session = _special_session(
			["RR.BB......", "..........", "R.........."], [], 10, 2)
	for i in range(11):
		session.grid.drop_ceiling()
	session.shots_fired = 1
	result = _fire_and_land(session,
			BubbleTypesScript.BubbleColor.GREEN, Vector2i(6, 0))
	_check(bool(result["ceiling_dropped"])
			and session.state == GameSessionScript.STATE_LOST
			and session.lose_reason
				== GameSessionScript.LOSE_DANGER_LINE,
			"ceiling drop pushing bubble to danger row loses")
	# Winning shot does not drop the ceiling.
	session = _special_session(["RR........."], [], 10, 2)
	session.shots_fired = 1
	result = _fire_and_land(session,
			BubbleTypesScript.BubbleColor.RED, Vector2i(2, 0))
	_check(session.state == GameSessionScript.STATE_WON
			and not bool(result["ceiling_dropped"]),
			"winning shot wins, ceiling does not drop")
	# Copy helpers.
	_check(UiLogicScript.special_label("bomb_timer") == "Bomb"
			and UiLogicScript.special_icon("portal") != "",
			"special labels and icons")
	_check(UiLogicScript.ceiling_hud_text(-1) == ""
			and UiLogicScript.ceiling_hud_text(1).contains("next shot")
			and UiLogicScript.ceiling_hud_text(3).contains("3"),
			"ceiling HUD warning text")
	_check(UiLogicScript.special_instruction(["ice", "portal"], 4)
			.contains("thaw")
			and UiLogicScript.special_howto_lines().size() == 7,
			"special instruction + how-to lines cover all mechanics")
	_check(UiLogicScript.level_tag(["stone"], 0, "clear") == "Stone"
			and UiLogicScript.level_tag([], 4, "clear") == "Ceiling"
			and UiLogicScript.level_tag([], 0, "boss") == "Boss",
			"home level tag prefers special, then ceiling, then goal")

# --- Task 3.3: boosters, coins, lives ---------------------------------

func _test_economy_boosters_lives() -> void:
	# Config defaults: doc prices, generous testing start.
	var economy: RefCounted = EconomyScript.new()
	_check(economy.price("rainbow") == 100
			and economy.price("bomb") == 150
			and economy.price("fireball") == 200
			and economy.price("extra_5_shots") == 120,
			"booster prices rainbow100 bomb150 fireball200 extra120")
	_check(economy.coins == 500 and economy.count("rainbow") == 2
			and economy.lives == 5 and economy.max_lives == 5,
			"starting coins/inventory/lives generous for testing")
	# Shipped config parses to the same economy.
	var parsed: Variant = JSON.parse_string(
			FileAccess.get_file_as_string("res://data/config.json"))
	var from_config: RefCounted = EconomyScript.new(parsed)
	_check(from_config.coins == 500
			and from_config.count("fireball") == 2
			and from_config.refill_seconds == 20 * 60
			and from_config.lives_enabled,
			"config.json economy/lives parsed (20 min refill)")
	# Inventory is spent before coins.
	var result: Dictionary = economy.acquire("rainbow")
	_check(bool(result["ok"]) and result["source"] == "inventory"
			and economy.count("rainbow") == 1
			and economy.coins == 500,
			"acquire spends inventory before coins")
	economy.acquire("rainbow")
	result = economy.acquire("rainbow")
	_check(bool(result["ok"]) and result["source"] == "coins"
			and int(result["cost"]) == 100
			and economy.coins == 400,
			"empty inventory buys with coins")
	economy.coins = 50
	economy.inventory["fireball"] = 0
	result = economy.acquire("fireball")
	_check(not bool(result["ok"])
			and result["reason"] == "insufficient_coins"
			and economy.coins == 50,
			"insufficient coins spends nothing")
	_check(not bool(economy.acquire("nope")["ok"]),
			"unknown booster rejected")
	economy.refund_to_inventory("rainbow")
	_check(economy.count("rainbow") == 1,
			"refund returns booster to inventory")
	# Coin awards: first completion, improvement, no farming.
	_check(economy.award_for_win(0, 1) == 30
			and economy.award_for_win(0, 3) == 50,
			"first completion pays 20 + 10/star")
	_check(economy.award_for_win(1, 3) == 20
			and economy.award_for_win(2, 3) == 10,
			"star improvement pays 10 per new star only")
	_check(economy.award_for_win(3, 3) == 0
			and economy.award_for_win(2, 1) == 0
			and economy.award_for_win(0, 0) == 0,
			"replay without improvement pays 0 (no farming)")
	# Store: award banked once per improvement.
	ProgressStoreScript.reset()
	var start_coins: int = ProgressStoreScript.economy().coins
	_check(ProgressStoreScript.record_win(1, 2) == 40
			and ProgressStoreScript.economy().coins
					== start_coins + 40,
			"store banks first-completion award")
	_check(ProgressStoreScript.record_win(1, 2) == 0
			and ProgressStoreScript.record_win(1, 3) == 10,
			"store pays only new-star improvement after")
	ProgressStoreScript.reset()
	# Lives: consume on attempt, refund on win, refill clock.
	var clock: RefCounted = EconomyScript.new()
	_check(clock.consume_life_for_attempt(1000.0)
			and clock.lives == 4
			and clock.seconds_to_next_life(1000.0) == 1200,
			"attempt consumes a life, refill in 20:00")
	clock.refund_life_on_win(1000.0)
	_check(clock.lives == 5
			and clock.seconds_to_next_life(1000.0) == 0,
			"win refunds the life, refill cleared at max")
	for i in range(5):
		clock.consume_life_for_attempt(2000.0)
	_check(clock.lives == 0 and not clock.can_start_level(2000.0)
			and not clock.consume_life_for_attempt(2000.0),
			"out of lives blocks starting")
	_check(clock.seconds_to_next_life(2600.0) == 600
			and clock.lives == 0,
			"countdown ticks down before refill")
	clock.refresh_lives(3200.0)
	_check(clock.lives == 1 and clock.can_start_level(3200.0)
			and clock.seconds_to_next_life(3200.0) == 1200,
			"one life refills after 20 minutes")
	clock.refresh_lives(3200.0 + 20.0 * 60.0 * 10.0)
	_check(clock.lives == 5
			and clock.seconds_to_next_life(99999.0) == 0,
			"long absence refills to max, never above")
	_check(EconomyScript.format_countdown(600) == "10:00"
			and EconomyScript.format_countdown(61) == "1:01",
			"refill countdown format m:ss")
	# Lives behind the config switch: disabled = unlimited.
	var free: RefCounted = EconomyScript.new(
			{"lives": {"enabled": false, "max": 5,
					"refill_minutes": 20}})
	_check(free.consume_life_for_attempt(0.0)
			and free.can_start_level(0.0)
			and free.lives_text(0.0).contains("∞"),
			"lives disabled in config means unlimited")
	# Rainbow: wild bubble bridges two same-colour groups.
	var session: RefCounted = _session_for(
			["RR.RR.BB..."], 10, [100, 200, 300])
	_check(session.arm_booster("rainbow")
			and not session.arm_booster("fireball"),
			"one shot booster armed at a time")
	_check(session.disarm_booster() == "rainbow"
			and session.armed_booster == "",
			"disarm returns the booster")
	session.arm_booster("rainbow")
	session.current_color = BubbleTypesScript.BubbleColor.BLUE
	session.begin_shot()
	_check(session.fired_booster() == "rainbow"
			and session.armed_booster == "",
			"armed booster consumed by the shot")
	result = session.land_bubble(Vector2i(2, 0))
	_check(result["popped"].size() == 5
			and int(result["score_delta"]) == 50,
			"rainbow bridges RR + RR into a 5-pop")
	# Rainbow with no match stays as the largest adjacent colour.
	session = _session_for(["R.B........"], 10, [100, 200, 300])
	session.arm_booster("rainbow")
	session.current_color = BubbleTypesScript.BubbleColor.GREEN
	session.begin_shot()
	result = session.land_bubble(Vector2i(1, 0))
	_check(not bool(result["matched"])
			and session.grid.get_cell(Vector2i(1, 0))
					== BubbleTypesScript.BubbleColor.RED,
			"unmatched rainbow becomes adjacent colour")
	# Bomb booster: radius 1, floating drop, no shot spent.
	session = _session_for(
			["RRR........", "BBB.......", ".G........."], 10,
			[100, 200, 300])
	var shots_before: int = session.shots_left
	result = session.apply_bomb_booster(Vector2i(1, 1))
	_check(bool(result["ok"]) and result["popped"].size() == 6
			and session.shots_left == shots_before
			and session.grid.bubble_count() == 1,
			"bomb explodes target+neighbours, anchored corner stays")
	_check(not bool(session.apply_bomb_booster(
			Vector2i(5, 5))["ok"]),
			"bomb on empty cell rejected")
	# Bomb respects boss protection and damages the boss.
	session = _goal_session(["RRR........", "BBB......."], 10,
			[100, 200, 300], "boss",
			{"cell": [1, 0], "hp": 3})
	result = session.apply_bomb_booster(Vector2i(1, 1))
	_check(int(result["boss_damage"]) == 1
			and session.grid.is_occupied(Vector2i(1, 0)),
			"bomb cannot destroy boss, deals 1 goal damage")
	# Fireball: piercing path destroys bubbles along the line.
	session = _session_for(
			["RRR........", "BBB.......", ".G........."], 10,
			[100, 200, 300])
	session.arm_booster("fireball")
	session.current_color = BubbleTypesScript.BubbleColor.YELLOW
	session.begin_shot()
	var origin: Vector2 = session.grid.origin
	var path := PackedVector2Array([
			Vector2(origin.x + 540.0, 1700.0),
			session.grid.cell_center(Vector2i(5, 0))])
	# Path far from the left cluster destroys nothing there;
	# a path through column 1 destroys its column.
	result = session.apply_fireball(path)
	_check(bool(result["ok"]) and result["popped"].is_empty(),
			"fireball path missing bubbles destroys none")
	session = _session_for(
			["RRR........", "BBB.......", ".G........."], 10,
			[100, 200, 300])
	session.arm_booster("fireball")
	session.current_color = BubbleTypesScript.BubbleColor.YELLOW
	session.begin_shot()
	var through := PackedVector2Array([
			Vector2(session.grid.cell_center(Vector2i(1, 2)).x,
					1700.0),
			session.grid.cell_center(Vector2i(1, 0))])
	result = session.apply_fireball(through)
	_check(result["popped"].size() >= 3
			and not session.grid.is_occupied(Vector2i(1, 0))
			and not session.grid.is_occupied(Vector2i(1, 1)),
			"fireball ploughs through bubbles on its path")
	# Piercing trajectory ignores bubble contact, guide == shot.
	var sim_grid: RefCounted = session.grid
	var piercing: Dictionary = TrajectoryScript.simulate_piercing(
			sim_grid, LAUNCHER, 0.0)
	_check(piercing["hit_type"] == TrajectoryScript.HIT_CEILING
			and piercing["snap_cell"] == Vector2i(-1, -1),
			"piercing trajectory reaches ceiling, never lands")
	# Extra shots: in play, revive shots-out, not danger-line.
	session = _session_for(["RR.BB......"], 1, [100, 200, 300])
	_check(session.add_extra_shots(5) and session.shots_left == 6,
			"+5 shots during play")
	session = _session_for(["RR.BB......"], 1, [100, 200, 300])
	_fire_and_land(session, BubbleTypesScript.BubbleColor.YELLOW,
			Vector2i(8, 0))
	_check(session.state == GameSessionScript.STATE_LOST
			and session.lose_reason
					== GameSessionScript.LOSE_SHOTS_OUT,
			"shots-out loss staged for continue")
	_check(session.add_extra_shots(5)
			and session.state == GameSessionScript.STATE_PLAYING
			and session.shots_left == 5
			and session.current_color
					!= BubbleTypesScript.BubbleColor.EMPTY,
			"+5 shots revives shots-out loss with a bubble ready")
	session.state = GameSessionScript.STATE_LOST
	session.lose_reason = GameSessionScript.LOSE_DANGER_LINE
	_check(not session.add_extra_shots(5),
			"+5 shots cannot revive danger-line loss")
	# Booster copy for HUD/confirm popups.
	_check(EconomyScript.booster_label("extra_5_shots")
			== "+5 Shots"
			and EconomyScript.booster_description("bomb") != "",
			"booster labels and descriptions")


func _write_text(path: String, text: String) -> void:
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_string(text)
	file.close()


func _test_save_system() -> void:
	var save: RefCounted = SaveSystemScript.new(
			"user://test_save_34.json")
	save.delete_all()
	# No files at all: defaults, no crash.
	var loaded: Dictionary = save.load_data()
	_check(str(loaded["source"]) == "defaults"
			and int(loaded["data"]["version"])
					== SaveSystemScript.VERSION,
			"save: missing file loads defaults")
	# Round-trip.
	var data: Dictionary = SaveSystemScript.defaults()
	data["highest_completed"] = 4
	data["stars_by_level"] = {"1": 3, "2": 2}
	data["coins"] = 777
	data["remove_ads"] = true
	_check(save.save_data(data), "save: first write succeeds")
	loaded = save.load_data()
	_check(str(loaded["source"]) == "save"
			and int(loaded["data"]["coins"]) == 777
			and int(loaded["data"]["stars_by_level"]["1"]) == 3
			and bool(loaded["data"]["remove_ads"]),
			"save: round-trip keeps progress/coins/flag")
	_check(not FileAccess.file_exists(save.temp_path),
			"save: temp file renamed away, not left behind")
	# Second write rotates the previous save into the backup.
	data["coins"] = 888
	_check(save.save_data(data)
			and FileAccess.file_exists(save.backup_path),
			"save: second write keeps one backup")
	# Corrupt main file: recover from backup (coins 777).
	_write_text(save.save_path, "{not json!!")
	loaded = save.load_data()
	_check(str(loaded["source"]) == "backup"
			and int(loaded["data"]["coins"]) == 777,
			"save: corrupt main falls back to backup")
	# Both corrupt: defaults, never crash.
	_write_text(save.backup_path, "garbage")
	loaded = save.load_data()
	_check(str(loaded["source"]) == "defaults",
			"save: both corrupt falls back to defaults")
	# Migration/sanitize: v0 partial data gains fields, clamps.
	var migrated: Dictionary = SaveSystemScript.sanitize({
		"coins": -50,
		"stars_by_level": {"1": 9, "x": 2, "2": 0},
		"settings": {"music_on": false,
				"music_volume_db": -99.0},
		"unknown_key": 123,
	})
	_check(int(migrated["version"]) == SaveSystemScript.VERSION
			and int(migrated["coins"]) == 0
			and int(migrated["stars_by_level"]["1"]) == 3
			and not migrated["stars_by_level"].has("2")
			and not migrated.has("unknown_key")
			and not bool(migrated["settings"]["music_on"])
			and float(migrated["settings"]["music_volume_db"])
					== SaveSystemScript.VOLUME_MIN_DB
			and int(migrated["inventory"]["rainbow"]) == 2,
			"save: v0 migration fills/clamps/drops unknown")
	_check(SaveSystemScript.sanitize("nonsense")["coins"] == 500,
			"save: non-dictionary sanitizes to defaults")
	save.delete_all()


func _test_progress_persistence() -> void:
	# Restart survival: write through ProgressStore with a temp
	# path, wipe memory, reload, everything must come back.
	var path: String = "user://test_progress_34.json"
	SaveSystemScript.new(path).delete_all()
	ProgressStoreScript.reset()
	ProgressStoreScript.load_save(path)
	ProgressStoreScript.record_win(1, 3)
	ProgressStoreScript.record_win(2, 2)
	ProgressStoreScript.set_setting("music_on", false)
	ProgressStoreScript.set_volume("sfx_volume_db", -12.0)
	ProgressStoreScript.economy().coins = 1234
	ProgressStoreScript.economy().inventory["bomb"] = 7
	ProgressStoreScript.notify_economy_changed()
	ProgressStoreScript.try_consume_life()
	var lives_after: int = ProgressStoreScript.economy().lives
	_check(FileAccess.file_exists(path),
			"persistence: mutations autosave to disk")
	var source: String = ProgressStoreScript.reload_from_disk()
	_check(source == "save"
			and ProgressStoreScript.highest_completed == 2
			and ProgressStoreScript.stars_for(1) == 3
			and ProgressStoreScript.stars_for(2) == 2
			and ProgressStoreScript.economy().coins
					== 1234 + 0 # win awards already banked pre-set
			and ProgressStoreScript.economy().count("bomb") == 7
			and ProgressStoreScript.economy().lives == lives_after
			and not ProgressStoreScript.get_setting("music_on")
			and ProgressStoreScript.get_volume("sfx_volume_db")
					== -12.0,
			"persistence: progress survives restart (reload)")
	# Reset progress keeps settings, restores starting economy.
	ProgressStoreScript.reset_progress()
	_check(ProgressStoreScript.highest_completed == 0
			and ProgressStoreScript.economy().coins == 500
			and not ProgressStoreScript.get_setting("music_on"),
			"persistence: reset progress keeps settings")
	ProgressStoreScript.reload_from_disk()
	_check(ProgressStoreScript.highest_completed == 0,
			"persistence: reset itself is saved")
	ProgressStoreScript.reset()
	SaveSystemScript.new(path).delete_all()


func _test_shop_logic() -> void:
	var economy: RefCounted = EconomyScript.new({})
	economy.coins = 1000
	_check(ShopLogicScript.booster_pack_price(100, 1) == 100
			and ShopLogicScript.booster_pack_price(100, 3) == 270
			and ShopLogicScript.booster_pack_price(150, 3) == 405,
			"shop: bundle price is 10% off, tidy multiple of 5")
	var before: int = economy.count("rainbow")
	var result: Dictionary = \
			ShopLogicScript.buy_boosters_with_coins(
					economy, "rainbow", 3)
	_check(bool(result["ok"]) and economy.coins == 730
			and economy.count("rainbow") == before + 3,
			"shop: buy booster bundle with coins works")
	economy.coins = 50
	result = ShopLogicScript.buy_boosters_with_coins(
			economy, "fireball", 1)
	_check(not bool(result["ok"])
			and str(result["reason"]) == "insufficient_coins"
			and economy.coins == 50,
			"shop: insufficient coins changes nothing")
	result = ShopLogicScript.buy_boosters_with_coins(
			economy, "nope", 1)
	_check(not bool(result["ok"]), "shop: unknown booster rejected")
	# Real-money catalogue shape (billing service is 5.1):
	# 3 coin packs + remove ads, all with placeholder prices.
	_check(ShopLogicScript.COIN_PACKS.size() == 3
			and int(ShopLogicScript.COIN_PACKS[0]["coins"]) > 0
			and str(ShopLogicScript.REMOVE_ADS["id"])
					== "remove_ads",
			"shop: coin pack/remove ads catalogue present")


func _test_map_logic() -> void:
	var worlds: Array = MapLogicScript.load_worlds()
	_check(worlds.size() == 10
			and str(worlds[0]["name"]) == "Sky Garden"
			and str(worlds[9]["name"]) == "Galaxy",
			"map: 10 worlds load in order")
	_check(MapLogicScript.level_range_label(worlds[1])
					== "Levels 51–100"
			and MapLogicScript.mechanic_label(worlds[1])
					== "New: Stone bubbles",
			"map: range + mechanic labels")
	var existing: Array = [1, 2, 3, 4, 5, 6, 7, 8, 9, 10]
	_check(MapLogicScript.world_playable(worlds[0], existing)
			and not MapLogicScript.world_playable(
					worlds[1], existing)
			and MapLogicScript.playable_levels_in_world(
					worlds[0], existing).size() == 10,
			"map: only world 1 playable with levels 1-10")
	_check(MapLogicScript.world_playable(worlds[1], [51]),
			"map: world opens when its level files exist")
	var first: Vector2 = MapLogicScript.node_offset(0)
	var second: Vector2 = MapLogicScript.node_offset(1)
	var tenth: Vector2 = MapLogicScript.node_offset(9)
	_check(first.y == 0.0 and second.y > first.y
			and tenth.y > second.y
			and absf(second.x) > 100.0
			and absf(tenth.x) <= MapLogicScript.NODE_SWING_X,
			"map: path nodes march down and wind")
	_check(MapLogicScript.path_height(10)
			== 9.0 * MapLogicScript.NODE_SPACING_Y,
			"map: path height fits node count")
	# Direct-map v2: the trail is a smooth winding S-curve,
	# not straight diagonals. Nodes sit on the continuous
	# curve, the curve bows away from the straight chord
	# between nodes, and sideways steps stay gradual.
	var on_curve: bool = true
	var bows: bool = false
	var gradual: bool = true
	for index in range(50):
		if MapLogicScript.node_offset(index) \
				!= MapLogicScript.curve_offset(float(index)):
			on_curve = false
		if index > 0:
			var a: Vector2 = MapLogicScript.node_offset(index - 1)
			var b: Vector2 = MapLogicScript.node_offset(index)
			var mid: Vector2 = MapLogicScript.curve_offset(
					float(index) - 0.5)
			if absf(mid.x - (a.x + b.x) * 0.5) > 12.0:
				bows = true
			if absf(b.x - a.x) > 250.0:
				gradual = false
	_check(on_curve and bows and gradual,
			"map: smooth S-curve trail through nodes")
	# Phase 3 check: every mechanic has a test level in 1-10.
	var loader: RefCounted = LevelLoaderScript.new()
	var goals: Dictionary = {}
	var specials: Dictionary = {}
	var ceiling_levels: int = 0
	for level_id in existing:
		var level: RefCounted = loader.load_level_by_id(level_id)
		goals[level.goal] = true
		for special in level.special_types():
			specials[special] = true
		if level.ceiling_drop_every > 0:
			ceiling_levels += 1
	_check(goals.size() == 4 and specials.size() >= 7
			and ceiling_levels >= 1,
			"map/phase3: goals+specials+ceiling all have levels")


func _test_level_validator_generator() -> void:
	var loader: RefCounted = LevelLoaderScript.new()
	# Showcase levels 1-10 pass deep validation (warnings allowed).
	var showcase_ok: bool = true
	var showcase: Array = []
	for level_id in range(1, 11):
		var level: RefCounted = loader.load_level_by_id(level_id)
		showcase.append(level)
		if not bool(LevelValidatorScript.validate_level(level)["ok"]):
			showcase_ok = false
	_check(showcase_ok, "validator: showcase levels 1-10 pass deep check")
	_check(LevelValidatorScript.find_duplicates(showcase).is_empty(),
			"validator: showcase boards are all distinct")

	# A generated level mutated into each failure mode is rejected.
	var base: Dictionary = LevelGeneratorScript.generate(60)
	_check(bool(LevelValidatorScript.validate_dict(base)["ok"]),
			"validator: generated level 60 accepted")
	var floating: Dictionary = base.duplicate(true)
	var rows: Array = floating["rows"].duplicate()
	rows.append("R..........")
	rows.append("...........")
	rows.append("R..........")
	floating["rows"] = rows
	_check(not bool(LevelValidatorScript.validate_dict(floating)["ok"]),
			"validator: floating bubbles rejected")
	var early_special: Dictionary = base.duplicate(true)
	early_special["specials"] = [{"cell": [5, 3], "type": "portal",
			"pair": [0, 3]}, {"cell": [0, 3], "type": "portal",
			"pair": [5, 3]}]
	var early_rows: Array = early_special["rows"].duplicate()
	early_rows[3] = _blank_cells(String(early_rows[3]), [0, 5])
	early_special["rows"] = early_rows
	early_special.erase("goal_params")
	early_special["goal"] = "clear"
	_check(not bool(LevelValidatorScript.validate_dict(
			early_special)["ok"]),
			"validator: portal before world 9 rejected")
	var early_ceiling: Dictionary = LevelGeneratorScript.generate(30)
	early_ceiling["ceiling_drop_every"] = 5
	_check(not bool(LevelValidatorScript.validate_dict(
			early_ceiling)["ok"]),
			"validator: ceiling before world 5 rejected")
	var wrong_colours: Dictionary = LevelGeneratorScript.generate(60)
	var colour_rows: Array = []
	for row_text in wrong_colours["rows"]:
		colour_rows.append(String(row_text).replace("R", "O")
				.replace("B", "P"))
	wrong_colours["rows"] = colour_rows
	# World 2 allows exactly 4 colours; force a 5th/6th in.
	var first_row: String = String(colour_rows[0])
	colour_rows[0] = "RBPGO" + first_row.substr(5)
	wrong_colours["rows"] = colour_rows
	wrong_colours.erase("specials")
	wrong_colours.erase("goal_params")
	wrong_colours["goal"] = "clear"
	_check(not bool(LevelValidatorScript.validate_dict(
			wrong_colours)["ok"]),
			"validator: colour count outside world range rejected")
	var stone_ceiling: Dictionary = LevelGeneratorScript.generate(61)
	var stone_rows: Array = stone_ceiling["rows"].duplicate()
	stone_rows[0] = _blank_cells(String(stone_rows[0]), [5])
	stone_ceiling["rows"] = stone_rows
	stone_ceiling["goal"] = "clear"
	stone_ceiling.erase("goal_params")
	stone_ceiling["specials"] = [{"cell": [5, 0], "type": "stone"}]
	_check(not bool(LevelValidatorScript.validate_dict(
			stone_ceiling)["ok"]),
			"validator: ceiling stone on clear goal rejected")
	var absurd: Dictionary = LevelGeneratorScript.generate(62)
	absurd["shots"] = 2
	absurd["star_thresholds"] = [9000, 9500, 9900]
	_check(not bool(LevelValidatorScript.validate_dict(absurd)["ok"]),
			"validator: impossible shots/stars rejected")
	var boss_hard: Dictionary = LevelGeneratorScript.generate(70)
	boss_hard["goal_params"]["hp"] = 20
	boss_hard["shots"] = 10
	_check(not bool(LevelValidatorScript.validate_dict(boss_hard)["ok"]),
			"validator: boss hp over shots rejected")

	# Duplicate detection by board hash.
	var dup_a: RefCounted = loader.parse_level(
			LevelGeneratorScript.generate(80))
	var dup_dict: Dictionary = LevelGeneratorScript.generate(80)
	dup_dict["id"] = 81
	dup_dict["shots"] = 30
	var dup_b: RefCounted = loader.parse_level(dup_dict)
	_check(LevelValidatorScript.board_hash(dup_a)
			== LevelValidatorScript.board_hash(dup_b)
			and LevelValidatorScript.find_duplicates(
					[dup_a, dup_b]).size() == 1,
			"validator: duplicate boards detected by hash")

	# Generator: determinism and campaign parameters.
	var first: Dictionary = LevelGeneratorScript.generate(123)
	var second: Dictionary = LevelGeneratorScript.generate(123)
	_check(JSON.stringify(first) == JSON.stringify(second),
			"generator: same id generates identical level")
	_check(JSON.stringify(first) != JSON.stringify(
			LevelGeneratorScript.generate(124)),
			"generator: neighbouring id differs")
	_check(LevelGeneratorScript.difficulty_for_level(11) == "easy"
			 and (LevelGeneratorScript.difficulty_for_level(15) == "hard")
			 and (LevelGeneratorScript.difficulty_for_level(20) == "boss")
			 and (LevelGeneratorScript.difficulty_for_level(19) == "hard"),
			"generator: difficulty wave 1 easy 5/9 hard 10 boss")
	_check(LevelGeneratorScript.goal_for_level(20) == "boss"
			 and (LevelGeneratorScript.goal_for_level(13) == "rescue")
			 and (LevelGeneratorScript.goal_for_level(15) == "balloons"),
			"generator: goal rotation with boss every 10th")
	_check(LevelGeneratorScript.colour_count_for_level(15) == 3
			 and (LevelGeneratorScript.colour_count_for_level(45) == 4)
			 and (LevelGeneratorScript.colour_count_for_level(60) == 4)
			 and (LevelGeneratorScript.colour_count_for_level(500) == 6),
			"generator: colour counts follow worlds")
	_check(LevelGeneratorScript.ceiling_for_level(150) == 0
			 and (LevelGeneratorScript.ceiling_for_level(205) > 0),
			"generator: ceiling only from world 5")

	# Pattern variety across a block of levels.
	var patterns: Dictionary = {}
	for level_id in range(11, 61):
		var report: Dictionary = \
				LevelGeneratorScript.generate_with_report(level_id)
		patterns[String(report["pattern"])] = true
	_check(patterns.size() >= 4,
			"generator: at least 4 patterns in levels 11-60")

	# The whole campaign generates valid, distinct boards.
	# (Files are written in 4.3/4.4; this proves the pipeline.)
	var hashes: Dictionary = {}
	var all_ok: bool = true
	var goals_seen: Dictionary = {}
	for level_id in range(11, 501):
		var report: Dictionary = \
				LevelGeneratorScript.generate_with_report(level_id)
		if not bool(report["validation"]["ok"]):
			all_ok = false
			print("FAIL detail: level ", level_id, " ",
					report["validation"]["errors"])
		hashes[String(report["validation"]["stats"]["hash"])] = true
		goals_seen[String(report["level"]["goal"])] = true
	_check(all_ok, "generator: levels 11-500 all deep-validate")
	_check(hashes.size() == 490,
			"generator: levels 11-500 boards all distinct")
	_check(goals_seen.size() == 4,
			"generator: all 4 goals appear in campaign")


func _blank_cells(row_text: String, cols: Array) -> String:
	var chars: Array = []
	for i in range(row_text.length()):
		chars.append("." if cols.has(i) else row_text[i])
	return "".join(chars)


func _test_bot_and_report() -> void:
	var loader: RefCounted = LevelLoaderScript.new()
	# Bot wins every showcase level booster-free, within caps.
	var showcase_won: bool = true
	var entries: Array = []
	for level_id in range(1, 11):
		var level: RefCounted = loader.load_level_by_id(level_id)
		var bot: Dictionary = BotPlayerScript.play(level)
		if not bool(bot["won"]) or bool(bot["timeout"]) \
				or bool(bot["capped"]):
			showcase_won = false
			print("FAIL detail: bot level ", level_id, " ", bot)
		entries.append(BotReportScript.make_entry(level, "file",
				LevelValidatorScript.validate_level(level), bot))
	_check(showcase_won, "bot: wins showcase 1-10 booster-free")
	# Determinism: same level, same moves/score/shots.
	var level_one: RefCounted = loader.load_level_by_id(1)
	var run_a: Dictionary = BotPlayerScript.play(level_one)
	var run_b: Dictionary = BotPlayerScript.play(level_one)
	_check(JSON.stringify(run_a["moves"])
				== JSON.stringify(run_b["moves"])
			and run_a["score"] == run_b["score"]
			and run_a["shots_used"] == run_b["shots_used"],
			"bot: deterministic moves and score")
	# Hard caps: shot cap, eval cap and time cap all stop cleanly.
	var shot_capped: Dictionary = BotPlayerScript.play(level_one,
			{"max_shots": 1})
	_check(int(shot_capped["shots_used"]) <= 1
			and not bool(shot_capped["won"]),
			"bot: shot cap respected")
	var eval_capped: Dictionary = BotPlayerScript.play(level_one,
			{"max_total_evals": 1, "max_evals_per_shot": 1})
	_check(bool(eval_capped["capped"])
			and int(eval_capped["evals"]) <= 1,
			"bot: eval cap reported, not a hang")
	var time_capped: Dictionary = BotPlayerScript.play(level_one,
			{"max_time_ms": 1})
	_check(bool(time_capped["timeout"])
			or bool(time_capped["won"]),
			"bot: time cap reported, not a hang")
	# Difficulty flags vs wave bands.
	_check(BotReportScript.difficulty_flag(true, 2, 20, "easy")
				== "too_easy"
			and BotReportScript.difficulty_flag(true, 12, 20, "medium")
				== "fair"
			and BotReportScript.difficulty_flag(true, 19, 20, "hard")
				== "tight"
			and BotReportScript.difficulty_flag(false, 20, 20, "boss")
				== "fail",
			"bot report: difficulty flags follow wave bands")
	# Recommendation: human margin over bot usage, tidy stars.
	var rec: Dictionary = BotReportScript.recommendation(
			{"won": true, "shots_used": 10, "score": 2000,
				"difficulty": "medium"})
	_check(int(rec["suggested_shots"]) == 16
			and rec["suggested_stars"] == [900, 1400, 1800],
			"bot report: shot/star recommendation formula")
	_check(BotReportScript.recommendation(
			{"won": false})["suggested_shots"] == 0,
			"bot report: no recommendation for a bot loss")
	# Report shaping: summary, markdown, csv, json.
	var summary: Dictionary = BotReportScript.summarize(entries)
	_check(int(summary["levels"]) == 10
			and int(summary["won"]) == 10
			and summary["by_world"].has("1")
			and summary["by_goal"].has("boss"),
			"bot report: summary by world and goal")
	var markdown: String = BotReportScript.to_markdown(
			"Bot report test", entries)
	_check(markdown.contains("## Per level")
			and markdown.contains("## By world")
			and markdown.contains("## By goal")
			and markdown.contains("Tuning recommendation"),
			"bot report: markdown sections present")
	var csv: String = BotReportScript.to_csv(entries)
	_check(csv.begins_with("level_id,world,goal")
			and csv.count("\n") == 11,
			"bot report: csv header plus one row per level")
	var parsed: Variant = JSON.parse_string(
			BotReportScript.to_json("Bot report test", entries))
	_check(typeof(parsed) == TYPE_DICTIONARY
			and parsed["levels"].size() == 10
			and int(parsed["summary"]["won"]) == 10,
			"bot report: json round-trips")


## Tasks 4.3/4.4: tuning rules + shipped levels 1-500.
func _test_levels_1_100_and_tuning() -> void:
	# Candidate acceptance: trivial / too-hard / fail rejected.
	_check(LevelTuningScript.candidate_rejection(
			{"won": true, "shots_used": 2}, 24, "hard", "balloons")
			.begins_with("trivial"),
			"tuning: trivial bot win rejected for seed retry")
	_check(LevelTuningScript.candidate_rejection(
			{"won": true, "shots_used": 25}, 27, "easy", "clear")
			.begins_with("too_hard"),
			"tuning: near-allowance bot win rejected as too hard")
	_check(LevelTuningScript.candidate_rejection(
			{"won": false, "lose_reason": "shots_out"},
			27, "easy", "clear").begins_with("bot_fail"),
			"tuning: bot loss rejected")
	_check(LevelTuningScript.candidate_rejection(
			{"won": true, "shots_used": 10}, 27, "medium", "clear")
			== "",
			"tuning: substantive bot win accepted")
	_check(LevelTuningScript.quality_score(
			{"won": true, "shots_used": 10}, 27, "medium", "clear")
			> LevelTuningScript.quality_score(
					{"won": false}, 27, "medium", "clear"),
			"tuning: fallback ranking prefers a win")
	_check(LevelTuningScript.stars_for_score(1000)
			== [450, 700, 900],
			"tuning: stars at 45/70/90% of bot score")
	var tuned: Dictionary = LevelTuningScript.apply_recommendation(
			{"shots": 27, "star_thresholds": [100, 200, 300]},
			{"won": true, "shots_used": 10, "score": 2700,
					"difficulty": "medium"})
	_check(int(tuned["shots"]) == 16
			and tuned["star_thresholds"] == [700, 1100, 1450],
			"tuning: recommendation cuts shots, bonus-adjusted stars")

	# Shipped set: exactly 1-500, loadable, valid, distinct.
	var loader: RefCounted = LevelLoaderScript.new()
	var ids: Array[int] = loader.existing_level_ids()
	_check(ids.size() == 500 and ids[0] == 1 and ids[499] == 500,
			"levels: exactly 1-500 shipped")
	var levels: Array = []
	var all_valid: bool = true
	var world_counts: Dictionary = {}
	var stone_everywhere_w2: bool = true
	var plain_w1_campaign: bool = true
	var boss_every_tenth: bool = true
	var mechanic_by_world: Dictionary = {}
	var ceiling_worlds: Dictionary = {}
	for level_id in ids:
		var level: RefCounted = loader.load_level_by_id(level_id)
		if level == null:
			all_valid = false
			continue
		levels.append(level)
		if not bool(LevelValidatorScript.validate_level(level)["ok"]):
			all_valid = false
			print("FAIL detail: level ", level_id, " ",
					LevelValidatorScript.validate_level(level)["errors"])
		world_counts[level.world] = \
				int(world_counts.get(level.world, 0)) + 1
		if level.world == 2 \
				and not level.special_types().has("stone"):
			stone_everywhere_w2 = false
		if level_id >= 11 and level.world == 1 \
				and (not level.specials.is_empty()
						or level.ceiling_drop_every != 0):
			plain_w1_campaign = false
		if level_id >= 11 and level_id % 10 == 0 \
				and level.goal != "boss":
			boss_every_tenth = false
		for special_type in level.special_types():
			mechanic_by_world["%d:%s" % [level.world,
					special_type]] = true
		if level.ceiling_drop_every != 0:
			ceiling_worlds[level.world] = true
	_check(all_valid and levels.size() == 500,
			"levels: 1-500 all load and deep-validate, 0 errors")
	_check(LevelValidatorScript.find_duplicates(levels).is_empty(),
			"levels: 1-500 boards all distinct")
	var fifty_each: bool = true
	for world_number in range(1, 11):
		if int(world_counts.get(world_number, 0)) != 50:
			fifty_each = false
	_check(fifty_each, "levels: all 10 worlds have 50 each")
	_check(stone_everywhere_w2,
			"levels: stone introduced across world 2 (51-100)")
	_check(plain_w1_campaign,
			"levels: world 1 campaign 11-50 has no specials/ceiling")
	_check(boss_every_tenth,
			"levels: boss goal every 10th level 20-500")
	_check(mechanic_by_world.has("3:ice")
			and mechanic_by_world.has("4:chain")
			and mechanic_by_world.has("6:hidden")
			and mechanic_by_world.has("7:bomb_timer")
			and mechanic_by_world.has("8:changer")
			and mechanic_by_world.has("9:portal")
			and ceiling_worlds.has(5),
			"levels: each world mechanic present from introduction")
	_check(mechanic_by_world.has("10:portal")
			or mechanic_by_world.has("10:changer")
			or mechanic_by_world.has("10:bomb_timer"),
			"levels: world 10 mixes late mechanics")

	# Map opens all 10 worlds, 50 nodes each (500 total).
	var worlds: Array = MapLogicScript.load_worlds()
	var map_ok: bool = worlds.size() == 10
	var map_nodes: int = 0
	for world in worlds:
		var playable: Array = \
				MapLogicScript.playable_levels_in_world(world, ids)
		map_nodes += playable.size()
		if playable.size() != 50 \
				or not MapLogicScript.world_playable(world, ids):
			map_ok = false
	_check(map_ok and map_nodes == 500,
			"map: all 10 worlds playable, 500 nodes")
	ProgressStoreScript.reset()
	_check(ProgressStoreScript.total_levels() == 500,
			"levels: progress store counts 500 levels")

	# Bot spot-checks, one boss per world (full 1-500 bot proof
	# is reports/bot_report_4.4-levels-1-500.*).
	var sample_won: bool = true
	for level_id in [50, 100, 150, 200, 250, 300, 350, 400,
			450, 500]:
		var bot: Dictionary = BotPlayerScript.play(
				loader.load_level_by_id(level_id))
		if not bool(bot["won"]) or bool(bot["timeout"]) \
				or bool(bot["capped"]):
			sample_won = false
			print("FAIL detail: bot tuned level ", level_id, " ", bot)
	_check(sample_won,
			"bot: wins boss sample every world booster-free")


func _test_ads_and_purchases() -> void:
	var test_config: Dictionary = {
		"ads": {
			"test_mode": true,
			"admob_app_id_test": "ca-app-pub-test~1",
			"admob_app_id_production": "",
			"rewarded_unit_id_test": "test-rewarded",
			"rewarded_unit_id_production": "",
			"interstitial_unit_id_test": "test-interstitial",
			"interstitial_unit_id_production": "",
			"rewarded_coins": 50, "rewarded_extra_shots": 5,
			"rewarded_extra_shots_per_attempt": 1,
			"interstitial_min_level": 20,
			"interstitial_every_n_levels": 3,
		},
		"billing": {"test_mode": true, "products": {
			"coins_small": "bubble_sky_coins_small",
			"coins_medium": "bubble_sky_coins_medium",
			"coins_large": "bubble_sky_coins_large",
			"remove_ads": "bubble_sky_remove_ads",
		}},
		"consent": {"required_before_production_ads": true},
	}
	var prod_config: Dictionary = test_config.duplicate(true)
	prod_config["ads"]["test_mode"] = false
	prod_config["billing"]["test_mode"] = false

	# --- Interstitial rules (pure AdsLogic) ---
	var base_ctx: Dictionary = {"level_id": 30,
			"in_level": false, "remove_ads": false,
			"levels_since_interstitial": 3,
			"ad_available": true}
	_check(bool(AdsLogicScript.interstitial_decision(
			base_ctx, test_config)["show"]),
			"ads: interstitial allowed lvl30, 3 since last")
	var ctx: Dictionary = base_ctx.duplicate()
	ctx["in_level"] = true
	_check(not bool(AdsLogicScript.interstitial_decision(
			ctx, test_config)["show"]),
			"ads: interstitial never during a level")
	ctx = base_ctx.duplicate()
	ctx["level_id"] = 19
	_check(str(AdsLogicScript.interstitial_decision(
			ctx, test_config)["reason"]) == "before_min_level",
			"ads: no interstitial before level 20")
	ctx = base_ctx.duplicate()
	ctx["levels_since_interstitial"] = 2
	_check(str(AdsLogicScript.interstitial_decision(
			ctx, test_config)["reason"]) == "frequency_cap",
			"ads: interstitial max 1 per 3 levels")
	ctx = base_ctx.duplicate()
	ctx["remove_ads"] = true
	_check(str(AdsLogicScript.interstitial_decision(
			ctx, test_config)["reason"]) == "remove_ads_owned",
			"ads: remove_ads removes interstitials")
	ctx = base_ctx.duplicate()
	ctx["ad_available"] = false
	_check(not bool(AdsLogicScript.interstitial_decision(
			ctx, test_config)["show"]),
			"ads: offline/no-fill interstitial skipped")
	# Counter transitions.
	var state: Dictionary = AdsLogicScript.default_ad_state()
	state = AdsLogicScript.ad_state_after_level(state, false, 20)
	state = AdsLogicScript.ad_state_after_level(state, false, 21)
	_check(int(state["levels_since_interstitial"]) == 2,
			"ads: counter increments per completed level")
	state = AdsLogicScript.ad_state_after_level(state, true, 22)
	_check(int(state["levels_since_interstitial"]) == 0
			and int(state["total_interstitials"]) == 1
			and int(state["last_interstitial_level"]) == 22,
			"ads: showing resets counter, totals tracked")

	# --- Rewarded offer visibility / reward gating ---
	_check(AdsLogicScript.rewarded_offer_visible(true,
			"coins", false, test_config)
			and not AdsLogicScript.rewarded_offer_visible(false,
					"coins", false, test_config),
			"ads: rewarded button hidden when unavailable")
	_check(not AdsLogicScript.rewarded_offer_visible(true,
			"extra_shots", true, test_config),
			"ads: rewarded revive once per attempt")
	_check(AdsLogicScript.reward_amount(test_config, "coins")
				== 50
			and AdsLogicScript.reward_amount(test_config,
					"extra_shots") == 5,
			"ads: reward amounts from config")
	_check(AdsLogicScript.unit_id(test_config, "rewarded")
				== "test-rewarded"
			and AdsLogicScript.unit_id(prod_config, "rewarded")
				== "",
			"ads: test ids in test mode, empty production ids")

	# --- AdsService fake / unavailable / offline ---
	var ads: RefCounted = AdsServiceScript.new(test_config)
	_check(ads.is_fake_backend()
			and ads.is_rewarded_available(),
			"ads: test fake available in test mode")
	var earned: Array = []
	ads.show_rewarded("coins", func(r: Dictionary) -> void:
		earned.append(bool(r["earned"])))
	_check(earned == [true], "ads: fake rewarded earned")
	ads.fake_rewarded_outcome = "skipped"
	earned.clear()
	ads.show_rewarded("coins", func(r: Dictionary) -> void:
		earned.append(bool(r["earned"])))
	_check(earned == [false],
			"ads: skipped rewarded grants no reward")
	ads.fake_rewarded_outcome = "failed"
	earned.clear()
	ads.show_rewarded("lives", func(r: Dictionary) -> void:
		earned.append(bool(r["earned"])))
	_check(earned == [false],
			"ads: failed rewarded grants no reward")
	ads.online = false
	_check(not ads.is_rewarded_available()
			and not ads.is_interstitial_available(),
			"ads: offline hides all ad offers")
	ads.online = true
	ads.rewarded_filled = false
	_check(not ads.is_rewarded_available(),
			"ads: no-fill hides rewarded offer")
	ads.rewarded_filled = true
	var prod_ads: RefCounted = AdsServiceScript.new(prod_config)
	_check(not prod_ads.is_fake_backend()
			and not prod_ads.is_rewarded_available(),
			"ads: production config has no fake, no ids = no ads")
	# Consent gate: production + ids filled still blocked until
	# consent resolves; granted unblocks the backend check.
	var consent_config: Dictionary = prod_config.duplicate(true)
	consent_config["ads"]["rewarded_unit_id_production"] = "prod-r"
	consent_config["ads"]["interstitial_unit_id_production"] \
			= "prod-i"
	var consent: RefCounted = ConsentServiceScript.new(
			consent_config)
	_check(not consent.can_request_ads(),
			"consent: production ads blocked while unknown")
	consent.set_status(ConsentServiceScript.STATUS_GRANTED)
	_check(consent.can_request_ads(),
			"consent: granted unblocks production ads")
	consent.set_status(ConsentServiceScript.STATUS_DENIED)
	_check(consent.can_request_ads()
			and not consent.personalized_ads_allowed(),
			"consent: denied = non-personalized ads only")
	# Interstitial via service honours rules + fake outcome.
	var shown: Array = []
	ads.maybe_show_interstitial({"level_id": 30,
			"in_level": false, "remove_ads": false,
			"levels_since_interstitial": 3},
			func(r: Dictionary) -> void:
				shown.append(bool(r["shown"])))
	_check(shown == [true],
			"ads: service shows eligible test interstitial")
	shown.clear()
	ads.maybe_show_interstitial({"level_id": 30,
			"in_level": false, "remove_ads": true,
			"levels_since_interstitial": 9},
			func(r: Dictionary) -> void:
				shown.append(bool(r["shown"])))
	_check(shown == [false],
			"ads: service respects remove_ads")

	# --- BillingService fake / production safety / restore ---
	var billing: RefCounted = BillingServiceScript.new(test_config)
	_check(billing.is_fake_backend()
			and billing.is_available("coins_small")
			and billing.is_available("remove_ads")
			and billing.product_id("remove_ads")
					== "bubble_sky_remove_ads",
			"billing: test fake + product ids from config")
	var bought: Array = []
	billing.purchase("coins_medium",
			func(r: Dictionary) -> void: bought.append(r))
	_check(bool(bought[0]["ok"])
			and int(bought[0]["coins"]) == 5500
			and bool(bought[0]["test_mode"]),
			"billing: test purchase grants labelled test coins")
	billing.fake_outcome = "cancelled"
	bought.clear()
	billing.purchase("coins_small",
			func(r: Dictionary) -> void: bought.append(r))
	_check(not bool(bought[0]["ok"])
			and int(bought[0]["coins"]) == 0,
			"billing: cancelled purchase grants nothing")
	billing.fake_outcome = "success"
	bought.clear()
	billing.purchase("remove_ads",
			func(r: Dictionary) -> void: bought.append(r))
	_check(bool(bought[0]["ok"])
			and bool(bought[0]["remove_ads"]),
			"billing: test remove_ads purchase grants entitlement")
	var restored: Array = []
	billing.restore_purchases(
			func(r: Dictionary) -> void: restored.append(r))
	_check(bool(restored[0]["ok"])
			and bool(restored[0]["entitlements"]["remove_ads"]),
			"billing: restore returns owned remove_ads")
	var prod_billing: RefCounted = BillingServiceScript.new(
			prod_config)
	_check(not prod_billing.is_available("coins_small"),
			"billing: production without plugin unavailable")
	bought.clear()
	prod_billing.purchase("coins_large",
			func(r: Dictionary) -> void: bought.append(r))
	_check(not bool(bought[0]["ok"])
			and int(bought[0]["coins"]) == 0,
			"billing: production fake never grants")

	# --- Economy grants + save v2 migration/persistence ---
	var economy: RefCounted = EconomyScript.new({})
	economy.coins = 100
	_check(economy.grant_coins(50) == 150
			and economy.grant_coins(-10) == 150,
			"economy: grant_coins banks, ignores negative")
	economy.lives = 1
	_check(economy.refill_lives_full(1000.0)
				== economy.max_lives
			and economy.next_refill_at == 0.0,
			"economy: rewarded refill restores full lives")
	var migrated: Dictionary = SaveSystemScript.sanitize({
		"version": 1, "remove_ads": true, "coins": 42})
	_check(int(migrated["version"]) == 3
			and bool(migrated["entitlements"]["remove_ads"])
			and bool(migrated["remove_ads"])
			and int(migrated["ad_state"]["total_rewarded"]) == 0,
			"save: v1 remove_ads migrates to v3 entitlements")
	var clamped: Dictionary = SaveSystemScript.sanitize({
		"ad_state": {"levels_since_interstitial": -3,
			"total_interstitials": 7, "junk": 9}})
	_check(int(clamped["ad_state"]["levels_since_interstitial"])
				== 0
			and int(clamped["ad_state"]["total_interstitials"])
				== 7
			and not clamped["ad_state"].has("junk"),
			"save: ad_state clamped, unknown keys dropped")
	# ProgressStore: purchase apply + counters survive restart.
	var path: String = "user://test_ads_51.json"
	SaveSystemScript.new(path).delete_all()
	ProgressStoreScript.reset()
	ProgressStoreScript.load_save(path)
	var coins_before: int = ProgressStoreScript.economy().coins
	ProgressStoreScript.apply_purchase_result(
			{"ok": true, "coins": 1000, "remove_ads": true})
	ProgressStoreScript.apply_purchase_result(
			{"ok": false, "coins": 9999, "remove_ads": false})
	ProgressStoreScript.record_level_completed_for_ads(30, false)
	ProgressStoreScript.record_rewarded_earned()
	ProgressStoreScript.reload_from_disk()
	_check(ProgressStoreScript.economy().coins
				== coins_before + 1000
			and ProgressStoreScript.remove_ads
			and bool(ProgressStoreScript.entitlements[
					"remove_ads"])
			and int(ProgressStoreScript.ad_state[
					"levels_since_interstitial"]) == 1
			and int(ProgressStoreScript.ad_state[
					"total_rewarded"]) == 1,
			"persistence: entitlements/ad counters survive restart")
	ProgressStoreScript.reset_progress()
	_check(ProgressStoreScript.remove_ads
			and int(ProgressStoreScript.ad_state[
					"total_rewarded"]) == 0,
			"persistence: reset keeps remove_ads, clears counters")
	ProgressStoreScript.reset()
	SaveSystemScript.new(path).delete_all()
	# Shipped config: test mode on, Google test units present,
	# production ids empty for the owner to fill.
	var shipped: Dictionary = ProgressStoreScript.config()
	_check(AdsLogicScript.is_test_mode(shipped)
			and AdsLogicScript.unit_id(shipped, "rewarded")
				.begins_with("ca-app-pub-3940256099942544/")
			and AdsLogicScript.unit_id(shipped, "interstitial")
				.begins_with("ca-app-pub-3940256099942544/"),
			"config: Google test ad units, test mode labelled")


## Task 5.2: consent gating, analytics allowlist/no-PII,
## crash local ring + opt-in upload stub, privacy policy.
func _test_analytics_consent_privacy() -> void:
	# ConsentLogic defaults / prompt / choices.
	var fresh: Dictionary = ConsentLogicScript.defaults()
	_check(ConsentLogicScript.needs_prompt(fresh)
			and not ConsentLogicScript.can_request_ads(fresh)
			and not ConsentLogicScript.analytics_allowed(fresh)
			and not ConsentLogicScript.crash_upload_allowed(
					fresh),
			"consent: undecided blocks ads/analytics/crash")
	var declined: Dictionary = \
			ConsentLogicScript.decline_all(1000.0)
	_check(not ConsentLogicScript.needs_prompt(declined)
			and ConsentLogicScript.can_request_ads(declined)
			and not ConsentLogicScript\
					.personalized_ads_allowed(declined)
			and not ConsentLogicScript.analytics_allowed(
					declined),
			"consent: decline-all playable, non-personalized")
	var accepted: Dictionary = \
			ConsentLogicScript.accept_all(1000.0)
	_check(ConsentLogicScript.personalized_ads_allowed(accepted)
			and ConsentLogicScript.analytics_allowed(accepted)
			and ConsentLogicScript.crash_upload_allowed(
					accepted)
			and int(accepted["policy_version"])
					== ConsentLogicScript.POLICY_VERSION
			and float(accepted["decided_at"]) == 1000.0,
			"consent: accept-all opts in, version+date kept")
	var old_policy: Dictionary = accepted.duplicate()
	old_policy["policy_version"] = 0
	_check(ConsentLogicScript.needs_prompt(old_policy),
			"consent: policy update re-prompts")
	var junk: Dictionary = ConsentLogicScript.sanitize(
			{"decided": false, "analytics": true,
			"policy_version": 5, "decided_at": 9.0})
	_check(not bool(junk["analytics"])
			and int(junk["policy_version"]) == 0,
			"consent: undecided sanitize forces opt-ins off")

	# Analytics allowlist: PII / free text / unknown dropped.
	var params: Dictionary = \
			AnalyticsLogicScript.sanitize_params("level_win", {
				"level_id": 7, "score": 1200,
				"email": "a@b.com", "device_id": "xyz",
				"goal": "clear", "note": "hello world",
				"nested": {"x": 1}})
	_check(int(params.get("level_id", 0)) == 7
			and str(params.get("goal", "")) == "clear"
			and not params.has("email")
			and not params.has("device_id")
			and not params.has("note")
			and not params.has("nested"),
			"analytics: allowlist drops PII/free-text/nested")
	_check(AnalyticsLogicScript.sanitize_params(
			"made_up_event", {"level_id": 1}).is_empty()
			and not AnalyticsLogicScript.is_event_allowed(
					"made_up_event"),
			"analytics: unknown event rejected")
	for event_name in ["level_start", "level_win",
			"level_lose", "booster_used",
			"booster_purchased", "ad_offer_shown",
			"ad_shown", "ad_reward_earned", "ad_failed",
			"purchase_started", "purchase_completed",
			"purchase_failed", "purchase_restored",
			"consent_decided", "app_open"]:
		_check(AnalyticsLogicScript.is_event_allowed(event_name),
				"analytics: funnel event allowlisted "
				+ event_name)

	# AnalyticsService consent gate + local ring log.
	var consent: RefCounted = ConsentServiceScript.new(
			{"ads": {"test_mode": false},
			"consent": {"required_before_production_ads": true}})
	var analytics: RefCounted = AnalyticsServiceScript.new(
			{}, consent)
	_check(not analytics.level_start(1, 1, "clear")
			and analytics.local_log().is_empty(),
			"analytics: nothing recorded before consent")
	consent.set_choices(declined)
	_check(not analytics.level_win(1, 1, "clear", 500, 2, 4, 20)
			and analytics.local_log().is_empty(),
			"analytics: decline records nothing")
	consent.set_choices(accepted)
	_check(analytics.level_start(1, 1, "clear")
			and analytics.level_win(1, 1, "clear", 500, 2, 4, 20)
			and analytics.booster_used("bomb", 1, "coins")
			and analytics.ad_event("ad_reward_earned", "coins")
			and analytics.purchase_event(
					"purchase_completed", "coins_small", true)
			and analytics.local_log().size() == 5,
			"analytics: opt-in records funnel locally")
	_check(not analytics.log_event("level_win",
			{"email": "a@b.com", "level_id": 2}) == false
			and not analytics.local_log().back()["params"]\
					.has("email"),
			"analytics: PII param stripped at service")

	# CrashService: local ring, sanitized, upload opt-in stub.
	var crash_path: String = "user://test_crash_52.log"
	var crash: RefCounted = CrashServiceScript.new(
			{}, consent, crash_path)
	crash.clear_local()
	crash.record_error("boom", {"level_id": 3,
			"email": "a@b.com", "device_id": "xyz"})
	_check(crash.entries().size() == 1
			and not crash.entries()[0]["context"].has("email")
			and not crash.entries()[0]["context"].has(
					"device_id")
			and crash.pending_count() == 1,
			"crash: local entry sanitized, pending")
	consent.set_choices(declined)
	_check(str(crash.upload_pending()["reason"])
			== "not_opted_in",
			"crash: upload blocked without opt-in")
	consent.set_choices(accepted)
	_check(str(crash.upload_pending()["reason"])
			== "no_crash_provider_configured",
			"crash: opt-in upload stub sends nothing")
	for i in range(60):
		crash.record_error("e%d" % i)
	_check(crash.entries().size()
			== CrashServiceScript.MAX_ENTRIES,
			"crash: ring log capped")
	var crash_reload: RefCounted = CrashServiceScript.new(
			{}, consent, crash_path)
	_check(crash_reload.entries().size()
			== CrashServiceScript.MAX_ENTRIES,
			"crash: local log survives reload")
	crash_reload.clear_local()
	DirAccess.remove_absolute(
			ProjectSettings.globalize_path(crash_path))

	# Save v3 consent migration + persistence + reset keeps it.
	var migrated: Dictionary = SaveSystemScript.sanitize(
			{"version": 2, "coins": 7})
	_check(int(migrated["version"]) == 3
			and ConsentLogicScript.needs_prompt(
					migrated["consent"]),
			"save: v2 migrates to v3, consent undecided")
	var path: String = "user://test_consent_52.json"
	SaveSystemScript.new(path).delete_all()
	ProgressStoreScript.reset()
	ProgressStoreScript.load_save(path)
	_check(ProgressStoreScript.needs_consent_prompt(),
			"consent: first launch needs prompt")
	ProgressStoreScript.set_consent(
			ConsentLogicScript.make_choice(
					false, true, false, 2000.0))
	ProgressStoreScript.reload_from_disk()
	_check(not ProgressStoreScript.needs_consent_prompt()
			and bool(ProgressStoreScript.consent["analytics"])
			and not bool(ProgressStoreScript.consent[
					"personalized_ads"])
			and ProgressStoreScript.consent_service()\
					.analytics_allowed()
			and ProgressStoreScript.analytics_service()\
					.is_enabled(),
			"consent: choice persists + gates services")
	ProgressStoreScript.reset_progress()
	_check(bool(ProgressStoreScript.consent["analytics"]),
			"consent: reset progress keeps consent")
	ProgressStoreScript.reset()
	SaveSystemScript.new(path).delete_all()

	# Privacy policy: in-app text + hosted docs + placeholders.
	_check(PrivacyPolicyTextScript.TEXT.contains(
			"Privacy Policy")
			and PrivacyPolicyTextScript.TEXT.contains(
					"[OWNER:")
			and PrivacyPolicyTextScript.TEXT.contains(
					"Settings")
			and PrivacyPolicyTextScript.VERSION
					== ConsentLogicScript.POLICY_VERSION,
			"privacy: in-app policy text + placeholders")
	for doc_path in ["res://docs/PRIVACY_POLICY.md",
			"res://docs/privacy-policy.html",
			"res://docs/DATA_SAFETY_CHECKLIST.md"]:
		var text: String = FileAccess.get_file_as_string(
				doc_path)
		_check(text.length() > 500
				and text.contains("Bubble Sky"),
				"privacy: doc present " + doc_path)
	var html: String = FileAccess.get_file_as_string(
			"res://docs/privacy-policy.html")
	_check(html.contains("<html") and html.contains(
			"[OWNER:"),
			"privacy: HTML ready to host, placeholders marked")
	var shipped: Dictionary = ProgressStoreScript.config()
	_check(int(shipped.get("consent", {}).get(
			"policy_version", 0))
			== ConsentLogicScript.POLICY_VERSION
			and str(shipped.get("analytics", {}).get(
					"provider", "x")) == ""
			and str(shipped.get("crash_reports", {}).get(
					"provider", "x")) == "",
			"config: consent version, no provider account yet")


## Task 5.3: performance fixes + bug-hunt regressions.
func _test_performance_regressions() -> void:
	# ASCII star row for 500 map nodes (font-fallback cost).
	_check(UiLogicScript.star_row_ascii(0) == "---"
			and UiLogicScript.star_row_ascii(2) == "**-"
			and UiLogicScript.star_row_ascii(9) == "***",
			"perf: ascii star row clamps 0..3")
	# Map node text must stay ASCII (emoji/symbol glyphs made
	# each of 500 buttons pay a font-fallback scan).
	var map_source: String = FileAccess.get_file_as_string(
			"res://scripts/screens/world_map_screen.gd")
	var node_fn: String = map_source.substr(
			map_source.find("func _make_level_node"))
	node_fn = node_fn.substr(0, node_fn.find("\nfunc ", 10))
	_check(not node_fn.contains("goal_icon")
			and not node_fn.contains("special_icon")
			and node_fn.contains("star_row_ascii"),
			"perf: map nodes use ascii text only")
	# Occupied-cells cache invalidates on every mutation.
	var grid: RefCounted = HexGridScript.new()
	grid.set_cell(Vector2i(1, 0), BubbleTypesScript.BubbleColor.RED)
	grid.set_cell(Vector2i(0, 0), BubbleTypesScript.BubbleColor.BLUE)
	_check(grid.occupied_cells() == [Vector2i(0, 0), Vector2i(1, 0)],
			"perf: occupied cache sorted")
	grid.clear_cell(Vector2i(0, 0))
	_check(grid.occupied_cells() == [Vector2i(1, 0)],
			"perf: occupied cache invalidates on clear_cell")
	grid.set_cell(Vector2i(2, 1), BubbleTypesScript.BubbleColor.GREEN)
	_check(grid.occupied_cells().size() == 2,
			"perf: occupied cache invalidates on set_cell")
	grid.clear()
	_check(grid.occupied_cells().is_empty(),
			"perf: occupied cache invalidates on clear")
	# Version strings agree (project vs in-app label).
	var project_text: String = FileAccess.get_file_as_string(
			"res://project.godot")
	_check(project_text.contains(
			'config/version="%s"' % ProgressStoreScript.APP_VERSION),
			"bug: app version matches project version")
	# Trajectory contact window still finds edge contacts:
	# shot straight at a lone bubble two rows down-left area.
	var loader: RefCounted = LevelLoaderScript.new()
	var level: RefCounted = loader.load_level_by_id(475)
	var session: RefCounted = GameSessionScript.new()
	session.start(level, Vector2(12.0, 236.0))
	var hits: int = 0
	for i in range(37):
		var angle: float = -1.2 + 2.4 * float(i) / 36.0
		var result: Dictionary = TrajectoryScript.simulate(
				session.grid, LAUNCHER, angle,
				TrajectoryScript.GUIDE_MAX_BOUNCES,
				session.specials)
		if result["hit_type"] in ["bubble", "ceiling"]:
			hits += 1
		if result["hit_type"] == "bubble":
			_check(result["snap_cell"] != Vector2i(-1, -1),
					"perf: contact still snaps (angle %d)" % i)
	_check(hits >= 30, "perf: aim sim contacts intact on L475")


func _test_update_logic_and_release_prep() -> void:
	_check(UpdateLogicScript.parse_version("v1.0.0") == [1, 0, 0],
			"update: parse v1.0.0")
	_check(UpdateLogicScript.parse_version("1.2") == [1, 2, 0],
			"update: parse short version")
	_check(UpdateLogicScript.parse_version("junk").is_empty(),
			"update: junk version rejected")
	_check(UpdateLogicScript.is_newer("v1.0.1", "1.0.0"),
			"update: patch newer")
	_check(UpdateLogicScript.is_newer("v1.1.0", "1.0.9"),
			"update: minor newer")
	_check(not UpdateLogicScript.is_newer("v1.0.0", "1.0.0"),
			"update: same not newer")
	_check(not UpdateLogicScript.is_newer("v0.9.9", "1.0.0"),
			"update: older not newer")
	var release: Dictionary = {"tag_name": "v1.1.0", "body": "notes",
			"assets": [
				{"name": "notes.txt", "browser_download_url":
					"https://github.com/arybishal/Bubble-Sky/releases/download/v1.1.0/notes.txt", "size": 3},
				{"name": "other.apk", "browser_download_url":
					"https://evil.example.com/other.apk", "size": 3},
				{"name": "Bubble-Sky_V1.1.0.apk", "browser_download_url":
					"https://github.com/arybishal/Bubble-Sky/releases/download/v1.1.0/Bubble-Sky_V1.1.0.apk",
					"size": 12345}]}
	var info: Dictionary = UpdateLogicScript.evaluate_release(
			release, "1.0.0")
	_check(bool(info["update_available"]), "update: release offered")
	_check(String(info["apk_name"]) == "Bubble-Sky_V1.1.0.apk",
			"update: Bubble-Sky apk asset picked")
	_check(not bool(UpdateLogicScript.evaluate_release(
			release, "1.1.0")["update_available"]),
			"update: current version not offered")
	_check(UpdateLogicScript.should_auto_check(0.0, 1000.0),
			"update: first auto-check allowed")
	_check(not UpdateLogicScript.should_auto_check(1000.0, 2000.0),
			"update: auto-check throttled")
	_check(UpdateLogicScript.should_auto_check(1000.0,
			1000.0 + 6.0 * 3600.0), "update: auto-check after 6h")
	# Release prep: presets, package, store assets.
	var presets: String = FileAccess.get_file_as_string(
			"res://export_presets.cfg")
	_check(presets.contains(
			'package/unique_name="com.bishalaryal.bubblesky"'),
			"release: final package in presets")
	_check(presets.contains('gradle_build/target_sdk="36"'),
			"release: target SDK 36")
	_check(presets.contains("architectures/arm64-v8a=true"),
			"release: arm64 enabled")
	_check(presets.contains("permissions/internet=true")
			and presets.contains(
					"permissions/request_install_packages=true"),
			"release: updater permissions declared")
	_check(presets.contains('version/name="1.0.9"')
			and presets.contains("version/code=10")
			and not presets.contains('version/name="1.0.6"'),
			"release: version 1.0.9 code 10 everywhere")
	_check(FileAccess.get_file_as_string("res://project.godot").contains("window/handheld/orientation=1"),
			"release: portrait lock preset")
	_check(not presets.contains("yourname"),
			"release: no placeholder package")
	for path in ["res://icon.png", "res://assets/store/icon_512.png",
			"res://assets/store/feature_graphic_1024x500.png",
			"res://assets/store/adaptive_foreground_432.png",
			"res://assets/store/adaptive_background_432.png",
			"res://docs/STORE_LISTING.md",
			"res://docs/RELEASE_5.4.md"]:
		_check(FileAccess.file_exists(path),
				"release: asset exists " + path)
	var icon := Image.load_from_file("res://icon.png")
	_check(icon != null and icon.get_size() == Vector2i(512, 512),
			"release: icon 512x512")
	var feature := Image.load_from_file(
			"res://assets/store/feature_graphic_1024x500.png")
	_check(feature != null
			and feature.get_size() == Vector2i(1024, 500),
			"release: feature graphic 1024x500")
	var shots: int = 0
	for shot_name in ["home", "game", "pop", "map", "boss",
			"specials", "level475", "win"]:
		var shot := Image.load_from_file(
				"res://assets/store/screenshots/%s.png" % shot_name)
		if shot != null and shot.get_size() == Vector2i(1080, 1920):
			shots += 1
	_check(shots == 8, "release: 8 store screenshots 1080x1920")
	# v1.0.3 home: 37-error fix on the Design-1 3D home.
	for path in ["res://assets/art/home/home_bg.png",
			"res://assets/art/home/title.png",
			"res://assets/art/home/btn_play.png",
			"res://assets/art/home/btn_card_pink.png",
			"res://assets/art/home/icon_rainbow.png",
			"res://assets/art/home/bunting.png"]:
		_check(FileAccess.file_exists(path),
				"home3d: asset exists " + path)
	var home_source: String = FileAccess.get_file_as_string(
			"res://scripts/screens/home_screen.gd")
	_check(home_source.contains("_build_sky_island_title")
			and home_source.contains("_build_level_pill")
			and home_source.contains("_build_dock")
			and home_source.contains("_build_floating_bubbles")
			and home_source.contains("_pulse_glow")
			and home_source.contains("_stagger_pop_in"),
			"home sky island: title/level pill/dock/motion")
	_check(not home_source.contains("_build_booster_card")
			and not home_source.contains("_build_bubble_row")
			and not home_source.contains("_build_title_plate"),
			"home v1.0.7: no booster bar/symbol row/plate")
	_check(home_source.contains("Color(0.03, 0.14, 0.38, 1.0)")
			and home_source.contains("func _bold")
			and home_source.contains('"· %d/%d"')
			and not home_source.contains("levels cleared"),
			"home meta pill: solid navy, bold, short progress")
	_check(not home_source.contains("Continue at Level")
			and not home_source.contains(
					"progress saved on this device")
			and home_source.contains('"PLAY"')
			and home_source.contains("_level_number_labels")
			and home_source.contains('"FULL"')
			and home_source.contains('"Coins"')
			and home_source.contains('"Lives"'),
			"home v1.0.3: no duplicate Continue/footer, labels")
	for path in ["res://assets/art/home/icon_bomb.png",
			"res://assets/art/home/icon_shots.png",
			"res://assets/art/home/icon_star_grey.png",
			"res://tools/generate_home_v103.py"]:
		_check(FileAccess.file_exists(path),
				"home v1.0.3: asset exists " + path)
	var bg := Image.load_from_file(
			"res://assets/art/home/home_bg.png")
	_check(bg != null and bg.get_size() == Vector2i(1080, 2400),
			"home v1.0.3: tall bg never cropped")
	for path in ["res://assets/art/home/sky_island_bg.png",
			"res://assets/art/home/title_sky_island.png",
			"res://assets/art/home/icon_map.png",
			"res://assets/art/home/icon_cart_blue.png",
			"res://assets/art/home/icon_gear_grey.png",
			"res://assets/art/home/icon_help_purple.png"]:
		_check(FileAccess.file_exists(path),
				"home sky island: asset exists " + path)
	var board_src2: String = FileAccess.get_file_as_string(
			"res://scripts/game/game_board.gd")
	_check(board_src2.contains("_build_booster_bar")
			and board_src2.contains("_on_booster_pressed"),
			"v1.0.7: boosters selectable in-level")
	_check(home_source.contains("word_play_3d.png")
			and home_source.contains("_logo_text(\"LEVEL\"")
			and home_source.contains("level_swoosh.png")
			and not home_source.contains("word_level_3d")
			and not home_source.contains("word_digit_")
			and home_source.contains("StyleBoxEmpty")
			and not home_source.contains("btn_play_logo")
			and not home_source.contains("pill_level"),
			"home: bare 3D PLAY word, LEVEL dynamic text")
	for path in ["res://assets/art/home/word_play_3d.png",
			"res://assets/art/home/level_swoosh.png",
			"res://tools/generate_play_word_3d.py"]:
		_check(FileAccess.file_exists(path),
				"home play word 3d: asset exists " + path)
	_check(not home_source.contains("🪙"),
			"home3d: no tofu coin glyph on home/popups")
	var kit_source: String = FileAccess.get_file_as_string(
			"res://scripts/ui/ui_kit.gd")
	_check(kit_source.contains("make_3d_button")
			and kit_source.contains("make_quiet_button")
			and kit_source.contains("TRANS_BACK"),
			"home v1.0.3: 3d + quiet buttons, bounce popups")

func _test_v105_fixes() -> void:
	# v1.0.5 owner orders: no bubble-hit vibration, SFX pack v2
	# at natural pitch, simple splash (one logo + loading bar).
	var audio_src: String = FileAccess.get_file_as_string(
			"res://scripts/autoload/audio_manager.gd")
	_check(audio_src.contains('vibrate("land"')
			and audio_src.contains('vibrate("pop"')
			and audio_src.contains('vibrate("drop"')
			and audio_src.contains('vibrate("win"'),
			"v1.0.5: land/pop/drop/win vibrate calls present")
	_check(not audio_src.contains("pop_pitch")
			and not audio_src.contains("1.35")
			and not audio_src.contains("1.5, -14")
			and not audio_src.contains("aim_pitch"),
			"v1.0.5: SFX natural pitch, no disguising processing")
	for sfx_name in ["aim_stretch", "click", "drop_chime",
			"fanfare", "game_lose", "game_win", "land", "pop",
			"pop_2", "pop_3", "shoot"]:
		_check(FileAccess.file_exists(
				"res://assets/audio/sfx/%s.ogg" % sfx_name),
				"v1.0.5: v2 sfx present " + sfx_name)
	# Exact trajectory: guide == shot across angles/boards,
	# gap passage, wall bounce, edge contact at exact distance.
	var board: RefCounted = HexGridScript.new()
	for col in range(11):
		if col != 5 and col != 6:
			board.set_cell(Vector2i(col, 2),
					BubbleTypesScript.BubbleColor.RED)
			board.set_cell(Vector2i(col, 0),
					BubbleTypesScript.BubbleColor.BLUE)
	board.set_cell(Vector2i(5, 0), BubbleTypesScript.BubbleColor.BLUE)
	board.set_cell(Vector2i(6, 0), BubbleTypesScript.BubbleColor.BLUE)
	# Aim through the centre of the two-cell gap in row 2.
	var gap_angle: float = atan2(48.0, 1700.0 - 214.0)
	var gap: Dictionary = TrajectoryScript.simulate(
			board, LAUNCHER, gap_angle)
	_check(gap["hit_cell"].y == 0 and gap["snap_cell"].y == 1,
			"v1.0.5: shot threads the row-2 gap, hits row 0")
	var sweep_ok: bool = true
	var exact_ok: bool = true
	for degrees in range(-75, 76, 3):
		var shot: Dictionary = TrajectoryScript.simulate(
				board, LAUNCHER, deg_to_rad(float(degrees)))
		var guide2: Dictionary = TrajectoryScript.simulate(
				board, LAUNCHER, deg_to_rad(float(degrees)),
				TrajectoryScript.GUIDE_MAX_BOUNCES)
		if guide2["points"] != shot["points"] \
				or guide2["snap_cell"] != shot["snap_cell"]:
			sweep_ok = false
		if shot["hit_type"] == TrajectoryScript.HIT_BUBBLE:
			var dist: float = shot["end_position"].distance_to(
					board.cell_center(shot["hit_cell"]))
			if absf(dist - board.diameter) > 0.5:
				exact_ok = false
	_check(sweep_ok,
			"v1.0.5: guide prediction == shot, -75..75 sweep")
	_check(exact_ok,
			"v1.0.5: contact at exact one diameter, no overshoot")
	var board_src: String = FileAccess.get_file_as_string(
			"res://scripts/game/game_board.gd")
	_check(not board_src.contains("_draw_bubble(ghost")
			and board_src.contains("_aim_target_angle"),
			"v1.0.5: no landing ghost, smoothed aim angle")
	var splash_src: String = FileAccess.get_file_as_string(
			"res://scripts/screens/splash_screen.gd")
	_check(not splash_src.contains("_sparkles")
			and not splash_src.contains("bubble_specs")
			and not splash_src.contains("TRANS_BOUNCE")
			and splash_src.contains("Loading..."),
			"v1.0.5: simple splash, one logo + loading bar")

func _test_v104_game_look() -> void:
	# v1.0.4: 84-item game-look fix (owner phone screenshots).
	var project_text: String = FileAccess.get_file_as_string(
			"res://project.godot")
	_check(project_text.contains('config/version="1.0.9"')
			and ProgressStoreScript.APP_VERSION == "1.0.9",
			"v1.0.9: version 1.0.9 in project + store")
	_check(project_text.contains(
			'run/main_scene="res://scenes/screens/splash.tscn"')
			and project_text.contains("boot_splash/image=")
			and project_text.contains("splash_logo.png"),
			"v1.0.4: splash main scene + custom boot splash")
	for path in ["res://assets/art/splash_logo.png",
			"res://scenes/screens/splash.tscn",
			"res://scripts/screens/splash_screen.gd",
			"res://tools/generate_splash.py"]:
		_check(FileAccess.file_exists(path),
				"v1.0.4: splash asset exists " + path)
	var splash_source: String = FileAccess.get_file_as_string(
			"res://scripts/screens/splash_screen.gd")
	_check(splash_source.contains("load_threaded")
			and splash_source.contains("reduced_motion"),
			"v1.0.4: splash real loading + reduced motion")
	var kit: String = FileAccess.get_file_as_string(
			"res://scripts/ui/ui_kit.gd")
	_check(kit.contains("chunky_style")
			and kit.contains("make_title_row")
			and kit.contains("make_switch_row")
			and kit.contains("SCROLL_MODE_SHOW_NEVER")
			and kit.contains("bunting.visible = false"),
			"v1.0.4: chunky buttons, title rows, switches, "
			+ "no scrollbar/bunting")
	var game: String = FileAccess.get_file_as_string(
			"res://scripts/game/game_board.gd")
	_check(game.contains("DANGER") and game.contains("NEXT")
			and not game.contains("backgrounds/sky_festival.png"),
			"v1.0.4: gameplay danger/next, no bunting bg")
	# R3: pause is the reference side icon strip, not a card.
	_check(game.contains("_build_pause_strip")
			and game.contains("_strip_grabber")
			and not game.contains("\"Paused\""),
			"R3: pause side icon strip, no Paused card")
	# Pause strip only: Google Material Symbols glyphs.
	var material_ok: bool = true
	for icon_name in ["menu", "restart_alt", "settings",
			"music_note", "help", "exit_to_app"]:
		material_ok = material_ok and FileAccess.file_exists(
				"res://assets/art/ui/material/%s.svg" % icon_name) \
				and game.contains("material/%s.svg" % icon_name)
	_check(material_ok and not game.contains("_stamp_disc"),
			"pause strip: Material Symbols icons, no procedural glyphs")
	# Icon-only centred buttons: no empty label / separation
	# pushing the glyph off-centre (measured 8.5px left).
	_check(kit.contains("0 if text.is_empty() else 16")
			and kit.contains("0.0 if text.is_empty() else -10.0"),
			"pause strip: Material icons exactly centred")
	var home: String = FileAccess.get_file_as_string(
			"res://scripts/screens/home_screen.gd")
	_check(not home.contains("Your Boosters")
			and home.contains("TEST MODE"),
			"v1.0.7: no home boosters, shop test badge kept")
	var map_source: String = FileAccess.get_file_as_string(
			"res://scripts/screens/world_map_screen.gd")
	_check(not map_source.contains("backgrounds/sky_festival.png")
			and map_source.contains("PLAY"),
			"v1.0.4: map no bunting bg, current marker")
	var splash_src2: String = FileAccess.get_file_as_string(
			"res://scripts/screens/splash_screen.gd")
	_check(splash_src2.contains(
			"scenes/screens/world_map.tscn")
			and not splash_src2.contains("home.tscn")
			and map_source.contains("map/map_bg.png")
			and map_source.contains("_wallet_pill")
			and map_source.contains("_open_prelevel")
			and map_source.contains("_build_top_bar")
			and FileAccess.file_exists(
					"res://assets/art/map/map_bg.png"),
			"direct map: app opens to winding path map")
	# Map text readable + Material icons (owner 2026-12-30):
	# no thin banner subtitle, white Scroll pill black bold
	# text/arrow, Boss/PLAY/stars at Fredoka sizes.
	var map_material_ok: bool = true
	for icon_name in ["shopping_cart", "add", "star", "lock",
			"play_arrow", "favorite", "keyboard_arrow_down",
			"settings", "help"]:
		map_material_ok = map_material_ok \
				and FileAccess.file_exists(
				"res://assets/art/ui/material/%s.svg"
						% icon_name) \
				and map_source.contains(
						"material/%s.svg" % icon_name)
	_check(map_material_ok
			and not map_source.contains("_LockIcon")
			and not map_source.contains("_Chevron")
			and not map_source.contains("mechanic_label(world)")
			and map_source.contains(
					'make_label("Scroll", 48')
			and map_source.contains("style.bg_color = Color.WHITE")
			and map_source.contains('make_label("PLAY", 46')
			and map_source.contains("make_label(text, 44, colour)"),
			"direct map: bold text, white Scroll pill, "
				+ "Material icons")
	_check(map_source.contains("POPULATE_PER_FRAME: int = 8")
			and map_source.contains("_scroll.follow_focus = false")
			and map_source.contains("_position_at_play_target()")
			and not map_source.contains("ensure_control_visible"),
			"direct map: no scroll snap/hitch (one-shot "
				+ "position, chunked populate, no follow-focus)")


func _test_v109() -> void:
	# Map drag-scroll simulation: touch press + drag events
	# drive scroll_vertical; a sub-threshold touch is a tap.
	var map_script: GDScript = load(
			"res://scripts/screens/world_map_screen.gd")
	var map: Control = map_script.new()
	var scroll := ScrollContainer.new()
	scroll.position = Vector2.ZERO
	scroll.size = Vector2(1080.0, 1800.0)
	var content := Control.new()
	content.custom_minimum_size = Vector2(1080.0, 20000.0)
	scroll.add_child(content)
	map.set("_scroll", scroll)
	var bar: VScrollBar = scroll.get_v_scroll_bar()
	bar.max_value = 20000.0
	bar.page = 1800.0
	var press := InputEventScreenTouch.new()
	press.pressed = true
	press.position = Vector2(540.0, 1000.0)
	map.call("_input", press)
	var small := InputEventScreenDrag.new()
	small.position = Vector2(540.0, 990.0)
	map.call("_input", small)
	_check(scroll.scroll_vertical == 0,
			"v1.0.9: sub-threshold touch does not scroll (tap)")
	var drag := InputEventScreenDrag.new()
	drag.position = Vector2(540.0, 700.0)
	map.call("_input", drag)
	_check(scroll.scroll_vertical >= 250,
			"v1.0.9: drag scrolls map (scroll_vertical moves)")
	var release := InputEventScreenTouch.new()
	release.pressed = false
	release.position = Vector2(540.0, 700.0)
	map.call("_input", release)
	_check(int(map.get("_suppress_open_until")) > 0,
			"v1.0.9: drag release suppresses node tap-open")
	map.free()
	scroll.free()
	# Settings persistence: aiming mode + colour blind.
	ProgressStoreScript.set_string_setting("aiming_mode", "dotted")
	ProgressStoreScript.set_setting("color_blind", true)
	_check(ProgressStoreScript.get_string_setting(
			"aiming_mode", "crosshair") == "dotted"
			and ProgressStoreScript.get_setting("color_blind"),
			"v1.0.9: aiming mode + colour blind persist")
	ProgressStoreScript.set_string_setting(
			"aiming_mode", "crosshair")
	ProgressStoreScript.set_setting("color_blind", false)
	var map_source: String = FileAccess.get_file_as_string(
			"res://scripts/screens/world_map_screen.gd")
	_check(map_source.contains("InputEventScreenDrag")
			and map_source.contains("DRAG_THRESHOLD")
			and map_source.contains("_scroll_page_down")
			and map_source.contains("Start with a booster?")
			and map_source.contains("material/close.svg"),
			"v1.0.9: drag scroll + prelevel redesign")
	var game: String = FileAccess.get_file_as_string(
			"res://scripts/game/game_board.gd")
	_check(game.contains("CHOOSE AIMING:")
			and game.contains("COLOR BLIND:")
			and game.contains("QUIT GAME?")
			and game.contains("_show_quit")
			and game.contains("_draw_color_symbol")
			and game.contains("BAR_BOOSTERS")
			and game.contains("_banner_h"),
			"v1.0.9: settings/quit/colourblind/booster tiles/banner")
	# Difficulty plan (LEVEL-DIFFICULTY-PLAN.md) is the
	# generator's live parameters, not just a document.
	var plan_ok: bool = true
	for level_id in range(1, 501):
		var params: Dictionary = \
				LevelGeneratorScript.params_for_level(level_id)
		var pos: int = (level_id - 1) % 10 + 1
		var want: String = "easy" if pos == 1 else (
				"boss" if pos == 10 else (
				"hard" if pos == 5 or pos == 9 else "medium"))
		plan_ok = plan_ok and params["difficulty"] == want \
				and int(params["colour_count"]) >= 3 \
				and int(params["colour_count"]) <= 6
		if level_id % 10 == 0:
			plan_ok = plan_ok and params["goal"] == "boss"
		if int(params["world"]) < 5:
			plan_ok = plan_ok \
					and int(params["ceiling_drop_every"]) == 0
	_check(plan_ok,
			"v1.0.9: difficulty wave/boss/colours/ceiling plan")
