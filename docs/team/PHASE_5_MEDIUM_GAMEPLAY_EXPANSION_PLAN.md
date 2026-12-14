# PHASE 5 – MEDIUM DIFFICULTY GAMEPLAY EXPANSION PLAN
**Project:** Survival Mode Expansion (Easy, Medium & Hard)  
**Phase:** Phase 5 – Medium Difficulty Gameplay Expansion (Read-Only Inspection & Specification Planning Only)  
**Engine:** Godot `4.7.2.stable`  
**Workspace:** `/home/johnwick/cloneeeeee/hill-climb-V2`  
**Branch / HEAD:** `feature/gem-system` @ `3a5f5da add gem`  
**Status:** **Specification Plan Only — Awaiting Project Architect Decisions & Separate Implementation Authorization**

> **Notice:** Phase 1, Phase 2, Phase 3, and Phase 4 have all received formal Project Architect approval. No Phase 5 gameplay code, scenes, tests, or assets have been implemented yet. Per the Phase 5 boundary rules, every section explicitly separates confirmed existing functionality, reusable foundations, proposed specifications, unresolved decisions requiring Project Architect sign-off, and excluded/postponed features.

---

## 1. Executive Summary
This document defines a balanced, implementation-ready specification plan to expand **Survival Mode – Medium** (`1300 m` destination, `1.5x` score multiplier) using the formally approved Phase 1–4 reusable architecture. All five proposed features—**Moving Obstacles**, **Falling Rocks**, **Environmental Hazards**, **Challenge Checkpoints**, and **Special Survival Events**—reuse `SurvivalWorldDirectorBase`, `SurvivalObstacleBase`, `SurvivalHazardBase`, `SurvivalCheckpointGate`, `SurvivalEventController`, `SurvivalRewardHandler`, `ObstacleWarning`, `GroundShadow`, `SurvivalShield`, and existing project audio/visual assets while keeping **vehicle physics (`VehicleController.gd`), HUD scenes, `SaveManager.gd`, Easy features, Hard gameplay, and Hard-only Portal Combat completely untouched**.

---

## 2. Project & Git State

### Verified Environment & Git Baseline
- **Verified Path:** `/home/johnwick/cloneeeeee/hill-climb-V2` (`project.godot` verified present)
- **Git Branch:** `feature/gem-system`
- **HEAD Commit:** `3a5f5da add gem`
- **Tracked Modifications (`git diff --stat`):**
  - `scripts/modes/survival/SurvivalController.gd` (Portal Combat + Phase 1–4 coordinator/director/event wiring)
  - `scripts/ui/HUDController.gd` (`+3` pre-existing user `MultiTouchPedal` lines)
  - `scripts/ui/game_hud.gd` (`+3` pre-existing user `MultiTouchPedal` lines)
  - `scripts/vehicle/VehicleController.gd` (`+15/-12` pre-existing user visual suspension lines)
- **Formally Approved Expansion Stack Present (`scripts/modes/survival/expansion/`):**
  - Phase 1: `DifficultyExpansionProfile.gd`, `SurvivalExpansionResolver.gd`, `SurvivalExpansionCoordinator.gd`
  - Phase 2: `SurvivalRewardConfig.gd`, `SurvivalPickupConfig.gd`, `SurvivalPickupBase.gd`, `SurvivalRewardHandler.gd`
  - Phase 3: `SurvivalMagnetController.gd`, `SurvivalRoadZoneGate.gd`, `SurvivalWorldPickup.gd`, `SurvivalTreasurePickup.gd`, `SurvivalEasyWorldDirector.gd`
  - Phase 4: `SurvivalObstacleConfig.gd`, `SurvivalHazardConfig.gd`, `SurvivalCheckpointConfig.gd`, `SurvivalEventConfig.gd`, `SurvivalObstacleBase.gd`, `SurvivalHazardBase.gd`, `SurvivalEventBase.gd`, `SurvivalWorldDirectorBase.gd`, `SurvivalEventController.gd`, additive config support on `SurvivalCheckpointGate.gd`

### Formal Phase 4 Approval Recording Note
Per the strict read-only boundary, existing reports (`PHASE_4_IMPLEMENTATION_AND_AUDIT_REPORT.md` and `PHASE_4_FINAL_VERIFICATION_REPORT.md`) were **not overwritten or modified**. Updating their status headers to record formal Phase 4 approval is deferred pending your explicit permission (or can remain recorded in this plan & future Phase 5 status documents).

---

## 3. Phase 1–4 Architecture Inspection

### A. Confirmed Existing Functionality
1. **Base Survival Medium Configuration (`SurvivalDifficultyConfig.gd`):**
   - `MEDIUM_DISTANCE = 1300.0 m` (`130,000 px`), `score_multiplier = 1.5`.
   - Active base hazards: Food obstacles (`food_warnings = true`, interval `1.4–2.5 s`) and silent Unburned Asteroids (`unburned_asteroids = true`, `unburned_asteroid_warnings = false`, interval `3.0–5.0 s`).
   - Hard-only hazards already off on Medium: `burning_asteroids = false`, `potholes = false`, and `PortalCombatManager` is inactive (`is_active_for_run = false`).
