extends SceneTree
## Bot report CLI (task 4.2): plays levels booster-free with
## BotPlayer, deep-validates them, and writes
## reports/bot_report_<label>.md/.json/.csv.
##
##   godot --headless --path . --script res://tools/bot_report.gd \
##       -- --from=1 --to=10
##   ... -- --ids=1-30,60,110,160 --label=sample
##   ... -- --from=11 --to=30 --source=generated
##
## --source=auto (default) uses the level file when it exists,
## otherwise the seeded generator; =files / =generated force one.
## Caps: --max-time-ms per level (default 10000),
## --max-total-evals per level (default 8000). Exit code nonzero
## when any level is lost, capped/timed out, or has validator
## errors. Run under `timeout` for an outer guard on big ranges.

const BotPlayerScript := preload("res://scripts/core/bot_player.gd")
const BotReportScript := preload("res://scripts/core/bot_report.gd")
const LevelLoaderScript := preload("res://scripts/core/level_loader.gd")
const LevelGeneratorScript := preload(
		"res://scripts/core/level_generator.gd")
const LevelValidatorScript := preload(
		"res://scripts/core/level_validator.gd")

const MAX_LEVELS_PER_RUN: int = 500


func _init() -> void:
	var options: Dictionary = _parse_args(OS.get_cmdline_user_args())
	if options.has("error"):
		printerr("bot_report: ", options["error"])
		quit(2)
		return
	quit(_run(options))


func _parse_args(args: PackedStringArray) -> Dictionary:
	var options: Dictionary = {
		"from": 1, "to": 10, "ids": "", "source": "auto",
		"out": "res://reports", "label": "",
		"max_time_ms": BotPlayerScript.DEFAULT_MAX_TIME_MS,
		"max_total_evals": BotPlayerScript.DEFAULT_MAX_TOTAL_EVALS,
	}
	for arg in args:
		if arg.begins_with("--from="):
			options["from"] = int(arg.trim_prefix("--from="))
		elif arg.begins_with("--to="):
			options["to"] = int(arg.trim_prefix("--to="))
		elif arg.begins_with("--ids="):
			options["ids"] = arg.trim_prefix("--ids=")
		elif arg.begins_with("--source="):
			options["source"] = arg.trim_prefix("--source=")
		elif arg.begins_with("--out="):
			options["out"] = arg.trim_prefix("--out=")
		elif arg.begins_with("--label="):
			options["label"] = arg.trim_prefix("--label=")
		elif arg.begins_with("--max-time-ms="):
			options["max_time_ms"] = int(
					arg.trim_prefix("--max-time-ms="))
		elif arg.begins_with("--max-total-evals="):
			options["max_total_evals"] = int(
					arg.trim_prefix("--max-total-evals="))
		else:
			return {"error": "unknown argument: %s" % arg}
	if String(options["source"]) not in ["auto", "files", "generated"]:
		return {"error": "--source must be auto, files or generated"}
	var ids: Array[int] = _level_ids(options)
	if ids.is_empty() or ids.size() > MAX_LEVELS_PER_RUN:
		return {"error": "need 1..%d level ids within 1..500"
				% MAX_LEVELS_PER_RUN}
	options["level_ids"] = ids
	if String(options["label"]) == "":
		options["label"] = "%d-%d" % [ids[0], ids[ids.size() - 1]] \
				if String(options["ids"]) == "" else "custom"
	return options


## "--ids=1-30,60,110" or the --from/--to range. Sorted, deduped,
## clamped to the campaign; invalid pieces are dropped.
static func _level_ids(options: Dictionary) -> Array[int]:
	var ids: Array[int] = []
	var spec: String = String(options.get("ids", ""))
	if spec == "":
		for level_id in range(int(options["from"]),
				int(options["to"]) + 1):
			if level_id >= 1 and level_id <= 500:
				ids.append(level_id)
		return ids
	for piece in spec.split(",", false):
		var part: String = piece.strip_edges()
		if part.contains("-"):
			var bounds: PackedStringArray = part.split("-")
			if bounds.size() != 2:
				continue
			for level_id in range(int(bounds[0]), int(bounds[1]) + 1):
				if level_id >= 1 and level_id <= 500 \
						and not ids.has(level_id):
					ids.append(level_id)
		else:
			var level_id: int = int(part)
			if level_id >= 1 and level_id <= 500 \
					and not ids.has(level_id):
				ids.append(level_id)
	ids.sort()
	return ids


