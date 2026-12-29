# Performance Optimization Report (`preformance-report.md`)

- **Repository:** `/home/daniel/hill-climb-V2`
- **Base commit (`origin/main`):** `d0e18c66` (fast-forward pulled cleanly before optimization work)
- **Branch:** `perf/mobile-optimization` (pushed to `origin/perf/mobile-optimization` at `acb5b8fb`; **not** merged to `main`)
- **Engine:** Godot `4.8.stable.arch_linux.6b1d9928d`
- **Date:** 2026-12-29

> **Note:** No physical Android phone was connected during this session. All runtime numbers below come from Linux **headless** measurements (CPU/RAM/nodes/tests). Real phone FPS, GPU VRAM, draw calls, shader stutter, visual compression quality, and thermal behavior must be tested on device using the debug APK built below.

---

## 1. Before vs. After Summary

| Metric | Before (`d0e18c66`) | After (`acb5b8fb`) | Change |
|---|---:|---:|---:|
| `MainMenu` static RAM (headless) | 209.4 MB | **192.4 MB** | **−17.0 MB (−8%)** |
| `Endless_0m` static RAM (headless) | 296.3 MB | **192.3 MB** | **−104.0 MB (−35%)** |
| `Survival` static RAM (headless) | 374.1 MB | **240.7 MB** | **−133.4 MB (−36%)** |
| `IndianRoads` static RAM (headless) | 418.7 MB | **262.3 MB** | **−156.4 MB (−37%)** |
| `assets/` textures with VRAM compression (`compress/mode=2`) | **0 / 1,737** (420 lossless, 1,317 lossy) | **1,497 / 1,737** (210 lossless, 30 lossy kept for UI/FX) | **+1,497 textures (86.2%)** |
| Oversized textures capped (`process/size_limit`) | `button_settings_sky_cyan.png` (2000×2000), `survival_city_sky_gradient.webp` (3840×1200) | Capped to **512** and **1920** (with scale adjusted `2.0, 1.56`) | **15× / 4× smaller raw pixels** |
| `TerrainGenerator.despawn_behind_distance` | `40000.0` px (~400 m) | **`6000.0` px (60 m)** | **−85% kept road behind car** |
| Active terrain segments (500 m → 3000 m) | ~40–45 segments | **9–10 segments** (`[9, 10, 9, 9, 10, 10]`) | **~75% fewer active nodes** |
| `TerrainGenerator` `FLAT` / `GENTLE_HILLS` `samples_count` | `length / 28` (16–72) | `FLAT`: **8–12**, `GENTLE`/`ROLLING`: **14–48** (`BUILD_SOLIDS` kept) | **Fewer convex shapes per segment** |
| Startup loading screen & mode caching (`Main.gd`) | All 6 scenes loaded behind 90.2 MiB `CarDestructionLoadingScreen` atlases and kept pinned | **Menu only at startup**; modes load async via `load_threaded_request` behind light UI and clear refs on menu return | **No 90.2 MiB atlas; +0.0 MB growth over 5 cycles** |
| Mobile renderer (`project.godot`) | `mobile` (Vulkan) | `renderer/rendering_method.mobile="gl_compatibility"` | **GLES3 Compatibility on mobile** |
| Global physics interpolation | Indian Roads only | **Enabled project-wide** with resets on teleport/pool reuse | **Smoother motion at 30/60 FPS** |
| Unreferenced duplicate audio originals | 13 files (**36.12 MiB**) | **0 files** (verified 0 path, 0 `uid://`, 0 bare-name refs) | **−36.12 MiB** |
| `export_presets.cfg` exclusions & ABIs | `arm64-v8a` only; empty / partial exclude filter | `arm64-v8a` + `armeabi-v7a`; excludes `tests/*, tools/*, docs/*, videos/*` | **32-bit Android 8+ support; clean pack** |

---

## 2. What Was Done (Task-by-Task Commit Log)