2. **Default Medium Expansion Profile (`DifficultyExpansionProfile.create_medium_profile()`):**
   - Already activates all five Medium feature flags: `FEATURE_MOVING_OBSTACLES`, `FEATURE_FALLING_ROCKS`, `FEATURE_ENVIRONMENTAL_HAZARDS`, `FEATURE_CHALLENGE_CHECKPOINTS`, `FEATURE_SPECIAL_EVENTS`.
   - Already enforces concurrency caps: `max_active_expansion_obstacles = 4`, `max_active_hazards = 3`, `max_active_checkpoints_or_zones = 2`, `max_concurrent_events = 1`, `respect_finish_clear_zone = true`.
3. **Reward, Shield & Damage Pathways:**
   - `SurvivalRewardHandler` dispatches validated `COIN`, `GEM`, `FUEL`, `LIFE` rewards with unique per-run tokens; `SurvivalController.heal_survival_life()` and `grant_expansion_*()` feed single run-end SaveManager wallet banking cleanly.
   - `SurvivalShield` (`survival_shield` group) intercepts contacts via `is_protecting() -> absorb_impact(pos)`.
   - `SurvivalController.register_obstacle_hit()` applies `1`-life damage with `0.8 s` invulnerability debouncing and crash SFX.

---

## 4. Phase 4 Foundation Reuse Assessment

### B. Recommended Reusable Foundations & Assets Already in Project

| Foundation / Asset | Exact Path | How Phase 5 Will Reuse It |
|---|---|---|
| Shared world scheduler | `SurvivalWorldDirectorBase.gd` | Extend cleanly for Medium scheduled world spawns, clear-X spacing (`_find_clear_world_x`), finish-clear zone enforcement (`1500 px`), duplicate ID prevention, and reset/switch cleanup. |
| Obstacle runtime & config | `SurvivalObstacleBase.gd`, `SurvivalObstacleConfig.gd` | Power Moving Obstacles (`HORIZONTAL_PATROL`, `VERTICAL_OSCILLATION`) and Telegraphed Falling Rocks (`GRAVITY_FALL`) with shield & hit-lock support. |
| Hazard runtime & config | `SurvivalHazardBase.gd`, `SurvivalHazardConfig.gd` | Power Environmental Hazards (`TELEGRAPH -> ACTIVE -> COOLDOWN -> COMPLETED`) cleanly without editing `VehicleController.gd`. |
| Checkpoint gate & config | `SurvivalCheckpointGate.gd`, `SurvivalCheckpointConfig.gd` | Reuse `CheckpointMode.CHALLENGE`, `LANDED_PAST_LINE` air overshoot guard, and `SurvivalRewardHandler` bonus payout on passed objectives. |
| Event runner & config | `SurvivalEventController.gd`, `SurvivalEventConfig.gd`, `SurvivalEventBase.gd` | Orchestrate Medium distance/checkpoint-triggered Special Survival Events under `max_concurrent_events = 1`. |
| Warnings & shadows | `ObstacleWarning.tscn`, `GroundShadow.tscn` | Reuse ground pulsing ring, alert icon, `obstacle_warning_blip.wav`, and ground-tracking shadow for telegraphed rockfalls and moving hazard zones. |
| Rock & barrier artwork | `assets/terrain/landslide/falling_rock_01.png`, `falling_rock_02.png`, `assets/terrain/rocks/large_rock_boulder_01.png`, `assets/indian_locations/asset_collection_v2/shared/barriers/barricade_yellow_black_stripes.png`, `barrier_concrete_jersey.png`, `assets/indian_roads/indian_traffic_cone.png` | Reuse existing crisp game sprites with zero blocking external art generation needed (optional dedicated sprites remain possible if requested). |
| Wind, dust & fog VFX/SFX | `assets/effects/wind/dust/dust_01_soft_puff.png`, `assets/effects/wind/streaks/wind_streak_01_single_wave.png`, `wind_streak_02_double_stream.png`, `assets/effects/snowfall/fog_overlay.png`, `assets/environment/survival/destroyed_city/background/haze/dusty_atmospheric_haze_layer.png`, `assets/audio/survival/sfx/asteroids/stone_rock_crash_heavy.wav`, `assets/audio/ambience/countryside_wind_ambience.wav` | Reuse directly for Falling Rock impacts and Wind/Dust atmospheric hazard overlays and cues. |

*(Phase 4 Low-Severity Polish Note: Before relying on upper-bounded/repeatable `DISTANCE_WINDOW` events or dense dynamic spawns, we can optionally apply the two Low-severity polish improvements noted in the Phase 4 audit—adding `trigger_end_distance_m` handling in `SurvivalEventController._evaluate_distance_triggers()` and pruning despawned transient obstacles from `_spawned_nodes`.)*

