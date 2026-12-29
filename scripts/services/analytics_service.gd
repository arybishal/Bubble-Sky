class_name AnalyticsService
extends RefCounted
## Analytics interface (task 5.2). No real account, no data
## sent: backends are (1) Android plugin singleton stub
## (guarded; honestly reports not wired until the owner
## installs e.g. Firebase and maps calls), (2) desktop fake
## keeping a bounded local ring log (memory + optional
## user:// file) for development. Every event passes the
## AnalyticsLogic allowlist (privacy-safe params only) and
## the consent gate: analytics opt-in off = nothing recorded.

signal event_logged(event: Dictionary)

const AnalyticsLogicScript := preload(
		"res://scripts/core/analytics_logic.gd")
const ConsentLogicScript := preload(
		"res://scripts/core/consent_logic.gd")
const PLUGIN_SINGLETONS: Array[String] = [
	"FirebaseAnalytics", "GodotFirebaseAnalytics",
	"GameAnalytics",
]
const MAX_LOCAL_EVENTS: int = 200

var _config: Dictionary
var _consent: RefCounted # ConsentService or null
var _plugin: Object
var _local_log: Array[Dictionary] = []
var dropped_count: int = 0 # gated / unknown events


func _init(config: Dictionary = {},
		consent: RefCounted = null) -> void:
	_config = config
	_consent = consent
	_plugin = _detect_plugin()


static func _detect_plugin() -> Object:
	for singleton_name in PLUGIN_SINGLETONS:
		if Engine.has_singleton(singleton_name):
			return Engine.get_singleton(singleton_name)
	return null


func set_consent(consent: RefCounted) -> void:
	_consent = consent


func has_plugin() -> bool:
	return _plugin != null


func is_enabled() -> bool:
	if _consent != null and _consent.has_method(
			"analytics_allowed"):
		return bool(_consent.analytics_allowed())
	return false # no consent wired = off, never assume


## Log an allowlisted event. Returns true only if recorded.
## Unknown events and consent-off calls record nothing.
func log_event(event_name: String,
		params: Dictionary = {}) -> bool:
	if not is_enabled() \
			or not AnalyticsLogicScript.is_event_allowed(
					event_name):
		dropped_count += 1
		return false
	var event: Dictionary = AnalyticsLogicScript.make_event(
			event_name, params,
			Time.get_unix_time_from_system())
	if _plugin != null and _plugin.has_method("log_event"):
		# Stub: owner wires the real plugin signature here.
		_plugin.call("log_event", event_name, event["params"])
	_local_log.append(event)
	while _local_log.size() > MAX_LOCAL_EVENTS:
		_local_log.pop_front()
	event_logged.emit(event)
	return true


func local_log() -> Array[Dictionary]:
	return _local_log.duplicate()


func clear_local_log() -> void:
	_local_log.clear()


## --- Convenience funnel events (params stay allowlisted) ---

func level_start(level_id: int, world: int, goal: String,
		source: String = "play") -> bool:
	return log_event("level_start", {
		"level_id": level_id, "world": world, "goal": goal,
		"attempt_source": source})


func level_win(level_id: int, world: int, goal: String,
		score: int, stars: int, shots_used: int,
		shots_allowed: int) -> bool:
	return log_event("level_win", {
		"level_id": level_id, "world": world, "goal": goal,
		"score": score, "stars": stars,
		"shots_used": shots_used,
		"shots_allowed": shots_allowed})


func level_lose(level_id: int, world: int, goal: String,
		score: int, reason: String, shots_used: int) -> bool:
	return log_event("level_lose", {
		"level_id": level_id, "world": world, "goal": goal,
		"score": score, "reason": reason,
		"shots_used": shots_used})


func booster_used(booster: String, level_id: int,
		paid_with: String) -> bool:
	return log_event("booster_used", {
		"booster": booster, "level_id": level_id,
		"paid_with": paid_with})


func ad_event(kind: String, placement: String,
		extra: Dictionary = {}) -> bool:
	var params: Dictionary = {"placement": placement}
	params.merge(extra)
	return log_event(kind, params)


func purchase_event(kind: String, product: String,
		test_mode: bool, reason: String = "") -> bool:
	var params: Dictionary = {
		"product": product, "test_mode": test_mode}
	if reason != "":
		params["reason"] = reason
	return log_event(kind, params)