Order followed per [performance-optimization-fix.md](file:///home/daniel/hill-climb-V2/docs/performance-optimization-fix.md): `0 → 1 → 2 → 3 → 5 → 6 → 7 → 4 → 8 → 9 → 10 → 11 → 12 → 13`.

| Task | Commit | Before | After (What Changed) |
|---|---|---|---|
| **0 — Measure** | `4468273b` | No in-game FPS/VRAM/segment overlay. | Added `scripts/core/PerfOverlay.gd` autoload (debug builds only, or `FORCE_ENABLE_IN_RELEASE`). Logs FPS, worst frame ms, process/physics ms, draw calls, VRAM, static RAM, nodes, Phys2D objects, active/pooled terrain segments once per second. Recorded baseline in `docs/perf/baseline.md`. |
| **1 — Frame cap & quality tiers** | `2561d9fa` | No `Engine.max_fps`, no LOW/HIGH tier. | Added `scripts/core/QualityManager.gd` autoload + `SaveManager` persistence + `QUALITY` `OptionButton` (`AUTO` / `LOW` / `HIGH`) in `SettingsMenu.tscn`. LOW caps at 30 FPS / 0.4× particles; HIGH at 60 FPS / 1.0× particles. Auto starts LOW on ≤4.3 GB RAM or drops to LOW if avg frame time >20 ms for 10 s of gameplay. Physics stays at 60 ticks. *(Viewport downscaling deferred until phone HUD sharpness check.)* |
| **2 — Road culling behind car** | `5a63a202` | `despawn_behind_distance = 40000.0`; pooled segments only set `visible = false`. | Lowered `despawn_behind_distance` to `6000.0` (60 m). Disabled collision, process, physics process, particles, and animated sprites on pooled segments (re-enabled on reuse). Added forward-only `RearBoundaryWall` (`StaticBody2D`) tracking `active_segments[0]`, reset in `clear_terrain()`. Kept `portal_despawn_behind_distance = 60000.0` so guardians and `test_heaven_guardian_barrier.gd` remain intact. |
| **3 — Cheaper segment building** | `aef1764b` | 5 runtime `load()` calls in `TerrainSegment.gd`; `_build_decorations()` freed and recreated all sprites; `_update_generation()` built unlimited segments in one frame. | Converted all 5 runtime `load()` calls to `const preload()`. Added `_deco_sprite_pool` to reuse decoration `Sprite2D` nodes (`5/5` reused in self-check). Capped `_update_generation()` to 1 segment per frame during normal `_process()` (with `<1200 px` emergency sync fallback). |
| **5 — Texture memory** | `153ac2b3` | 0 / 1,737 `assets/` textures used VRAM compression (`compress/mode=2`). | Set `compress/mode=2` on **1,497** world/mode/env/terrain/vehicle/garage/survival/obstacle `.import` files (kept 239 UI/FX textures uncompressed). Capped `button_settings_sky_cyan.png` to `512` and `survival_city_sky_gradient.webp` to `1920` (updated `destroyed_city_environment.tscn` scale `2.0, 1.56`). Added `is_compressed()` decompress guards in `RoadsideLandmark.gd` and `WoodenGameOverSkin.gd`. |
| **6 — Lazy mode loading** | `f76e965a` | `Main.gd` loaded all 6 scenes at startup behind 90.2 MiB `CarDestructionLoadingScreen` atlases and kept them pinned. | Startup loads only `MainMenu`. Each mode loads via `ResourceLoader.load_threaded_request` behind a lightweight `CanvasLayer` progress bar. Returning to menu frees the scene and clears `default_game_scene`, `default_survival_scene`, `default_indian_roads_scene`, and `default_garage_scene`. (5-cycle check: `255.6 MB → 255.6 MB`, `+0.0 MB` leak.) |
| **7 — Compatibility renderer** | `98f70364` | Mobile used Vulkan `mobile` renderer. | Added `renderer/rendering_method.mobile="gl_compatibility"` in `project.godot`. Audited all 20 `.gdshader` files (all `canvas_item`; only `heat_distortion_shimmer.gdshader` uses `hint_screen_texture, filter_linear_mipmap`, supported in GLES3). Clean headless load with `--rendering-method gl_compatibility`. |
| **4 — Cheaper road collision** | `0c4da505` | All segments used `samples_count = clampi(length / 28, 16, 72)` with `BUILD_SOLIDS`. | Kept `BUILD_SOLIDS` (deferred hollow `BUILD_SEGMENTS` pending the 20-run real-device tunneling gate; noted `VehicleController.gd` already uses `CCD_MODE_CAST_RAY`). Reduced `samples_count` to `8–12` for `FLAT` and `14–48` for `GENTLE_HILLS`/`ROLLING_WAVES`. |
| **8 — Interpolation** | `58ea1808` | `physics_interpolation` enabled only inside Indian Roads. | Enabled `physics/common/physics_interpolation=true` globally. Added `reset_physics_interpolation()` in `FollowCamera.snap_to_target()`, `VehicleController.reset_vehicle()`, and `TerrainGenerator._attach_segment()`. *(Shader warm-up pass skipped pending device data.)* |
| **9 — Overdraw & ambient FX** | `14469073` | 4 full-screen transition overlays (`ColorRect` with shaders) stayed `visible = true` at alpha 0; ambient spawners ignored quality tier. | Hidden overlays when `color.a <= 0.002` in `BiomeEnvironmentHost.gd`. Scaled spawn rates in `LeafFallController.gd`, `HeavenFeatherController.gd`, and `HellEmberController.gd` by `QualityManager.get_particle_multiplier()` (0.4× on LOW). |
| **10 — Indian Roads redraws** | `0744b250` | `TamilNaduLandmarkEnv`, `KeralaLandmarkEnv`, and `GoaLandmarkEnv` called `queue_redraw()` every frame (60 Hz). | Throttled redraws to **15 Hz** (10 Hz on LOW tier) and skipped redraw when hidden. |
| **11 — Survival confetti** | `6425e4f7` | Always loaded and CPU-decoded Ogg Theora confetti video. | On LOW tier, plays a lightweight 36-particle `CPUParticles2D` burst and does not load the video. |
| **12 — Hot-loop caching** | `aa4b4318` | `get_node_or_null("RearWheel")` every frame in both HUDs; repeated `get_node_or_null` for parallax sprites in `IndianRoadsControllerV2`; repeated signal bind & phone scenery scale checks every frame in `BiomeEnvironmentHost`. | Cached `RearWheel` in `game_hud.gd` and `HUDController.gd`; cached `CloudsSprite`/`MidgroundSprite` in `IndianRoadsControllerV2.gd`; bound terrain signals only when `terrain_generator` changes and updated phone scenery scale only on viewport/zoom change. |
| **13 — Audio cleanup & export preset** | `69741f3a` | 13 unreferenced duplicate original audio files (`36.12 MiB`) sat next to `converted/`; `export_presets.cfg` missed `armeabi-v7a` and `videos/*`. | Verified 0 path, 0 `uid://`, and 0 bare-filename references, then removed all 13 originals + `.import` sidecars (`−36.12 MiB`). Updated gitignored local `export_presets.cfg` with `armeabi-v7a=true`, `arm64-v8a=true`, and `exclude_filter="tests/*, tools/*, docs/*, videos/*"`. |
| **Follow-up fix** | `acb5b8fb` | `QualityManager` capped `Engine.max_fps = 60` even in `--headless`, causing frame-count-sensitive tests to trip time-based checks / timeouts. | Skipped `Engine.max_fps` cap when `DisplayServer.get_name() == "headless"` (desktop/mobile caps unchanged). Added minimal async-load waits to `test_mobile_layout.gd`, `test_survival_gem_preservation.gd`, and `test_survival_shield_hides_gems.gd`. |

*(Docs commit `b1cfafeb` added `docs/perf/results.md` and `.uid` files for `PerfOverlay.gd` and `QualityManager.gd`.)*

---

## 3. Verification & Test Results

- **Baseline (`d0e18c66`, 108 tests, 4 workers, 20 s timeout):** 56 pass / 27 fail (pre-existing) / 25 timeout.
- **After optimizations + headless FPS-cap fix (`acb5b8fb`):**
  - `tests/test_heaven_guardian_barrier.gd`: **PASS (33/33 checks)**
  - `tests/test_multi_map_obstacle_system.gd`: **PASS** (`rc=0`, 0 test edits)
  - `tests/test_zone_streaming_and_coins.gd`: **PASS** (`rc=0`, 0 test edits)
  - `tests/test_gameplay_refinement.gd`: **PASS** (`rc=0`, 0 test edits)
  - `tests/test_mobile_layout.gd`: **PASS (0 failures, 0 script errors)** (minimal `_wait_mode_loaded` helper for Task 6)
  - `tests/test_survival_gem_preservation.gd`: **PASS** (minimal async-load wait for Task 6)
  - `tests/test_survival_shield_hides_gems.gd`: **PASS** (minimal async-load wait for Task 6)
- **Known remaining old-contract tests (left untouched):**
  - `tests/test_loading_screen.gd` and `tests/test_mobile_memory_and_saving.gd` assert the intentionally removed 90.2 MiB startup `CarDestructionLoadingScreen` and all-6-scenes-pinned behavior.
  - 6 tests (`test_game_loop.gd`, `test_phase2_core_loop.gd`, `test_pedal_press_animation.gd`, `test_survival_keyboard_nitro.gd`, `test_survival_keyboard_shield.gd`, `test_survival_nitro.gd`) assume synchronous `Main.load_game()` / `load_survival()` and error on `Nil` before calling `quit()`.

---

## 4. Debug Test APK (Ready for Phone Testing)

- **Path:** [wildroute-debug.apk](file:///home/daniel/hill-climb-V2/build/android/wildroute-debug.apk)
- **Size:** `301,200,102` bytes (**288 MiB**)
- **Signing:** Godot default debug keystore (`CN=Godot, O=Stichting Godot`) — upload keystore not used.
- **`PerfOverlay`:** Enabled automatically (`OS.is_debug_build() == true`).
- **ABIs:** `arm64-v8a`, `armeabi-v7a`.
- **Excluded:** `tests/` (0), `tools/` (0), `docs/` (0), `videos/` (0).
- **Verified:** `unzip -tq` (no errors) and `apksigner verify` (valid).

---

## 5. Still Not Tested (Needs a Real Android Device)

- [ ] Install and play `wildroute-debug.apk` on weakest Android 8+ phone (32-bit / 64-bit) and a high-end phone.
- [ ] Record real FPS, worst frame ms, GPU VRAM, draw calls, and `gl_compatibility` shader output (`heat_distortion_shimmer.gdshader`, lava melt, fog, VRAM-compressed art for banding/seams).
- [ ] Compare `gl_compatibility` vs `mobile` renderer FPS on device.
- [ ] Verify LOW-tier `content_scale_mode=VIEWPORT` HUD sharpness if lower render resolution is wanted.
- [ ] Perform 20-run tunneling check if testing `CollisionPolygon2D.BUILD_SEGMENTS`.
- [ ] Export a fresh signed release `.aab` with `/home/daniel/keys/hill-climb-upload.jks` to record final release AAB size and cold-start time.
- [ ] Decide whether to update the remaining 8 pre-Task-6 tests and whether to merge `perf/mobile-optimization` into `main`.
