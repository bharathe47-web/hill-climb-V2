# Survival Mode — Abandoned City Terrain Testing Report

## 1. Environment & Engine
- **Engine:** Godot `4.8.stable` (`/usr/bin/godot`, Vulkan 1.4.363 Forward Mobile)
- **Asset Import:** `godot --headless --path . --import` completed `reimport` cleanly for all `85` textures under `assets/modes/survival/abandoned_city/` with `0` errors.

## 2. Automated Godot Test Results (Post-Final-Edit)
| Test Script | Scope | Result | Notes |
| --- | --- | --- | --- |
| `res://tests/test_survival_mode_complete.gd` | Survival scene, environment layers, terrain/collision sync, 8 food obstacles, lives, ad seam, HUD, pause/menu | **PASS** (`100%`) | All 8 test sections passed |
| `res://tests/test_single_driving_road_verification.gd` | Single driving road, collision/visual vertex equality, `abandoned_city/` textures, wheel alignment | **PASS** (`100%`) | All 5 checks passed |
| `res://tests/test_survival_three_difficulties_complete.gd` | Easy, Medium, and Hard difficulty gameplay rules, asteroids, Hard-only potholes, retry/pause | **PASS** (`100%`) | All 5 checks passed |
| `res://tests/test_survival_lives_and_recovery.gd` | Lives, crash recovery, overturn & extra-life ad across Easy, Medium, Hard | **PASS** | All 3 difficulties verified |
| `res://tests/test_survival_destination.gd` | Survival destination/finish line rules | **PASS** (`0 failure(s)`) | Passed |
| `res://tests/test_wooden_signboard_difficulty_menu.gd` | Survival difficulty menu UI & launch signals | **PASS** (`100%`) | All 4 checks passed |
| `res://tests/test_survival_endless_driving.gd` | Endless driving, zero-gap joins, zero countryside/wasteland assets | Banner printed; **1 pre-existing unrelated assertion log** | `Warning position Y must match terrain surface Y` (warnings intentionally disabled in Survival). Zero countryside/wasteland assets verified. |
| `res://tests/test_survival_mode_corrections.gd` | 12-point Survival checks & visual palette consistency | Banner printed; **1 pre-existing unrelated assertion log** | `Gas pedal uses Survival accelerator texture` (`test_issue_10_pedal_controls_styling` line 224); all terrain, grounding, and destroyed-city asset checks passed. |
| `res://tests/test_survival_collectibles.gd` | Coin/gem spawning, obstacle avoidance, cleanup, restart | **2 pre-existing failures** | Fuel refill assertions (`Fuel can restores 35` / `Fuel never exceeds max`); coin/gem/cleanup/restart checks passed. |
| `res://tests/test_main_menu_and_save.gd` | Non-Survival Main Menu & persistence | **PASS** | Isolation verified |
| `res://tests/test_phase2_shared_foundation.gd` | Shared terrain/vehicle foundation | **PASS** | Isolation verified |
| `res://tests/test_garage_new_vehicles.gd` | Garage & 19 vehicles | **PASS** | Isolation verified |
| `res://tests/test_indian_roads_integration.gd` | Indian Roads integration | **54 / 55 checks passed** | Pre-existing 54/55 result; no regression |

## 3. Difficulty, Terrain Stability & Collision Verification
Executed `verify_all_screenshots.gd` across Easy (`0`), Medium (`1`), and Hard (`2`) for 150 physics frames of forward acceleration in `1280x720` SubViewports:
- **Easy (`diff=0`):** `veh=(975.2, 339.5)`, `surf_y=384.1`, `fg_y=720.0`, `max_fg_dx=12.780`, `reversals=0`
- **Medium (`diff=1`):** `veh=(975.2, 339.5)`, `surf_y=384.1`, `fg_y=720.0`, `max_fg_dx=12.780`, `reversals=0`
- **Hard (`diff=2`):** `veh=(975.2, 339.5)`, `surf_y=384.1`, `fg_y=720.0`, `max_fg_dx=12.780`, `reversals=0`
- Lower foreground `ForegroundScroll` tracked camera progression monotonically with `0` horizontal reversals and fixed `y=720.0`.
- Vehicle wheels remained cleanly in contact with the rolling road surface across flat runway, uphill slope, central crest, and downhill dip with `0` segment gaps (`exit_pt.distance_to(entry_pt) < 0.01`).

## 4. Visual Verification & Screenshot Locations (`1280x720`)
Screenshots captured in `/home/johnwick/.gemini/antigravity-cli/brain/15c58c00-165e-4274-b116-f2475d24bfb0/scratch/` and visually inspected:
- Starting view (Easy, showing sky/sunbeams, water tower with full legs, ruined skyline, bridge, road, brick-concrete wall, foreground car wreck & barrel): `survival_preview_start_1280x720.png` and `verify_easy_start.png`
- Uphill/hill-crest/downhill driving view: `survival_preview_drive_1280x720.png` and `verify_easy_drive.png`
- Medium difficulty driving (`DIST: 9/1300M`, coins & shield gem visible): `verify_medium_drive.png`
- Hard difficulty driving (`DIST: 9/2000M`, coins & shield gem visible): `verify_hard_drive.png`
- Non-Survival isolation view (`Game.tscn`): `verify_endless_isolation.png`

## 5. Remaining Notes / Honest Limitations
- **Pre-existing unrelated test failures on `main`:** `test_survival_endless_driving.gd` line 98 (obstacle warning Y check while warnings are disabled), `test_survival_mode_corrections.gd` line 224 (HUD gas pedal texture path check), and `test_survival_collectibles.gd` (2 fuel-refill amount assertions) were already failing prior to this task and were left untouched per strict environment-only scope.
- **Image generation quota:** `generate_image` reached its 5-hour capacity limit after producing the daytime ruined skyline and fences/foliage sprite sheet; the broken elevated viaduct sprites were therefore constructed by texturing with `concrete_1.jpg` and `Concrete.png` from `aaaaa/terrain/` rather than AI-generated directly.
