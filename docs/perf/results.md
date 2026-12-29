# Mobile Performance Optimization Results

- **Base commit (`origin/main`):** `d0e18c66` (fast-forward pulled before Task 0)
- **Branch:** `perf/mobile-optimization` (**local only — not pushed**, pending user confirmation)
- **Engine:** Godot `4.8.stable.arch_linux.6b1d9928d`
- **Phone tested:** **not tested** (no Android device connected — all measurements below are Linux headless CPU/RAM/node checks; real FPS, GPU VRAM, draw calls, shader stutter, and thermal pacing must be measured on the weakest Android 8+ target phone).

---

## Summary Before vs. After (Headless Static RAM / VRAM Import / Audio)

| Metric | Before (`d0e18c66`) | After (`69741f3a`) | Delta |
|---|---:|---:|---:|
| `MainMenu` static RAM | 209.4 MB | **192.4 MB** | **−17.0 MB (−8%)** |
| `Endless_0m` static RAM | 296.3 MB | **192.3 MB** | **−104.0 MB (−35%)** |
| `Survival` static RAM | 374.1 MB | **240.7 MB** | **−133.4 MB (−36%)** |
| `IndianRoads` static RAM | 418.7 MB | **262.3 MB** | **−156.4 MB (−37%)** |
| `assets/` VRAM-compressed `.import` (`compress/mode=2`) | **0 / 1,737** | **1,497 / 1,737** | **+1,497 (86.2%)** |
| Active terrain segments (500 m → 3000 m) | ~40–45 (`40000 px`) | **9–10 (`6000 px`)** | **~75% fewer active** |
| Unreferenced duplicate audio originals | 13 files (`36.12 MiB`) | **0 files** | **−36.12 MiB** |
| `Main.gd` enter/exit mode RAM leak (5 cycles) | all 6 scenes pinned | **255.6 → 255.6 MB** | **+0.0 MB** |

---

## Per-Task Commit Log (Spec Order: `0 → 1 → 2 → 3 → 5 → 6 → 7 → 4 → 8 → 9 → 10 → 11 → 12 → 13`)

