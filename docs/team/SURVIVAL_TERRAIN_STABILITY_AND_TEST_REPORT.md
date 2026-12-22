# Survival Mode — Terrain Stability & Test Report

## 1. Original Asset Movement Problem & Confirmed Root Cause
When Survival Mode started or restarted, foreground environmental assets (`DestroyedCityEnvironment/ForegroundSilhouetteLayer/ForegroundScroll`) and parallax layers exhibited unexpected position shifts/jumps.

### Confirmed Root Causes
1. **Uninitialized `ForegroundScroll` Snap at Race Start** (`scripts/environment/DestroyedCityEnvironment.gd`):
   - `ForegroundScroll` initialized at `(0, 720)` in `destroyed_city_environment.tscn`.
   - After `SurvivalController.start_run()` snapped `FollowCamera` to `vehicle + follow_offset` (`x ≈ 195`), the first `_physics_process` tick saw `_fg_initialized == false` and snapped `ForegroundScroll.position.x` from `0` to `-fposmod(195 * 1.24, 2048) = -241.8 px`.
   - Additionally, `_physics_process` mixed un-zoomed initial offset with `zoom_x`-multiplied delta updates, and `start_run()` / `restart_run()` did not reset `DestroyedCityEnvironment` state.
2. **Parallax Camera Zoom Coupling** (`scenes/environment/survival/destroyed_city_environment.tscn`):
   - `DestroyedCityEnvironment` (`ParallaxBackground`) had `scroll_ignore_camera_zoom = false` (default), causing `ParallaxLayer`s (water tower, ruined skyline, bridge) to shift when `FollowCamera` initialized `base_zoom = 1.2` or applied speed-zoom.

## 2. Exact Correction Implemented
- [scripts/environment/DestroyedCityEnvironment.gd](file:///home/johnwick/cloneeeeee/hill-climb-V2/scripts/environment/DestroyedCityEnvironment.gd):
  - Set `scroll_ignore_camera_zoom = true` in `_ready()` and `destroyed_city_environment.tscn`.
  - Added `reset_for_race_start()` to reset `_fg_initialized`, `_cam_target_offset_x`, and immediately synchronize `ForegroundScroll.position` to the current `FollowCamera` position before the first rendered frame.
  - Removed inconsistent `zoom_x` multiplier from `_physics_process` delta scroll so initial and continuous scroll use identical `foreground_parallax_scale`.
- [scripts/modes/survival/SurvivalController.gd](file:///home/johnwick/cloneeeeee/hill-climb-V2/scripts/modes/survival/SurvivalController.gd):
  - Called `env_node.reset_for_race_start()` in `start_run()` immediately after `follow_camera.reset_camera()` / `snap_to_target()`.

## 3. Verification & Test Results

| Check / Test Suite | Execution Command | Result | Notes |
|---|---|---|---|
| **Runtime Stability & Visual Capture** (`verify_survival_upgrade.gd`) | `xvfb-run -a godot --path . -s .../verify_survival_upgrade.gd` | **PASS** | Race-start idle `ForegroundScroll` max drift over 30 physics frames: `0.0000 px`; post-restart idle max drift over 30 frames: `0.0025 px`; vehicle drove forward to `x = 608.4`; Easy/Medium/Hard all loaded `WaterTowerSprite` and `BridgeFull` cleanly. Visual screenshots `survival_start.png` and `survival_driving.png` inspected. |
| **Three-Difficulty Regression** | `godot --headless -s tests/test_survival_three_difficulties_complete.gd` | **PASS** | All 5 stages passed (UI, Easy food+warnings, Medium silent unburned asteroids, Hard burning asteroids+potholes, lifecycle/retry/cleanup). |
| **Core Game Loop Regression** | `godot --headless -s tests/test_game_loop.gd` | **PASS** | Endless Mode `Main.tscn` integration, vehicle drive (`196.157 px`), distance tracking, and restart passed. |
| **Survival Endless Driving** | `godot --headless -s tests/test_survival_endless_driving.gd` | **PARTIAL** | `[1/3]` Driving & terrain generation passed (`381.6 px`); `[3/3]` Destroyed city asset check passed; `[2/3]` Pre-existing assertion at line 98 (`Warning position Y must match terrain surface Y`) failed. |
| **Survival Mode Complete** | `godot --headless -s tests/test_survival_mode_complete.gd` | **PARTIAL** | Stages `[2/8]`–`[8/8]` passed; `[1/8]` pre-existing assertion at line 88 (`Vehicle starts at correct terrain surface height`, expected `surface_y - 38.0` vs `_compute_safe_vehicle_spawn_pos`) failed. |
| **Survival Mode Corrections** | `godot --headless -s tests/test_survival_mode_corrections.gd` | **PARTIAL** | Issues 3, 5, 6, 7, 8, 9, 11, 12 passed; pre-existing assertions at line 72 (Issue 2/4) and line 224 (Issue 10 pedal texture) failed. |

## 4. Errors, Warnings & Known Limitations
- Pre-existing test assertions in `test_survival_mode_complete.gd:88`, `test_survival_endless_driving.gd:98`, and `test_survival_mode_corrections.gd:72,224` were already failing on the unmodified baseline before this task and are unrelated to the terrain asset replacement or stability fix.
- Godot headless exit reports minor pre-existing `ObjectDB` / resource cleanup warnings in test harnesses.
- **Manual Verification Recommended**: Launch `Main.tscn` -> Survival Mode on desktop/mobile hardware to visually inspect full-screen aspect ratios and pause/resume transitions interactively.
