# Survival Mode — False Life Reduction from Landed Poles Root-Cause Report

## 1. Video Observations & Timestamps (`Rec_2026-12-21_18-02-55.mp4`)
- Motorcycle approaches standing Traffic Signal Pole and triggers its fall.
- At `~5.1s`, HUD displays 3 hearts.
- At `~5.55s` (`~0.45s` after trigger, matching `fall_duration = 0.46s`), HUD drops to 2 hearts while the fallen pole appears behind the motorcycle without clear visible physical contact.

## 2. Project Baseline
- **Project Root**: `/home/johnwick/cloneeeeee/hill-climb-V2`
- **Git Branch / HEAD**: `main` at `f286e6c297e7021f4e16ff71da3a4bb58aaf1027`
- **Pre-existing Working Tree**: Preserved untouched.

## 3. Observed Facts & Proven Root Cause (Phase A + Phase B Trace)
1. **Diagnostic Trace**: Using `repro_video_sequence.gd` and `diag_body.gd` with `racing_superbike` (`Vehicle`, `RearWheel`, `FrontWheel` on `collision_layer = 2`), we traced the exact life-reduction event to `SurvivalCityProximityHazard.HazardHitbox` (`body_entered` -> `_try_hit_vehicle` -> `obstacle_hit.emit` -> `SurvivalController._on_obstacle_reported_hit` -> `register_obstacle_hit`).
2. **Why the Previous Fix Still Failed**:
   - **Empty-air vertical overhang above the pole shaft**: The previous 6-point `CollisionPolygon2D` bridged straight from the tall signal/lamp head (`y = -72` / `-102`) to `(42, -38)` / `(36, -70)`, creating a solid collision triangle over **empty transparent air** above the fallen pole shaft. In `diag_body.gd`, `FrontWheel` at `(1158.0, 406.2)` (`dy = -71.3`, wheel bottom `-53.3`, **31 px above the pole shaft** at `y = -22`) triggered `HazardHitbox` in mid-air while jumping over the pole.
   - **Horizontal overshoot behind the pole's standing base (`x > 0`)**: The previous polygon extended to `x = +42` (Traffic Signal) and `x = +36` (Streetlight) *past* the pole's root (`x = 0`). When a fast motorcycle triggered `ProximityTrigger` (`x = -330`) and crossed past `x = 0` during the `0.46s` fall, `_reach_fallen_state()` enabled `HazardHitbox` right as `RearWheel` (`veh_pos.x - 40`) was passing through `x = [0 .. +42]` — removing a heart when the fallen pole was already visually **behind** the motorcycle.

## 4. Implemented Changes
- **[SurvivalFallingTrafficSignal.tscn](file:///home/johnwick/cloneeeeee/hill-climb-V2/scenes/modes/survival/obstacles/SurvivalFallingTrafficSignal.tscn)**:
  - Tightened `HazardHitbox/CollisionPolygon2D` to `PackedVector2Array(-146, -66, -96, -66, -96, -38, -4, -36, -4, -10, -146, -8)` — matching only the solid signal head (`x = [-146..-96]`) and low pole shaft (`x = [-96..-4]`, `y = [-38..-10]`), with zero empty-air overhang and zero extension past `x = -4`.
- **[SurvivalFallingStreetlight.tscn](file:///home/johnwick/cloneeeeee/hill-climb-V2/scenes/modes/survival/obstacles/SurvivalFallingStreetlight.tscn)**:
  - Tightened `HazardHitbox/CollisionPolygon2D` to `PackedVector2Array(-160, -92, -114, -92, -114, -44, -4, -42, -4, -10, -160, -18)` — matching only the solid lamp head (`x = [-160..-114]`) and low pole shaft (`x = [-114..-4]`, `y = [-44..-10]`).
- **[SurvivalCityProximityHazard.gd](file:///home/johnwick/cloneeeeee/hill-climb-V2/scripts/components/survival_obstacles/SurvivalCityProximityHazard.gd)**:
  - Maintains strict state separation (`IDLE` -> `PROXIMITY_TRIGGERED` -> `FALLING` -> `LANDED` via `_is_landed` -> `DAMAGE_APPLIED` via `_has_hit_vehicle`), ensuring `HazardHitbox` activates only after `_reach_fallen_state()` and fires at most once per pole instance.

## 5. Test Results
- **Isolated Motorcycle + Pole Sequence** (`repro_video_sequence.gd`): **PASS** — `racing_superbike` triggers the pole, jumps/clears it, and passes with `0` false heart loss.
- **Landed Pole Collision Suite** (`verify_landed_pole_collision.gd`): **PASS** — Both Traffic Signal and Streetlight produce `0` damage while falling or passing nearby, `1` life loss on physical contact, `0` extra damage on sustained contact, `1` life per distinct pole, and clean restart reset.
- **Core Game Loop Regression** (`test_game_loop.gd`): **PASS**.
- **Difficulty Rules**: Easy (`0` poles), Medium (`poles enabled`, `unburned_asteroids = false`), Hard (`poles enabled`, `burning_asteroids` + `potholes` preserved) — **PASS**.
- **In-game visual verification**: **NOT VERIFIED** (headless environment; manual visual playtest in Godot recommended).
