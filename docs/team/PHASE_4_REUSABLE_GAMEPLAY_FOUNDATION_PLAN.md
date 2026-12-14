# PHASE 4 – REUSABLE GAMEPLAY FOUNDATION ARCHITECTURE & IMPLEMENTATION PLAN
**Project:** Survival Mode Expansion (Easy, Medium & Hard)  
**Phase:** Phase 4 – Reusable Gameplay Foundation (Read-Only Inspection & Planning Report)  
**Engine:** Godot `4.7.2.stable`  
**Branch / Baseline HEAD:** `feature/gem-system` @ `3a5f5da`  
**Classification:** `READY FOR PROJECT ARCHITECT REVIEW`  
**Important Scope Notice:** This document is a strictly read-only inspection and architectural plan. No Phase 4 scripts, scenes, tests, or assets have been implemented yet.

---

## 1. Current Git State

Captured from read-only inspection immediately prior to generating this plan:

- **Branch:** `feature/gem-system`
- **HEAD Commit:** `3a5f5da add gem`
- **Tracked Modified Files (`git diff --stat`):**
  - `scripts/modes/survival/SurvivalController.gd` (Phase 1–3 + Portal Combat integration)
  - `scripts/ui/HUDController.gd` (+3 pre-existing user `MultiTouchPedal` lines)
  - `scripts/ui/game_hud.gd` (+3 pre-existing user `MultiTouchPedal` lines)
  - `scripts/vehicle/VehicleController.gd` (+15/-12 pre-existing user lines)
- **Untracked Directories / Files:**
  - Approved Phase 1–3 expansion stack (`scripts/modes/survival/expansion/`, `scenes/modes/survival/expansion/`, `assets/survival/collectibles/expansion/`, `tests/test_survival_expansion_phase1.gd` through `phase3.gd`, `docs/team/PHASE_3_*`)
  - Completed Portal Combat feature (`scripts/modes/survival/combat/`, `scenes/modes/survival/combat/`, `assets/combat/`, `tests/test_portal_combat_phase4..10.gd`)
  - `scripts/ui/MultiTouchPedal.gd`, `tests/test_two_pedal_multitouch.gd`

No files were modified, staged, committed, reset, restored, or pushed during Phase 4 inspection.

---

## 2. Phase 1–3 Architecture Audit

1. **Phase 1 (`DifficultyExpansionProfile`, `SurvivalExpansionResolver`, `SurvivalExpansionCoordinator`):**
   - Already declares all three difficulties (`EASY`, `MEDIUM`, `HARD`) with strict cross-difficulty flag isolation (`validate()` rejects Easy flags on Medium/Hard, Medium flags on Easy/Hard, and Hard flags on Easy/Medium).
   - **Critical existing readiness:** `DifficultyExpansionProfile.gd` *already defines* placeholders and concurrency caps for Phase 4+:
     - Feature constants: `FEATURE_MOVING_OBSTACLES`, `FEATURE_FALLING_ROCKS`, `FEATURE_ENVIRONMENTAL_HAZARDS`, `FEATURE_CHALLENGE_CHECKPOINTS`, `FEATURE_SPECIAL_EVENTS`, `FEATURE_HARD_HAZARD_ESCALATION`, `FEATURE_HARD_SURVIVAL_MODIFIERS`
     - Category resource arrays: `obstacle_configs`, `hazard_configs`, `checkpoint_configs`, `event_configs`
     - Caps: `max_active_expansion_obstacles = 4`, `max_active_hazards = 3`, `max_active_checkpoints_or_zones = 2`, `max_concurrent_events = 1`, `respect_finish_clear_zone = true`
     - Notice `_validate_resource_array()` checks `config_id` uniqueness today, but because Phase 4 Resource classes do not yet exist, it does not yet call element-level `validate(difficulty_id)` on `obstacle_configs`, `hazard_configs`, `checkpoint_configs`, or `event_configs`.
2. **Phase 2 (`SurvivalPickupConfig`, `SurvivalRewardConfig`, `SurvivalPickupBase`, `SurvivalRewardHandler`):**
   - Already validates pickup/reward configurations across Easy, Medium, and Hard, enforces single-claim request tokens (`_granted_tokens`), handles atomic `LIFE -> FUEL` fallback and `bundled_rewards`, and routes coin/gem/fuel/life grants strictly through `SurvivalController` and `SurvivalShield`.
   - `SurvivalRewardHandler` requires zero duplication in Phase 4: checkpoint, obstacle-dodge, or event rewards can dispatch directly through the existing `SurvivalRewardHandler`.
