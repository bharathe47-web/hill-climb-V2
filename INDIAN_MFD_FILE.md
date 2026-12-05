# Hill Climb V2 — Indian Roads Master Feature & Error-Update Document (MFD)

**Last Verified Against Codebase:** `origin/main` (`21b080f`), Godot `4.7.2.stable` (`Mobile` renderer, `1280×720` viewport, `100 px = 1.0 m` world scale).

> [!NOTE]
> **Related Documentation for ChatGPT & Development:**
> - **Full Game A-to-Z Architecture:** [GAME_CONCEPT_A_TO_Z_FOR_GPT.md](file:///home/joel/Documents/game/main%20hill/GAME_CONCEPT_A_TO_Z_FOR_GPT.md)
> - **Deep Indian Map Technical Audit & Edit Guide:** [INDIAN_MAP_ANALYSIS_AND_EDIT_GUIDE_FOR_GPT.md](file:///home/joel/Documents/game/main%20hill/INDIAN_MAP_ANALYSIS_AND_EDIT_GUIDE_FOR_GPT.md)

---

## 1. Documentation Corrections (Replaces Outdated Specs)

Previous revisions of this MFD contained stale references that no longer match the codebase:

| Previous Outdated Claim | Verified Current Codebase Reality |
|---|---|
| Legacy `old indian/` & `scripts/generation/*.py` paths | Active implementation lives in `scripts/modes/indian_roads/`, `scenes/modes/indian_roads/visual_upgrade_v2/`, `resources/routes/`, and `assets/indian_locations/`. Terrain generation runs natively in GDScript (`IndianRoadTerrainV2.gd` + per-state `*TerrainHelper.gd`). |
| `FollowCamera` runs at fixed `zoom = 0.9` | `FollowCamera.gd` runs at `base_zoom = 1.2` (with dynamic speed zoom-out up to `max_zoom_out = 0.085`). Background parallax layers are road-anchored every frame with solid bottom skirts (`IndianRoadsControllerV2._layout_background_to_road`). |
| Telangana route `Hyderabad → Warangal` (`1800 m`) | Actual implemented route in `RouteRegistry.gd` is `Hyderabad → Golconda Fort, Hyderabad` (`1000 m`, `5` waypoints, `15` roadside landmarks; legacy Warangal PNGs remain unused on disk). |
| Tamil Nadu stops strictly at 6 stops / Madurai only | Updated to a `13`-waypoint `1200 m` Kanyakumari → Chennai corridor with `22` roadside landmarks and the playable `KanyakumariGlassBridge` (`25 m – 85 m`). |

---

## 2. Current 6-State Indian Map Overview

All 6 states are currently unlocked by default (`RouteRegistry.is_state_unlocked` + `SaveManager.load_game` migration) and share a `100 px = 1.0 m` coordinate system:

| State (`state_id`) | Route | Distance | Waypoints (`RouteRegistry`) | Roadside Landmarks (`RoadsideLandmarkRegistry`) | LocationManager & TerrainHelper |
|---|---|---:|---:|---:|---|
| `tamil_nadu` | Kanyakumari → Chennai | `1200 m` | `13` | `22` | `TamilNaduLocationManager.gd`, `TamilNaduTerrainHelper.gd`, `KanyakumariGlassBridge.gd` |
| `goa` | North Goa → South Goa | `1200 m` | `5` | `13` | `GoaTerrainHelper.gd` *(zones in `IndianRoadsControllerV2.gd`)* |
| `kerala` | Kochi → Munnar | `1800 m` | `5` | `16` | `KeralaLocationManager.gd`, `KeralaTerrainHelper.gd` |
| `rajasthan` | Jaipur → Jaisalmer | `1200 m` | `5` | `16` | `RajasthanLocationManager.gd`, `RajasthanTerrainHelper.gd` |
| `telangana` | Hyderabad → Golconda Fort, Hyderabad | `1000 m` | `5` | `15` | `TelanganaLocationManager.gd`, `TelanganaTerrainHelper.gd` |
| `gujarat` | Ahmedabad → White Desert Rann of Kutch | `1150 m` | `5` | `5` | **None** *(legacy fallback path only)* |

**Total registered landmarks:** `87` entries in `RoadsideLandmarkRegistry.gd`, `127` description entries in `LandmarkCatalogueData.gd`.

---

## 3. Verified Errors & Drawbacks Requiring Fixes

1. **Gujarat (`gujarat`) Incomplete V3 Implementation:**
   - Missing `GujaratLocationManager.gd`, `GujaratTerrainHelper.gd`, `v3/parallax/` (`1920×720 / 440 / 420 / 230`), and collision/prop chunking in `IndianRoadTerrainV2.gd`.
   - Only `5` landmarks configured (`great_rann_flamingos_vector.png` unused), **all 5 Gujarat waypoint IDs missing from `LandmarkCatalogueData.gd`**, and route jumps geographically (`Kutch Gate 600m → Somnath 750m → Flamingo Pass 880m → Statue of Unity 1020m → White Rann 1150m`).
2. **Marina Beach Lighthouse Skipped in Tamil Nadu (`IndianRoadTerrainV2.gd:728`):**
   - Spawn filter `if lm_x <= 400.0 or lm_x >= total_length_px - 400.0: continue` skips `LOC-TN-20` (`1200.0 m`).
3. **Duplicate Same-Meter Waypoint/Landmark Triggers:**
   - Tamil Nadu (`100m, 200m, 300m, 400m, 500m, 600m, 700m, 800m, 900m, 1000m, 1200m`) and Telangana (`262m`, `735m`) stack `RouteRegistry` waypoints and `RoadsideLandmark` nodes at the exact same meter coordinate, amplified by `_mark_waypoint_reached` (`IndianRoadsController.gd:341-350`) auto-clearing any waypoint within `±35 m`.
4. **Tamil Nadu Zone / Geography Mismatches:**
   - `TamilNaduLocationManager` inserts `Thanjavur` (`785–1020m`, `LOC-TN-21` at `850m`) between `Perambalur (800m)` and `Villupuram (900m)`, omitted from `RouteRegistry`/`RouteMapOverlay`; `1068–1200m` packs 6 stops inside 132m; `TamilNaduTerrainHelper.update_visible_chunks` toggles `.visible` without `PROCESS_MODE_DISABLED`.
5. **Fuel & Soft-Lock Inconsistency (`IndianRoadsControllerV2.gd:305-310`):**
   - Extra fuel burn only runs for `goa` (`1.45/s`), `kerala` (`1.25/s`), and `rajasthan` (`1.20/s`); `tamil_nadu`, `telangana`, and `gujarat` consume zero fuel, and none of the 6 states handles an empty-tank failure/rescue popup.
6. **Discovery-Zone Nitro & HUD Override (`IndianRoadsController.gd:254-262`):**
   - Only calls `set_nitro_active(false)` without disabling `active_vehicle.nitro_enabled`, so keyboard `Space`/`Shift` still boosts inside discovery zones while `%NitroButton.modulate` is overwritten every frame.
7. **Pause Retry Double-Reset (`PauseMenuController.gd:73-78` & `IndianRoadsController.gd:79-86, 456-477`):**
   - Both `_IndianPauseBridge.restart_run()` and `PauseMenu.restart_pressed` call `_on_restart_from_pause()`, rebuilding the whole level twice per Retry.
8. **Save Isolation & Progress Loss (`IndianRoadsController.gd:364` & `SaveManager.gd`):**
   - Coins/distance only save on crossing the finish arch (`record_run`), losing all coins on early exit while overwriting Endless `best_distance`. `SaveManager.discovered_landmarks` and `route_progress` are never updated.
9. **Floating Landmark PNGs (`33` of `87` Landmarks Float `5.0 – 19.4 px`):**
   - Uncropped bottom alpha rows plus negative `ground_offset_y` (`GOA-05` `-12.0` -> `19.4 px` float; `GOA-12` `-10.0` -> `17.7 px` float; `LOC-TN-16` `15.8 px`; `LOC-KL-11` `15.6 px`; `LOC-GJ-01` `15.0 px`; etc.).
10. **Telangana, Goa, Kerala & Shared Polish Issues:**
    - `TelanganaTerrainHelper.gd:206-218`: `3.6 m` speed-breaker warning lead without overlap checks, `z_index = 1` traffic cones, hazard/pothole near landmarks.
    - `GoaTerrainHelper.gd`: no prop spatial chunking, synchronous load of 10 parallax PNGs.
    - `Kerala`: `LOC-KL-03` vs `LOC-KL-13` church name collision; Kochi clustering (`38–190m`).
    - Shared: hardcoded `STATE_PIN_CONFIGS` coordinates (`StateSelectionController.gd:13-20`), decorative-only `is_toll_plaza` barrier & low-impact speed breakers/potholes, single shared BGM across all 6 states with no ambient loops/weather.
11. **Broken/Outdated Automated Tests:**
    - `test_endless_biomes.gd` (Parse Error: `TerrainSegment.BiomeType`), `test_tamil_nadu_statue_map_fix.gd` (fails on `389×480` statue PNG + old 6-stop route), `test_landmark_info_and_wheel_fix.gd` (fails expecting 44 catalog entries, found 127), `test_indian_roads_visual_upgrade_v2.gd` (asserts 6 TN waypoints vs actual 13 + gate normalization), `test_indian_roads_integration.gd` (54/55; old Madurai path check).

---

## 4. Safe Guardrails & Edit Checklist Before Coding Map Changes

1. **Preserve the `100 px = 1.0 m` Scale & V2 Chunking Pattern:** All new terrain helpers (`GujaratTerrainHelper`) should mirror `KeralaTerrainHelper` / `TelanganaTerrainHelper` by toggling both `.visible` and `.process_mode = PROCESS_MODE_DISABLED` on off-screen chunks.
2. **Coordinate Anchor Rules:** Keep `FollowCamera.base_zoom = 1.2` compatible with `_layout_background_to_road()` skirts (`1920×720` sky, `1920×440` dist, `1920×420` mid, `1920×230` clouds). Crop bottom transparent margins from landmark PNGs before setting `ground_offset_y >= 0`.
3. **Avoid Waypoint / Landmark Collisions:** Keep `>= 30 m` separation between `CheckpointV2`/`LandmarkV2` (`RouteRegistry`) and `RoadsideLandmark` (`RoadsideLandmarkRegistry`), or mark shared entries cleanly so triggers/coins fire once.
4. **Follow Priority Order in [INDIAN_MAP_ANALYSIS_AND_EDIT_GUIDE_FOR_GPT.md](file:///home/joel/Documents/game/main%20hill/INDIAN_MAP_ANALYSIS_AND_EDIT_GUIDE_FOR_GPT.md):**
   - Phase 1: Gujarat V3 parity + route geography + catalogue keys.
   - Phase 2: Tamil Nadu Lighthouse clip + duplicate overlaps + Thanjavur/Chennai spacing + prop `process_mode`.
   - Phase 3: PNG bottom-padding batch crop + Goa negative offsets + unused asset cleanup.
   - Phase 4: Gameplay mechanics (unified fuel + empty-tank flow, discovery-zone `nitro_enabled`, retry double-reset, `SaveManager.route_progress`/`discovered_landmarks`, interactive toll booths/hazards, map pins, regional audio/weather).
   - Phase 5: Telangana/Goa/Kerala cleanups & test suite synchronization.
