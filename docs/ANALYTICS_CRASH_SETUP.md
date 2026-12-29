# Analytics, crash reports, consent — owner setup (task 5.2)

Current build: **no account connected, no data sent.**
Interfaces in `scripts/services/` (`analytics_service.gd`,
`crash_service.gd`, `consent_service.gd`), pure rules in
`scripts/core/` (`analytics_logic.gd`, `consent_logic.gd`).
Desktop fake = bounded local ring log; Android = guarded
plugin-singleton stubs that honestly report "not wired".

## How consent gates everything

- First launch (or policy-version increase): Home shows the
  consent popup — personalized ads / analytics / crash
  reports, each off by default, Accept all / Save choices /
  Decline all. Settings → Privacy & consent choices re-opens
  it; Settings → View privacy policy shows the in-app text.
- Undecided: production ads blocked, analytics records
  nothing, crash upload off (local ring log only).
- Declined: game fully playable, non-personalized ads only,
  no analytics, crash log stays on device.
- Choices + policy version + date persist in save v3;
  reset-progress keeps them.

## Events (allowlisted, privacy-safe)

`level_start/win/lose`, `booster_used/purchased`,
`ad_offer_shown/shown/reward_earned/failed`,
`purchase_started/completed/failed/restored`,
`consent_decided`, `app_open`. Parameters are allowlisted
per event in `analytics_logic.gd`; PII/device-id/free-text
keys are dropped even if a call site passes them.

## Owner steps to go live

1. Create analytics + crash projects (e.g. Firebase) and
   install the Godot Android plugins; map plugin calls in
   `AnalyticsService.log_event` / `CrashService.upload_pending`
   (stubs mark the exact spots) and set `analytics.provider` /
   `crash_reports.provider` in `data/config.json`.
2. If using AdMob in EEA/UK, integrate Google UMP and map its
   result into `ConsentService.set_choices()`.
3. Fill `[OWNER: ...]` placeholders in
   `docs/PRIVACY_POLICY.md`, regenerate/host
   `docs/privacy-policy.html` at a public URL, keep in-app
   text (`scripts/core/privacy_policy_text.gd`) in sync, bump
   `ConsentLogic.POLICY_VERSION` on material changes.
4. Complete Play Console Data Safety using
   `docs/DATA_SAFETY_CHECKLIST.md`, verified against the
   real SDKs actually shipped.
5. Test on device: fresh install prompt, decline path,
   accept path, Settings change, offline play.
