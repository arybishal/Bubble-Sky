extends SceneTree
## Level generator / validator CLI (task 4.1).
##
## Generate (dry-run by default, writes nothing):
##   godot --headless --path . --script res://tools/generate_levels.gd \
##       -- --from=11 --to=20
## Write files (refuses to overwrite without --force, and never
## touches showcase levels 1-10):
##   ... -- --from=11 --to=100 --out=res://data/levels --write
## Deep-validate existing level files:
##   ... -- --validate=1-10
##
## Every generated level is deep-validated (LevelValidator) and
## checked for duplicate boards against the batch and any level
## files already in the output folder. Exit code is nonzero when
## any level has validation errors or duplicates a board.

const LevelGeneratorScript := preload(
		"res://scripts/core/level_generator.gd")
const LevelValidatorScript := preload(
		"res://scripts/core/level_validator.gd")
const LevelLoaderScript := preload("res://scripts/core/level_loader.gd")


func _init() -> void:
	var options: Dictionary = _parse_args(OS.get_cmdline_user_args())
	if options.has("error"):
		printerr("generate_levels: ", options["error"])
		quit(2)
		return
	if options.has("validate"):
		quit(_validate_range(options["validate"]))
		return
	quit(_generate_range(options))


func _parse_args(args: PackedStringArray) -> Dictionary:
	var options: Dictionary = {
		"from": 11, "to": 20, "out": "res://data/levels",
		"write": false, "force": false,
	}
	for arg in args:
		if arg.begins_with("--from="):
			options["from"] = int(arg.trim_prefix("--from="))
		elif arg.begins_with("--to="):
			options["to"] = int(arg.trim_prefix("--to="))
		elif arg.begins_with("--out="):
			options["out"] = arg.trim_prefix("--out=")
		elif arg == "--write":
			options["write"] = true
		elif arg == "--dry-run":
			options["write"] = false
		elif arg == "--force":
			options["force"] = true
		elif arg.begins_with("--validate="):
			options["validate"] = arg.trim_prefix("--validate=")
		else:
			return {"error": "unknown argument: %s" % arg}
	if int(options["from"]) < 1 or int(options["to"]) > 500 \
			or int(options["from"]) > int(options["to"]):
		return {"error": "range must be within 1..500, from <= to"}
	return options


func _generate_range(options: Dictionary) -> int:
	var from_id: int = int(options["from"])
	var to_id: int = int(options["to"])
	var out_dir: String = String(options["out"])
	var write: bool = bool(options["write"])
	var force: bool = bool(options["force"])
	if from_id <= LevelValidatorScript.SHOWCASE_MAX_LEVEL:
		printerr("generate_levels: refusing to generate showcase "
				+ "levels 1-%d (hand-made, tasks 3.1-3.2)"
				% LevelValidatorScript.SHOWCASE_MAX_LEVEL)
		return 2

	# Existing boards in the output folder, for duplicate checks.
	var known_hashes: Dictionary = _existing_hashes(out_dir)
	var failures: int = 0
	var warning_total: int = 0
	print("generate_levels: levels %d-%d -> %s (%s)"
			% [from_id, to_id, out_dir,
			"WRITE" if write else "dry-run"])
	for level_id in range(from_id, to_id + 1):
		var report: Dictionary = \
				LevelGeneratorScript.generate_with_report(level_id)
		var level: Dictionary = report["level"]
		var validation: Dictionary = report["validation"]
		var stats: Dictionary = validation["stats"]
		var hash_value: String = String(stats.get("hash", ""))
		var problems: Array[String] = []
		for message in validation["errors"]:
			problems.append(String(message))
		if known_hashes.has(hash_value) \
				and int(known_hashes[hash_value]) != level_id:
			problems.append("duplicate board of level %d"
					% int(known_hashes[hash_value]))
		known_hashes[hash_value] = level_id
		warning_total += validation["warnings"].size()
		print("level %3d W%d %-6s %-8s %-9s bubbles %2d colours %d "
				% [level_id, int(level["world"]),
				String(report["difficulty"]), String(level["goal"]),
				String(report["pattern"]), int(stats.get("bubbles", 0)),
				int(stats.get("colours", 0))]
				+ "shots %2d stars %s specials %d ceiling %d "
				% [int(level["shots"]), str(level["star_thresholds"]),
				int(stats.get("specials", 0)),
				int(level.get("ceiling_drop_every", 0))]
				+ "attempts %d warnings %d%s"
				% [int(report["attempts"]),
				validation["warnings"].size(),
				"" if problems.is_empty() else "  ERRORS: "
						+ "; ".join(problems)])
		if not problems.is_empty():
			failures += 1
			continue
		if write:
			var path: String = out_dir.path_join(
					"level_%03d.json" % level_id)
			if FileAccess.file_exists(path) and not force:
				printerr("generate_levels: %s exists, use --force "
						% path + "to overwrite")
				failures += 1
				continue
			if not _write_level(path, level):
				failures += 1
	print("generate_levels: %d level(s), %d failure(s), %d warning(s)%s"
			% [to_id - from_id + 1, failures, warning_total,
			"" if write else " (dry-run, nothing written)"])
	return 1 if failures > 0 else 0


