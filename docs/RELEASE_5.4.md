# Release Checklist - Task 5.4 (repo prep updated; publish blocked on owner)

Owner decisions recorded 2026-12-29: final name **Bubble Sky**,
package **com.bishalaryal.bubblesky**, logo 1 "Bubble Cluster",
GitHub distribution via arybishal/Bubble-Sky releases with in-app
updater, signing key backed up to private arybishal/App-Keystores
under `Bubble-Sky/`.

## Current repo state (2026-12-30)
- [x] Name/package applied (project, export presets, docs, privacy)
- [x] Version bumped to **v1.0.6 (versionCode 7)** for the R1-R5
      reference-match + R4 pre-level fix changes.
- [x] `export_presets.cfg`: Android AAB (Play) + APK (GitHub),
      arm64, target SDK 36, min SDK 24, permissions INTERNET /
      ACCESS_NETWORK_STATE / REQUEST_INSTALL_PACKAGES / VIBRATE.
- [x] Store listing draft, icon, feature graphic, screenshots in
      `assets/store/` and `docs/STORE_LISTING.md`.
- [x] In-app GitHub updater code present (Settings "Check for
      updates" + launch auto-check). Needs real-device verification.
- [x] Headless tests pass: **674 passed, 0 failed** (2026-12-30).
- [ ] R1-R5 changes committed (currently uncommitted working tree).
- [ ] Signed release AAB/APK built from this version.
- [ ] Release uploaded / closed test run.

## Signing key (owner-critical)
- Keystore lives OUTSIDE the repo (`~/workspace/bubblepop-keystore/`
  or owner's local machine) - never in the Bubble-Sky repo, zip,
  or chat. Same key must sign every future update.
- Backup: private repo **arybishal/App-Keystores** under
  `Bubble-Sky/`. Verify the repo is PRIVATE before uploading.
- Play App Signing: when uploading the AAB, enrol and keep the
  upload key backed up the same way.

## Blocked on owner (cannot be done by agent)
1. Provide signing keystore access locally (path + passwords) at
   export time only - do NOT paste secrets into chat/repo.
2. Build signed AAB (Play) and signed APK (GitHub) with the same
   upload key used for prior releases (fingerprint must match
   v1.0.4/v1.0.5 key as recorded in PROGRESS.md).
3. Create/push GitHub release tag `v1.0.6` and attach
   `BubbleSky-v1.0.6.apk` (asset name matches updater pattern).
4. Host privacy policy (docs/privacy-policy.html) at a public URL;
   fill every [OWNER: ...] placeholder.
5. Play Console: create/verify app "Bubble Sky",
   package com.bishalaryal.bubblesky (cannot change later).
6. AdMob production IDs + real plugin/UMP consent (see
   docs/ADS_PURCHASES.md); set test_mode false for release.
7. Play Billing products: bubble_sky_coins_small/medium/large,
   bubble_sky_remove_ads.
8. Data Safety + content rating forms (drafts in
   docs/DATA_SAFETY_CHECKLIST.md and docs/STORE_LISTING.md).
9. Upload signed AAB to closed testing; recruit 12+ testers,
   run 14 days (new personal accounts), then production.
10. Verify in-app updater install flow on a real phone.

## Build commands (owner runs locally, with keystore configured)
- Godot 4.8 editor export presets are already configured.
- AAB (Play): Export preset "Android AAB (Play Store)".
- APK (GitHub): Export preset "Android APK (GitHub/Direct)".
- Ensure keystore is set in editor export dialog / local settings
  only; never commit it. Version is already 1.0.6 (code 7).