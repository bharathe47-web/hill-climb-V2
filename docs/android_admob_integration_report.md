# HC-004 — Google AdMob Integration Report (Hill Climb V2)

- **Repository:** `/home/daniel/hill-climb-V2`
- **Branch:** `perf/mobile-optimization` (base commit `182e9af2`, **not committed/pushed/merged**)
- **Engine:** Godot `4.8.stable.arch_linux.6b1d9928d`
- **Permanent Android Application ID:** `com.inkyank.wildroute` *(separate from AdMob App ID)*
- **Plugin:** `godot-mobile-plugins/godot-admob` **v7.1** (Android-only, `min_godot: "4.8"`)
- **Formats implemented:** Banner (anchored adaptive), Interstitial, Rewarded *(no App Open, Native, Rewarded Interstitial, Analytics, Firebase, or mediation)*

---

## 1. Status Summary

| Category | Status |
|---|---|
| Central `AdMobService` autoload & `AdConfig` separation | **IMPLEMENTED & TESTED** (headless) |
| `godot-admob` v7.1 installed, enabled, imported | **IMPLEMENTED & TESTED** (Gradle APK built) |
| Survival mock-success production path removed | **IMPLEMENTED & TESTED** (headless) |
| Endless Double Run Coins + global exit interstitial | **IMPLEMENTED & TESTED** (headless) |
| Indian Roads Double Route Coins + completion-only session count | **IMPLEMENTED & TESTED** (headless) |
| Survival Extra Life (existing `WatchAdButton` preserved) | **IMPLEMENTED & TESTED** (headless) |
| Shared `RewardsHub` (Main Menu + Pause Menu) | **IMPLEMENTED & TESTED** (headless + mobile touch-size test) |
| Banner lifecycle (`main_menu` only; Garage & State Selection excluded) | **IMPLEMENTED & TESTED** (headless) |
| UMP Consent flow & Settings Privacy Options button | **IMPLEMENTED** (not verified on live Android device) |
| Separate AdMob Debug Validation APK | **BUILT & VALIDATED** (`build/admob-validation/wildroute-admob-validation.apk`) |
| Physical Android device ad rendering / click-through / offline test | **NOT RUN** (no device attached via `adb devices`) |
| Production AdMob App ID & ad-unit IDs | **AWAITING OWNER CREDENTIALS** (production disabled) |
| Audience / child-directed / age-rating / AdMob Console setup | **AWAITING OWNER CONFIGURATION** |
| New production release AAB with AdMob | **NOT BUILT** (blocked until real production IDs supplied) |

---

## 2. Repository & Environment Baseline

| Setting | Verified Value |
|---|---|
| Active branch / commit | `perf/mobile-optimization` / `182e9af2` |
| Godot | `4.8.stable.arch_linux.6b1d9928d` |
| Java | OpenJDK `17` (`/home/daniel/.local/share/jvm/jdk-17`) |
| Android SDK | `/home/daniel/Android/Sdk` |
| `minSdk` / `compileSdk` / `targetSdk` | `24` / `36` / `36` |
| Build Tools | `36.1.0` |
| ABIs | `arm64-v8a`, `armeabi-v7a` |
| Application ID (Presets 0 & 1) | `com.inkyank.wildroute` *(Preset 1 updated from stale `com.daniel.wildroute`)* |

> **Note:** `export_presets.cfg` is gitignored/local; Preset 0 (release AAB) was left untouched.

---

## 3. Plugin Installation (`godot-admob` v7.1)

- Installed from official `AdmobPlugin-Android-v7.1.zip` (`min_godot: "4.8"`, `android: true`).
- Added directories:
  - `addons/AdmobPlugin/` (`bin/debug/AdmobPlugin-debug.aar`, `bin/release/AdmobPlugin-release.aar`)
  - `addons/GMPShared/`
- Enabled in `project.godot` under `[editor_plugins]`.
- Added `addons/AdmobPlugin/android_export.cfg` with:
  - `is_real=false`
  - `[Debug] app_id="ca-app-pub-3940256099942544~3347511713"`
  - `[Release] app_id=""`
  - `enabled_networks=[]`
