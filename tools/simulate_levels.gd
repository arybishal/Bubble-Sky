extends SceneTree
## Dev tool: greedy-bot winnability check for the level files on
## disk. Thin wrapper over BotPlayer (task 4.2) — bounded shots,
## evaluations and time per level, booster-free, deterministic.
## For ranges/generated levels and md/json/csv reports use
## tools/bot_report.gd instead.
## Run: godot --headless --path . --script res://tools/simulate_levels.gd
## Exits nonzero if any level is not won within its shot limit.

const LevelLoaderScript := preload("res://scripts/core/level_loader.gd")
const BotPlayerScript := preload("res://scripts/core/bot_player.gd")


func _init() -> void:
	var loader: RefCounted = LevelLoaderScript.new()
	var failures: int = 0
	for level_id in loader.existing_level_ids():
		var level: RefCounted = loader.load_level_by_id(level_id)
		if level == null:
			print("level %d LOAD FAILED: %s"
					% [level_id, "; ".join(loader.last_errors)])
			failures += 1
			continue
		var bot: Dictionary = BotPlayerScript.play(level)
		if not bool(bot["won"]):
			failures += 1
		print("level %d (%s): %s in %d/%d shots, score %d, "
				% [level_id, level.goal,
						"WON" if bool(bot["won"])
								else "LOST (%s)" % bot["lose_reason"],
						bot["shots_used"], level.shots, bot["score"]]
				+ "stars %d, goal %d/%d, bubbles left %d"
				% [bot["stars"], bot["goal_done"], bot["goal_total"],
						bot["bubbles_left"]])
	quit(1 if failures > 0 else 0)