---

## 5. Feature A — Moving Obstacles Specification

### C. Proposed Gameplay Behavior
- **Goal:** Introduce predictable, timing-based mobile obstacles on Medium without changing vehicle physics or creating unfair overlapping clusters.
- **Recommended Archetypes (2 reusable configs using `SurvivalObstacleBase`):**
  1. **Shunting Construction Barricade (`HORIZONTAL_PATROL`):** Reuses `barricade_yellow_black_stripes.png` (+ flashing beacon pulse), sliding smoothly forward/backward along the local terrain contour (`±110 px` / `±1.1 m` patrol range at `85 px/s`), keeping bottom contact flush with `get_surface_y_at_world_x(global_position.x)`. Players time their acceleration or boost cleanly past the swing window.
  2. **Oscillating Drone / Hazard Buoy (`VERTICAL_OSCILLATION`):** Reuses `industrial_machinery_details.png` / warning beacon (`1.0x` scale hover) oscillating vertically between road-clearance height (`-135 px`, drivable underneath cleanly for most cars) and low block height (`-42 px`) at `75 px/s` (`range = 46 px`).
- **Placement Strategy:** **Fixed/seeded distance windows** (4 instances across `1300 m`: e.g., `~210 m`, `~560 m`, `~890 m`, `~1120 m`) placed via `SurvivalMediumWorldDirector` (`_find_clear_world_x()`), spaced at least `80 m` from checkpoints/events and outside `1285–1300 m` finish clear zone. **Recommended over purely random timer spawns** so moving hazards never overlap landing food obstacles awkwardly.
- **Collision, Shield & Lifecycle:**
  - Single-hit Area2D overlap via `SurvivalObstacleBase.process_vehicle_contact()` -> checks `SurvivalShield.is_protecting() -> absorb_impact()`, else calls `SurvivalController.register_obstacle_hit()` (`-1` life with existing `0.8 s` debounce).
  - Auto-deactivates/prunes when `veh.global_position.x - pos.x > 1600 px`; full cleanup on `restart_run()`, finish, or difficulty change.

### D. Decisions Requiring Project Architect Approval (Feature A)
1. Approve **2 archetypes** (terrain-following horizontal barricade + vertical hovering hazard) vs horizontal-only?
2. Confirm **4 scheduled distance windows** across `1300 m` (`~210m, 560m, 890m, 1120m`) vs fewer/more, and confirm speed (`75–90 px/s`)?
3. Confirm existing **-1 life hit + Shield absorb** behavior (no instant Game Over, no physics pushback force on `VehicleController`)?
4. Confirm reusing existing barrier/machinery sprites vs generating custom new moving-obstacle sprites?

---

## 6. Feature B — Falling Rocks Specification

### C. Proposed Gameplay Behavior
- **Design Distinction from Base Medium:** Normal Medium *already* spawns **silent** `UnburnedAsteroid` hazards (`3.0–5.0 s`). Phase 5 Falling Rocks add **telegraphed, high-anticipation boulder drops** in deliberate zones/waves so players read terrain warnings and react with braking, boosting, or shield timing—distinct from silent asteroids!
- **Trigger & Telegraphing:**
  - Triggered ahead of the vehicle (`lead = veh_speed * 0.85 + 240..460 px`, minimum `300 px` horizontal spacing between drops) inside Medium Rockfall Sections / Events (`~340 m`, `~740 m`, `~1040 m`), pausing normal random food spawns for `1.5 s` per drop to avoid unavoidable wall-stacking.
  - Spawns `ObstacleWarning.tscn` + plays `obstacle_warning_blip.wav` + `GroundShadow.tscn` at projected landing `x` for **`1.15 s` telegraph lead** before releasing `SurvivalObstacleBase` (`FALLING`, `GRAVITY_FALL`, spawning `620 px` above terrain).
- **Road Impact & Post-Impact Behavior:**
  - Plays `stone_rock_crash_heavy.wav` + `asteroid_impact_dust_effect.png` / `LandingDustEffect` + subtle `0.22` camera trauma on impact.
  - **Recommended Post-Landing Rule:** Immediately sets `can_damage_vehicle = false` and `has_touched_ground = true` on road impact, then settles briefly (`0.45 s` visual crumble/fade) and frees cleanly. *Rationale:* Leaving heavy `StaticBody2D` walls on steep Survival hills without vehicle-physics tuning can trap slow garage vehicles (`Tractor`, `MoonRover`); unlike Hard potholes, disarmed impact bursts preserve Medium fairness and `VehicleController` safety!
- **Lifecycle & Protection:** Cap max active falling rocks at `<= 2–3` (`DifficultyExpansionProfile.max_active_hazards`); no spawns past `finish_world_x - 1500 px`; cleared immediately on restart, finish, or switching difficulties.