- Hardened `addons/AdmobPlugin/AdmobPlugin.gd` (`_get_android_manifest_application_element_contents`) so **release builds** with `is_real=false` or empty `real_application_id` omit Google's test `APPLICATION_ID` meta-data from `AndroidManifest.xml` and log a warning.
- Gradle dependencies injected cleanly by the plugin (verified in export log, zero conflicts):
  - `androidx.appcompat:appcompat:1.7.1`
  - `androidx.lifecycle:lifecycle-process:2.8.3`
  - `com.google.android.gms:play-services-ads:24.9.0`

### Important Release Manifest Caveat

`com.google.android.gms:play-services-ads:24.9.0` merges `MobileAdsInitProvider` into the APK/AAB manifest. At runtime, Google's SDK expects `com.google.android.gms.ads.APPLICATION_ID` meta-data to be present unless `MobileAdsInitProvider` is removed. Because our export guard intentionally omits the **test** App ID in release builds when `is_real=false`:

- **Do NOT ship a release AAB built with `is_real=false` and empty `app_id` without first either:**
  1. Supplying the real owner AdMob App ID + ad-unit IDs (`is_real=true` in `addons/AdmobPlugin/android_export.cfg` and `PRODUCTION_ENABLED = true` in `scripts/core/AdConfig.gd`), **OR**
  2. Explicitly removing the AdMob plugin / `MobileAdsInitProvider` if shipping an ad-free release build.

---

## 4. Test vs Production Configuration (`scripts/core/AdConfig.gd`)

| Format | Official Google Android Test ID (debug builds only) | Production |
|---|---|---|
| App ID | `ca-app-pub-3940256099942544~3347511713` | `""` *(disabled)* |
| Banner (anchored adaptive) | `ca-app-pub-3940256099942544/9214589741` | `""` *(disabled)* |
| Standard Banner (reference) | `ca-app-pub-3940256099942544/6300978111` | unused |
| Interstitial | `ca-app-pub-3940256099942544/1033173712` | `""` *(disabled)* |
| Rewarded | `ca-app-pub-3940256099942544/5224354917` | `""` *(disabled)* |

- `PRODUCTION_ENABLED := false`
- `use_test_ads()` returns `OS.is_debug_build()`.
- `are_ads_enabled()` returns `false` in release builds until `PRODUCTION_ENABLED == true` and all 4 production IDs are non-empty.
- No fake production IDs were inserted anywhere.

---

## 5. Architecture & Changed Files

### New Files
- `scripts/core/AdConfig.gd` — Test/production separation, frequency constants, hub reward policy, allowed banner list.
- `scripts/core/AdMobService.gd` — Persistent autoload (`/root/AdMobService`) wrapping a single `Admob` v7.1 node. Handles one-time initialization, UMP consent, anchored adaptive bottom banner, interstitial frequency + explicit reload after dismissal, rewarded ad state machine + earned-reward gating + claim-ID dedup + explicit reload after dismissal, activity pause/resume, `claim_hub_coins()` with deterministic daily slots, contextual offer sync, and debug/headless-only test seam.
- `scripts/ui/RewardsHub.gd` — Shared `CanvasLayer` (`layer = 95`, `PROCESS_MODE_ALWAYS`) styled to match Hill Climb V2's wooden/gold palette. Hides banners while open, prevents double taps, displays loading/ready/unavailable/failed states, and shares contextual claim IDs with mode result screens.
- `addons/AdmobPlugin/`, `addons/GMPShared/`, `addons/AdmobPlugin/android_export.cfg` — Official v7.1 plugin package.
- `tests/test_admob_integration.gd` — 57 automated headless assertions.
- `docs/android_admob_integration_report.md` — This report.

