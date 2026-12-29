extends SceneTree
## Bot-tuning CLI (task 4.3): generate -> validate -> bot-play
## booster-free -> apply the 4.2 shot/star recommendation ->
## re-play the tuned level to verify. Candidates the bot fails,
## wins trivially, or only wins near the whole generous
## allowance are rejected and retried with another seed
## (bounded attempts; best winning fallback ships if every
## attempt is rejected, and the report says so).
##
##   godot --headless --path . --script res://tools/tune_levels.gd \
##       -- --from=11 --to=25 --write
##
## Dry-run by default. Never touches showcase levels 1-10.
## Writes reports/tuning_<label>.md/.json either way. Run big
## ranges in chunks under an outer `timeout`.

const BotPlayerScript := preload("res://scripts/core/bot_player.gd")
const BotReportScript := preload("res://scripts/core/bot_report.gd")
const LevelGeneratorScript := preload(
		"res://scripts/core/level_generator.gd")
const LevelLoaderScript := preload("res://scripts/core/level_loader.gd")
const LevelTuningScript := preload("res://scripts/core/level_tuning.gd")
const LevelValidatorScript := preload(
		"res://scripts/core/level_validator.gd")

const SEED_STEP: int = 104729
const MAX_TUNE_ITERATIONS: int = 3


func _init() -> void:
	var options: Dictionary = _parse_args(OS.get_cmdline_user_args())
	if options.has("error"):
		printerr("tune_levels: ", options["error"])
		quit(2)
		return
	quit(_run(options))


func _parse_args(args: PackedStringArray) -> Dictionary:
	var options: Dictionary = {
		"from": 11, "to": 20, "out": "res://data/levels",
		"write": false, "force": false, "max_attempts": 10,
		"label": "",
	}
	for arg in args:
		if arg.begins_with("--from="):
			options["from"] = int(arg.trim_prefix("--from="))
		elif arg.begins_with("--to="):
			options["to"] = int(arg.trim_prefix("--to="))
		elif arg.begins_with("--out="):
			options["out"] = arg.trim_prefix("--out=")
		elif arg.begins_with("--max-attempts="):
			options["max_attempts"] = clampi(int(
					arg.trim_prefix("--max-attempts=")), 1, 30)
		elif arg.begins_with("--label="):
			options["label"] = arg.trim_prefix("--label=")
		elif arg == "--write":
			options["write"] = true
		elif arg == "--dry-run":
			options["write"] = false
		elif arg == "--force":
			options["force"] = true
		else:
			return {"error": "unknown argument: %s" % arg}
	if int(options["from"]) <= LevelValidatorScript.SHOWCASE_MAX_LEVEL \
			or int(options["to"]) > 500 \
			or int(options["from"]) > int(options["to"]):
		return {"error": "range must be within 11..500, from <= to "
				+ "(showcase 1-10 is never tuned)"}
	if String(options["label"]) == "":
		options["label"] = "%d-%d" % [options["from"], options["to"]]
	return options


func _run(options: Dictionary) -> int:
	var from_id: int = int(options["from"])
	var to_id: int = int(options["to"])
	var out_dir: String = String(options["out"])
	var known_hashes: Dictionary = _existing_hashes(
			out_dir, from_id, to_id)
	var records: Array = []
	var failures: int = 0
	print("tune_levels: levels %d-%d -> %s (%s, max %d attempts)"
			% [from_id, to_id, out_dir,
					"WRITE" if bool(options["write"]) else "dry-run",
					int(options["max_attempts"])])
	for level_id in range(from_id, to_id + 1):
		var record: Dictionary = _tune_level(level_id, options,
				known_hashes)
		records.append(record)
		if not bool(record["ok"]):
			failures += 1
			printerr("level %3d FAILED: %s"
					% [level_id, record["error"]])
			continue
		known_hashes[String(record["hash"])] = level_id
		print("level %3d W%d %-8s %-6s %-9s seed %d attempts %d%s "
				% [level_id, record["world"], record["goal"],
						record["difficulty"], record["pattern"],
						record["seed"], record["attempts"],
						" FALLBACK" if bool(record["fallback"])
								else ""]
				+ "bot %d/%d -> tuned %d shots stars %s flag %s "
				% [record["bot_shots_used"],
						record["original_shots"],
						record["tuned_shots"],
						str(record["tuned_stars"]),
						record["flag"]]
				+ "verify %s %d/%d score %d validator %d/%d"
				% ["WON" if bool(record["verify_won"]) else "LOST",
						record["verify_shots_used"],
						record["tuned_shots"],
						record["verify_score"],
						record["validator_errors"],
						record["validator_warnings"]])
		if bool(options["write"]):
			var path: String = out_dir.path_join(
					"level_%03d.json" % level_id)
			if FileAccess.file_exists(path) \
					and not bool(options["force"]):
				printerr("tune_levels: %s exists, use --force" % path)
				failures += 1
				continue
			if not _write_text(path, JSON.stringify(
					record["level"], "  ") + "\n"):
				printerr("tune_levels: cannot write ", path)
				failures += 1
	if not _write_reports(String(options["label"]), records):
		printerr("tune_levels: could not write tuning report")
		return 2
	print("tune_levels: %d level(s), %d failure(s), report "
			% [records.size(), failures]
			+ "reports/tuning_%s.md/.json" % options["label"])
	return 1 if failures > 0 else 0


