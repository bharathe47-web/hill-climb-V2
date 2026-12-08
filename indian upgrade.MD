# Hill Climb V2 — Complete A-to-Z Game Flow & `indian-upgrade` Architecture Guide (for Claude)

**Project Folder:** `/home/joel/Documents/game/main hill`  
**GitHub Repository & Branch:** `https://github.com/bharathe47-web/hill-climb-V2.git` — branch **`indian-upgrade`**  
**Engine & Renderer:** Godot Engine `4.7.2.stable` — `mobile` rendering method (`project.godot`), `1280×720` landscape viewport (`window/stretch/mode="canvas_items"`, `window/stretch/aspect="expand"`, `sensor_landscape`).  
**Audio Buses (`default_bus_layout.tres`):** `Master`, `Music`, `SFX`.  
**Purpose:** Complete, factual A-to-Z reference explaining the full game flow, all 3 playable modes, the vehicle/garage architecture, and the full 6-state painterly & streaming **Indian Roads V2** upgrade implemented on branch `indian-upgrade`.

---

## A. High-Level Game Flow (Boot to Gameplay)

**Hill Climb** (`project.godot` -> `config/name="Hill Climb"`) is a 2D side-scrolling off-road physics driving game with three distinct gameplay modes, persistent save progression, and a 4-vehicle showroom:

```text
Boot: res://scenes/main/Main.tscn (scripts/core/Main.gd)
 └─▶ Main Menu: res://scenes/main/MainMenu.tscn (scripts/core/MainMenuController.gd)
       ├─ [Wooden Sign: Road Trip]     ──▶ Indian Roads Mode V2
       │     └─ scenes/modes/indian_roads/visual_upgrade_v2/IndianRoadsModeV2.tscn
       │           ├─ StateSelection.tscn (6 unlocked Indian state tour cards)
       │           └─ Active Route Run -> RouteCompleteScreen / PauseMenu / ResultsScreen
       ├─ [Wooden Sign: Survival Mode] ──▶ SurvivalDifficultyMenu (Easy / Medium / Hard)
       │     └─ scenes/modes/survival/Survival.tscn (3-heart endurance run)
       ├─ [Wooden Sign: My Cars]       ──▶ Vintage Car Showroom
       │     └─ scenes/modes/garage/VintageCarGarage.tscn
       ├─ [Wooden Sign: Start Drive]   ──▶ Endless Biome Mode
       │     └─ scenes/game/Game.tscn (900m Normal -> Heaven -> Hell loop)
       ├─ [Gear Icon]                  ──▶ SettingsMenu.tscn (additive overlay: Music & SFX)
       └─ [Exit Icon]                  ──▶ Quit application
```

---

## B. Input Controls (`project.godot`)

| Action | Keyboard | Touch HUD Control | Purpose |
|---|---|---|---|
| `accelerate` | `D`, `Right Arrow` | Right Gas Pedal | Forward wheel torque, pitch control, engine audio, mode-dependent fuel burn |
| `brake_reverse` | `A`, `Left Arrow` | Left Brake Pedal | Braking / reverse wheel torque |
| `tilt_left` | `A`, `Left Arrow` | *(touch pedal/tilt)* | Counter-clockwise air/wheelie pitch torque |
| `tilt_right` | `D`, `Right Arrow` | *(touch pedal/tilt)* | Clockwise air pitch torque |
| `nitro` | `Space`, `Shift` | Boost Button (`NITRO`) | High-thrust forward speed multiplier while boost energy remains |
| `pause` | `Escape`, `P` | HUD Pause Button | Toggles `PauseMenu.tscn` and pauses the `SceneTree` |
| `restart` | `R` | Pause / Results Retry | Restarts active run |

`pointing/emulate_touch_from_mouse=true` is enabled in `project.godot` so mouse clicks drive mobile HUD pedals/buttons cleanly on desktop.

---

## C. Core Shared Systems (`scripts/core/` & `scripts/vehicle/`)

### 1. Root Scene Coordinator (`scripts/core/Main.gd`)
- Instantiates `MainMenu.tscn` inside `Main` and swaps active fullscreen modes (`Game`, `Survival`, `VintageCarGarage`, `IndianRoadsModeV2`, `GarageMenu`) by freeing the current child scene.
- Opens `SettingsMenu.tscn` as an additive overlay without destroying `MainMenu`.
- Loads saved `music_volume` / `sfx_volume` into Godot's `AudioServer` at boot.

