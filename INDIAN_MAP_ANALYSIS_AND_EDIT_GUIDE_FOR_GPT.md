# Indian Roads Map — Deep Technical Analysis, Drawbacks & Edit Guide (for ChatGPT)

**Repo:** `/home/joel/Documents/game/main hill` (`origin/main` at `21b080f`)  
**Engine:** Godot `4.7.2.stable` (`Mobile` renderer, `1280×720` viewport, `100 px = 1.0 m`)  
**Owner Scope:** **Indian Roads Mode** (`IndianRoadsModeV2` — 6-State India Highway Tour, state selector map, state terrains, zones, landmarks, bridges, HUD, route map, and completion flow).

This document is the factual engineering audit of the Indian Map as currently implemented in code and assets, followed by a prioritized list of verified **drawbacks/bugs to fix** and an **area-by-area edit playbook** for reshaping and upgrading the Indian map.

---

## 1. Architecture of Indian Roads Mode (Current V2 Pipeline)

```text
StateSelection.tscn (StateSelectionController.gd)
 └─ selects state_id -> loads RouteData (RouteRegistry.gd + resources/routes/)
      └─▶ IndianRoadsModeV2.tscn (IndianRoadsControllerV2.gd extends IndianRoadsController.gd)
            ├─ ParallaxBackground (sky 1920×720, clouds 1920×230, distant 1920×440, mid 1920×420)
            │    └─ Road-anchored height + solid bottom skirts: _layout_background_to_road()
            ├─ IndianRoadTerrainV2.tscn (IndianRoadTerrainV2.gd)
            │    ├─ State LocationManagers (async zone texture preloading & zone bounds)
            │    ├─ State TerrainHelpers (chunked road draws, bridges, props, hazards)
            │    ├─ RoadsideLandmarkRegistry.gd (87 roadside monuments/landmarks)
            │    ├─ CheckpointV2.tscn / LandmarkV2.tscn / FinishArchV2.tscn
            │    └─ KanyakumariGlassBridge.tscn (TN 25m–85m special deck)
            ├─ VehicleController instance (from VehicleRegistry, FollowCamera zoom=1.2)
            └─ HUD / Overlays:
                 ├─ IndianRoadsHUD.tscn (IndianRoadsHUD.gd + LandmarkCatalogueData.gd)
                 ├─ RouteMapOverlay.tscn (RouteMapOverlay.gd)
                 ├─ PauseMenu.tscn (PauseMenuController.gd + _IndianPauseBridge)
                 └─ RouteCompleteScreen.tscn (RouteCompleteScreen.gd)
```

