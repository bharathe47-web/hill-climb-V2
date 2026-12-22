# Indian Roadways Content Manifest — Play Asset Delivery Prep

**Project:** Hill Climb V2 (`/home/daniel/hill-climb-V2`)  
**Branch:** `garage-and-vehicle`  
**Date:** 2026-12-22  
**Status:** Asset layout separated & verified; **Play Asset Delivery NOT implemented yet** (per brief).

---

## Architecture Finding

All 6 regional identifiers in [RouteRegistry.gd](file:///home/daniel/hill-climb-V2/scripts/modes/indian_roads/RouteRegistry.gd) (`STATE_ORDER`: `tamil_nadu`, `goa`, `kerala`, `rajasthan`, `gujarat`, `telangana`) are **route configurations driving one shared runtime scene** (`res://scenes/modes/indian_roads/visual_upgrade_v2/IndianRoadsModeV2.tscn` + `IndianRoadsControllerV2.gd`), **not** 6 separate standalone scenes.

### `MainController` Direct Preload Dependency

- [Main.gd](file:///home/daniel/hill-climb-V2/scripts/core/Main.gd#L12):
  ```gdscript
  @export var default_indian_roads_scene: PackedScene = preload("res://scenes/modes/indian_roads/visual_upgrade_v2/IndianRoadsModeV2.tscn")
  ```
- `MainController.load_indian_roads()` (lines 152–169) directly instantiates `default_indian_roads_scene` and connects `return_to_main_menu_requested`.
- **No external script or scene outside `scripts/modes/indian_roads/`, `scenes/modes/indian_roads/`, and `resources/routes/` references any Indian Roadways texture directly** (`0` external hits).
- **Future PAD integration point:** Because `IndianRoadsControllerV2.gd` already loads per-state sky/background/location textures dynamically per `state_id` (and `IndianRoadTerrainV2._get_state_locations_base(state_id)` now maps each state to its exact pack folder), a future Download Manager only needs to gate `map_02`–`map_06` selection in `StateSelectionController.gd` behind an availability check (`AssetPackManager.is_pack_installed(pack_name)`) and mount the downloaded `.pck`/asset pack before launching that route.

---

## Content Pack Partition Table (Measured Sizes After Lossless Optimization)

| Tier / Future Pack | Folder Path | Assets (excl. `.import`) | Exact Size (bytes) | Size (MiB) | Included in Initial Install? |
|---|---|---:|---:|---:|---|
| **Common Roads & UI** | `assets/modes/indian_roadways/common/` | `71` | `3,455,410` | `3.30 MiB` | **YES (Base)** |
| **Common Music (shared)** | `assets/audio/indian_roads/music/` | `1` | `4,417,454` | `4.21 MiB` | **YES (Base)** |
| **Starter Map (`tamil_nadu`)** | `assets/modes/indian_roadways/maps/starter/tamil_nadu/` | `167` | `52,655,301` | `50.22 MiB` | **YES (Base)** |
| **Optional `map_02` (`goa`)** | `assets/modes/indian_roadways/maps/optional/map_02/` | `82` | `28,212,873` | `26.91 MiB` | **NO (On-Demand)** |
| **Optional `map_03` (`kerala`)** | `assets/modes/indian_roadways/maps/optional/map_03/` | `114` | `25,066,948` | `23.91 MiB` | **NO (On-Demand)** |
| **Optional `map_04` (`rajasthan`)** | `assets/modes/indian_roadways/maps/optional/map_04/` | `115` | `19,598,387` | `18.69 MiB` | **NO (On-Demand)** |
| **Optional `map_05` (`gujarat`)** | `assets/modes/indian_roadways/maps/optional/map_05/` | `71` | `27,456,689` | `26.18 MiB` | **NO (On-Demand)** |
| **Optional `map_06` (`telangana` / Hyderabad)** | `assets/modes/indian_roadways/maps/optional/map_06/` | `111` | `14,592,475` | `13.92 MiB` | **NO (On-Demand)** |

### Key Numbers
- **Initial Indian Roadways base footprint** (common + music + starter `tamil_nadu`): **`60,528,165` B (`57.72 MiB`)**
- **Optional 5 maps removable from base install via Play Asset Delivery:** **`114,927,372` B (`109.60 MiB`, `493` assets)**
- **Zero asset duplication** between `common/`, `starter/`, and `optional/map_02..06/`.

---

## Per-Map Scripts & Cross-Pack Caveat

### Must Remain in Base Installation
- Core runtime scenes: `scenes/modes/indian_roads/StateSelection.tscn`, `IndianRoadsHUD.tscn`, `RouteCompleteScreen.tscn`, `RouteMapOverlay.tscn`, `visual_upgrade_v2/{IndianRoadsModeV2,IndianRoadTerrainV2,CheckpointV2,FinishArchV2,LandmarkV2,RoadsideLandmark,KanyakumariGlassBridge}.tscn`, and `tn_landmarks/*.tscn` (starter).
- Common scripts: `IndianRoadsControllerV2.gd`, `IndianRoadTerrainV2.gd`, `RouteRegistry.gd`, `RoadsideLandmarkRegistry.gd`, `StateSelectionController.gd`, `IndianRoadsHUD.gd`, `BridgeChallengeSystem.gd`, `ObstacleConfigRegistry.gd`, `ObstacleRuntimeSystem.gd`, `RhythmRoadRenderer.gd`, `RainRoadFXHelper.gd`, `GroundContactShadowHelper.gd`, `StormEventController.gd`, `IndianRoadsAmbienceFX.gd`.
- Base game modes: Survival (`assets/modes/survival/`, `assets/environment/survival/`, `assets/obstacles/survival/`, `assets/survival/`), Endless (Normal/Heaven/Hell), Garage, all 19 Vehicles, UI, SFX.

### Cross-State Asset Reuse Discovered (Action Needed Before PAD Split)
- `test_physics_wheelie_clouds_hud.gd` confirms Tamil Nadu (`starter`) currently references:
  - `clouds_goa_day.png` (inside `optional/map_02/backgrounds/sky/`) for TN day clouds
  - `clouds_hyd_sunset.png` (inside `optional/map_06/backgrounds/sky/`) for TN evening clouds
- **Recommendation before implementing PAD:** Move those 2 shared cloud textures into `assets/modes/indian_roadways/common/` (or copy-free symlink/reference) so the starter `tamil_nadu` map has zero runtime dependency on `map_02` or `map_06` when those optional packs are not downloaded yet.
- Similarly, audit `IndianRoadTerrainV2.gd` and `TamilNaduWeatherController.gd` for any fallback references to optional packs before packaging separate `.pck` / PAD asset packs.

### Per-State Manager Scripts (Lightweight `.gd`, safe in base APK)
- `tamil_nadu` (Starter): `TamilNaduLocationManager.gd`, `TamilNaduTerrainHelper.gd`, `TamilNaduWeatherController.gd`, `TamilNaduLandmarkEnv.gd`, `TamilNaduLayeredLandmark.gd`
- `map_02` (`goa`): `GoaLocationManager.gd`, `GoaTerrainHelper.gd`, `GoaWeatherController.gd`, `GoaLandmarkEnv.gd`, `GoaObstacleDirector.gd`
- `map_03` (`kerala`): `KeralaLocationManager.gd`, `KeralaTerrainHelper.gd`, `KeralaWeatherController.gd`, `KeralaLandmarkEnv.gd`
- `map_04` (`rajasthan`): `RajasthanLocationManager.gd`, `RajasthanTerrainHelper.gd`, `RajasthanWeatherController.gd`
- `map_05` (`gujarat`): `GujaratLocationManager.gd`, `GujaratTerrainHelper.gd`, `GujaratWeatherController.gd`
- `map_06` (`telangana`): `TelanganaLocationManager.gd`, `TelanganaTerrainHelper.gd`, `TelanganaWeatherController.gd`
