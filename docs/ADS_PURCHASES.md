# Ads and purchases (task 5.1)

Status: **test IDs first**. No real ad SDK, no real billing, no
owner accounts are connected yet. Everything runs through
service interfaces so the real SDKs drop in without touching
gameplay/UI code:

- `scripts/services/ads_service.gd` — rewarded + interstitial
- `scripts/services/billing_service.gd` — coin packs, remove ads,
  restore
- `scripts/services/consent_service.gd` — consent hook (real
  flow is task 5.2)
- `scripts/core/ads_logic.gd` — pure rules (testable)

## Rules implemented

- Rewarded ads **only by player choice**: +5 shots revive on a
  shots-out loss (once per attempt), +50 coins in the shop,
  lives refill (to full) on the pre-level popup.
- Reward granted **only** when the service reports `earned`.
  Skipped / failed / unavailable grants nothing and the UI
  says so.
- Interstitials: never during a level (only when leaving a
  finished level), none before level 20, at most 1 per 3
  completed levels. Counters persist in the save (`ad_state`).
- `remove_ads` removes **interstitials only**; rewarded offers
  stay available by choice.
- Offline / no-fill / no SDK / consent unresolved / empty
  production unit id: ad buttons are **hidden**, not broken.
- Entitlements + ad counters persist (save v2, v1 migrated).
  Reset progress keeps `remove_ads`.

## Test mode (current shipped config)

`data/config.json` → `ads.test_mode: true`,
`billing.test_mode: true`.

- Ad units are Google's official **sample/test** units
  (`ca-app-pub-3940256099942544/...`). They never earn money
  and are safe to click in testing.
- With no Android plugin installed, a desktop/test **fake**
  simulates earned/skipped/failed ads and purchases. Every
  surface labels it **Test** / "TEST MODE — no real money",
  and purchase confirms say no money moves.
- The fake **cannot** run in a production config: with
  `test_mode: false` and no plugin, ads/purchases are simply
  unavailable ("Coming soon" in the shop).

## Owner setup before release (needs your accounts)

1. **AdMob account** (admob.google.com): create the app, create
   one Rewarded unit and one Interstitial unit. Put the app id
   and unit ids into `data/config.json`
   (`admob_app_id_production`, `rewarded_unit_id_production`,
   `interstitial_unit_id_production`).
2. **Godot AdMob plugin**: install a maintained Godot 4 AdMob
   plugin into the project, add its Android export config, and
   wire its load/show/reward signals in
   `AdsService._show_rewarded_via_plugin()` /
   `maybe_show_interstitial()` (guarded stubs are marked).
   Map the plugin reward callback to `earned: true` — never
   grant on ad-closed alone.
3. **Google Play Console** (needs the $25 developer account):
   create in-app products with these ids (or change
   `billing.products` in config to match yours):
   `bubble_sky_coins_small`, `bubble_sky_coins_medium`,
   `bubble_sky_coins_large` (consumables) and
   `bubble_sky_remove_ads` (non-consumable). Set real prices
   there; the `$0.99/$4.99/$9.99/$2.99` labels in
   `scripts/core/shop_logic.gd` are placeholders until the
   store supplies localized prices.
4. **Play Billing plugin**: install a Godot 4 Google Play
   Billing plugin, wire purchase/query signals in
   `BillingService.purchase()` / `restore_purchases()` (marked
   stubs). Acknowledge/consume coin packs after granting;
   restore must re-grant `remove_ads` only.
5. **Consent + privacy (task 5.2)**: real consent flow (e.g.
   Google UMP) sets `ConsentService.set_status(...)`;
   production ads stay blocked while status is unknown/denied.
   Privacy policy URL is also required by both stores.
6. **Flip test mode off**: set `ads.test_mode: false` and
   `billing.test_mode: false` only after 1–5 work on a real
   device with test tracks. Never ship test mode: test ads
   earn nothing and fake purchases grant for free.
7. Test on a real phone: rewarded earned/skipped, interstitial
   frequency (level 20+, 1 per 3), remove-ads purchase +
   restore on a fresh install, offline behaviour (buttons
   hidden, game fully playable).

## What is NOT done

- No SDK/plugin is bundled; Android builds today show the
  labelled test fake (test mode) or no ads at all.
- No real prices, receipts, server verification, or refunds.
- Consent form and privacy policy are task 5.2.