### Modified Files (`13 files, +698 / -28 lines`)
- `project.godot` — Registered `AdMobService` autoload and enabled `AdmobPlugin`.
- `scripts/core/SaveManager.gd` — Added persistent `ad_state` dict (`sessions_since_interstitial`, `last_interstitial_unix`, `claimed_reward_ids` capped at 200, `hub_claims_date`, `hub_claims_today`) and helpers.
- `scripts/modes/survival/SurvivalRewardProvider.gd` — Production path delegates strictly to `/root/AdMobService.request_rewarded_ad()`; `allow_test_mock` and `mock_should_succeed` both default to `false` and are refused outside debug/headless builds.
- `scripts/modes/survival/SurvivalController.gd` — Unique `_run_id`, claim ID `"%s:survival_extra_life" % _run_id`, double-tap guard (`_reward_request_active`), preserves existing `AdOfferPanel`/`WatchAdButton` and 1-extra-life-per-run rule, hides banner on run start, syncs `active_context` with `RewardsHub`, calls `record_completed_session("survival")` strictly in `finish_run()`, routes exit from `FINISHED` through `try_show_interstitial("survival_exit")`.
- `scripts/core/GameManager.gd` — Unique `run_id` per Endless run, hides banner and clears `"endless"` reward context on `start_run()`, calls `record_completed_session("endless")` once on `finish_run()` (Normal, Heaven, and Hell remain ONE run).
- `scripts/ui/ResultsScreenController.gd` — Adds optional `WATCH AD — DOUBLE RUN COINS (+N)` button below the results card (works on both default & wooden skins), claim ID `"%s:endless_double_coins" % _last_run_id`, grants bonus strictly via `SaveManager.add_coins()` (never re-calls `record_run()`), syncs `active_context` with `RewardsHub`, routes Retry/Menu through `try_show_interstitial("endless_exit")`.
- `scripts/modes/indian_roads/IndianRoadsController.gd` — Unique `_route_run_id`, hides banner and clears context on `start_route()`, calls `record_completed_session("indian_roads")` strictly on `_on_destination_reached()` (never on crash/fuel auto-restarts).
- `scripts/modes/indian_roads/RouteCompleteScreen.gd` — Adds optional `WATCH AD — DOUBLE ROUTE COINS (+N)` button, claim ID `"%s:indian_roads_double_coins" % route_run_id`, grants bonus strictly via `SaveManager.add_coins()` (never re-calls `record_run()`), syncs `active_context` with `RewardsHub`, routes Replay/States/Menu through `try_show_interstitial("indian_roads_exit")`.
- `scripts/ui/PauseMenuController.gd` — Adds `REWARDS` button below the 3 painted wooden plank slots (with `MobileLayout.extend_touch()` on mobile) opening `RewardsHub` while keeping `get_tree().paused = true`. Closing returns to the Pause Menu and never auto-resumes.
- `scripts/core/MainMenuController.gd` — Adds compact `REWARDS` button left of Settings in open sky, handles Android Back for `RewardsHub`, shows `main_menu` banner when idle, hides banner behind `difficulty_layer`, `quit_dialog`, `RewardsHub`, and when leaving for any mode.
- `scenes/main/SettingsMenu.tscn` & `scripts/core/SettingsMenuController.gd` — Adds `PRIVACY OPTIONS` button, hidden unless `AdMobService.is_privacy_options_required()` returns `true`, wired to `AdMobService.show_privacy_options_form()`.
- `tests/test_survival_mode_complete.gd` — Added `mock_provider.allow_test_mock = true` on line 196 to explicitly opt the existing mock-seam unit test into the isolated test-only mock.

> **Zero gameplay, physics, suspension, vehicle balance, terrain, collectible value, normal coin reward, or upgrade price changes were made.**

---

## 6. Banner Placements & Documented Exclusions

| Screen | Banner | Reason |
|---|---|---|
| Main Menu (idle) | **ENABLED** (`main_menu`) | Bottom grass strip is open below signboards, vehicle, and road (`p0_main_menu.png`). Hidden whenever `difficulty_layer`, `quit_dialog`, or `RewardsHub` opens. |
| Garage (`VintageCarGarage`) | **EXCLUDED** | `BottomShowroomUI/ConsoleCard` spans `offset_top=-164` to `offset_bottom=-16`, containing `PREV`, `SELECTED`, and `NEXT` buttons (`p0_garage.png`). A bottom banner would overlap navigation controls. |
| Indian Roads State Selection | **EXCLUDED** | `RouteCardsContainer` bottom filmstrip spans `offset_top=-104` to `offset_bottom=-20`. A bottom banner would cover state cards. |
| Survival Difficulty Modal | **EXCLUDED** | Modal overlay over Main Menu; Main Menu banner is hidden while open. |
| All Gameplay HUDs, Pause, Game Over, Results, Rewards Hub | **EXCLUDED** | Strictly forbidden during driving/decision/reward screens. |

