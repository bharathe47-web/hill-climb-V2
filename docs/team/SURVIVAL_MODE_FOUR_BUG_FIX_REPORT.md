# Survival Mode — Four Major Bug Fixes Report

## 1. Project Baseline

- **Project Root**: `/home/johnwick/cloneeeeee/hill-climb-V2`
- **Godot Version**: `4.8.stable.arch_linux.6b1d9928d` (`project.godot` targets `4.7`, Mobile renderer)
- **Git Branch**: `main`
- **Original HEAD Commit**: `f286e6c297e7021f4e16ff71da3a4bb58aaf1027` (`Merge pull request #20 from bharathe47-web/indian-bugs-upgrade`)
- **Initial Working-Tree Status**: Pre-existing user modifications in `destroyed_city_environment.tscn`, `DestroyedCityEnvironment.gd`, `survival_fuel_can.tscn`, `FuelPickup.tscn`, `SurvivalCollectible.gd`, `FuelPickup.gd`, `TerrainSegment.gd`, `SurvivalController.gd`, `AbandonedCityTerrainVisuals.gd`, `WastelandTerrainVisuals.gd`, obstacle scenes/scripts, and `docs/team/*` were present and preserved untouched.

---

## 2. Root-Cause Analysis

### Bug 1: All falling obstacles are too small
- **Affected Files**:
  - `scripts/components/survival_obstacles/SurvivalCityFallingObstacle.gd`
  - `scenes/modes/survival/obstacles/SurvivalFallingMetalSheet.tscn`
  - `scenes/modes/survival/obstacles/SurvivalFallingACUnit.tscn`
  - `scenes/modes/survival/obstacles/SurvivalFallingSatelliteDish.tscn`
  - `scenes/modes/survival/obstacles/SurvivalFallingConcreteChunks.tscn`
  - `scenes/modes/survival/obstacles/SurvivalRollingGiantTire.tscn`
  - `scenes/modes/survival/obstacles/SurvivalRustyRollingBarrel.tscn`
- **Root Cause**:
  1. Across the newly extracted obstacle sprites, the `main` textures are ~230–292 px while `pose_02..05` and `variant_02..03` (and `concrete_chunk_medium_01`) are ~114–166 px (roughly half the dimensions of `main`). `SurvivalCityFallingObstacle.gd` randomly assigned `pose_textures` in `_ready()` without normalizing `Sprite2D.scale`, causing most spawned obstacles to render at ~28–45 px.
  2. Base `Sprite2D.scale` values (`0.23`–`0.42`) and `CollisionShape2D` dimensions (`56×54`, `r=27`, `r=35`, `23×68`) in the `.tscn` scenes were also undersized relative to the player vehicles (`BlueFlameTruck` ~128×80 px, `TrophyTruck` ~120×65 px) and camera zoom (`1.2`).

### Bug 2: Giant Tire and Rusty Tank/Barrel roll on terrain instead of falling from the sky
- **Affected Files**:
  - `scenes/modes/survival/obstacles/SurvivalRollingGiantTire.tscn`
  - `scenes/modes/survival/obstacles/SurvivalRustyRollingBarrel.tscn`
  - `scripts/components/survival_obstacles/SurvivalCityRollingObstacle.gd`
- **Root Cause**:
  - Both scenes used `SurvivalCityRollingObstacle.gd`, whose `setup_spawn()` ignored `spawn_y` and placed the obstacle directly on the road contour (`Vector2(spawn_x, sy - visual_radius)`), and whose `_physics_process()` moved it horizontally along `terrain_generator.get_surface_y_at_world_x()` rather than descending from the sky.

### Bug 3: Falling obstacle collisions are not reducing player lives correctly
- **Affected Files**:
  - `scripts/components/survival_obstacles/SurvivalCityFallingObstacle.gd`
  - `scripts/components/survival_obstacles/SurvivalCityProximityHazard.gd`
  - `scripts/components/survival_obstacles/SurvivalCityRollingObstacle.gd`
  - `scripts/modes/survival/SurvivalController.gd`
- **Root Cause**:
  1. **Signal ordering bug**: `_try_hit()` / `_try_hit_vehicle()` set `can_damage_vehicle = false` *before* calling `obstacle_hit.emit(obstacle_id, global_position)`. `SurvivalController._on_obstacle_reported_hit()` immediately checked `actual_obs.get("can_damage_vehicle")` and returned early every time, so `register_obstacle_hit()` was never reached.
  2. **Global cooldown blocking distinct obstacles**: `SurvivalController.register_obstacle_hit()` applied a global `is_invulnerable` (`0.8s`) gate to all obstacle hits, which would block a second distinct obstacle colliding within `0.8s` of the first.

### Bug 4: Warning-sign system stopped working after the latest update
- **Affected Files**:
  - `scripts/modes/survival/SurvivalController.gd`
  - `scripts/modes/survival/SurvivalDifficultyConfig.gd`
  - `scripts/components/survival_obstacles/SurvivalCityFallingObstacle.gd`