### 2. Main Menu (`scripts/core/MainMenuController.gd`)
- Uses animated layered background elements (`HomeCloudSystem.gd`, `HomeWindController.gd`), hanging swinging wooden signboards (`HomeSignboard.gd`, `HomeSignChains.gd`), an idle background car showcase (`HomeVehicleShowcase.gd`), and looping menu music.
- Displays persistent coins and best distance read from `SaveManager`.

### 3. Persistent Save Data (`scripts/core/SaveManager.gd`)
- Stores JSON at `user://savegame.json` (`DEFAULT_SAVE_PATH`).
- Tracks `coins`, `best_distance`, `best_score`, `selected_vehicle` (`"blue_flame_truck"` default), `music_volume`, `sfx_volume`, `unlocked_vehicles`, `unlocked_routes`, `route_progress`, `discovered_landmarks`, `total_runs`, and `vehicle_upgrades`.
- **`unlocked_routes` Migration:** `SaveManager.load_game()` ensures all 6 canonical state IDs (`tamil_nadu`, `goa`, `kerala`, `rajasthan`, `gujarat`, `telangana`) remain unlocked regardless of older save files.

### 4. Follow Camera (`scripts/core/FollowCamera.gd`)
- Tracks the active vehicle with `base_zoom = 1.2`, dynamic speed zoom-out (`max_zoom_out = 0.085`), nitro zoom feedback, directional lead-ahead, realm vertical offset transitions, decaying impact `trauma` screen shake, and `scenic_vertical_offset` (used e.g. for scenic waterfall/valley framing in Kerala).

### 5. Vehicle Catalog & RigidBody Physics (`scripts/vehicle/`)
- **4 Playable Vehicles (`VehicleRegistry.gd`):**
  1. `blue_flame_truck` — **Blue Flame Truck** (`cost: 0`, `mass: 10.0`, `scenes/vehicle/BlueFlameTruck.tscn`)
  2. `orc_racer` — **Orc Racer** (`cost: 350`, `mass: 7.5`, `scenes/vehicle/OrcRacer.tscn`)
  3. `trophy_truck` — **Trophy Truck** (`cost: 500`, `mass: 9.0`, `scenes/vehicle/TrophyTruck.tscn`)
  4. `dune_buggy` — **Electric Dune Buggy** (`cost: 450`, `mass: 6.0`, `scenes/vehicle/DuneBuggy.tscn`)
- **Physics Rig (`VehicleController.gd`):**
  - Chassis `RigidBody2D` coupled to front/rear `RigidBody2D` wheels via `PinJoint2D` (`base_suspension_softness = 0.01`, tightening with higher suspension level).
  - `_enforce_wheel_attachment_safety()` clamps wheel centers within `2.5 px` of joint anchors to eliminate tyre detachment during nitro/hard landings.
  - Tracks airtime, wheelies, frontflips, backflips, landing dust (`LandingDustEffect`), ground shadow (`GroundContactShadow`), fuel level, and nitro charge.

### 6. Known Cross-Project Structural Notes
- **Garage Split:** `MainMenuController` routes "My Cars" to `VintageCarGarage.tscn` (`VintageCarGarageController.gd` — free vehicle selection showroom without coin gates or stat upgrades), while `GarageMenu.tscn` / `GarageMenu.gd` (implements coin unlocks and level 1–5 upgrades via `VehicleRegistry.get_upgrade_cost`) is wired to `open_garage_requested` which `MainMenuController` currently never emits. Likewise, mode controllers do not yet read `SaveManager.get_upgrade_level()` into `VehicleController` upgrade properties on spawn.

---

## D. Mode 1 — Endless Mode (`scenes/game/Game.tscn`, `scripts/core/Game.gd`)

