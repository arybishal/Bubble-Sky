class_name SaveSystem
extends RefCounted
## Persistent save (task 3.4): user://save.json written via
## temp file + rename, one backup kept, version migration.
## Paths are injectable so headless tests use temp files and
## never touch the player's real save. Loading NEVER crashes:
## corrupt main file falls back to the backup, corrupt backup
## falls back to defaults.
##
## Save format v3 (task 5.2; v2 = same minus consent,
## v1 = also minus entitlements / ad_state, migrated):
## {
##   "version": 1,
##   "highest_completed": int,
##   "stars_by_level": {"1": 3, ...},
##   "coins": int,
##   "inventory": {"rainbow": n, "bomb": n, ...},
##   "lives": int, "next_refill_at": float (unix, 0 = none),
##   "settings": {music_on, sfx_on, vibration_on,
##     reduced_motion, music_volume_db, sfx_volume_db},
##   "remove_ads": bool (kept in sync with entitlements),
##   "entitlements": {"remove_ads": bool},
##   "ad_state": {levels_since_interstitial, total_interstitials,
##     total_rewarded, last_interstitial_level},
##   "consent": {decided, personalized_ads, analytics,
##     crash_reports, policy_version, decided_at}
## }
## v0/v1 = older/partial data: missing keys are filled from
## defaults; a v1 top-level remove_ads migrates into
## entitlements.

const VERSION: int = 3
const DEFAULT_SAVE_PATH: String = "user://save.json"
const BOOSTERS: Array[String] = [
	"rainbow", "bomb", "fireball", "extra_5_shots",
]
const VOLUME_MIN_DB: float = -40.0
const VOLUME_MAX_DB: float = 0.0
const ConsentLogicScript := preload(
		"res://scripts/core/consent_logic.gd")

var save_path: String
var backup_path: String
var temp_path: String


func _init(path: String = DEFAULT_SAVE_PATH) -> void:
	save_path = path
	backup_path = path + ".bak"
	temp_path = path + ".tmp"


static func defaults() -> Dictionary:
	return {
		"version": VERSION,
		"highest_completed": 0,
		"stars_by_level": {},
		"coins": 500,
		"inventory": {
			"rainbow": 2, "bomb": 2,
			"fireball": 2, "extra_5_shots": 2,
		},
		"lives": 5,
		"next_refill_at": 0.0,
		"settings": {
			"music_on": true,
			"sfx_on": true,
			"vibration_on": true,
			"reduced_motion": false,
			"music_volume_db": -8.0,
			"sfx_volume_db": 0.0,
		},
		"remove_ads": false,
		"entitlements": {"remove_ads": false},
		"ad_state": {
			"levels_since_interstitial": 0,
			"total_interstitials": 0,
			"total_rewarded": 0,
			"last_interstitial_level": 0,
		},
		"consent": ConsentLogicScript.defaults(),
	}


