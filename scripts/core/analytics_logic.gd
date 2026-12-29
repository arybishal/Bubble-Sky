class_name AnalyticsLogic
extends RefCounted
## Pure analytics event rules (task 5.2): an allowlist of
## events and per-event parameters, privacy-safe by design.
## Anything not allowlisted is dropped, so PII / device ids
## can never leak through a call site by accident. Values
## are clamped; strings are short enum-like tokens only.

const MAX_STRING: int = 40
const MAX_NUMBER: float = 1000000.0

const EVENTS: Dictionary = {
	"level_start": ["level_id", "world", "goal",
		"attempt_source"],
	"level_win": ["level_id", "world", "goal", "score",
		"stars", "shots_used", "shots_allowed"],
	"level_lose": ["level_id", "world", "goal", "score",
		"reason", "shots_used"],
	"booster_used": ["booster", "level_id", "paid_with"],
	"booster_purchased": ["booster", "quantity",
		"paid_with"],
	"ad_offer_shown": ["placement", "ad_type"],
	"ad_shown": ["placement", "ad_type", "test_mode"],
	"ad_reward_earned": ["placement", "reward_amount"],
	"ad_failed": ["placement", "ad_type", "reason"],
	"purchase_started": ["product", "test_mode"],
	"purchase_completed": ["product", "test_mode"],
	"purchase_failed": ["product", "reason", "test_mode"],
	"purchase_restored": ["product"],
	"consent_decided": ["personalized_ads", "analytics",
		"crash_reports", "policy_version"],
	"app_open": ["app_version", "consent_decided"],
}

## Defence in depth: even allowlisted-looking keys with these
## fragments are dropped (no PII, no identifiers, no location).
const FORBIDDEN_FRAGMENTS: Array[String] = [
	"email", "name", "phone", "device", "advertis", "imei",
	"serial", "user_id", "account", "ip", "location",
	"latitude", "longitude", "address", "token", "password",
]


static func is_event_allowed(event_name: String) -> bool:
	return EVENTS.has(event_name)


static func is_key_forbidden(key: String) -> bool:
	var lowered: String = key.to_lower()
	for fragment in FORBIDDEN_FRAGMENTS:
		if lowered.contains(fragment):
			return true
	return false


## Returns {} for an unknown event; otherwise only the
## allowlisted, sanitized parameters.
static func sanitize_params(event_name: String,
		params: Dictionary) -> Dictionary:
	if not EVENTS.has(event_name):
		return {}
	var allowed: Array = EVENTS[event_name]
	var out: Dictionary = {}
	for key_variant in params.keys():
		var key: String = str(key_variant)
		if not allowed.has(key) or is_key_forbidden(key):
			continue
		var value: Variant = params[key_variant]
		if value is bool:
			out[key] = value
		elif value is int:
			out[key] = clampi(value,
					-int(MAX_NUMBER), int(MAX_NUMBER))
		elif value is float:
			out[key] = clampf(value, -MAX_NUMBER, MAX_NUMBER)
		elif value is String:
			# Enum-like tokens only: strip anything that could
			# carry free text / PII (spaces, @, long strings).
			var token: String = value.strip_edges()
			if token.length() > MAX_STRING \
					or token.contains(" ") \
					or token.contains("@"):
				continue
			out[key] = token
		# Dictionaries/arrays/objects are never sent.
	return out


static func make_event(event_name: String,
		params: Dictionary, timestamp: float) -> Dictionary:
	return {
		"name": event_name,
		"params": sanitize_params(event_name, params),
		"timestamp": maxf(0.0, timestamp),
	}
