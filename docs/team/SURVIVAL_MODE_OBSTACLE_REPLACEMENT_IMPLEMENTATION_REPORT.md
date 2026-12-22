# Survival Mode — Old Obstacle Replacement with 8 Abandoned-City Obstacle Characters

## 1. Project & Baseline Metadata
- **Project Path**: `/home/johnwick/cloneeeeee/hill-climb-V2`
- **Godot Version**: `4.8.stable.arch_linux.6b1d9928d`
- **Git Branch**: `main`
- **Baseline HEAD Commit**: `f286e6c297e7021f4e16ff71da3a4bb58aaf1027`
- **Existing Working-Tree Status**: Pre-existing user/earlier-task modifications (`destroyed_city_environment.tscn`, `DestroyedCityEnvironment.gd`, `AbandonedCityTerrainVisuals.gd`, `survival_fuel_can.tscn`, `FuelPickup.tscn`, `SurvivalCollectible.gd`, `FuelPickup.gd`, `TerrainSegment.gd`, `docs/team/*`) were preserved untouched.

## 2. Original Survival Mode Obstacle Architecture & Previous Characters
Previously, `SurvivalController.gd` defined `DEFAULT_OBSTACLES` pointing to 8 Indian food hazard scenes (`idli_obstacle.tscn`, `dosa_obstacle.tscn`, `vada_obstacle.tscn`, `samosa_obstacle.tscn`, `murukku_obstacle.tscn`, `pani_puri_obstacle.tscn`, `jalebi_obstacle.tscn`, `coconut_obstacle.tscn`) using `FoodObstacle` (`scripts/components/survival_obstacles/food_obstacle.gd`). All 8 were sky-falling obstacles spawned via `_spawn_obstacle_at(target_x)` into `ObstacleContainer`, reporting hits via `signal obstacle_hit(obstacle_id, hit_position)` to `_on_obstacle_reported_hit()`.

## 3. New Obstacle Asset Inventory & Sprite Extraction Summary
Source sheets in `/home/johnwick/Downloads/qqqqq/` (`1344×756` RGBA PNGs) and guide `/home/johnwick/Downloads/SURVIVAL_MODE_OBSTACLE_ASSET_CHARACTER_GUIDE(1).md`:
- `Gemini_Generated_Image(1).png`: Extracted `falling_metal_sheet/` (7 PNGs: main, pose_02..05, landed, impact) and `falling_ac_unit/` (7 PNGs: main, pose_02..05, damaged, impact).
- `Gemini_Generated_Image(2).png`: Extracted `falling_traffic_signal/` (7 PNGs via pixel-level connected-component masking to prevent overlap bleed: upright, lean_01..03, fallen, base, impact) and `falling_satellite_dish/` (7 PNGs: main, pose_02..05, broken, impact).
- `Gemini_Generated_Image(3).png`: Extracted `rolling_giant_tire/` (4 PNGs: large, small_01..02, dust) and `rusty_rolling_barrel/` (5 PNGs: main, variant_02..03, damaged, impact).
- `Gemini_Generated_Image(4).png`: Extracted `falling_concrete_chunks/` (7 PNGs: large_01..03, medium_01..02, small_01, impact) and `falling_streetlight/` (8 PNGs via pixel-level connected-component masking: upright, lean_01..04, fallen, base, impact).
- All baked-in headings, red/yellow guide polygons, and sparkle artifacts were excluded; RGBA transparency and aspect ratios were preserved.

## 4. Eight Character Scene Implementations & Behaviours