- **Core Loop (`GameManager.gd`):** `READY -> PLAYING -> PAUSED -> FINISHED`. Drains fuel at `4.0/sec` while `accelerate` is held (`100 px = 1 m` distance tracking) and ends runs on **Out of Fuel** (after coming to rest) or **Driver Rollover Crash**.
- **Recycled Procedural Terrain (`TerrainGenerator.gd`, `TerrainSegment.gd`):** Streams pooled `StaticBody2D` segments (`FLAT`, `GENTLE_HILLS`, `STEEP_CLIMB`, `VALLEY_DIP`, `JUMP_RAMP`, `ROLLING_WAVES`, `PLATEAU_DROP`, `BUMPY_WASHBOARD`, `DOUBLE_CREST`, transition ramps, plus optional `BranchingEncounter.gd` split routes).
- **900m Biome Cycle (`BiomeProgressionController.gd`, `WorldCycleSchedule.gd`, `BiomeEnvironmentHost.gd`):**
  - `0–300m`: Normal Land (`normal.mp3` + countryside wind).
  - `300–600m`: Heaven (`HeavenPortal.tscn`, elevated bright clouds, `HeavenDove.tscn`, `celestial_atmospheric_glow.gdshader`).
  - `600–900m`: Hell (`HellPortal.tscn`, ash/cinders, `molten_lava_flow.gdshader`, `heat_distortion_shimmer.gdshader`).
  - `900m+`: Loops via `ReturnPortal.tscn` with crossfaded music/ambience players and fullscreen radial wipes (`screen_radial_mask.gdshader`).
- **HUD & Flow:** `game_hud.tscn`, `PauseMenu.tscn`, and `ResultsScreen.tscn` (`WoodenGameOverSkin.gd`), plus an 8-phase clean `execute_restart_transaction()`.

---

## E. Mode 2 — Survival Mode (`scenes/modes/survival/Survival.tscn`, `SurvivalController.gd`)

- **Setting:** Post-apocalyptic ruined urban highway (`DestroyedCityEnvironment.gd`) entered through `SurvivalDifficultyMenu.tscn` (`SurvivalDifficultyConfig.gd`).
- **Difficulty Tiers:**
  - **Easy:** Bouncing/rolling Indian street food hazards (`samosa`, `idli`, `dosa`, `vada`, `coconut`, `jalebi`, `murukku`, `pani_puri` in `scenes/modes/survival/obstacles/`) with ground warnings (`obstacle_warning.tscn`, `ground_shadow.tscn`).
  - **Medium:** Street food hazards + unburned falling asteroids (`unburned_asteroid_obstacle.tscn`, no warning rings).
  - **Hard:** Street food hazards + flaming asteroids (`burning_asteroid_obstacle.tscn` + `landing_burst.tscn`) + road potholes (`pothole_hazard.tscn`).
- **3-Heart Lives & Recovery:** Starts with 3 hearts. Obstacle/rollover hits deduct 1 heart with multi-body debouncing and right/recover the car in place; reaching 0 offers a once-per-run `SurvivalRewardProvider.gd` extra-life revive before Game Over.
- **Economy/Tuning:** Scales fuel burn by `0.6` (`2.4/s`) and spawns `survival_coin.tscn` & `survival_fuel_can.tscn` via `SurvivalCollectibleSpawner.gd`.

---

## F. Mode 3 — Indian Roads V2 (`IndianRoadsModeV2.tscn`) — Full A-to-Z Architecture

Entry scene: `res://scenes/modes/indian_roads/visual_upgrade_v2/IndianRoadsModeV2.tscn`  
Controller: `IndianRoadsControllerV2.gd` (extends `IndianRoadsController.gd`)  
Terrain Engine: `IndianRoadTerrainV2.gd` (extends `IndianRoadTerrain.gd`, scale `100 px = 1.0 m`)

### 1. All 6 Playable State Tours (`RouteRegistry.gd` & `RoadsideLandmarkRegistry.gd`)

All 6 states are unlocked in `RouteRegistry` and displayed in `StateSelection.tscn` (`StateSelectionController.gd`). Every state now has its own `LocationManager`, `TerrainHelper`, `WeatherController`, painterly zone backgrounds, and registered landmarks (**93 landmarks total across all 6 states**):

