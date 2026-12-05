# Hill Climb V2 — Complete A-to-Z Game Concept & Architecture Reference (for ChatGPT)

**Repository:** `/home/joel/Documents/game/main hill` (`https://github.com/bharathe47-web/hill-climb-V2.git`, branch `main` at commit `21b080f`)  
**Engine & Renderer:** Godot Engine `4.7.2.stable` — `Mobile` renderer (`gl_compatibility`), 2D landscape viewport `1280×720` (`canvas_items` stretch mode, `expand` aspect).  
**Purpose of this document:** Give ChatGPT (and any developer joining the project) a complete, factual, A-to-Z mental model of the entire game—how every scene, mode, physics system, UI, audio pipeline, save file, and test suite works in the current codebase, plus cross-cutting architectural gaps.

---

## A. High-Level Game Identity & Flow

**Hill Climb V2** is a 2D side-scrolling off-road physics driving game in the style of *Hill Climb Racing*, expanded into three distinct playable game modes and a vehicle showroom/garage:

```text
Boot: scenes/main/Main.tscn (scripts/core/Main.gd)
 └─▶ scenes/main/MainMenu.tscn (scripts/core/MainMenuController.gd)
       ├─ [Wooden Sign 1: Road Trip]     ──▶ Indian Roads Mode (V2)
       │     └─ scenes/modes/indian_roads/visual_upgrade_v2/IndianRoadsModeV2.tscn
       │           └─ State Selection Hub (6 Indian states) ─▶ Highway Drive Route
       ├─ [Wooden Sign 2: Survival Mode] ──▶ Difficulty Modal (Easy / Medium / Hard)
       │     └─ scenes/modes/survival/Survival.tscn
       ├─ [Wooden Sign 3: My Cars]       ──▶ Vintage Car Garage
       │     └─ scenes/modes/garage/VintageCarGarage.tscn
       ├─ [Wooden Sign 4: Start Drive]   ──▶ Endless Biome Run
       │     └─ scenes/game/Game.tscn
       ├─ [Top-Right Gear Icon]          ──▶ Settings Overlay (Music & SFX Sliders)
       │     └─ scenes/main/SettingsMenu.tscn
       └─ [Top-Left Exit Icon]           ──▶ Quit Application
```

*(Note: `scenes/ui/GarageMenu.tscn` + `scripts/ui/GarageMenu.gd` is connected in `Main.gd` via `open_garage_requested`, but `MainMenuController.gd` declares the signal without ever emitting it—the "My Cars" sign routes to `VintageCarGarage.tscn` instead.)*

---

## B. Controls & Input Mapping (`project.godot`)

| Action Name | Keyboard Bindings | Touch HUD Control | Gameplay Function |
|---|---|---|---|
| `accelerate` | `D`, `Right Arrow` | Right Pedal (`GasButton`) | Forward wheel torque, engine audio pitch/volume, fuel drain |
| `brake_reverse` | `A`, `Left Arrow` | Left Pedal (`BrakeButton`) | Reverse wheel torque / braking |
| `tilt_left` | `Q`, `W`, `Left Arrow` | *(combined on left/pitch)* | Counter-clockwise chassis pitch torque in air / wheelie balance |
| `tilt_right` | `E`, `S`, `Right Arrow` | *(combined on right/pitch)* | Clockwise chassis pitch torque in air |
| `nitro` | `Space`, `Shift` | Boost Button (`NitroButton`) | Burns nitro energy for forward thrust multiplier |
| `pause` | `Escape`, `P` | HUD Pause button | Opens `PauseMenu.tscn` and pauses `SceneTree` |
| `restart` | `R` | Pause/Results Retry | Quick-restarts the active run |

---

## C. Core Infrastructure (`scripts/core/`)

### 1. Root Scene Switcher — `Main.gd`
- Manages fullscreen overlay/scene transitions by freeing the active child scene under `Main` and instantiating the target `PackedScene` (`MainMenu`, `Game`, `Survival`, `VintageCarGarage`, `IndianRoadsModeV2`, `GarageMenu`).
- Opens `SettingsMenu` additively without destroying `MainMenu`.
- Applies persisted `music_volume` and `sfx_volume` from `SaveManager` onto Godot's `AudioServer` buses (`Music`, `SFX`, falling back from `default_bus_layout.tres`) at boot.

