class_name Economy
extends RefCounted
## Boosters / coins / lives (task 3.3). Pure core logic: no UI,
## no file or clock access — callers pass config dictionaries and
## unix timestamps in, so every rule is headless-testable.
## In-memory only until the save system lands in task 3.4.
##
## Pinned rules (docs gave prices/awards, not the fine print;
## full text in docs/ECONOMY.md):
## - Boosters: rainbow 100, bomb 150, fireball 200,
##   extra_5_shots 120 coins. Using a booster consumes inventory
##   first; with empty inventory it is bought with coins on the
##   spot. No level requires a booster (bot wins booster-free).
## - Coins: first completion of a level pays 20 + 10 per star
##   earned. Improving the best star count later pays 10 per
##   NEW star only. Replaying at the same/lower stars pays 0,
##   so coins cannot be farmed by replaying level 1.
## - Lives: starting an attempt consumes 1 life; winning refunds
##   it (capped at max), losing does not. Extra-5-shots continue
##   after a shots-out loss is the same attempt, so it consumes
##   no extra life. Lives refill 1 per refill_minutes up to max
##   (default 5 lives, 20 minutes). The whole system sits behind
##   the lives.enabled config switch: disabled = unlimited.
## - Rewarded ads (5.1) grant through grant_coins /
##   refill_lives_full ONLY after AdsService reports earned.
## - Starting balance/inventory are generous for playtesting
##   (config economy.starting_coins / starting_boosters).

const BOOSTER_RAINBOW: String = "rainbow"
const BOOSTER_BOMB: String = "bomb"
const BOOSTER_FIREBALL: String = "fireball"
const BOOSTER_EXTRA_SHOTS: String = "extra_5_shots"
const BOOSTERS: Array[String] = [
	BOOSTER_RAINBOW, BOOSTER_BOMB,
	BOOSTER_FIREBALL, BOOSTER_EXTRA_SHOTS,
]
const EXTRA_SHOTS_AMOUNT: int = 5

const DEFAULT_PRICES: Dictionary = {
	BOOSTER_RAINBOW: 100,
	BOOSTER_BOMB: 150,
	BOOSTER_FIREBALL: 200,
	BOOSTER_EXTRA_SHOTS: 120,
}
const DEFAULT_COINS_PER_WIN: int = 20
const DEFAULT_COINS_PER_NEW_STAR: int = 10
const DEFAULT_STARTING_COINS: int = 500
const DEFAULT_STARTING_BOOSTERS: int = 2 # of each, for testing
const DEFAULT_MAX_LIVES: int = 5
const DEFAULT_REFILL_MINUTES: int = 20

var coins: int = DEFAULT_STARTING_COINS
var inventory: Dictionary = {} # booster -> count
var prices: Dictionary = DEFAULT_PRICES.duplicate()
var coins_per_win: int = DEFAULT_COINS_PER_WIN
var coins_per_new_star: int = DEFAULT_COINS_PER_NEW_STAR
var lives_enabled: bool = true
var max_lives: int = DEFAULT_MAX_LIVES
var refill_seconds: int = DEFAULT_REFILL_MINUTES * 60
var lives: int = DEFAULT_MAX_LIVES
## Unix time when the next life refills; 0 = no refill pending
## (full, or lives disabled).
var next_refill_at: float = 0.0


func _init(config: Dictionary = {}) -> void:
	var economy_cfg: Dictionary = config.get("economy", {})
	coins_per_win = maxi(0, int(economy_cfg.get(
			"coins_per_win", DEFAULT_COINS_PER_WIN)))
	coins_per_new_star = maxi(0, int(economy_cfg.get(
			"coins_per_new_star", DEFAULT_COINS_PER_NEW_STAR)))
	coins = maxi(0, int(economy_cfg.get(
			"starting_coins", DEFAULT_STARTING_COINS)))
	var price_cfg: Dictionary = economy_cfg.get("booster_prices", {})
	for booster in BOOSTERS:
		prices[booster] = maxi(0, int(price_cfg.get(
				booster, DEFAULT_PRICES[booster])))
	var starting: Variant = economy_cfg.get("starting_boosters",
			DEFAULT_STARTING_BOOSTERS)
	for booster in BOOSTERS:
		if starting is Dictionary:
			inventory[booster] = maxi(0,
					int(starting.get(booster, 0)))
		else:
			inventory[booster] = maxi(0, int(starting))
	var lives_cfg: Dictionary = config.get("lives", {})
	lives_enabled = bool(lives_cfg.get("enabled", true))
	max_lives = maxi(1, int(lives_cfg.get("max", DEFAULT_MAX_LIVES)))
	refill_seconds = maxi(1, int(lives_cfg.get(
			"refill_minutes", DEFAULT_REFILL_MINUTES))) * 60
	lives = max_lives
	next_refill_at = 0.0


static func is_booster(booster: String) -> bool:
	return BOOSTERS.has(booster)


static func booster_label(booster: String) -> String:
	match booster:
		BOOSTER_RAINBOW:
			return "Rainbow"
		BOOSTER_BOMB:
			return "Bomb"
		BOOSTER_FIREBALL:
			return "Fireball"
		BOOSTER_EXTRA_SHOTS:
			return "+5 Shots"
	return booster