## One level: bounded seed attempts, each generate/validate/bot.
## Ships the first accepted candidate, else the best winning
## fallback, else fails without writing anything for the level.
func _tune_level(level_id: int, options: Dictionary,
		known_hashes: Dictionary) -> Dictionary:
	var loader: RefCounted = LevelLoaderScript.new()
	var attempts: Array = []
	var best: Dictionary = {}
	var best_quality: float = -INF
	for attempt in range(int(options["max_attempts"])):
		var seed_override: int = -1 if attempt == 0 \
				else 1000 + level_id + attempt * SEED_STEP
		var generated: Dictionary = \
				LevelGeneratorScript.generate_with_report(
						level_id, seed_override)
		var level_dict: Dictionary = generated["level"]
		var validation: Dictionary = generated["validation"]
		var hash_value: String = String(
				validation["stats"].get("hash", ""))
		var note: Dictionary = {
			"attempt": attempt + 1,
			"seed": int(level_dict["seed"]),
			"pattern": String(generated["pattern"]),
			"rejection": "",
		}
		if not bool(validation["ok"]):
			note["rejection"] = "validator_errors"
			attempts.append(note)
			continue
		if known_hashes.has(hash_value):
			note["rejection"] = "duplicate_of_%d" \
					% int(known_hashes[hash_value])
			attempts.append(note)
			continue
		var level: RefCounted = loader.parse_level(level_dict)
		var bot: Dictionary = BotPlayerScript.play(level)
		note["bot_won"] = bool(bot["won"])
		note["bot_shots_used"] = int(bot["shots_used"])
		note["bot_score"] = int(bot["score"])
		var difficulty: String = String(bot["difficulty"])
		var rejection: String = \
				LevelTuningScript.candidate_rejection(bot,
						int(level_dict["shots"]), difficulty,
						String(level_dict["goal"]))
		note["rejection"] = rejection
		attempts.append(note)
		if bool(bot["won"]):
			var quality: float = LevelTuningScript.quality_score(
					bot, int(level_dict["shots"]), difficulty,
					String(level_dict["goal"]))
			if quality > best_quality:
				best_quality = quality
				best = {"level": level_dict, "bot": bot,
						"pattern": String(generated["pattern"]),
						"hash": hash_value}
		if rejection == "":
			return _finalize_tuned(level_dict, bot,
					String(generated["pattern"]), hash_value,
					attempts, false)
	if not best.is_empty():
		return _finalize_tuned(best["level"], best["bot"],
				String(best["pattern"]), String(best["hash"]),
				attempts, true)
	return {"ok": false, "level_id": level_id,
			"error": "no winning candidate in %d attempts"
					% int(options["max_attempts"]),
			"attempts_log": attempts}


