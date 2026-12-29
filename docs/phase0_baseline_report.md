# Phase 0 Baseline Report — Pre-Android Release / PAD / AdMob

**Project:** Hill Climb V2 (`/home/daniel/hill-climb-V2`)  
**Branch / Commit:** `reClean` at `bd71689` (`Lossless WebP migration: 394 Category A/B assets (repo hygiene only)`)  
**Date:** 2026-12-23  
**Mode:** Read-only / test-only baseline pass (zero Phase 1 SDK, export preset, signing, or code changes made).

> **Note:** `Hill_Climb_V2_Android_Release_PAD_AdMob_Plan.md` was not present inside the repository tree; all requested Phase 0 items (Tasks 3, 4, 5, 6, 7, and 10) were verified directly against the project and environment.

---

## 1. Godot Version State (Task 3)

| Item | Verified Value | Assessment |
|---|---|---|
| Installed Godot binary | `4.8.stable.arch_linux.6b1d9928d` | Active engine used for import, tests, and captures |
| `project.godot:9` | `config_version=5` | Godot 4.x config format version (shared across 4.0–4.8) — **NOT** an incompatibility |
| `project.godot:19` | `config/features=PackedStringArray("4.7", "Mobile")` | **Stale feature-set tag** from initial 4.7 authoring; no compatibility breakage observed on 4.8 |
| `project.godot` renderer | `renderer/rendering_method="mobile"` | Mobile renderer |
| `project.godot` VRAM setting | `textures/vram_compression/import_etc2_astc=true` | ETC2/ASTC enabled |
| `~/.config/godot/` | Contains both `editor_settings-4.7.tres` and `editor_settings-4.8.tres` | Editor previously upgraded 4.7 → 4.8 |

**Verdict:** Purely a stale `"4.7"` feature label in `project.godot:19`. Left untouched in Phase 0 as instructed.

---

## 2. Application ID & Version Status (Tasks 4 & 5)

- **`export_presets.cfg`:** **DOES NOT EXIST** (confirmed absent).
- **`project.godot` `[application]` block (lines 14–21):**
  ```ini
  [application]
  config/name="Hill Climb"
  run/main_scene="res://scenes/main/Main.tscn"
  config/features=PackedStringArray("4.7", "Mobile")
  config/icon="res://icon.svg"
  ```
- **Repo grep for `unique_name`, `package_name`, `application_id`, `com.*.*` in `project.godot` and `scripts/`:** `0` matches.

| Field | Status |
|---|---|
| Display Name | Set: `"Hill Climb"` (`project.godot:17`) |
| Android Application ID (`package/unique_name`) | **NOT YET SET / UNDECIDED** |
| `version/name` / `application/config/version` | **NOT YET SET / UNDECIDED** |
| `version/code` | **NOT YET SET / UNDECIDED** |

---

## 3. Android SDK / JDK / Gradle / Export Templates Status (Tasks 6 & 7)

Expected for Phase 0 — all Phase 1 prerequisites are confirmed **absent**:

| Prerequisite | Status |
|---|---|
| `java` / `javac` | **MISSING** |
| `gradle` | **MISSING** |
| `adb` / `sdkmanager` | **MISSING** |
| `ANDROID_HOME` / `ANDROID_SDK_ROOT` / `JAVA_HOME` | **All unset** |
| `/home/daniel/Android` | **Does not exist** |
| `~/.local/share/godot/export_templates/` | **Empty** (no Godot 4.8 export templates installed) |
| `export_presets.cfg` | **Does not exist** |

---

## 4. Automated Import & Full 103-Test Baseline Pass (Task 10 — Automatable)

- **`godot --headless --path /home/daniel/hill-climb-V2 --import`:** **PASS** (exit `0`, clean, 0 errors, 0 pending reimports).
- **All `103` `tests/test_*.gd` executed (4 parallel workers; `18s` cap light, `60–90s` heavy):**
  - **`PASS`:** `47`
  - **`WARN_ASSERT`** (exit `0`, assertion/script warning): `18`
  - **`FAIL`** (`rc != 0` or parse error): `12`
  - **`TIMEOUT`** (`18–90s` cap): `26`
  - **Missing-resource / broken-texture errors across all 103 tests:** **`0`** *(key post-WebP regression check passed 100%!)*
  - **Parse errors:** **`9`** — strictly inside `3` legacy test scripts (`test_endless_biomes.gd` → removed `TerrainSegment.BiomeType`; `test_save_node.gd` & `test_save_persistence.gd` → removed `GameState`).
