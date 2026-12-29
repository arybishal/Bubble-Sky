extends SceneTree
## Dev tool (task 5.3): measure scene build + frame times.
##   xvfb-run godot --path . --script res://tools/perf_probe.gd
## Prints PERF lines. VM numbers only — not a phone claim.
## Stages progress with ProgressStore.reset() (no real save).

const ProgressStoreScript := preload(
		"res://scripts/game/progress_store.gd")
const ConsentLogicScript := preload(
		"res://scripts/core/consent_logic.gd")
const LevelLoaderScript := preload(
		"res://scripts/core/level_loader.gd")
const TrajectoryScript := preload(
		"res://scripts/core/trajectory.gd")
const GameSessionScript := preload(
		"res://scripts/core/game_session.gd")

var _phase: int = 0
var _node: Node
var _frames: int = 0
var _frame_ms: Array[float] = []
var _last_usec: int = 0
var _build_start: int = 0


func _init() -> void:
	ProgressStoreScript.reset()
	ProgressStoreScript.set_consent(
			ConsentLogicScript.decline_all(1000.0))
	for level_id in range(1, 475):
		ProgressStoreScript.record_win(level_id, 1 + level_id % 3)
	_measure_level_loads()
	_measure_aim()
	_next_phase()


func _measure_level_loads() -> void:
	var loader: RefCounted = LevelLoaderScript.new()
	var ids: Array[int] = loader.existing_level_ids()
	var start: int = Time.get_ticks_usec()
	for level_id in ids:
		loader.load_level_by_id(level_id)
	var total_ms: float = (Time.get_ticks_usec() - start) / 1000.0
	print("PERF level_load_all count=%d total_ms=%.1f avg_ms=%.3f"
			% [ids.size(), total_ms, total_ms / maxi(1, ids.size())])
	start = Time.get_ticks_usec()
	loader.load_level_by_id(475)
	print("PERF level_load_475_ms=%.3f"
			% ((Time.get_ticks_usec() - start) / 1000.0))


func _measure_aim() -> void:
	var loader: RefCounted = LevelLoaderScript.new()
	var level: RefCounted = loader.load_level_by_id(475)
	var session: RefCounted = GameSessionScript.new()
	session.start(level, Vector2(12, 236))
	var start: int = Time.get_ticks_usec()
	var reps: int = 1000
	for i in range(reps):
		var angle: float = -1.2 + 2.4 * float(i % 97) / 96.0
		TrajectoryScript.simulate(session.grid,
				Vector2(540, 1700), angle,
				TrajectoryScript.GUIDE_MAX_BOUNCES,
				session.specials)
	var total_ms: float = (Time.get_ticks_usec() - start) / 1000.0
	print("PERF aim_simulate reps=%d total_ms=%.1f avg_us=%.1f"
			% [reps, total_ms, total_ms * 1000.0 / reps])


func _next_phase() -> void:
	if _node != null:
		root.remove_child(_node)
		_node.queue_free()
		_node = null
	_phase += 1
	_frames = 0
	_frame_ms.clear()
	_last_usec = 0
	var scene_path: String = ""
	match _phase:
		1:
			scene_path = "res://scenes/screens/home.tscn"
			print("PERF phase=home")
		2:
			scene_path = "res://scenes/screens/world_map.tscn"
			print("PERF phase=map500")
		3:
			ProgressStoreScript.selected_level = 475
			scene_path = "res://scenes/game/game.tscn"
			print("PERF phase=game475")
		_:
			print("PERF done")
			quit(0)
			return
	_build_start = Time.get_ticks_usec()
	var scene: PackedScene = load(scene_path)
	_node = scene.instantiate()
	root.add_child(_node)
	print("PERF build_sync_ms=%.2f" % [
			(Time.get_ticks_usec() - _build_start) / 1000.0])


func _count_nodes(node: Node) -> int:
	var count: int = 1
	for child in node.get_children():
		count += _count_nodes(child)
	return count


func _process(_delta: float) -> bool:
	var now: int = Time.get_ticks_usec()
	if _last_usec > 0 and _frames > 5:
		_frame_ms.append((now - _last_usec) / 1000.0)
	_last_usec = now
	_frames += 1
	if _frames == 2:
		print("PERF build_first_frames_ms=%.2f nodes=%d" % [
				(Time.get_ticks_usec() - _build_start) / 1000.0,
				_count_nodes(_node)])
	if _frames >= 35:
		_frame_ms.sort()
		var n: int = _frame_ms.size()
		if n > 0:
			var sum: float = 0.0
			for ms in _frame_ms:
				sum += ms
			print("PERF frame_ms avg=%.2f p50=%.2f p95=%.2f max=%.2f"
					% [sum / n, _frame_ms[n / 2],
					_frame_ms[int(n * 0.95)], _frame_ms[n - 1]])
		_next_phase()
	return false
