# Survival Mode — Time-Based Pole Collision & Damage Report

## 1. Original vs. New Behaviour
- **Original Behaviour**: Previously, pole collision was disabled after landing (`LANDED`) as well as during `FALLING`.
- **New Required Behaviour**: State-dependent collision:
  - **During `FALLING`**: Physical collision with the player vehicle reduces **exactly 1 life** (once per pole instance).
  - **After `LANDED`**: Terrain contact permanently transitions the pole to `LANDED`, disables `HazardHitbox`, and prevents any damage when touched or crossed, while keeping the fallen pole visible.

---

## 2. State-Transition & Collision Implementation
- **Files Inspected**:
  - `scripts/components/survival_obstacles/SurvivalCityProximityHazard.gd`
  - `scenes/modes/survival/obstacles/SurvivalFallingTrafficSignal.tscn`
  - `scenes/modes/survival/obstacles/SurvivalFallingStreetlight.tscn`
  - `scripts/modes/survival/SurvivalController.gd`
- **File Modified**:
  - **[SurvivalCityProximityHazard.gd](file:///home/johnwick/cloneeeeee/hill-climb-V2/scripts/components/survival_obstacles/SurvivalCityProximityHazard.gd)**:
    - Added `enum PoleState { IDLE, PROXIMITY_TRIGGERED, FALLING, LANDED }` and `var pole_state: PoleState = PoleState.IDLE`.
    - `IDLE` (`reset_hazard()`): `HazardHitbox` disabled, `can_damage_vehicle = false`.
    - `PROXIMITY_TRIGGERED` -> `FALLING` (`_try_trigger()` -> `_start_fall_sequence()`): `pole_state = PoleState.FALLING`, `can_damage_vehicle = true`, `HazardHitbox` enabled (`monitoring = true`, `monitorable = true`).
    - `_try_hit_vehicle()`: Rejects any call unless `pole_state == PoleState.FALLING` and `not _is_landed` and `not _has_hit_vehicle`. On valid hit, sets `_has_hit_vehicle = true`, disables `HazardHitbox`, emits `obstacle_hit`, and sets `can_damage_vehicle = false`.
    - `LANDED` (`_reach_fallen_state()`): Permanently sets `pole_state = PoleState.LANDED`, `_is_landed = true`, `can_damage_vehicle = false`, and immediately disables `HazardHitbox`. Any collision confirmed during `FALLING` before `_reach_fallen_state()` commits `LANDED` counts; any delayed callback after `LANDED` is rejected.

---

## 3. Test Results
- **Time-Based Pole Collision Suite** (`verify_time_based_pole_collision.gd`): **PASS**
  - **Sequence 1 (Traffic Signal & Streetlight `FALLING` collision)**: Both poles reduced `1` life each (`3 → 2 → 1`), duplicate signals caused `0` extra damage, both continued falling and entered `LANDED` visibly.
  - **Sequence 2 (Traffic Signal & Streetlight `LANDED` collision)**: Both poles fell without hitting player (`0` dmg), entered `LANDED` with `HazardHitbox` disabled, and touching/overlapping the landed pole caused `0` life loss.
  - **Restart**: Restored `3` lives and reset all poles to `IDLE`.
- **Regression Suites** (`verify_four_bugs.gd`, `verify_medium_asteroid_removal.gd`, [test_game_loop.gd](file:///home/johnwick/cloneeeeee/hill-climb-V2/tests/test_game_loop.gd)): **PASS**.
- **In-game visual check**: **NOT VERIFIED** (headless environment; manual visual playtest in Godot recommended).