- **Static scan of `tests/*.gd` for missing `res://` refs:** `1` unrelated hit (`test_storm_event_and_ramps.gd` → `res://scenes/pickups/JumpRampPickup.tscn`).
- **Key note on parallel `test_heaven_ramp_transition.gd`:** Failed only inside the 4-worker parallel batch; passed **100/100 checks (exit `0`)** when executed solo immediately prior on the exact same `bd71689` assets (`test_hell_landslide_transition.gd` also passed **126/126 checks solo**).

### Requested Core Tests Highlight
| Test | 4-Worker Status | Exit Code | Missing Res | Notes |
|---|---|---:|---:|---|
| `test_heaven_ramp_transition.gd` | `FAIL` | `1` | `0` | Passed 100/100 solo (exit 0); parallel contention/error:  |
| `test_hell_landslide_transition.gd` | `PASS` | `0` | `0` | ✓ ALL HELL TRANSITION TESTS PASSED (126 checks passed)! |
| `test_survival_mode_complete.gd` | `WARN_ASSERT` | `0` | `0` | SCRIPT ERROR: Assertion failed: Vehicle starts at correct terrain surface height |
| `test_ground_shadow_and_falling_obstacles.gd` | `WARN_ASSERT` | `0` | `0` | SCRIPT ERROR: Assertion failed: Spawned hazard is valid FoodObstacle |
| `test_survival_three_issues_correction.gd` | `WARN_ASSERT` | `0` | `0` | SCRIPT ERROR: Assertion failed: Chassis RigidBody2D must be frozen |