### D. Decisions Requiring Project Architect Approval (Feature B)
1. Confirm **`1.15 s` telegraph warning (`ObstacleWarning` + `GroundShadow`)** so Falling Rocks remain distinct from existing silent `UnburnedAsteroid` drops?
2. Confirm **scheduled Rockfall Sections (`~340m, ~740m, ~1040m`)** vs continuous timer replacement of `UnburnedAsteroid`?
3. Confirm **disarm + fade-out (`0.45 s`) on ground contact** vs leaving a lingering road obstacle hitbox on the ground?
4. Confirm reusing `assets/terrain/landslide/falling_rock_01.png` / `02.png` + `large_rock_boulder_01.png` + `stone_rock_crash_heavy.wav`?

---

## 7. Feature C — Environmental Hazards Specification

### C. Proposed Gameplay Behavior (Strictly Zero Vehicle Physics Edits)
Because `VehicleController.gd` is protected (no wind impulse, tire-grip, or gravity changes authorized), Medium Environmental Hazards operate safely via **telegraphed danger zones, readability/weather challenges, and non-physics hazard pressures** built on `SurvivalHazardBase`:

1. **Candidate 1 (Recommended Default) — Dust Squall / Low-Visibility Gale Zone (`WEATHER_OVERLAY`, `~480 m` and `~980 m`):**
   - `1.0 s` wind warning sound (`countryside_wind_ambience.wav`) + toast telegraph -> **`6.5 s` active wind/dust squall** rendered cleanly in a dedicated mid-depth layer (`fog_overlay.png` + blowing `wind_streak_01_single_wave.png` / `dust_01_soft_puff.png` capped at `<= 0.34` opacity so HUD, vehicle, and `ObstacleWarning` rings remain clearly visible!).
   - *Gameplay challenge:* Reduces long-range skyline contrast cleanly for `6.5 s`, forcing closer attention to ground warning rings and moving obstacles; fades out smoothly over `0.8 s` (`COOLDOWN -> COMPLETED`). Zero physics mutation, zero cheap unblockable damage.
2. **Candidate 2 (Recommended Default) — Unstable Rockslide Strip (`FALLING_ZONE`, `~660 m` and `~1160 m`):**
   - A `24 m` (`2400 px`) marked canyon strip (`start_world_x` to `end_world_x`) telegraphed by roadside rock markers and dust puffs; entering triggers `2` spaced telegraphed Falling Rocks strictly within the strip (`SurvivalHazardBase` -> `SurvivalObstacleBase`) rather than unavoidable instant hits. Leaving the zone immediately cancels remaining queued spawns inside the strip.
3. **Overlap & Fairness Rule:** Maximum 1 active `WEATHER_OVERLAY` at a time and strictly non-overlapping with `Challenge Checkpoints` or the `1285–1300 m` Finish Clear Zone.

### E. Excluded / Postponed Environmental Concepts (Not Recommended Without Separate Physics Approval)
- **Headwind / Tailwind force fields or Ice/Oil friction modifiers:** Require mutating `VehicleController.gd` linear forces or wheel friction; **excluded in Phase 5** unless separately approved.

### D. Decisions Requiring Project Architect Approval (Feature C)
1. Approve **Dust Squall Visibility Overlay** (`<= 0.34` opacity, non-physics) + **Unstable Rockslide Strip** (`FALLING_ZONE`) as the two Medium Environmental Hazard types?
2. Or would you prefer adding an approved non-physics penalty (e.g., `+25%` temporary fuel burn rate inside a Wind Headwind zone using existing `SurvivalController.fuel_burn_scale` without modifying `VehicleController.gd`), or keeping hazards strictly visual/rockfall-spawning?
3. Confirm max 1 overlapping weather/zone hazard at a time and zero `VehicleController.gd` physics modifications?

---

## 8. Feature D — Challenge Checkpoints Specification

### C. Proposed Gameplay Behavior
- **Goal:** Contrast directly with Phase 3 Easy Safe Checkpoints (`270m / 540m` passive coin rewards) by requiring an in-run **skill objective** across two Medium stretches without restoring lives, restoring fuel, teleporting, or respawning.
- **Proposed Medium Placement (`1300 m` track):**
  - **Challenge Checkpoint 1 (`450 m` — "Clean Streak" Challenge):** Armed cleanly when passing `250 m` (start marker/toast: `"CHALLENGE 1: 250m->450m — NO HITS!"`). Succeed if the vehicle crosses `450 m` without losing a Survival life between `250 m` and `450 m` (`require_no_damage = true`).
  - **Challenge Checkpoint 2 (`950 m` — "Precision Pace / Collection" Challenge):** Armed at `720 m` (start toast: `"CHALLENGE 2: 720m->950m IN 18s!"` *or* `"COLLECT 6 COINS"`). Succeed by reaching `950 m` within the `18.0 s` stretch window (`challenge_time_limit_sec = 18.0`).
