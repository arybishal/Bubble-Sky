class_name CrashService
extends RefCounted
## Crash/error reporting interface (task 5.2). Always keeps a
## small LOCAL ring log on device (injectable path for tests);
## upload is opt-in only and currently a stub: no account, no
## network, upload_pending() honestly reports why nothing was
## sent. Android plugin singleton detection is guarded; the
## owner wires e.g. Crashlytics when they create the account.
## Entries are sanitized: no PII keys, short messages.

const AnalyticsLogicScript := preload(
		"res://scripts/core/analytics_logic.gd")
const PLUGIN_SINGLETONS: Array[String] = [
	"FirebaseCrashlytics", "GodotCrashlytics", "Crashlytics",
]
const MAX_ENTRIES: int = 50
const MAX_MESSAGE: int = 300
const DEFAULT_LOG_PATH: String = "user://crash_local.log"

var _consent: RefCounted
var _plugin: Object
var log_path: String
var _entries: Array[Dictionary] = []


func _init(config: Dictionary = {},
		consent: RefCounted = null,
		path: String = DEFAULT_LOG_PATH) -> void:
	_consent = consent
	log_path = path
	_plugin = _detect_plugin()
	_load_local()


static func _detect_plugin() -> Object:
	for singleton_name in PLUGIN_SINGLETONS:
		if Engine.has_singleton(singleton_name):
			return Engine.get_singleton(singleton_name)
	return null


func set_consent(consent: RefCounted) -> void:
	_consent = consent


func has_plugin() -> bool:
	return _plugin != null


func upload_allowed() -> bool:
	if _consent != null and _consent.has_method(
			"crash_upload_allowed"):
		return bool(_consent.crash_upload_allowed())
	return false


## Record locally (always; stays on device). Context passes
## the same forbidden-key filter as analytics.
func record_error(message: String,
		context: Dictionary = {}) -> Dictionary:
	var clean_context: Dictionary = {}
	for key_variant in context.keys():
		var key: String = str(key_variant)
		if AnalyticsLogicScript.is_key_forbidden(key):
			continue
		var value: Variant = context[key_variant]
		if value is String:
			clean_context[key] = value.left(80)
		elif value is int or value is float or value is bool:
			clean_context[key] = value
	var entry: Dictionary = {
		"timestamp": Time.get_unix_time_from_system(),
		"message": message.left(MAX_MESSAGE),
		"context": clean_context,
		"uploaded": false,
	}
	_entries.append(entry)
	while _entries.size() > MAX_ENTRIES:
		_entries.pop_front()
	_save_local()
	return entry


func entries() -> Array[Dictionary]:
	return _entries.duplicate()


func pending_count() -> int:
	var count: int = 0
	for entry in _entries:
		if not bool(entry.get("uploaded", false)):
			count += 1
	return count


## Opt-in upload stub: never sends anything in this build.
## Returns {ok:false, reason, pending} so callers/UI stay
## honest; owner replaces with the real provider call.
func upload_pending() -> Dictionary:
	if not upload_allowed():
		return {"ok": false, "reason": "not_opted_in",
				"pending": pending_count()}
	if _plugin == null:
		return {"ok": false,
				"reason": "no_crash_provider_configured",
				"pending": pending_count()}
	return {"ok": false, "reason": "plugin_callback_not_wired",
			"pending": pending_count()}


func clear_local() -> void:
	_entries.clear()
	_save_local()


func _load_local() -> void:
	_entries.clear()
	if not FileAccess.file_exists(log_path):
		return
	var json := JSON.new()
	if json.parse(FileAccess.get_file_as_string(log_path)) != OK:
		return # corrupt local log: start fresh, never crash
	if json.data is Array:
		for item in json.data:
			if item is Dictionary:
				_entries.append(item)
	while _entries.size() > MAX_ENTRIES:
		_entries.pop_front()


func _save_local() -> void:
	var dir: String = log_path.get_base_dir()
	if dir != "":
		DirAccess.make_dir_recursive_absolute(
				ProjectSettings.globalize_path(dir))
	var file := FileAccess.open(log_path, FileAccess.WRITE)
	if file != null:
		file.store_string(JSON.stringify(_entries))
		file.close()
