class_name AdsService
extends RefCounted
## Ads service interface (task 5.1): rewarded + interstitial
## behind one API, with three backends chosen at runtime:
##  1. Android plugin, if a known AdMob singleton is present
##     (Engine.has_singleton). Calls are guarded with has_method;
##     wiring the real plugin's exact signals is done when the
##     owner picks/installs one (docs/ADS_PURCHASES.md).
##  2. Desktop/test fake, ONLY while config ads.test_mode is
##     true. It simulates earned/skipped/failed outcomes and
##     every UI surface labels it "Test". It never runs in a
##     production config.
##  3. Unavailable (no plugin, not test mode, offline, no fill,
##     consent unresolved, or empty production unit id): offer
##     buttons hide and show_* reports failure with NO reward.
##
## Rules (core AdsLogic): rewarded only by player choice;
## reward only on earned; interstitial never during a level,
## none before level 20, max 1 per 3 levels, remove_ads kills
## interstitials only.

signal rewarded_finished(placement: String, earned: bool)
signal interstitial_finished(shown: bool)

const AdsLogicScript := preload("res://scripts/core/ads_logic.gd")
const ConsentServiceScript := preload(
		"res://scripts/services/consent_service.gd")
## Known Godot AdMob plugin singleton names (checked in order).
const PLUGIN_SINGLETONS: Array[String] = [
	"AdMob", "GodotAdMob", "PoingAdMob", "Admob",
]

var _config: Dictionary
var _consent: RefCounted
var _plugin: Object
## Injectable for tests / offline simulation. On device the
## plugin's own load state is the truth; these mirror it.
var online: bool = true
var rewarded_filled: bool = true
var interstitial_filled: bool = true
## Fake outcome for the next fake rewarded ad:
## "earned" | "skipped" | "failed".
var fake_rewarded_outcome: String = "earned"
var fake_interstitial_outcome: String = "shown" # or "failed"


func _init(config: Dictionary = {},
		consent: RefCounted = null) -> void:
	_config = config
	_consent = consent if consent != null \
			else ConsentServiceScript.new(config)
	_plugin = _detect_plugin()


static func _detect_plugin() -> Object:
	for singleton_name in PLUGIN_SINGLETONS:
		if Engine.has_singleton(singleton_name):
			return Engine.get_singleton(singleton_name)
	return null


func consent() -> RefCounted:
	return _consent


func is_test_mode() -> bool:
	return AdsLogicScript.is_test_mode(_config)


## True when the fake backend is what would serve ads. UI must
## label offers "Test" whenever this is true.
func is_fake_backend() -> bool:
	return _plugin == null and is_test_mode()


func has_plugin() -> bool:
	return _plugin != null


func _backend_ready(kind: String) -> bool:
	if not online or not _consent.can_request_ads():
		return false
	if AdsLogicScript.unit_id(_config, kind) == "":
		return false # production id not filled in by owner yet
	if _plugin != null:
		return true
	return is_test_mode() # fake only in test mode


func is_rewarded_available() -> bool:
	return rewarded_filled and _backend_ready("rewarded")


func is_interstitial_available() -> bool:
	return interstitial_filled and _backend_ready("interstitial")


## Show a rewarded ad the PLAYER chose to watch. Callback gets
## {ok, earned, placement, reason, test_mode}. earned=false
## (skipped/failed/unavailable) must grant NOTHING.
func show_rewarded(placement: String,
		callback: Callable = Callable()) -> void:
	var result: Dictionary = {
		"ok": false, "earned": false, "placement": placement,
		"reason": "", "test_mode": is_fake_backend(),
	}
	if not AdsLogicScript.PLACEMENTS.has(placement):
		result["reason"] = "unknown_placement"
	elif not is_rewarded_available():
		result["reason"] = "unavailable"
	elif _plugin != null:
		result = _show_rewarded_via_plugin(placement, result)
	else:
		# Fake backend (test mode only, checked above).
		match fake_rewarded_outcome:
			"earned":
				result["ok"] = true
				result["earned"] = true
			"skipped":
				result["ok"] = true
				result["reason"] = "skipped"
			_:
				result["reason"] = "failed"
	rewarded_finished.emit(placement, bool(result["earned"]))
	if callback.is_valid():
		callback.call(result)


## Guarded plugin stub: without the owner's chosen plugin
## installed and its signals wired, this honestly reports
## unavailable instead of pretending an ad played. When the
## plugin lands, load/show here and map its reward callback to
## earned=true (see docs/ADS_PURCHASES.md).
func _show_rewarded_via_plugin(placement: String,
		result: Dictionary) -> Dictionary:
	if _plugin.has_method("show_rewarded_ad"):
		_plugin.call("show_rewarded_ad",
				AdsLogicScript.unit_id(_config, "rewarded"))
		result["reason"] = "plugin_callback_not_wired"
	else:
		result["reason"] = "plugin_missing_method"
	result["placement"] = placement
	return result


## Ask the rules (AdsLogic) and, if allowed, show an
## interstitial between levels. Callback gets
## {shown, reason, test_mode}. Counters are the caller's job
## (ProgressStore persists them); a failed show must not reset
## the frequency counter.
func maybe_show_interstitial(context: Dictionary,
		callback: Callable = Callable()) -> void:
	var ctx: Dictionary = context.duplicate()
	ctx["ad_available"] = is_interstitial_available()
	var decision: Dictionary = \
			AdsLogicScript.interstitial_decision(ctx, _config)
	var result: Dictionary = {
		"shown": false, "reason": str(decision["reason"]),
		"test_mode": is_fake_backend(),
	}
	if bool(decision["show"]):
		if _plugin != null:
			if _plugin.has_method("show_interstitial_ad"):
				_plugin.call("show_interstitial_ad",
						AdsLogicScript.unit_id(
								_config, "interstitial"))
				result["reason"] = "plugin_callback_not_wired"
			else:
				result["reason"] = "plugin_missing_method"
		elif fake_interstitial_outcome == "shown":
			result["shown"] = true
			result["reason"] = ""
		else:
			result["reason"] = "failed"
	interstitial_finished.emit(bool(result["shown"]))
	if callback.is_valid():
		callback.call(result)
