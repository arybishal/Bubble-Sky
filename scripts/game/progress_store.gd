class_name ProgressStore
extends RefCounted
## Progression + settings + economy shared by Home, Map and
## Game. Static state survives scene changes; task 3.4 added
## real persistence via SaveSystem (user://save.json, temp +
## rename, one backup, migration). Persistence is opt-in:
## screens call ensure_loaded() once, after which every
## mutation autosaves. Tests/screenshots use reset(), which
## disables persistence so they never touch the real save.

const UiLogicScript := preload("res://scripts/core/ui_logic.gd")
const EconomyScript := preload("res://scripts/core/economy.gd")
const LevelLoaderScript := preload("res://scripts/core/level_loader.gd")
const SaveSystemScript := preload("res://scripts/core/save_system.gd")
const AdsLogicScript := preload("res://scripts/core/ads_logic.gd")
const AdsServiceScript := preload(
		"res://scripts/services/ads_service.gd")
const BillingServiceScript := preload(
		"res://scripts/services/billing_service.gd")
const ConsentServiceScript := preload(
		"res://scripts/services/consent_service.gd")
const ConsentLogicScript := preload(
		"res://scripts/core/consent_logic.gd")
const AnalyticsServiceScript := preload(
		"res://scripts/services/analytics_service.gd")
const CrashServiceScript := preload(
		"res://scripts/services/crash_service.gd")

const APP_VERSION: String = "1.0.9"

static var highest_completed: int = 0
static var stars_by_level: Dictionary = {} # level_id -> best stars
static var selected_level: int = 1
# Settings toggles (music/sfx/vibration/reduced motion). The
# AudioManager autoload owns the live audio flags and reads
# data/config.json at startup; these mirror the player's choices
# so Home and Pause stay in sync. Persisted in 3.4.
static var settings: Dictionary = {
	"music_on": true,
	"sfx_on": true,
	"vibration_on": true,
	"reduced_motion": false,
	"aiming_mode": "crosshair",
	"color_blind": false,
	"music_volume_db": -8.0,
	"sfx_volume_db": 0.0,
}
static var remove_ads: bool = false
# Entitlements + ad counters (task 5.1, save v2). remove_ads
# mirrors entitlements["remove_ads"] for older call sites.
static var entitlements: Dictionary = {"remove_ads": false}
static var ad_state: Dictionary = {
	"levels_since_interstitial": 0,
	"total_interstitials": 0,
	"total_rewarded": 0,
	"last_interstitial_level": 0,
}
static var _config: Dictionary = {}
static var consent: Dictionary = \
		ConsentLogicScript.defaults()
static var _consent_service: RefCounted
static var _analytics_service: RefCounted
static var _crash_service: RefCounted
static var _ads_service: RefCounted
static var _billing_service: RefCounted
static var _save_system: RefCounted
static var _persistence_enabled: bool = false
static var _loaded: bool = false
static var last_load_source: String = ""
static var settings_seeded: bool = false
# Economy (task 3.3): coins / booster inventory / lives,
# in-memory like the rest until save lands in 3.4. Lazily
# seeded from data/config.json on first use.
static var _economy: RefCounted
## Booster armed from the pre-level pick (Home), already paid
## for; the game board arms it on level load and clears this.
static var pending_booster: String = ""
static var _total_levels: int = -1 # cached dynamic count (3.2)


## Record a win and bank its coin award (task 3.3): first
## completion pays win + per-star, star improvement pays per
## new star, no improvement pays 0. Returns coins granted.
static func record_win(level_id: int, stars: int) -> int:
	var previous_best: int = stars_for(level_id)
	highest_completed = UiLogicScript.record_win(
			stars_by_level, level_id, stars, highest_completed)
	var granted: int = economy().grant_win_award(
			previous_best, stars)
	save_now()
	return granted


static func economy() -> RefCounted:
	if _economy == null:
		var config: Dictionary = {}
		var parsed: Variant = JSON.parse_string(
				FileAccess.get_file_as_string(
						"res://data/config.json"))
		if parsed is Dictionary:
			config = parsed
		_economy = EconomyScript.new(config)
	return _economy


static func config() -> Dictionary:
	if _config.is_empty():
		var parsed: Variant = JSON.parse_string(
				FileAccess.get_file_as_string(
						"res://data/config.json"))
		if parsed is Dictionary:
			_config = parsed
	return _config


## Services (task 5.1): lazy singletons built from config.
## Test staging can replace them via set_services_for_test().
static func consent_service() -> RefCounted:
	if _consent_service == null:
		_consent_service = ConsentServiceScript.new(config())
		_consent_service.set_choices(consent)
	return _consent_service


static func analytics_service() -> RefCounted:
	if _analytics_service == null:
		_analytics_service = AnalyticsServiceScript.new(
				config(), consent_service())
	return _analytics_service


static func crash_service() -> RefCounted:
	if _crash_service == null:
		_crash_service = CrashServiceScript.new(
				config(), consent_service())
	return _crash_service


## Consent (task 5.2): first-launch prompt + Settings write
## here; persists choices + policy version/date in save v3
## and re-gates ads/analytics/crash immediately.
static func needs_consent_prompt() -> bool:
	return ConsentLogicScript.needs_prompt(consent)


