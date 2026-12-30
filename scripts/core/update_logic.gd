class_name UpdateLogic
extends RefCounted
## Pure GitHub-release update rules (task 5.4 owner add-on).
## No network/UI here: UpdateService fetches, this decides.

const LATEST_RELEASE_URL: String = "https://api.github.com/repos/arybishal/Bubble-Sky/releases/latest"
const AUTO_CHECK_INTERVAL_SECONDS: float = 6.0 * 60.0 * 60.0

## "v1.2.3" / "1.2" -> [1,2,3]; invalid -> [].
static func parse_version(text: String) -> Array:
	var cleaned: String = text.strip_edges().trim_prefix("v").trim_prefix("V")
	if cleaned.is_empty():
		return []
	var parts: PackedStringArray = cleaned.split(".")
	if parts.size() > 4:
		return []
	var out: Array = []
	for part in parts:
		var digits: String = ""
		for ch in part:
			if ch >= "0" and ch <= "9":
				digits += ch
			else:
				break
		if digits.is_empty():
			return []
		out.append(int(digits))
	while out.size() < 3:
		out.append(0)
	return out

## -1 / 0 / 1 comparing a to b; invalid counts as 0.0.0.
static func compare_versions(a: String, b: String) -> int:
	var pa: Array = parse_version(a)
	var pb: Array = parse_version(b)
	if pa.is_empty():
		pa = [0, 0, 0]
	if pb.is_empty():
		pb = [0, 0, 0]
	for i in range(maxi(pa.size(), pb.size())):
		var va: int = int(pa[i]) if i < pa.size() else 0
		var vb: int = int(pb[i]) if i < pb.size() else 0
		if va != vb:
			return 1 if va > vb else -1
	return 0

static func is_newer(candidate: String, current: String) -> bool:
	return compare_versions(candidate, current) > 0

## Pick the APK asset from a GitHub release dictionary.
## Prefers BubbleSky-v*.apk (Bubble-Sky_V* legacy), else any
## .apk. {} if none.
static func pick_apk_asset(release: Dictionary) -> Dictionary:
	var assets: Array = release.get("assets", [])
	var fallback: Dictionary = {}
	for asset in assets:
		if typeof(asset) != TYPE_DICTIONARY:
			continue
		var name: String = String(asset.get("name", ""))
		if not name.to_lower().ends_with(".apk"):
			continue
		var url: String = String(asset.get("browser_download_url", ""))
		if not is_trusted_download_url(url):
			continue
		if name.begins_with("BubbleSky-v") \
				or name.begins_with("Bubble-Sky_V"):
			return asset
		if fallback.is_empty():
			fallback = asset
	return fallback

## Only GitHub-hosted downloads are ever fetched/installed.
static func is_trusted_download_url(url: String) -> bool:
	return url.begins_with("https://github.com/arybishal/Bubble-Sky/releases/download/") \
		or url.begins_with("https://objects.githubusercontent.com/") \
		or url.begins_with("https://release-assets.githubusercontent.com/")

## Summarise a release vs current version for the popup.
static func evaluate_release(release: Dictionary, current: String) -> Dictionary:
	var tag: String = String(release.get("tag_name", ""))
	var asset: Dictionary = pick_apk_asset(release)
	return {
		"tag": tag,
		"version": tag.trim_prefix("v"),
		"update_available": is_newer(tag, current) and not asset.is_empty(),
		"apk_name": String(asset.get("name", "")),
		"apk_url": String(asset.get("browser_download_url", "")),
		"apk_size": int(asset.get("size", 0)),
		"notes": String(release.get("body", "")).substr(0, 600),
		"html_url": String(release.get("html_url", "")),
	}

static func should_auto_check(last_check_unix: float, now_unix: float) -> bool:
	if last_check_unix <= 0.0:
		return true
	return now_unix - last_check_unix >= AUTO_CHECK_INTERVAL_SECONDS
