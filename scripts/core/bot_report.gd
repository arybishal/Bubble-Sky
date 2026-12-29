class_name BotReport
extends RefCounted
## Bot report shaping (task 4.2). Pure core: no UI, no files
## (tools/bot_report.gd does the reading/writing).
##
## Difficulty flags compare the bot's shot usage against the
## level's allowance, with bands per difficulty-wave step. The bot
## is greedy and near-optimal, so a human needs margin: "fair"
## means the bot used a healthy share of the shots, "too_easy"
## means shots can probably be cut in 4.3, "tight" means humans
## will likely need boosters (not allowed by design) or more
## shots, "fail" means the bot could not win booster-free at all.

## [too_easy below, tight above] shot-usage ratios per wave step.
const FLAG_BANDS: Dictionary = {
	"easy": [0.30, 0.65],
	"medium": [0.40, 0.75],
	"hard": [0.50, 0.85],
	"boss": [0.55, 0.90],
}
## Human-margin multipliers for the recommended shot allowance:
## suggested = ceil(bot_shots_used * factor), at least bot + 3.
const SHOT_FACTORS: Dictionary = {
	"easy": 1.8, "medium": 1.6, "hard": 1.45, "boss": 1.35,
}
## Recommended star thresholds as fractions of the bot's score.
const STAR_FRACTIONS: Array[float] = [0.45, 0.70, 0.90]


static func difficulty_flag(won: bool, shots_used: int,
		shots_allowed: int, difficulty: String) -> String:
	if not won or shots_allowed <= 0:
		return "fail"
	var ratio: float = float(shots_used) / float(shots_allowed)
	var band: Array = FLAG_BANDS.get(difficulty, FLAG_BANDS["medium"])
	if ratio < float(band[0]):
		return "too_easy"
	if ratio > float(band[1]):
		return "tight"
	return "fair"


## Tuning recommendation from one bot result (applied in 4.3,
## not here). Stars rounded to tidy 50s, strictly ascending.
static func recommendation(bot: Dictionary) -> Dictionary:
	if not bool(bot.get("won", false)):
		return {"suggested_shots": 0, "suggested_stars": []}
	var used: int = int(bot["shots_used"])
	var factor: float = float(SHOT_FACTORS.get(
			String(bot.get("difficulty", "medium")), 1.6))
	var suggested_shots: int = maxi(used + 3, int(ceil(used * factor)))
	var stars: Array[int] = []
	var previous: int = 0
	for fraction in STAR_FRACTIONS:
		var value: int = int(round(
				float(bot["score"]) * fraction / 50.0)) * 50
		value = maxi(value, previous + 50)
		stars.append(value)
		previous = value
	return {"suggested_shots": suggested_shots, "suggested_stars": stars}


## One report row: level identity + validator + bot + flag.
static func make_entry(level: RefCounted, source: String,
		validation: Dictionary, bot: Dictionary) -> Dictionary:
	var rec: Dictionary = recommendation(bot)
	return {
		"level_id": level.id,
		"world": level.world,
		"goal": level.goal,
		"difficulty": String(bot.get("difficulty", "medium")),
		"source": source,
		"validator_ok": bool(validation.get("ok", false)),
		"validator_errors": validation.get("errors", []),
		"validator_warnings": validation.get("warnings", []),
		"won": bool(bot.get("won", false)),
		"lose_reason": String(bot.get("lose_reason", "")),
		"shots_used": int(bot.get("shots_used", 0)),
		"shots_allowed": int(bot.get("shots_allowed", level.shots)),
		"score": int(bot.get("score", 0)),
		"stars": int(bot.get("stars", 0)),
		"bubbles_left": int(bot.get("bubbles_left", 0)),
		"goal_done": int(bot.get("goal_done", 0)),
		"goal_total": int(bot.get("goal_total", 0)),
		"evals": int(bot.get("evals", 0)),
		"capped": bool(bot.get("capped", false)),
		"timeout": bool(bot.get("timeout", false)),
		"elapsed_ms": int(bot.get("elapsed_ms", 0)),
		"flag": difficulty_flag(bool(bot.get("won", false)),
				int(bot.get("shots_used", 0)),
				int(bot.get("shots_allowed", level.shots)),
				String(bot.get("difficulty", "medium"))),
		"suggested_shots": int(rec["suggested_shots"]),
		"suggested_stars": rec["suggested_stars"],
	}


## Totals plus per-world and per-goal breakdowns.
static func summarize(entries: Array) -> Dictionary:
	var summary: Dictionary = {
		"levels": entries.size(), "won": 0, "lost": 0,
		"validator_errors": 0, "validator_warnings": 0,
		"flags": {"too_easy": 0, "fair": 0, "tight": 0, "fail": 0},
		"by_world": {}, "by_goal": {},
	}
	for entry in entries:
		if bool(entry["won"]):
			summary["won"] += 1
		else:
			summary["lost"] += 1
		summary["validator_errors"] += entry["validator_errors"].size()
		summary["validator_warnings"] += \
				entry["validator_warnings"].size()
		summary["flags"][entry["flag"]] = \
				int(summary["flags"].get(entry["flag"], 0)) + 1
		_bump(summary["by_world"], str(entry["world"]), entry)
		_bump(summary["by_goal"], String(entry["goal"]), entry)
	return summary


static func _bump(table: Dictionary, key: String,
		entry: Dictionary) -> void:
	if not table.has(key):
		table[key] = {"levels": 0, "won": 0, "shots_used": 0,
				"shots_allowed": 0, "score": 0}
	var row: Dictionary = table[key]
	row["levels"] += 1
	row["won"] += 1 if bool(entry["won"]) else 0
	row["shots_used"] += int(entry["shots_used"])
	row["shots_allowed"] += int(entry["shots_allowed"])
	row["score"] += int(entry["score"])


