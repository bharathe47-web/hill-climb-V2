# Survival Mode — Lower Foreground Terrain Unwanted Movement Bugfix Report

## 1. Original Issue Description
In Survival Mode, the lower foreground environmental ground layer (`DestroyedCityEnvironment/ForegroundSilhouetteLayer/ForegroundScroll`, containing the bottom soil strip, bushes, rocks, rusted barrels, car wreck, brick rubble, concrete chunks, and tires) exhibited unwanted shifting, lag-drift, and shaking relative to the main driving road and retaining wall during gameplay.

## 2. Supplied Reference Files Inspected
- Screenshot: `/home/johnwick/Downloads/WhatsApp Image 2026-12-19 at 15.55.41.jpeg` (green outline marking the lower foreground ground strip beneath the brick retaining wall).
- Screen recording: `/home/johnwick/Videos/Rec_2026-12-19_15-53-18.mp4` (inspected across 60 extracted frames at 2 FPS).

## 3. Exact Affected Scene & Node Names
- Scene: [scenes/environment/survival/destroyed_city_environment.tscn](file:///home/johnwick/cloneeeeee/hill-climb-V2/scenes/environment/survival/destroyed_city_environment.tscn)
- Affected Node: `DestroyedCityEnvironment/ForegroundSilhouetteLayer/ForegroundScroll` (and children `RidgeA`, `RidgeB`, `FgCarWreckA/B`, `FgBarrelA/AB/B/BB`, `FgRockA/AB`, `FgBushA/AB`, `FgChunkA/AB`, `FgBricksA/AB`, `FgTireA/AB`).

## 4. Original Movement Behavior
In `Rec_2026-12-19_15-53-18.mp4` (frames `f_01.png` → `f_05.png` → `f_15.png` → `f_25.png`), when the vehicle accelerated from rest or braked/stopped:
- The lower foreground strip scrolled significantly faster than the retaining wall (`1.24` un-zoomed multiplier vs camera zoom `1.2`→`1.04`).
- It lagged behind the camera and continued drifting/sliding after the vehicle slowed or stopped.
- During camera trauma shake (`trauma > 0`), its smoothing filter switched rates (`delta * 8.0` vs `delta * 2.0`), causing velocity kinks.

## 5. Confirmed Root Cause
1. **Triple Smoothing Lag & Velocity Kinks** ([DestroyedCityEnvironment.gd](file:///home/johnwick/cloneeeeee/hill-climb-V2/scripts/environment/DestroyedCityEnvironment.gd)):
   `DestroyedCityEnvironment._physics_process` filtered `cam.global_position.x` through two additional exponential/linear lerps (`_cam_target_offset_x` at `delta * 8.0` / `delta * 2.0`, and `_smoothed_cam_x` at `SCROLL_SMOOTHING_SPEED = 12.0`). Because `FollowCamera` already smooths `global_position` and adds velocity lookahead, adding extra smoothing caused `ForegroundScroll` to lag behind the road and continue sliding after the vehicle stopped.
2. **Zoom Mismatch & Excessive Multiplier**:
   `ForegroundScroll` sits in a screen-space `CanvasLayer` (`zoom = 1.0`), yet `DestroyedCityEnvironment._physics_process` updated it with `foreground_parallax_scale = 1.24` without multiplying `delta_x` by `cam.zoom.x`, causing its screen-space speed to diverge from the world-space retaining wall whenever `FollowCamera.zoom` changed (e.g., `1.2` → `1.04` during speed-zoom).

## 6. Scripts Responsible for the Movement
- [scripts/environment/DestroyedCityEnvironment.gd](file:///home/johnwick/cloneeeeee/hill-climb-V2/scripts/environment/DestroyedCityEnvironment.gd)
- [scripts/core/FollowCamera.gd](file:///home/johnwick/cloneeeeee/hill-climb-V2/scripts/core/FollowCamera.gd) (source of camera transform and trauma shake)

## 7. Actual Changes Implemented
- **[scripts/core/FollowCamera.gd](file:///home/johnwick/cloneeeeee/hill-climb-V2/scripts/core/FollowCamera.gd)**:
  - Added `clean_global_position: Vector2` updated in `snap_to_target()` and in `_physics_process()` immediately before `shake_offset` is applied.
- **[scripts/environment/DestroyedCityEnvironment.gd](file:///home/johnwick/cloneeeeee/hill-climb-V2/scripts/environment/DestroyedCityEnvironment.gd)**:
  - Removed `_smoothed_cam_x` and `_cam_target_offset_x` lag filters; `_get_trauma_free_camera_x()` now reads `cam.clean_global_position.x` directly (zero trauma shake, zero extra lag).
  - Multiplied `delta_x` by `cam.zoom.x * foreground_parallax_scale` and tuned `foreground_parallax_scale` default from `1.24` to `1.04` so `ForegroundScroll` matches the world-space retaining wall's screen-space motion with subtle 4% foreground depth.

## 8. Parent Hierarchy, Camera & Parallax Corrections
- Preserved `ForegroundSilhouetteLayer` (`CanvasLayer`, `layer = 1`) and `DestroyedCityEnvironment` (`ParallaxBackground`, `scroll_ignore_camera_zoom = true`) hierarchy without reparenting unrelated nodes.

## 9. Files Modified & Created
### Modified
- [scripts/core/FollowCamera.gd](file:///home/johnwick/cloneeeeee/hill-climb-V2/scripts/core/FollowCamera.gd)
- [scripts/environment/DestroyedCityEnvironment.gd](file:///home/johnwick/cloneeeeee/hill-climb-V2/scripts/environment/DestroyedCityEnvironment.gd)

### Created
- [docs/team/SURVIVAL_LOWER_TERRAIN_MOVEMENT_BUGFIX_REPORT.md](file:///home/johnwick/cloneeeeee/hill-climb-V2/docs/team/SURVIVAL_LOWER_TERRAIN_MOVEMENT_BUGFIX_REPORT.md)

## 10. Runtime Test Results
Executed after final edits:
- **Runtime Lower-Terrain Stability Suite** (`xvfb-run -a godot --path . -s .../verify_lower_terrain_fix.gd`): **PASS**
  - Test 1 (Init idle drift, 30 physics frames): `0.00000 px`
  - Test 3 (Camera trauma `0.85` vertical immunity): `0.00000 px`
  - Test 4 (Pause/resume jump): `0.00000 px`
  - Test 5 & 6 (Restart + Easy/Medium/Hard, no duplicate `ForegroundScroll`): **PASS**
- **Three-Difficulty Regression** (`godot --headless -s tests/test_survival_three_difficulties_complete.gd`): **PASS** (5/5 stages).
- **Core Game Loop Regression** (`godot --headless -s tests/test_game_loop.gd`): **PASS** (Endless Mode untouched).

## 11. Before-and-After Evidence
- Before: `/home/johnwick/Videos/Rec_2026-12-19_15-53-18.mp4` (`f_01.png`–`f_45.png`) and `/home/johnwick/Downloads/WhatsApp Image 2026-12-19 at 15.55.41.jpeg`.
- After: `lower_terrain_fixed.png` captured via `verify_lower_terrain_fix.gd` showing `ForegroundScroll` cleanly aligned beneath the retaining wall with `0.00000 px` idle/trauma/pause drift.

## 12. Remaining Limitations & Final Status
- **Final Status**: **PASS**
- Interactive manual playthrough on target mobile/desktop devices is recommended to confirm subjective feel across all aspect ratios.