### 2. Main Menu — `MainMenuController.gd` & `scenes/main/MainMenu.tscn`
- Designed on a `1920×1080` reference stage with drifting animated clouds (`HomeCloudSystem.gd`), ambient wind (`HomeWindController.gd`), hanging swinging wooden signboards (`HomeSignboard.gd`, `HomeSignChains.gd`), an idle background vehicle showcase (`HomeVehicleShowcase.gd`), and looping `MenuMusicPlayer` (`assets/audio/music/interface_menu_music.mp3`).
- Displays persistent coins and best distance from `SaveManager`.

### 3. Persistent Save System — `SaveManager.gd`
- Static API saving JSON to `user://savegame.json` (`DEFAULT_SAVE_PATH`).
- **Default Data Schema (`DEFAULT_SAVE_DATA`, lines 9–36):**
  ```json
  {
    "coins": 0,
    "best_distance": 0.0,
    "best_score": 0,
    "selected_vehicle": "blue_flame_truck",
    "music_volume": 1.0,
    "sfx_volume": 1.0,
    "unlocked_vehicles": ["blue_flame_truck"],
    "unlocked_routes": ["tamil_nadu", "goa", "kerala", "rajasthan", "gujarat", "telangana"],
    "route_progress": {},
    "discovered_landmarks": [],
    "total_runs": 0,
    "vehicle_upgrades": {
      "blue_flame_truck": {"engine": 1, "tires": 1, "suspension": 1, "fuel_tank": 1, "nitro": 1}
    }
  }
  ```
- **Migration Note:** `load_game()` (`SaveManager.gd:64-76`) forcibly merges all 6 states in `DEFAULT_SAVE_DATA["unlocked_routes"]` into any existing save file so all 6 Indian states remain unlocked regardless of older sequential-lock saves.
- **Reward Tracking:** `SaveManager.record_run(distance, coins)` updates `best_distance` if beaten, adds `coins`, and increments `total_runs`.

### 4. Camera System — `FollowCamera.gd`
- Attached to the active vehicle in driving modes.
- **Actual configured zoom:** `base_zoom = 1.2` (plus dynamic speed zoom-out up to `max_zoom_out = 0.085` and nitro zoom punch).
- Supports directional lead-ahead smoothing, realm vertical offsets/ambient float (used by Heaven/Hell biomes in Endless mode), and decaying crash/landing screen shake (`trauma`).

### 5. Settings & Audio Buses — `SettingsMenuController.gd`
- `default_bus_layout.tres` defines `Master`, `Music`, and `SFX`.
- Settings sliders update `AudioServer` bus linear volume in real time and save normalized `0.0–1.0` levels into `SaveManager`.

---

## D. Vehicle Fleet, Physics & Stunt Mechanics (`scripts/vehicle/`)

### 1. Vehicle Catalog (`VehicleRegistry.gd`)
| Vehicle ID | Display Name | Unlock Cost | Mass | Scene Path |
|---|---|---|---|---|
| `blue_flame_truck` | Blue Flame Truck | `0` (Default) | `10.0` | `scenes/vehicle/BlueFlameTruck.tscn` |
| `orc_racer` | Orc Racer | `350` | `7.5` | `scenes/vehicle/OrcRacer.tscn` |
| `trophy_truck` | Trophy Truck | `500` | `9.0` | `scenes/vehicle/TrophyTruck.tscn` |
| `dune_buggy` | Electric Dune Buggy | `450` | `6.0` | `scenes/vehicle/DuneBuggy.tscn` |

- `UPGRADE_COSTS` in `VehicleRegistry.get_upgrade_cost(current_level)`: Level 1→2 = `50`, 2→3 = `120`, 3→4 = `250`, 4→5 = `500` coins (5 categories: `engine`, `tires`, `suspension`, `fuel_tank`, `nitro`).