static func to_markdown(title: String, entries: Array) -> String:
	var summary: Dictionary = summarize(entries)
	var lines: Array[String] = []
	lines.append("# %s" % title)
	lines.append("")
	lines.append("Booster-free greedy bot (task 4.2). Flags compare "
			+ "bot shot usage to the allowance per difficulty wave; "
			+ "the bot is near-optimal, humans need margin.")
	lines.append("")
	lines.append("Levels %d, won %d, lost %d. Flags: too_easy %d, "
			% [summary["levels"], summary["won"], summary["lost"],
					summary["flags"]["too_easy"]]
			+ "fair %d, tight %d, fail %d. Validator: %d errors, "
			% [summary["flags"]["fair"], summary["flags"]["tight"],
					summary["flags"]["fail"],
					summary["validator_errors"]]
			+ "%d warnings." % summary["validator_warnings"])
	lines.append("")
	lines.append("## Per level")
	lines.append("")
	lines.append("| Level | World | Goal | Wave | Source | Result | "
			+ "Shots | Score | Stars | Left | Flag | Validator | "
			+ "Suggested shots/stars |")
	lines.append("|---|---|---|---|---|---|---|---|---|---|---|---|---|")
	for entry in entries:
		var result: String = "WON" if bool(entry["won"]) \
				else "LOST (%s)" % entry["lose_reason"]
		var validator: String = "%d err / %d warn" % [
				entry["validator_errors"].size(),
				entry["validator_warnings"].size()]
		var suggested: String = "-"
		if int(entry["suggested_shots"]) > 0:
			suggested = "%d / %s" % [entry["suggested_shots"],
					str(entry["suggested_stars"])]
		lines.append("| %d | %d | %s | %s | %s | %s | %d/%d | %d | "
				% [entry["level_id"], entry["world"], entry["goal"],
						entry["difficulty"], entry["source"], result,
						entry["shots_used"], entry["shots_allowed"],
						entry["score"]]
				+ "%d | %d | %s | %s | %s |"
				% [entry["stars"], entry["bubbles_left"],
						entry["flag"], validator, suggested])
	lines.append("")
	lines.append("## By world")
	lines.append("")
	lines.append("| World | Levels | Won | Bot shots | Allowed |")
	lines.append("|---|---|---|---|---|")
	var worlds: Array = summary["by_world"].keys()
	worlds.sort()
	for world in worlds:
		var row: Dictionary = summary["by_world"][world]
		lines.append("| %s | %d | %d | %d | %d |" % [world,
				row["levels"], row["won"], row["shots_used"],
				row["shots_allowed"]])
	lines.append("")
	lines.append("## By goal")
	lines.append("")
	lines.append("| Goal | Levels | Won | Bot shots | Allowed |")
	lines.append("|---|---|---|---|---|")
	var goals: Array = summary["by_goal"].keys()
	goals.sort()
	for goal in goals:
		var row: Dictionary = summary["by_goal"][goal]
		lines.append("| %s | %d | %d | %d | %d |" % [goal,
				row["levels"], row["won"], row["shots_used"],
				row["shots_allowed"]])
	lines.append("")
	lines.append("## Tuning recommendation (apply in 4.3)")
	lines.append("")
	lines.append("- Suggested shots = ceil(bot shots used x factor), "
			+ "at least bot + 3; factors easy 1.8, medium 1.6, "
			+ "hard 1.45, boss 1.35 (human margin over a "
			+ "near-optimal bot, shrinking as the wave hardens).")
	lines.append("- Suggested stars = 45% / 70% / 90% of bot score, "
			+ "rounded to 50s.")
	lines.append("- too_easy: cut shots toward the suggestion. "
			+ "tight/fail: add shots or soften the board; no level "
			+ "may require a booster.")
	lines.append("")
	return "\n".join(lines)


static func to_csv(entries: Array) -> String:
	var lines: Array[String] = [
		"level_id,world,goal,difficulty,source,won,lose_reason,"
		+ "shots_used,shots_allowed,score,stars,bubbles_left,"
		+ "goal_done,goal_total,flag,validator_errors,"
		+ "validator_warnings,evals,capped,timeout,elapsed_ms,"
		+ "suggested_shots,suggested_stars"]
	for entry in entries:
		lines.append("%d,%d,%s,%s,%s,%s,%s,%d,%d,%d,%d,%d,%d,%d,%s,"
				% [entry["level_id"], entry["world"], entry["goal"],
						entry["difficulty"], entry["source"],
						str(bool(entry["won"])), entry["lose_reason"],
						entry["shots_used"], entry["shots_allowed"],
						entry["score"], entry["stars"],
						entry["bubbles_left"], entry["goal_done"],
						entry["goal_total"], entry["flag"]]
				+ "%d,%d,%d,%s,%s,%d,%d,\"%s\""
				% [entry["validator_errors"].size(),
						entry["validator_warnings"].size(),
						entry["evals"], str(bool(entry["capped"])),
						str(bool(entry["timeout"])),
						entry["elapsed_ms"],
						entry["suggested_shots"],
						str(entry["suggested_stars"])])
	return "\n".join(lines) + "\n"


static func to_json(title: String, entries: Array) -> String:
	return JSON.stringify({
		"title": title,
		"summary": summarize(entries),
		"levels": entries,
	}, "  ") + "\n"