- **Root Cause**:
  1. Commit `014c2bd` removed the warning-sign instantiation, `warning_requested.emit(...)`, and `SFX_WARNING` playback from `SurvivalController._trigger_obstacle_spawn()`.
  2. `SurvivalDifficultyConfig.gd` had `"food_warnings": false` for `EASY`, `MEDIUM`, and `HARD`.
  3. `SurvivalCityFallingObstacle.gd` lacked `calculate_predicted_landing()` and `get_time_to_impact()`, which `_trigger_obstacle_spawn()` queries to position and time the warning marker.

---

## 3. Implementation Details

### Files Modified
1. **[SurvivalCityFallingObstacle.gd](file:///home/johnwick/cloneeeeee/hill-climb-V2/scripts/components/survival_obstacles/SurvivalCityFallingObstacle.gd)**:
   - Added `@export var target_visual_size: float = 96.0` and `_apply_normalized_sprite_scale()` (uniform scaling preserving aspect ratio across all `pose_textures` and `landed_texture`).
   - Added `calculate_predicted_landing()` and `get_time_to_impact()` for accurate warning-sign placement and timing.
   - Fixed `_try_hit()` to emit `obstacle_hit` before setting `can_damage_vehicle = false`, while keeping `_has_hit = true` and disabling `Hitbox` monitoring to prevent duplicate hits.
2. **[SurvivalCityProximityHazard.gd](file:///home/johnwick/cloneeeeee/hill-climb-V2/scripts/components/survival_obstacles/SurvivalCityProximityHazard.gd)** & **[SurvivalCityRollingObstacle.gd](file:///home/johnwick/cloneeeeee/hill-climb-V2/scripts/components/survival_obstacles/SurvivalCityRollingObstacle.gd)**:
   - Fixed `_try_hit_vehicle()` / `_try_hit()` to emit `obstacle_hit` before setting `can_damage_vehicle = false`.
3. **Falling Obstacle Scenes (Size & Collision Shape Updates)**:
   - [SurvivalFallingMetalSheet.tscn](file:///home/johnwick/cloneeeeee/hill-climb-V2/scenes/modes/survival/obstacles/SurvivalFallingMetalSheet.tscn): `target_visual_size = 102.0`, `RectangleShape2D(84, 84)`, `GroundShadow.base_scale = Vector2(0.75, 0.5)`.
   - [SurvivalFallingACUnit.tscn](file:///home/johnwick/cloneeeeee/hill-climb-V2/scenes/modes/survival/obstacles/SurvivalFallingACUnit.tscn): `target_visual_size = 98.0`, `RectangleShape2D(82, 82)`, `GroundShadow.base_scale = Vector2(0.72, 0.5)`.
   - [SurvivalFallingSatelliteDish.tscn](file:///home/johnwick/cloneeeeee/hill-climb-V2/scenes/modes/survival/obstacles/SurvivalFallingSatelliteDish.tscn): `target_visual_size = 96.0`, `CircleShape2D(radius = 40.0)`, `GroundShadow.base_scale = Vector2(0.68, 0.48)`.
   - [SurvivalFallingConcreteChunks.tscn](file:///home/johnwick/cloneeeeee/hill-climb-V2/scenes/modes/survival/obstacles/SurvivalFallingConcreteChunks.tscn): `target_visual_size = 92.0`, `CircleShape2D(radius = 38.0)`, `GroundShadow.base_scale = Vector2(0.68, 0.48)`.
4. **Giant Tire & Rusty Barrel Sky-Falling Conversion**:
   - [SurvivalRollingGiantTire.tscn](file:///home/johnwick/cloneeeeee/hill-climb-V2/scenes/modes/survival/obstacles/SurvivalRollingGiantTire.tscn): Switched script to `SurvivalCityFallingObstacle.gd`, `target_visual_size = 112.0`, `fall_speed = 430.0`, `rotation_speed = 1.6`, `CircleShape2D(radius = 50.0)`, added `GroundShadow`, `impact_texture = giant_tire_dust.png`.
   - [SurvivalRustyRollingBarrel.tscn](file:///home/johnwick/cloneeeeee/hill-climb-V2/scenes/modes/survival/obstacles/SurvivalRustyRollingBarrel.tscn): Switched script to `SurvivalCityFallingObstacle.gd`, `target_visual_size = 100.0`, `fall_speed = 445.0`, `rotation_speed = 1.2`, `landed_texture = rusty_barrel_damaged.png`, `impact_texture = rusty_barrel_impact.png`, `CapsuleShape2D(radius = 32.0, height = 92.0)`, added `GroundShadow`.
5. **[SurvivalController.gd](file:///home/johnwick/cloneeeeee/hill-climb-V2/scripts/modes/survival/SurvivalController.gd)**:
   - Added `_damaged_obstacle_ids: Dictionary` (cleared in `start_run()`) so each distinct `obstacle_node` can reduce at most 1 life without being blocked by a global cooldown, while `is_invulnerable` continues to debounce non-obstacle/null hits (e.g., rollover/crash).
   - Restored warning-sign spawning in `_trigger_obstacle_spawn()` gated by `difficulty_config.get("food_warnings", true)`, spawning `warning_scene` at `landing_pos` with `z_index = 6` inside `obstacle_container` and playing `SFX_WARNING`.
6. **[SurvivalDifficultyConfig.gd](file:///home/johnwick/cloneeeeee/hill-climb-V2/scripts/modes/survival/SurvivalDifficultyConfig.gd)**:
   - Restored `"food_warnings": true` for `EASY`, `MEDIUM`, and `HARD` while keeping `"unburned_asteroid_warnings": false`, `"burning_asteroid_warnings": false`, and Hard-exclusive Portal Combat/potholes unchanged.

---

## 4. Testing and Results

### Tests Executed (After Final Edits)
1. **4-Bug Verification Suite** (`godot --headless --path . -s .../verify_four_bugs.gd`): **PASSED**
   - **Test A**: Verified all 6 falling obstacles (`MetalSheet`, `ACUnit`, `SatelliteDish`, `ConcreteChunks`, `GiantTire`, `RustyBarrel`) normalize every pose uniformly (preserving aspect ratio) to `92–112 px` with matching `Hitbox` collision masks.
   - **Test B & C**: Verified `SurvivalRollingGiantTire` and `SurvivalRustyRollingBarrel` spawn high above terrain, descend vertically without rolling, detect ground contact, disarm damage, and clean up.
   - **Test D, E, F**: Verified single collision reduces 1 life (`3 -> 2`), repeated collisions from the same obstacle do not reduce extra lives, and 3 distinct obstacles colliding immediately (`< 0.8s`) each reduce 1 life (`3 -> 2 -> 1 -> 0`).
   - **Test G & H**: Verified `warning_requested` signal, `ObstacleWarning` node visibility, `z_index >= 5`, and full cleanup on `restart_run()`.
   - **Test I**: Verified Easy, Medium, and Hard difficulty configs.
2. **Core Game Loop Integration** (`godot --headless --path . -s tests/test_game_loop.gd`): **PASSED** (Endless Mode unaffected).
3. **Survival Endless Driving & Terrain** (`godot --headless --path . -s tests/test_survival_endless_driving.gd`): **PASSED**.

### Remaining Manual Visual Checks
- Launch Survival Mode in Godot editor/runtime (`Survival.tscn` / via Main Menu) to visually confirm obstacle proportions relative to all selectable vehicles, airborne descent + ground landing animations for Giant Tire and Rusty Barrel, warning-sign legibility over the destroyed city road, and HUD heart decrement on live impacts.

---

## 5. File Protection Audit

- **Modified Files (for these 4 fixes)**:
  - `scripts/components/survival_obstacles/SurvivalCityFallingObstacle.gd`
  - `scripts/components/survival_obstacles/SurvivalCityProximityHazard.gd`
  - `scripts/components/survival_obstacles/SurvivalCityRollingObstacle.gd`
  - `scenes/modes/survival/obstacles/SurvivalFallingMetalSheet.tscn`
  - `scenes/modes/survival/obstacles/SurvivalFallingACUnit.tscn`
  - `scenes/modes/survival/obstacles/SurvivalFallingSatelliteDish.tscn`
  - `scenes/modes/survival/obstacles/SurvivalFallingConcreteChunks.tscn`
  - `scenes/modes/survival/obstacles/SurvivalRollingGiantTire.tscn`
  - `scenes/modes/survival/obstacles/SurvivalRustyRollingBarrel.tscn`
  - `scripts/modes/survival/SurvivalController.gd`
  - `scripts/modes/survival/SurvivalDifficultyConfig.gd`
  - `docs/team/SURVIVAL_MODE_FOUR_BUG_FIX_REPORT.md` (new report)
- **Unrelated Files**: Main Menu, Garage, Endless Mode, Indian Roads, Shared HUD, Vehicle Physics, and existing user modifications were preserved untouched.
- **Git Operations**: No `git commit`, `git push`, or destructive Git commands were executed.

---

## 6. Final Status

1. **Bug 1 (Falling obstacles too small)**: **IMPLEMENTED BUT NEEDS MANUAL VISUAL VERIFICATION** (all sizes, aspect ratios, and collision shapes verified via headless suite; visual proportions in-game recommended for final sign-off).
2. **Bug 2 (Giant tire & rusty barrel rolling instead of falling)**: **FIXED AND VERIFIED** (headless physics & landing verified; visual check recommended).
3. **Bug 3 (Falling obstacle collisions not reducing lives)**: **FIXED AND VERIFIED** (single, duplicate, and multi-obstacle collision flows verified).
4. **Bug 4 (Warning-sign system stopped working)**: **FIXED AND VERIFIED** (signal, node spawning, z-order, and restart cleanup verified).
