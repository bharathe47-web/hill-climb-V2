# Survival Mode — Abandoned City Terrain Upgrade Implementation Report

## 1. Project & Baseline Metadata
- **Project Path**: `/home/johnwick/cloneeeeee/hill-climb-V2`
- **Godot Version**: `4.8.stable.arch_linux.6b1d9928d`
- **Git Branch**: `main`
- **Baseline HEAD Commit**: `f286e6c297e7021f4e16ff71da3a4bb58aaf1027`
- **Preserved User Modifications**: All existing uncommitted modifications in `scenes/environment/survival/destroyed_city_environment.tscn`, `scripts/environment/DestroyedCityEnvironment.gd`, `scripts/terrain/TerrainSegment.gd`, `AbandonedCityTerrainVisuals.gd`, `WastelandTerrainVisuals.gd`, `assets/modes/survival/abandoned_city/`, and `docs/team/` were preserved without `git reset` or `git clean`.

## 2. Existing Terrain Architecture & Previous Environment Overview
Survival Mode (`scenes/modes/survival/Survival.tscn`) uses:
- `DestroyedCityEnvironment` (`ParallaxBackground`, `scripts/environment/DestroyedCityEnvironment.gd`, `scenes/environment/survival/destroyed_city_environment.tscn`) for sky, clouds, far skyline, midground landmarks, foreground props, and bottom-anchored foreground scroll.
- `TerrainGenerator` (`scripts/terrain/TerrainGenerator.gd`) spawning procedural `TerrainSegment` (`StaticBody2D`, `scripts/terrain/TerrainSegment.gd`) instances with `TerrainTheme.DESTROYED_CITY`.
- `AbandonedCityTerrainVisuals` (`scripts/terrain/AbandonedCityTerrainVisuals.gd`) building visual-only `Polygon2D`, `Line2D`, and `Sprite2D` layers aligned to `TerrainSegment.generated_surface_points` and `CollisionPolygon2D`.

## 3. Supplied Asset Inventory & Mapping
Source sheets located at `/home/johnwick/Downloads/aaaaaaaaaa/` (extracted from `aaaaaaaaaa.zip`, 2688×1512 RGBA PNGs):

| Source File | MD5 / Notes | Extracted Destination (`res://assets/modes/survival/abandoned_city_v2/`) | Usage |
|---|---|---|---|
| `g.png` | Modular road & terrain sections | `terrain/terrain_mod_00..09.png`, `terrain/road_crust_tile.png`, `terrain/wall_concrete_tile.png`, `terrain/wall_brick_tile.png` | Seamless road surface, curb, cracked concrete, and exposed red brick retaining walls |
| `p.png` | Infrastructure & debris | `walls/prop_00..06.png`, `fences/prop_07..11.png`, `debris/prop_12..31.png` | Broken walls, chain-link fences, utility pole, streetlight, barriers, barrels, tires, pallets, rubble, rocks |
| `q.png` | Vegetation | `vegetation/veg_00..34.png` | Trees, bushes, grass tufts, weeds, moss, hanging vines, ferns |
| `h.png` | Large landmarks | `landmarks/water_tower.png`, `landmarks/bridge_elevated_full.png`, `landmarks/bridge_deck_broken.png`, `landmarks/bridge_pillar_tall.png`, `landmarks/bridge_pillar_broken.png`, `landmarks/guardrail_01..02.png` | Rusty water tower, elevated broken concrete bridge, pillars, guardrails (bottom-right Gemini sparkle at `x=2528..2624, y=1352..1448` excluded) |
| `d.png` | Exact duplicate of `h.png` (`md5: bfc41267a721be19a131bb9363a6a07e`) | Not imported | Avoided duplicate texture import |
| `Gemini_Generated_Image_2bbf69d0429d9d95.png` | Distant skyline | `skyline/ruined_skyline.png` | Far abandoned-city skyline (`2688×516` crop, excluding bottom-right sparkle) |

## 4. Files Created & Modified
### Created
- `assets/modes/survival/abandoned_city_v2/` (85 extracted PNG textures + `.import` files across `skyline/`, `landmarks/`, `terrain/`, `walls/`, `fences/`, `debris/`, `vegetation/`).
- `docs/team/SURVIVAL_TERRAIN_UPGRADE_IMPLEMENTATION_REPORT.md`
- `docs/team/SURVIVAL_TERRAIN_STABILITY_AND_TEST_REPORT.md`