- **Success & Failure Handling:**
  - **On Success (`challenge_passed == true`):** `SurvivalCheckpointGate` turns vibrant gold/green, emits `LandingDustEffect`, plays `gem_pickup.wav`, shows `"CHALLENGE COMPLETE!"`, and grants **`+25 coins`** (CP1) / **`+30 coins + 1 shield gem`** (CP2) via `SurvivalRewardHandler` (exact claim token per checkpoint per run).
  - **On Failure (`challenge_passed == false`):** Run continues seamlessly! Gate marks crossed, turns amber/muted, shows `"CHALLENGE MISSED"` toast, and grants **`0` bonus reward** (no game over, no forced retry lock, no extra damage).
  - **Retry & Persistence:** Reset cleanly whenever the player triggers `restart_run()` (per-run state only; no new `SaveManager.gd` keys or permanent checkpoint resume/respawn).

### D. Decisions Requiring Project Architect Approval (Feature D)
1. Approve **2 Medium Challenge Checkpoints (`450 m` Clean Streak + `950 m` Timed Sprint)**?
2. Confirm proposed failure behavior (**forfeit bonus reward only**, keep racing—no forced fail/game-over)?
3. Confirm proposed rewards (**CP1: `+25 coins`; CP2: `+30 coins` or `+25 coins + 1 gem`**) via `SurvivalRewardHandler`?
4. Confirm **per-run memory only** (resets on `restart_run()`, zero `SaveManager.gd` changes)?

---

## 9. Feature E — Special Survival Events Specification

### C. Proposed Gameplay Behavior
- **Constraint Check:** Medium-only (`allowed_difficulties = [MEDIUM]`, `FEATURE_SPECIAL_EVENTS`), strictly `max_concurrent_events = 1` via `SurvivalEventController`, zero Portal Combat overlap, and single-run event completion locking.
- **Proposed Scheduled Medium Events (2 distinct events across `1300 m`):**
  1. **Event 1 — "Rockfall Rush" (`~620 m`, DISTANCE_WINDOW):**
     - `1.2 s` telegraph banner (`"ROCKFALL RUSH!"`) -> `8.0 s` active surge spawning `3` staggered telegraphed falling rocks (`~2.4 s` intervals) while suppressing regular food obstacle timers cleanly for fairness.
     - *Success:* Survive the `8.0 s` window (or complete without hitting event rocks) -> grants **`+25 coins`** via `SurvivalRewardHandler`.
  2. **Event 2 — "Storm Front" (`~1060 m`, DISTANCE_WINDOW):**
     - `1.0 s` telegraph banner (`"DUST STORM APPROACHING!"`) -> `7.0 s` active storm combining moving dust streaks/fog (`<= 0.34` opacity), wind SFX, and `1` patrolling moving hazard near mid-window.
     - *Success:* Clear the storm duration safely -> grants **`+35 coins`** via `SurvivalRewardHandler`.
- **Lifecycle & Cancellation:**
  - `SurvivalEventController` prevents overlap (rejects any second event while active), tracks `_completed_event_ids` to prevent duplicate triggers, and cancels active events safely on `restart_run()`, `finish_run()`, `_on_finish_line_crossed()`, `_on_menu_pressed()`, or switching away from Medium.

### D. Decisions Requiring Project Architect Approval (Feature E)
1. Approve **2 scheduled distance-triggered events** (`~620 m Rockfall Rush` + `~1060 m Storm Front`) vs randomized event pool?
2. Confirm **completion reward rules** (simply surviving/finishing active duration vs strict zero-damage condition during event)?
3. Confirm proposed event reward amounts (`+25` / `+35` coins via `SurvivalRewardHandler`)?

---

## 10. Medium Difficulty Balancing Proposal

| Dimension | Easy (Phase 3 — Approved) | Medium (Phase 5 — Proposed) | Hard (Existing — Preserved) |
|---|---|---|---|
| **Track Distance** | `800 m` (`1.0x` score) | `1300 m` (`1.5x` score) | `2000 m` (`2.0x` score) |
| **Base Falling Hazards** | Food (`1.6–2.8 s`, warned) | Food (`1.4–2.5 s`, warned) + Silent Unburned Asteroids (`3.0–5.0 s`) | Food (`1.2–2.2 s`) + Unburned (`3.5–5.5 s`) + Burning Meteors + Potholes |
| **Expansion Focus** | Forgiving pickups & passive coin zones (`+90` coins, `+2` gems, `+2` repairs, `2` magnets) | **Skill & reaction:** 4 Moving Obstacles, 3 Rockfall zones (`1.15 s` warn), 2 Weather/Rockslide hazards, 2 Challenge Checkpoints (`+55` bonus coins max), 2 Events (`+60` coins max) | **Portal Combat** exclusive (`multi-wave`, `COMBAT VICTORY!` rewards) |
| **Reaction Window** | Generous recovery (`+1` life / `+15` fuel) | **`>= 1.15 s`** obstacle warning; **`<= 90 px/s`** patrol speed; zero overlapping weather + event; suppressed random food during rockfall surges | High speed & arena combat |
| **Direct Bonus Economy** | `+90` expansion coins, `+2` gems | **`+115` max skill-gated coins** (only if both Challenge Checkpoints + both Events succeeded) | Preserved Portal Combat coins |

