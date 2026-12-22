# Survival Mode — Lower Terrain Shaking Fix Test Report

## 1. Test Environment
- **Engine:** Godot `v4.8.stable` (`/usr/bin/godot`, headless + `xvfb-run` Vulkan Forward Mobile on AMD Radeon 610M)
- **Project:** `/home/johnwick/cloneeeeee/hill-climb-V2`
- **All tests run after final edit** to [DestroyedCityEnvironment.gd](file:///home/johnwick/cloneeeeee/hill-climb-V2/scripts/environment/DestroyedCityEnvironment.gd).

## 2. Targeted Stability & Motion Tests (Scratch Diagnostics)
1. **Survival Multi-Difficulty Lower Terrain Stability Verification (`test_survival_terrain_stability.gd`):**
   - Covers: Easy (`0`), Medium (`1`), Hard (`2`); acceleration, high-speed driving, jumping/landing, trauma (`0.35`) and nitro punch, braking/reverse, low-speed movement, `2048 px` wrap transitions, `TerrainSegment` seam continuity, pause stability, and restart reset.
   - **Results:**
     - **EASY:** PASS (`max_spike = 1.400 px/frame`, `wraps = 1`, `max_seg_gap = 0.00000`, `veh_dist = 1481.9 px`)
     - **MEDIUM:** PASS (`max_spike = 2.529 px/frame`, `wraps = 0`, `max_seg_gap = 0.00000`, `veh_dist = 1445.2 px`)
     - **HARD:** PASS (`max_spike = 2.531 px/frame`, `wraps = 0`, `max_seg_gap = 0.00000`, `veh_dist = 1433.0 px`)
     - **Exit code:** `0` (`ALL SURVIVAL STABILITY CHECKS PASSED!`)
2. **Trauma Shake & Recovery Frame-by-Frame Verification (`diag_trauma.gd`, `xvfb-run`):**
   - Triggered `cam.add_trauma(0.35)` at frame 150 while accelerating.
   - Verified `fg_dx` remained strictly monotonic and smooth through trauma and recovery (`-13.78` -> `-13.18` -> `-13.42` -> `-13.71 px/frame`, `< 0.25 px` frame-to-frame delta change, zero vibration and zero post-trauma snap).
3. **120 FPS Render-Loop Sync Verification (`diag_120fps.gd`, `xvfb-run`):**
   - Verified `ForegroundScroll` and `TerrainSegment` update in exact lockstep on physics ticks (`priority = 100`) with zero `_process()` vs `_physics_process()` desync.
4. **Visual Render Check (`capture_after_fix.gd`, `xvfb-run`):**
   - Visually inspected `after_fix_1280x720.png`: road crust, concrete/brick retaining wall, soil, foreground grass strip (`RidgeA/B`), wrecked sedan, barrels, rubble, and HUD all render cleanly with zero gaps or clipping.

## 3. Existing Survival Mode Test Suite Results
Command: `godot --headless --path /home/johnwick/cloneeeeee/hill-climb-V2 --script <test>`

| Test Script | Result | Observed Notes |
| --- | --- | --- |
| `res://tests/test_survival_mode_complete.gd` | **PASS** | All 8 sections passed (`ALL SURVIVAL MODE TESTS COMPLETED WITH 100% SUCCESS!`). |
| `res://tests/test_single_driving_road_verification.gd` | **PASS** | All 5 checks passed (`ALL SINGLE DRIVING ROAD TESTS PASSED (100% SUCCESS)!`). |
| `res://tests/test_survival_three_difficulties_complete.gd` | **PASS** | Easy, Medium, Hard & lifecycle passed (`ALL THREE-DIFFICULTY SURVIVAL MODE TESTS PASSED (100% SUCCESS)!`). |
| `res://tests/test_survival_lives_and_recovery.gd` | **PASS** | Easy, Medium, Hard lives, crash recovery, overturn & extra-life ad passed. |
| `res://tests/test_survival_destination.gd` | **PASS** | `Survival destination: PASS (0 failure(s))` across 800m / 1300m / 2000m & Game Over. |
| `res://tests/test_wooden_signboard_difficulty_menu.gd` | **PASS** | All 4 sections passed (`ALL WOODEN SIGNBOARD DIFFICULTY MENU TESTS PASSED 100%!`). |
| `res://tests/test_survival_mode_corrections.gd` | **PASS (with 2 pre-existing unrelated assertion logs)** | Environment/terrain/art/food/HUD checks passed; 2 pre-existing unrelated assertion logs (`Old segments behind vehicle must be culled/recycled` due to `despawn_behind_distance = 40000.0`, and `Gas pedal uses Survival accelerator texture`). |
| `res://tests/test_survival_endless_driving.gd` | **PASS (with 1 pre-existing unrelated assertion log)** | Driving & zero-countryside-asset checks passed; 1 pre-existing unrelated assertion log (`Warning position Y must match terrain surface Y` after warning markers were removed). |

## 4. Non-Survival Regression Test Results
| Test Script | Mode / Area | Result | Observed Notes |
| --- | --- | --- | --- |
| `res://tests/test_main_menu_and_save.gd` | Main Menu & SaveManager | **PASS** | `ALL MAIN MENU & PERSISTENCE TESTS PASSED!` |
| `res://tests/test_garage_new_vehicles.gd` | Garage & All 19 Vehicles | **PASS** | `New vehicles: PASS (0 failure(s))` |
| `res://tests/test_phase2_shared_foundation.gd` | Endless Map & Shared Foundation | **PASS (with 2 pre-existing legacy UI/obstacle assertion logs)** | Endless Map launch, 3-life & ad seam checks passed; 2 pre-existing legacy assertion logs (`EndlessModeButton` replaced by signboard UI, `obstacle_scenes` defaults populated). |
| `res://tests/test_indian_roads_integration.gd` | Indian Roads V2 (all 6 states) | **54 / 55 checks passed** | All 6 states drive, map/pause/retry/menu/Endless checks passed; 1 pre-existing unrelated asset assertion (`Tamil Nadu Madurai uses supplied Meenakshi Amman Temple asset`). |

## 5. Remaining Issues / Scope Check
- `git status -s` / `git diff --stat` confirmed the only file modified by this task is `scripts/environment/DestroyedCityEnvironment.gd` (Survival-only); pre-existing uncommitted files from the prior Abandoned City terrain work remain untouched, and no commits were made.