| Order | State ID | Route | Length | Checkpoints / Waypoints | Registered Landmarks | Environment Zones | Signature Interactive/Scenic Features |
|---|---|---|---:|---:|---:|---:|---|
| 1 | `tamil_nadu` | Kanyakumari → Chennai | `1200 m` | 13 waypoints | 22 (`LOC-TN-01`..`22`) | 6 zones (`TamilNaduLocationManager`) | Interactive **Kanyakumari Glass Bridge** (`25m–85m`, `KanyakumariGlassBridge.gd`), painterly coastal–to–Coromandel progression |
| 2 | `goa` | North Goa → South Goa | `1200 m` | 5 waypoints | 13 (`GOA-01`..`13`) | 4 zones (`GoaLocationManager`) | Mollem Forest Stream Bridge (`~754m–776m`), layered Palolem & Dudhsagar environments (`GoaLandmarkEnv.gd`), dedicated `GoaObstacleDirector` |
| 3 | `kerala` | Kochi → Munnar | `1800 m` | 5 waypoints | 16 (`LOC-KL-01`..`16`) | 9 zones (`KeralaLocationManager`) | Neriamangalam Periyar Arch Bridge (`~673m–737m`), Valara & Cheeyappara layered waterfalls (`KeralaLandmarkEnv.gd`), misty Western Ghats tea hills, camera `scenic_vertical_offset` lift at Valara |
| 4 | `rajasthan` | Jaipur → Jaisalmer | `1200 m` | 5 waypoints | 16 | 6 zones (`RajasthanLocationManager`) | Pink City Aravalli heritage -> countryside stepwells -> hill forts -> Thar Desert golden dunes -> Jaisalmer sunset (`RajasthanWeatherController` dust/haze glow) |
| 5 | `gujarat` | Ahmedabad → Rann of Kutch | `1150 m` | 5 waypoints | 11 | 5 zones (`GujaratLocationManager`) | Ahmedabad Sabarmati outskirts -> Saurashtra countryside -> semi-arid plains -> Little Rann -> Great Rann of Kutch white salt flats, Bhunga huts, flamingos & sunset |
| 6 | `telangana` | Hyderabad → Golconda Fort | `1000 m` | 5 waypoints | 15 (`LOC-TG-01`..`15`) | 5 zones (`TelanganaLocationManager`) | Old Hyderabad (`Charminar`, `Mecca Masjid`) -> Musi River heritage (`Salar Jung Museum`, `Osmania`) -> `Hussain Sagar Lake` (`Buddha Statue` offshore, `Birla Mandir`) -> Qutb Shahi & sunset `Golconda Fort` |

### 2. Runtime Lifecycle Inside `IndianRoadsControllerV2`

1. **Enter Tree & Physics Interpolation (`L29-35`):** Enables `get_tree().physics_interpolation = true` for jitter-free high-speed scrolling while Indian Roads is active, restoring the prior flag cleanly on exit; resets interpolation after vehicle/camera teleports (`_setup_camera`, `_on_vehicle_crashed`).
2. **State Initialization (`_setup_terrain`, `_setup_parallax_textures`):**
   - Instantiates `IndianRoadTerrainV2.tscn` into `terrain_slot`, calling `terr_inst.generate_route(active_route)`.
   - Resets all 6 weather controllers (`GoaWeatherController`, `KeralaWeatherController`, `GujaratWeatherController`, `RajasthanWeatherController`, `TamilNaduWeatherController`, `TelanganaWeatherController`) and initializes the active state's `LocationManager` at `0.0 m`, warming zone 0 immediately and queuing zone 1 asynchronously.
   - Connects `checkpoint_cleared`, `landmark_reached`, `destination_reached`, `coin_collected`, and `fuel_collected`.
   - Sets HUD section badge (`set_section_badge`) and plays looping Indian Roads BGM (`hitslab-indian-indian-music-634358.mp3`).
3. **4-Plane Road-Anchored Parallax System:**
   - Layers under `ParallaxBackground`: `SkyLayer`, `CloudsLayer` (plus optional state-specific crossfade cloud layers like `TelanganaSunsetCloudLayer`), `PlainsLayer` (distant skyline/hills), and `MidgroundLayer` (near trees/mansions/embankments).
   - `_layout_background_to_road()` aligns distant and midground art dynamically above the screen-projected road height every frame (`BG_DIST_RISE_FRAC`, `BG_MID_RISE_FRAC`) so hills and horizons never float or sink across hills.
   - `_ensure_bg_skirt()` generates a bottom-matched opaque `Polygon2D` skirt extending downward under opaque distant/midground textures so lifting parallax bands over steep hills never leaves sky gaps beneath them.
4. **Non-Blocking Asynchronous Zone Streaming (`*LocationManager.gd` + `_zone_textures_ready`):**
   - While driving, `_process()` calls `<mgr>.update_streaming(dist_m)` (`GujaratLocationManager`, `KeralaLocationManager`, `GoaLocationManager`, `RajasthanLocationManager`, `TamilNaduLocationManager`, `TelanganaLocationManager`), which uses `ResourceLoader.load_threaded_request()` ahead of the vehicle (`PRELOAD_LOOKAHEAD_M`: `80m–140m`) and evicts stale zones behind it.
   - `_zone_textures_ready()` waits without blocking the main thread (with a `1500 ms` safety fallback cap) before swapping zone visuals and displaying the HUD zone badge + toast announcement.
