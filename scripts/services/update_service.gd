class_name UpdateService
extends Node
## GitHub Releases updater (owner add-on, task 5.4 prep).
## Check: GET api.github.com/repos/arybishal/Bubble-Sky/
## releases/latest. Download: the Bubble-Sky_V*.apk asset to
## user://updates/ with progress. Install: Android installer
## intent via the "BubbleSkyInstaller" plugin singleton when
## present (FileProvider-based; see docs/RELEASE_5.4.md),
## else OS.shell_open fallback on the downloaded file.
## Requires INTERNET + REQUEST_INSTALL_PACKAGES permissions
## (export_presets.cfg). Never installs silently: Android
## always shows its own install confirmation.

signal check_finished(result: Dictionary)
signal download_progress(fraction: float)
signal download_finished(ok: bool, path: String, message: String)

const UpdateLogicScript := preload("res://scripts/core/update_logic.gd")
const STATE_PATH: String = "user://update_state.json"
const DOWNLOAD_DIR: String = "user://updates"

var _check_http: HTTPRequest
var _download_http: HTTPRequest
var _downloading: bool = false
var _download_path: String = ""


func _ready() -> void:
	_check_http = HTTPRequest.new()
	_check_http.timeout = 20.0
	add_child(_check_http)
	_check_http.request_completed.connect(_on_check_completed)
	_download_http = HTTPRequest.new()
	_download_http.timeout = 600.0
	add_child(_download_http)
	_download_http.request_completed.connect(_on_download_completed)


func _process(_delta: float) -> void:
	if _downloading and _download_http != null:
		var total: int = _download_http.get_body_size()
		if total > 0:
			download_progress.emit(clampf(
				float(_download_http.get_downloaded_bytes())
				/ float(total), 0.0, 1.0))


static func last_auto_check() -> float:
	if not FileAccess.file_exists(STATE_PATH):
		return 0.0
	var parsed: Variant = JSON.parse_string(
			FileAccess.get_file_as_string(STATE_PATH))
	if typeof(parsed) == TYPE_DICTIONARY:
		return float((parsed as Dictionary).get("last_check", 0.0))
	return 0.0


static func _save_last_check() -> void:
	var file := FileAccess.open(STATE_PATH, FileAccess.WRITE)
	if file != null:
		file.store_string(JSON.stringify(
				{"last_check": Time.get_unix_time_from_system()}))


## manual=true bypasses the 6 h auto-check throttle.
func check_for_updates(current_version: String,
		manual: bool = false) -> void:
	if not manual and not UpdateLogicScript.should_auto_check(
			last_auto_check(), Time.get_unix_time_from_system()):
		check_finished.emit({"status": "throttled"})
		return
	_save_last_check()
	var headers: PackedStringArray = [
		"Accept: application/vnd.github+json",
		"User-Agent: BubbleSky-Android",
	]
	var err: Error = _check_http.request(
			UpdateLogicScript.LATEST_RELEASE_URL, headers)
	if err != OK:
		check_finished.emit({"status": "error",
				"message": "Could not start update check."})


func _on_check_completed(result: int, response_code: int,
		_headers: PackedStringArray, body: PackedByteArray) -> void:
	if result != HTTPRequest.RESULT_SUCCESS or response_code != 200:
		check_finished.emit({"status": "error",
				"message": "Update check failed (offline?)."})
		return
	var parsed: Variant = JSON.parse_string(body.get_string_from_utf8())
	if typeof(parsed) != TYPE_DICTIONARY:
		check_finished.emit({"status": "error",
				"message": "Unexpected update response."})
		return
	var current: String = String(ProjectSettings.get_setting(
			"application/config/version", "0.0.0"))
	var info: Dictionary = UpdateLogicScript.evaluate_release(
			parsed, current)
	info["status"] = "ok"
	info["current_version"] = current
	check_finished.emit(info)


func download_apk(url: String, file_name: String) -> void:
	if _downloading:
		return
	if not UpdateLogicScript.is_trusted_download_url(url):
		download_finished.emit(false, "", "Untrusted download URL.")
		return
	DirAccess.make_dir_recursive_absolute(
			ProjectSettings.globalize_path(DOWNLOAD_DIR))
	_download_path = DOWNLOAD_DIR + "/" + file_name.get_file()
	_download_http.download_file = _download_path
	_downloading = true
	var err: Error = _download_http.request(url, [
			"User-Agent: BubbleSky-Android"])
	if err != OK:
		_downloading = false
		download_finished.emit(false, "", "Could not start download.")


func _on_download_completed(result: int, response_code: int,
		_headers: PackedStringArray, _body: PackedByteArray) -> void:
	_downloading = false
	if result != HTTPRequest.RESULT_SUCCESS or response_code != 200:
		download_finished.emit(false, "",
				"Download failed. Check connection and retry.")
		return
	download_progress.emit(1.0)
	download_finished.emit(true, _download_path, "Downloaded.")


## Launch the Android package installer for a downloaded APK.
## Returns a message for the UI. Android asks the user to
## confirm, and may first ask to allow installs from this app.
func install_apk(path: String) -> String:
	var absolute: String = ProjectSettings.globalize_path(path)
	if Engine.has_singleton("BubbleSkyInstaller"):
		var installer: Object = Engine.get_singleton("BubbleSkyInstaller")
		if installer.has_method("install_apk"):
			installer.call("install_apk", absolute)
			return "Opening installer..."
	# Fallback: hand the file to the OS. On Android this opens
	# the package installer when a viewer is registered; if it
	# does not, the file stays in the app updates folder and
	# the plugin route in docs/RELEASE_5.4.md is needed.
	var err: Error = OS.shell_open(absolute)
	if err == OK:
		return "Opening installer... If nothing happens, " \
				+ "allow installs from Bubble Sky in Android settings."
	return "Could not open installer. APK saved at: " + absolute
