# Survival Mode — Pole Size Adjustment & Difficulty-Based Spawning Report

## 1. Root-Cause Analysis

### Bug 1: Both Poles Slightly Too Large
- **Traffic Signal Pole** (`SurvivalFallingTrafficSignal.tscn`): `pole_scale = Vector2(0.78, 0.78)` rendered the upright pole (`130×351`) at `101.4 × 273.8 px` and fallen (`321×122`) at `250.4 × 95.2 px`.
- **Streetlight Pole** (`SurvivalFallingStreetlight.tscn`): `pole_scale = Vector2(0.88, 0.88)` rendered the upright pole (`167×320`) at `147.0 × 281.6 px` and fallen (`168×90 × 1.7`) at `251.3 × 134.6 px`.
- Both were slightly oversized relative to the player vehicles (`106–130 px` wide, `55–65 px` tall) and roadside environment.

### Bug 2: Incorrect Easy Mode Spawning
- **Root Cause**:
  1. `SurvivalDifficultyConfig.gd` had no `"proximity_hazards"` flag to distinguish Easy from Medium/Hard.
  2. `SurvivalController._spawn_roadside_proximity_hazards()` unconditionally spawned `PROXIMITY_HAZARDS` (`SurvivalFallingTrafficSignal.tscn` and `SurvivalFallingStreetlight.tscn`) whenever `enable_obstacle_spawning` was true, with no difficulty check.
  3. `SurvivalController.start_run()` called `_spawn_roadside_proximity_hazards()` before `_apply_difficulty_config()`.

---

## 2. Exact Changes & Files Modified

1. **[SurvivalFallingTrafficSignal.tscn](file:///home/johnwick/cloneeeeee/hill-climb-V2/scenes/modes/survival/obstacles/SurvivalFallingTrafficSignal.tscn)**:
   - Adjusted `pole_scale` and `PoleSprite.scale` from `Vector2(0.78, 0.78)` to `Vector2(0.64, 0.64)` (upright: `83.2 × 224.6 px`, fallen: `205.4 × 78.1 px`, preserving aspect ratio).
   - Adjusted `HazardHitbox/CollisionShape2D` (`RectangleShape2D`) from `Vector2(190, 64)` at `(-68, -36)` to `Vector2(160, 54)` at `(-56, -30)`.

2. **[SurvivalFallingStreetlight.tscn](file:///home/johnwick/cloneeeeee/hill-climb-V2/scenes/modes/survival/obstacles/SurvivalFallingStreetlight.tscn)**:
   - Adjusted `pole_scale` and `PoleSprite.scale` from `Vector2(0.88, 0.88)` to `Vector2(0.72, 0.72)` (upright: `120.2 × 230.4 px`, `lean_04`: `210.2 × 110.9 px`, fallen with `1.7×` multiplier: `205.6 × 110.2 px`, preserving aspect ratio).
   - Adjusted `HazardHitbox/CollisionShape2D` (`RectangleShape2D`) from `Vector2(195, 62)` at `(-72, -34)` to `Vector2(162, 52)` at `(-58, -28)`.

3. **[SurvivalDifficultyConfig.gd](file:///home/johnwick/cloneeeeee/hill-climb-V2/scripts/modes/survival/SurvivalDifficultyConfig.gd)**:
   - Added `"proximity_hazards": false` to `Difficulty.EASY` and `"proximity_hazards": true` to `Difficulty.MEDIUM` and `Difficulty.HARD`.

4. **[SurvivalController.gd](file:///home/johnwick/cloneeeeee/hill-climb-V2/scripts/modes/survival/SurvivalController.gd)**:
   - Refreshed `difficulty_config = SurvivalDifficultyConfig.get_config(selected_difficulty)` before calling `_spawn_roadside_proximity_hazards()` in `start_run()`.
   - Gated `_spawn_roadside_proximity_hazards()` with `if not bool(difficulty_config.get("proximity_hazards", false)): return` so Easy Mode never instantiates, activates, or displays either pole.

---

## 3. Test Results

- **Test A (Pole size — headless numeric & alignment)**: **PASS** (`TrafficSignal`: `upright_h = 224.6px`, `fallen_w = 205.4px`; `Streetlight`: `upright_h = 230.4px`, `fallen_w = 205.6px`; proximity-trigger and hitbox alignment verified).
- **Test B (Easy Mode)**: **PASS** (`0` Traffic Signals and `0` Streetlights spawned; other Easy Mode falling obstacles still spawn normally).
- **Test C (Medium Mode)**: **PASS** (both poles spawn along the route and proximity-triggering works).
- **Test D (Hard Mode)**: **PASS** (both poles spawn along the route, proximity-triggering works, and Hard-only `potholes` and `burning_asteroids` remain enabled).
- **Test E (Restart & difficulty switching)**: **PASS** (switching Hard → Easy and calling `restart_run()` leaves `0` pole instances).
- **Test F (Regression — 4-bug suite & `test_game_loop.gd`)**: **PASS** (all other 6 falling obstacles, life reduction, warning signs, and Endless Mode unaffected).
- **In-game visual verification**: **NOT VERIFIED** (headless environment; manual visual check in Godot editor/runtime recommended).

---

## 4. Git Working-Tree Status

- Modified for this task: `SurvivalFallingTrafficSignal.tscn`, `SurvivalFallingStreetlight.tscn`, `SurvivalDifficultyConfig.gd`, `SurvivalController.gd`, and `docs/team/SURVIVAL_MODE_POLE_SIZE_AND_DIFFICULTY_FIX_REPORT.md`.
- All pre-existing user modifications were preserved untouched; no `git commit` or `git push` was performed.