### Core Scripts & Assets
- **Controllers:** [IndianRoadsController.gd](file:///home/joel/Documents/game/main%20hill/scripts/modes/indian_roads/IndianRoadsController.gd) (base state machine, pickup/waypoint events, nitro-lock in discovery zone, pause bridge), [IndianRoadsControllerV2.gd](file:///home/joel/Documents/game/main%20hill/scripts/modes/indian_roads/IndianRoadsControllerV2.gd) (state streaming, zone crossfades, camera skirt anchoring, partial fuel drain).
- **Registries & Data:** [RouteRegistry.gd](file:///home/joel/Documents/game/main%20hill/scripts/modes/indian_roads/RouteRegistry.gd), [RoadsideLandmarkRegistry.gd](file:///home/joel/Documents/game/main%20hill/scripts/modes/indian_roads/RoadsideLandmarkRegistry.gd) (`87` entries), [LandmarkCatalogueData.gd](file:///home/joel/Documents/game/main%20hill/scripts/modes/indian_roads/LandmarkCatalogueData.gd) (`127` entries), [RouteData.gd](file:///home/joel/Documents/game/main%20hill/resources/routes/RouteData.gd), [WaypointData.gd](file:///home/joel/Documents/game/main%20hill/resources/routes/WaypointData.gd).
- **State Helpers & Location Managers:**
  - Tamil Nadu: [TamilNaduLocationManager.gd](file:///home/joel/Documents/game/main%20hill/scripts/modes/indian_roads/TamilNaduLocationManager.gd), [TamilNaduTerrainHelper.gd](file:///home/joel/Documents/game/main%20hill/scripts/modes/indian_roads/TamilNaduTerrainHelper.gd), [KanyakumariGlassBridge.gd](file:///home/joel/Documents/game/main%20hill/scripts/modes/indian_roads/KanyakumariGlassBridge.gd)
  - Goa: [GoaTerrainHelper.gd](file:///home/joel/Documents/game/main%20hill/scripts/modes/indian_roads/GoaTerrainHelper.gd) (no separate `GoaLocationManager.gd`; zone logic lives directly in `IndianRoadsControllerV2.gd:515-626`)
  - Kerala: [KeralaLocationManager.gd](file:///home/joel/Documents/game/main%20hill/scripts/modes/indian_roads/KeralaLocationManager.gd), [KeralaTerrainHelper.gd](file:///home/joel/Documents/game/main%20hill/scripts/modes/indian_roads/KeralaTerrainHelper.gd)
  - Rajasthan: [RajasthanLocationManager.gd](file:///home/joel/Documents/game/main%20hill/scripts/modes/indian_roads/RajasthanLocationManager.gd), [RajasthanTerrainHelper.gd](file:///home/joel/Documents/game/main%20hill/scripts/modes/indian_roads/RajasthanTerrainHelper.gd)
  - Telangana: [TelanganaLocationManager.gd](file:///home/joel/Documents/game/main%20hill/scripts/modes/indian_roads/TelanganaLocationManager.gd), [TelanganaTerrainHelper.gd](file:///home/joel/Documents/game/main%20hill/scripts/modes/indian_roads/TelanganaTerrainHelper.gd)
  - Gujarat: **No `GujaratLocationManager.gd` and no `GujaratTerrainHelper.gd`** — handled only by generic fallback paths in `IndianRoadTerrainV2.gd`.

---

## 2. Six-State Comparison Matrix (Verified Current State)

| State (`state_id`) | Route (`RouteRegistry.gd`) | Length | Waypoints (`START` / `LANDMARK` / `CHECKPOINT` / `DEST`) | Roadside Landmarks (`RLR`) | Completion Reward | `v3/parallax` Layers | Spatial Chunking (`TerrainV2` + Helper) | Extra Fuel Drain Rate (`ControllerV2`) | Special Bridge / Feature |
|---|---|---|---|---|---|---|---|---|---|
| **Tamil Nadu** (`tamil_nadu`) | Kanyakumari → Chennai | `1200 m` | `13` (`1 / 6 / 5 / 1`) | `22` | `500` coins | `3` skies, `6` dist, `6` mid, `1` cloud | Road + Prop chunks *(props missing `PROCESS_MODE_DISABLED`)* | `0.0 /s` **(None)** | Kanyakumari Glass Bridge (`25–85m`), `tn_12` only `is_toll_plaza=true` |
| **Goa** (`goa`) | North Goa → South Goa | `1200 m` | `5` (`1 / 0 / 3 / 1`) | `13` | `600` coins | `1` sky, `4` dist, `4` mid, `1` cloud | Draw chunks only; **no prop chunking** | `1.45 /s` | Mollem Forest Stream Bridge (`748–782m`), sync preload of 10 PNGs |
| **Kerala** (`kerala`) | Kochi → Munnar | `1800 m` | `5` (`1 / 0 / 3 / 1`) | `16` | `900` coins | `2` skies, `9` dist, `9` mid, `1` cloud | Collision + Draw + Prop chunks | `1.25 /s` | Neriamangalam Arch Bridge & Ghats mountain climb |
| **Rajasthan** (`rajasthan`) | Jaipur → Jaisalmer | `1200 m` | `5` (`1 / 0 / 3 / 1`) | `16` | `800` coins | `4` skies, `5` dist, `5` mid, `1` cloud | Collision + Draw + Prop chunks | `1.20 /s` | Desert dunes & Pushkar Ghats zones |
| **Telangana** (`telangana`) | Hyderabad → Golconda Fort, Hyderabad | `1000 m` | `5` (`1 / 2 / 1 / 1`) | `15` | `1000` coins | `3` skies, `5` dist, `5` mid, `1` cloud | Collision + Draw + Prop chunks | `0.0 /s` **(None)** | Tank Bund / Hussain Sagar crossing |
| **Gujarat** (`gujarat`) | Ahmedabad → White Desert Rann of Kutch | `1150 m` | `5` (`1 / 2 / 1 / 1`) | **`5`** | `900` coins | **NONE** (uses legacy `backgrounds/*.png`) | **NONE** (monolithic fallback terrain) | `0.0 /s` **(None)** | Generic fallback road, zero custom helper, missing all catalogue cards |

---

## 3. Verified Drawbacks, Bugs & Errors to Fix

### A. Critical Cross-State & System Bugs

| ID | Severity | File & Exact Lines | Verified Bug / Drawback | Impact on Player / Game |
|---|---|---|---|---|
| **ERR-01** | **HIGH** | [IndianRoadsControllerV2.gd:305-310](file:///home/joel/Documents/game/main%20hill/scripts/modes/indian_roads/IndianRoadsControllerV2.gd#L305-L310) | Fuel drain only runs when `state_id in ["goa", "kerala", "rajasthan"]` (`1.45`, `1.25`, `1.20`), and no game-over / out-of-fuel check exists anywhere in Indian Roads. | Tamil Nadu, Telangana, and Gujarat consume **zero fuel**. Even in Goa/Kerala/Rajasthan, running out of fuel leaves the car stalled with no rescue/fail popup. |
| **ERR-02** | **HIGH** | [IndianRoadsController.gd:254-262](file:///home/joel/Documents/game/main%20hill/scripts/modes/indian_roads/IndianRoadsController.gd#L254-L262) & [IndianRoadsHUD.gd](file:///home/joel/Documents/game/main%20hill/scripts/modes/indian_roads/IndianRoadsHUD.gd) | Inside landmark discovery zones, `_process` calls `active_vehicle.set_nitro_active(false)` without disabling `active_vehicle.nitro_enabled`, and unconditionally sets `%NitroButton.modulate = Color(1,1,1,1)` every frame outside zones. | (1) Keyboard `Space`/`Shift` still fires nitro inside discovery zones (`VehicleController.gd:302` re-enables it if pressed). (2) Every frame overwrites HUD's dimmed low-nitro state. |
| **ERR-03** | **HIGH** | [IndianRoadsController.gd:335-350](file:///home/joel/Documents/game/main%20hill/scripts/modes/indian_roads/IndianRoadsController.gd#L335-L350) | `_on_landmark_reached` does not ignore placeholder title `"Historical Landmark"`, and `_mark_waypoint_reached` auto-clears any `RouteRegistry` waypoint within `±35.0 m` (`absf(wp.distance_m - target_dist) <= 35.0`). | Combined with overlapping `RoadsideLandmark` and `RouteRegistry` stops at the same meter mark, players get **double discovery triggers, double toasts, double coin payouts, and premature waypoint checkmarks** up to 35m away. |
| **ERR-04** | **HIGH** | [PauseMenuController.gd:73-78](file:///home/joel/Documents/game/main%20hill/scripts/ui/PauseMenuController.gd#L73-L78) & [IndianRoadsController.gd:79-86, 456-477](file:///home/joel/Documents/game/main%20hill/scripts/modes/indian_roads/IndianRoadsController.gd#L79-L86) | Pressing Retry in PauseMenu triggers **both** `_IndianPauseBridge.restart_run()` (calling `_ctrl._on_restart_from_pause()`) AND `PauseMenu.restart_pressed` (connected to `_ctrl._on_restart_from_pause()`). | Every Retry from Pause rebuilds the entire terrain/checkpoints/vehicle **twice** in one frame. |
| **ERR-05** | **HIGH** | [IndianRoadsController.gd:364](file:///home/joel/Documents/game/main%20hill/scripts/modes/indian_roads/IndianRoadsController.gd#L364) & [SaveManager.gd:21, 149-165, 269-278](file:///home/joel/Documents/game/main%20hill/scripts/core/SaveManager.gd#L21) | (1) `SaveManager.record_run(session_distance_m, session_coins)` is only called in `_on_destination_reached` (never on quit/restart/pause-to-menu), and writes route distance into global Endless `best_distance`. (2) `SaveManager.discovered_landmarks` and `route_progress` are never updated during Indian Roads gameplay. | Quitting before the finish arch loses **all coins collected**; completing Kerala (1800m) overwrites Endless highscore; Landmark encyclopedia progress is never saved. |
| **ERR-06** | **MED** | [StateSelectionController.gd:13-20, 91-95](file:///home/joel/Documents/game/main%20hill/scripts/modes/indian_roads/StateSelectionController.gd#L13-L20) | State map pins use hardcoded `Vector2(76,72)..(142,212)` pixel offsets inside `MapTextureRect` (`720×800` `india_map_states.png` set to `KEEP_ASPECT_CENTERED`), unlike `RouteMapOverlay` which computes exact aspect-fitted rect. | Pin coordinates drift across resolutions/aspect ratios (`1280×720` vs wide/mobile screens). Also, all sequential unlock UI code (`r.is_unlocked`) is dead code because all 6 states are pre-unlocked. |
| **ERR-07** | **MED** | [IndianRoadTerrainV2.gd:1251-1263](file:///home/joel/Documents/game/main%20hill/scripts/modes/indian_roads/IndianRoadTerrainV2.gd#L1251-L1263) & [CheckpointV2.gd](file:///home/joel/Documents/game/main%20hill/scripts/modes/indian_roads/CheckpointV2.gd) | Speed breakers & potholes have negligible physics effect (`3–6 px` terrain ripple, no damage/speed penalty), and `is_toll_plaza` (`tn_12_chengalpattu` only) displays `"STOP & TOLL"` visually with **no actual stopping/payment mechanic**. | Highway obstacles and toll booths feel purely decorative rather than engaging driving hazards/stops. |
| **ERR-08** | **MED** | [IndianRoadsControllerV2.gd](file:///home/joel/Documents/game/main%20hill/scripts/modes/indian_roads/IndianRoadsControllerV2.gd) & `assets/audio/indian_roads/` | All 6 states share a **single music file** (`hitslab-indian-indian-music-634358.mp3`) with **no regional ambience** (coastal ocean, forest rain, desert wind, city traffic) and **no weather shaders/particles** (snow/rain/heat shimmer).Tween swaps in zone transitions (`twp`) don't kill prior tweens. | Audio palette becomes repetitive across states; rapid driving across short zone transitions can race tween callbacks. |

---

### B. Gujarat (`gujarat`) — Largest Unfinished Map Area

Gujarat is currently stuck on the pre-v3 generic fallback path:
1. **Zero Custom Helper / LocationManager / Chunking:** `IndianRoadTerrainV2.gd` (`L96-100`, `L214-220`, `L774-802`, `L1161-1174`) omits `gujarat` from collision chunking, prop spawning helpers, custom road rendering, and zone transitions.
2. **Missing `v3/parallax/` Pipeline:** Uses only 3 root images (`gujarat_sky_pale_azure.png`, `gujarat_saurashtra_savanna_midground.png`, `gujarat_great_rann_white_salt.png` — all `1920×720`, missing `1920×230` clouds and `1920×440`/`1920×420` per-zone layered backdrops).
3. **Only 5 Roadside Landmarks + Unused Flamingo Vector:** Only `LOC-GJ-01` (`100m`), `LOC-GJ-02` (`220m`), `LOC-GJ-07` (`450m`), `LOC-GJ-11` (`750m`), `LOC-GJ-16` (`1020m`) exist in `RoadsideLandmarkRegistry.gd`, while [great_rann_flamingos_vector.png](file:///home/joel/Documents/game/main%20hill/assets/indian_locations/gujarat/landmarks/great_rann_flamingos_vector.png) and [white_desert_rann_kutch.png](file:///home/joel/Documents/game/main%20hill/assets/indian_locations/gujarat/white_desert_rann_kutch.png) sit unused by `RoadsideLandmarkRegistry`/`RouteRegistry`.
4. **ALL 5 Waypoint IDs Missing from `LandmarkCatalogueData.gd`:** `guj_start`, `guj_somnath` (`300m` — labeled "Saurashtra Highway Dhaba"), `guj_kutch_cp` (`600m`), `guj_salt_plain` (`880m` — Flamingo Sanctuary Pass), and `guj_destination` (`1150m`) have **zero catalogue entries** -> hitting `300m` or `880m` displays fallback `"HISTORICAL LANDMARK — Indian Highway"`.
5. **Broken Real-World Geography Order:** Current sequence goes Ahmedabad (`100m–220m`) → Modhera (`450m`, North Gujarat) → Kutch Border Gate (`600m`) → **Somnath Temple (`750m` — actually South Saurashtra coast!)** → Flamingo Pass (`880m`) → **Statue of Unity (`1020m` — actually Kevadia/Narmada in eastern Gujarat!)** → White Desert Rann of Kutch (`1150m`).
6. **Severe Floating PNGs in Gujarat:** `LOC-GJ-01` floats `15.0 px`, `LOC-GJ-02` floats `13.3 px`, `LOC-GJ-16` floats `12.3 px`, `LOC-GJ-07` floats `7.4 px`.

---

### C. Tamil Nadu (`tamil_nadu`) — Specific Bugs & Misalignments

1. **Destination Monument Silently Deleted ([IndianRoadTerrainV2.gd:728](file:///home/joel/Documents/game/main%20hill/scripts/modes/indian_roads/IndianRoadTerrainV2.gd#L728)):**
   `if lm_x <= 400.0 or lm_x >= total_length_px - 400.0: continue`
   Because `LOC-TN-20` (Marina Beach Lighthouse) is placed at `1200.0 m` (`lm_x = 120000.0` == `total_length_px`), `120000.0 >= 120000.0 - 400.0` is **TRUE**, so **Marina Beach Lighthouse is skipped every run!**
2. **11 Waypoint / RoadsideLandmark Exact-Meter Collisions (`RouteRegistry.gd` vs `RoadsideLandmarkRegistry.gd`):**
   At `100m, 200m, 300m, 400m, 500m, 600m, 700m, 800m, 900m, 1000m, 1200m`, Tamil Nadu spawns BOTH a `CheckpointV2`/`LandmarkV2`/`FinishArchV2` AND a `RoadsideLandmark` at the exact same meter mark, causing duplicate triggers/coin awards/toast collisions.
3. **Geography & Zone Mismatch (`Thanjavur` vs `Perambalur`):**
   [TamilNaduLocationManager.gd:56-65](file:///home/joel/Documents/game/main%20hill/scripts/modes/indian_roads/TamilNaduLocationManager.gd#L56-L65) defines zone 5 (`785–1020m`) as `"thanjavur_cultural"` (`Brihadeeswarar Temple` `LOC-TN-21` at `850m`), even though `RouteRegistry` (`tn_09` at `800m` is **Perambalur**, `tn_10` at `900m` is **Villupuram**, `tn_11` at `1000m` is **Tindivanam** — all NH45 corridor, nowhere near Thanjavur!). `RouteMapOverlay` omits Thanjavur (`850m`) and Srirangam (`745m`).
4. **Chennai Corridor Crowding (`1068–1200m`):** `LOC-TN-22` (`1068m`), `tn_12_chengalpattu` (`1100m`), `LOC-TN-17` (`1135m` Mahabalipuram — geographically south of Chengalpattu/Chennai!), `LOC-TN-18` (`1160m`), `LOC-TN-19` (`1185m`), `LOC-TN-20` (`1200m`) pack 6 major stops into 132m.
5. **Prop Chunk CPU Leak ([TamilNaduTerrainHelper.gd:336-338](file:///home/joel/Documents/game/main%20hill/scripts/modes/indian_roads/TamilNaduTerrainHelper.gd#L336-L338)):** Toggles `pc.visible = active` without toggling `pc.process_mode = PROCESS_MODE_DISABLED` (unlike Kerala, Rajasthan, and Telangana helpers).
6. **Legacy TN Assets & Low-Res Check:** `thiruvalluvar_statue.png` is `389×480` (causing `test_tamil_nadu_statue_map_fix.gd` to fail), while 20 PNGs under `assets/indian_locations/tamil_nadu/landmarks/` remain unused by `RLR`/`RR`.

---

### D. Telangana (`telangana`), Goa (`goa`) & Kerala (`kerala`) Issues

#### Telangana (`telangana`)
1. **Route Identity vs Legacy Assets & Docs:** Actual route is `Hyderabad -> Golconda Fort` (`1000m`), leaving **9 legacy Warangal/old PNGs** (`kakatiya_dynasty_torana.png`, `thousand_pillar_temple.png`, `kakatiya_kala_thoranam_vector.png`, `ramappa_temple.png`, etc.) unused. Meanwhile `INDIAN_MFD_FILE.md` still documented `Hyderabad -> Warangal`.
2. **Duplicate Landmark Triggers:** `tel_salar_jung` (`262.0m`) + `LOC-TG-05` (`262.0m`), and `tel_qutb_shahi` (`735.0m`) + `LOC-TG-12` (`735.0m`) overlap at identical positions.
3. **Unchecked Sign/Hazard Placement ([TelanganaTerrainHelper.gd:206-218](file:///home/joel/Documents/game/main%20hill/scripts/modes/indian_roads/TelanganaTerrainHelper.gd#L206-L218)):**
   - Speed-breaker signs spawn only `3.6 m` (`360 px`) ahead instead of `42–65 m` warning distance, and do NOT call `is_clear.call(...)` to avoid blocking monuments.
   - Hazard cones at `hz_x + 160 px` are drawn at `z_index = 1` (in front of vehicle), and hazard barricades sit near `695m` (`hz_x`) & pothole `834m` right between `Taramati Baradari (800m)` and `Falaknuma Palace (868m)`.

#### Goa (`goa`)
1. **No Prop Chunking ([GoaTerrainHelper.gd:41-55](file:///home/joel/Documents/game/main%20hill/scripts/modes/indian_roads/GoaTerrainHelper.gd#L41-L55)):** Road draw layers are chunked, but all props/buildings/vegetation live unchunked in `props_container`, and `IndianRoadsControllerV2.gd:311-326` has no `GoaTerrainHelper.update_visible_chunks(...)` call.
2. **Worst Sprite Floating in the Game:** `GOA-05` Chapora Fort (`19.4 px`) and `GOA-12` Cabo de Rama Fort (`17.7 px`) compound raw PNG transparent bottom padding with **negative** `ground_offset_y` (`-12.0` and `-10.0`), lifting them high into the air, while 10 other Goa landmarks float `6.1–8.0 px`.
3. **Synchronous Preload Hitch:** All 10 `goa/v3/parallax/*.png` textures load synchronously on route start (no `GoaLocationManager` async lookahead).

#### Kerala (`kerala`)
1. **Naming Collision:** `LOC-KL-03` (`190m`) is named `"Santa Cruz Cathedral Basilica"` in `RoadsideLandmarkRegistry.gd`, while `LandmarkCatalogueData.gd` titles `LOC-KL-03` `"Santa Cruz Basilica & St. Francis Church"`, even though `"St. Francis CSI Church"` is spawned separately 30m earlier as `LOC-KL-13` (`160m`)!
2. **Floating Waterfalls/Tea Factory:** `LOC-KL-11` (`15.6 px`), `LOC-KL-09` (`12.4 px`), `LOC-KL-08` (`11.2 px`), `LOC-KL-01` (`7.2 px`), `LOC-KL-10` (`6.4 px`).
3. **Dense Early Grouping vs Sparse Ghats:** 5 landmarks packed between `38m–190m` (every `~38m`), while `576m–1675m` (`1.1 km` climb) has only 3 checkpoints/waterfalls and `NEXT:` HUD only tracks the 5 `RouteRegistry` waypoints (`210m`, `615m`, `1215m`, `1800m`), ignoring intermediate `RoadsideLandmark` stops. Also 15 older PNGs under `kerala/` and `kerala/landmarks/` + 6 unused `v3/landmarks/lm_*.png` files remain unused on disk.

---

### E. Verified Transparent Bottom Padding Causing Floating Landmarks (`>= 5.0 px`)

Measured directly from RGBA PNG alpha rows × `(target_height / raw_height) - ground_offset_y`:

| Net Float | ID | State | Landmark Name | Distance | Raw Bottom Pad / PNG Height | `target_height` | `ground_offset_y` |
|---|---|---|---|---|---|---|---|
| **`19.4 px`** | `GOA-05` | `goa` | Chapora Fort | `260.0 m` | `21 / 735 px` | `260.0` | `-12.0` *(makes it worse!)* |
| **`17.7 px`** | `GOA-12` | `goa` | Cabo de Rama Fort | `975.0 m` | `12 / 420 px` | `270.0` | `-10.0` *(makes it worse!)* |
| **`15.8 px`** | `LOC-TN-16` | `tamil_nadu` | Tindivanam Highway Corridor | `1000.0 m` | `10 / 120 px` | `190.0` | `0.0` |
| **`15.6 px`** | `LOC-KL-11` | `kerala` | Munnar Colonial Tea Factory | `1675.0 m` | `26 / 400 px` | `240.0` | `0.0` |
| **`15.0 px`** | `LOC-GJ-01` | `gujarat` | Sabarmati Ashram Hriday Kunj | `100.0 m` | `20 / 280 px` | `210.0` | `0.0` |
| **`13.6 px`** | `LOC-TN-07` | `tamil_nadu` | Kovilpatti Sweet Corridor | `300.0 m` | `10 / 140 px` | `190.0` | `0.0` |
| **`13.3 px`** | `LOC-GJ-02` | `gujarat` | Adalaj Stepwell (Vav) | `220.0 m` | `20 / 360 px` | `240.0` | `0.0` |
| **`12.4 px`** | `LOC-KL-09` | `kerala` | Cheeyappara Stepped Waterfalls | `1095.0 m` | `22 / 480 px` | `270.0` | `0.0` |
| **`12.3 px`** | `LOC-GJ-16` | `gujarat` | Statue of Unity Grand Colossus | `1020.0 m` | `15 / 440 px` | `360.0` | `0.0` |
| **`11.2 px`** | `LOC-KL-08` | `kerala` | Valara Waterfalls | `895.0 m` | `22 / 520 px` | `265.0` | `0.0` |
| **`6.1–8.0 px`** | `GOA-01..13` *(11 items)* | `goa` | Se Cathedral (`8.0`), Reis Magos (`8.0`), Mangueshi (`7.7`), Fontainhas (`7.6`), Bom Jesus (`7.3`), Palolem (`7.2`), Dudhsagar (`6.6`), Aguada (`6.5`), St. Augustine (`6.3`), St. Anthony (`6.2`), Panaji Immaculate (`6.1`) | various | `10–21 px` | `235–340` | `0.0` |
| **`7.4 px`** | `LOC-GJ-07` | `gujarat` | Modhera Sun Temple | `450.0 m` | `10 / 380 px` | `280.0` | `0.0` |
| **`7.2 px`** | `LOC-KL-01` | `kerala` | Fort Kochi Chinese Fishing Nets | `38.0 m` | `14 / 440 px` | `225.0` | `0.0` |
| **`6.4 px`** | `LOC-KL-10` | `kerala` | Adimali Spice Gardens | `1315.0 m` | `10 / 360 px` | `230.0` | `0.0` |
| **`5.6 px`** | `LOC-RJ-04` | `rajasthan` | Jantar Mantar Observatory | `205.0 m` | `8 / 320 px` | `225.0` | `0.0` |
| **`5.0–5.3 px`** | `LOC-TG-02, 05, 06, 07, 08, 10, 13, 14` | `telangana` | Mecca Masjid, Salar Jung, State Museum, Osmania, Hussain Sagar, Necklace Rd, Taramati, Falaknuma | various | `6 px` | `225–270` | `0.0` |

*(Total: **33** of 87 roadside landmarks currently float `5.0 px` to `19.4 px` above the ground line.)*

---

### F. Automated Test Suite Status (Latest Headless Verification Run)

- **Clean Passes (`RC=0`, no assertion failures):**
  - `test_all_landmarks_instantiation.gd` (`87/87` landmarks, `0` errors)
  - `test_all_six_indian_roads_states.gd` (`6/6` states spawn and populate map)
  - `test_glass_bridge_traversal.gd` (`74` samples, `0.00 px` collision gap)
  - `test_tamil_nadu_13_locations.gd` (`8/8` checks)
  - `test_tamil_nadu_toll_and_environment_fix.gd` (`7/7` checks)
  - `test_road_chunk_seams.gd`, `test_zone_streaming_and_coins.gd`, `test_vehicle_tyre_detachment_fix.gd`, `test_game_loop.gd`, `test_main_menu_and_save.gd`, `test_survival_mode_complete.gd`, `test_vintage_car_garage.gd`, `test_settings_and_audio_boost.gd`
- **Skipped under Headless (`needs a window`):**
  - `test_background_road_anchor.gd`
- **Partial / Assertion Failures / Broken Tests:**
  - `test_indian_roads_integration.gd` — **`54/55` passed**; 1 failed assertion on line 68 (`Tamil Nadu Madurai uses supplied Meenakshi Amman Temple asset`) because v3 swapped to `v3/landmarks/meenakshi_temple.png`.
  - `test_indian_roads_visual_upgrade_v2.gd` — Printed **`2` `SCRIPT ERROR: Assertion failed`** (`GateSprite must be normalized for high-res assets` and `All 6 waypoints must be spawned in waypoints container`, because Tamil Nadu has `13` waypoints now) despite printing a final summary line.
  - `test_tamil_nadu_statue_map_fix.gd` — Fails line 33 (`thiruvalluvar_statue.png` is `389×480`, test expects `height >= 1000`, plus checks legacy 6-stop 1100m TN route).
  - `test_landmark_info_and_wheel_fix.gd` — Fails line 31 (`Expected exactly 44 landmarks in master catalog, found: 127`).
  - `test_endless_biomes.gd` — **Parse Error** (`Cannot find member "BiomeType" in base "TerrainSegment"`).

---

## 4. Prioritized Indian Map Edit Plan (What Areas to Edit & How)

Use this roadmap with ChatGPT when modifying your Indian Map areas:

### Priority 1 — Bring Gujarat (`gujarat`) up to V3 Parity
1. **Fix Route Geography & Expand Landmarks (`8–12` stops, ~`1200–1400m`):**
   Reorder west/north realistically: e.g., **Start (0m):** Sabarmati Riverfront / Ashram (`Ahmedabad`) → Adalaj Stepwell → Modhera Sun Temple → Little Rann / Wild Ass Sanctuary → Flamingo Sanctuary Pass → Bhuj / Bhunga Village Heritage → **Finish:** White Desert Rann of Kutch Dhordo Arch *(move Somnath & Statue of Unity to an optional Coastal/Southern Gujarat variant or remove geographical jumps)*.
2. **Build `v3/parallax/` (`1920×720` sky, `1920×230` clouds, `1920×440` dist, `1920×420` mid)** for Urban Ahmedabad / Modhera Stepwell / Salt Pan Horizon / White Rann Sunset.
3. **Create `GujaratLocationManager.gd` & `GujaratTerrainHelper.gd`:** Add pol houses, kutch bhunga huts, salt harvest mounds, neem/babul trees, chunked road/prop nodes (`visible` + `process_mode`), and custom white salt crust / Rann flats shoulder styling.
4. **Register ALL Gujarat Waypoints in `LandmarkCatalogueData.gd`:** Add entries for `guj_start`, `guj_somnath` (or renamed stop), `guj_kutch_cp`, `guj_salt_plain`, `guj_destination`, plus wire `great_rann_flamingos_vector.png`.

### Priority 2 — Fix Tamil Nadu (`tamil_nadu`) Structural & Geographical Bugs
1. **Fix Marina Beach Lighthouse Clipping:** Update [IndianRoadTerrainV2.gd:728](file:///home/joel/Documents/game/main%20hill/scripts/modes/indian_roads/IndianRoadTerrainV2.gd#L728) boundary from `total_length_px - 400.0` to allow destination-adjacent landmarks (or shift `LOC-TN-20` to `1185m` / place Finish Arch at `1205m`).
2. **Eliminate Duplicate Overlap Triggers (`RouteRegistry` vs `RoadsideLandmarkRegistry`):** Give every `CheckpointV2` (`200/500/700/900m`) and `LandmarkV2` either `>= 30–40m` separation from its nearest `RoadsideLandmark`, or suppress duplicate coin/card popups when both share one monument.
3. **Reconcile Thanjavur Zone vs `RouteRegistry`:** Either add Thanjavur/Brihadeeswarar to the NH45/delta route cleanly (and update `RouteMapOverlay`) OR align Zone 5 art/labels with Tindivanam/Villupuram heritage corridor; unpack the overcrowded Chennai `1068–1200m` final stretch (spacing Mahabalipuram before Chengalpattu!).
4. **Add `pc.process_mode` Toggle in `TamilNaduTerrainHelper.gd:336-338`:** Match Kerala/Rajasthan/Telangana chunk disabling (`PROCESS_MODE_DISABLED` when off-chunk).

### Priority 3 — Fix Floating Landmarks & Clean Up PNG Assets
1. **Batch Auto-Crop Transparent Bottom Rows** on all 33 landmarks listed in Section 3.E (or trim to `<= 2 px` margin in Python/PIL and re-import in Godot).
2. **Fix Negative Offsets in `RoadsideLandmarkRegistry.gd`:** Change `GOA-05` (`-12.0`) and `GOA-12` (`-10.0`) `ground_offset_y` to `0.0` (or positive sink `+2.0..+4.0` so plinths sit cleanly on the grass berm).
3. **Archive Unused Legacy PNGs:** Audit the ~55 unused landmark PNGs across states (keep `REPRESENTATIVE_LANDMARKS` used by `StateSelectionController.gd`) so APK/PCK size drops significantly.

### Priority 4 — Gameplay Mechanics, Save Logic & Core Map Polish
1. **Unify Fuel & Failure Loop Across All 6 States (`IndianRoadsControllerV2.gd:305`):** Enable balanced fuel burn in `tamil_nadu`, `telangana`, and `gujarat` alongside `goa/kerala/rajasthan`, add fuel cans along longer hills, and trigger an Out-of-Fuel Rescue/Game Over popup instead of soft-locking at `fuel == 0`.
2. **Enforce Discovery-Zone Nitro Lock (`IndianRoadsController.gd:254-262`):** Toggle `active_vehicle.nitro_enabled = false` inside zones (and `true` outside) and delegate button tinting to `IndianRoadsHUD.update_nitro()`.
3. **Fix Pause Retry Double-Reset (`IndianRoadsController.gd:79-86, 456`):** Remove duplicate trigger between `_IndianPauseBridge.restart_run()` and `PauseMenu.restart_pressed`.
4. **Fix Save Isolation & Progress Tracking (`SaveManager.gd` + `IndianRoadsController.gd`):**
   - Stop polluting Endless `best_distance` with Indian Roads route lengths; record state best distance & completion inside `SaveManager.data["route_progress"][state_id]`.
   - Call `SaveManager.discover_landmark(id)` when unlocking landmark cards and surface `"X / 87 Discovered"` badge in State Selection.
   - Persist coins collected when quitting/restarting mid-route or clearly warn before discarding.
5. **Real Toll Booth & Hazard Gameplay (`CheckpointV2.gd`, `IndianRoadTerrainV2.gd`):** Make `is_toll_plaza = true` animate barrier lift on slowing down/paying small toll or instant FASTag lane bonus, and give speed breakers / potholes noticeable suspension jolt/speed drop.
6. **Accurate Map Pins & State Audio/Weather:** Project `STATE_PIN_CONFIGS` using exact aspect-fitted `TextureRect` math (matching `RouteMapOverlay._draw_route_overlay`), cancel previous zone crossfade tweens before starting new ones, and add state ambience loops + subtle weather (Kerala monsoon mist, Rajasthan heat shimmer/sand).
7. **Fix Telangana (`telangana`) & Goa (`goa`) Minor Bugs:**
   - Telangana: Give speed-breaker signs `45–60m` lead distance with `is_clear.call()`, lower cone `z_index` from `1` to `-1`, separate Salar Jung / Qutb Shahi duplicate triggers.
   - Goa: Add prop chunking + `GoaTerrainHelper.update_visible_chunks` + async lookahead `GoaLocationManager.gd`.
   - Kerala: Fix `LOC-KL-03` vs `LOC-KL-13` name confusion and surface nearby major landmarks in HUD `NEXT:` readout.

---

## 5. Quick Copy-Paste Prompt Starter for ChatGPT

```text
I am editing the Indian Roads mode (6-State Highway Tour) of my Godot 4.7.2 game "Hill Climb V2".
Please read the two attached markdown files:
1. GAME_CONCEPT_A_TO_Z_FOR_GPT.md (full game context)
2. INDIAN_MAP_ANALYSIS_AND_EDIT_GUIDE_FOR_GPT.md (deep Indian map audit & bug list)

My current priority areas to edit in the Indian map are:
[e.g., Gujarat v3 upgrade / Tamil Nadu duplicate stops & lighthouse fix / Goa & Kerala floating landmarks / Fuel & Toll gameplay mechanics].
Propose clean, incremental GDScript and route-data edits respecting the 100 px = 1 m world scale and the V2/V3 chunked terrain architecture.
```