---

## 7. Global Interstitial Frequency Policy

- **Minimum completed sessions across ALL modes combined:** `3` (`AdConfig.INTERSTITIAL_MIN_SESSIONS`)
- **Minimum elapsed interval since previous interstitial:** `180` seconds (`AdConfig.INTERSTITIAL_MIN_INTERVAL_SEC`)
- **Both conditions must hold simultaneously.**
- **Persisted in:** `SaveManager` (`ad_state.sessions_since_interstitial`, `ad_state.last_interstitial_unix`).
- **Qualifying sessions:**
  - Endless: `GameManager.finish_run()` *(Normal/Heaven/Hell transitions inside one run do NOT increment)*
  - Survival: `SurvivalController.finish_run()` *(lost lives and extra-life offer do NOT increment)*
  - Indian Roads: `IndianRoadsController._on_destination_reached()` *(crash/fuel auto-restarts do NOT increment)*
- **Allowed trigger points:** explicit exit/retry from results/route-complete screens only. If unavailable or ineligible, navigation continues immediately without blocking.
- **Explicit v7.1 reload:** `preload_interstitial()` is called after dismissal or show failure.

---

## 8. Rewards Hub Economy Basis

Inspected `VehicleRegistry`:
- Vehicle unlock costs: `150–800` coins
- Upgrade costs: `50 / 120 / 250 / 500` coins

Configured policy (`scripts/core/AdConfig.gd`):
- `HUB_COIN_REWARD := 75` coins per rewarded ad
- `HUB_DAILY_LIMIT := 3` claims per UTC day (`max 225 coins/day`)
- Deterministic slot claim IDs: `menu_coin_reward_YYYY-MM-DD_slot{1..3}`
- Adjustable centrally in `AdConfig.gd` without touching UI scripts.

---

## 9. UMP Privacy & Consent

- `AdMobService` calls `update_consent_info()` after SDK initialization, displays a consent form when status is `REQUIRED` and available, gates all ad requests (`_can_request_ads`) on `OBTAINED` or `NOT_REQUIRED`, and exposes `is_privacy_options_required()` + `show_privacy_options_form()` to `SettingsMenuController`.
- Consent update failure fails safely (no crash, `_can_request_ads = false`, ads not requested).
- `tag_for_under_age_of_consent` is currently defaulted to `false` and `max_ad_content_rating` to `G` — **must be reviewed/confirmed by the owner** before shipping based on the actual target audience and Play Console declaration.

---

## 10. Automated Test Results

| Test Script | Result | Notes |
|---|---|---|
| `tests/test_admob_integration.gd` | **PASS (57 passed, 0 failed, exit 0)** | Init once, offline fallback, config separation, Survival mock removed, consent gate, banner allow/exclude, unloaded/dismiss/show-fail, duplicate callback rejection, claim-ID dedup, Endless bonus-only math, Indian Roads bonus-only math, Hub daily limit + banner hide/restore, cross-mode 3-session & 180s interstitial policy. |
| `tests/test_mobile_layout.gd` | **PASS (0 failures, exit 0)** | Verified touch target sizes (`>= 80`), notches, Garage, Routes, Endless, Pause (`RewardsButton` fixed with `MobileLayout.extend_touch()`), Survival, Indian Roads, route map. |
| `tests/test_survival_mode_complete.gd` | **Exit 0 — `[5/8]` PASS** | Rewarded ad single extra-life limit passes with explicit `allow_test_mock = true`. Pre-existing `[6/8]` assertion (`Loaded 8 food obstacle scenes`) left untouched as unrelated. |
| `tests/test_heaven_ramp_transition.gd` | **88 passed, 12 failed (pre-existing)** | Pre-existing vehicle launch-angle/airtime assertions (`blue_flame_truck`, `trophy_truck`, `dune_buggy`) and `TransitionGoldenGateway` duplicate-parent warning in `TerrainSegment.gd:1489`. Unrelated to AdMob; untouched per scope. |

---

## 11. Android Debug Validation APK Verification