---

## 11. Reward & Persistence Integration Plan
- Every Phase 5 coin/gem reward uses `SurvivalRewardConfig` -> `SurvivalRewardHandler.request_reward(claim_token, cfg, vehicle)` -> `SurvivalController.grant_expansion_coins()` / `grant_expansion_gems()` -> single run-end banking via `SurvivalController._bank_survival_coins_to_wallet()`.
- **Strict Rules Honored:** Zero new `SaveManager` fields, zero second wallet or coin counter, zero direct `SaveManager.add_coins()` calls inside expansion scripts, and zero changes to `SurvivalController.grant_combat_coins()` / `CombatRewardManager.gd`.

---

## 12. Proposed File & Scene Structure

| Path | Classification | Responsibility & Dependencies |
|---|---|---|
| `scripts/modes/survival/expansion/SurvivalObstacleConfig.gd`, `SurvivalObstacleBase.gd`, `SurvivalHazardConfig.gd`, `SurvivalHazardBase.gd`, `SurvivalCheckpointConfig.gd`, `SurvivalEventConfig.gd`, `SurvivalEventBase.gd`, `SurvivalEventController.gd`, `SurvivalWorldDirectorBase.gd`, `SurvivalCheckpointGate.gd`, `SurvivalRewardHandler.gd`, `DifficultyExpansionProfile.gd` | **Existing and reusable** | Phase 1–4 foundations already tested and approved cleanly. *(Note: `SurvivalEventController.gd` / `SurvivalWorldDirectorBase.gd` may optionally receive the 2 Low-severity Phase 4 polish tweaks if repeatable/windowed distance triggers or dynamic behind-node freeing are desired.)* |
| `scripts/modes/survival/SurvivalController.gd` | **Existing — tiny additive wiring (`medium_world_director`)** | Register `medium_world_director` under `&"medium_world_director"` inside `_ensure_expansion_coordinator()` and pass spawn suppression signal cleanly during Rockfall Surge events if approved. |
| `scripts/modes/survival/expansion/SurvivalMediumWorldDirector.gd` | **New and proposed** | Subclass of `SurvivalWorldDirectorBase` (symmetric to `SurvivalEasyWorldDirector.gd`) owning Medium-only schedules (`Moving Obstacles`, `Falling Rock Zones`, `Dust/Rockslide Hazards`, `Challenge Checkpoints`) cleanly isolated from Easy and Hard. Depends only on Phase 4 bases, `SurvivalController`, and `SurvivalRewardHandler`. |
| `scripts/modes/survival/expansion/SurvivalMediumWeatherOverlay.gd` *(optional thin visual node)* | **New and proposed** | Lightweight `CanvasLayer` / `Node2D` dust squall + wind streak visual driven by `SurvivalHazardBase` / `SurvivalEventBase` fading cleanly (`<= 0.34` alpha) on pause/finish/restart without modifying protected HUD scenes. |
| `scenes/modes/survival/expansion/SurvivalMovingBarricade.tscn`, `SurvivalHoverHazard.tscn`, `SurvivalFallingRock.tscn` | **New and proposed (scenes reusing existing PNGs)** | Lightweight `SurvivalObstacleBase` prefabs (`Sprite2D` + `Area2D` Hitbox + optional `CPUParticles2D` dust/flash) reusing existing barricade, machinery, and landslide rock sprites. |
| `tests/test_survival_expansion_phase5.gd` | **New and proposed** | Automated verification of all 5 Medium features, difficulty isolation, challenge pass/fail, event concurrency, reward deduplication, restart/finish teardown, and Hard Portal Combat preservation. |

---

## 13. Feature Dependencies
1. `SurvivalMediumWorldDirector` -> extends `SurvivalWorldDirectorBase` (Phase 4) -> registered on `SurvivalExpansionCoordinator` (Phase 1).
2. Moving Obstacles & Falling Rocks -> instantiate `SurvivalObstacleBase` scenes driven by `SurvivalObstacleConfig`, reusing `ObstacleWarning.tscn` / `GroundShadow.tscn` and reporting impacts to `SurvivalShield` & `SurvivalController.register_obstacle_hit()`.
3. Environmental Hazards -> drive `SurvivalHazardBase` + `SurvivalMediumWeatherOverlay` from `SurvivalHazardConfig` without touching `VehicleController.gd`.
4. Challenge Checkpoints -> extend `SurvivalCheckpointGate` via `SurvivalCheckpointConfig` (`CHALLENGE`) tracking in-run damage/timer gates and paying rewards via `SurvivalRewardHandler`.
5. Special Survival Events -> use `SurvivalEventController` + `SurvivalEventConfig` (`max_concurrent_events = 1`) coordinating rockfall bursts / storm overlays and single-token rewards via `SurvivalRewardHandler`.

