class_name AdsLogic
extends RefCounted
## Pure ad rules (task 5.1). No UI, no SDK, no clock: callers
## pass config + counters in, so every rule is headless-testable.
##
## Pinned product rules (AGENTS.md / docs):
## - Rewarded ads ONLY by player choice (a button the player
##   taps). Placements: extra shots revive on a shots-out loss,
##   +coins in the shop, lives refill on the pre-level popup.
## - A reward is granted ONLY when the ad service reports the
##   reward earned. Failed / skipped / no-fill = no reward.
## - Interstitials: never during a level, none before level 20,
##   at most one per 3 completed levels, and remove_ads removes
##   interstitials ONLY (rewarded offers stay, by choice).
## - Offline or no-fill: ad buttons are hidden, never shown
##   disabled-and-broken.

const PLACEMENT_EXTRA_SHOTS: String = "extra_shots"
const PLACEMENT_COINS: String = "coins"
const PLACEMENT_LIVES: String = "lives"
const PLACEMENTS: Array[String] = [
	PLACEMENT_EXTRA_SHOTS, PLACEMENT_COINS, PLACEMENT_LIVES,
]
const DEFAULT_MIN_LEVEL: int = 20
const DEFAULT_EVERY_N: int = 3
const DEFAULT_REWARDED_COINS: int = 50
const DEFAULT_REWARDED_SHOTS: int = 5


static func ads_cfg(config: Dictionary) -> Dictionary:
	var cfg: Variant = config.get("ads", {})
	return cfg if cfg is Dictionary else {}


static func is_test_mode(config: Dictionary) -> bool:
	return bool(ads_cfg(config).get("test_mode", false))


## Unit id to hand the SDK: test id in test mode, production id
## otherwise ("" = owner has not filled it in yet = no ads).
static func unit_id(config: Dictionary, kind: String) -> String:
	var cfg: Dictionary = ads_cfg(config)
	var suffix: String = "test" if is_test_mode(config) \
			else "production"
	return str(cfg.get("%s_unit_id_%s" % [kind, suffix], ""))


static func app_id(config: Dictionary) -> String:
	var cfg: Dictionary = ads_cfg(config)
	var suffix: String = "test" if is_test_mode(config) \
			else "production"
	return str(cfg.get("admob_app_id_%s" % suffix, ""))


static func reward_amount(config: Dictionary,
		placement: String) -> int:
	var cfg: Dictionary = ads_cfg(config)
	match placement:
		PLACEMENT_COINS:
			return maxi(0, int(cfg.get("rewarded_coins",
					DEFAULT_REWARDED_COINS)))
		PLACEMENT_EXTRA_SHOTS:
			return maxi(0, int(cfg.get("rewarded_extra_shots",
					DEFAULT_REWARDED_SHOTS)))
	return 0 # lives = refill to full, no numeric amount


## Should a rewarded offer button be VISIBLE? Hidden when the
## ad is not actually available (offline / no fill / no SDK /
## consent unresolved) so the player never taps a dead button.
static func rewarded_offer_visible(ad_available: bool,
		placement: String, already_used_this_attempt: bool,
		config: Dictionary) -> bool:
	if not ad_available or not PLACEMENTS.has(placement):
		return false
	if placement == PLACEMENT_EXTRA_SHOTS \
			and already_used_this_attempt:
		var per_attempt: int = maxi(1, int(ads_cfg(config).get(
				"rewarded_extra_shots_per_attempt", 1)))
		if per_attempt <= 1:
			return false
	return true


## Interstitial gate. `context` keys: level_id (just finished),
## in_level (bool), remove_ads (bool), levels_since_interstitial
## (completed levels since the last one shown), ad_available.
## Returns {show: bool, reason: String}.
static func interstitial_decision(context: Dictionary,
		config: Dictionary) -> Dictionary:
	var cfg: Dictionary = ads_cfg(config)
	if bool(context.get("in_level", true)):
		return {"show": false, "reason": "during_level"}
	if bool(context.get("remove_ads", false)):
		return {"show": false, "reason": "remove_ads_owned"}
	var level_id: int = int(context.get("level_id", 0))
	var min_level: int = maxi(1, int(cfg.get(
			"interstitial_min_level", DEFAULT_MIN_LEVEL)))
	if level_id < min_level:
		return {"show": false, "reason": "before_min_level"}
	var every_n: int = maxi(1, int(cfg.get(
			"interstitial_every_n_levels", DEFAULT_EVERY_N)))
	var since: int = int(context.get(
			"levels_since_interstitial", 0))
	if since < every_n:
		return {"show": false, "reason": "frequency_cap"}
	if not bool(context.get("ad_available", false)):
		return {"show": false, "reason": "no_fill_or_offline"}
	return {"show": true, "reason": ""}


## Counter state after a level completes: +1 toward the next
## interstitial; showing one resets the counter to 0.
static func ad_state_after_level(ad_state: Dictionary,
		interstitial_shown: bool, level_id: int) -> Dictionary:
	var next: Dictionary = ad_state.duplicate()
	next["levels_since_interstitial"] = 0 if interstitial_shown \
			else int(ad_state.get("levels_since_interstitial", 0)) + 1
	if interstitial_shown:
		next["total_interstitials"] = int(ad_state.get(
				"total_interstitials", 0)) + 1
		next["last_interstitial_level"] = level_id
	return next


static func default_ad_state() -> Dictionary:
	return {
		"levels_since_interstitial": 0,
		"total_interstitials": 0,
		"total_rewarded": 0,
		"last_interstitial_level": 0,
	}