3. **Phase 3 (`SurvivalEasyWorldDirector`, `SurvivalMagnetController`, `SurvivalCheckpointGate`, `SurvivalRoadZoneGate`, `SurvivalWorldPickup`, `SurvivalTreasurePickup`):**
   - `SurvivalCheckpointGate` and `SurvivalRoadZoneGate` already decouple trigger/overshoot geometry (`LANDED_PAST_LINE = 220.0`), forward-crossing validation, duplicate locking, and `SurvivalRewardHandler` dispatch cleanly from Easy-specific hardcoded strings/constants.
   - `SurvivalEasyWorldDirector` establishes lazy ahead-of-vehicle spawning (`SPAWN_LOOKAHEAD_PX`), obstacle-overlap shifting (`_find_clear_world_x`), finish-clear enforcement (`FINISH_CLEAR_ZONE_PX = 1500.0`), and teardown on reset/end/difficulty switches — currently coupled specifically to Easy schedules.

---

## 3. Existing Systems That Can Be Reused

| Existing Asset / Script | Current Capability | Phase 4 Reuse Plan |
|---|---|---|
| `DifficultyExpansionProfile.gd` & `SurvivalExpansionResolver.gd` | Three-difficulty flag validation, concurrency caps, `resolve_profile()` | Keep as single expansion configuration authority; extend element validation for new Phase 4 config Resources |
| `SurvivalExpansionCoordinator.gd` | Subsystem registry (`register_subsystem`), lifecycle hooks (`profile_applied`, `run_started`, `run_reset`, `run_ended`), generation counter | Register new Phase 4 subsystems without creating a competing coordinator |
| `SurvivalRewardHandler.gd` & `SurvivalRewardConfig.gd` | Claim-token deduplication, coin/gem/fuel/life atomic dispatch, difficulty allowlists | Reuse directly for all optional checkpoint, zone, and special-event rewards |
| `SurvivalDifficultyConfig.gd` | Single source of truth for destination distances (`800/1300/2000m`) and base hazard intervals | Keep untouched as base Survival rule authority |
| `SurvivalCheckpointGate.gd` | Grounded overshoot detection (`LANDED_PAST_LINE`), `Area2D` monitoring, `LandingDustEffect`, `SurvivalRewardHandler` dispatch | Refactor/extend cleanly (via `SurvivalCheckpointConfig` or additive fields) for both Easy Safe Checkpoints and future Medium Challenge Checkpoints |
| `SurvivalRoadZoneGate.gd` | Forward entrance + complete exit crossing gate with anti-reverse exploit prevention | Reuse for zone-based Challenge Checkpoints, wind/hazard corridors, or timed crossing events |
| `ObstacleWarning.gd` & `GroundShadow.gd` | Ground pulsing alert ring (`start_warning(duration)`) and terrain-tracking shadow prediction | Reuse directly for telegraphing telegraphed falling rocks & expansion hazards |
| `SurvivalShield.gd` (`survival_shield` group) | `is_protecting()` and `absorb_impact(pos)` obstacle/pothole absorption | Reuse consistently in base obstacle & hazard impact handling |
| `FollowCamera.gd` | `add_trauma(amount)` camera shake & viewport framing | Reuse for heavy rock impacts and storm/quake feedback (non-physics) |
| `TerrainGenerator.gd` | `get_surface_y_at_world_x(x)` slope/surface lookup | Reuse to ground moving obstacles, surface hazards, checkpoints, and zones onto exact terrain height/angle |
| `PotholeHazard.gd`, `UnburnedAsteroid.gd`, `FoodObstacle.gd` | Existing obstacle damage signals (`obstacle_hit` / `vehicle_entered_pothole`) and `SurvivalController.register_obstacle_hit()` | Keep intact for base Survival; align new expansion obstacle base class to the exact same `obstacle_hit` contract |

---

## 4. Missing Reusable Foundations (Gaps Identified)

Inspecting existing obstacle scripts (`FoodObstacle.gd`, `UnburnedAsteroid.gd`, `BurningAsteroid.gd`, `PotholeHazard.gd`) and `SnowfallManager.gd` revealed six structural gaps:

### A. Reusable Obstacle Foundation
- **Gap:** `FoodObstacle`, `UnburnedAsteroid`, and `BurningAsteroid` each re-implement hitbox wiring (`body_entered`, `area_entered`, proactive `get_overlapping_bodies()`), `_has_hit` / `can_damage_vehicle` flags, terrain grounding, and `obstacle_hit` signal emission separately. None are configuration-driven (`Resource`), none support patrol/oscillating movement (`Moving Obstacles`), none expose pooled/reusable spawn/reset APIs, and all rely on ad-hoc timers inside `SurvivalController._process()` rather than bounded distance/cap tracking.
- **Needed:** `SurvivalObstacleConfig` (Resource) + `SurvivalObstacleBase` (lightweight `Node2D` base with `Hitbox` overlap handling, shield check, single-hit lockout, terrain alignment hook, behind-vehicle auto-despawn, and `obstacle_hit` compatibility). *Existing Portal Combat enemies/obstacles stay completely separate.*