### Falling Group (`scripts/components/survival_obstacles/SurvivalCityFallingObstacle.gd`)
1. **[SurvivalFallingMetalSheet.tscn](file:///home/johnwick/cloneeeeee/hill-climb-V2/scenes/modes/survival/obstacles/SurvivalFallingMetalSheet.tscn)** (`obstacle_id = "falling_metal_sheet"`): Falls at `385 px/s` with sinusoidal wobble (`wobble_amplitude = 0.28`, `wobble_frequency = 5.5`), `RectangleShape2D(56, 54)`, swaps to `metal_sheet_landed.png` + `metal_sheet_impact.png` on ground contact.
2. **[SurvivalFallingACUnit.tscn](file:///home/johnwick/cloneeeeee/hill-climb-V2/scenes/modes/survival/obstacles/SurvivalFallingACUnit.tscn)** (`obstacle_id = "falling_ac_unit"`): Heavy fall (`480 px/s`), modest tilt (`0.55 rad/s`), `RectangleShape2D(56, 54)`, swaps to `ac_unit_damaged.png` + heavy `ac_unit_impact.png` dust cloud.
3. **[SurvivalFallingSatelliteDish.tscn](file:///home/johnwick/cloneeeeee/hill-climb-V2/scenes/modes/survival/obstacles/SurvivalFallingSatelliteDish.tscn)** (`obstacle_id = "falling_satellite_dish"`): Falls at `415 px/s`, rotates (`1.45 rad/s`), `CircleShape2D(radius = 27.0)`, swaps to `satellite_dish_broken.png` + `satellite_dish_impact.png`.
4. **[SurvivalFallingConcreteChunks.tscn](file:///home/johnwick/cloneeeeee/hill-climb-V2/scenes/modes/survival/obstacles/SurvivalFallingConcreteChunks.tscn)** (`obstacle_id = "falling_concrete_chunks"`): Randomly selects large/medium concrete chunk variants, tumbles (`2.6 rad/s`, `465 px/s`), `CircleShape2D(radius = 27.0)`, spawns `concrete_impact.png` + non-colliding `concrete_chunk_small_01.png` secondary visual debris.

### Rolling Group (`scripts/components/survival_obstacles/SurvivalCityRollingObstacle.gd`)
5. **[SurvivalRollingGiantTire.tscn](file:///home/johnwick/cloneeeeee/hill-climb-V2/scenes/modes/survival/obstacles/SurvivalRollingGiantTire.tscn)** (`obstacle_id = "rolling_giant_tire"`): Spawns on the road surface (`surface_y - 36.0`) ahead of the player, rolls left (`-145 px/s`) following `terrain_generator.get_surface_y_at_world_x()`, rotates proportionally (`dx / visual_radius`), renders `giant_tire_dust.png`, `CircleShape2D(radius = 35.0)`.
6. **[SurvivalRustyRollingBarrel.tscn](file:///home/johnwick/cloneeeeee/hill-climb-V2/scenes/modes/survival/obstacles/SurvivalRustyRollingBarrel.tscn)** (`obstacle_id = "rusty_rolling_barrel"`): Spawns on the road (`surface_y - 25.0`), rolls at `-115 px/s` with variant poses, `CapsuleShape2D(23, 68)` rotated horizontally, swaps to `rusty_barrel_damaged.png` on impact.

### Proximity-Triggered Roadside Hazards (`scripts/components/survival_obstacles/SurvivalCityProximityHazard.gd`)
7. **[SurvivalFallingTrafficSignal.tscn](file:///home/johnwick/cloneeeeee/hill-climb-V2/scenes/modes/survival/obstacles/SurvivalFallingTrafficSignal.tscn)** (`obstacle_id = "falling_traffic_signal"`): Placed upright beside the road by `SurvivalController._spawn_roadside_proximity_hazards()` (never in the random falling pool). `ProximityTrigger` (`Area2D`, `180×180` at `(-240, -60)`) detects only the player vehicle after initialization settles, triggers once per race, animates through `lean_01..03` to `fallen` while revealing `base`, enables `HazardHitbox` (`120×44`) at the falling/fallen phase, and resets upright on `restart_run()`.
8. **[SurvivalFallingStreetlight.tscn](file:///home/johnwick/cloneeeeee/hill-climb-V2/scenes/modes/survival/obstacles/SurvivalFallingStreetlight.tscn)** (`obstacle_id = "falling_streetlight"`): Placed upright beside the road; `ProximityTrigger` (`180×180` at `(-240, -60)`) detects only the player vehicle once per race, animates through `lean_01..04` to `fallen` with `base` and `impact`, enables `HazardHitbox` (`135×42`), and resets upright on `restart_run()`.

## 5. Survival Controller & Difficulty Integration
- **[SurvivalController.gd](file:///home/johnwick/cloneeeeee/hill-climb-V2/scripts/modes/survival/SurvivalController.gd)**:
  - Replaced `DEFAULT_OBSTACLES` (8 old food scenes) with the 6 new dynamic scenes (4 falling + 2 rolling) and added `PROXIMITY_HAZARDS` (`SurvivalFallingTrafficSignal.tscn`, `SurvivalFallingStreetlight.tscn`).
  - Added `_spawn_roadside_proximity_hazards()` called from `start_run()` after `terrain_generator.reset_generator()`, placing hazards in `ObstacleContainer` so `_clear_active_obstacles()` cleans them up on restart.
  - Added consecutive-duplicate avoidance in `_spawn_obstacle_at()` and SFX mapping for all 8 new `obstacle_id`s in `_play_obstacle_impact_sfx()`.
  - Easy, Medium (silent unburned asteroids), and Hard (burning asteroids + potholes) difficulty rules remain intact; Portal Combat remains Hard-only.

## 6. Files Created, Modified & Deleted
### Created
- `assets/survival/obstacles/` (52 extracted PNGs + `.import` files across 8 character folders)
- `scripts/components/survival_obstacles/SurvivalCityFallingObstacle.gd`
- `scripts/components/survival_obstacles/SurvivalCityRollingObstacle.gd`
- `scripts/components/survival_obstacles/SurvivalCityProximityHazard.gd`
- `scenes/modes/survival/obstacles/SurvivalFallingMetalSheet.tscn`
- `scenes/modes/survival/obstacles/SurvivalFallingACUnit.tscn`
- `scenes/modes/survival/obstacles/SurvivalFallingTrafficSignal.tscn`
- `scenes/modes/survival/obstacles/SurvivalFallingSatelliteDish.tscn`
- `scenes/modes/survival/obstacles/SurvivalRollingGiantTire.tscn`
- `scenes/modes/survival/obstacles/SurvivalRustyRollingBarrel.tscn`
- `scenes/modes/survival/obstacles/SurvivalFallingConcreteChunks.tscn`
- `scenes/modes/survival/obstacles/SurvivalFallingStreetlight.tscn`
- `docs/team/SURVIVAL_MODE_OBSTACLE_REPLACEMENT_IMPLEMENTATION_REPORT.md`

### Modified
- [scripts/modes/survival/SurvivalController.gd](file:///home/johnwick/cloneeeeee/hill-climb-V2/scripts/modes/survival/SurvivalController.gd)

### Deleted
- None (old food obstacle scenes/assets were removed from Survival Mode's spawn pool without deleting files from disk).

## 7. Other-Mode Protection Audit & Test Results
- `git status -s` confirms Endless Mode, Indian Roads, Main Menu, Garage, Vehicle Physics, and Shared HUD were not modified.
- **8-Obstacle Runtime Verification** (`xvfb-run -a godot --path . -s .../verify_8_obstacles.gd`): **PASS** — Verified old pool removed (`TEST A`), 4 falling obstacles descend (`TEST B`), 2 rolling obstacles track road contour and rotate (`TEST C`), and 2 proximity hazards start upright, trigger on vehicle approach, and reset upright on restart (`TEST D`). Visual screenshot `obstacles_8_action.png` inspected.
- **Core Game Loop Regression** (`godot --headless -s tests/test_game_loop.gd`): **PASS** (Endless Mode untouched).
- **Three-Difficulty Regression** (`godot --headless -s tests/test_survival_three_difficulties_complete.gd`): **PARTIAL** — Medium, Hard (burning asteroids + potholes), and lifecycle/pause/retry passed; Easy stage line 118 (`All 8 Indian food obstacle scenes registered`) failed because the legacy test explicitly asserts the old 8 food obstacle scenes.

## 8. Known Issues & Remaining Work
- Legacy test scripts (`test_survival_three_difficulties_complete.gd:118`, `test_survival_mode_complete.gd`, `test_survival_mode_corrections.gd`) still contain assertions expecting the old 8 Indian food obstacle scenes.
