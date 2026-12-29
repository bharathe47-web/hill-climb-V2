# Hill Climb V2: Mobile Performance Fix Spec (for agy)

Repo: https://github.com/bharathe47-web/hill-climb-V2
Reviewed at: `d0e18c66` (merge of PR #31). Engine: Godot 4.8 per `project.godot`.

## 0. Goal

| Device | Target | Frame time |
|---|---|---|
| Low-end, Android 8+ | stable 30 FPS | 33.3 ms max, aim for under 28 ms |
| High-end | stable 60 FPS | 16.7 ms max, aim for under 14 ms |

The problem today: lag and FPS below 30 on several phones.

These causes come from reading the code, **not from on-device profiling**. Measure first (Task 0) and keep a change only if it helps or is clearly harmless.

## Rules

1. Branch `perf/mobile-optimization`. One task = one commit. Push after every task.
2. Run every test in `tests/` before the first change and after each task. Record tests that already fail. Never edit a test just to make it pass; if a value changed on purpose, say so.
3. Do not change car handling, game rules, biome cycle distances or visual design unless a task says to.
4. Do not report a task as done without its commit hash on GitHub and its measurement. If something was not tested on a real phone, write "not tested".
5. Do not delete any asset until a search shows no reference (path and `uid://`).

---

## Task 0: Measure first

Add `scripts/core/PerfOverlay.gd` as an autoload, active only when `OS.is_debug_build()`. Show and log once per second:

- `Performance.TIME_FPS`, and the worst frame time in that second
- `TIME_PROCESS`, `TIME_PHYSICS_PROCESS`
- `RENDER_TOTAL_DRAW_CALLS_IN_FRAME`
- `RENDER_VIDEO_MEM_USED`, `MEMORY_STATIC`
- `OBJECT_NODE_COUNT`, `PHYSICS_2D_ACTIVE_OBJECTS`
- active and pooled terrain segment counts

Record on the weakest available phone (note model, RAM, chip, Android version) at: menu; Endless 0 m, 500 m, 1500 m; Heaven entry; Hell; Survival; each Indian Roads state. Save to `docs/perf/baseline.md`.

Debug builds are slower than release builds. Use debug with the remote profiler to find hotspots, and judge the FPS targets on a release build (give the overlay a temporary export flag for that).

---

## Task 1: Frame cap and quality tiers

**Problem:** no `Engine.max_fps`, no low-end mode.

**Fix:** new autoload `scripts/core/QualityManager.gd`.

| Setting | LOW | HIGH |
|---|---|---|
| `Engine.max_fps` | 30 | 60 |
| Particle `amount` | 40% | 100% |
| Decorative parallax layers | hide the least visible | all |
| Torches, leaves, feathers, embers | reduced | full |
| Render resolution | reduced (below) | native |

- Settings menu option: Auto / Low / High, saved through `SaveManager` like the haptics toggle.
- Auto, first guess: LOW if `OS.get_memory_info()["physical"]` is valid and at most about 4 GB. Then, in Auto only, drop to LOW if average frame time stays above 20 ms for 10 s of gameplay. Ignore loading and transitions. Never switch back and forth during a run.
- LOW resolution: try `get_window().content_scale_mode = Window.CONTENT_SCALE_MODE_VIEWPORT`. Check HUD sharpness, touch buttons and `FollowCamera` phone framing. If the UI looks bad, revert and report it.
- Keep physics at 60 ticks. The car is tuned for it.
- Keep Android frame pacing enabled.

**Accept:** LOW holds an even 30, HIGH runs at up to 60, and the choice survives a restart.

---

## Task 2: Stop keeping 400 m of old road

**Problem:** `TerrainGenerator.gd`: `despawn_behind_distance = 40000.0`. Roughly 35–45 segments stay alive behind the car, with collision, torches and particles.

**Fix:**
1. Lower it to `6000.0` (60 m). Tune between 4000 and 8000.
2. The player can reverse. Add a `StaticBody2D` wall that follows the left edge of `active_segments[0]` after each cull, so the car can never drive off the kept road. It only moves forward. Reset it in `reset_generator()`.
3. Keep existing guardian barriers and `is_reverse_blocked` behavior unchanged.
4. Check `portal_despawn_behind_distance` (60000): guardians, hazards and portals must not stay alive without reason. The Hell exit lava wave must remain lethal when reversed into. `tests/test_heaven_guardian_barrier.gd` depends on the current distance; update it deliberately if you change this.
5. In `_update_culling`, hidden pooled segments must also disable their collision, processing and particle emission. Re-enable on reuse.

**Accept:** node count stays flat from 500 m to 3000 m. Reversing never falls into a void, including in Heaven, Hell and at every transition.

---

## Task 3: Cheaper segment building

**Problem:** reused segments free and recreate decorations, rebuild geometry, and call `load()` during play.

**Fix:**
1. Replace runtime `load("res://...")` in `TerrainSegment.gd` with `preload` constants or one shared static cache. Do the same for the profile loading in the environment scripts. Keep in mind Task 6: preload only what that mode always needs.
2. In `_build_decorations()`, reuse existing sprite, line and particle nodes instead of freeing and creating them.
3. In `_update_generation()`, build at most one segment per frame during normal play. Keep the synchronous loop for initial generation, reset and teleports. Make sure the road is always ready ahead at top nitro speed.

**Accept:** no frame spike above 33 ms when a new segment appears.

---

## Task 4: Cheaper road collision

**Problem:** the runtime `CollisionPolygon2D` uses the default Solids build mode, which splits curved shapes into many convex pieces.

**Fix:** try `collision_polygon.build_mode = CollisionPolygon2D.BUILD_SEGMENTS`. Segments are hollow and thin, so wheels can tunnel through:
- enable continuous collision detection on both wheels (and the chassis if needed), for every vehicle scene;
- test maximum nitro, long drops, the Heaven landing, segment joints and floating platforms.

**Accept:** no tunneling or new snagging in 20 runs, and physics time drops. Otherwise revert to Solids and reduce `samples_count` on flat and gentle segments.

---

## Task 5: Texture memory

**Problem:** of 1,737 images in `assets`, practically none use VRAM compression. Lossy and lossless imports shrink the file but unpack to full size on the GPU.

**Fix, in small batches, checking visuals after each:**
1. Set `compress/mode=2` (VRAM Compressed) for large backgrounds, parallax layers, terrain textures, landmarks and vehicle bodies. Reimport and commit the `.import` files.
2. Leave crisp UI, text art and pedals uncompressed if artifacts show.
3. **Do not break pixel reads.** These call `get_image()` / `get_pixel()`: `ui/WoodenGameOverSkin.gd`, `modes/indian_roads/RoadsideLandmark.gd`, `modes/indian_roads/IndianRoadsControllerV2.gd`, `vehicle/VehicleDriverMotion.gd`. Either keep their source textures uncompressed, or call `img.decompress()` before reading or editing (and check the result).
4. Reduce oversized art with `process/size_limit`: `button_settings_sky_cyan.png` (2000×2000) to 512; `survival_city_sky_gradient.webp` (3840×1200) to 1920; review other images larger than about 2048 or far bigger than they appear on screen. Check that regions, offsets and scales still line up, since a size limit changes texture dimensions.

**Accept:** video memory at least halved in each mode, with no visible banding, seams or blur.

---

## Task 6: Load each mode only when needed

**Problem:** `Main.gd` loads all six scenes at startup and keeps them. Their static texture references total roughly 430 MB (estimate).

**Fix:**
1. At startup load only the menu.
2. Load a mode with `ResourceLoader.load_threaded_request` when chosen, behind a **light** loading screen (not the car destruction atlases, which are about 90 MB themselves).
3. On return to menu, free the scene and clear `default_game_scene`, `default_survival_scene`, `default_indian_roads_scene` and `default_garage_scene` so memory can be released.
4. Look for `preload` chains or static caches that keep a closed mode's textures alive.

**Accept:** menu memory drops clearly; entering and leaving modes 10 times does not keep raising memory.

---

## Task 7: Test the Compatibility renderer

In `project.godot` under `[rendering]` add:

```
renderer/rendering_method.mobile="gl_compatibility"
```

Compare FPS and frame time against the baseline on two phones. Check every shader in `scripts/shaders/` and `assets/environments/hell/vfx/particles/`, the particles, the lava melt and the fog. Watch for first-time shader stutter. Keep whichever renderer measures better and looks correct.

---

## Task 8: Smoothness and warm-up

1. Physics interpolation is enabled only in Indian Roads. Enable `physics/common/physics_interpolation=true` project-wide.
2. Call `reset_physics_interpolation()` after every teleport or instant reposition (car, wheels, camera, pooled segments, biome swaps).
3. Check that visuals moved in `_process` (coins, pickups, HUD-linked nodes) still look right.
4. Behind the loading screen, show each mode's shaders, particle materials and large Heaven/Hell textures once, so they do not compile or upload mid-run.

---

## Task 9: Overdraw and particles

- Parallax: the normal and Heaven environments have 9 layers with 40+ sprites. Merge static layers, crop large transparent areas, and hide off-screen or fully covered sprites. On LOW, hide the minor layers.
- Full-screen overlays (fog, flash, vignette): set `visible = false` when alpha is 0.
- Particles (`CPUParticles2D` in vehicles, shield, scenery, terrain): apply the LOW multiplier where they are created, reduce overlapping emitters, and stop emitters that are off-screen.
- Animated torches and ambient controllers: pause when off-screen.

## Task 10: Indian Roads redraws

- `TamilNaduLandmarkEnv.gd`, `KeralaLandmarkEnv.gd` and `GoaLandmarkEnv.gd` call `queue_redraw()` every frame. Redraw only the animated part, at 15–20 Hz (10 or off on LOW). Put static art in layers drawn once.
- Check the weather controllers for the same pattern.
- Where heavy `_draw()` code shows up in the profiler, bake it into a texture.

## Task 11: Survival confetti

`SurvivalVictoryConfetti.gd` plays a video, decoded on the CPU. On LOW use a small particle burst and do not load the video.

## Task 12: Small per-frame waste

- `game_hud.gd` / `HUDController.gd`: cache the `RearWheel` node instead of `get_node_or_null` every frame.
- `BiomeEnvironmentHost._process`: bind terrain signals once (rebind only if the generator changes); update phone scenery scale on viewport change.
- `IndianRoadsControllerV2._process`: cache its repeated node lookups.

## Task 13: App size, startup and export

- Create the Android export preset (none is committed). Include `arm64-v8a` and `armeabi-v7a`, since some low-end Android 8 phones are 32-bit. Never commit keystores or passwords.
- Exclude `tests/*`, `docs/*`, `videos/*` and confirmed-unused assets.
- Compare duplicate audio (originals and `converted/`) and remove only the unreferenced copies.
- Report APK/AAB size and cold-start time before and after.

---

## Keep as they are

Inactive biomes are already hidden and stopped, segments are already pooled, and run results are saved only at run end.

## Order

0 → 1 → 2 → 3 → 5 → 6 → 7 → 4 → 8 → 9 → 10 → 11 → 12 → 13

## Final acceptance

- [ ] Release build, weakest phone (Android 8+): 20 minutes of play, average about 30 FPS, at least 99% of gameplay frames within 33.3 ms
- [ ] High-end phone: average about 60 FPS, at least 99% of gameplay frames within 16.7 ms
- [ ] No growth in node count or memory over a long run
- [ ] No falls, tunneling, visual regressions or changed car handling
- [ ] All tests that passed before still pass

## Final report

For each task: commit hash, files changed, before/after numbers, phone used, and anything skipped or not tested. Write it to `docs/perf/results.md`.