### B. Reusable Environmental Hazard Foundation
- **Gap:** `PotholeHazard` is hardcoded to crater velocity impulses (`linear_velocity.x *= 0.55`) and `BurningAsteroid` impacts, while `LavaRiverHazard` is Hell-specific (`TerrainGenerator`). `SnowfallManager` is bound to `GameManager` (Endless mode), not Survival difficulty profiles or `SurvivalExpansionCoordinator`. There is no shared abstraction for configurable environmental hazards (e.g., wind gusts/visual warnings, falling rock zones, dust/weather visibility hazards, toxic/slippery/debris zones) that cleanly supports start/telegraph/active/end states, pause handling, shield/hazard interactions, and **zero unapproved mutations to `VehicleController.gd`**.
- **Needed:** `SurvivalHazardConfig` (Resource) + `SurvivalHazardBase` (Node2D/Node base covering warning telegraph -> active duration/zone -> teardown, visual/camera telemetry hooks, and damage/debounce via `SurvivalController.register_obstacle_hit()` or shield absorption without altering `VehicleController` physics parameters unless explicitly approved in future phases).

### C. Reusable Checkpoint Foundation (`SurvivalCheckpointGate` Audit)
- **Audit of `SurvivalCheckpointGate.gd`:** Already clean, lightweight (`set_physics_process` only while active, `set_process(false)`), reuses `SurvivalFinishLine`'s `LANDED_PAST_LINE = 220.0` air-overshoot guard, dispatches optional `SurvivalRewardConfig` through `SurvivalRewardHandler`, and performs zero healing, fuel restoration, or teleportation.
- **Minor Gap:** Currently takes loose scalar arguments in `setup(p_index, p_distance_m, ...)` and hardcodes Easy toast tint/text inside `SurvivalEasyWorldDirector`. It lacks a formal `SurvivalCheckpointConfig` Resource defining difficulty eligibility (`EASY` vs `MEDIUM`), checkpoint mode (`SAFE` vs `CHALLENGE`), visual style preset, label/title text, optional challenge condition (e.g., "No Damage" / "Under Time"), and optional `reward_config`. Extending `SurvivalCheckpointGate.gd` additively to accept an optional `SurvivalCheckpointConfig` preserves 100% Phase 3 backward compatibility without creating a competing checkpoint node class!

### D. Special Survival Event Foundation
- **Gap:** No generic timed/distance-triggered event system exists in `SurvivalController` or `scripts/modes/survival/expansion/`. Events (e.g., Meteor Shower, Rockslide Corridor, Tailwind/Headwind Window, Double-Coin Rush, Visibility Storm) need start/end triggers (distance window or trigger gate), cooldowns, `max_concurrent_events` concurrency enforcement (`DifficultyExpansionProfile`), UI toast/HUD notification hooks (`show_expansion_toast`), optional completion reward via `SurvivalRewardHandler`, and clean cancellation on Game Over, Restart, Finish Line, or Hard Portal Combat entry!
- **Needed:** `SurvivalEventConfig` (Resource) + `SurvivalEventBase` (Node/Object runtime instance) + `SurvivalEventRunner` (subsystem under `SurvivalExpansionCoordinator` enforcing `max_concurrent_events` and single active token guarantees).

### E. World Activation and Cleanup Lifecycle
- **Gap:** `SurvivalEasyWorldDirector` owns lazy lookahead spawning, `_spawned_nodes` teardown, and obstacle-overlap checking specifically for Easy schedules. If Phase 5 adds a duplicate `SurvivalMediumWorldDirector` copying the same lookahead queue, surface-Y resolution, finish-clear checks, `_find_clear_world_x`, and `queue_free()` cleanup, architecture will duplicate.
- **Needed:** Extract/promote a shared world-scheduling & pooling lifecycle layer (`SurvivalWorldDirectorSubsystem` or shared base class `SurvivalWorldDirectorBase` from which `SurvivalEasyWorldDirector` cleanly inherits in Phase 4, or composition with a shared `SurvivalWorldLifecycleManager`) registered once on `SurvivalExpansionCoordinator`, managing:
  - Ahead-of-vehicle lazy spawning (`SPAWN_LOOKAHEAD_PX`)
  - Distance-based behind-camera pruning (`despawn_behind_distance`)
  - Finish-clear zone enforcement (`FINISH_OBSTACLE_CLEAR_ZONE = 1500.0`)
  - Concurrency cap enforcement (`max_active_expansion_obstacles`, `max_active_hazards`, `max_active_checkpoints_or_zones`, `max_concurrent_events`)
  - Clean teardown on `reset_run()`, `end_run()`, `apply_difficulty()` switches, and `_exit_tree()`, plus automatic suspension during Hard Portal Combat (`enter_combat_mode()`/`exit_combat_mode()`).