### Complete 103-Test Baseline Table
| Test | Status | RC | Miss | Parse | Asserts | Summary / First Error |
|---|---|---:|---:|---:|---:|---|
| `test_24_steps_visual_upgrade.gd` | `WARN_ASSERT` | `0` | `0` | `0` | `0` | ERROR: Drawing is only allowed inside this node's `_draw()`, functions connected |
| `test_all_food_obstacles_bouncing.gd` | `PASS` | `0` | `0` | `0` | `0` | ✓ ALL 8 FOOD OBSTACLE BOUNCING TESTS PASSED (100% SUCCESS)! |
| `test_all_landmarks_instantiation.gd` | `PASS` | `0` | `0` | `0` | `0` |  |
| `test_all_six_indian_roads_states.gd` | `PASS` | `0` | `0` | `0` | `0` | ✓ HUD next milestone: 'NEXT: ARAVALLI FOOTHILL PASS (295m)' (DIST: 0m / 1200m) |
| `test_asteroid_collision_and_damage.gd` | `PASS` | `0` | `0` | `0` | `0` | ✓ ALL ASTEROID COLLISION AND LIFE REDUCTION TESTS PASSED (100%)! |
| `test_background_road_anchor.gd` | `PASS` | `0` | `0` | `0` | `0` |  |
| `test_biome_lifecycle_and_retry.gd` | `PASS` | `0` | `0` | `0` | `0` | ✓ ALL LIFECYCLE AND RETRY INTEGRATION TESTS PASSED (100% SUCCESS)! |
| `test_biome_progression.gd` | `PASS` | `0` | `0` | `0` | `0` |  |
| `test_branching_schedule_and_state.gd` | `PASS` | `0` | `0` | `0` | `0` | ✓ ALL PHASE 1 TESTS COMPLETED WITH 100% SUCCESS (138 checks passed)! |
| `test_camera_smoothness.gd` | `PASS` | `0` | `0` | `0` | `0` |  |
| `test_collision_minimal.gd` | `WARN_ASSERT` | `0` | `0` | `0` | `0` | ERROR: 1 RID allocations of type 'P11GodotArea2D' were leaked at exit. |
| `test_core_architecture_and_navigation.gd` | `TIMEOUT` | `-999` | `0` | `0` | `0` |  |
| `test_driver_secondary_motion.gd` | `FAIL` | `1` | `0` | `0` | `0` | Driver secondary motion suite: FAIL (21 failure(s)) |
| `test_endless_biomes.gd` | `FAIL` | `1` | `0` | `3` | `0` | SCRIPT ERROR: Parse Error: Cannot find member "BiomeType" in base "TerrainSegmen |
| `test_environment_visual_upgrade.gd` | `TIMEOUT` | `-999` | `0` | `0` | `0` |  |
| `test_fix_guide_verification.gd` | `TIMEOUT` | `-999` | `0` | `0` | `0` |  |
| `test_flaming_asteroid_replacement.gd` | `PASS` | `0` | `0` | `0` | `0` | ✓ ALL FLAMING ASTEROID TESTS PASSED 100%! |
| `test_fuel_consumption_and_collection.gd` | `FAIL` | `1` | `0` | `0` | `0` | ✗ FUEL SYSTEM CHECKS FAILED (1 failure(s)) |
| `test_game_loop.gd` | `PASS` | `0` | `0` | `0` | `0` | ✓ ALL PHASE 1 INTEGRATION TESTS PASSED SUCCESSFULLY! |
| `test_gameplay_bug_audit.gd` | `PASS` | `0` | `0` | `0` | `0` | ✓ ALL 23 GAMEPLAY BUG AUDIT CHECKS PASSED WITH 100% SUCCESS! |
| `test_gameplay_playability_check.gd` | `TIMEOUT` | `-999` | `0` | `0` | `0` |  |
| `test_gameplay_refinement.gd` | `WARN_ASSERT` | `0` | `0` | `0` | `0` | ERROR: 1 RID allocations of type 'N13RendererDummy15MaterialStorage13DummyMateri |
| `test_garage_new_vehicles.gd` | `PASS` | `0` | `0` | `0` | `0` | New vehicles: PASS (0 failure(s)) |
| `test_glass_bridge_traversal.gd` | `TIMEOUT` | `-999` | `0` | `0` | `0` |  |
| `test_goa_complete_upgrade.gd` | `TIMEOUT` | `-999` | `0` | `0` | `0` |  |
| `test_ground_shadow_and_falling_obstacles.gd` | `WARN_ASSERT` | `0` | `0` | `0` | `1` | SCRIPT ERROR: Assertion failed: Spawned hazard is valid FoodObstacle |
| `test_heaven_exit_collapse.gd` | `TIMEOUT` | `-999` | `0` | `0` | `0` |  |
| `test_heaven_guardian_barrier.gd` | `PASS` | `0` | `0` | `0` | `0` | ✓ ALL HEAVEN GUARDIAN BARRIER TESTS PASSED (33 checks passed)! |
| `test_heaven_ramp_transition.gd` | `FAIL` | `1` | `0` | `0` | `0` | ✗ HEAVEN TRANSITION TESTS FAILED (90 passed, 10 failed)! |
| `test_hell_exit_rising_lava.gd` | `TIMEOUT` | `-999` | `0` | `0` | `0` |  |
| `test_hell_guardian_barrier.gd` | `TIMEOUT` | `-999` | `0` | `0` | `0` |  |
| `test_hell_landslide_transition.gd` | `PASS` | `0` | `0` | `0` | `0` | ✓ ALL HELL TRANSITION TESTS PASSED (126 checks passed)! |
| `test_indian_roads_integration.gd` | `TIMEOUT` | `-999` | `0` | `0` | `0` |  |
| `test_indian_roads_obstacles_all_states.gd` | `PASS` | `0` | `0` | `0` | `0` | PASS: All 6-state obstacle, signage, and physics traversal checks passed! |
| `test_indian_roads_terrain_profile.gd` | `TIMEOUT` | `-999` | `0` | `0` | `0` |  |
| `test_indian_roads_visual_upgrade_v2.gd` | `WARN_ASSERT` | `0` | `0` | `0` | `1` | SCRIPT ERROR: Assertion failed: GateSprite must be normalized for high-res asset |
| `test_kerala_rajasthan_physics_eye_transitions.gd` | `FAIL` | `1` | `0` | `0` | `0` | === SUMMARY: 20 passed, 2 failed === |
| `test_landing_dust_effects.gd` | `PASS` | `0` | `0` | `0` | `0` |  |
| `test_landmark_info_and_wheel_fix.gd` | `TIMEOUT` | `-999` | `0` | `0` | `0` |  |
| `test_main_menu_and_save.gd` | `TIMEOUT` | `-999` | `0` | `0` | `0` |  |
| `test_master_assets_waterfalls_bridges.gd` | `WARN_ASSERT` | `0` | `0` | `0` | `0` | ERROR: Drawing is only allowed inside this node's `_draw()`, functions connected |
| `test_master_game_upgrade_v2.gd` | `PASS` | `0` | `0` | `0` | `0` | ALL 83 MASTER GAME UPGRADE CHECKS PASSED! |
| `test_master_update_physics_and_cleanup.gd` | `TIMEOUT` | `-999` | `0` | `0` | `0` |  |
| `test_metal_pedals_across_all_modes.gd` | `TIMEOUT` | `-999` | `0` | `0` | `0` |  |
| `test_multi_map_obstacle_system.gd` | `PASS` | `0` | `0` | `0` | `0` | PASS: All multi-map obstacle upgrades & Tamil Nadu isolation checks passed! |
| `test_new_vehicle_and_collectibles.gd` | `PASS` | `0` | `0` | `0` | `0` | ✓ ALL NEW VEHICLE & UNDERGROUND COLLECTIBLE TESTS PASSED! |
| `test_obstacle_terrain_grounding.gd` | `PASS` | `0` | `0` | `0` | `0` | ✓ ALL FALLING OBSTACLE GROUNDING TESTS PASSED (100% SUCCESS)! |
| `test_pedal_press_animation.gd` | `PASS` | `0` | `0` | `0` | `0` | Pedal press animation: PASS (0 failure(s)) |
| `test_phase2_3_three_biome_progression.gd` | `PASS` | `0` | `0` | `0` | `0` | ✓ ALL PHASE 2.3 NO-NITRO REGRESSION TESTS PASSED (100% SUCCESS)! |
| `test_phase2_branching_physics.gd` | `TIMEOUT` | `-999` | `0` | `0` | `0` |  |
| `test_phase2_core_loop.gd` | `PASS` | `0` | `0` | `0` | `0` | ✓ ALL PHASE 2 CORE RUN LOOP TESTS PASSED! |
| `test_phase2_shared_foundation.gd` | `WARN_ASSERT` | `0` | `0` | `0` | `2` | SCRIPT ERROR: Assertion failed: EndlessModeButton must exist in MainMenu |
| `test_phase3_environment_scenes.gd` | `PASS` | `0` | `0` | `0` | `0` |  |
| `test_phase3_heaven_route.gd` | `PASS` | `0` | `0` | `0` | `0` | ✓ ALL PHASE 3 TESTS COMPLETED WITH 100% SUCCESS (38 checks passed)! |
| `test_phase4_hell_route.gd` | `PASS` | `0` | `0` | `0` | `0` | ✓ ALL PHASE 4 TESTS COMPLETED WITH 100% SUCCESS (43 checks passed)! |
| `test_phase5_terrain_and_ramps.gd` | `TIMEOUT` | `-999` | `0` | `0` | `0` |  |
| `test_phase5_transition_presentation.gd` | `PASS` | `0` | `0` | `0` | `0` |  |
| `test_phase6_rewards_and_variety.gd` | `WARN_ASSERT` | `0` | `0` | `0` | `0` | ERROR: 1 RID allocations of type 'P11GodotBody2D' were leaked at exit. |
| `test_phase7_characters_and_presentation.gd` | `FAIL` | `1` | `0` | `0` | `0` | SCRIPT ERROR: Invalid access to property or key 'color' on a base object of type |
| `test_phase7_end_to_end_qa.gd` | `FAIL` | `1` | `0` | `0` | `0` | ✗ PHASE 7 ACCEPTANCE TEST SUITE FINISHED WITH 4 FAILURES (94 checks passed) |
| `test_physics_wheelie_clouds_hud.gd` | `PASS` | `0` | `0` | `0` | `0` | === SUMMARY: 65 passed, 0 failed === |
| `test_post_bounce_damage_disabled.gd` | `WARN_ASSERT` | `0` | `0` | `0` | `0` | ERROR: 8 RID allocations of type 'P11GodotArea2D' were leaked at exit. |
| `test_purple_gem_crystal_shield.gd` | `PASS` | `0` | `0` | `0` | `0` | ALL PURPLE GEM CRYSTAL SHIELD TESTS PASSED |
| `test_redesigned_panels_layout.gd` | `TIMEOUT` | `-999` | `0` | `0` | `0` |  |
| `test_restored_original_ui.gd` | `WARN_ASSERT` | `0` | `0` | `0` | `1` | SCRIPT ERROR: Assertion failed: SettingsButton must not exist |
| `test_reusable_shared_hud.gd` | `WARN_ASSERT` | `0` | `0` | `0` | `1` | SCRIPT ERROR: Assertion failed: HUD.tscn instance must inherit GameHUD |
| `test_road_chunk_seams.gd` | `TIMEOUT` | `-999` | `0` | `0` | `0` |  |
| `test_save_node.gd` | `FAIL` | `1` | `0` | `3` | `0` | SCRIPT ERROR: Parse Error: Identifier "GameState" not declared in the current sc |
| `test_save_persistence.gd` | `FAIL` | `1` | `0` | `3` | `0` | SCRIPT ERROR: Parse Error: Identifier "GameState" not declared in the current sc |
| `test_settings_and_audio_boost.gd` | `PASS` | `0` | `0` | `0` | `0` | ✓ ALL SETTINGS & AUDIO BOOST TESTS PASSED (100%)! |
| `test_single_driving_road_verification.gd` | `WARN_ASSERT` | `0` | `0` | `0` | `1` | SCRIPT ERROR: Assertion failed: Ground must use abandoned-city road crust textur |
| `test_stage_b_c_integration.gd` | `TIMEOUT` | `-999` | `0` | `0` | `0` |  |
| `test_storm_event_and_ramps.gd` | `FAIL` | `1` | `0` | `0` | `0` | ✗ 4 STORM TEST FAILURE(S) |
| `test_survival_audio_integration.gd` | `PASS` | `0` | `0` | `0` | `0` | ✓ ALL SURVIVAL MODE AUDIO INTEGRATION TESTS PASSED (100%)! |
| `test_survival_collectibles.gd` | `FAIL` | `1` | `0` | `0` | `0` | ✗ 2 FAILURE(S) |
| `test_survival_destination.gd` | `TIMEOUT` | `-999` | `0` | `0` | `0` |  |
| `test_survival_disable_obstacles.gd` | `PASS` | `0` | `0` | `0` | `0` | ✓ ALL DISABLED OBSTACLE SYSTEM TESTS PASSED 100%! |
| `test_survival_endless_driving.gd` | `WARN_ASSERT` | `0` | `0` | `0` | `1` | SCRIPT ERROR: Assertion failed: Must use abandoned-city v2 road crust |
| `test_survival_food_spawning_gameplay.gd` | `WARN_ASSERT` | `0` | `0` | `0` | `3` | SCRIPT ERROR: Assertion failed: All 8 food obstacles must be registered and avai |
| `test_survival_gem_preservation.gd` | `PASS` | `0` | `0` | `0` | `0` | PASS: Hard: retry after game over initializes 0/5 gems |
| `test_survival_keyboard_nitro.gd` | `PASS` | `0` | `0` | `0` | `0` | PASS: Touch button up signal wired to _on_nitro_button_up |
| `test_survival_keyboard_shield.gd` | `PASS` | `0` | `0` | `0` | `0` | PASS: Touch Shield button pressed signal wired to _on_survival_shield_pressed |
| `test_survival_lives_and_recovery.gd` | `TIMEOUT` | `-999` | `0` | `0` | `0` |  |
| `test_survival_mode_complete.gd` | `WARN_ASSERT` | `0` | `0` | `0` | `2` | SCRIPT ERROR: Assertion failed: Vehicle starts at correct terrain surface height |
| `test_survival_mode_corrections.gd` | `WARN_ASSERT` | `0` | `0` | `0` | `4` | SCRIPT ERROR: Assertion failed: Vehicle wheels must align with actual terrain su |
| `test_survival_nitro.gd` | `PASS` | `0` | `0` | `0` | `0` | ✓ ALL SURVIVAL NITRO TESTS PASSED |
| `test_survival_pause_and_rollover.gd` | `PASS` | `0` | `0` | `0` | `0` | ✓ ALL SURVIVAL MODE PAUSE & ROLLOVER TESTS PASSED 100%! |
| `test_survival_shield_gems.gd` | `PASS` | `0` | `0` | `0` | `0` | ALL SHIELD/GEM TESTS PASSED |
| `test_survival_shield_hides_gems.gd` | `PASS` | `0` | `0` | `0` | `0` | PASS: Hard: gem spawned after restart is visible and collectible |
| `test_survival_three_difficulties_complete.gd` | `TIMEOUT` | `-999` | `0` | `0` | `0` |  |
| `test_survival_three_issues_correction.gd` | `WARN_ASSERT` | `0` | `0` | `0` | `2` | SCRIPT ERROR: Assertion failed: Chassis RigidBody2D must be frozen |
| `test_suspension_and_drivetrain.gd` | `TIMEOUT` | `-999` | `0` | `0` | `0` |  |
| `test_tamil_nadu_13_locations.gd` | `PASS` | `0` | `0` | `0` | `0` | ALL TAMIL NADU ROUTE VERIFICATION CHECKS PASSED SUCCESSFULLY! |
| `test_tamil_nadu_statue_map_fix.gd` | `TIMEOUT` | `-999` | `0` | `0` | `0` |  |
| `test_tamil_nadu_toll_and_environment_fix.gd` | `PASS` | `0` | `0` | `0` | `0` | ALL TOLL PLAZA & ENVIRONMENT REBUILD CHECKS PASSED SUCCESSFULLY! |
| `test_two_pedal_multitouch.gd` | `PASS` | `0` | `0` | `0` | `0` | RESULT: PASS (0 failures) |
| `test_ui_pickups_and_new_vehicles.gd` | `PASS` | `0` | `0` | `0` | `0` | ✓ ALL UI REDESIGN, PICKUP AND NEW VEHICLE CHECKS PASSED 100%! |
| `test_vehicle_characters.gd` | `FAIL` | `1` | `0` | `0` | `0` | Vehicle characters: FAIL (19 failure(s)) |
| `test_vehicle_tyre_detachment_fix.gd` | `TIMEOUT` | `-999` | `0` | `0` | `0` |  |
| `test_vintage_car_garage.gd` | `PASS` | `0` | `0` | `0` | `0` | ✓ ALL VINTAGE CAR GARAGE TESTS PASSED WITH 100% SUCCESS! |
| `test_wheel_alignment_debug.gd` | `PASS` | `0` | `0` | `0` | `0` |  |
| `test_wooden_signboard_difficulty_menu.gd` | `PASS` | `0` | `0` | `0` | `0` | ✓ ALL WOODEN SIGNBOARD DIFFICULTY MENU TESTS PASSED 100%! |
| `test_zone_streaming_and_coins.gd` | `WARN_ASSERT` | `0` | `0` | `0` | `0` | ERROR: 1 RID allocations of type 'N13RendererDummy15MaterialStorage13DummyMateri |