func _run(options: Dictionary) -> int:
	var loader: RefCounted = LevelLoaderScript.new()
	var entries: Array = []
	var failures: int = 0
	for level_id in options["level_ids"]:
		var loaded: Dictionary = _load_level(loader, level_id,
				String(options["source"]))
		if loaded["level"] == null:
			printerr("bot_report: level %d load failed: %s"
					% [level_id, loaded["error"]])
			failures += 1
			continue
		var level: RefCounted = loaded["level"]
		var validation: Dictionary = \
				LevelValidatorScript.validate_level(level)
		var bot: Dictionary = BotPlayerScript.play(level, {
			"max_time_ms": int(options["max_time_ms"]),
			"max_total_evals": int(options["max_total_evals"]),
		})
		var entry: Dictionary = BotReportScript.make_entry(
				level, String(loaded["source"]), validation, bot)
		entries.append(entry)
		print("level %3d W%d %-8s %-6s %-9s %s %d/%d shots "
				% [level_id, entry["world"], entry["goal"],
						entry["difficulty"], entry["source"],
						"WON" if bool(entry["won"])
								else "LOST (%s)" % entry["lose_reason"],
						entry["shots_used"], entry["shots_allowed"]]
				+ "score %d stars %d flag %s validator %d/%d %dms"
				% [entry["score"], entry["stars"], entry["flag"],
						entry["validator_errors"].size(),
						entry["validator_warnings"].size(),
						entry["elapsed_ms"]])
		if not bool(entry["won"]) or not bool(entry["validator_ok"]):
			failures += 1
	var label: String = String(options["label"])
	var title: String = "Bot report %s" % label
	var out_dir: String = String(options["out"])
	var base: String = out_dir.path_join("bot_report_" + label)
	var wrote: bool = _write(base + ".md",
			BotReportScript.to_markdown(title, entries)) \
			and _write(base + ".json",
					BotReportScript.to_json(title, entries)) \
			and _write(base + ".csv", BotReportScript.to_csv(entries))
	if not wrote:
		printerr("bot_report: could not write reports to ", out_dir)
		return 2
	var summary: Dictionary = BotReportScript.summarize(entries)
	print("bot_report: %d level(s), won %d, lost %d, flags %s, "
			% [summary["levels"], summary["won"], summary["lost"],
					str(summary["flags"])]
			+ "validator %d errors / %d warnings -> %s.md/.json/.csv"
			% [summary["validator_errors"],
					summary["validator_warnings"], base])
	return 1 if failures > 0 else 0


func _load_level(loader: RefCounted, level_id: int,
		source: String) -> Dictionary:
	var file_exists: bool = FileAccess.file_exists(
			loader.level_path(level_id))
	if source == "files" or (source == "auto" and file_exists):
		var level: RefCounted = loader.load_level_by_id(level_id)
		if level == null:
			return {"level": null, "source": "file",
					"error": "; ".join(loader.last_errors)}
		return {"level": level, "source": "file", "error": ""}
	var generated: RefCounted = loader.parse_level(
			LevelGeneratorScript.generate(level_id))
	if generated == null:
		return {"level": null, "source": "generated",
				"error": "; ".join(loader.last_errors)}
	return {"level": generated, "source": "generated", "error": ""}


func _write(path: String, text: String) -> bool:
	var dir_path: String = path.get_base_dir()
	if DirAccess.make_dir_recursive_absolute(
			ProjectSettings.globalize_path(dir_path)) != OK \
			and not DirAccess.dir_exists_absolute(
					ProjectSettings.globalize_path(dir_path)):
		return false
	var file: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		return false
	file.store_string(text)
	file.close()
	return true