### F. Difficulty Eligibility Foundation
- **Gap:** `SurvivalPickupConfig` and `SurvivalRewardConfig` both have `allowed_difficulties: Array[int]` and `validate(active_difficulty)` + `is_difficulty_allowed(difficulty)`, whereas `DifficultyExpansionProfile.obstacle_configs`, `hazard_configs`, `checkpoint_configs`, and `event_configs` do not yet have typed Resource classes enforcing `validate(active_difficulty)` and strict feature-flag mapping (`FEATURE_MOVING_OBSTACLES`, `FEATURE_FALLING_ROCKS`, `FEATURE_ENVIRONMENTAL_HAZARDS`, `FEATURE_CHALLENGE_CHECKPOINTS`, `FEATURE_SPECIAL_EVENTS`).
- **Needed:** A unified eligibility helper or consistent `allowed_difficulties` + `required_feature_id` validation contract across all four new config Resources (`SurvivalObstacleConfig`, `SurvivalHazardConfig`, `SurvivalCheckpointConfig`, `SurvivalEventConfig`) validated by `DifficultyExpansionProfile.validate()`.

---

## 5. Proposed Architecture

Phase 4 follows a strict **Data Resource (`Config`) -> Reusable Base Node (`Runtime`) -> Coordinator Subsystem (`Orchestration`)** pattern anchored inside `scripts/modes/survival/expansion/`:

1. **Configuration Layer (`Resource` scripts):**
   - `SurvivalObstacleConfig.gd`
   - `SurvivalHazardConfig.gd`
   - `SurvivalCheckpointConfig.gd`
   - `SurvivalEventConfig.gd`
   Every config declares `config_id`, `allowed_difficulties`, `required_feature_id`, spawn spacing/distance bounds, optional `reward_config: SurvivalRewardConfig`, and `validate(active_difficulty: int)`.

2. **Runtime Component Layer (`Node2D` / `Node` base scripts):**
   - `SurvivalObstacleBase.gd` (`Node2D`): Common hitbox (`collision_layer = 16`, `collision_mask = 2` or matching existing obstacle layer), single-hit debounce, `SurvivalShield` absorption check, terrain-surface clamping, `despawn_behind_distance` auto-cleanup, and `obstacle_hit` signal forwarding to `SurvivalController.register_obstacle_hit()`. Leaves `FoodObstacle`, `UnburnedAsteroid`, `BurningAsteroid`, and `PotholeHazard` untouched.
   - `SurvivalHazardBase.gd` (`Node2D`): Telegraph/warning -> Active -> Recovery/Cleanup state machine using `ObstacleWarning` / visual overlays, supporting timed and distance-bounded hazards without mutating `VehicleController` physics internals.
   - `SurvivalCheckpointGate.gd` *(additive extension)*: Accepts optional `SurvivalCheckpointConfig`, preserving all Phase 3 scalar/Easy behavior while enabling configurable visual themes, challenge modes, and optional `SurvivalRewardHandler` rewards for future Medium Challenge Checkpoints.
   - `SurvivalEventBase.gd` (`Node`): Self-contained event state machine (`IDLE -> TELEGRAPH -> ACTIVE -> COOLDOWN/COMPLETED -> CLEANUP`), triggered by distance or external gate, pause-aware, dispatching optional completion/participation rewards exclusively via `SurvivalRewardHandler`.

3. **Lifecycle & Concurrency Subsystems (Registered on `SurvivalExpansionCoordinator`):**
   - `SurvivalWorldLifecycleBase.gd` *(or extracted shared base for `SurvivalEasyWorldDirector` & future difficulty schedules)*: Owns lazy lookahead queues, clear-X spacing, finish-clear clamping, behind-vehicle pruning, active cap enforcement, and Portal Combat pause/resume safety.
   - `SurvivalEventController.gd` (`&"event_controller"`): Coordinator-registered subsystem enforcing `max_concurrent_events`, deduplicating active/completed event IDs per run, wiring completion rewards to `SurvivalRewardHandler`, and terminating active events cleanly on `on_expansion_run_reset()` / `on_expansion_run_ended()` / difficulty swap.

---

## 6. Proposed Scripts, Scenes & Configuration Files

Per the architecture rule (*"For every proposed new file, explain its responsibility and why an existing file cannot safely provide the functionality"*):