---

## 14. Testing Strategy

### Existing Tests to Re-Run Unchanged
- `tests/test_survival_expansion_phase1.gd`, `phase2.gd`, `phase3.gd`, `phase4.gd`
- `tests/test_survival_three_difficulties_complete.gd`, `test_survival_destination.gd`, `test_survival_mode_complete.gd`
- `tests/test_portal_combat_phase10.gd`, `test_survival_shield_gems.gd`, `test_survival_lives_and_recovery.gd`, `test_survival_nitro.gd`
- Pre-existing unmodified baselines tracked separately (Roadmap §6.4): `test_survival_collectibles.gd` (`2` known fuel fixture failures), `test_portal_combat_phase9.gd` (intermittent random coin flake), `test_fuel_consumption_and_collection.gd` (intermittent timing check).

### Proposed New Phase 5 Suite (`tests/test_survival_expansion_phase5.gd` — requires Phase 5 scenes)
1. Moving Obstacles patrol/oscillation motion, terrain contour following, `SurvivalShield` deflection, single-hit life loss, and behind-vehicle pruning.
2. Falling Rocks `1.15 s` telegraph warning, `GRAVITY_FALL` road impact disarming, impact SFX/VFX, and spawn cap (`<= 3`).
3. Environmental Hazards Dust Squall telegraph -> active (`<= 0.34` alpha) -> cooldown/fade + Rockslide Strip activation & cancellation on exit/restart, asserting **0 mutations to `VehicleController` mass/gravity/wheel properties**.
4. Challenge Checkpoints (`450 m` clean streak & `950 m` sprint) pass reward (`SurvivalRewardHandler`) vs miss (`0` reward, run continues), duplicate trigger prevention, and zero heal/fuel/teleport.
5. Special Survival Events (`Rockfall Rush`, `Storm Front`) concurrency (`<= 1`), non-repeatability, completion reward banking once at finish, and instant cancellation on `restart_run()` / `finish_run()`.
6. Strict 3-way isolation: Medium features **inactive** in Easy & Hard; Easy features **inactive** in Medium; Portal Combat **exclusive** to Hard.

---

## 15. Regression Risks
- **Unfair Overlap Risk (Falling Rocks / Rockfall Rush + Regular Food Spawns):** Mitigated by briefly suppressing random food timers during Rockfall Surge windows and enforcing `>= 280 px` spacing plus `_find_clear_world_x()`.
- **Cross-Difficulty Leak Risk (Easy or Hard affected by `medium_world_director`):** Mitigated by strict `difficulty == MEDIUM` and `profile.expansion_enabled` checks in `SurvivalMediumWorldDirector._is_director_eligible()`, verified against `test_survival_expansion_phase3.gd` and `test_portal_combat_phase10.gd`.
- **Visual Readability Risk (Weather Overlay hiding HUD or Ground Warnings):** Mitigated by rendering Dust Squall overlays on a dedicated low `CanvasLayer` below `UILayer` (`mouse_filter = MOUSE_FILTER_IGNORE`, alpha `<= 0.34`).

---

## 16. Protected-System Assessment
- **Zero Edits Allowed Without Separate Approval:**
  - Vehicles & Garage (`VehicleController.gd`, `VehicleRegistry.gd` 19 vehicles, `VehicleDriverRig.gd`, `VehicleCharacterConfig.gd`, `scenes/vehicle/*.tscn`)
  - HUD (`HUDController.gd`, `game_hud.gd`, `scenes/ui/game_hud.tscn`)
  - Persistence & Collectibles (`SaveManager.gd`, `SurvivalCollectible*`, `SurvivalShield.gd`)
  - Hard-only Portal Combat (`scripts/modes/survival/combat/`, `scenes/modes/survival/combat/`, `assets/combat/`)
  - Approved Phase 1–4 foundations (`DifficultyExpansionProfile`, `SurvivalExpansionCoordinator`, `SurvivalRewardHandler`, `SurvivalObstacleBase`, `SurvivalHazardBase`, `SurvivalCheckpointGate`, `SurvivalEventController`, `SurvivalWorldDirectorBase`)
- **Only Minimal Additive Integration Allowed:** Registering `medium_world_director` inside `SurvivalController._ensure_expansion_coordinator()` and clean spawn-pause flag coordination for Rockfall Rush events.

---