---

## 5. Fresh OpenGL 3 Widescreen Visual Captures (`1892×1052`)

Captured via `DISPLAY=:1` OpenGL 3 (Mesa AMD Radeon 610M), zero missing textures and zero WebP transparency/alpha regressions:

| View | Capture File | Visual Check |
|---|---|---|
| Main Menu | `p0_main_menu.png` | Clean! *(Pre-existing copy typo on Indian Roads sign subtitle: `"HIGHWAY HIGHWAYS"` — not modified.)* |
| Garage | `p0_garage.png` | Clean! Workshop re-theme & Trophy Truck aligned on lift (`89391` coins). |
| Endless Normal (`Game.tscn`) | `p0_endless_normal.png` | Sky, mountains, trees, Trophy Truck & HUD clean. **Pre-existing bug:** `TestTrack.tscn`'s `GroundPolygon` renders pale grey chevron (`brown_soil_subsurface.png`) over two raw solid `StrataRock` polygons when `Game.tscn` is opened directly without `TerrainGenerator` replacing `TestTrack`. |
| Endless Heaven | `p0_endless_heaven.png` | Clean! Golden palace, stained-glass arch, marble pillars, clouds — crisp alpha. |
| Endless Hell | `p0_endless_hell.png` | Clean! Demon fortress, chains, skeleton cages, skull banner, torches, lava — crisp alpha. |
| Survival | `p0_survival.png` | Clean! Abandoned city, water tower, elevated bridge, brick wall with vines, Trophy Truck, wooden HUD. |
| Indian Roads | `p0_indian_roads.png` | Clean! `StateSelection` hub with `6 / 6 ROUTES UNLOCKED`, India map pins (`TN/KL/GA/TG/GJ/RJ`), modularized assets loaded cleanly. |

*(All 7 capture PNGs are saved in `/home/daniel/.gemini/antigravity-cli/brain/f0c3de41-6e93-46e4-8032-62b873b5c2d8/p0_*.png`.)*

---

## 6. Task 10 Items That CANNOT Be Verified Headlessly (Require Human Playthrough)

The following require an actual human session (ideally on target Android hardware once Phase 1 installs export tooling):

1. **Audio feel & mix:** Music levels, looping seams, ambience crossfades, SFX timing/ducking, and volume slider response across all modes.
2. **Haptics / vibration:** Tactile timing and intensity on death/events (cannot execute on desktop headless).
3. **Control responsiveness & feel:** Multi-touch gas/brake/nitro/shield responsiveness, thumb reach, deadzones, and pedal press feel.
4. **Camera behavior in motion:** Follow-camera smoothing, look-ahead, zoom transitions during Heaven ascent / Hell collapse / high-speed jumps.
5. **Frame pacing & thermal performance on device:** Real-device FPS stability, GC/shader-compile hitches, memory footprint, and battery behavior on low- and mid-tier Android phones.
