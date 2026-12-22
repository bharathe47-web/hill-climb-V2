# Survival Mode — Lower Terrain Shaking / Jittering Fix Report

## 1. Summary
Fixed the lower foreground ground layer shaking/jittering in Survival Mode exclusively inside [DestroyedCityEnvironment.gd](file:///home/johnwick/cloneeeeee/hill-climb-V2/scripts/environment/DestroyedCityEnvironment.gd), without touching `FollowCamera.gd`, `VehicleController.gd`, `TerrainSegment.gd`, `TerrainGenerator.gd`, Endless Mode, Indian Roads, Garage, or Main Menu.

## 2. Files Modified
- [DestroyedCityEnvironment.gd](file:///home/johnwick/cloneeeeee/hill-climb-V2/scripts/environment/DestroyedCityEnvironment.gd) — Survival-only environment script.

No other project scripts, scenes, assets, or `project.godot` settings were modified for this fix.

## 3. Exact Technical Explanation of the Fix
1. **Synchronized Physics Execution Order (`_physics_process` + `process_physics_priority = 100`):**
   - Set `process_physics_priority = 100` in `_ready()` so `DestroyedCityEnvironment._physics_process(delta)` always runs strictly after `FollowCamera._physics_process(delta)` (priority `0`) on the exact same physics tick cadence as `FollowCamera`, `VehicleController`, and `TerrainSegment`.
   - Moved `ForegroundScroll` horizontal scroll updates from `_process(delta)` into `_physics_process(delta)`, eliminating `_process()` vs `_physics_process()` cadence mismatches and 1-frame stale reads.

2. **Trauma-Free World Progression Tracking (`_get_trauma_free_camera_x`):**
   - When `FollowCamera.trauma <= 0.0001`, tracks `cam.global_position.x` directly and maintains `_cam_target_offset_x = cam_x - target_node.global_position.x`.
   - While `FollowCamera.trauma > 0.0001` (pothole impacts, nitro punch), excludes high-frequency trauma `shake_offset.x` by advancing from `target_node.global_position.x + _cam_target_offset_x` while gently low-pass tracking slow lookahead drift (`lerpf(..., delta * 2.0)`). When trauma ends, `_cam_target_offset_x` smoothly reconverges (`lerpf(..., delta * 8.0)`) so trauma recovery produces zero post-shake jump.

3. **Exponential Scroll Smoothing & Teleport Snap Protection:**
   - Added exponential smoothing (`SCROLL_SMOOTHING_SPEED = 12.0`) on `_smoothed_cam_x` to damp abrupt velocity-lookahead contractions on steep hills and hard landings while preserving instant snapping (`TELEPORT_SNAP_THRESHOLD = 80.0`) on run start, restart, and vehicle rollover recovery.

4. **Zoom-Consistent Incremental Integration:**
   - Integrated incremental scroll distance as:
     ```gdscript
     _fg_scroll_px = fposmod(_fg_scroll_px + delta_x * foreground_parallax_scale * zoom_x, foreground_wrap_width)
     ```
     so the foreground ground strip maintains a consistent `1.24x` apparent parallax ratio relative to the zoomed road across all speeds (`zoom` from `1.20` down to `0.85`–`1.04`) and nitro boosts without scale jumps.

5. **Eliminated Unnecessary Updates & Pause Drift:**
   - Added `get_tree().paused` early guards in both `_process()` and `_physics_process()` so clouds and foreground scrolling stop cleanly while paused (despite inheriting `PROCESS_MODE_ALWAYS` from `SurvivalController`).
   - Cached `_last_vp_h` in `_sync_viewport_layout()` so `motion_offset.y` and `foreground_scroll.position.y` are only updated when viewport height changes, and `foreground_scroll.position` is only written when changed (`not is_equal_approx`).

## 4. Before-and-After Behavior
| Scenario | Before Fix | After Fix |
| --- | --- | --- |
| **Pothole / Nitro Camera Trauma (`0.12`–`0.35`)** | `ForegroundScroll` vibrated horizontally at `1.24 * shake_offset.x` (~`7 Hz`, up to `±8.7 px`) with zero matching Y motion or zoom scaling. | `ForegroundScroll` scrolls smoothly (`-13.78 -> -13.67 -> ... -> -13.18 -> -13.42 -> -13.54 px/frame`) with zero horizontal shake or post-trauma pop. |
| **High-Refresh Render Rate (`120 FPS` vs `60 Hz` Physics)** | `_process()` sampled physics-stepped `get_screen_center_position().x`, alternating with `CloudLayer` drift on 0-tick frames. | Updated strictly in `_physics_process()` after `FollowCamera` (`priority = 100`), staying locked to `TerrainSegment` and `ParallaxLayer` cadence. |
| **Speed / Zoom Changes & Uphill Bumps** | Unzoomed `1.24 * cam_x` varied relative to road speed (`1.03x`–`1.46x`) and jerked backward on lookahead drops (`4` reversals, `19` jitter frames in 400 frames). | Smoothly damped, zoom-consistent incremental scroll (`max_spike = 1.400 px/frame` Easy, `2.529 px/frame` Medium, `2.531 px/frame` Hard; `0` sudden jumps). |
| **Pause & Restart** | Clouds drifted while paused; `position` overwritten every frame. | Completely frozen while paused; snaps cleanly on restart/recovery. |

## 5. Remaining Issues
None identified in Survival Mode's lower foreground ground layer or terrain visuals. Note that `FollowCamera.gd` (shared across all modes) still runs in `_physics_process()` without global `physics_interpolation` in `project.godot`, which was intentionally left unchanged per the Survival-only scope rules.
