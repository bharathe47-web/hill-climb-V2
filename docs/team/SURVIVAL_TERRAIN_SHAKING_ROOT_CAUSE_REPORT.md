# Survival Mode — Lower Terrain Shaking / Jittering Root Cause Report

## 1. Summary
During Survival Mode gameplay, the lower foreground terrain/ground strip (`DestroyedCityEnvironment/ForegroundSilhouetteLayer/ForegroundScroll` in [destroyed_city_environment.tscn](file:///home/johnwick/cloneeeeee/hill-climb-V2/scenes/environment/survival/destroyed_city_environment.tscn)) visibly shook, jittered, and vibrated horizontally against the retaining wall (`TerrainSegment`) while the vehicle drove through the level.

Note on reference video: `/mnt/data/Rec_2026-12-19_12-28-41.mp4` was not present on disk in this environment (`file does not exist`), so the investigation was performed directly against the Survival Mode scenes, scripts, and live Godot `4.8.stable` runtime diagnostics.

## 2. Files Inspected
- [Survival.tscn](file:///home/johnwick/cloneeeeee/hill-climb-V2/scenes/modes/survival/Survival.tscn) — Survival root scene hierarchy (`DestroyedCityEnvironment`, `TerrainGenerator`, `VehicleSlot`, `ObstacleContainer`, `FollowCamera`, `UILayer`).
- [destroyed_city_environment.tscn](file:///home/johnwick/cloneeeeee/hill-climb-V2/scenes/environment/survival/destroyed_city_environment.tscn) — Parallax layers (`SkyLayer`, `CloudLayer`, `DistantSkylineLayer`, `MidgroundLayer`, `ForegroundPropsLayer`), `ForegroundSilhouetteLayer/ForegroundScroll` (`RidgeA`, `RidgeB`, `FgCarWreckA/B`, `FgBarrelA/AB`, `FgBarrelB/BB`, `FgRockA/AB`, `FgChunkA/AB`, `FgBricksA/AB`, `FgTireA/AB`), and `AtmosphereOverlayLayer`.
- [DestroyedCityEnvironment.gd](file:///home/johnwick/cloneeeeee/hill-climb-V2/scripts/environment/DestroyedCityEnvironment.gd) — Parallax cloud drift, aspect-aware horizon alignment, and lower foreground strip scroll logic.
- [SurvivalController.gd](file:///home/johnwick/cloneeeeee/hill-climb-V2/scripts/modes/survival/SurvivalController.gd) — Survival run lifecycle, vehicle setup, camera reset, finish line, and process mode (`PROCESS_MODE_ALWAYS`).
- [SurvivalFinishLine.gd](file:///home/johnwick/cloneeeeee/hill-climb-V2/scripts/modes/survival/SurvivalFinishLine.gd) — Finish gate and end-of-run backdrop crossfade.
- [FollowCamera.gd](file:///home/johnwick/cloneeeeee/hill-climb-V2/scripts/core/FollowCamera.gd) — Camera follow smoothing, velocity lookahead, speed-sensitive zoom, and trauma shake in `_physics_process()`.
- [TerrainGenerator.gd](file:///home/johnwick/cloneeeeee/hill-climb-V2/scripts/terrain/TerrainGenerator.gd) — Procedural `TerrainSegment` spawning, attachment, and culling.
- [TerrainSegment.gd](file:///home/johnwick/cloneeeeee/hill-climb-V2/scripts/terrain/TerrainSegment.gd) — StaticBody2D road/collision geometry and `DESTROYED_CITY` visual delegation.
- [AbandonedCityTerrainVisuals.gd](file:///home/johnwick/cloneeeeee/hill-climb-V2/scripts/terrain/AbandonedCityTerrainVisuals.gd) — Static per-segment road crust, concrete/brick retaining wall, and world-space UV generation.
- [VehicleController.gd](file:///home/johnwick/cloneeeeee/hill-climb-V2/scripts/vehicle/VehicleController.gd) — Vehicle physics, suspension damping, nitro punch trigger, and visual wheel/body smoothing.
- [pothole_hazard.gd](file:///home/johnwick/cloneeeeee/hill-climb-V2/scripts/components/survival_obstacles/pothole_hazard.gd) — Hard-mode pothole camera trauma trigger (`add_trauma(0.35)`).
- [project.godot](file:///home/johnwick/cloneeeeee/hill-climb-V2/project.godot) — Viewport (`1280x720`, `canvas_items`, `expand`) and renderer (`mobile`) configuration.

## 3. Scene Hierarchy & Lower Terrain Layer Identification
1. **Drivable Terrain & Retaining Wall (`TerrainGenerator` -> `TerrainSegment`):**
   - `TerrainSegment` (`StaticBody2D`) holds `CollisionPolygon2D`, `SubsoilPolygon`, `AbandonedCityLayers` (`RetainingWallBrick`, `RetainingWallConcrete`, `RetainingWallMixed`, `EdgeConcreteBrick`, `EdgeBrickSoil`), `GroundPolygon`, `AbandonedCitySurfaceDetail`, `AbandonedCitySurfaceEdge`, and `DecorationsRoot`.
   - Built once per segment at fixed world coordinates with continuous world-`x` boundary functions (`crust_depth`, `concrete_depth`, `brick_depth`) and world-space UVs. Adjacent segments join with `0.00000` gap and never move per-frame.
2. **Lower Foreground Ground Layer (`DestroyedCityEnvironment/ForegroundSilhouetteLayer/ForegroundScroll`):**
   - `ForegroundSilhouetteLayer` is a screen-space `CanvasLayer` (`layer = 1`, `follow_viewport_enabled = false`) nested inside `DestroyedCityEnvironment` (`ParallaxBackground`).
   - `ForegroundScroll` (`Node2D`) holds two tiled `2048x230` (`scale = (1.0, 0.64)`) ground strips (`RidgeA` at `x = 1024`, `RidgeB` at `x = 3072`) plus foreground props (`FgCarWreckA/B`, barrels, rocks, concrete chunks, bricks, tire debris).
   - Updated every render frame in `DestroyedCityEnvironment._process(delta)`.

## 4. Identified Root Causes
Prior to the fix, `DestroyedCityEnvironment._process(delta)` updated `ForegroundScroll` via:
```gdscript
var cam_x: float = cam.get_screen_center_position().x
var wrapped_x: float = fposmod(cam_x * foreground_parallax_scale, foreground_wrap_width)
foreground_scroll.position.x = -wrapped_x
foreground_scroll.position.y = vp_h
```
Diagnostics (`diag_pre_draw.gd`, `diag_jitter.gd`, `diag_trauma.gd`, `diag_120fps.gd`, `compare_veh_cam.gd`) confirmed four compounding defects:

1. **Direct Coupling to Unfiltered `FollowCamera` Trauma Shake (Horizontal-Only Amplification):**
   - `FollowCamera._physics_process()` adds sinusoidal trauma shake (`shake_offset = Vector2(sin(_trauma_time * 1.7), cos(_trauma_time * 2.3)) * shake_mag`, up to `±7 px` at ~`7 Hz` from `PotholeHazard.add_trauma(0.35)` and `VehicleController` -> `trigger_nitro_punch()` -> `add_trauma(0.12)`) directly to `FollowCamera.global_position`.
   - World terrain (`TerrainSegment`) and `ParallaxLayer`s transform coherently in **both X and Y** scaled by `cam.zoom`.
   - Because `ForegroundScroll` lives inside a `CanvasLayer` with `position.y = vp_h` locked to the viewport bottom and `scale = 1.0`, multiplying `cam.get_screen_center_position().x` by `foreground_parallax_scale` (`1.24`) fed raw horizontal trauma oscillation into X only (with zero Y shake and no zoom scaling), causing the lower ground strip to vibrate horizontally out of phase against the retaining wall immediately behind it.

2. **Camera Zoom Mismatch Across Speed Changes & Nitro Boosts:**
   - `FollowCamera.zoom` dynamically varies from `1.20` (stationary) down to `0.85`–`1.04` (high speed / nitro punch).
   - World terrain moves on screen at `-delta_cam_x * cam.zoom.x`, whereas `ForegroundScroll` moved at `-delta_cam_x * 1.24` (unscaled by `cam.zoom.x`). Its apparent speed relative to the road shifted from `1.03x` at rest to `1.19x`–`1.46x` at speed and diverged sharply during zoom transitions (e.g., `seg_dx = +18.30` vs `fg_dx = +2.57` on nitro punch in `diag_long.gd`).

3. **`_process()` vs `_physics_process()` Cadence & Node-Order Desynchronization:**
   - `FollowCamera` updates `global_position` and `zoom` inside `_physics_process()` (fixed `60 Hz`, `position_smoothing_enabled = false`), whereas `DestroyedCityEnvironment` updated `ForegroundScroll` inside `_process()` (variable render rate) while ordered before `FollowCamera` in `Survival.tscn` (child index 1 vs 5).
   - At render rates above or mismatched with `60 Hz` (verified in `diag_120fps.gd` at `120 FPS`: `fg_dx` alternated `+0.000`, `-7.180`, `+0.000`, `-7.446`, `+0.000`, `-7.676`), `cam.get_screen_center_position().x` stepped discretely on physics ticks while `_process()` ran every render frame, causing `0 px` / multi-pixel strobing on the high-contrast foreground ground silhouettes.

4. **Lookahead Deceleration Reversals & Unconditional Pause Updates:**
   - During uphill climbs or braking (`compare_veh_cam.gd` ticks `174..184`, `diag_jitter.gd` frames `179..181` and `342..343`), `FollowCamera`'s velocity lookahead (`_smoothed_vel.x * 0.30`) contracted rapidly as `vx` dropped, pulling `cam.get_screen_center_position().x` backward even while the vehicle moved forward (`vx > 0`), causing sudden deceleration spikes and direction reversals in `ForegroundScroll`.
   - `DestroyedCityEnvironment` inherited `PROCESS_MODE_ALWAYS` from `SurvivalController`, so `_process()` also continued updating `CloudLayer.motion_offset.x` and overwriting `ForegroundScroll.position` and `motion_offset.y` even while paused or stationary.

## 5. Rules Out Other Hypothesized Causes
- **TerrainSegment / AbandonedCityTerrainVisuals:** Verified static per-segment world placement, `0.00000` seam gaps across adjacent segments, deterministic continuous layer curves, and no per-frame position/UV mutation.
- **Texture Wrapping / Seam Artifacts:** `RidgeA` (`x = 1024`) and `RidgeB` (`x = 3072`) both use the `2048x230` seamless `survival_city_fg_ground_strip.png` with matching `+2048` prop duplicates, wrapping seamlessly at `foreground_wrap_width = 2048.0`.