## Fill missing keys, clamp every value into a sane range and
## stamp the current version. Any input shape is accepted;
## unknown keys are dropped. This is also the v0 -> v1
## migration: old/partial data gains the new fields.
static func sanitize(raw: Variant) -> Dictionary:
	var data: Dictionary = defaults()
	if not (raw is Dictionary):
		return data
	var src: Dictionary = raw
	data["highest_completed"] = maxi(0,
			int(src.get("highest_completed", 0)))
	var stars: Dictionary = {}
	var raw_stars: Variant = src.get("stars_by_level", {})
	if raw_stars is Dictionary:
		for key in raw_stars.keys():
			var level_id: int = int(key)
			var value: int = clampi(int(raw_stars[key]), 0, 3)
			if level_id > 0 and value > 0:
				stars[str(level_id)] = value
	data["stars_by_level"] = stars
	data["coins"] = maxi(0, int(src.get("coins", data["coins"])))
	var inventory: Dictionary = data["inventory"]
	var raw_inventory: Variant = src.get("inventory", {})
	if raw_inventory is Dictionary:
		for booster in BOOSTERS:
			if raw_inventory.has(booster):
				inventory[booster] = maxi(0,
						int(raw_inventory[booster]))
	data["inventory"] = inventory
	data["lives"] = clampi(int(src.get("lives", data["lives"])),
			0, 99)
	data["next_refill_at"] = maxf(0.0,
			float(src.get("next_refill_at", 0.0)))
	var settings: Dictionary = data["settings"]
	var raw_settings: Variant = src.get("settings", {})
	if raw_settings is Dictionary:
		for key in ["music_on", "sfx_on", "vibration_on",
				"reduced_motion"]:
			if raw_settings.has(key):
				settings[key] = bool(raw_settings[key])
		for key in ["music_volume_db", "sfx_volume_db"]:
			if raw_settings.has(key):
				settings[key] = clampf(
						float(raw_settings[key]),
						VOLUME_MIN_DB, VOLUME_MAX_DB)
	data["settings"] = settings
	# Entitlements (5.1): v1 stored remove_ads at top level;
	# either source counts, output keeps both in sync.
	var entitlements: Dictionary = data["entitlements"]
	var raw_ent: Variant = src.get("entitlements", {})
	var remove_ads_owned: bool = bool(src.get("remove_ads", false))
	if raw_ent is Dictionary:
		remove_ads_owned = remove_ads_owned \
				or bool(raw_ent.get("remove_ads", false))
	entitlements["remove_ads"] = remove_ads_owned
	data["entitlements"] = entitlements
	data["remove_ads"] = remove_ads_owned
	var ad_state: Dictionary = data["ad_state"]
	var raw_ad: Variant = src.get("ad_state", {})
	if raw_ad is Dictionary:
		for key in ad_state.keys():
			if raw_ad.has(key):
				ad_state[key] = maxi(0, int(raw_ad[key]))
	data["ad_state"] = ad_state
	# Consent (5.2): v2 saves have none -> undecided, so the
	# first-launch prompt shows once after updating.
	data["consent"] = ConsentLogicScript.sanitize(
			src.get("consent", {}))
	data["version"] = VERSION
	return data


## Load and sanitize. Returns {data, source} where source is
## "save", "backup" or "defaults" so callers/tests can tell
## whether recovery happened.
func load_data() -> Dictionary:
	var from_save: Variant = _read_json(save_path)
	if from_save is Dictionary:
		return {"data": sanitize(from_save), "source": "save"}
	var from_backup: Variant = _read_json(backup_path)
	if from_backup is Dictionary:
		return {"data": sanitize(from_backup),
				"source": "backup"}
	return {"data": defaults(), "source": "defaults"}


## Atomic-ish write: serialize to temp, verify it parses,
## rotate the current save into the single backup slot, then
## rename temp into place. On failure the previous save (now
## the backup) is restored if possible. Returns success.
func save_data(raw: Dictionary) -> bool:
	var data: Dictionary = sanitize(raw)
	var dir: String = save_path.get_base_dir()
	if dir != "":
		DirAccess.make_dir_recursive_absolute(
				ProjectSettings.globalize_path(dir))
	var file := FileAccess.open(temp_path, FileAccess.WRITE)
	if file == null:
		return false
	file.store_string(JSON.stringify(data, "\t"))
	file.close()
	if not (_read_json(temp_path) is Dictionary):
		DirAccess.remove_absolute(
				ProjectSettings.globalize_path(temp_path))
		return false
	var save_abs: String = ProjectSettings.globalize_path(save_path)
	var backup_abs: String = \
			ProjectSettings.globalize_path(backup_path)
	var temp_abs: String = ProjectSettings.globalize_path(temp_path)
	if FileAccess.file_exists(save_path):
		if FileAccess.file_exists(backup_path):
			DirAccess.remove_absolute(backup_abs)
		if DirAccess.rename_absolute(save_abs, backup_abs) != OK:
			DirAccess.remove_absolute(temp_abs)
			return false
	if DirAccess.rename_absolute(temp_abs, save_abs) != OK:
		# Restore the previous save from backup.
		if FileAccess.file_exists(backup_path) \
				and not FileAccess.file_exists(save_path):
			DirAccess.rename_absolute(backup_abs, save_abs)
		DirAccess.remove_absolute(temp_abs)
		return false
	return true


func _read_json(path: String) -> Variant:
	if not FileAccess.file_exists(path):
		return null
	var text: String = FileAccess.get_file_as_string(path)
	if text.strip_edges() == "":
		return null
	# JSON.new().parse fails quietly (no engine error spam)
	# for the corrupt-save recovery path.
	var json := JSON.new()
	if json.parse(text) != OK:
		return null
	return json.data


## Test helper: remove save + backup + temp.
func delete_all() -> void:
	for path in [save_path, backup_path, temp_path]:
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(
					ProjectSettings.globalize_path(path))
