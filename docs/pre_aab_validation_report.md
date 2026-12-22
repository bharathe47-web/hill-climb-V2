# Pre-AAB Validation Report

**Project:** Hill Climb V2 (`/home/daniel/hill-climb-V2`)  
**Branch:** `garage-and-vehicle` (based on `45bb750`)  
**Date:** 2026-12-22  
**Engine:** Godot `v4.8.stable.arch_linux.6b1d9928d`  
**External backup:** `/home/daniel/hill_climb_v2_backups/20261222-175830_pre_aab/` (`375 MiB`, `4,455` files)

---

## Checks Actually Executed & Results

| Check / Test Suite | Result | Details |
|---|---|---|
| `godot --headless --import` | **PASS** (exit `0`) | 983 moved/optimized assets reimported cleanly, 0 errors |
| Obsolete path scan (`assets/(backgrounds\|indian_locations\|indian_roads)/`) | **PASS** | 0 matches in `scripts/`, `scenes/`, `resources/`, `tests/` |
| Full-project missing `res://` asset scan | **PASS** | 0 missing assets across `.png/.jpg/.jpeg/.webp/.svg/.wav/.ogg/.mp3/.ttf/.otf/.tscn/.tres/.gdshader` |
| Direct script load check (`/tmp/validate_pre_aab.gd`) | **PASS** | **133 / 133** `.gd` scripts loaded (`fails=0`) |
| Core scenes instantiate check (`/tmp/validate_pre_aab.gd`) | **PASS** | **9 / 9** (`Main`, `MainMenu`, `SettingsMenu`, `CarLoadingScreen`, `VintageCarGarage`, `Game`, `Survival`, `StateSelection`, `IndianRoadsModeV2`) (`fails=0`) |
| Indian Roadways 6 routes check (`/tmp/validate_pre_aab.gd`) | **PASS** | **6 / 6** (`tamil_nadu`, `goa`, `kerala`, `rajasthan`, `gujarat`, `telangana`) — route & waypoint assets resolved & instantiated (`fails=0`) |
| All 19 vehicles check (`/tmp/validate_pre_aab.gd`) | **PASS** | **19 / 19** scenes & previews resolved & instantiated (`fails=0`) |
| `tests/test_vintage_car_garage.gd` | **PASS** (exit `0`) | **6 / 6** passed |
| `tests/test_garage_new_vehicles.gd` | **PASS** (exit `0`) | **0 failures** (19 registered, all 15 garage vehicles drive upright with attached wheels) |
| `tests/test_master_assets_waterfalls_bridges.gd` | **PASS** (exit `0`) | **73 / 73** checks passed (all 6 states) |
| `tests/test_24_steps_visual_upgrade.gd` | **PASS** (exit `0`) | **107 / 107** checks passed (all 6 states) |
| `tests/test_tamil_nadu_toll_and_environment_fix.gd` | **PASS** (exit `0`) | **7 / 7** tests passed |
| `tests/test_physics_wheelie_clouds_hud.gd` | **PASS** (exit `0`) | **65 passed, 0 failed** |

### Pre-Existing / Unrelated Warnings & Stale Tests (Not Introduced by This Pass)
- Headless Godot prints standard exit leak messages (`ObjectDB instances were leaked at exit` / `resources still in use at exit`) on several suites.
- Pre-existing stale assertions observed earlier from `origin/main` (before this restructuring):
  - `tests/test_core_architecture_and_navigation.gd:33` asserts `Initial scene must be MainMenuController`, while `Main.gd` on `origin/main` intentionally starts on `CarLoadingScreen.tscn` (`show_loading_screen_on_start = true`).
  - `tests/test_survival_mode_complete.gd:232` and `tests/test_survival_mode_corrections.gd:85,168,204,224` contain older Survival assertions that no longer match `origin/main`'s updated Survival content (both exited `0`).
- **Not tested in this pass:** Android device/APK/AAB export (explicitly forbidden for this phase), interactive audio playback/listening tests, full Endless Normal→Heaven→Hell live transition run after optimization (all scene loads & script parses passed).

---

## Strict Restrictions Confirmed
- **Zero changes** to vehicle physics, suspension, engine/acceleration, camera, fuel/nitro, difficulty, collisions, road generation, terrain geometry, environment design, vehicle artwork, HUD layout, touch controls, renderer, viewport, orientation, Android export settings, signing keys, or `aaaaa/`.
- **No AAB/APK built**, **no Play Asset Delivery implemented**, and **no `git push` performed**.