## Apply the recommendation, then re-play the tuned level
## booster-free. Stars are finalised from the verification
## score; if the verification bot uses a different shot count
## the allowance is re-derived (bounded iterations). The
## shipped level must verify won with 0 validator errors.
func _finalize_tuned(level_dict: Dictionary, bot: Dictionary,
		pattern: String, hash_value: String, attempts: Array,
		fallback: bool) -> Dictionary:
	var loader: RefCounted = LevelLoaderScript.new()
	var tuned: Dictionary = LevelTuningScript.apply_recommendation(
			level_dict, bot)
	var verify: Dictionary = {}
	var validation: Dictionary = {}
	for _iteration in range(MAX_TUNE_ITERATIONS):
		var tuned_level: RefCounted = loader.parse_level(tuned)
		if tuned_level == null:
			return {"ok": false, "level_id": int(level_dict["id"]),
					"error": "tuned level rejected by loader: %s"
							% "; ".join(loader.last_errors),
					"attempts_log": attempts}
		validation = LevelValidatorScript.validate_level(tuned_level)
		verify = BotPlayerScript.play(tuned_level)
		if not bool(verify["won"]):
			break
		var rec: Dictionary = BotReportScript.recommendation(verify)
		tuned["star_thresholds"] = \
				LevelTuningScript.stars_for_score(int(verify["score"]))
		if int(rec["suggested_shots"]) == int(tuned["shots"]):
			break
		tuned["shots"] = int(rec["suggested_shots"])
	var final_level: RefCounted = loader.parse_level(tuned)
	validation = LevelValidatorScript.validate_level(final_level)
	var ok: bool = bool(verify.get("won", false)) \
			and bool(validation["ok"]) \
			and not bool(verify.get("timeout", false)) \
			and not bool(verify.get("capped", false))
	return {
		"ok": ok,
		"error": "" if ok else "tuned level failed verification",
		"level_id": int(level_dict["id"]),
		"world": int(level_dict["world"]),
		"goal": String(level_dict["goal"]),
		"difficulty": String(bot["difficulty"]),
		"pattern": pattern,
		"seed": int(level_dict["seed"]),
		"attempts": attempts.size(),
		"attempts_log": attempts,
		"fallback": fallback,
		"hash": hash_value,
		"original_shots": int(level_dict["shots"]),
		"bot_shots_used": int(bot["shots_used"]),
		"bot_score": int(bot["score"]),
		"tuned_shots": int(tuned["shots"]),
		"tuned_stars": tuned["star_thresholds"],
		"verify_won": bool(verify.get("won", false)),
		"verify_shots_used": int(verify.get("shots_used", 0)),
		"verify_score": int(verify.get("score", 0)),
		"flag": BotReportScript.difficulty_flag(
				bool(verify.get("won", false)),
				int(verify.get("shots_used", 0)),
				int(tuned["shots"]), String(bot["difficulty"])),
		"validator_errors": validation["errors"].size(),
		"validator_warnings": validation["warnings"].size(),
		"validator_warning_text": validation["warnings"],
		"level": tuned,
	}


func _existing_hashes(out_dir: String, from_id: int,
		to_id: int) -> Dictionary:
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
		if level != null and not (level.id >= from_id
				and level.id <= to_id):
			hashes[LevelValidatorScript.board_hash(level)] = level.id
	return hashes


func _write_reports(label: String, records: Array) -> bool:
	var lines: Array[String] = []
	lines.append("# Tuning report %s" % label)
	lines.append("")
	lines.append("Generate -> validate -> booster-free bot -> 4.2 "
			+ "shot/star recommendation -> verification replay. "
			+ "Bot-playtest only; human playtest pending.")
	lines.append("")
	lines.append("| Level | Goal | Wave | Pattern | Seed | Attempts "
			+ "| Bot | Tuned shots | Stars | Verify | Flag | "
			+ "Validator |")
	lines.append("|---|---|---|---|---|---|---|---|---|---|---|---|")
	var json_records: Array = []
	for record in records:
		var copy: Dictionary = record.duplicate(true)
		copy.erase("level")
		json_records.append(copy)
		if not bool(record["ok"]):
			lines.append("| %d | FAILED: %s |" % [
					record["level_id"], record["error"]])
			continue
		lines.append("| %d | %s | %s | %s | %d | %d%s | %d/%d | %d "
				% [record["level_id"], record["goal"],
						record["difficulty"], record["pattern"],
						record["seed"], record["attempts"],
						" (fallback)" if bool(record["fallback"])
								else "",
						record["bot_shots_used"],
						record["original_shots"],
						record["tuned_shots"]]
				+ "| %s | %s %d/%d score %d | %s | %d err / %d warn |"
				% [str(record["tuned_stars"]),
						"WON" if bool(record["verify_won"])
								else "LOST",
						record["verify_shots_used"],
						record["tuned_shots"],
						record["verify_score"], record["flag"],
						record["validator_errors"],
						record["validator_warnings"]])
		var rejected: Array[String] = []
		for note in record["attempts_log"]:
			if String(note["rejection"]) != "":
				rejected.append("#%d seed %d %s" % [
						note["attempt"], note["seed"],
						note["rejection"]])
		if not rejected.is_empty():
			lines.append("")
			lines.append("Level %d rejected attempts: %s"
					% [record["level_id"], "; ".join(rejected)])
	lines.append("")
	return _write_text("res://reports/tuning_%s.md" % label,
			"\n".join(lines)) \
			and _write_text("res://reports/tuning_%s.json" % label,
					JSON.stringify(json_records, "  ") + "\n")


func _write_text(path: String, text: String) -> bool:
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