5. **Chunked Road, Soil & Scenery Helpers (`*TerrainHelper.gd`):**
   - Each state has a dedicated terrain helper (`GoaTerrainHelper`, `KeralaTerrainHelper`, `RajasthanTerrainHelper`, `GujaratTerrainHelper`, `TamilNaduTerrainHelper`, `TelanganaTerrainHelper`) providing spatial `4000 px` (`40 m`) road chunks (`process_mode` / visibility culled around camera X via `update_visible_chunks`), zone-accurate smooth soil strata (e.g., `TamilNaduTerrainHelper._build_h_colors` smooth per-vertex horizontal soil interpolation), multi-layered curbs/asphalt, and zone-varied regional buildings, shops, trees, and foreground foliage props.
6. **Unified Seeded Obstacle System (`IndianRoadObstacleDirector.gd` & `GoaObstacleDirector.gd`):**
   - Generates reproducible seeded hazards (`SPEED_BREAKER_SMALL`, `SPEED_BREAKER_MEDIUM`, `SMALL_STONE`, `MEDIUM_ROCK`, `ROCK_CLUSTER`, `POTHOLE_SMALL`, `POTHOLE_MEDIUM`, `FALLEN_BRANCH`, `SAND_DRIFT`, `GRAVEL_PATCH`, `ROADWORK_BARRICADE`, `TRAFFIC_CONE`).
   - Enforces safe exclusion spans (`get_bridge_spans` for Kanyakumari Glass Bridge, Goa Mollem bridge, Kerala Neriamangalam bridge), landmark clearances (`>= 1200 px`), waypoint clearances (`>= 1600 px`), min obstacle spacing, and places advance `IndianRoadSignBoard` warnings `42–55 m` ahead.
   - Reads exact surface height from `terrain.get_height_at(x)` across all 6 states so obstacles stay flush on the undulating highway.
7. **Landmark Discovery & Route Completion (`RoadsideLandmark.gd`, `LandmarkCatalogueData.gd`, `CheckpointV2.gd`, `FinishArchV2.gd`):**
   - Each of the 93 landmarks renders with road-ground anchoring (`_get_bottom_alpha_pad` + `is_offshore` water placement for offshore/lake monuments like Vivekananda Rock and Hussain Sagar Buddha Statue), highway identification signage, trigger zone detection, HUD notification card with cultural facts, coin reward, temporary auto-nitro lockout / slow-motion celebration focus, and persistent recording.
   - **Map & Finish Flow:** HUD includes a toggleable `RouteMapOverlay.tscn` (`_on_map_requested`/`_on_map_closed`) showing progress across waypoints. Reaching the destination arch spawns `FinishArchV2`, calls `SaveManager.record_run(session_distance_m, session_coins)`, unlocks/marks route completion via `RouteRegistry.complete_route`, and shows `RouteCompleteScreen.tscn`.
8. **Current Fuel & End-of-Run Behavior in Indian Roads:**
   - In `IndianRoadsControllerV2._process`: only **`goa` (`1.45/s`)**, **`kerala` (`1.25/s`)**, and **`rajasthan` (`1.20/s`)** actively burn fuel while `accelerate` is pressed; `tamil_nadu`, `gujarat`, and `telangana` currently consume `0.0/s`.
   - When fuel hits `0` or checkpoints reset, rollovers recover via `_on_vehicle_crashed()`, and stats persist on route completion (`_on_destination_reached`).

---

## G. Shared Pickups & Custom Shaders

- **Pickups (`scenes/pickups/`, `scripts/pickups/`):**
  - `Coin.tscn` (`Coin.gd`): 6-frame spinning animation, `VisibleOnScreenNotifier2D` optimization, O(1) `"game_manager"` group lookup, biome/route coins signal support.
  - `FuelPickup.tscn` (`FuelPickup.gd`): 6-frame animated jerrycan refilling vehicle tank.
  - `NitroPickup.tscn`: Restores boost bar charge.
