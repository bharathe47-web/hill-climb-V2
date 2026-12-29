# Performance Baseline (`d0e18c66`)

- **Branch:** `perf/mobile-optimization` (branched from `origin/main` `d0e18c66`)
- **Engine:** Godot `4.8.stable.arch_linux.6b1d9928d`
- **Renderer (baseline):** `mobile`
- **Measurement environment:** Linux headless dummy renderer (`--headless`, no GPU/phone attached)

> **On-device status:** **not tested** (no Android phone connected). `draws` and `VRAM` read `0` under Godot's headless dummy renderer; real FPS, draw calls, VRAM, and thermal pacing must be recorded on the weakest Android 8+ target device before final sign-off.

## Headless CPU / RAM / Node Baseline (`PerfOverlay` + `measure_baseline.gd`)

| Scene | Nodes | Phys2D Active | Static RAM (MB) | `TIME_PROCESS` max (ms) | `TIME_PHYSICS_PROCESS` max (ms) | Terrain Segs (active/pool) |
|---|---:|---:|---:|---:|---:|---:|
| MainMenu (30 phys frames) | 154 | 0 | 209.4 | 0.16 | 676.78 (load spike) | 0 / 0 |
| Endless 0 m (90 phys frames) | 672 | 3 | 296.3 | 2.08 | 1.07 | 5 / 0 |
| Survival (90 phys frames) | 738 | 3 | 374.1 | 1.30 | 0.89 | 5 / 0 |
| Indian Roads (90 phys frames) | 127 | 0 | 418.7 | 1.35 | 0.26 | 0 / 0 |

### Phone-required entries (not tested)
- Menu: not tested
- Endless 0 m / 500 m / 1500 m: not tested
- Heaven entry / Hell: not tested
- Survival: not tested
- Indian Roads states (Tamil Nadu, Goa, Kerala, Rajasthan, Gujarat, Telangana): not tested

## Baseline Texture Import State
- `assets/` `.import` `compress/mode`: `0` (lossless) = **420**, `1` (lossy) = **1,317**, `2` (VRAM Compressed) = **0** (total **1,737**).

## Baseline Test Suite (`tests/test_*.gd`, 108 scripts, 4 workers, 20 s timeout)
- **Passed:** 56
- **Failed (pre-existing):** 27
- **Timed out (20 s under 4-worker load):** 25

Pre-existing failures include stale/broken test references (e.g. `test_endless_biomes.gd`, `test_save_node.gd`, `test_save_persistence.gd`, `test_survival_collectibles.gd`, `test_vintage_car_garage.gd`, `test_phase2_shared_foundation.gd`, `test_restored_original_ui.gd`, `test_reusable_shared_hud.gd`, etc.). Individual tests relevant to each task are re-run standalone with generous timeouts.
