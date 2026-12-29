class_name ConsentLogic
extends RefCounted
## Pure consent rules (task 5.2). A choice is three separate
## opt-ins; declining any/all keeps the game fully playable.
## Personalized ads off = non-personalized ads only.
## Analytics off = no analytics events recorded/sent.
## Crash reports off = local ring log only, never uploaded.
## No choice yet (decided=false) = production ads blocked,
## analytics/crash upload off, first-launch prompt required.
## Re-prompt when the policy version increases.

const POLICY_VERSION: int = 1
const KEYS: Array[String] = [
	"personalized_ads", "analytics", "crash_reports",
]


static func defaults() -> Dictionary:
	return {
		"decided": false,
		"personalized_ads": false,
		"analytics": false,
		"crash_reports": false,
		"policy_version": 0,
		"decided_at": 0.0,
	}


static func sanitize(raw: Variant) -> Dictionary:
	var out: Dictionary = defaults()
	if not (raw is Dictionary):
		return out
	var src: Dictionary = raw
	out["decided"] = bool(src.get("decided", false))
	for key in KEYS:
		out[key] = bool(src.get(key, false)) \
				and bool(out["decided"])
	out["policy_version"] = clampi(
			int(src.get("policy_version", 0)), 0, 999)
	out["decided_at"] = maxf(0.0,
			float(src.get("decided_at", 0.0)))
	if not bool(out["decided"]):
		out["policy_version"] = 0
		out["decided_at"] = 0.0
	return out


## Record an explicit player choice at a unix timestamp.
static func make_choice(personalized_ads: bool,
		analytics: bool, crash_reports: bool,
		decided_at: float) -> Dictionary:
	return {
		"decided": true,
		"personalized_ads": personalized_ads,
		"analytics": analytics,
		"crash_reports": crash_reports,
		"policy_version": POLICY_VERSION,
		"decided_at": maxf(0.0, decided_at),
	}


static func accept_all(decided_at: float) -> Dictionary:
	return make_choice(true, true, true, decided_at)


static func decline_all(decided_at: float) -> Dictionary:
	return make_choice(false, false, false, decided_at)


static func needs_prompt(raw: Variant) -> bool:
	var consent: Dictionary = sanitize(raw)
	return not bool(consent["decided"]) \
			or int(consent["policy_version"]) < POLICY_VERSION


## Ads may be requested (non-personalized if declined) only
## after a decision; before that production ads stay blocked.
static func can_request_ads(raw: Variant) -> bool:
	return bool(sanitize(raw)["decided"])


static func personalized_ads_allowed(raw: Variant) -> bool:
	var consent: Dictionary = sanitize(raw)
	return bool(consent["decided"]) \
			and bool(consent["personalized_ads"])


static func analytics_allowed(raw: Variant) -> bool:
	var consent: Dictionary = sanitize(raw)
	return bool(consent["decided"]) \
			and bool(consent["analytics"])


static func crash_upload_allowed(raw: Variant) -> bool:
	var consent: Dictionary = sanitize(raw)
	return bool(consent["decided"]) \
			and bool(consent["crash_reports"])


## Legacy status string for the 5.1 AdsService gate.
static func status(raw: Variant) -> String:
	var consent: Dictionary = sanitize(raw)
	if not bool(consent["decided"]):
		return "unknown"
	return "granted" if bool(consent["personalized_ads"]) \
			else "denied"
