class_name ShopLogic
extends RefCounted
## Shop catalogue + coin purchases (task 3.4, billing wired
## in 5.1). Pure logic: this file only describes WHAT is for
## sale. Whether a real-money item can be bought right now is
## BillingService.is_available() (Play plugin, or the labelled
## test fake while billing.test_mode is on); granting happens
## only on a successful service callback, never here.
## Buying boosters with earned coins works today.

const EconomyScript := preload("res://scripts/core/economy.gd")

## Placeholder store prices until Play Console products exist;
## the store will supply real localized prices at release.
const COIN_PACKS: Array[Dictionary] = [
	{"id": "coins_small", "coins": 1000,
		"price_label": "$0.99"},
	{"id": "coins_medium", "coins": 5500,
		"price_label": "$4.99"},
	{"id": "coins_large", "coins": 15000,
		"price_label": "$9.99"},
]
const REMOVE_ADS: Dictionary = {
	"id": "remove_ads", "price_label": "$2.99",
}
const BUNDLE_COUNT: int = 3
const BUNDLE_DISCOUNT: float = 0.10 # 10% off x3 bundles


## Price for `count` of a booster bought with coins.
## Single = list price; bundle of 3 = 10% off, rounded down
## to a multiple of 5 so prices stay tidy.
static func booster_pack_price(unit_price: int, count: int) -> int:
	if count <= 1:
		return unit_price
	var raw: float = float(unit_price * count) \
			* (1.0 - BUNDLE_DISCOUNT)
	return int(floor(raw / 5.0)) * 5


## Buy `count` boosters with coins into inventory.
## Returns {ok, cost, reason}. Never touches real money.
static func buy_boosters_with_coins(economy: RefCounted,
		booster: String, count: int) -> Dictionary:
	if not EconomyScript.is_booster(booster) or count <= 0:
		return {"ok": false, "cost": 0,
				"reason": "unknown_booster"}
	var cost: int = booster_pack_price(
			economy.price(booster), count)
	if economy.coins < cost:
		return {"ok": false, "cost": cost,
				"reason": "insufficient_coins"}
	economy.coins -= cost
	economy.inventory[booster] = economy.count(booster) + count
	return {"ok": true, "cost": cost, "reason": ""}


static func coin_pack_label(pack: Dictionary) -> String:
	return "🪙 %d coins" % int(pack.get("coins", 0))