| Proposed Path | Responsibility | Why Existing Files Cannot Safely Provide It |
|---|---|---|
| `scripts/modes/survival/expansion/SurvivalObstacleConfig.gd` | Validated Resource defining obstacle type (static, moving, falling rock), speed/range parameters, spawn distance bounds, behind-despawn margin, `required_feature_id`, and `allowed_difficulties`. | `SurvivalDifficultyConfig.gd` is a static Dictionary for base Survival food/asteroid intervals only; `SurvivalPickupConfig.gd` models collectible pickups/buffs, not collision hazards with movement/despawn bounds. |
| `scripts/modes/survival/expansion/SurvivalObstacleBase.gd` | Reusable `Node2D` base handling hitbox wiring, duplicate-hit locking, `SurvivalShield` absorption, movement/patrol lifecycle hooks, `obstacle_hit` emission, and behind-camera cleanup. | `FoodObstacle.gd`, `UnburnedAsteroid.gd`, and `BurningAsteroid.gd` are concrete food/asteroid classes tied to hard-coded sprites/animations; modifying them risks regressing base Survival tests (`test_survival_mode_complete.gd`, `test_survival_three_difficulties_complete.gd`). |
| `scripts/modes/survival/expansion/SurvivalHazardConfig.gd` | Validated Resource describing environmental hazard category (telegraphed rockfall, wind gust zone, weather overlay, road surface hazard), warning duration, active duration/span, and difficulty/feature isolation. | Existing `PotholeHazard` / `LavaRiverHazard` have inline scalar exports tied directly to Hard potholes or Hell lava; no Resource abstraction exists for profile-driven hazard validation. |
| `scripts/modes/survival/expansion/SurvivalHazardBase.gd` | Reusable `Node2D` state machine (`TELEGRAPH -> ACTIVE -> CLEANUP`) integrating optional `ObstacleWarning` markers, shield checks, pause safety, and cleanup without altering `VehicleController.gd`. | Neither `PotholeHazard.gd` (Area2D road crater) nor `SnowfallManager.gd` (Endless `GameManager`-bound `CanvasLayer`) implements difficulty-isolated Survival Expansion lifecycle hooks (`on_expansion_run_reset`, `max_active_hazards`). |
| `scripts/modes/survival/expansion/SurvivalCheckpointConfig.gd` | Validated Resource describing checkpoint index/distance, checkpoint mode (`SAFE` vs `CHALLENGE`), title/tint metadata, `required_feature_id`, optional `reward_config`, and `allowed_difficulties`. | `SurvivalCheckpointGate.gd` currently receives raw scalar fields inline in `SurvivalEasyWorldDirector._spawn_checkpoint()`; `DifficultyExpansionProfile.checkpoint_configs` already anticipates typed config Resources. |
| `scripts/modes/survival/expansion/SurvivalEventConfig.gd` | Validated Resource describing special event identity, trigger distance/window, telegraph/active duration, concurrency key, `required_feature_id`, optional completion `SurvivalRewardConfig`, and `allowed_difficulties`. | No event config Resource exists anywhere in `scripts/modes/survival/`; `DifficultyExpansionProfile.event_configs` is currently an untyped `Array[Resource]`. |
| `scripts/modes/survival/expansion/SurvivalEventBase.gd` + `SurvivalEventController.gd` | `SurvivalEventBase`: reusable event runtime (`TELEGRAPH -> ACTIVE -> ENDED`). `SurvivalEventController`: coordinator-registered subsystem (`&"event_controller"`) enforcing `max_concurrent_events`, per-run uniqueness, and reset/end teardown. | `SurvivalExpansionCoordinator` intentionally holds only profile resolution and subsystem lifecycle forwarding (`set_process(false)`), and `SurvivalRewardHandler` handles reward dispatch only—neither owns timed in-world event execution or concurrency caps. |
| `scripts/modes/survival/expansion/SurvivalWorldDirectorBase.gd` *(or shared lifecycle helper)* | Shared base class extracted from `SurvivalEasyWorldDirector` providing lazy lookahead spawning, behind-vehicle pruning, clear-X spacing, finish-clear zone enforcement, concurrency counters, and reset/switch cleanup across all difficulties. | Keeping scheduling logic solely inside `SurvivalEasyWorldDirector.gd` would force Phase 5 (Medium) to duplicate lazy spawning and cleanup code; extracting a base preserves Easy behavior identically while preventing duplicate world directors. |
| **Additive Update:** `DifficultyExpansionProfile.gd` & `SurvivalCheckpointGate.gd` | Extend `DifficultyExpansionProfile.validate()` to call `.validate(difficulty_id)` on `obstacle_configs`, `hazard_configs`, `checkpoint_configs`, `event_configs`, and check their `allowed_difficulties` / `required_feature_id`. Add optional `apply_config(cfg: SurvivalCheckpointConfig)` to `SurvivalCheckpointGate`. | Updating existing validators & gate in-place avoids parallel config validators or competing checkpoint scripts. |
| **Test Suite:** `tests/test_survival_expansion_phase4.gd` | Comprehensive automated verification of all Phase 4 foundations, caps, isolation, cleanup, reward integration, and zero Hard Portal Combat interference. | Dedicated Phase 4 suite protects Phase 1–3 tests and baseline fixtures without altering them. |

*Note on Scenes & Assets:* Phase 4 establishes reusable script/Resource foundations and at most lightweight abstract test fixtures inside `tests/` or minimal reusable base scenes if needed during Phase 4 approval—content-heavy obstacle/hazard/event visuals and Medium content belong to **Phase 5**, not Phase 4.

---

## 7. Feature Dependency Diagram

