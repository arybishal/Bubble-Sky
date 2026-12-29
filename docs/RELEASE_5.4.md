# Release Checklist — Task 5.4 (prepared, not published)

Owner decisions recorded 2026-12-29: final name **Bubble Sky**,
package **com.bishalaryal.bubblesky**, logo 1 "Bubble Cluster",
GitHub distribution via arybishal/Bubble-Sky releases with in-app
updater, signing key backed up to private arybishal/App-Keystores
under `Bubble-Sky/`.

## Done in prep
- [x] Name/package applied (project, export presets, docs, privacy)
- [x] Version v1.0.0, versionCode 1
- [x] `export_presets.cfg`: Android AAB (Play) + APK (GitHub),
      arm64, target SDK 36, min SDK 24, permissions INTERNET /
      ACCESS_NETWORK_STATE / REQUEST_INSTALL_PACKAGES / VIBRATE
- [x] In-app GitHub updater: Settings "Check for updates" +
      auto-check on launch (6 h throttle), popup, in-app APK
      download with progress, Android installer launch
- [x] Store listing draft, icon, feature graphic, 8 screenshots
- [x] Signed release APK built + verified (see PROGRESS.md).
      Built via Godot template route in the VM (gradle daemon
      cannot start in that sandbox); the committed APK preset
      stays gradle-based. AAB not built yet - needs gradle
      (PC Android Studio/Godot or CI) with the same keystore.

## Signing key (owner-critical)
- Keystore lives OUTSIDE the repo at
  `~/workspace/bubblepop-keystore/` — never in the Bubble-Sky
  repo, zip, or chat. Same key must sign every future update;
  losing it means users cannot update in place.
- Backup: private repo **arybishal/App-Keystores** under
  `Bubble-Sky/` (keystore + properties). Verify the repo is
  PRIVATE before uploading; never put the key in the public
  Bubble-Sky repo.
- Play App Signing: when uploading the AAB, enrol and keep the
  upload key backed up the same way.

## GitHub release steps (parent/owner)
1. Create repo arybishal/Bubble-Sky (public), push project
   (export_presets.cfg included; keystore/APK/AAB gitignored).
2. Create release tag `v1.0.0`, attach `Bubble-Sky_V1.0.0.apk`
   (asset name must match `Bubble-Sky_V*.apk` for the updater).
3. Future releases: bump versionName + versionCode, tag
   `vX.Y.Z`, attach the APK; installed apps will offer it.

## Play Store steps (owner accounts needed)
1. Play Console developer account; create app "Bubble Sky",
   package com.bishalaryal.bubblesky (cannot change later).
2. Host privacy policy (docs/privacy-policy.html) at a public
   URL; fill every [OWNER: ...] placeholder.
3. AdMob: create app + rewarded/interstitial units, put
   production IDs in data/config.json, set test_mode false,
   add the AdMob Godot plugin + UMP consent (docs/ADS_PURCHASES.md).
4. Play Billing products: bubble_sky_coins_small/medium/large,
   bubble_sky_remove_ads.
5. Data Safety + content rating forms (drafts in
   docs/DATA_SAFETY_CHECKLIST.md and docs/STORE_LISTING.md).
6. Upload signed AAB to closed testing; recruit 12+ testers,
   run 14 days (new personal accounts), then production.

## Installer note
The updater downloads the APK in-app and launches the Android
installer. It first tries a `BubbleSkyInstaller` plugin singleton
(FileProvider intent — recommended for reliability; needs a
small Android plugin + provider entry in the gradle template),
and falls back to `OS.shell_open` on the downloaded file.
Android may ask the user to allow installs from Bubble Sky.
Verify this flow on a real phone before announcing updates.