### 2. Physics Architecture (`VehicleController.gd`)
- **Chassis:** `RigidBody2D` + dual wheel `RigidBody2D`s attached via **`PinJoint2D`** constraints (`softness` configured by `base_suspension_softness = 0.01`, clamped to `[0.003, 0.01]` as `suspension_level` increases).
- **Tyre Detachment Prevention:** `_enforce_wheel_attachment_safety()` (`VehicleController.gd:733`) clamps physical wheel centers strictly within `2.5 px` of their anchor joints even under heavy landing impacts or Nitro surges.
- **Visual Suspension Decoupling:** `_update_wheel_visuals()` animates visual wheel/spring offsets purely on sprites without loosening the physics joints.
- **Nitro System:** `set_nitro_active(active)` (`L294`) checks `nitro_enabled and is_active and action_pressed and current_nitro > 0.0` (requiring `>= nitro_min_activation_energy` to start). Boost multiplies `max_wheel_speed` by `nitro_max_speed_multiplier` (`L634`) and pitches/stabilizes the vehicle.
- **Fuel:** `fuel` / `max_fuel` (`100.0` base), refilled by `FuelPickup`, depleted externally per-mode (`GameManager` in Endless, `SurvivalController` in Survival, `IndianRoadsControllerV2` in specific Indian states).
- **Stunts & Feedback:** Tracks airtime, wheelie duration, frontflips, backflips, landing dust (`LandingDustEffect`), and dynamic chassis ground shadow (`GroundContactShadow`).

### 3. Garage Disconnect (Systemic Game Gap)
- **Two Separate Garage Scenes Exist:**
  1. **`VintageCarGarage.tscn` (`VintageCarGarageController.gd`)** — Launched by clicking **My Cars** (`GarageSign`) on the Main Menu. Displays all 4 vehicles in an industrial brick showroom with free selection (`SaveManager.set_selected_vehicle(id)`), currency display, trophy/leaderboard/share buttons, and static UI rating bars. **It has NO coin purchase gate and NO upgrade shop.**
  2. **`GarageMenu.tscn` (`GarageMenu.gd`)** — Implements coin unlocking and 1–5 level upgrades via `VehicleRegistry.get_upgrade_cost`, persisted to `SaveManager.get_upgrade_level` / `upgrade_vehicle`. **It is unreachable from the Main Menu** (`MainMenuController` never emits `open_garage_requested`).
- **Upgrades Are Not Applied on Spawn:** Neither `Game.gd`, `SurvivalController.gd`, nor `IndianRoadsController.gd` reads `SaveManager.get_upgrade_level()` into `VehicleController.engine_level` / `tires_level` / `suspension_level` / `fuel_tank_level` / `nitro_level` when spawning the player's car.

---

## E. Mode 1 — Endless Mode (`scenes/game/Game.tscn` + `scripts/core/Game.gd`)

- **Game Manager (`GameManager.gd`):** Runs the `READY -> PLAYING -> PAUSED -> FINISHED` state machine, drains fuel at `fuel_drain_rate = 4.0/sec` whenever `accelerate` is held (`L25, L65`), tracks meters (`100 px = 1 m` via `PIXELS_PER_METER`), coins, stunts, and triggers `SaveManager.record_run()` on game over.
- **Procedural Terrain (`TerrainGenerator.gd` + `TerrainSegment.gd`):**
  - Pooled, recycled `StaticBody2D` chunks featuring `FLAT`, `GENTLE_HILLS`, `STEEP_CLIMB`, `VALLEY_DIP`, `JUMP_RAMP`, `ROLLING_WAVES`, `PLATEAU_DROP`, `BUMPY_WASHBOARD`, `DOUBLE_CREST`, plus transition ramps (`RAMP_NORMAL_TO_HEAVEN`, `RAMP_HEAVEN_TO_NORMAL`, `RAMP_NORMAL_TO_HELL`, `RAMP_HELL_TO_NORMAL`).
  - Also contains optional `BranchingEncounter.gd` geometry (upper Heaven launch deck vs lower Hell basin).