static func set_consent(choices: Dictionary) -> void:
	consent = ConsentLogicScript.sanitize(choices)
	consent_service().set_choices(consent)
	save_now()
	analytics_service().log_event("consent_decided", {
		"personalized_ads": bool(consent["personalized_ads"]),
		"analytics": bool(consent["analytics"]),
		"crash_reports": bool(consent["crash_reports"]),
		"policy_version": int(consent["policy_version"]),
	})


## Privacy-safe analytics shortcut (allowlist + consent gate
## inside AnalyticsService; no-op when opted out).
static func log_event(event_name: String,
		params: Dictionary = {}) -> bool:
	return analytics_service().log_event(event_name, params)


static func ads_service() -> RefCounted:
	if _ads_service == null:
		_ads_service = AdsServiceScript.new(
				config(), consent_service())
	return _ads_service


static func billing_service() -> RefCounted:
	if _billing_service == null:
		_billing_service = BillingServiceScript.new(config())
	return _billing_service


static func set_services_for_test(ads: RefCounted,
		billing: RefCounted) -> void:
	_ads_service = ads
	_billing_service = billing


## Grant a successful purchase/restore result. Only call with
## ok=true service results; failed/cancelled grants nothing.
static func apply_purchase_result(result: Dictionary) -> void:
	if not bool(result.get("ok", false)):
		return
	var coins: int = int(result.get("coins", 0))
	if coins > 0:
		economy().grant_coins(coins)
	if bool(result.get("remove_ads", false)):
		set_remove_ads(true)
	save_now()


static func set_remove_ads(owned: bool) -> void:
	remove_ads = owned
	entitlements["remove_ads"] = owned
	save_now()


## Record a completed level for interstitial frequency, and
## whether one was shown leaving it. Persists counters.
static func record_level_completed_for_ads(level_id: int,
		interstitial_shown: bool) -> void:
	ad_state = AdsLogicScript.ad_state_after_level(
			ad_state, interstitial_shown, level_id)
	save_now()


static func record_rewarded_earned() -> void:
	ad_state["total_rewarded"] = int(ad_state.get(
			"total_rewarded", 0)) + 1
	save_now()


static func now_unix() -> float:
	return Time.get_unix_time_from_system()


## Lives (task 3.3): starting an attempt consumes one life,
## winning refunds it. Disabled in config = unlimited.
static func try_consume_life() -> bool:
	var ok: bool = economy().consume_life_for_attempt(now_unix())
	if ok:
		save_now()
	return ok


static func refund_life() -> void:
	economy().refund_life_on_win(now_unix())
	save_now()


static func can_start_level() -> bool:
	return economy().can_start_level(now_unix())


## How many level files exist today (dynamic, task 3.2).
static func total_levels() -> int:
	if _total_levels < 0:
		var ids: Array[int] = \
				LevelLoaderScript.new().existing_level_ids()
		_total_levels = ids.size() if not ids.is_empty() \
				else UiLogicScript.TOTAL_LEVELS
	return _total_levels


static func is_unlocked(level_id: int) -> bool:
	return UiLogicScript.is_level_unlocked(
			level_id, highest_completed, total_levels())


static func stars_for(level_id: int) -> int:
	return UiLogicScript.stars_for_level(stars_by_level, level_id)


static func play_target() -> int:
	return UiLogicScript.play_target_level(
			highest_completed, total_levels())


static func get_setting(key: String) -> bool:
	return bool(settings.get(key, false))


static func set_setting(key: String, enabled: bool) -> void:
	settings[key] = enabled
	save_now()


static func get_string_setting(key: String,
		fallback: String = "") -> String:
	return String(settings.get(key, fallback))


static func set_string_setting(key: String, value: String) -> void:
	settings[key] = value
	save_now()


static func get_volume(key: String) -> float:
	return float(settings.get(key, 0.0))


static func set_volume(key: String, volume_db: float) -> void:
	settings[key] = clampf(volume_db, -40.0, 0.0)
	save_now()


## Call after direct economy mutations (booster spend/refund,
## shop purchases) so they persist too.
static func notify_economy_changed() -> void:
	save_now()


## Seed toggle state once from the live flags (AudioManager +
## config reduced motion) so the first screen shows the truth.
static func seed_settings(music_on: bool, sfx_on: bool,
		vibration_on: bool, reduced_motion: bool) -> void:
	if settings_seeded:
		return
	settings_seeded = true
	settings["music_on"] = music_on
	settings["sfx_on"] = sfx_on
	settings["vibration_on"] = vibration_on
	settings["reduced_motion"] = reduced_motion


## --- Persistence (task 3.4) ---

## Load the save once (screens call this on startup) and push
## settings into AudioManager when given. Safe to call again.
static func ensure_loaded(audio: Node = null) -> void:
	if not _loaded:
		load_save()
	apply_settings_to_audio(audio)