## 17. Recommended Implementation Sequence (After Phase 5 Approval)
1. Apply approved Low-severity Phase 4 polish (`_evaluate_distance_triggers()` upper window & behind-vehicle node pruning) if separately authorized.
2. Create Medium obstacle/weather scenes (`SurvivalMovingBarricade.tscn`, `SurvivalHoverHazard.tscn`, `SurvivalFallingRock.tscn`, `SurvivalMediumWeatherOverlay.gd`) reusing verified project assets.
3. Implement `SurvivalMediumWorldDirector.gd` (extending `SurvivalWorldDirectorBase`) with the approved Moving Obstacles, Falling Rocks, Environmental Hazards, Challenge Checkpoints, and Special Events.
4. Register `&"medium_world_director"` cleanly in `SurvivalController._ensure_expansion_coordinator()`.
5. Implement and execute `tests/test_survival_expansion_phase5.gd`, `--check-only` syntax sweeps, and full Phase 1–4 + Survival + Portal Combat regression suites.
6. Perform strictly read-only final audit and produce Phase 5 verification reports before Project Architect sign-off.

---

## 18. Decisions Requiring Project Architect Approval

Please confirm your decisions on the following unresolved gameplay items before Phase 5 implementation begins:

1. **Moving Obstacles:** Approve `2` archetypes (terrain-following `HORIZONTAL_PATROL` barricade + hovering `VERTICAL_OSCILLATION` hazard) across `4` scheduled windows (`~210m, 560m, 890m, 1120m`) using existing barrier/machinery sprites, `-1` life + Shield absorption, and zero `VehicleController` changes?
2. **Falling Rocks:** Approve `1.15 s` telegraphed rockfalls (`ObstacleWarning` + `GroundShadow` + `falling_rock_01/02.png` + `stone_rock_crash_heavy.wav`) in `3` scheduled zones (`~340m, 740m, 1040m`) that **disarm & fade out (`0.45 s`) upon touching the ground**?
3. **Environmental Hazards:** Approve **Dust Squall Visibility Overlay** (`<= 0.34` opacity, wind streaks & ambience) and **Unstable Rockslide Strip** (`FALLING_ZONE`), while excluding vehicle-physics wind forces?
4. **Challenge Checkpoints:** Approve `2` skill checkpoints (`450 m` Clean Streak / `950 m` Timed Sprint) where **failure forfeits only the bonus coin/gem reward** (`+25` / `+30` coins via `SurvivalRewardHandler`) without stopping the run, healing, or checkpoint respawning?
5. **Special Survival Events:** Approve `2` scheduled events (`~620 m Rockfall Rush`, `~1060 m Storm Front`) rewarding `+25` / `+35` coins upon survival completion, capped at `1` concurrent event?
6. **Asset Strategy:** Confirm **reusing existing barrier, rock, warning, dust, and wind assets** already in the repository (zero new generated PNGs needed unless custom artwork is requested)?
7. **Phase 4 Report Status Headers:** Confirm whether to leave Phase 4 reports untouched as historical verification snapshots or grant explicit permission to update their status lines from `Awaiting User Approval` to `Approved`.

---

## 19. Features Recommended for Phase 5
1. **Moving Obstacles** (`HORIZONTAL_PATROL` Construction Barricade + `VERTICAL_OSCILLATION` Hover Hazard on `4` scheduled Medium windows).
2. **Telegraphed Falling Rocks** (`1.15 s` warning ring + shadow, disarm & crumble on impact, `3` scheduled zones).
3. **Environmental Hazards** (`Dust Squall` visibility overlay `<= 0.34` alpha + `Unstable Rockslide Strip`).
4. **Challenge Checkpoints** (`450 m` Clean Streak + `950 m` Timed Sprint, bonus coins via `SurvivalRewardHandler` on pass only).
5. **Special Survival Events** (`Rockfall Rush` + `Storm Front`, max `1` concurrent via `SurvivalEventController`).

---

## 20. Features That Should Be Postponed or Excluded
- **E. Excluded / Postponed Scope:**
  - **Portal Combat in Medium:** Permanently excluded (Hard-exclusive per core project rule).
  - **Vehicle-Physics Wind Forces / Ice / Oil Friction Modifiers:** Postponed — would require protected `VehicleController.gd` physics modifications without separate authorization.
  - **Checkpoint Respawning, Teleportation, or Free Heal/Refuel:** Excluded from Medium Challenge Checkpoints to keep Medium distinctly harder than Easy.
  - **Easy Pickups (`Coin Magnet`, `Repair`, `Treasure Chest`) on Medium:** Kept isolated to Easy only unless explicitly requested in Phase 6 balancing.
  - **Second Wallet / SaveManager Schema Extensions:** Permanently excluded; use existing `SurvivalRewardHandler -> SurvivalController -> SaveManager` flow.

---

## 21. Final Phase 5 Implementation Readiness Assessment
- **Architecture Readiness:** **High** — Phase 1–4 foundations already provide `DifficultyExpansionProfile`, `SurvivalObstacleBase`, `SurvivalHazardBase`, `SurvivalCheckpointGate`, `SurvivalEventController`, `SurvivalWorldDirectorBase`, and `SurvivalRewardHandler`.
- **Implementation Status:** **Not Started (Planning Only)** — awaiting Project Architect review and answers to Section 18 before writing any Phase 5 scripts, scenes, or tests.