func _validate_range(spec: String) -> int:
	var parts: PackedStringArray = spec.split("-")
	if parts.size() != 2:
		printerr("generate_levels: --validate needs FROM-TO, got %s"
				% spec)
		return 2
	var loader: RefCounted = LevelLoaderScript.new()
	var levels: Array = []
	var failures: int = 0
	for level_id in range(int(parts[0]), int(parts[1]) + 1):
		var level: RefCounted = loader.load_level_by_id(level_id)
		if level == null:
			print("level %3d LOAD FAILED: %s"
					% [level_id, "; ".join(loader.last_errors)])
			failures += 1
			continue
		levels.append(level)
		var validation: Dictionary = \
				LevelValidatorScript.validate_level(level)
		print("level %3d %-8s errors %d warnings %d%s"
				% [level_id, level.goal,
				validation["errors"].size(),
				validation["warnings"].size(),
				"" if validation["ok"] else "  ERRORS: "
						+ "; ".join(validation["errors"])])
		for message in validation["warnings"]:
			print("           warning: ", message)
		if not validation["ok"]:
			failures += 1
	var duplicates: Dictionary = \
			LevelValidatorScript.find_duplicates(levels)
	for hash_value in duplicates.keys():
		print("duplicate board: levels %s" % str(duplicates[hash_value]))
		failures += 1
	print("generate_levels: validated %d level(s), %d failure(s)"
			% [levels.size(), failures])
	return 1 if failures > 0 else 0


func _existing_hashes(out_dir: String) -> Dictionary:
	var hashes: Dictionary = {}
	var loader: RefCounted = LevelLoaderScript.new()
	var dir: DirAccess = DirAccess.open(out_dir)
	if dir == null:
		return hashes
	for file_name in dir.get_files():
		if not file_name.begins_with("level_") \
				or not file_name.ends_with(".json"):
			continue
		var level: RefCounted = loader.load_level(
				out_dir.path_join(file_name))
		if level != null:
			hashes[LevelValidatorScript.board_hash(level)] = level.id
	return hashes


func _write_level(path: String, level: Dictionary) -> bool:
	var dir_path: String = path.get_base_dir()
	if DirAccess.make_dir_recursive_absolute(
			ProjectSettings.globalize_path(dir_path)) != OK \
			and not DirAccess.dir_exists_absolute(
					ProjectSettings.globalize_path(dir_path)):
		printerr("generate_levels: cannot create folder %s" % dir_path)
		return false
	var file: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		printerr("generate_levels: cannot write %s" % path)
		return false
	file.store_string(JSON.stringify(level, "  ") + "\n")
	file.close()
	return true