static func booster_icon(booster: String) -> String:
	match booster:
		BOOSTER_RAINBOW:
			return "🌈"
		BOOSTER_BOMB:
			return "💣"
		BOOSTER_FIREBALL:
			return "🔥"
		BOOSTER_EXTRA_SHOTS:
			return "🎯"
	return "★"


static func booster_description(booster: String) -> String:
	match booster:
		BOOSTER_RAINBOW:
			return "Wild bubble: matches any colour it lands with."
		BOOSTER_BOMB:
			return "Tap a bubble to explode it and its neighbours."
		BOOSTER_FIREBALL:
			return "Shot ploughs through bubbles, destroying them."
		BOOSTER_EXTRA_SHOTS:
			return "Add 5 shots right away."
	return ""


func price(booster: String) -> int:
	return int(prices.get(booster, 0))


func count(booster: String) -> int:
	return int(inventory.get(booster, 0))


## True when the booster can be used now (inventory or coins).
func can_acquire(booster: String) -> bool:
	return is_booster(booster) \
			and (count(booster) > 0 or coins >= price(booster))


## Spend one booster: inventory first, else buy with coins.
## The UI confirms with the player BEFORE calling this.
## Returns {ok, source: "inventory"/"coins"/"", cost, reason}.
func acquire(booster: String) -> Dictionary:
	if not is_booster(booster):
		return {"ok": false, "source": "", "cost": 0,
				"reason": "unknown_booster"}
	if count(booster) > 0:
		inventory[booster] = count(booster) - 1
		return {"ok": true, "source": "inventory", "cost": 0,
				"reason": ""}
	if coins >= price(booster):
		coins -= price(booster)
		return {"ok": true, "source": "coins",
				"cost": price(booster), "reason": ""}
	return {"ok": false, "source": "", "cost": price(booster),
			"reason": "insufficient_coins"}


## Give a booster back (e.g. disarming before firing). Refunds
## go to inventory, never back to coins.
func refund_to_inventory(booster: String) -> void:
	if is_booster(booster):
		inventory[booster] = count(booster) + 1


## Coins a win pays, given the previous best stars for the level.
## First completion: win bonus + per-star. Star improvement:
## per NEW star only. No improvement: 0 (no farming).
func award_for_win(previous_best_stars: int, stars: int) -> int:
	if stars <= 0:
		return 0
	if previous_best_stars <= 0:
		return coins_per_win + coins_per_new_star * stars
	if stars > previous_best_stars:
		return coins_per_new_star * (stars - previous_best_stars)
	return 0


## Award + bank the coins for a win. Returns coins granted.
func grant_win_award(previous_best_stars: int, stars: int) -> int:
	var award: int = award_for_win(previous_best_stars, stars)
	coins += award
	return award


## Apply elapsed refill time. Safe to call every frame/tick.
func refresh_lives(now: float) -> void:
	if not lives_enabled:
		next_refill_at = 0.0
		return
	if lives >= max_lives:
		lives = max_lives
		next_refill_at = 0.0
		return
	if next_refill_at <= 0.0:
		next_refill_at = now + float(refill_seconds)
		return
	while lives < max_lives and now >= next_refill_at:
		lives += 1
		next_refill_at += float(refill_seconds)
	if lives >= max_lives:
		next_refill_at = 0.0


func seconds_to_next_life(now: float) -> int:
	refresh_lives(now)
	if not lives_enabled or lives >= max_lives:
		return 0
	return maxi(0, int(ceil(next_refill_at - now)))


func can_start_level(now: float) -> bool:
	refresh_lives(now)
	return not lives_enabled or lives > 0


## Consume one life for a new attempt. False = out of lives,
## the attempt must not start.
func consume_life_for_attempt(now: float) -> bool:
	if not lives_enabled:
		return true
	refresh_lives(now)
	if lives <= 0:
		return false
	lives -= 1
	if next_refill_at <= 0.0:
		next_refill_at = now + float(refill_seconds)
	return true


## Winning refunds the attempt's life (never above max).
func refund_life_on_win(now: float) -> void:
	if not lives_enabled:
		return
	refresh_lives(now)
	lives = mini(lives + 1, max_lives)
	if lives >= max_lives:
		next_refill_at = 0.0


func lives_text(now: float) -> String:
	refresh_lives(now)
	if not lives_enabled:
		return "♥ ∞"
	return "♥ %d/%d" % [lives, max_lives]


static func format_countdown(seconds: int) -> String:
	var total: int = maxi(0, seconds)
	return "%d:%02d" % [total / 60, total % 60]


## HUD/test snapshot.
func snapshot(now: float) -> Dictionary:
	refresh_lives(now)
	return {
		"coins": coins,
		"inventory": inventory.duplicate(),
		"lives": lives,
		"max_lives": max_lives,
		"lives_enabled": lives_enabled,
		"seconds_to_next_life": seconds_to_next_life(now),
	}


## Bank coins from a purchase or an earned rewarded ad.
## Returns the new balance. Negative amounts grant nothing.
func grant_coins(amount: int) -> int:
	coins += maxi(0, amount)
	return coins


## Rewarded-ad lives refill: back to full, refill timer cleared.
## Returns lives after. No-op when lives are disabled/full.
func refill_lives_full(now: float) -> int:
	if not lives_enabled:
		return lives
	refresh_lives(now)
	lives = max_lives
	next_refill_at = 0.0
	return lives
