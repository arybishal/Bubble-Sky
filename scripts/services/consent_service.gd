class_name ConsentService
extends RefCounted
## Consent (task 5.2, replacing the 5.1 placeholder hook).
## Holds the player's three opt-ins (personalized ads /
## analytics / crash reports) via pure ConsentLogic rules.
## ProgressStore persists them in the save (v3) and restores
## them here on load; the Home consent popup + Settings write
## through set_choices(). AdsService gates on
## can_request_ads(): production ads blocked until decided,
## then non-personalized unless personalized was opted in.
## Test mode (sample units / desktop fake, collects nothing)
## may run before a decision; UI labels it Test.

signal consent_resolved(status: String)
signal choices_changed(choices: Dictionary)

const ConsentLogicScript := preload(
		"res://scripts/core/consent_logic.gd")

const STATUS_UNKNOWN: String = "unknown"
const STATUS_GRANTED: String = "granted"
const STATUS_DENIED: String = "denied"
const STATUS_NOT_REQUIRED: String = "not_required"

var status: String = STATUS_UNKNOWN
var _choices: Dictionary = ConsentLogicScript.defaults()
var _test_mode: bool = false
var _required: bool = true


func _init(config: Dictionary = {}) -> void:
	var ads: Variant = config.get("ads", {})
	if ads is Dictionary:
		_test_mode = bool(ads.get("test_mode", false))
	var consent: Variant = config.get("consent", {})
	if consent is Dictionary:
		_required = bool(consent.get(
				"required_before_production_ads", true))


func choices() -> Dictionary:
	return _choices.duplicate()


func needs_prompt() -> bool:
	return ConsentLogicScript.needs_prompt(_choices)


func is_decided() -> bool:
	return bool(_choices.get("decided", false))


func personalized_ads_allowed() -> bool:
	return ConsentLogicScript.personalized_ads_allowed(_choices)


func analytics_allowed() -> bool:
	return ConsentLogicScript.analytics_allowed(_choices)


func crash_upload_allowed() -> bool:
	return ConsentLogicScript.crash_upload_allowed(_choices)


## May the ads service request/show an ad right now?
## Decided (even decline-all) = yes, non-personalized unless
## opted in. Undecided production = no.
func can_request_ads() -> bool:
	if _test_mode or not _required:
		return true
	return ConsentLogicScript.can_request_ads(_choices)


func is_test_mode() -> bool:
	return _test_mode


## Apply an explicit player choice (popup / settings /
## restored save). Emits signals; persistence is the caller's
## job (ProgressStore.set_consent).
func set_choices(new_choices: Dictionary) -> void:
	_choices = ConsentLogicScript.sanitize(new_choices)
	status = ConsentLogicScript.status(_choices)
	choices_changed.emit(choices())
	consent_resolved.emit(status)


## Legacy 5.1 API: a bare status maps to a decided choice
## (granted = personalized on, denied = all off,
## not_required = decided with personalization off).
func set_status(new_status: String) -> void:
	match new_status:
		STATUS_GRANTED:
			set_choices(ConsentLogicScript.make_choice(
					true, false, false,
					Time.get_unix_time_from_system()))
		STATUS_DENIED, STATUS_NOT_REQUIRED:
			set_choices(ConsentLogicScript.decline_all(
					Time.get_unix_time_from_system()))
			if new_status == STATUS_NOT_REQUIRED:
				status = STATUS_NOT_REQUIRED
		STATUS_UNKNOWN:
			_choices = ConsentLogicScript.defaults()
			status = STATUS_UNKNOWN
			choices_changed.emit(choices())
			consent_resolved.emit(status)


## Report current consent state. The form itself is the Home
## popup (first launch) / Settings; a future Google UMP
## plugin would be invoked here and mapped to set_choices().
func request_consent(callback: Callable = Callable()) -> void:
	if callback.is_valid():
		callback.call({
			"status": status,
			"can_request_ads": can_request_ads(),
			"personalized_ads": personalized_ads_allowed(),
			"needs_prompt": needs_prompt(),
			"test_mode": _test_mode,
		})
