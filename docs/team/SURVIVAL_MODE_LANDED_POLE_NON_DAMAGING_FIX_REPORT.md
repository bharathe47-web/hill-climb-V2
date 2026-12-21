# Survival Mode — Disable Player Damage from Landed Poles Report

## 1. Original vs. New Behaviour
- **Original Behaviour**: After `SurvivalFallingStreetlight` or `SurvivalFallingTrafficSignal` landed, `SurvivalCityProximityHazard._reach_fallen_state()` enabled `HazardHitbox`, allowing landed poles to reduce 1 player life on contact.
- **New Requested Behaviour**: Once either pole touches the terrain and reaches its `LANDED` state, it must remain visible on the terrain but be completely harmless — touching, crossing, or passing through it must never reduce player life.

---

## 2. Root Cause & Files Inspected / Modified
- **Inspected**:
  - `scripts/components/survival_obstacles/SurvivalCityProximityHazard.gd`
  - `scenes/modes/survival/obstacles/SurvivalFallingTrafficSignal.tscn`
  - `scenes/modes/survival/obstacles/SurvivalFallingStreetlight.tscn`
  - `scripts/modes/survival/SurvivalController.gd`
- **Modified**:
  - **[SurvivalCityProximityHazard.gd](file:///home/johnwick/cloneeeeee/hill-climb-V2/scripts/components/survival_obstacles/SurvivalCityProximityHazard.gd)**:
    - Updated `_reach_fallen_state()` to set `_is_landed = true`, `can_damage_vehicle = false`, and keep `HazardHitbox` disabled (`monitoring = false`, `monitorable = false`).
    - Updated `_activate_hazard_hitbox()` to always keep `HazardHitbox` disabled (`monitoring = false`, `monitorable = false`).
    - Guarded `_try_hit_vehicle()` so poles never emit `obstacle_hit` or call `SurvivalController` life reduction either while falling or after landing.

---

## 3. Test Results
- **Harmless Landed Pole Suite** (`verify_landed_pole_harmless.gd`): **PASS**
  - **Streetlight Pole**: `0` life loss on approach, falling, terrain landing, physical touch, and sustained overlap; remains visible in fallen pose.
  - **Traffic Signal Pole**: `0` life loss on approach, falling, terrain landing, physical touch, and sustained overlap; remains visible in fallen pose.
  - **Real-time Motorcycle Drive-Through**: `racing_superbike` drove through the triggered/landed pole with `3/3` lives intact.
  - **Other Obstacles**: `SurvivalFallingMetalSheet` still reduced `1` life (`3 → 2`) on collision.
- **4-Bug Regression Suite** (`verify_four_bugs.gd`) & **[test_game_loop.gd](file:///home/johnwick/cloneeeeee/hill-climb-V2/tests/test_game_loop.gd)**: **PASS**.
- **Difficulty Configuration**: Easy (`0` poles), Medium (`poles enabled`, `unburned_asteroids = false`), Hard (`poles enabled`, `burning_asteroids` + `potholes` preserved) — **PASS**.
- **Remaining Manual Check**: Visual playtest in Godot editor/runtime recommended to confirm fallen visual appearance.