- **Recurring 900m Biome Cycle (`BiomeProgressionController.gd`, `WorldCycleSchedule.gd`, `BiomeEnvironmentHost.gd`):**
  - `0–300m`: **Normal Land** (`normal.mp3` + `countryside_wind_ambience.wav`).
  - `300–600m`: **Heaven** (entered via `HeavenPortal.tscn`, elevated luminous clouds, drifting wildlife `HeavenDove.tscn`, ambient boost/glow).
  - `600–900m`: **Hell** (entered via `HellPortal.tscn`, crimson skies, falling ash/cinders, `molten_lava_flow.gdshader`, heat shimmer, basalt aesthetics).
  - `900m+`: Loops via `ReturnPortal.tscn`. `BiomeEnvironmentHost` uses dual crossfading `AudioStreamPlayer` pairs (`MusicPlayerA/B`, `AmbiencePlayerA/B`) plus radial flash shader transitions (`screen_radial_mask.gdshader`).
- **HUD & Game Over:** Uses `game_hud.tscn`, `PauseMenu.tscn`, and `ResultsScreen.tscn` styled with `WoodenGameOverSkin.gd`. End conditions are **Out of Fuel** (after vehicle comes to rest) or **Driver Head/Rollover Crash**. Includes an 8-phase clean `execute_restart_transaction()` (`Game.gd`).

---

## F. Mode 2 — Survival Mode (`scenes/modes/survival/Survival.tscn` + `SurvivalController.gd`)

- **Concept:** Endless apocalypse/hazard endurance mode played in a ruined urban environment (`DestroyedCityEnvironment.gd`) with falling overhead hazards and road potholes.
- **Difficulty Selector (`SurvivalDifficultyMenu.tscn` + `SurvivalDifficultyConfig.gd`):**
  - **Easy:** Bouncing/rolling Indian street food obstacles (`samosa`, `idli`, `dosa`, `vada`, `coconut`, `jalebi`, `murukku`, `pani_puri` in `scenes/modes/survival/obstacles/`) with ground warning rings (`obstacle_warning.tscn` + `ground_shadow.tscn`).
  - **Medium:** Food obstacles + unburned falling asteroids (`unburned_asteroid_obstacle.tscn`, no warning ring).
  - **Hard:** Food obstacles + burning/flaming asteroids (`burning_asteroid_obstacle.tscn` + `landing_burst.tscn`) + road potholes (`pothole_hazard.tscn`).
- **3-Heart Lives & Recovery System:** Starts with 3 hearts. Hitting a hazard or rolling over deducts 1 life with multi-body debouncing and recovers/rights the vehicle while keeping play moving. When lives hit 0, offers a single-per-run Rewarded Ad extra life (`SurvivalRewardProvider.gd`) before Game Over.
- **Fuel Tuning:** `SurvivalController` scales fuel burn by `0.6` (`2.4/s`) and spawns `survival_coin.tscn` and `survival_fuel_can.tscn` via `SurvivalCollectibleSpawner.gd`, using dedicated per-difficulty MP3 music and a 4-player SFX pool.

---

## G. Mode 3 — Indian Roads Mode (`scenes/modes/indian_roads/visual_upgrade_v2/IndianRoadsModeV2.tscn`)