- **Shaders (`scripts/shaders/`):**
  - `celestial_atmospheric_glow.gdshader` (Heaven glow)
  - `heat_distortion_shimmer.gdshader` (Hell shimmer)
  - `molten_lava_flow.gdshader` (Hell lava surface)
  - `screen_radial_mask.gdshader` (Biome portal transition wipe)
  - `soft_blob_shadow.gdshader` (Soft contact shadows)

---

## H. Quick File Reference Map

| Domain | Key Files |
|---|---|
| Core Boot & Save | `scripts/core/Main.gd`, `MainMenuController.gd`, `SaveManager.gd`, `FollowCamera.gd`, `SettingsMenuController.gd` |
| Vehicles & Garage | `scripts/vehicle/VehicleController.gd`, `VehicleRegistry.gd`, `scripts/modes/garage/VintageCarGarageController.gd`, `scripts/ui/GarageMenu.gd` |
| Endless Mode | `scripts/core/Game.gd`, `GameManager.gd`, `scripts/terrain/TerrainGenerator.gd`, `TerrainSegment.gd`, `scripts/progression/BiomeProgressionController.gd` |
| Survival Mode | `scripts/modes/survival/SurvivalController.gd`, `SurvivalDifficultyConfig.gd`, `SurvivalRewardProvider.gd`, `collectibles/SurvivalCollectibleSpawner.gd` |
| Indian Roads Core | `scripts/modes/indian_roads/IndianRoadsControllerV2.gd`, `IndianRoadsController.gd`, `IndianRoadTerrainV2.gd`, `StateSelectionController.gd`, `IndianRoadsHUD.gd` |
| Indian Roads Data | `scripts/modes/indian_roads/RouteRegistry.gd`, `RoadsideLandmarkRegistry.gd`, `LandmarkCatalogueData.gd` |
| State Zone Managers | `scripts/modes/indian_roads/{TamilNadu,Goa,Kerala,Rajasthan,Gujarat,Telangana}LocationManager.gd` |
| State Terrain Helpers | `scripts/modes/indian_roads/{TamilNadu,Goa,Kerala,Rajasthan,Gujarat,Telangana}TerrainHelper.gd`, `KanyakumariGlassBridge.gd` |
| State Weather & Envs | `scripts/modes/indian_roads/{TamilNadu,Goa,Kerala,Rajasthan,Gujarat,Telangana}WeatherController.gd`, `{Goa,Kerala,TamilNadu}LandmarkEnv.gd` |
| Obstacles & Signboards | `scripts/modes/indian_roads/IndianRoadObstacleDirector.gd`, `GoaObstacleDirector.gd`, `IndianRoadSignBoard.gd`, `RoadsideLandmark.gd`, `CheckpointV2.gd`, `FinishArchV2.gd` |
| Painterly Backdrop Assets | `assets/backgrounds/{gujarat,kerala,goa,rajasthan,tamil_nadu,telangana}/` (`sky/`, zone `dist_*` & `mid_*`, `landmarks/`, `props/`) |

---

## I. Verified Regression Test Suites (`tests/`)

Run headlessly with `godot --headless --path . -s <test_script>` — the following 7 suites all pass cleanly after the 6-state painterly upgrade:
- `tests/test_all_six_indian_roads_states.gd` — Verifies all 6 routes, textures, scene instantiation, vehicle spawn, and `6/6` StateSelection UI cards.
- `tests/test_all_landmarks_instantiation.gd` — Instantiates and validates all `93` registered roadside landmarks (`0` errors).
- `tests/test_zone_streaming_and_coins.gd` — Validates non-blocking async zone texture loading and O(1) coin lookup.
- `tests/test_road_chunk_seams.gd` — Validates collision chunk seam continuity across routes.
- `tests/test_indian_roads_obstacles_all_states.gd` — Validates seeded obstacles, bridge exclusion zones, warning signs, and vehicle traversal across all 6 states.
- `tests/test_goa_complete_upgrade.gd` — Validates Goa spatial chunk culling, forts/environments, and gantry checkpoints.
- `tests/test_game_loop.gd` — Verifies Phase 1 boot, acceleration physics driving, distance tracking, and restart loop.

*(Note: A few older legacy tests in `tests/` such as `test_endless_biomes.gd`, `test_tamil_nadu_statue_map_fix.gd`, `test_landmark_info_and_wheel_fix.gd`, and one check in `test_indian_roads_integration.gd` target superseded pre-upgrade scripts/asset counts.)*