static func load_save(path: String = "user://save.json") -> String:
	_save_system = SaveSystemScript.new(path)
	_persistence_enabled = true
	var result: Dictionary = _save_system.load_data()
	last_load_source = str(result["source"])
	_apply_save_data(result["data"])
	_loaded = true
	settings_seeded = true
	return last_load_source


static func _apply_save_data(data: Dictionary) -> void:
	highest_completed = int(data.get("highest_completed", 0))
	stars_by_level = {}
	var raw_stars: Dictionary = data.get("stars_by_level", {})
	for key in raw_stars.keys():
		stars_by_level[int(key)] = int(raw_stars[key])
	settings = (data.get("settings", {}) as Dictionary).duplicate()
	remove_ads = bool(data.get("remove_ads", false))
	entitlements = {"remove_ads": remove_ads}
	var raw_ent: Variant = data.get("entitlements", {})
	if raw_ent is Dictionary:
		remove_ads = remove_ads \
				or bool(raw_ent.get("remove_ads", false))
		entitlements["remove_ads"] = remove_ads
	consent = ConsentLogicScript.sanitize(
			data.get("consent", {}))
	if _consent_service != null:
		_consent_service.set_choices(consent)
	ad_state = AdsLogicScript.default_ad_state()
	var raw_ad: Variant = data.get("ad_state", {})
	if raw_ad is Dictionary:
		for key in ad_state.keys():
			ad_state[key] = maxi(0, int(raw_ad.get(key, 0)))
	var eco: RefCounted = economy()
	eco.coins = int(data.get("coins", eco.coins))
	var raw_inventory: Dictionary = data.get("inventory", {})
	for booster in raw_inventory.keys():
		eco.inventory[booster] = int(raw_inventory[booster])
	eco.lives = clampi(int(data.get("lives", eco.max_lives)),
			0, eco.max_lives)
	eco.next_refill_at = float(data.get("next_refill_at", 0.0))
	eco.refresh_lives(now_unix())


static func collect_save_data() -> Dictionary:
	var eco: RefCounted = economy()
	var stars: Dictionary = {}
	for level_id in stars_by_level.keys():
		stars[str(level_id)] = int(stars_by_level[level_id])
	return {
		"version": SaveSystemScript.VERSION,
		"highest_completed": highest_completed,
		"stars_by_level": stars,
		"coins": eco.coins,
		"inventory": eco.inventory.duplicate(),
		"lives": eco.lives,
		"next_refill_at": eco.next_refill_at,
		"settings": settings.duplicate(),
		"remove_ads": remove_ads,
		"entitlements": entitlements.duplicate(),
		"ad_state": ad_state.duplicate(),
		"consent": consent.duplicate(),
	}


static func save_now() -> bool:
	if not _persistence_enabled or _save_system == null:
		return false
	return _save_system.save_data(collect_save_data())


static func apply_settings_to_audio(audio: Node) -> void:
	if audio == null:
		return
	audio.set_music_volume_db(get_volume("music_volume_db"))
	audio.set_sfx_volume_db(get_volume("sfx_volume_db"))
	audio.set_music_on(get_setting("music_on"))
	audio.set_sfx_on(get_setting("sfx_on"))
	audio.set_vibration_on(get_setting("vibration_on"))
	audio.set_reduced_motion(get_setting("reduced_motion"))


## Reset progress + economy to a fresh start (settings and
## remove-ads purchase are kept). Saves immediately.
static func reset_progress() -> void:
	highest_completed = 0
	stars_by_level = {}
	selected_level = 1
	pending_booster = ""
	ad_state = AdsLogicScript.default_ad_state()
	_economy = null
	economy() # re-seed starting coins/boosters/lives
	# entitlements/remove_ads + consent intentionally kept.
	save_now()


## Simulate an app restart for tests: drop in-memory state,
## reload from the same save path.
static func reload_from_disk() -> String:
	var path: String = _save_system.save_path \
			if _save_system != null else "user://save.json"
	highest_completed = 0
	stars_by_level = {}
	remove_ads = false
	entitlements = {"remove_ads": false}
	ad_state = AdsLogicScript.default_ad_state()
	consent = ConsentLogicScript.defaults()
	_economy = null
	_loaded = false
	return load_save(path)


## Tests / screenshot staging only. Disables persistence so
## staged state never overwrites the player's real save.
static func reset() -> void:
	highest_completed = 0
	stars_by_level = {}
	selected_level = 1
	settings = {
		"music_on": true,
		"sfx_on": true,
		"vibration_on": true,
		"reduced_motion": false,
		"aiming_mode": "crosshair",
		"color_blind": false,
		"music_volume_db": -8.0,
		"sfx_volume_db": 0.0,
	}
	settings_seeded = false
	remove_ads = false
	entitlements = {"remove_ads": false}
	ad_state = AdsLogicScript.default_ad_state()
	consent = ConsentLogicScript.defaults()
	_consent_service = null
	_analytics_service = null
	_crash_service = null
	_ads_service = null
	_billing_service = null
	_save_system = null
	_persistence_enabled = false
	# Marked loaded so ensure_loaded() in staged screens does
	# not overwrite staged state with the real save.
	_loaded = true
	last_load_source = ""
	_total_levels = -1
	_economy = null
	pending_booster = ""
