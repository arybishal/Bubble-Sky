class_name BillingService
extends RefCounted
## Billing service interface (task 5.1): coin packs + remove_ads
## behind one API, three backends like AdsService:
##  1. Android Google Play Billing plugin singleton, if present
##     (guarded calls; exact signal wiring when the owner
##     installs a plugin + creates Play Console products).
##  2. Desktop/test fake, ONLY while config billing.test_mode
##     is true. Grants are labelled Test in the UI and no money
##     moves. In a production config the fake NEVER grants.
##  3. Unavailable: shop buttons show "Coming soon" / disabled
##     and purchase() grants nothing.
##
## Product ids come from config billing.products; the catalogue
## (coins per pack, placeholder price labels) is ShopLogic.
## Entitlements (remove_ads) persist via ProgressStore/save.

signal purchase_finished(product_key: String, ok: bool)
signal restore_finished(ok: bool, entitlements: Dictionary)

const ShopLogicScript := preload("res://scripts/core/shop_logic.gd")
const PLUGIN_SINGLETONS: Array[String] = [
	"GodotGooglePlayBilling", "GooglePlayBilling",
	"PlayBilling", "Billing",
]
const PRODUCT_REMOVE_ADS: String = "remove_ads"

var _config: Dictionary
var _plugin: Object
## Fake outcome for the next fake purchase/restore:
## "success" | "cancelled" | "failed".
var fake_outcome: String = "success"
## What a fake restore reports as owned (test staging).
var fake_owned: Dictionary = {}


func _init(config: Dictionary = {}) -> void:
	_config = config
	_plugin = _detect_plugin()


static func _detect_plugin() -> Object:
	for singleton_name in PLUGIN_SINGLETONS:
		if Engine.has_singleton(singleton_name):
			return Engine.get_singleton(singleton_name)
	return null


func is_test_mode() -> bool:
	var cfg: Variant = _config.get("billing", {})
	return cfg is Dictionary and bool(cfg.get("test_mode", false))


func is_fake_backend() -> bool:
	return _plugin == null and is_test_mode()


func has_plugin() -> bool:
	return _plugin != null


## Play Console product id for a catalogue key ("" if unset).
func product_id(product_key: String) -> String:
	var cfg: Variant = _config.get("billing", {})
	if cfg is Dictionary:
		var products: Variant = cfg.get("products", {})
		if products is Dictionary:
			return str(products.get(product_key, ""))
	return ""


func is_product_known(product_key: String) -> bool:
	if product_key == PRODUCT_REMOVE_ADS:
		return true
	for pack in ShopLogicScript.COIN_PACKS:
		if str(pack["id"]) == product_key:
			return true
	return false


## Coins a pack grants (0 for remove_ads / unknown).
func coins_for(product_key: String) -> int:
	for pack in ShopLogicScript.COIN_PACKS:
		if str(pack["id"]) == product_key:
			return int(pack["coins"])
	return 0


## Can the shop offer a buy button for this product right now?
func is_available(product_key: String) -> bool:
	if not is_product_known(product_key) \
			or product_id(product_key) == "":
		return false
	return _plugin != null or is_test_mode()


## Buy a product. Callback gets {ok, product_key, product_id,
## coins, remove_ads, reason, test_mode}. ok=false grants
## NOTHING (cancelled/failed/unavailable).
func purchase(product_key: String,
		callback: Callable = Callable()) -> void:
	var result: Dictionary = {
		"ok": false, "product_key": product_key,
		"product_id": product_id(product_key),
		"coins": 0, "remove_ads": false, "reason": "",
		"test_mode": is_fake_backend(),
	}
	if not is_product_known(product_key):
		result["reason"] = "unknown_product"
	elif not is_available(product_key):
		result["reason"] = "unavailable"
	elif _plugin != null:
		if _plugin.has_method("purchase"):
			_plugin.call("purchase", result["product_id"])
			result["reason"] = "plugin_callback_not_wired"
		else:
			result["reason"] = "plugin_missing_method"
	else:
		# Fake backend (test mode only, checked above).
		match fake_outcome:
			"success":
				result["ok"] = true
				result["coins"] = coins_for(product_key)
				result["remove_ads"] = \
						product_key == PRODUCT_REMOVE_ADS
				if result["remove_ads"]:
					fake_owned[PRODUCT_REMOVE_ADS] = true
			"cancelled":
				result["reason"] = "cancelled"
			_:
				result["reason"] = "failed"
	purchase_finished.emit(product_key, bool(result["ok"]))
	if callback.is_valid():
		callback.call(result)


## Restore owned entitlements (remove_ads). Callback gets
## {ok, entitlements: {remove_ads: bool}, reason, test_mode}.
## Coin packs are consumables and are never restored.
func restore_purchases(callback: Callable = Callable()) -> void:
	var result: Dictionary = {
		"ok": false, "entitlements": {"remove_ads": false},
		"reason": "", "test_mode": is_fake_backend(),
	}
	if _plugin != null:
		if _plugin.has_method("query_purchases"):
			_plugin.call("query_purchases")
			result["reason"] = "plugin_callback_not_wired"
		else:
			result["reason"] = "plugin_missing_method"
	elif is_test_mode():
		if fake_outcome == "success":
			result["ok"] = true
			result["entitlements"] = {
				"remove_ads": bool(fake_owned.get(
						PRODUCT_REMOVE_ADS, false)),
			}
		else:
			result["reason"] = fake_outcome
	else:
		result["reason"] = "unavailable"
	restore_finished.emit(bool(result["ok"]),
			result["entitlements"])
	if callback.is_valid():
		callback.call(result)