```mermaid
flowchart TD
    SDC["SurvivalDifficultyConfig (Single Base Authority)"] --> DEP["DifficultyExpansionProfile (Easy / Medium / Hard Flags and Caps)"]
    DEP --> SER["SurvivalExpansionResolver (3-Way Validation and Isolation)"]
    SER --> SEC["SurvivalExpansionCoordinator (Registry and Run Lifecycle)"]

    SC["SurvivalController (Owns Run State, Vehicle, Terrain, Shield, HUD)"] --> SEC
    SC -. Hard Only .-> PCM["PortalCombatManager (Isolated on HARD)"]

    SEC --> SRH["SurvivalRewardHandler (Single Expansion Reward Dispatch)"]
    SEC --> SMC["SurvivalMagnetController (Easy Coin Magnet)"]
    SEC --> SEVC["SurvivalEventController (Phase 4 Special Events)"]
    SEC --> SWDB["SurvivalWorldDirectorBase (Phase 4 Shared Spawn and Pruning)"]

    SWDB --> SEWD["SurvivalEasyWorldDirector (Phase 3 Easy Schedule)"]
    SWDB -. Phase 5 .-> SMWD["Medium Expansion Schedule (Future Phase 5)"]

    SOC["SurvivalObstacleConfig"] --> SOB["SurvivalObstacleBase"]
    SHC["SurvivalHazardConfig"] --> SHB["SurvivalHazardBase"]
    SCC["SurvivalCheckpointConfig"] --> SCG["SurvivalCheckpointGate (Extended)"]
    SRC["SurvivalRoadZoneGate (Existing Phase 3)"] --> SWDB
    SECFG["SurvivalEventConfig"] --> SEB["SurvivalEventBase"]

    SEVC --> SEB
    SWDB --> SOB
    SWDB --> SHB
    SWDB --> SCG
    SCG --> SRH
    SEB --> SRH
```

---

## 8. Difficulty Eligibility Design

1. **Uniform Contract Across Every Config Resource:**
   Every Phase 4 Resource (`SurvivalObstacleConfig`, `SurvivalHazardConfig`, `SurvivalCheckpointConfig`, `SurvivalEventConfig`) implements:
   - `allowed_difficulties: Array[int]` (rejects `EASY/MEDIUM/HARD` mismatches when `validate(active_difficulty)` runs).
   - `required_feature_id: StringName` (e.g., `FEATURE_MOVING_OBSTACLES`, `FEATURE_FALLING_ROCKS`, `FEATURE_ENVIRONMENTAL_HAZARDS`, `FEATURE_CHALLENGE_CHECKPOINTS`, `FEATURE_SPECIAL_EVENTS`).
   - `is_eligible(difficulty: int, profile: DifficultyExpansionProfile) -> bool` returning `true` **only if** `profile != null`, `profile.expansion_enabled`, `difficulty in allowed_difficulties`, and `(required_feature_id == &"" or profile.is_feature_enabled(required_feature_id))`.
2. **Difficulty Matrix in Phase 4:**
   - **EASY:** Preserves all 5 approved Phase 3 features (`coin_magnet`, `repair_pickup`, `treasure_collection`, `bonus_coin_zones`, `safe_checkpoints`). All Phase 4 obstacle/hazard/event Medium configs evaluate to ineligible.
   - **MEDIUM:** Validated foundation ready; no playable Medium content enabled until **Phase 5** explicit approval (Phase 4 validates empty/mock/foundation configs and ensures zero unintended spawns when running normal Medium Survival gameplay).
   - **HARD:** Keeps `DifficultyExpansionProfile.create_hard_profile()` disabled by default (`expansion_enabled = false`), rejects Easy/Medium Phase 4 configs, and preserves **Portal Combat** untouched and exclusive to Hard.

---

## 9. Protected-File Impact Assessment

| Protected File / System | Phase 4 Modification Needed? | Assessment & Safeguard |
|---|---|---|
| `VehicleController.gd`, `VehicleRegistry.gd`, `VehicleDriverRig.gd`, `VehicleCharacterConfig.gd`, `scenes/vehicle/*.tscn` | **NO** | Zero modifications. Any future wind/environmental force interaction must NOT alter vehicle physics scripts or `.tscn` properties without separate explicit approval; visual/hazard foundations work via existing `Area2D`/controller hit APIs. |
| Garage Architecture | **NO** | All 19 registered vehicles remain untouched. |
| `HUDController.gd`, `game_hud.gd`, `scenes/ui/game_hud.tscn` | **NO** | Phase 4 event/checkpoint notifications reuse `SurvivalController.show_expansion_toast()` (`hud.show_toast(...)`). |
| `SaveManager.gd` | **NO** | Zero changes. All expansion coins/gems/lives/fuel use existing `SurvivalRewardHandler -> SurvivalController` path. |
| `SurvivalCollectible.gd`, `SurvivalCollectibleSpawner.gd`, `SurvivalGem.gd`, `SurvivalShield.gd` | **NO** | Phase 4 obstacle/hazard bases only *query* `SurvivalShield.is_protecting()` / `absorb_impact()` and `collectible_spawner._is_blocked()` read-only. |
| Portal Combat (`scripts/modes/survival/combat/`, `scenes/modes/survival/combat/`, `assets/combat/`) | **NO** | Completely isolated. Additionally, `SurvivalEventController` and `SurvivalWorldDirectorBase` pause/skip processing whenever `SurvivalController.is_in_combat == true`. |
| Phase 1–3 Architecture | **Minimal Additive Only** | Preserve APIs of Phase 1–3 classes verbatim; only additive optional config support on `SurvivalCheckpointGate.gd`, Resource validation in `DifficultyExpansionProfile.gd`, shared lifecycle base extraction keeping `SurvivalEasyWorldDirector.gd` 100% compatible, and coordinator registration of `event_controller` in `SurvivalController.gd`. |

