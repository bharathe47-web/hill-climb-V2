# Survival Mode — Traffic Signal & Streetlight Pole Size Correction Report

## 1. Root-Cause Analysis

### Traffic Signal Pole (`SurvivalFallingTrafficSignal.tscn`)
- **Texture Dimensions**: `traffic_signal_upright.png` (`130×351`), `lean_01..03` (`155×350` to `266×257`), `traffic_signal_fallen.png` (`321×122`), `traffic_signal_base.png` (`106×120`).
- **Root Cause**: `pole_scale` was set to `Vector2(0.48, 0.48)`, rendering the upright pole at only `62.4 × 168.5 px` and the fallen pole at `154.1 × 58.6 px` — undersized relative to the player vehicles (`106–130 px` wide, `55–65 px` tall) and the abandoned-city roadside props.

### Streetlight Pole (`SurvivalFallingStreetlight.tscn`)
- **Texture Dimensions**: `streetlight_upright.png` (`167×320`), `lean_01..04` (`167×307` to `292×154`), `streetlight_fallen.png` (`168×90`), `streetlight_base.png` (`151×127`).
- **Root Cause**:
  1. `pole_scale` was set to `Vector2(0.52, 0.52)`, rendering the upright pole at only `86.8 × 166.4 px`.
  2. `streetlight_fallen.png` (`168×90`) was cropped/exported at roughly half the pixel width of `lean_04` (`292×154`), and `SurvivalCityProximityHazard.gd` applied the same `pole_scale` to `fallen_texture`, causing the fallen streetlight to shrink abruptly to `87.4 × 46.8 px` at the end of its fall.

---

## 2. Files Modified & Exact Corrections

1. **[SurvivalCityProximityHazard.gd](file:///home/johnwick/cloneeeeee/hill-climb-V2/scripts/components/survival_obstacles/SurvivalCityProximityHazard.gd)**:
   - Added `@export var fallen_scale_multiplier: float = 1.0`.
   - Scaled leaning/fallen/impact horizontal & vertical offsets proportionally to `absf(pole_scale.x) / 0.48` so the base, leaning poses, fallen pole, and impact dust remain properly aligned at larger pole scales.
   - Applied `pole_scale * fallen_scale_multiplier` in `_reach_fallen_state()` and restored `pole_scale` in `_apply_pose_texture()` and `reset_hazard()`.

2. **[SurvivalFallingTrafficSignal.tscn](file:///home/johnwick/cloneeeeee/hill-climb-V2/scenes/modes/survival/obstacles/SurvivalFallingTrafficSignal.tscn)**:
   - Updated `pole_scale` and `PoleSprite.scale` from `Vector2(0.48, 0.48)` to `Vector2(0.78, 0.78)` (uniform scaling, preserving aspect ratio: upright `101.4 × 273.8 px`, fallen `250.4 × 95.2 px`).
   - Updated `HazardHitbox/CollisionShape2D` (`RectangleShape2D`) from `Vector2(120, 44)` at `(-42, -24)` to `Vector2(190, 64)` at `(-68, -36)`.

3. **[SurvivalFallingStreetlight.tscn](file:///home/johnwick/cloneeeeee/hill-climb-V2/scenes/modes/survival/obstacles/SurvivalFallingStreetlight.tscn)**:
   - Updated `pole_scale` and `PoleSprite.scale` from `Vector2(0.52, 0.52)` to `Vector2(0.88, 0.88)` (uniform scaling, preserving aspect ratio: upright `147.0 × 281.6 px`, `lean_04` `257.0 × 135.5 px`).
   - Set `fallen_scale_multiplier = 1.7` so `streetlight_fallen.png` (`168×90`) renders at `251.3 × 134.6 px` (consistent with `lean_04` without shrinking).
   - Updated `HazardHitbox/CollisionShape2D` (`RectangleShape2D`) from `Vector2(135, 42)` at `(-48, -24)` to `Vector2(195, 62)` at `(-72, -34)`.

---

## 3. File Protection Audit

- **Untouched**: All 6 falling obstacles (`SurvivalFallingMetalSheet.tscn`, `SurvivalFallingACUnit.tscn`, `SurvivalFallingSatelliteDish.tscn`, `SurvivalFallingConcreteChunks.tscn`, `SurvivalRollingGiantTire.tscn`, `SurvivalRustyRollingBarrel.tscn`), `SurvivalController.gd`, `SurvivalDifficultyConfig.gd`, other game modes, Main Menu, Garage, and existing user modifications were not modified.
- **Git**: No commits or pushes were performed.

---

## 4. Tests Executed & Results

1. **Pole Size & Proximity Verification** (`godot --headless --path . -s .../verify_poles.gd`): **PASSED**
   - `TrafficSignal`: `upright_h = 273.8 px`, `fallen_w = 250.4 px`; uniform scale verified; proximity trigger, `HazardHitbox` activation, 1-life collision damage, and `reset_hazard()` verified.
   - `Streetlight`: `upright_h = 281.6 px`, `fallen_w = 251.3 px`; uniform scale verified; proximity trigger, `HazardHitbox` activation, 1-life collision damage, and `reset_hazard()` verified.
2. **4-Bug Verification Suite** (`godot --headless --path . -s .../verify_four_bugs.gd`): **PASSED** (confirms all other 6 falling obstacles, life reduction, and warning signs remain intact).

### Remaining Manual Verification
- Run Survival Mode in the Godot editor/runtime to visually confirm both poles' upright height, leaning animation alignment, fallen appearance, and proportions beside the player's vehicle and abandoned-city backdrop.
