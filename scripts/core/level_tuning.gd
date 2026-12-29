class_name LevelTuning
extends RefCounted
## Bot-driven level tuning (task 4.3). Pure core: no UI/files.
##
## The generator's shot allowance is deliberately generous. A
## candidate is bot-played booster-free at that allowance; the
## shipped allowance/star thresholds then come from the 4.2
## recommendation (human margin over bot shots used, stars at
## 45/70/90% of bot score). Candidates the bot cannot win, wins
## trivially (a lucky huge drop ends the level before it starts),
## or only wins by spending nearly the whole generous allowance
## (board/queue too hard for its wave) are rejected so the tool
## can retry another seed instead of shipping an extreme level.

const BotReportScript := preload("res://scripts/core/bot_report.gd")

## A bot win using more than this share of the generous generated
## allowance means the board is too hard for its wave: even after
## adding the human margin the shot count balloons.
const MAX_ORIGINAL_USAGE: float = 0.65


## Minimum bot shots for a level to feel substantive. Target
## goals can end early by design, so they get a lower floor than
## clear/boss, but a 2-shot hard level is still a non-level.
static func min_bot_shots(difficulty: String, goal: String) -> int:
	if goal == "rescue" or goal == "balloons":
		return 5 if difficulty == "hard" else 4
	match difficulty:
		"easy":
			return 4
		"boss":
			return 8
		"hard":
			return 6
		_:
			return 5


## "" when the candidate may ship (after tuning), else the
## rejection reason recorded in the tuning report.
static func candidate_rejection(bot: Dictionary,
		original_shots: int, difficulty: String,
		goal: String) -> String:
	if bool(bot.get("timeout", false)):
		return "bot_timeout"
	if bool(bot.get("capped", false)):
		return "bot_capped"
	if not bool(bot.get("won", false)):
		return "bot_fail_%s" % String(bot.get("lose_reason", "lost"))
	var used: int = int(bot.get("shots_used", 0))
	if used < min_bot_shots(difficulty, goal):
		return "trivial_%d_shots" % used
	if original_shots > 0 \
			and float(used) / float(original_shots) \
					> MAX_ORIGINAL_USAGE:
		return "too_hard_%d_of_%d" % [used, original_shots]
	return ""


## Fallback ranking when every bounded attempt is rejected but at
## least one candidate was won: prefer substantive wins whose
## original usage sits in a healthy band. Higher is better;
## losses rank below every win.
static func quality_score(bot: Dictionary, original_shots: int,
		difficulty: String, goal: String) -> float:
	if not bool(bot.get("won", false)):
		return -1000.0
	var used: int = int(bot.get("shots_used", 0))
	var ratio: float = float(used) / float(maxi(1, original_shots))
	var score: float = 100.0 - absf(ratio - 0.40) * 100.0
	if used < min_bot_shots(difficulty, goal):
		score -= float(min_bot_shots(difficulty, goal) - used) * 10.0
	if ratio > MAX_ORIGINAL_USAGE:
		score -= (ratio - MAX_ORIGINAL_USAGE) * 100.0
	return score


## Star thresholds at the 4.2 fractions of a bot score, rounded
## to tidy 50s and strictly ascending.
static func stars_for_score(score: int) -> Array[int]:
	var stars: Array[int] = []
	var previous: int = 0
	for fraction in BotReportScript.STAR_FRACTIONS:
		var value: int = int(round(
				float(score) * fraction / 50.0)) * 50
		value = maxi(value, previous + 50)
		stars.append(value)
		previous = value
	return stars


## Apply the 4.2 recommendation to a generated level dictionary.
## The bot score was earned at the original allowance, so its
## unused-shot bonus (100/shot) is adjusted to the tuned
## allowance before deriving stars; the tuning tool re-plays the
## tuned level and finalises stars from that real score.
static func apply_recommendation(level: Dictionary,
		bot: Dictionary) -> Dictionary:
	var tuned: Dictionary = level.duplicate(true)
	var rec: Dictionary = BotReportScript.recommendation(bot)
	if int(rec["suggested_shots"]) <= 0:
		return tuned
	var original_shots: int = int(level["shots"])
	var suggested: int = int(rec["suggested_shots"])
	tuned["shots"] = suggested
	var adjusted_score: int = int(bot["score"]) \
			+ 100 * (suggested - original_shots)
	tuned["star_thresholds"] = stars_for_score(
			maxi(adjusted_score, 150))
	return tuned
