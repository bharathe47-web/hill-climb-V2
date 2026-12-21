# Survival Mode — Landed Traffic Signal & Streetlight Pole Collision Fix Report

## 1. Root Cause of Incorrect Damage Detection
1. **Premature Hitbox Activation During Falling**: In `SurvivalCityProximityHazard._start_fall_sequence()`, `HazardHitbox` was activated via `_activate_hazard_hitbox` during the final leaning frame *before* `_reach_fallen_state()` completed, allowing damage while the pole was still falling.
2. **Missing Landed-State Guard**: `SurvivalCityProximityHazard` had no explicit `_is_landed` state guard in `_try_hit_vehicle()` (while keeping `has_touched_ground = false` for `SurvivalController._on_obstacle_reported_hit` compatibility).
3. **Oversized Rectangular Hitbox**: Both poles used a wide `RectangleShape2D` (`160×54` and `162×52`) that extended into empty transparent areas above the fallen pole shaft, causing hits when the vehicle passed through empty space near the pole.

---

## 2. Collision & State Corrections

### Files Modified
1. **[SurvivalCityProximityHazard.gd](file:///home/johnwick/cloneeeeee/hill-climb-V2/scripts/components/survival_obstacles/SurvivalCityProximityHazard.gd)**:
   - Added `var _is_landed: bool = false` (reset to `false` in `reset_hazard()`).
   - Removed premature `_activate_hazard_hitbox` callback from `_start_fall_sequence()`'s leaning loop so `HazardHitbox` stays disabled (`monitoring = false`, `monitorable = false`) throughout the entire falling animation.
   - Set `_is_landed = true` and activated `HazardHitbox` only inside `_reach_fallen_state()` after the fallen sprite is positioned on the terrain.
   - Guarded `_activate_hazard_hitbox()` and `_try_hit_vehicle()` with `_is_landed` and `_has_hit_vehicle`, and disabled both `monitoring` and `monitorable` on hit.
2. **[SurvivalFallingTrafficSignal.tscn](file:///home/johnwick/cloneeeeee/hill-climb-V2/scenes/modes/survival/obstacles/SurvivalFallingTrafficSignal.tscn)**:
   - Replaced `RectangleShape2D(160, 54)` with a tight 6-point `CollisionPolygon2D` (`PackedVector2Array(-154, -72, -76, -64, 42, -38, 42, -14, -76, -6, -154, -8)`) matching the actual non-transparent silhouette of `traffic_signal_fallen.png` (`205.4 × 78.1 px` at `0.64` scale).
3. **[SurvivalFallingStreetlight.tscn](file:///home/johnwick/cloneeeeee/hill-climb-V2/scenes/modes/survival/obstacles/SurvivalFallingStreetlight.tscn)**:
   - Replaced `RectangleShape2D(162, 52)` with a tight 6-point `CollisionPolygon2D` (`PackedVector2Array(-160, -102, -110, -90, 36, -70, 36, -12, -88, -6, -160, -18)`) matching the actual non-transparent silhouette of `streetlight_fallen.png` (`205.6 × 110.2 px` at `0.72 × 1.7` scale).

---

## 3. One-Hit-Per-Pole Protection & Preserved Systems
- Each pole enforces `_has_hit_vehicle = true`, disables `HazardHitbox` (`monitoring = false`, `monitorable = false`), and is also tracked by instance ID in `SurvivalController._damaged_obstacle_ids`, preventing repeated physics-frame or multi-body damage from the same pole while allowing distinct poles to independently reduce 1 life each.
- Pole artwork, sizes, difficulty-based spawning (disabled in Easy, enabled in Medium/Hard), warning signs, other obstacles, vehicle controls, and other game modes were preserved untouched.

---

## 4. Test Results
- **Test A (Traffic Signal Pole — falling, landed, nearby, physical contact)**: **PASS** (falling = `0` dmg, nearby = `0` dmg, physical contact = `1` life reduced).
- **Test B (Streetlight Pole — falling, landed, nearby, physical contact)**: **PASS** (falling = `0` dmg, nearby = `0` dmg, physical contact = `1` life reduced).
- **Test C (Duplicate collision — sustained contact)**: **PASS** (`0` additional life reductions).
- **Test D (Multiple poles)**: **PASS** (two distinct landed poles reduced `1` life each: `3 → 2 → 1`).
- **Test E (Restart cleanup)**: **PASS** (`current_lives == 3`, `_is_landed == false`, `_has_hit_vehicle == false`, `HazardHitbox.monitoring == false`).
- **Regression (`verify_medium_asteroid_removal.gd`, `test_game_loop.gd`)**: **PASS**.
- **In-game visual verification**: **NOT VERIFIED** (headless environment; manual visual playtest in Godot recommended).
