# Survival Mode — Abandoned-City Asset Manifest

Every asset in `assets/modes/survival/abandoned_city/` is dedicated exclusively to **Survival Mode** (`TerrainTheme.DESTROYED_CITY` / `DestroyedCityEnvironment`).

## Generation Provenance
- **Nano Banana (`image-generator`) + Python/PIL chroma-key extraction & horizontal seam blending:**
  - `landmarks/survival_city_water_tower_*`, `vegetation/survival_city_ivy_wall_01..02.png`
  - `rubble/survival_city_rock_*`, `rubble/survival_city_concrete_chunk_*`, `rubble/survival_city_brick_rubble_*`, `rubble/survival_city_rebar_debris.png`
  - `foreground/survival_city_fg_ground_strip.png`
- **Procedural painterly-cartoon (PyCairo + NumPy + Pillow) after `image-generator` 5-hour quota exhaustion (`HTTP 429 ResourceExhausted`):**
  - `sky/*`, `skyline/*`, `bridge/*`, `terrain/*`, `props/*`, remaining `vegetation/*`, and `foreground/*` vehicles/barrels/scrap.

## Asset Inventory & Target Scene / Layer Mapping

| Folder | Files | Scene / Script Layer | Purpose |
|---|---|---|---|
| `sky/` | `survival_city_sky_gradient.png`, `survival_city_sunbeams.png`, `survival_city_haze.png`, `survival_city_cloud_01..03.png`, `survival_city_cloud_wisp_01..03.png` | `DestroyedCityEnvironment` (`SkyLayer`, `CloudLayer`, `DistantSkylineLayer`, `AtmosphereOverlayLayer`) | Bright daytime sky, diagonal sunbeams, soft white clouds/wisps, atmospheric skyline haze |
| `skyline/` | `survival_city_skyline_far.png`, `survival_city_skyline_mid.png`, `survival_city_ruin_tower_01..03.png` | `DestroyedCityEnvironment` (`DistantSkylineLayer`, `MidgroundLayer`) | Far pale ruined city silhouette, mid-distance collapsed concrete blocks & high-rise towers |
| `landmarks/` | `survival_city_water_tower_tank.png`, `_roof.png`, `_platform.png`, `_frame.png`, `_ladder.png` | `DestroyedCityEnvironment` (`MidgroundLayer/WaterTowerAssembly*`) | Modular rusty elevated water tower landmark on X-braced metal frame |
| `bridge/` | `survival_city_bridge_deck_01..02.png`, `_railing_intact.png`, `_railing_bent.png`, `_pillar_01..02.png`, `_pillar_footing.png`, `_cracks_rebar.png` | `DestroyedCityEnvironment` (`ForegroundPropsLayer/BridgeAssembly*`) | Elevated damaged concrete flyover/bridge with pillars, footings, bent railings, cracks & rebar |
| `terrain/` | `survival_city_road_surface_crust.png`, `survival_city_wall_concrete.png`, `survival_city_wall_brick.png`, `survival_city_wall_mixed_masonry.png`, `survival_city_wall_soil_base.png`, `survival_city_wall_transition_*.png`, `survival_city_wall_brick_patch_01..02.png`, `survival_city_road_crack_01..03.png`, `survival_city_wall_crack_01..03.png`, `survival_city_contact_shadow_01..02.png` | `AbandonedCityTerrainVisuals.gd` -> `TerrainSegment` (`GroundPolygon`, `SubsoilPolygon`, `AbandonedCityLayers`, `AbandonedCitySurfaceDetail`, `AbandonedCitySurfaceEdge`) | Playable worn concrete/asphalt road crust, cracked concrete & exposed red-brick retaining wall, soil base, cracks & shadows |
| `props/` | `survival_city_fence_intact.png`, `_bent.png`, `_gap.png`, `_post.png` | `AbandonedCityTerrainVisuals.gd` (`DecorationsRoot`) & `DestroyedCityEnvironment` (`ForegroundPropsLayer`) | Roadside chain-link security fence panels (intact, bent, broken gap) and posts |
| `vegetation/` | `survival_city_tree_01..02.png`, `survival_city_bush_01..03.png`, `survival_city_grass_01..03.png`, `survival_city_weed_01..03.png`, `survival_city_moss_01..03.png`, `survival_city_ivy_hanging_01..03.png`, `survival_city_ivy_wall_01..02.png` | `DestroyedCityEnvironment` & `AbandonedCityTerrainVisuals.gd` | Roadside trees, bushes, grass/weed tufts, moss patches, wall & bridge hanging ivy |
| `rubble/` | `survival_city_rock_small_01..03.png`, `survival_city_rock_med_01..02.png`, `survival_city_concrete_chunk_01..02.png`, `survival_city_brick_rubble_01..03.png`, `survival_city_rebar_debris.png` | `AbandonedCityTerrainVisuals.gd` & `DestroyedCityEnvironment` (`ForegroundSilhouetteLayer`) | Roadside stones, boulders, broken concrete slabs, brick piles, and rebar scrap |
| `foreground/` | `survival_city_fg_ground_strip.png`, `survival_city_car_wreck_fg.png`, `survival_city_car_wreck_bg.png`, `survival_city_barrel_upright.png`, `survival_city_barrel_dented.png`, `survival_city_tire_debris.png`, `survival_city_metal_scrap.png` | `DestroyedCityEnvironment` (`ForegroundSilhouetteLayer/ForegroundScroll`) & `AbandonedCityTerrainVisuals.gd` | Lower foreground scroll strip with rusty sedan wreck, rusty metal barrels, tires, and background car wreck |