---

## 10. Testing Strategy

Create a standalone automated suite `tests/test_survival_expansion_phase4.gd` executed headlessly via `godot --headless --path . --script tests/test_survival_expansion_phase4.gd`:

1. **Obstacle Configuration & Lifecycle:** Valid/invalid `SurvivalObstacleConfig` validation, `SurvivalObstacleBase` hitbox single-hit locking, `SurvivalShield` absorption, finish-clear clamping, behind-camera auto-despawn (`despawn_behind_distance`), and duplicate spawn prevention.
2. **Environmental Hazard Activation & Cleanup:** `SurvivalHazardConfig` validation, `SurvivalHazardBase` state transitions (`TELEGRAPH -> ACTIVE -> CLEANUP`), `ObstacleWarning` integration, pause safety, zero `VehicleController` physics mutation, and cleanup on restart/end.
3. **Checkpoint Configuration & Compatibility:** `SurvivalCheckpointConfig` validation (`SAFE` vs `CHALLENGE`), `SurvivalCheckpointGate` backward compatibility with Phase 3 Easy `270m/540m` gates, single activation, grounded overshoot handling, zero heal/fuel/teleport, and duplicate prevention.
4. **Special Event Lifecycle:** `SurvivalEventConfig` validation, `SurvivalEventController` concurrency limit enforcement (`max_concurrent_events = 1`), overlap rejection, timer/distance expiry, completion reward dispatch through `SurvivalRewardHandler`, and mid-event cancellation on `restart_run()` / `finish_run()`.
5. **Difficulty Eligibility & Cross-Difficulty Isolation:** Verify Easy rejects Medium obstacle/hazard/event configs; Medium rejects Easy/Hard configs; Hard rejects Easy/Medium configs; switching `EASY -> MEDIUM -> HARD -> EASY` leaves zero stale world nodes, hazards, or active events.
6. **Restart, Finish & Teardown Cleanup:** Verify `restart_run()`, `_on_finish_line_crossed()`, `finish_run()`, and scene `queue_free()` leave zero active timers, zero processing sub-nodes, and zero leaked references or ObjectDB leaks.
7. **Duplicate Spawn & Double-Reward Prevention:** Verify token lock in `SurvivalRewardHandler` and world director instance registry reject duplicate spawns/claims cleanly.
8. **Hard Portal Combat Preservation & Isolation:** Verify `portal_combat_manager` remains exclusive to `HARD`, and expansion directors/events suspend cleanly during `enter_combat_mode()` / `exit_combat_mode()`.
9. **Full Regression Pass:** Re-run `tests/test_survival_expansion_phase1.gd`, `phase2.gd`, `phase3.gd`, `test_survival_three_difficulties_complete.gd`, `test_survival_mode_complete.gd`, `test_survival_destination.gd`, `test_portal_combat_phase9.gd`, `test_portal_combat_phase10.gd`, `test_fuel_consumption_and_collection.gd`, `test_survival_shield_gems.gd`, `test_survival_lives_and_recovery.gd`, `test_survival_nitro.gd`, plus unmodified baseline `tests/test_survival_collectibles.gd` *(noting its 2 pre-existing fuel fixture assertions separately from Phase 4 results)*.

---

## 11. Performance Considerations (Mobile Target)

- **Zero Idle Polling:** Base obstacle/hazard nodes disable `_process` and `_physics_process` unless actively airborne/moving/telegraphing; idle event controllers keep `set_process(false)` when no event is active.
- **Bounded Active Node Caps:** Enforce `DifficultyExpansionProfile.max_active_expansion_obstacles` (`<= 4`), `max_active_hazards` (`<= 3`), `max_active_checkpoints_or_zones` (`<= 2`), and `max_concurrent_events` (`<= 1`) before instantiating any node.
- **Lazy Lookahead Spawning & Behind Pruning:** Only instantiate obstacles/hazards/gates within `SPAWN_LOOKAHEAD_PX` ahead of `vehicle.global_position.x`, avoiding mass upfront `TerrainGenerator` chunk evaluation, and free passed objects once `veh_x - node_x > despawn_behind_distance`.
- **Pooled-Friendly Design:** `SurvivalObstacleBase` and `SurvivalHazardBase` should expose a clean `reset_for_spawn()` hook (matching `SurvivalPickupBase.reset_pickup()`) so lightweight pooling can be added seamlessly in Phase 5/6 if spawn rates warrant it.

---

## 12. Risks & Possible Regressions