### Modified
- [scripts/terrain/AbandonedCityTerrainVisuals.gd](file:///home/johnwick/cloneeeeee/hill-climb-V2/scripts/terrain/AbandonedCityTerrainVisuals.gd): Mapped road crust, concrete wall, brick wall, fences, walls, utility poles, trees, bushes, grass, weeds, moss, hanging vines, rocks, and rubble to `abandoned_city_v2` assets; fixed `GroundPolygon` UV `v` coordinates (`0.0` at top surface to `crust_h` at bottom of curb) so the road texture follows hills smoothly without vertical swimming.
- [scenes/environment/survival/destroyed_city_environment.tscn](file:///home/johnwick/cloneeeeee/hill-climb-V2/scenes/environment/survival/destroyed_city_environment.tscn): Updated `DistantSkylineLayer`, `MidgroundLayer` (`WaterTowerAssembly/WaterTowerSprite`), `ForegroundPropsLayer` (`BridgeAssembly`, `DeadTree`, `ElectricPole`, `MidBushA/B`), and `ForegroundScroll` props to use `abandoned_city_v2` assets; enabled `scroll_ignore_camera_zoom = true` on `DestroyedCityEnvironment`.
- [scripts/environment/DestroyedCityEnvironment.gd](file:///home/johnwick/cloneeeeee/hill-climb-V2/scripts/environment/DestroyedCityEnvironment.gd): Added `reset_for_race_start()`, enforced `scroll_ignore_camera_zoom = true` in `_ready()`, and unified `ForegroundScroll` horizontal scroll scaling.
- [scripts/modes/survival/SurvivalController.gd](file:///home/johnwick/cloneeeeee/hill-climb-V2/scripts/modes/survival/SurvivalController.gd): Invoked `DestroyedCityEnvironment.reset_for_race_start()` inside `start_run()` after camera reset.
- [tests/test_survival_endless_driving.gd](file:///home/johnwick/cloneeeeee/hill-climb-V2/tests/test_survival_endless_driving.gd): Updated asset-path assertion in `_test_decorations_destroyed_city_only` to validate `abandoned_city_v2/terrain/road_crust_tile.png` and `survival/abandoned_city` paths.

## 5. Final Layer Architecture & Collision Integration
1. **SkyLayer** (`motion_scale = (0.01, 0)`): Sky gradient and backdrop.
2. **CloudLayer** (`motion_scale = (0.03, 0.01)`): Drifting white clouds.
3. **DistantSkylineLayer** (`motion_scale = (0.06, 0.025)`, `motion_mirroring = (2688, 0)`): `ruined_skyline.png` + horizon fill + atmospheric haze.
4. **MidgroundLayer** (`motion_scale = (0.14, 0.05)`): Midground ruin towers + `WaterTowerSprite` (`h.png`).
5. **ForegroundPropsLayer** (`motion_scale = (0.26, 0.08)`): `BridgeFull`, `BrokenDeckFar`, `PillarFar`, `PillarBroken` (`h.png`), `DeadTree` (`q.png`), `ElectricPole` (`p.png`), bushes.
6. **TerrainSegment World Layer** (1.0× world space): `CollisionPolygon2D` top edge strictly equals `generated_surface_points`; `GroundPolygon`, `RetainingWallConcrete`, `RetainingWallBrick`, `SubsoilPolygon`, and `DecorationsRoot` (`z_index < 0`, zero colliders) render seamlessly across segment joins.
7. **ForegroundSilhouetteLayer** (`CanvasLayer`, `layer = 1`): Bottom-anchored `ForegroundScroll` with ground strip, car wreck, barrels, rocks, bricks, tires, concrete blocks.
8. **AtmosphereOverlayLayer** (`CanvasLayer`, `layer = 1`): Sunbeams and dust haze overlays.

## 6. Existing Functionality Preserved
- Easy, Medium, and Hard difficulty rules, obstacle spawning, collectibles (coins, fuel cans, gems), shield, nitro, HUD, pause/resume, and restart all remain intact.
- Portal Combat was not added to Survival Mode Easy or Medium.
- Endless Mode, Indian Roads, Main Menu, and Garage were not modified.
