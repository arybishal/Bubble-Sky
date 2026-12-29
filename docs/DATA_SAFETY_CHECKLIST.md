# Bubble Sky — Play Console Data Safety + store checklist (task 5.2)

Draft only — the owner answers the real form in Play Console
after confirming providers. Nothing is sent by the current
build: analytics/crash/ads backends are interfaces with
desktop fakes and Android plugin stubs, gated by consent.

## Before filling the form

- [ ] Confirm final game name + package name (5.4).
- [ ] Fill every `[OWNER: ...]` placeholder in
      `docs/PRIVACY_POLICY.md` and host
      `docs/privacy-policy.html` at a public URL.
- [ ] Confirm ad provider (e.g. AdMob), analytics provider
      (e.g. Firebase Analytics), crash provider
      (e.g. Crashlytics) — or ship with none and say so.
- [ ] Decide target audience / age rating; if children are in
      scope, configure child-directed, non-personalized ads
      and Families policy compliance before release.
- [ ] Set provider data-retention periods.

## Likely Data Safety answers (verify against real SDKs)

| Data type | Collected? | Shared? | Purpose | Optional? |
|---|---|---|---|---|
| Advertising ID | Only if personalized ads opted in | Ad provider | Advertising | Yes (consent) |
| App interactions (level/booster/ad/purchase events) | Only if analytics opted in | Analytics provider | Analytics | Yes (consent) |
| Crash logs / diagnostics | Only if crash reports opted in | Crash provider | App functionality | Yes (consent) |
| Purchase history (product/entitlement) | Via Google Play Billing | Google Play | App functionality | No (if buying) |
| Name, email, phone, precise location, contacts, photos | No | No | — | — |
| Game progress / coins / settings | On device only, not collected | No | — | — |

- [ ] Data encrypted in transit: yes (provider SDKs / HTTPS).
- [ ] Users can request deletion: on-device data via clear
      storage/uninstall; provider data via contact email.
- [ ] Consent: in-game first-launch choice, changeable in
      Settings → Privacy & consent; declining keeps the game
      playable with non-personalized ads and no analytics.
- [ ] Privacy policy URL added to Play Console + in-app
      viewer matches the hosted version + policy version.

## Ads / consent SDK notes

- Production ads stay blocked until consent is decided;
  personalized only with opt-in (see ConsentLogic).
- If using Google AdMob in EEA/UK, also integrate Google UMP
  (User Messaging Platform) and map its result into
  ConsentService.set_choices(); the in-game screen alone may
  not satisfy Google's EU consent policy.
- Keep test ad units / test_mode ON until production IDs and
  consent are verified on a real device.