- **Output Path:** `build/admob-validation/wildroute-admob-validation.apk`
- **Export Log:** `build/admob-validation/export_debug.log` (exit `0`, 2m7s)
- **File Size:** `307,056,757` bytes (`292.8 MiB`)
- **SHA-256:** `9c5c645fbe8e7cc873b379c3f7c519de094ffe0162e24597e4db422a4a8b2d8e`
- **Zip Integrity (`unzip -tq`):** PASS (`No errors detected`)
- **Signature (`apksigner verify`):** PASS (v2 scheme, Godot debug keystore, SHA-256 `69fab20710d296bdbdae2dd2f33d96d82b1fc1d0670f55e874bb3368d6f8bc68`)
- **Application ID & Version:** `com.inkyank.wildroute`, `versionCode=1`, `versionName=1.0`
- **SDK Levels:** `minSdkVersion=24`, `targetSdkVersion=36`, `compileSdkVersion=36`
- **Native ABIs:** `arm64-v8a`, `armeabi-v7a`
- **Excluded Folders (`tests/`, `tools/`, `docs/`, `videos/`):** `0` entries found
- **Manifest Verification (`aapt2 dump xmltree`):**
  - `com.google.android.gms.ads.APPLICATION_ID` = `ca-app-pub-3940256099942544~3347511713` *(single entry, no duplicates)*
  - `org.godotengine.plugin.v2.AdmobPlugin` = `org.godotengine.plugin.admob.AdmobPlugin`
  - `com.google.android.gms.ads.MobileAdsInitProvider` (`authorities="com.inkyank.wildroute.mobileadsinitprovider"`)
  - `com.google.android.gms.ads.AdActivity`, `AdService`, `OutOfContextTestingActivity`, `NotificationHandlerActivity`
- **DEX Verification (`dexdump`):** `Lorg/godotengine/plugin/admob/AdmobPlugin` and `Lcom/google/android/gms/ads/MobileAds` present (`34` hits in `classes.dex`).
- **Export Warnings/Errors:** Zero Gradle, manifest, or plugin conflicts. Only standard headless cosmetic message: `ERROR: EditorSettings not instantiated yet when getting setting "export/android/shutdown_adb_on_exit"`.
- **Physical Device Test (`adb devices -l`):** **NOT RUN** — no Android device connected.

---

## 12. Protected Release Artifacts (Verified Unchanged)

| Artifact | Expected | Actual | Status |
|---|---|---|---|
| `build/releases/hill-climb-v2-release.aab` | `195,633,524` B / `957d51eb...acec9` | `195,633,524` B / `957d51eb7ff3a27a031411148106ed73cfa32690f9daf365f4a9f08e999acec9` | **INTACT** |
| `build/android/wildroute-debug.apk` | `301,201,618` B | `301,201,618` B | **INTACT** |
| `/home/daniel/keys/hill-climb-upload.jks` | `2,742` B | `2,742` B | **INTACT** |

---

## 13. Remaining Owner Actions Before Production Release

1. **Physical Device QA:** Install `build/admob-validation/wildroute-admob-validation.apk` on a real Android phone and verify test banner, interstitial (3 sessions + 180s), rewarded extra life, double run/route coins, Rewards Hub, offline behavior, safe areas/cutouts, and pause/resume stability. Check `adb logcat` for `AdMob`/`godot` errors.
2. **AdMob Account Setup:** Create the real app and 3 ad units (Adaptive Banner, Interstitial, Rewarded) in Google AdMob, link to Play Store once published, and configure `app-ads.txt`.
3. **Production Credentials:** Populate `PRODUCTION_APP_ID`, `PRODUCTION_BANNER_ID`, `PRODUCTION_INTERSTITIAL_ID`, `PRODUCTION_REWARDED_ID` and set `PRODUCTION_ENABLED := true` in `scripts/core/AdConfig.gd`; set `is_real=true` and `[Release] app_id` in `addons/AdmobPlugin/android_export.cfg`.
4. **Privacy / Audience / Play Console:** Configure UMP consent message in AdMob Privacy & Messaging, confirm target audience / Families / child-directed settings (`tag_for_under_age_of_consent`, `max_ad_content_rating`), and update Play Console Data Safety & Advertising ID declarations.
5. **Version & Release AAB:** Bump `version/code` and build a fresh signed release AAB once production credentials are set. Do **not** ship Google test IDs in production.