| Task | Commit | Summary & Key Files | Verification / Notes |
|---|---|---|---|
| 0 | `4468273b` | `scripts/core/PerfOverlay.gd`, `project.godot`, `docs/perf/baseline.md` — 1 Hz debug HUD & logger (FPS, worst frame ms, proc/phys ms, draws, VRAM, RAM, nodes, phys2d, seg active/pool). | Verified headless; phone entries marked not tested. |
| 1 | `2561d9fa` | `scripts/core/QualityManager.gd`, `SaveManager.gd`, `SettingsMenuController.gd`, `SettingsMenu.tscn`, `project.godot` — Auto/Low/High quality tiers (LOW=30 FPS / 0.4× particles, HIGH=60 FPS / 1.0×), persisted via `SaveManager`, Auto drops to LOW on ≤4.3 GB RAM or >20 ms avg for 10 s gameplay. | `TASK1_OK` (FPS caps, multiplier, persistence, Settings `OptionButton`). `content_scale_mode=VIEWPORT` skipped until phone HUD sharpness check. |
| 2 | `5a63a202` | `scripts/terrain/TerrainGenerator.gd` — `despawn_behind_distance` `40000` → `6000`; pooled segments disable collision/process/FX; forward-only `RearBoundaryWall` tracks `active_segments[0]`; `portal_despawn_behind_distance` kept at `60000`. | `TASK2_OK` (`active_segments` flat `[9, 10, 9, 9, 10, 10]` across 500–3000 m); `test_heaven_guardian_barrier.gd` **33/33 PASS**. |
| 3 | `aef1764b` | `scripts/terrain/TerrainSegment.gd`, `TerrainGenerator.gd` — converted 5 runtime `load()` calls to `const preload()`, pooled decoration `Sprite2D` nodes, capped `_update_generation` to 1 seg/frame (with `<1200 px` emergency sync fallback). | `TASK3_OK` (`pool_reused=5/5`, `per_frame_built=1`). |
| 5 | `153ac2b3` | 1,498 `.import` files + `RoadsideLandmark.gd`, `WoodenGameOverSkin.gd`, `destroyed_city_environment.tscn` — enabled `compress/mode=2` on 1,497 world/mode/vehicle/env/terrain/garage/survival/obstacle textures (kept 239 UI/FX/small uncompressed); capped `button_settings_sky_cyan.png` to `512` and `survival_city_sky_gradient.webp` to `1920` (scale `2.0, 1.56`); added `is_compressed()` guards. | Reimport exit 0 (18 s, 0 errors); headless RAM dropped 35–37%. Real GPU VRAM & visual quality on Android: **not tested**. |
| 6 | `f76e965a` | `scripts/core/Main.gd` — startup loads only `MainMenu` (removed 90.2 MiB `CarDestructionLoadingScreen` atlas); modes load via `ResourceLoader.load_threaded_request` behind a lightweight `CanvasLayer` progress bar; mode refs cleared on return to menu. | `TASK6_OK` (startup 192.5 MB; cycle 1 vs 5: 255.6 → 255.6 MB, +0.0 MB). Note: `BiomeEnvironmentHost`/`TerrainSegment` `preload` constants remain cached once Endless is loaded. |
| 7 | `98f70364` | `project.godot` — added `renderer/rendering_method.mobile="gl_compatibility"`. All 20 `.gdshader` files audited (`heat_distortion_shimmer.gdshader` uses `hint_screen_texture, filter_linear_mipmap`; supported in GLES3 but verify on phone). | Zero shader/script errors on `--rendering-method gl_compatibility`. Two-phone FPS & visual comparison: **not tested**. |
| 4 | `0c4da505` | `scripts/terrain/TerrainGenerator.gd` — kept `BUILD_SOLIDS` (per 20-run safety gate since real-device runs aren't available here) and reduced `samples_count` (`FLAT`: 8–12, `GENTLE_HILLS`/`ROLLING_WAVES`: 14–48). Noted `VehicleController.gd` already enables `CCD_MODE_CAST_RAY` on chassis and wheels. | `TASK4_OK` (`samples=[8, 14, 15]`). `BUILD_SEGMENTS` deferred until 20-run tunneling check. |
| 8 | `58ea1808` | `project.godot`, `FollowCamera.gd`, `VehicleController.gd`, `TerrainGenerator.gd` — enabled `physics/common/physics_interpolation=true` globally and added `reset_physics_interpolation()` on camera snap, vehicle reset, and pooled segment attach. (`Coin.gd`/`FuelPickup.gd` already opt out.) | Clean load across all 4 modes. Loading-screen shader warm-up pass: **not added** (needs on-device pipeline stutter data). |
| 9 | `14469073` | `BiomeEnvironmentHost.gd`, `LeafFallController.gd`, `HeavenFeatherController.gd`, `HellEmberController.gd` — hid 4 full-screen transition overlays (`visible = false` when `color.a <= 0.002`) and scaled leaf/feather/ember spawn rates by `QualityManager.get_particle_multiplier()` (0.4× on LOW). | Clean load across all 4 modes. |
| 10 | `0744b250` | `TamilNaduLandmarkEnv.gd`, `KeralaLandmarkEnv.gd`, `GoaLandmarkEnv.gd` — throttled landmark `queue_redraw()` from 60 Hz to 15 Hz (10 Hz on LOW tier) and skipped redraw when hidden. | Clean commit; Indian Roads load OK. |
| 11 | `6425e4f7` | `scripts/ui/survival/SurvivalVictoryConfetti.gd` — on `QualityManager.is_low()`, uses a 36-particle `CPUParticles2D` burst and skips loading the Ogg Theora video. | Clean commit. |
| 12 | `aa4b4318` | `game_hud.gd`, `HUDController.gd`, `BiomeEnvironmentHost.gd`, `IndianRoadsControllerV2.gd` — cached `RearWheel`, cached `CloudsSprite`/`MidgroundSprite`, bound terrain signals only when `terrain_generator` changes, and updated phone scenery scale only on viewport/zoom change. | Clean load across all 4 modes. |
| 13 | `69741f3a` | Removed 13 unreferenced duplicate audio originals + `.import` sidecars next to `converted/` (**−36.12 MiB**; verified 0 path, 0 `uid://`, and 0 bare-filename references). Updated gitignored `export_presets.cfg` locally to add `architectures/armeabi-v7a=true`, `architectures/arm64-v8a=true`, and `exclude_filter="tests/*, tools/*, docs/*, videos/*"`. | New signed AAB size & cold-start time: **not tested** (previous `wildroute-release.jks` deleted; user now uses `/home/daniel/keys/hill-climb-upload.jks`). |

---

## Regression Test Comparison

- **Baseline (`d0e18c66`, 108 tests, 4 workers, 20 s timeout):** 56 pass / 27 fail (pre-existing) / 25 timeout.
- **After optimizations (56 baseline-passing + `test_heaven_guardian_barrier.gd`, 4 workers, 30 s timeout):** 42 pass / 5 fail / 9 timeout.
- **Root causes of the 14 differences:**
  1. **Intentional Task 6 contract change (3 fails + 2 timeouts):** `test_mobile_layout.gd`, `test_survival_gem_preservation.gd`, and `test_survival_shield_hides_gems.gd` call `Main.load_*()` and expect synchronous `current_scene_node` within 5–10 frames; `test_loading_screen.gd` and `test_mobile_memory_and_saving.gd` assert the old startup `CarDestructionLoadingScreen` / all-6-scenes-pinned behavior.
  2. **`QualityManager` 60 FPS cap (7 timeouts):** Headless tests previously ran uncapped (600–2,000 FPS); with `Engine.max_fps = 60`, multi-thousand-frame tests (`test_game_loop.gd`, `test_survival_nitro.gd`, `test_pedal_press_animation.gd`, etc.) run in real time at 60 FPS and exceed the 30 s runner timeout (standalone logs show clean `FPS 60 | worst 17.0 ms` with no crash).
  3. **2 tests requiring follow-up:** `test_multi_map_obstacle_system.gd` (`rajasthan reduces _hazard_grip_mult on surface hazard (1.00)`) and `test_zone_streaming_and_coins.gd` (`4 checks failed`, zone badge timing at `tamil_nadu`). **Neither test was edited** (per Rule 2).
- **`test_heaven_guardian_barrier.gd` (standalone):** **33/33 PASS**.

---

## Remaining On-Device Acceptance Checks (All `not tested`)
- [ ] Release build on weakest Android 8+ phone (32-bit & 64-bit): 20 min play, ~30 FPS, ≥99% frames ≤33.3 ms
- [ ] High-end phone: ~60 FPS, ≥99% frames ≤16.7 ms
- [ ] GPU VRAM measurement, visual check for VRAM compression banding/seams, and `gl_compatibility` vs `mobile` renderer comparison (incl. `heat_distortion_shimmer.gdshader`, lava melt, fog)
- [ ] Re-export signed release `.aab` with `/home/daniel/keys/hill-climb-upload.jks` to measure new AAB size and cold-start time
- [ ] Decide whether to push `perf/mobile-optimization` to GitHub