| Risk | Mitigation |
|---|---|
| **Premature `TerrainGenerator` chunk generation** when sampling `get_surface_y_at_world_x(x)` far ahead | Enforce lazy horizon spawning (`x <= vehicle.global_position.x + SPAWN_LOOKAHEAD_PX`) inside `SurvivalWorldDirectorBase`. |
| **Phase 3 Easy regression** when refactoring `SurvivalEasyWorldDirector` onto `SurvivalWorldDirectorBase` or adding `SurvivalCheckpointConfig` to `SurvivalCheckpointGate` | Keep exact existing scalar signatures working cleanly; gate by `test_survival_expansion_phase3.gd` after every refactor step. |
| **Collision with Portal Combat in Hard** if an event/hazard spawns near or continues running inside `CombatZone` | Check `SurvivalController.is_in_combat` inside `SurvivalWorldDirectorBase`, `SurvivalObstacleBase`, `SurvivalHazardBase`, and `SurvivalEventController` (`set_process(false)` while in combat). |
| **Shield bypass or double-hit damage** on new obstacle/hazard types | Route all vehicle impact damage strictly through `SurvivalShield.is_protecting() -> absorb_impact()` and `SurvivalController.register_obstacle_hit()` debounce lock. |
| **Premature physics edits for wind hazards** | Keep wind/weather hazards strictly architectural/event-telegraphed in Phase 4 without touching `VehicleController.gd` physics; escalate any physics force API only if explicitly approved later. |

---

## 13. Recommended Implementation Order (After Approval)

1. **Step 1 – Configuration Resources:** Implement `SurvivalObstacleConfig.gd`, `SurvivalHazardConfig.gd`, `SurvivalCheckpointConfig.gd`, `SurvivalEventConfig.gd`, and add config-array validation hooks in `DifficultyExpansionProfile.gd`.
2. **Step 2 – Reusable Runtime Bases:** Implement `SurvivalObstacleBase.gd`, `SurvivalHazardBase.gd`, `SurvivalEventBase.gd`, and add optional `SurvivalCheckpointConfig` support to `SurvivalCheckpointGate.gd`.
3. **Step 3 – Lifecycle & Event Subsystems:** Extract `SurvivalWorldDirectorBase.gd` cleanly (keeping `SurvivalEasyWorldDirector.gd` 100% green), implement `SurvivalEventController.gd`, and register `&"event_controller"` inside `SurvivalController._ensure_expansion_coordinator()`.
4. **Step 4 – Automated Verification:** Write and run `tests/test_survival_expansion_phase4.gd`, verify zero syntax/import errors, and execute all Phase 1–3 + Portal Combat + Survival regression suites.
5. **Step 5 – Read-Only Audit & Phase 4 Reports:** Verify zero edits to protected files and Git safety before delivering reports for Project Architect review.

---

## 14. Pending Decisions Requiring Project Architect Approval

Before authorizing Phase 4 implementation, please confirm your decision on the following architectural choices:

1. **Shared World Director Inheritance (`SurvivalWorldDirectorBase.gd`):** Approve extracting the common lookahead scheduling, clear-X placement, finish-clear clamping, behind-vehicle pruning, and teardown logic into `SurvivalWorldDirectorBase.gd` so `SurvivalEasyWorldDirector.gd` (Phase 3) and future Medium schedules (Phase 5) share one lifecycle base without duplicate directors.
2. **Environmental Wind/Force Policy (Protected `VehicleController.gd`):** Confirm that Phase 4 `SurvivalHazardBase` and `SurvivalEventBase` will **not** modify `VehicleController.gd` physics in Phase 4 (focusing purely on architecture, warnings/telegraphs, hit/absorb lifecycles, visibility/camera overlays, and optional shield/score/reward triggers), and defer any vehicle-physics wind impulse decision to Phase 5 review if ever requested.
3. **Additive `SurvivalCheckpointGate.gd` Extension:** Approve extending `SurvivalCheckpointGate.gd` additively with an optional `SurvivalCheckpointConfig` parameter (retaining existing `setup(...)` compatibility and zero heal/fuel/teleport/respawn behavior).
4. **No Playable Medium Gameplay Content in Phase 4:** Confirm that Phase 4 ships **foundations, base classes, configs, coordinator wiring, and automated Phase 4 unit/integration tests only**, while all playable Medium content/scenes/assets wait cleanly until **Phase 5**.

---

## 15. Final Implementation Readiness Checklist

- [x] Phase 3 formally approved by Project Architect
- [x] Read-only Git baseline recorded (`feature/gem-system` @ `3a5f5da`)
- [x] Existing obstacle, hazard, weather, checkpoint, portal combat, and Phase 1–3 codebases inspected
- [x] Reusable vs. missing components mapped cleanly with zero duplication
- [x] Protected-system boundaries (`VehicleController`, `HUD`, `SaveManager`, `PortalCombat`, `SurvivalShield`, `SurvivalCollectibleSpawner`) verified
- [x] Dependency graph and 11-point Phase 4 test plan specified
- [ ] **Pending:** Explicit Project Architect approval of the Phase 4 architecture & Pending Decisions (§14) before implementation starts