*(Full technical breakdown and edit plan in [INDIAN_MAP_ANALYSIS_AND_EDIT_GUIDE_FOR_GPT.md](file:///home/joel/Documents/game/main%20hill/INDIAN_MAP_ANALYSIS_AND_EDIT_GUIDE_FOR_GPT.md).)*

- **Concept:** Curated point-to-point regional highway tours across **6 Indian states** (currently **all 6 unlocked** in `RouteRegistry` and `SaveManager`):
  1. **Tamil Nadu** (`tamil_nadu`): Kanyakumari → Chennai (`1200m`, 13 waypoints, 22 roadside landmarks, interactive Kanyakumari Glass Bridge over ocean).
  2. **Goa** (`goa`): North Goa → South Goa (`1200m`, 5 waypoints, 13 roadside landmarks, Mollem forest stream bridge).
  3. **Kerala** (`kerala`): Kochi → Munnar (`1800m`, 5 waypoints, 16 roadside landmarks, Neriamangalam arch bridge & winding Western Ghats hill climb).
  4. **Rajasthan** (`rajasthan`): Jaipur → Jaisalmer (`1200m`, 5 waypoints, 16 roadside landmarks, Thar dunes & forts).
  5. **Gujarat** (`gujarat`): Ahmedabad → Rann of Kutch (`1150m`, 5 waypoints, 5 roadside landmarks — **legacy v1/v2 fallback implementation, behind the other 5 states**).
  6. **Telangana** (`telangana`): Hyderabad → Golconda Fort (`1000m`, 5 waypoints, 15 roadside landmarks).
- **World Scale:** `100 px = 1.0 m` (`IndianRoadTerrainV2.gd`).
- **Key Features:** Interactive 2D India map state selector (`StateSelectionController.gd`), zone-by-zone asynchronous parallax sky/distant/midground streaming, road-anchored skirts (`_layout_background_to_road`), speed-breakers & potholes, coins/fuel/nitro pickups, discovery-zone auto-nitro lockout + slow-motion celebration + bottom Cultural Landmark Card (`LandmarkCatalogueData.gd` + `IndianRoadsHUD.tscn`), live 2D Route Map overlay (`RouteMapOverlay.gd`), and Route Completion screen (`RouteCompleteScreen.gd`).

---

## H. Shared Pickups & Shaders

### 1. Pickups (`scenes/pickups/`, `scripts/pickups/`)
- `Coin.gd` (`Coin.tscn`): Uses 6-frame rotating sprite sheet (`coin_rotate_01.png`–`06.png`), `VisibleOnScreenNotifier2D` culling, O(1) `"game_manager"` group lookup, biome tinting.
- `FuelPickup.gd` (`FuelPickup.tscn`): 6-frame animated fuel can (`fuel_frame_01.png`–`06.png`), refills tank, supports Endless/Survival/Indian Roads pickup signals.
- `NitroPickup.tscn`: Restores boost gauge (`nitro` energy).

### 2. Custom Shaders (`scripts/shaders/`)
1. `celestial_atmospheric_glow.gdshader` — Heaven radial glow overlay.
2. `heat_distortion_shimmer.gdshader` — Hell thermal shimmer wave.
3. `molten_lava_flow.gdshader` — Animated magma texture flow in Hell biome.
4. `screen_radial_mask.gdshader` — Fullscreen portal transition wipe in `BiomeEnvironmentHost`.
5. `soft_blob_shadow.gdshader` — Soft oval vehicle/obstacle contact shadows.

---

## I. Cross-Game Architectural Drawbacks (Whole Project)

1. **Garage & Upgrades Dead Code:** `VintageCarGarage` replaces `GarageMenu` on Main Menu (`open_garage_requested` never emitted), locking out coin unlocks and making all 5 upgrade categories (`engine`, `tires`, `suspension`, `fuel_tank`, `nitro`) unreachable and unapplied on spawn.
2. **Endless `best_distance` Polluted by Indian Roads:** `IndianRoadsController._on_destination_reached` (`L364`) calls `SaveManager.record_run(session_distance_m, session_coins)`, writing highway route length into global `best_distance` while saving nothing if the player pauses/quits mid-route.
3. **Inconsistent Fuel Rules Across Modes:** Endless drains `4.0/s` (ends on empty); Survival drains `2.4/s`; Indian Roads drains `1.20–1.45/s` in Goa/Kerala/Rajasthan **only**, `0.0/s` in TN/TG/GJ, and never ends the run or triggers rescue when fuel hits `0`.
4. **Outdated / Broken Test Scripts in `tests/`:** `tests/test_endless_biomes.gd` fails to parse (`TerrainSegment.BiomeType` removed); `tests/test_tamil_nadu_statue_map_fix.gd` and `tests/test_landmark_info_and_wheel_fix.gd` fail assertions written against an earlier 44-landmark / 6-stop / 1000px asset build; `tests/test_indian_roads_integration.gd` passes `54/55` due to an outdated path check on Madurai's texture.
5. **Legacy Unused V1 Indian Roads Scenes/Scripts Still Ship:** `Checkpoint.tscn/.gd`, `FinishArch.tscn/.gd`, `Landmark.tscn/.gd`, `IndianRoadTerrain.tscn/.gd`, and `IndianRoadsController.gd` (as standalone scene) have been superseded by `visual_upgrade_v2/*` (`IndianRoadTerrainV2`, `IndianRoadsControllerV2` extends `IndianRoadsController`).
