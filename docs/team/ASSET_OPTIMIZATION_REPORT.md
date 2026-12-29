# Asset Optimization Report: Godot Import Compression

Date: 2026-12-26. Godot 4.8 stable (Mobile renderer). Only image `.import` settings were changed. No PNG was modified, resized or converted.

## Result

| Measure | Before | After | Saved |
|---|---:|---:|---:|
| Source images on disk | 320.19 MB | 320.19 MB | 0 (sources untouched) |
| **Imported textures, all images** | **252.95 MB** | **61.31 MB** | **191.65 MB (75.8%)** |
| Imported textures, the 1318 changed images | 227.70 MB | 36.05 MB | 191.65 MB (84.2%) |

MB = 1,000,000 bytes. Imported textures are what Godot puts in the export. No APK was built, so the final app-size change is not measured. "Before" counts both desktop and Android copies of the six loading sheets; an Android export holds only one of them (roughly half of their 47.27 MB), so the Android saving is about 23 MB smaller than shown.

## Needs your decision

1. **Loading screen uses more memory.** The six sheets were VRAM-compressed on purpose. Lossy 0.8, as the table requires, makes them 2.69 MB on disk, but they unpack to about 71 MB (up to about 95 MB on GPUs that pad RGB to RGBA), against about 24 MB before, while the loading screen is visible. Decoding all six took about 0.2 s on this PC. **Test on a low-memory phone.** Restoring the old setting costs about 24 MB of Android package size.
2. **222 small images got larger**, by 472 KB in total. Flat, simple art can compress better lossless. The table was followed; switching these back to lossless would be smaller and sharper, but needs your approval.
3. **`heaven_arch_stained_glass.png` visibly degraded**: its thin gold lines turn greyish. No script or scene references it. Lossless is recommended.

## Inspection summary

- 1773 images: 1733 PNG and 40 SVG. Main folders: `assets/`, `art/`.
- Before: 1,767 images lossless, 6 VRAM-compressed (the loading sheets).
- Godot supports every option the table needs; lossy and lossless are stored as WebP inside Godot's import cache.
- Classification used folder, the scripts/scenes that load the image, and visual review of UI, pixel-art and strip images. Many Indian Roads images are loaded by folder, so "direct ref" in the tables below can be "no" for images that are in use.
- Landmarks, buildings, shops, trees and roadside props are counted as Backgrounds, because they are scenery.
- The highest quality in each allowed range was used, to protect appearance.

## Categories and settings

| Category | Setting | Files | Imported before (MB) | After (MB) | Saved |
|---|---|---:|---:|---:|---:|
| Backgrounds | Lossy 0.8 | 929 | 143.07 | 26.05 | 81.8% |
| Roads and terrain | Lossy 0.8 | 153 | 14.02 | 2.08 | 85.2% |
| Obstacles | Lossy 0.8 | 77 | 6.73 | 1.15 | 82.9% |
| Cars and vehicles | Lossy 0.9 | 109 | 12.52 | 3.24 | 74.1% |
| Characters | Lossy 0.9 | 11 | 0.90 | 0.28 | 69.0% |
| Garage assets | Lossy 0.85 | 29 | 2.03 | 0.45 | 77.8% |
| Coins and gems | Lossless | 25 | 0.36 | 0.36 | 0.0% |
| UI: text and icons | Lossless | 138 | 14.71 | 14.71 | 0.0% |
| UI: large panels | Lossy 0.9 | 4 | 1.16 | 0.11 | 90.7% |
| Loading animation sheets | Lossy 0.8 (dimensions unchanged) | 6 | 47.27 | 2.69 | 94.3% |
| Pixel-art | Lossless | 43 | 0.73 | 0.73 | 0.0% |
| Skipped | unchanged | 249 | 9.45 | 9.45 | 0% |

## Verification

| Check | Result |
|---|---|
| Failed or missing imports | 0 |
| Compression mode and quality as planned | 1318 of 1318 |
| Imported dimensions equal source | All PNGs |
| Transparency | Preserved. Largest alpha difference is 1 of 255 |
| Texture paths written in scripts and scenes | 798 of 798 load |
| Lossless groups (coins, gems, icons, text, pixel art) | Import settings unchanged and not reimported |

**Visual review:** the lowest-scoring images of the lossy categories were viewed zoomed beside their sources, not every image individually. Every image was compared numerically. Apart from the stained glass above, differences were slight softening of thin, strongly coloured lines. Six screens (loading, main menu, endless, survival, garage, Indian Roads state selection) were rendered before and after and look the same. Heaven, Hell and in-route Indian Roads were not rendered as full scenes.

**Roads and terrain seams:** left/right and top/bottom edges were measured on every image, and the 20 tiles with the most left/right change were viewed joined edge to edge. No visible seams. The largest average edge change was about 5 of 255 levels.

**Loading animation:** the sheets are 2048×2048 (the last 2048×1300). `CarDestructionFrames.gd` stores each frame's exact pixel position and frames are drawn 1:1 at 1280×720. Resizing would break alignment and need script edits, so dimensions were **not** changed. Frames at 5, 30, 55 and 80% render aligned and unchanged to the eye. No visible rectangle appears around the car, even with contrast raised 12 times.

**Pixel art:** 43 images identified by a pixel-grid test plus zoomed review. All stay lossless, and texture filtering was not changed.

**Tests:** 12 existing test scripts were run before and after, with no new failures. Four already failed or logged failures before the change and still do: `test_environment_visual_upgrade`, `test_vehicle_characters`, `test_survival_mode_corrections`, `test_single_driving_road_verification`. No Android device test was done.

## Skipped images

| Reason | Files |
|---|---:|
| Effect, particle or pickup: no matching category in the table | 180 |
| SVG source, not PNG | 40 |
| Road sign or marker carrying text: not clearly any category, lossy could blur lettering | 16 |
| Portal art: no matching category in the table | 7 |
| Finish sign carrying text: not clearly any category | 4 |
| Ramp sign carrying a symbol: not clearly any category | 1 |
| Bird animation atlas: no matching category, no direct reference found | 1 |

SVG files were not converted, because scripts load them by their `.svg` paths.

## Git change summary

- 1318 `.png.import` files modified. Godot also rewrote format details in some of them: 195 gained default option lines, and the six loading sheets had their VRAM output paths replaced.
- This report was added.
- No PNG, script, scene, audio or project setting was changed by this task. Uncommitted changes from the earlier audio task are still in the working tree.
- Nothing was staged or committed. To undo, restore the `.png.import` files from Git and reopen the project.

## Full inventory

Format is PNG unless shown. Sizes in KB (1,000 bytes). "Imported" is before → after. All listed files passed import, dimension and transparency checks.


### Backgrounds (929): Lossy 0.8

| File | Dimensions | Source | Imported | Direct ref |
|---|---|---:|---:|---|
| `assets/environment/clouds/cloud_cirrus_03.png` | 129×71 | 1.3 | 1.7 → 1.0 | yes |
| `assets/environment/clouds/cloud_cumulus_01.png` | 128×71 | 1.3 | 1.7 → 0.9 | yes |
| `assets/environment/clouds/cloud_cumulus_02.png` | 129×71 | 1.3 | 1.8 → 1.0 | yes |
| `assets/environment/countryside/bushes/bush_berry.png` | 128×128 | 24.1 | 18.7 → 5.6 | yes |
| `assets/environment/countryside/bushes/bush_cozy_green.png` | 280×225 | 144.9 | 109.2 → 31.9 | yes |
| `assets/environment/countryside/bushes/bush_round_green.png` | 70×70 | 3.6 | 0.6 → 0.6 (larger) | yes |
| `assets/environment/countryside/fences/wooden_fence_01.png` | 70×70 | 1.5 | 0.5 → 0.5 (larger) | yes |
| `assets/environment/countryside/fences/wooden_fence_broken.png` | 70×70 | 2.0 | 0.8 → 0.7 | yes |
| `assets/environment/countryside/plants/fern_wild.png` | 256×128 | 29.0 | 20.5 → 5.7 | yes |
| `assets/environment/countryside/plants/flower_purple.png` | 70×70 | 4.0 | 0.8 → 0.8 | no |
| `assets/environment/countryside/plants/flower_yellow.png` | 70×70 | 3.8 | 0.7 → 0.7 (larger) | yes |
| `assets/environment/countryside/plants/grass_clump_dense.png` | 128×128 | 10.1 | 6.9 → 2.5 | yes |
| `assets/environment/countryside/plants/grass_tuft_01.png` | 70×70 | 3.8 | 0.7 → 0.7 (larger) | no |
| `assets/environment/countryside/props/distant_farmhouse.png` | 259×200 | 101.7 | 69.8 → 16.1 | no |
| `assets/environment/countryside/props/distant_windmill.png` | 212×320 | 131.6 | 90.1 → 21.8 | no |
| `assets/environment/countryside/props/fallen_log_01.png` | 70×70 | 3.1 | 1.2 → 0.9 | yes |
| `assets/environment/countryside/props/hay_bale_round.png` | 140×100 | 1.5 | 0.8 → 2.4 (larger) | yes |
| `assets/environment/countryside/props/stone_cluster_small.png` | 256×128 | 5.4 | 3.7 → 1.3 | yes |
| `assets/environment/countryside/props/tree_stump_mossy.png` | 256×128 | 9.0 | 7.0 → 1.3 | no |
| `assets/environment/countryside/signs/wooden_signpost.png` | 114×180 | 23.2 | 17.7 → 4.9 | yes |
| `assets/environment/countryside/trees/tree_birch_illustrated.png` | 202×480 | 117.5 | 97.3 → 31.4 | yes |
| `assets/environment/countryside/trees/tree_birch_silhouette.png` | 278×460 | 251.5 | 181.4 → 49.5 | no |
| `assets/environment/countryside/trees/tree_elm_illustrated.png` | 456×460 | 275.7 | 209.6 → 39.9 | yes |
| `assets/environment/countryside/trees/tree_oak_illustrated.png` | 456×460 | 278.1 | 209.0 → 39.8 | yes |
| `assets/environment/countryside/trees/tree_oak_silhouette.png` | 340×323 | 207.4 | 150.3 → 37.7 | no |
| `assets/environment/countryside/trees/tree_pine_illustrated.png` | 298×480 | 153.8 | 119.8 → 26.8 | yes |
| `assets/environment/countryside/trees/tree_pine_silhouette.png` | 280×460 | 208.9 | 148.5 → 37.7 | no |
| `assets/environment/parallax/countryside_hill_meadow_tex.png` | 512×512 | 436.0 | 286.0 → 32.0 | yes |
| `assets/environment/parallax/layer_02_mountains_illustrated.png` | 2560×560 | 1222.5 | 861.4 → 100.8 | yes |
| `assets/environment/parallax/layer_04_forest_illustrated.png` | 2240×340 | 523.3 | 394.3 → 42.8 | yes |
| `assets/environment/sky/sky_daylight_1920x1200.png` | 1920×1200 | 1077.5 | 889.1 → 21.9 | yes |
| `assets/environment/survival/destroyed_city/background/sunset_sky/sunset_sky_vertical_parallax.png` | 480×800 | 101.5 | 66.7 → 1.3 | no |
| `assets/environment/survival/destroyed_city/buildings/broken_facades/exposed_structures_tileset.png` | 1024×512 | 74.2 | 158.4 → 100.6 | no |
| `assets/environment/survival/destroyed_city/props/barriers_and_fences/concrete_road_barrier_single.png` | 280×92 | 58.0 | 42.5 → 10.3 | no |
| `assets/environment/survival/destroyed_city/props/dead_trees/dead_tree_01.png` | 400×225 | 13.5 | 6.1 → 6.3 (larger) | no |
| `assets/environment/survival/destroyed_city/props/dead_trees/dead_tree_02.png` | 960×540 | 89.5 | 53.6 → 11.5 | no |
| `assets/environment/survival/destroyed_city/props/fallen_branches/fallen_tree_branch_01.png` | 234×234 | 6.6 | 2.4 → 1.7 | no |
| `assets/environment/survival/destroyed_city/props/fallen_branches/fallen_tree_branch_02.png` | 208×218 | 8.7 | 4.6 → 1.8 | no |
| `assets/environment/survival/destroyed_city/props/streetlights/damaged_streetlight.png` | 379×501 | 22.5 | 12.7 → 2.4 | no |
| `assets/environment/survival/finish_line/finish_barricade_left.png` | 170×113 | 36.7 | 27.9 → 4.9 | yes |
| `assets/environment/survival/finish_line/finish_barricade_right.png` | 162×106 | 34.6 | 25.4 → 4.3 | yes |
| `assets/environment/survival/finish_line/finish_building_left.png` | 165×646 | 155.9 | 116.2 → 12.5 | yes |
| `assets/environment/survival/finish_line/finish_building_right.png` | 304×638 | 281.0 | 206.2 → 20.8 | yes |
| `assets/environment/survival/finish_line/finish_dead_tree.png` | 190×395 | 112.5 | 83.0 → 9.0 | yes |
| `assets/environment/survival/finish_line/finish_debris_01.png` | 256×64 | 0.8 | 0.6 → 1.1 (larger) | yes |
| `assets/environment/survival/finish_line/finish_flag_left.png` | 250×179 | 75.2 | 54.9 → 7.0 | yes |
| `assets/environment/survival/finish_line/finish_flag_right.png` | 245×179 | 72.9 | 53.8 → 6.8 | yes |
| `assets/environment/survival/finish_line/finish_footing_left.png` | 165×99 | 28.5 | 21.2 → 2.9 | yes |
| `assets/environment/survival/finish_line/finish_footing_right.png` | 165×99 | 27.1 | 20.4 → 2.7 | yes |
| `assets/environment/survival/finish_line/finish_gate_beam.png` | 680×84 | 2.6 | 1.2 → 8.0 (larger) | yes |
| `assets/environment/survival/finish_line/finish_gate_left.png` | 177×405 | 126.5 | 97.4 → 17.0 | yes |
| `assets/environment/survival/finish_line/finish_gate_right.png` | 178×405 | 127.7 | 97.9 → 17.3 | yes |
| `assets/environment/survival/finish_line/finish_grass_01.png` | 69×44 | 7.4 | 5.0 → 1.7 | yes |
| `assets/environment/survival/finish_line/finish_grass_02.png` | 45×23 | 2.7 | 1.8 → 0.9 | yes |
| `assets/environment/survival/finish_line/finish_hazard_left.png` | 88×123 | 18.5 | 14.9 → 2.6 | yes |
| `assets/environment/survival/finish_line/finish_hazard_right.png` | 88×123 | 18.6 | 14.2 → 2.4 | yes |
| `assets/environment/survival/finish_line/finish_lamp_left.png` | 70×73 | 10.0 | 8.4 → 1.6 | yes |
| `assets/environment/survival/finish_line/finish_lamp_right.png` | 70×73 | 10.1 | 8.3 → 1.5 | yes |
| `assets/environment/survival/finish_line/finish_rocks_01.png` | 37×20 | 1.7 | 1.2 → 0.4 | yes |
| `assets/environment/survival/finish_line/finish_rocks_02.png` | 91×34 | 5.2 | 3.9 → 0.7 | yes |
| `assets/environment/survival/finish_line/finish_rocks_left.png` | 145×45 | 14.2 | 9.9 → 1.5 | yes |
| `assets/environment/survival/finish_line/finish_rocks_right.png` | 205×47 | 20.5 | 14.6 → 2.0 | yes |
| `assets/environment/survival/finish_line/finish_sky.png` | 1774×887 | 1474.2 | 1079.4 → 25.8 | yes |
| `assets/environment/survival/finish_line/finish_skyline.png` | 1774×420 | 20.2 | 17.4 → 24.1 (larger) | yes |
| `assets/environment/survival/wasteland/environment/distant_desert_horizon.png` | 1920×420 | 33.6 | 21.3 → 11.4 | no |
| `assets/environment/survival/wasteland/environment/distant_rib_field.png` | 1000×320 | 45.2 | 32.0 → 18.4 | no |
| `assets/environment/survival/wasteland/environment/foreground_stump_01.png` | 280×340 | 13.7 | 10.3 → 4.8 | no |
| `assets/environment/survival/wasteland/environment/foreground_stump_02.png` | 260×300 | 11.1 | 8.3 → 4.3 | no |
| `assets/environment/survival/wasteland/environment/giant_fossil_skull_landmark.png` | 1100×540 | 101.9 | 66.1 → 33.9 | no |
| `assets/environment/survival/wasteland/environment/midground_totem_stump.png` | 240×280 | 15.6 | 11.6 → 5.5 | no |
| `assets/environment/survival/wasteland/sky/wasteland_cloud_01.png` | 298×123 | 20.2 | 14.7 → 3.3 | no |
| `assets/environment/survival/wasteland/sky/wasteland_cloud_02.png` | 298×123 | 20.2 | 14.7 → 3.3 | no |
| `assets/environment/survival/wasteland/sky/wasteland_cloud_03.png` | 373×111 | 21.7 | 16.3 → 3.9 | no |
| `assets/environment/survival/wasteland/sky/wasteland_cloud_04.png` | 253×106 | 16.6 | 12.2 → 2.9 | no |
| `assets/environment/survival/wasteland/sky/wasteland_cloud_wisp.png` | 900×180 | 18.5 | 20.1 → 8.5 | no |
| `assets/environment/survival/wasteland/sky/wasteland_sky_gradient.png` | 64×1024 | 2.3 | 0.6 → 0.4 | no |
| `assets/environment/survival/wasteland/terrain/landmarks/broken_road_slab_01.png` | 320×112 | 6.2 | 5.8 → 2.8 | no |
| `assets/environment/survival/wasteland/terrain/landmarks/caravan_wreck.png` | 512×512 | 117.1 | 80.6 → 43.9 | no |
| `assets/environment/survival/wasteland/terrain/landmarks/giant_fossil_rib_silhouette.png` | 512×256 | 15.1 | 12.2 → 8.1 | no |
| `assets/environment/survival/wasteland/terrain/landmarks/half_buried_vehicle_wreck.png` | 280×140 | 7.4 | 6.0 → 3.0 | no |
| `assets/environment/survival/wasteland/terrain/vegetation/dead_bush_01.png` | 131×74 | 8.1 | 7.1 → 3.0 | no |
| `assets/environment/survival/wasteland/terrain/vegetation/dead_tree_stump_01.png` | 256×267 | 21.1 | 20.6 → 7.0 | no |
| `assets/environment/survival/wasteland/terrain/vegetation/deadtree3.png` | 256×128 | 9.8 | 8.6 → 2.8 | no |
| `assets/environment/survival/wasteland/terrain/vegetation/deadtree4_0.png` | 256×128 | 6.4 | 5.8 → 1.9 | no |
| `assets/environment/survival/wasteland/terrain/vegetation/dry_dead_branches_01.png` | 256×272 | 10.0 | 7.6 → 3.9 | no |
| `assets/environment/survival/wasteland/terrain/vegetation/dry_dead_branches_02.png` | 256×582 | 14.3 | 10.6 → 6.2 | no |
| `assets/environment/survival/wasteland/terrain/vegetation/dry_dead_branches_03.png` | 256×289 | 12.0 | 8.8 → 4.8 | no |
| `assets/environment/survival/wasteland/terrain/vegetation/dry_dead_branches_04.png` | 256×261 | 12.4 | 9.4 → 4.9 | no |
| `assets/environment/survival/wasteland/terrain/vegetation/dry_dead_branches_05.png` | 256×256 | 10.7 | 8.2 → 4.0 | no |
| `assets/environment/survival/wasteland/terrain/vegetation/dry_grass_tuft.png` | 102×50 | 4.6 | 3.8 → 1.5 | no |
| `assets/environment/survival/wasteland/terrain/vegetation/treedead3_1.png` | 157×215 | 22.8 | 21.2 → 8.8 | no |
| `assets/environments/heaven/architecture/heaven_arch_stained_glass.png` | 320×320 | 10.2 | 5.2 → 15.9 (larger) | no |
| `assets/environments/heaven/architecture/heaven_arch_stained_glass_v2.png` | 240×360 | 188.3 | 136.0 → 31.8 | yes |
| `assets/environments/heaven/architecture/heaven_column_corinthian_gold.png` | 210×938 | 124.7 | 96.0 → 12.8 | yes |
| `assets/environments/heaven/architecture/heaven_floating_island_left.png` | 300×250 | 80.4 | 69.7 → 21.5 | no |
| `assets/environments/heaven/architecture/heaven_floating_island_left_v2.png` | 380×351 | 187.8 | 143.0 → 42.5 | yes |
| `assets/environments/heaven/architecture/heaven_floating_island_right.png` | 340×260 | 91.0 | 75.3 → 17.9 | no |
| `assets/environments/heaven/architecture/heaven_floating_island_right_v2.png` | 385×420 | 233.2 | 176.0 → 51.5 | yes |
| `assets/environments/heaven/architecture/heaven_golden_archway.png` | 800×700 | 145.5 | 93.9 → 16.2 | yes |
| `assets/environments/heaven/architecture/heaven_golden_archway_front.png` | 800×700 | 70.0 | 72.7 → 25.5 | yes |
| `assets/environments/heaven/architecture/heaven_grand_palace_v2.png` | 920×492 | 502.1 | 345.4 → 75.6 | yes |
| `assets/environments/heaven/architecture/heaven_palace_column.png` | 210×938 | 124.9 | 96.6 → 13.0 | yes |
| `assets/environments/heaven/decorations/celestial_garden_bed.png` | 420×130 | 5.3 | 2.7 → 9.3 (larger) | no |
| `assets/environments/heaven/decorations/celestial_garden_bed_v2.png` | 460×207 | 174.7 | 133.9 → 32.5 | yes |
| `assets/environments/heaven/decorations/celestial_planter_urn.png` | 180×240 | 2.9 | 1.5 → 4.7 (larger) | no |
| `assets/environments/heaven/decorations/celestial_planter_urn_v2.png` | 179×260 | 76.9 | 60.1 → 17.1 | yes |
| `assets/environments/heaven/decorations/flowers/flower_01.png` | 110×100 | 1.0 | 0.6 → 1.5 (larger) | yes |
| `assets/environments/heaven/decorations/flowers/flower_02.png` | 110×100 | 0.9 | 0.6 → 1.4 (larger) | yes |
| `assets/environments/heaven/decorations/flowers/flower_03.png` | 110×100 | 1.0 | 0.6 → 1.5 (larger) | yes |
| `assets/environments/heaven/decorations/flowers/flower_04.png` | 110×100 | 0.9 | 0.6 → 1.4 (larger) | yes |
| `assets/environments/heaven/decorations/flowers/flower_05.png` | 110×100 | 1.0 | 0.6 → 1.5 (larger) | yes |
| `assets/environments/heaven/decorations/flowers/flower_06.png` | 110×100 | 0.9 | 0.6 → 1.4 (larger) | yes |
| `assets/environments/heaven/decorations/flowers/flower_07.png` | 110×100 | 1.0 | 0.6 → 1.5 (larger) | yes |
| `assets/environments/heaven/decorations/flowers/flower_08.png` | 110×100 | 0.9 | 0.6 → 1.4 (larger) | yes |
| `assets/environments/heaven/decorations/heaven_angel_statue.png` | 900×900 | 152.0 | 105.3 → 26.6 | yes |
| `assets/environments/heaven/sky/puffy_sky_blue_01.png` | 1920×1080 | 11.2 | 1.9 → 11.1 (larger) | yes |
| `assets/environments/hell/architecture/banners/banner_wave_strip35.png` | 776×945 | 465.4 | 488.4 → 123.9 | yes |
| `assets/environments/hell/architecture/banners/hell_skull_banner_left.png` | 90×210 | 41.3 | 34.7 → 6.5 | yes |
| `assets/environments/hell/architecture/banners/hell_skull_banner_right.png` | 90×210 | 38.3 | 31.6 → 5.4 | yes |
| `assets/environments/hell/architecture/braziers/brazier_fire_strip26.png` | 1096×588 | 379.8 | 420.1 → 100.8 | yes |
| `assets/environments/hell/architecture/cages/hell_hanging_cage_skeleton.png` | 100×120 | 21.5 | 17.5 → 3.3 | yes |
| `assets/environments/hell/architecture/chains/hell_cavern_ceiling_chains.png` | 1600×200 | 548.3 | 448.7 → 97.7 | yes |
| `assets/environments/hell/architecture/torches/torch_burn_strip26.png` | 312×692 | 154.9 | 167.9 → 47.1 | yes |
| `assets/environments/hell/background/blood_moon/hell_blood_moon.png` | 180×170 | 55.8 | 45.6 → 7.2 | yes |
| `assets/environments/hell/background/distant_mountains/hell_volcanic_ridges_left.png` | 560×280 | 300.9 | 243.2 → 35.3 | yes |
| `assets/environments/hell/background/distant_mountains/hell_volcanic_ridges_right.png` | 460×280 | 256.3 | 204.0 → 28.5 | yes |
| `assets/environments/hell/background/fortress/hell_giant_demon_fortress.png` | 420×350 | 283.5 | 227.4 → 32.1 | yes |
| `assets/environments/hell/background/sky/hell_sky_crimson_panorama.png` | 1440×720 | 1479.9 | 1160.5 → 249.0 | yes |
| `assets/environments/hell/foreground/skulls/skulls_cluster_prop.png` | 258×220 | 110.2 | 74.8 → 16.9 | yes |
| `assets/environments/hell/midground/lavafalls/hell_lavafall_cascade_left.png` | 140×200 | 54.8 | 44.6 → 6.4 | yes |
| `assets/environments/hell/midground/lavafalls/hell_lavafall_cascade_right.png` | 130×200 | 53.7 | 43.5 → 7.0 | yes |
| `assets/modes/indian_roadways/common/roads/indian_checkpoint_toll_booth.png` | 720×600 | 24.8 | 17.4 → 16.6 | no |
| `assets/modes/indian_roadways/common/roads/indian_parallax_deccan_plateau.png` | 1920×720 | 17.5 | 10.9 → 7.2 | no |
| `assets/modes/indian_roadways/common/roads/indian_parallax_rann_kutch.png` | 1920×720 | 74.0 | 47.4 → 13.4 | yes |
| `assets/modes/indian_roadways/common/roads/indian_parallax_rural_plains.png` | 1920×720 | 69.2 | 56.9 → 32.2 | yes |
| `assets/modes/indian_roadways/common/roads/indian_parallax_tamil_nadu_coast.png` | 1920×720 | 36.0 | 17.1 → 17.0 | no |
| `assets/modes/indian_roadways/common/roads/indian_parallax_thar_desert.png` | 1920×720 | 10.3 | 4.0 → 7.8 (larger) | no |
| `assets/modes/indian_roadways/common/roads/indian_parallax_western_ghats.png` | 1920×720 | 55.1 | 25.9 → 18.9 | no |
| `assets/modes/indian_roadways/common/roads/indian_parallax_western_ghats_lush.png` | 1920×720 | 55.1 | 25.9 → 18.9 | no |
| `assets/modes/indian_roadways/common/roads/indian_roadside_auto_rickshaw.png` | 649×468 | 65.6 | 32.7 → 33.4 (larger) | no |
| `assets/modes/indian_roadways/common/roads/indian_roadside_banyan_tree.png` | 950×950 | 137.4 | 112.0 → 36.0 | yes |
| `assets/modes/indian_roadways/common/roads/indian_roadside_coconut_tree.png` | 900×900 | 78.1 | 77.6 → 46.7 | yes |
| `assets/modes/indian_roadways/common/roads/indian_roadside_dhaba_stall.png` | 800×500 | 30.8 | 20.0 → 17.8 | yes |
| `assets/modes/indian_roadways/common/roads/indian_roadside_tea_stall.png` | 600×500 | 22.4 | 15.9 → 14.2 | yes |
| `assets/modes/indian_roadways/common/roads/indian_sky_tropical.png` | 1280×720 | 5.3 | 0.1 → 1.9 (larger) | yes |
| `assets/modes/indian_roadways/common/roads/tropical_roadside_banyan_tree.png` | 950×950 | 137.4 | 112.0 → 36.0 | yes |
| `assets/modes/indian_roadways/common/roads/tropical_roadside_coconut_tree.png` | 900×900 | 78.1 | 77.6 → 46.7 | yes |
| `assets/modes/indian_roadways/common/roads/visual_upgrade_v2/indian_auto_rickshaw_painted.png` | 279×180 | 76.7 | 60.3 → 16.8 | no |
| `assets/modes/indian_roadways/common/roads/visual_upgrade_v2/indian_checkpoint_toll_booth.png` | 720×600 | 24.8 | 17.4 → 16.6 | yes |
| `assets/modes/indian_roadways/common/roads/visual_upgrade_v2/indian_parallax_deccan_plateau.png` | 1920×720 | 30.5 | 11.9 → 12.2 (larger) | no |
| `assets/modes/indian_roadways/common/roads/visual_upgrade_v2/indian_parallax_rann_kutch.png` | 1920×720 | 12.3 | 3.8 → 8.9 (larger) | no |
| `assets/modes/indian_roadways/common/roads/visual_upgrade_v2/indian_parallax_rural_plains.png` | 1920×720 | 39.8 | 18.9 → 18.8 | no |
| `assets/modes/indian_roadways/common/roads/visual_upgrade_v2/indian_parallax_tamil_nadu_coast.png` | 1920×720 | 36.0 | 17.1 → 17.0 | yes |
| `assets/modes/indian_roadways/common/roads/visual_upgrade_v2/indian_parallax_thar_desert.png` | 1920×720 | 33.7 | 14.4 → 13.7 | no |
| `assets/modes/indian_roadways/common/roads/visual_upgrade_v2/indian_parallax_western_ghats.png` | 1920×720 | 55.1 | 25.9 → 18.9 | no |
| `assets/modes/indian_roadways/common/roads/visual_upgrade_v2/indian_parallax_western_ghats_lush.png` | 1920×720 | 55.1 | 25.9 → 18.9 | no |
| `assets/modes/indian_roadways/common/roads/visual_upgrade_v2/indian_roadside_auto_rickshaw.png` | 649×468 | 65.6 | 32.7 → 33.4 (larger) | no |
| `assets/modes/indian_roadways/common/roads/visual_upgrade_v2/indian_roadside_banyan_tree.png` | 950×950 | 137.4 | 112.0 → 36.0 | no |
| `assets/modes/indian_roadways/common/roads/visual_upgrade_v2/indian_roadside_coconut_tree.png` | 900×900 | 78.1 | 77.6 → 46.7 | no |
| `assets/modes/indian_roadways/common/roads/visual_upgrade_v2/indian_roadside_dhaba_stall.png` | 800×500 | 30.8 | 20.0 → 17.8 | no |
| `assets/modes/indian_roadways/common/roads/visual_upgrade_v2/indian_roadside_tea_stall.png` | 600×500 | 22.4 | 15.9 → 14.2 | no |
| `assets/modes/indian_roadways/common/roads/visual_upgrade_v2/indian_sky_tropical.png` | 1920×720 | 76.0 | 49.8 → 8.6 | yes |
| `assets/modes/indian_roadways/common/roads/visual_upgrade_v2/tropical_roadside_banyan_tree.png` | 950×950 | 137.4 | 112.0 → 36.0 | no |
| `assets/modes/indian_roadways/common/roads/visual_upgrade_v2/tropical_roadside_coconut_tree.png` | 900×900 | 78.1 | 77.6 → 46.7 | no |
| `assets/modes/indian_roadways/maps/optional/map_02/backgrounds/central_goa/dist_central_goa.png` | 1280×395 | 581.0 | 397.3 → 53.0 | no |
| `assets/modes/indian_roadways/maps/optional/map_02/backgrounds/central_goa/mid_central_goa.png` | 1920×440 | 1370.5 | 881.0 → 167.1 | no |
| `assets/modes/indian_roadways/maps/optional/map_02/backgrounds/east_goa/dist_east_goa.png` | 1920×425 | 1151.2 | 776.7 → 113.0 | no |
| `assets/modes/indian_roadways/maps/optional/map_02/backgrounds/east_goa/mid_east_goa.png` | 1920×405 | 1677.9 | 1074.6 → 275.1 | no |
| `assets/modes/indian_roadways/maps/optional/map_02/backgrounds/landmarks/basilica_of_bom_jesus.png` | 990×712 | 761.5 | 527.0 → 63.4 | yes |
| `assets/modes/indian_roadways/maps/optional/map_02/backgrounds/landmarks/cabo_de_rama_cliff_fort.png` | 751×620 | 869.8 | 552.8 → 100.4 | yes |
| `assets/modes/indian_roadways/maps/optional/map_02/backgrounds/landmarks/chapora_fort.png` | 751×620 | 858.5 | 541.9 → 96.4 | yes |
| `assets/modes/indian_roadways/maps/optional/map_02/backgrounds/landmarks/fontainhas_colourful_houses.png` | 1058×440 | 788.2 | 503.1 → 83.7 | yes |
| `assets/modes/indian_roadways/maps/optional/map_02/backgrounds/landmarks/fort_aguada_lighthouse.png` | 964×986 | 705.6 | 472.2 → 54.7 | yes |
| `assets/modes/indian_roadways/maps/optional/map_02/backgrounds/landmarks/mangueshi_temple.png` | 941×680 | 935.4 | 604.0 → 108.3 | yes |
| `assets/modes/indian_roadways/maps/optional/map_02/backgrounds/landmarks/panaji_immaculate_conception.png` | 744×760 | 515.3 | 364.0 → 29.8 | yes |
| `assets/modes/indian_roadways/maps/optional/map_02/backgrounds/landmarks/reis_magos_fort.png` | 751×620 | 869.2 | 559.9 → 99.6 | yes |
| `assets/modes/indian_roadways/maps/optional/map_02/backgrounds/landmarks/se_cathedral.png` | 990×655 | 640.0 | 454.3 → 58.9 | yes |
| `assets/modes/indian_roadways/maps/optional/map_02/backgrounds/landmarks/st_anthony_church_cabo_de_rama.png` | 990×775 | 732.6 | 506.2 → 59.4 | yes |
| `assets/modes/indian_roadways/maps/optional/map_02/backgrounds/landmarks/st_augustine_tower.png` | 733×988 | 525.3 | 355.9 → 51.6 | yes |
| `assets/modes/indian_roadways/maps/optional/map_02/backgrounds/north_goa/dist_north_goa.png` | 1280×395 | 805.8 | 528.7 → 63.4 | yes |
| `assets/modes/indian_roadways/maps/optional/map_02/backgrounds/north_goa/mid_north_goa.png` | 1920×395 | 1321.4 | 902.9 → 239.1 | no |
| `assets/modes/indian_roadways/maps/optional/map_02/backgrounds/props/bush_hibiscus_painterly.png` | 192×147 | 67.8 | 59.8 → 20.8 | yes |
| `assets/modes/indian_roadways/maps/optional/map_02/backgrounds/props/prop_goa_portuguese_villa.png` | 360×205 | 118.1 | 87.3 → 15.3 | yes |
| `assets/modes/indian_roadways/maps/optional/map_02/backgrounds/sky/clouds_goa_day.png` | 1280×240 | 142.6 | 126.6 → 28.1 | yes |
| `assets/modes/indian_roadways/maps/optional/map_02/backgrounds/sky/clouds_goa_monsoon.png` | 1280×240 | 211.3 | 172.6 → 31.0 | yes |
| `assets/modes/indian_roadways/maps/optional/map_02/backgrounds/sky/sky_goa_forest.png` | 1280×720 | 5.9 | 0.9 → 4.6 (larger) | no |
| `assets/modes/indian_roadways/maps/optional/map_02/backgrounds/sky/sky_goa_sunset.png` | 1280×720 | 5.9 | 0.9 → 5.8 (larger) | yes |
| `assets/modes/indian_roadways/maps/optional/map_02/backgrounds/sky/sky_goa_tropical.png` | 1280×720 | 5.9 | 0.9 → 5.6 (larger) | yes |
| `assets/modes/indian_roadways/maps/optional/map_02/backgrounds/south_goa/dist_south_goa.png` | 1920×405 | 665.1 | 468.1 → 54.1 | yes |
| `assets/modes/indian_roadways/maps/optional/map_02/backgrounds/south_goa/mid_south_goa.png` | 1280×395 | 437.1 | 440.8 → 161.4 | yes |
| `assets/modes/indian_roadways/maps/optional/map_02/backgrounds/waterfalls/dudhsagar_cliff_backdrop.png` | 586×450 | 535.1 | 351.2 → 70.2 | yes |
| `assets/modes/indian_roadways/maps/optional/map_02/locations/buildings/house_goa_coastal_pink.png` | 290×210 | 1.2 | 0.5 → 1.7 (larger) | no |
| `assets/modes/indian_roadways/maps/optional/map_02/locations/buildings/house_goa_fontainhas_blue.png` | 260×200 | 2.4 | 1.4 → 2.6 (larger) | no |
| `assets/modes/indian_roadways/maps/optional/map_02/locations/buildings/house_goa_fontainhas_yellow.png` | 280×220 | 1.8 | 0.7 → 2.8 (larger) | no |
| `assets/modes/indian_roadways/maps/optional/map_02/locations/buildings/house_goa_laterite_cottage.png` | 240×170 | 1.4 | 0.8 → 1.8 (larger) | no |
| `assets/modes/indian_roadways/maps/optional/map_02/locations/buildings/house_goa_modern_tropical_villa.png` | 290×220 | 1.4 | 0.7 → 1.8 (larger) | no |
| `assets/modes/indian_roadways/maps/optional/map_02/locations/buildings/house_goa_white_chapel_residence.png` | 270×230 | 3.9 | 2.2 → 1.9 | no |
| `assets/modes/indian_roadways/maps/optional/map_02/locations/inland_goa/dudhsagar_waterfalls.png` | 833×1024 | 286.4 | 195.6 → 60.7 | no |
| `assets/modes/indian_roadways/maps/optional/map_02/locations/inland_goa/mangueshi_temple.png` | 1024×711 | 166.0 | 125.5 → 48.4 | no |
| `assets/modes/indian_roadways/maps/optional/map_02/locations/inland_goa/mollem_forest_environment.png` | 1920×600 | 23.3 | 17.7 → 11.8 | no |
| `assets/modes/indian_roadways/maps/optional/map_02/locations/landmarks/basilica_of_bom_jesus_vector.png` | 380×320 | 2.9 | 1.1 → 2.2 (larger) | no |
| `assets/modes/indian_roadways/maps/optional/map_02/locations/landmarks/fort_aguada_lighthouse_vector.png` | 1002×1024 | 121.0 | 84.4 → 32.7 | no |
| `assets/modes/indian_roadways/maps/optional/map_02/locations/landmarks/our_lady_immaculate_conception_vector.png` | 340×360 | 5.2 | 2.8 → 3.1 (larger) | no |
| `assets/modes/indian_roadways/maps/optional/map_02/locations/roadside_props/prop_goa_fishing_canoe.png` | 180×80 | 1.0 | 0.8 → 1.0 (larger) | no |
| `assets/modes/indian_roadways/maps/optional/map_02/locations/roadside_props/prop_goa_laterite_wall.png` | 160×70 | 0.3 | 0.2 → 0.5 (larger) | no |
| `assets/modes/indian_roadways/maps/optional/map_02/locations/roadside_props/prop_goa_surfboard_rack.png` | 150×120 | 1.0 | 0.9 → 1.0 (larger) | no |
| `assets/modes/indian_roadways/maps/optional/map_02/locations/shops/shop_goa_beach_shack.png` | 200×140 | 1.9 | 1.2 → 1.9 (larger) | no |
| `assets/modes/indian_roadways/maps/optional/map_02/locations/shops/shop_goa_cashew_spice_stall.png` | 170×120 | 1.1 | 0.5 → 0.9 (larger) | no |
| `assets/modes/indian_roadways/maps/optional/map_02/locations/shops/shop_goa_pao_bakery.png` | 180×130 | 1.4 | 0.5 → 1.3 (larger) | no |
| `assets/modes/indian_roadways/maps/optional/map_02/locations/shops/shop_goa_seafood_tavern.png` | 190×140 | 1.0 | 0.6 → 1.2 (larger) | no |
| `assets/modes/indian_roadways/maps/optional/map_02/locations/south_goa/benaulim_beach.png` | 500×350 | 9.1 | 6.5 → 4.7 | no |
| `assets/modes/indian_roadways/maps/optional/map_02/locations/south_goa/cabo_de_rama_fort.png` | 520×380 | 2.6 | 1.0 → 2.0 (larger) | no |
| `assets/modes/indian_roadways/maps/optional/map_02/locations/south_goa/cavelossim_beach.png` | 500×350 | 9.1 | 6.5 → 4.7 | no |
| `assets/modes/indian_roadways/maps/optional/map_02/locations/south_goa/colva_beach.png` | 500×350 | 9.1 | 6.5 → 4.7 | no |
| `assets/modes/indian_roadways/maps/optional/map_02/locations/south_goa/holy_spirit_church.png` | 480×460 | 3.5 | 1.5 → 2.6 (larger) | no |
| `assets/modes/indian_roadways/maps/optional/map_02/locations/south_goa/margao_town_architecture.png` | 500×380 | 4.2 | 1.8 → 3.9 (larger) | no |
| `assets/modes/indian_roadways/maps/optional/map_02/locations/south_goa/palolem_beach.png` | 1024×649 | 400.1 | 336.7 → 130.1 | yes |
| `assets/modes/indian_roadways/maps/optional/map_02/locations/south_goa/st_anthony_church_cabo_de_rama.png` | 1024×809 | 150.7 | 103.9 → 37.2 | no |
| `assets/modes/indian_roadways/maps/optional/map_02/locations/v3/foreground/fg_coastal_rocks_3.png` | 479×280 | 286.6 | 193.1 → 42.2 | yes |
| `assets/modes/indian_roadways/maps/optional/map_02/locations/v3/foreground/fg_grass_ferns_2.png` | 637×240 | 324.3 | 221.7 → 49.8 | yes |
| `assets/modes/indian_roadways/maps/optional/map_02/locations/v3/foreground/fg_grass_flowers_1.png` | 180×75 | 9.4 | 9.5 → 3.7 | no |
| `assets/modes/indian_roadways/maps/optional/map_02/locations/v3/props/bush_hibiscus_cluster.png` | 200×140 | 8.0 | 5.7 → 4.0 | no |
| `assets/modes/indian_roadways/maps/optional/map_02/locations/v3/props/cabo_de_rama_cliff_fort.png` | 640×420 | 32.5 | 23.4 → 14.5 | no |
| `assets/modes/indian_roadways/maps/optional/map_02/locations/v3/props/house_laterite_heritage.png` | 1013×420 | 788.3 | 515.2 → 86.9 | yes |
| `assets/modes/indian_roadways/maps/optional/map_02/locations/v3/props/house_portuguese_cobalt.png` | 1013×420 | 798.6 | 530.1 → 96.0 | yes |
| `assets/modes/indian_roadways/maps/optional/map_02/locations/v3/props/house_portuguese_coral.png` | 1013×420 | 789.1 | 525.3 → 87.3 | yes |
| `assets/modes/indian_roadways/maps/optional/map_02/locations/v3/props/house_portuguese_ochre.png` | 1013×420 | 789.4 | 507.3 → 83.6 | yes |
| `assets/modes/indian_roadways/maps/optional/map_02/locations/v3/props/panaji_immaculate_conception.png` | 500×480 | 9.6 | 5.2 → 6.7 (larger) | no |
| `assets/modes/indian_roadways/maps/optional/map_02/locations/v3/props/prop_beach_shack.png` | 320×220 | 51.6 | 44.0 → 9.1 | yes |
| `assets/modes/indian_roadways/maps/optional/map_02/locations/v3/props/prop_coastal_cliff_rock.png` | 479×280 | 278.2 | 183.4 → 39.2 | no |
| `assets/modes/indian_roadways/maps/optional/map_02/locations/v3/props/prop_fishing_boat.png` | 760×353 | 139.7 | 103.8 → 17.9 | yes |
| `assets/modes/indian_roadways/maps/optional/map_02/locations/v3/props/prop_goa_arch_welcome.png` | 440×320 | 8.0 | 4.6 → 3.7 | yes |
| `assets/modes/indian_roadways/maps/optional/map_02/locations/v3/props/prop_pao_bakery.png` | 760×585 | 441.6 | 309.4 → 29.3 | yes |
| `assets/modes/indian_roadways/maps/optional/map_02/locations/v3/props/prop_stone_culvert.png` | 760×348 | 205.7 | 139.5 → 11.3 | yes |
| `assets/modes/indian_roadways/maps/optional/map_02/locations/v3/props/tree_banyan_rain.png` | 657×520 | 610.4 | 425.0 → 106.9 | yes |
| `assets/modes/indian_roadways/maps/optional/map_02/locations/v3/props/tree_cashew_gulmohar.png` | 684×480 | 549.8 | 395.7 → 92.3 | yes |
| `assets/modes/indian_roadways/maps/optional/map_02/locations/v3/props/tree_coconut_double.png` | 549×616 | 417.4 | 314.5 → 85.6 | yes |
| `assets/modes/indian_roadways/maps/optional/map_02/locations/v3/props/tree_coconut_lean_left.png` | 398×616 | 268.8 | 200.3 → 49.6 | yes |
| `assets/modes/indian_roadways/maps/optional/map_02/locations/v3/props/tree_coconut_lean_right.png` | 398×616 | 269.4 | 201.1 → 49.7 | yes |
| `assets/modes/indian_roadways/maps/optional/map_02/locations/vegetation/shrub_goa_croton_variegated.png` | 130×100 | 2.6 | 2.2 → 1.7 | no |
| `assets/modes/indian_roadways/maps/optional/map_02/locations/vegetation/shrub_goa_tropical_hibiscus.png` | 140×110 | 2.9 | 1.8 → 1.9 (larger) | no |
| `assets/modes/indian_roadways/maps/optional/map_02/locations/vegetation/tree_goa_cashew_fruiting.png` | 240×220 | 5.2 | 3.6 → 2.9 | no |
| `assets/modes/indian_roadways/maps/optional/map_02/locations/vegetation/tree_goa_coconut_beach.png` | 210×290 | 8.9 | 6.6 → 4.1 | no |
| `assets/modes/indian_roadways/maps/optional/map_02/locations/vegetation/tree_goa_frangipani_champa.png` | 180×190 | 2.9 | 1.9 → 2.0 (larger) | no |
| `assets/modes/indian_roadways/maps/optional/map_02/locations/vegetation/tree_goa_rain_tree.png` | 300×250 | 4.0 | 2.4 → 2.8 (larger) | no |
| `assets/modes/indian_roadways/maps/optional/map_03/backgrounds/forest/dist_forest.png` | 1280×410 | 714.4 | 484.8 → 52.3 | no |
| `assets/modes/indian_roadways/maps/optional/map_03/backgrounds/forest/mid_forest.png` | 1280×380 | 750.6 | 512.2 → 57.9 | no |
| `assets/modes/indian_roadways/maps/optional/map_03/backgrounds/kochi/dist_kochi.png` | 1280×385 | 607.3 | 440.4 → 64.5 | yes |
| `assets/modes/indian_roadways/maps/optional/map_03/backgrounds/kochi/mid_kochi.png` | 1280×385 | 724.4 | 498.5 → 102.9 | no |
| `assets/modes/indian_roadways/maps/optional/map_03/backgrounds/midlands/dist_kothamangalam.png` | 1280×400 | 700.7 | 476.2 → 50.9 | no |
| `assets/modes/indian_roadways/maps/optional/map_03/backgrounds/midlands/dist_muvattupuzha.png` | 1280×395 | 629.8 | 428.3 → 46.7 | no |
| `assets/modes/indian_roadways/maps/optional/map_03/backgrounds/midlands/mid_kothamangalam.png` | 1280×395 | 823.2 | 560.3 → 112.9 | no |
| `assets/modes/indian_roadways/maps/optional/map_03/backgrounds/midlands/mid_muvattupuzha.png` | 1280×395 | 822.6 | 559.8 → 112.5 | no |
| `assets/modes/indian_roadways/maps/optional/map_03/backgrounds/munnar/dist_munnar.png` | 1280×425 | 821.9 | 559.7 → 70.8 | no |
| `assets/modes/indian_roadways/maps/optional/map_03/backgrounds/munnar/dist_pallivasal.png` | 1280×425 | 823.6 | 559.3 → 70.2 | yes |
| `assets/modes/indian_roadways/maps/optional/map_03/backgrounds/munnar/mid_adimali.png` | 1280×395 | 739.9 | 511.3 → 49.8 | yes |
| `assets/modes/indian_roadways/maps/optional/map_03/backgrounds/munnar/mid_munnar.png` | 1280×395 | 844.8 | 552.5 → 65.9 | no |
| `assets/modes/indian_roadways/maps/optional/map_03/backgrounds/munnar/mid_pallivasal.png` | 1280×395 | 845.3 | 552.1 → 64.4 | no |
| `assets/modes/indian_roadways/maps/optional/map_03/backgrounds/props/bush_tea_row.png` | 227×86 | 22.0 | 17.0 → 7.6 | no |
| `assets/modes/indian_roadways/maps/optional/map_03/backgrounds/props/fg_fern_tuft.png` | 116×55 | 7.1 | 5.6 → 3.0 | yes |
| `assets/modes/indian_roadways/maps/optional/map_03/backgrounds/props/fg_wet_boulders.png` | 479×280 | 286.6 | 193.1 → 42.2 | yes |
| `assets/modes/indian_roadways/maps/optional/map_03/backgrounds/props/tree_banana_cluster.png` | 165×289 | 63.8 | 46.7 → 9.8 | no |
| `assets/modes/indian_roadways/maps/optional/map_03/backgrounds/props/tree_coconut_palm.png` | 398×616 | 269.4 | 201.1 → 49.7 | yes |
| `assets/modes/indian_roadways/maps/optional/map_03/backgrounds/props/tree_tropical_jungle.png` | 629×500 | 513.9 | 352.7 → 90.1 | yes |
| `assets/modes/indian_roadways/maps/optional/map_03/backgrounds/sky/clouds_kerala_day.png` | 1280×290 | 207.4 | 167.0 → 29.1 | yes |
| `assets/modes/indian_roadways/maps/optional/map_03/backgrounds/sky/clouds_kerala_monsoon.png` | 1280×240 | 211.3 | 172.6 → 31.0 | yes |
| `assets/modes/indian_roadways/maps/optional/map_03/backgrounds/sky/sky_kerala_highlands.png` | 1280×720 | 573.8 | 420.8 → 5.1 | yes |
| `assets/modes/indian_roadways/maps/optional/map_03/backgrounds/sky/sky_kerala_tropical.png` | 1280×720 | 564.7 | 426.6 → 6.4 | yes |
| `assets/modes/indian_roadways/maps/optional/map_03/backgrounds/waterfalls/cheeyappara_cliff_backdrop.png` | 580×365 | 376.7 | 244.1 → 26.1 | yes |
| `assets/modes/indian_roadways/maps/optional/map_03/backgrounds/waterfalls/dist_cheeyappara.png` | 1280×415 | 858.3 | 569.6 → 64.4 | no |
| `assets/modes/indian_roadways/maps/optional/map_03/backgrounds/waterfalls/dist_gorge.png` | 1280×440 | 892.9 | 672.3 → 48.9 | yes |
| `assets/modes/indian_roadways/maps/optional/map_03/backgrounds/waterfalls/mid_gorge.png` | 1280×385 | 824.4 | 550.4 → 64.1 | no |
| `assets/modes/indian_roadways/maps/optional/map_03/backgrounds/waterfalls/valara_cliff_backdrop.png` | 560×360 | 344.7 | 229.2 → 23.6 | yes |
| `assets/modes/indian_roadways/maps/optional/map_03/locations/alleppey_houseboat_backwaters.png` | 520×350 | 5.6 | 3.2 → 3.7 (larger) | no |
| `assets/modes/indian_roadways/maps/optional/map_03/locations/buildings/house_kerala_backwater_hut.png` | 250×170 | 2.0 | 1.4 → 1.4 (larger) | no |
| `assets/modes/indian_roadways/maps/optional/map_03/locations/buildings/house_kerala_coastal_fisherman.png` | 240×170 | 1.2 | 0.7 → 1.3 (larger) | no |
| `assets/modes/indian_roadways/maps/optional/map_03/locations/buildings/house_kerala_colonial_bungalow.png` | 290×200 | 1.3 | 0.7 → 1.5 (larger) | no |
| `assets/modes/indian_roadways/maps/optional/map_03/locations/buildings/house_kerala_nalukettu.png` | 280×210 | 1.9 | 1.0 → 2.1 (larger) | no |
| `assets/modes/indian_roadways/maps/optional/map_03/locations/buildings/house_kerala_tea_estate_cottage.png` | 260×190 | 1.6 | 0.9 → 1.4 (larger) | no |
| `assets/modes/indian_roadways/maps/optional/map_03/locations/buildings/house_kerala_traditional_tharavadu.png` | 320×240 | 1.5 | 0.7 → 1.4 (larger) | no |
| `assets/modes/indian_roadways/maps/optional/map_03/locations/landmarks/alleppey_houseboat_vector.png` | 380×240 | 4.0 | 3.1 → 2.5 | no |
| `assets/modes/indian_roadways/maps/optional/map_03/locations/landmarks/athirappilly_waterfalls.png` | 520×350 | 13.3 | 10.7 → 7.1 | no |
| `assets/modes/indian_roadways/maps/optional/map_03/locations/landmarks/bekal_fort_bastion.png` | 480×320 | 4.6 | 2.3 → 2.6 (larger) | no |
| `assets/modes/indian_roadways/maps/optional/map_03/locations/landmarks/chinese_fishing_nets_vector.png` | 360×320 | 6.4 | 4.2 → 4.0 | no |
| `assets/modes/indian_roadways/maps/optional/map_03/locations/landmarks/mattancherry_palace.png` | 500×320 | 3.3 | 1.6 → 4.1 (larger) | no |
| `assets/modes/indian_roadways/maps/optional/map_03/locations/landmarks/munnar_tea_estates_vector.png` | 360×220 | 7.5 | 5.2 → 2.8 | no |
| `assets/modes/indian_roadways/maps/optional/map_03/locations/landmarks/padmanabhaswamy_temple.png` | 420×420 | 4.4 | 2.0 → 6.1 (larger) | no |
| `assets/modes/indian_roadways/maps/optional/map_03/locations/munnar_tea_plantations.png` | 520×360 | 21.5 | 12.0 → 5.9 | no |
| `assets/modes/indian_roadways/maps/optional/map_03/locations/roadside_props/prop_kerala_coir_drying.png` | 160×90 | 0.3 | 0.2 → 0.6 (larger) | no |
| `assets/modes/indian_roadways/maps/optional/map_03/locations/roadside_props/prop_kerala_snake_boat_prow.png` | 180×120 | 2.8 | 2.3 → 1.4 | no |
| `assets/modes/indian_roadways/maps/optional/map_03/locations/roadside_props/prop_kerala_uruli_flowers.png` | 120×80 | 1.0 | 0.8 → 0.8 (larger) | no |
| `assets/modes/indian_roadways/maps/optional/map_03/locations/shops/shop_kerala_banana_chips.png` | 160×130 | 1.4 | 0.6 → 0.7 (larger) | no |
| `assets/modes/indian_roadways/maps/optional/map_03/locations/shops/shop_kerala_spice_trading.png` | 170×120 | 2.2 | 1.1 → 1.0 | no |
| `assets/modes/indian_roadways/maps/optional/map_03/locations/shops/shop_kerala_thattukada.png` | 180×130 | 0.9 | 0.5 → 0.8 (larger) | no |
| `assets/modes/indian_roadways/maps/optional/map_03/locations/shops/shop_kerala_toddy_shappu.png` | 200×140 | 1.5 | 0.8 → 1.4 (larger) | no |
| `assets/modes/indian_roadways/maps/optional/map_03/locations/v3/attached_landmarks/aluva-shiva-temple.png` | 760×432 | 349.5 | 243.6 → 28.6 | yes |
| `assets/modes/indian_roadways/maps/optional/map_03/locations/v3/attached_landmarks/chottanikkara-temple.png` | 760×642 | 415.0 | 290.4 → 33.8 | yes |
| `assets/modes/indian_roadways/maps/optional/map_03/locations/v3/attached_landmarks/hill-palace.png` | 760×642 | 572.5 | 405.1 → 49.0 | yes |
| `assets/modes/indian_roadways/maps/optional/map_03/locations/v3/attached_landmarks/kozhikode-mosque.png` | 380×301 | 35.7 | 27.5 → 11.6 | no |
| `assets/modes/indian_roadways/maps/optional/map_03/locations/v3/attached_landmarks/mar-thomas-church.png` | 760×648 | 427.3 | 294.0 → 33.9 | yes |
| `assets/modes/indian_roadways/maps/optional/map_03/locations/v3/attached_landmarks/mattancherry-palace.png` | 760×396 | 369.4 | 255.8 → 30.1 | yes |
| `assets/modes/indian_roadways/maps/optional/map_03/locations/v3/attached_landmarks/paradise-synagogue.png` | 760×668 | 385.3 | 260.8 → 31.9 | yes |
| `assets/modes/indian_roadways/maps/optional/map_03/locations/v3/attached_landmarks/santa-cruz-basilica.png` | 696×760 | 461.7 | 322.0 → 39.7 | yes |
| `assets/modes/indian_roadways/maps/optional/map_03/locations/v3/attached_landmarks/sree-poornathrayeesa-temple.png` | 620×413 | 474.1 | 334.6 → 50.7 | yes |
| `assets/modes/indian_roadways/maps/optional/map_03/locations/v3/attached_landmarks/st-francis-church.png` | 760×606 | 412.7 | 285.3 → 27.5 | yes |
| `assets/modes/indian_roadways/maps/optional/map_03/locations/v3/attached_landmarks/st-george-church.png` | 760×680 | 394.7 | 276.9 → 34.6 | yes |
| `assets/modes/indian_roadways/maps/optional/map_03/locations/v3/attached_landmarks/temple-gateway.png` | 760×584 | 430.1 | 302.6 → 35.2 | yes |
| `assets/modes/indian_roadways/maps/optional/map_03/locations/v3/foreground/fg_kerala_ferns_1.png` | 180×80 | 4.0 | 3.8 → 2.1 | no |
| `assets/modes/indian_roadways/maps/optional/map_03/locations/v3/foreground/fg_kerala_rocks_2.png` | 190×75 | 2.0 | 1.5 → 1.0 | no |
| `assets/modes/indian_roadways/maps/optional/map_03/locations/v3/landmarks/lm_adimali_spice_estate.png` | 480×360 | 15.8 | 9.8 → 6.3 | yes |
| `assets/modes/indian_roadways/maps/optional/map_03/locations/v3/landmarks/lm_aluva_mahadeva_temple.png` | 520×420 | 18.4 | 11.5 → 6.1 | no |
| `assets/modes/indian_roadways/maps/optional/map_03/locations/v3/landmarks/lm_cheeyappara_falls_showcase.png` | 560×480 | 27.9 | 18.2 → 13.0 | no |
| `assets/modes/indian_roadways/maps/optional/map_03/locations/v3/landmarks/lm_chinese_fishing_nets.png` | 580×440 | 287.9 | 212.4 → 66.8 | yes |
| `assets/modes/indian_roadways/maps/optional/map_03/locations/v3/landmarks/lm_chottanikkara_temple.png` | 560×440 | 21.1 | 11.9 → 9.1 | no |
| `assets/modes/indian_roadways/maps/optional/map_03/locations/v3/landmarks/lm_mattancherry_palace.png` | 560×390 | 20.3 | 15.0 → 8.0 | no |
| `assets/modes/indian_roadways/maps/optional/map_03/locations/v3/landmarks/lm_munnar_tea_factory.png` | 580×400 | 18.1 | 11.1 → 7.2 | yes |
| `assets/modes/indian_roadways/maps/optional/map_03/locations/v3/landmarks/lm_poornathrayeesa_temple.png` | 560×440 | 18.3 | 14.5 → 7.1 | no |
| `assets/modes/indian_roadways/maps/optional/map_03/locations/v3/landmarks/lm_santa_cruz_st_francis.png` | 520×480 | 12.0 | 6.3 → 7.4 (larger) | no |
| `assets/modes/indian_roadways/maps/optional/map_03/locations/v3/landmarks/lm_st_george_forane.png` | 520×460 | 10.4 | 5.4 → 6.3 (larger) | no |
| `assets/modes/indian_roadways/maps/optional/map_03/locations/v3/landmarks/lm_valara_falls_showcase.png` | 480×520 | 46.6 | 38.8 → 14.6 | no |
| `assets/modes/indian_roadways/maps/optional/map_03/locations/v3/parallax/clouds_kerala.png` | 1920×230 | 24.8 | 20.9 → 12.3 | no |
| `assets/modes/indian_roadways/maps/optional/map_03/locations/v3/parallax/dist_01_kochi.png` | 1920×440 | 20.9 | 15.9 → 12.1 | no |
| `assets/modes/indian_roadways/maps/optional/map_03/locations/v3/parallax/dist_02_muvattupuzha.png` | 1920×440 | 18.3 | 14.3 → 8.5 | no |
| `assets/modes/indian_roadways/maps/optional/map_03/locations/v3/parallax/dist_03_kothamangalam.png` | 1920×440 | 24.6 | 18.3 → 13.3 | no |
| `assets/modes/indian_roadways/maps/optional/map_03/locations/v3/parallax/dist_04_neriamangalam.png` | 1920×440 | 27.2 | 19.4 → 16.7 | no |
| `assets/modes/indian_roadways/maps/optional/map_03/locations/v3/parallax/dist_05_valara.png` | 1920×440 | 22.4 | 18.3 → 10.9 | no |
| `assets/modes/indian_roadways/maps/optional/map_03/locations/v3/parallax/dist_06_cheeyappara.png` | 1920×440 | 20.5 | 17.6 → 11.7 | no |
| `assets/modes/indian_roadways/maps/optional/map_03/locations/v3/parallax/dist_07_adimali.png` | 1920×440 | 21.8 | 17.9 → 10.4 | no |
| `assets/modes/indian_roadways/maps/optional/map_03/locations/v3/parallax/dist_08_pallivasal.png` | 1920×440 | 23.3 | 16.7 → 12.9 | no |
| `assets/modes/indian_roadways/maps/optional/map_03/locations/v3/parallax/dist_09_munnar.png` | 1920×440 | 28.4 | 22.4 → 17.3 | no |
| `assets/modes/indian_roadways/maps/optional/map_03/locations/v3/parallax/mid_01_kochi.png` | 1920×420 | 68.1 | 72.3 → 32.2 | no |
| `assets/modes/indian_roadways/maps/optional/map_03/locations/v3/parallax/mid_02_muvattupuzha.png` | 1920×420 | 50.7 | 56.3 → 27.0 | no |
| `assets/modes/indian_roadways/maps/optional/map_03/locations/v3/parallax/mid_03_kothamangalam.png` | 1920×420 | 58.1 | 65.6 → 26.9 | no |
| `assets/modes/indian_roadways/maps/optional/map_03/locations/v3/parallax/mid_04_neriamangalam.png` | 1920×420 | 38.6 | 43.9 → 22.0 | no |
| `assets/modes/indian_roadways/maps/optional/map_03/locations/v3/parallax/mid_05_valara.png` | 1920×420 | 46.2 | 51.2 → 27.3 | no |
| `assets/modes/indian_roadways/maps/optional/map_03/locations/v3/parallax/mid_06_cheeyappara.png` | 1920×420 | 35.0 | 36.0 → 23.8 | no |
| `assets/modes/indian_roadways/maps/optional/map_03/locations/v3/parallax/mid_07_adimali.png` | 1920×420 | 31.5 | 36.2 → 17.7 | no |
| `assets/modes/indian_roadways/maps/optional/map_03/locations/v3/parallax/mid_08_pallivasal.png` | 1920×420 | 36.4 | 28.6 → 15.4 | no |
| `assets/modes/indian_roadways/maps/optional/map_03/locations/v3/parallax/mid_09_munnar.png` | 1920×420 | 57.8 | 48.9 → 23.2 | no |
| `assets/modes/indian_roadways/maps/optional/map_03/locations/v3/parallax/sky_kerala_coastal.png` | 1920×720 | 57.5 | 35.8 → 9.1 | no |
| `assets/modes/indian_roadways/maps/optional/map_03/locations/v3/parallax/sky_kerala_highlands.png` | 1920×720 | 56.6 | 35.5 → 9.2 | no |
| `assets/modes/indian_roadways/maps/optional/map_03/locations/v3/props/bush_kerala_tea_row.png` | 240×120 | 3.7 | 2.7 → 2.1 | no |
| `assets/modes/indian_roadways/maps/optional/map_03/locations/v3/props/house_kerala_tharavadu.png` | 360×260 | 7.9 | 4.9 → 3.7 | no |
| `assets/modes/indian_roadways/maps/optional/map_03/locations/v3/props/house_tea_estate_cottage.png` | 518×400 | 349.7 | 232.3 → 43.6 | no |
| `assets/modes/indian_roadways/maps/optional/map_03/locations/v3/props/prop_kerala_arch_munnar.png` | 440×320 | 8.2 | 4.8 → 3.8 | yes |
| `assets/modes/indian_roadways/maps/optional/map_03/locations/v3/props/shop_kerala_banana_chips.png` | 260×200 | 7.9 | 5.5 → 3.6 | no |
| `assets/modes/indian_roadways/maps/optional/map_03/locations/v3/props/tree_kerala_bamboo.png` | 240×320 | 15.0 | 18.3 → 6.6 | no |
| `assets/modes/indian_roadways/maps/optional/map_03/locations/v3/props/tree_kerala_banana.png` | 220×210 | 7.2 | 5.2 → 3.4 | no |
| `assets/modes/indian_roadways/maps/optional/map_03/locations/v3/props/tree_kerala_coconut_1.png` | 260×360 | 18.5 | 15.3 → 7.9 | no |
| `assets/modes/indian_roadways/maps/optional/map_03/locations/v3/props/tree_kerala_coconut_2.png` | 260×360 | 18.9 | 15.4 → 8.1 | no |
| `assets/modes/indian_roadways/maps/optional/map_03/locations/v3/props/tree_kerala_eucalyptus.png` | 260×360 | 9.8 | 6.6 → 3.7 | no |
| `assets/modes/indian_roadways/maps/optional/map_03/locations/v3/props/tree_kerala_rubber.png` | 280×330 | 10.8 | 7.3 → 4.6 | no |
| `assets/modes/indian_roadways/maps/optional/map_03/locations/vegetation/shrub_kerala_monsoon_fern.png` | 130×100 | 2.6 | 2.0 → 1.4 | no |
| `assets/modes/indian_roadways/maps/optional/map_03/locations/vegetation/shrub_kerala_tea_bush.png` | 160×90 | 1.5 | 1.1 → 1.0 | no |
| `assets/modes/indian_roadways/maps/optional/map_03/locations/vegetation/tree_kerala_arecanut_palm.png` | 140×310 | 4.1 | 2.5 → 2.1 | no |
| `assets/modes/indian_roadways/maps/optional/map_03/locations/vegetation/tree_kerala_coconut_cluster.png` | 220×280 | 8.3 | 6.3 → 4.0 | no |
| `assets/modes/indian_roadways/maps/optional/map_03/locations/vegetation/tree_kerala_jackfruit.png` | 220×230 | 4.6 | 3.2 → 2.5 | no |
| `assets/modes/indian_roadways/maps/optional/map_03/locations/vegetation/tree_kerala_rubber_tree.png` | 180×270 | 3.6 | 2.4 → 1.8 | no |
| `assets/modes/indian_roadways/maps/optional/map_04/backgrounds/countryside/dist_countryside.png` | 1280×410 | 211.8 | 156.8 → 14.6 | no |
| `assets/modes/indian_roadways/maps/optional/map_04/backgrounds/countryside/mid_countryside.png` | 1920×395 | 383.1 | 282.3 → 73.8 | no |
| `assets/modes/indian_roadways/maps/optional/map_04/backgrounds/desert_transition/dist_desert_transition.png` | 1920×410 | 254.4 | 190.0 → 18.5 | no |
| `assets/modes/indian_roadways/maps/optional/map_04/backgrounds/desert_transition/mid_desert_transition.png` | 1920×430 | 1332.1 | 827.5 → 146.2 | no |
| `assets/modes/indian_roadways/maps/optional/map_04/backgrounds/historic/dist_historic.png` | 1280×410 | 309.5 | 232.1 → 27.6 | no |
| `assets/modes/indian_roadways/maps/optional/map_04/backgrounds/historic/mid_historic.png` | 1920×430 | 1333.8 | 834.3 → 149.1 | no |
| `assets/modes/indian_roadways/maps/optional/map_04/backgrounds/jaipur/dist_jaipur.png` | 1280×410 | 361.9 | 293.6 → 43.4 | yes |
| `assets/modes/indian_roadways/maps/optional/map_04/backgrounds/jaipur/mid_jaipur.png` | 1280×410 | 185.9 | 173.2 → 51.9 | no |
| `assets/modes/indian_roadways/maps/optional/map_04/backgrounds/jaisalmer/dist_jaisalmer.png` | 1280×410 | 321.5 | 240.7 → 31.5 | no |
| `assets/modes/indian_roadways/maps/optional/map_04/backgrounds/jaisalmer/mid_jaisalmer.png` | 1280×410 | 133.9 | 112.6 → 23.3 | no |
| `assets/modes/indian_roadways/maps/optional/map_04/backgrounds/landmarks/amber_fort.png` | 760×395 | 449.3 | 335.1 → 63.4 | yes |
| `assets/modes/indian_roadways/maps/optional/map_04/backgrounds/landmarks/brahma_temple_pushkar.png` | 760×703 | 659.3 | 480.5 → 77.9 | yes |
| `assets/modes/indian_roadways/maps/optional/map_04/backgrounds/landmarks/gadisar_lake.png` | 760×378 | 484.2 | 374.9 → 85.8 | yes |
| `assets/modes/indian_roadways/maps/optional/map_04/backgrounds/landmarks/hawa_mahal.png` | 760×417 | 416.5 | 304.5 → 58.6 | yes |
| `assets/modes/indian_roadways/maps/optional/map_04/backgrounds/landmarks/jaisalmer_fort.png` | 760×453 | 463.2 | 355.1 → 62.9 | yes |
| `assets/modes/indian_roadways/maps/optional/map_04/backgrounds/landmarks/jal_mahal.png` | 760×412 | 431.9 | 315.2 → 58.4 | yes |
| `assets/modes/indian_roadways/maps/optional/map_04/backgrounds/landmarks/jantar_mantar.png` | 760×582 | 365.3 | 259.1 → 43.8 | yes |
| `assets/modes/indian_roadways/maps/optional/map_04/backgrounds/landmarks/jaswant_thada.png` | 760×523 | 502.9 | 374.7 → 69.6 | yes |
| `assets/modes/indian_roadways/maps/optional/map_04/backgrounds/landmarks/junagarh_fort.png` | 760×490 | 562.0 | 413.1 → 65.5 | yes |
| `assets/modes/indian_roadways/maps/optional/map_04/backgrounds/landmarks/lake.png` | 760×490 | 583.5 | 444.6 → 81.9 | yes |
| `assets/modes/indian_roadways/maps/optional/map_04/backgrounds/landmarks/mehrangarh_fort.png` | 760×493 | 465.0 | 339.3 → 55.4 | yes |
| `assets/modes/indian_roadways/maps/optional/map_04/backgrounds/landmarks/osian_temple_pillar.png` | 503×760 | 388.8 | 296.6 → 57.5 | yes |
| `assets/modes/indian_roadways/maps/optional/map_04/backgrounds/landmarks/patwon_ki_haveli.png` | 760×537 | 752.9 | 564.3 → 91.7 | yes |
| `assets/modes/indian_roadways/maps/optional/map_04/backgrounds/landmarks/sachiya_mata_temple.png` | 760×597 | 566.8 | 415.0 → 72.8 | yes |
| `assets/modes/indian_roadways/maps/optional/map_04/backgrounds/landmarks/sam_sand_dunes.png` | 760×365 | 373.3 | 273.8 → 47.7 | yes |
| `assets/modes/indian_roadways/maps/optional/map_04/backgrounds/landmarks/taragarh_fort.png` | 760×382 | 307.5 | 238.6 → 46.5 | yes |
| `assets/modes/indian_roadways/maps/optional/map_04/backgrounds/landmarks/umaid_bhawan_palace.png` | 760×428 | 420.7 | 320.2 → 60.8 | yes |
| `assets/modes/indian_roadways/maps/optional/map_04/backgrounds/props/house_bhunga.png` | 484×476 | 403.2 | 272.7 → 52.6 | yes |
| `assets/modes/indian_roadways/maps/optional/map_04/backgrounds/props/shop_dhaba.png` | 506×306 | 293.8 | 196.1 → 34.9 | yes |
| `assets/modes/indian_roadways/maps/optional/map_04/backgrounds/props/tree_babul.png` | 370×136 | 107.6 | 70.8 → 20.0 | yes |
| `assets/modes/indian_roadways/maps/optional/map_04/backgrounds/props/tree_neem.png` | 497×441 | 406.4 | 264.1 → 59.9 | yes |
| `assets/modes/indian_roadways/maps/optional/map_04/backgrounds/sky/clouds_rj_painterly.png` | 1920×290 | 338.0 | 284.0 → 85.8 | no |
| `assets/modes/indian_roadways/maps/optional/map_04/backgrounds/sky/sky_rj_desert_day.png` | 1280×720 | 5.9 | 0.9 → 6.0 (larger) | no |
| `assets/modes/indian_roadways/maps/optional/map_04/backgrounds/sky/sky_rj_golden_haze.png` | 1280×720 | 5.8 | 0.7 → 6.0 (larger) | no |
| `assets/modes/indian_roadways/maps/optional/map_04/backgrounds/sky/sky_rj_jaipur_morning.png` | 1280×720 | 5.9 | 0.9 → 6.0 (larger) | yes |
| `assets/modes/indian_roadways/maps/optional/map_04/backgrounds/sky/sky_rj_jaisalmer_sunset.png` | 1280×720 | 6.0 | 1.0 → 6.8 (larger) | yes |
| `assets/modes/indian_roadways/maps/optional/map_04/backgrounds/thar_desert/dist_thar_desert.png` | 1920×410 | 305.3 | 241.2 → 24.5 | yes |
| `assets/modes/indian_roadways/maps/optional/map_04/backgrounds/thar_desert/mid_thar_desert.png` | 1920×395 | 231.1 | 187.7 → 22.4 | yes |
| `assets/modes/indian_roadways/maps/optional/map_04/locations/amber_fort_gateway.png` | 540×420 | 3.2 | 1.3 → 2.3 (larger) | no |
| `assets/modes/indian_roadways/maps/optional/map_04/locations/buildings/house_rajasthan_desert_stone.png` | 270×210 | 0.6 | 0.2 → 0.7 (larger) | no |
| `assets/modes/indian_roadways/maps/optional/map_04/locations/buildings/house_rajasthan_jaipur_haveli.png` | 300×240 | 2.3 | 1.1 → 1.8 (larger) | no |
| `assets/modes/indian_roadways/maps/optional/map_04/locations/buildings/house_rajasthan_jodhpur_blue.png` | 260×200 | 1.0 | 0.4 → 1.1 (larger) | no |
| `assets/modes/indian_roadways/maps/optional/map_04/locations/buildings/house_rajasthan_marwari_mansion.png` | 320×250 | 0.8 | 0.2 → 1.6 (larger) | no |
| `assets/modes/indian_roadways/maps/optional/map_04/locations/buildings/house_rajasthan_outpost_watchtower.png` | 240×260 | 0.7 | 0.1 → 0.6 (larger) | no |
| `assets/modes/indian_roadways/maps/optional/map_04/locations/buildings/house_rajasthan_thar_bhunga.png` | 250×180 | 2.0 | 0.9 → 1.8 (larger) | no |
| `assets/modes/indian_roadways/maps/optional/map_04/locations/jaisalmer_golden_fort.png` | 540×420 | 8.1 | 4.4 → 3.6 | no |
| `assets/modes/indian_roadways/maps/optional/map_04/locations/landmarks/amber_fort_ramparts_vector.png` | 400×260 | 1.8 | 0.9 → 1.6 (larger) | no |
| `assets/modes/indian_roadways/maps/optional/map_04/locations/landmarks/hawa_mahal_vector.png` | 380×360 | 2.6 | 0.9 → 1.9 (larger) | no |
| `assets/modes/indian_roadways/maps/optional/map_04/locations/landmarks/jal_mahal_palace.png` | 500×320 | 3.6 | 1.6 → 3.4 (larger) | no |
| `assets/modes/indian_roadways/maps/optional/map_04/locations/landmarks/jaswant_thada_marble.png` | 460×360 | 4.0 | 2.1 → 3.4 (larger) | no |
| `assets/modes/indian_roadways/maps/optional/map_04/locations/landmarks/patwon_ki_haveli.png` | 420×400 | 4.0 | 1.3 → 4.1 (larger) | no |
| `assets/modes/indian_roadways/maps/optional/map_04/locations/mehrangarh_fort_vista.png` | 560×440 | 3.5 | 1.4 → 2.7 (larger) | no |
| `assets/modes/indian_roadways/maps/optional/map_04/locations/roadside_props/prop_rajasthan_camel_cart.png` | 180×110 | 2.1 | 1.4 → 1.1 | no |
| `assets/modes/indian_roadways/maps/optional/map_04/locations/roadside_props/prop_rajasthan_painted_milestone.png` | 110×80 | 0.8 | 0.5 → 0.5 (larger) | no |
| `assets/modes/indian_roadways/maps/optional/map_04/locations/roadside_props/prop_rajasthan_stone_jharokha.png` | 130×120 | 1.0 | 0.4 → 0.6 (larger) | no |
| `assets/modes/indian_roadways/maps/optional/map_04/locations/shops/shop_rajasthan_chai_samosa.png` | 180×130 | 1.1 | 0.6 → 0.8 (larger) | no |
| `assets/modes/indian_roadways/maps/optional/map_04/locations/shops/shop_rajasthan_handicraft_puppets.png` | 180×140 | 1.5 | 0.6 → 1.0 (larger) | no |
| `assets/modes/indian_roadways/maps/optional/map_04/locations/shops/shop_rajasthan_mojari_stall.png` | 160×120 | 0.6 | 0.4 → 0.6 (larger) | no |
| `assets/modes/indian_roadways/maps/optional/map_04/locations/shops/shop_rajasthan_pottery_stall.png` | 170×120 | 1.0 | 0.7 → 1.1 (larger) | no |
| `assets/modes/indian_roadways/maps/optional/map_04/locations/v3/foreground/fg_rj_dry_scrub_1.png` | 128×68 | 4.6 | 4.2 → 1.7 | yes |
| `assets/modes/indian_roadways/maps/optional/map_04/locations/v3/foreground/fg_rj_sandstone_rocks_2.png` | 140×64 | 4.6 | 3.9 → 1.3 | yes |
| `assets/modes/indian_roadways/maps/optional/map_04/locations/v3/landmarks/ajmer_sharif_dargah.png` | 460×299 | 43.1 | 34.7 → 14.6 | no |
| `assets/modes/indian_roadways/maps/optional/map_04/locations/v3/landmarks/amber_fort.png` | 460×241 | 57.8 | 43.7 → 17.7 | no |
| `assets/modes/indian_roadways/maps/optional/map_04/locations/v3/landmarks/brahma_temple_pushkar.png` | 460×426 | 46.0 | 37.7 → 17.6 | no |
| `assets/modes/indian_roadways/maps/optional/map_04/locations/v3/landmarks/gadisar_lake.png` | 460×233 | 44.7 | 37.4 → 15.7 | no |
| `assets/modes/indian_roadways/maps/optional/map_04/locations/v3/landmarks/hawa_mahal.png` | 460×254 | 61.8 | 43.4 → 18.7 | no |
| `assets/modes/indian_roadways/maps/optional/map_04/locations/v3/landmarks/jaisalmer_fort.png` | 460×276 | 47.1 | 35.7 → 17.3 | no |
| `assets/modes/indian_roadways/maps/optional/map_04/locations/v3/landmarks/jal_mahal.png` | 460×252 | 39.1 | 29.6 → 13.6 | no |
| `assets/modes/indian_roadways/maps/optional/map_04/locations/v3/landmarks/jantar_mantar.png` | 440×320 | 16.4 | 10.8 → 7.5 | no |
| `assets/modes/indian_roadways/maps/optional/map_04/locations/v3/landmarks/jaswant_thada.png` | 460×318 | 47.6 | 38.7 → 18.3 | no |
| `assets/modes/indian_roadways/maps/optional/map_04/locations/v3/landmarks/junagarh_fort.png` | 460×298 | 41.6 | 33.5 → 15.9 | no |
| `assets/modes/indian_roadways/maps/optional/map_04/locations/v3/landmarks/lake.png` | 460×298 | 41.9 | 35.2 → 17.5 | no |
| `assets/modes/indian_roadways/maps/optional/map_04/locations/v3/landmarks/mehrangarh_fort.png` | 460×300 | 40.8 | 31.7 → 14.4 | no |
| `assets/modes/indian_roadways/maps/optional/map_04/locations/v3/landmarks/nahargarh_fort.png` | 460×280 | 48.4 | 37.4 → 15.4 | no |
| `assets/modes/indian_roadways/maps/optional/map_04/locations/v3/landmarks/osian_temple_pillar.png` | 306×460 | 55.3 | 42.4 → 17.1 | no |
| `assets/modes/indian_roadways/maps/optional/map_04/locations/v3/landmarks/patwon_ki_haveli.png` | 460×326 | 82.8 | 58.0 → 24.3 | no |
| `assets/modes/indian_roadways/maps/optional/map_04/locations/v3/landmarks/sachiya_mata_temple.png` | 460×362 | 56.6 | 41.5 → 18.6 | no |
| `assets/modes/indian_roadways/maps/optional/map_04/locations/v3/landmarks/sam_sand_dunes.png` | 460×223 | 41.0 | 31.8 → 12.5 | no |
| `assets/modes/indian_roadways/maps/optional/map_04/locations/v3/landmarks/taragarh_fort.png` | 460×233 | 41.7 | 33.8 → 14.8 | no |
| `assets/modes/indian_roadways/maps/optional/map_04/locations/v3/landmarks/umaid_bhawan_palace.png` | 460×262 | 41.2 | 32.3 → 16.2 | no |
| `assets/modes/indian_roadways/maps/optional/map_04/locations/v3/parallax/clouds_rj_natural.png` | 1920×230 | 24.3 | 24.5 → 11.8 | no |
| `assets/modes/indian_roadways/maps/optional/map_04/locations/v3/parallax/dist_01_jaipur.png` | 1920×440 | 23.8 | 20.6 → 13.2 | no |
| `assets/modes/indian_roadways/maps/optional/map_04/locations/v3/parallax/dist_02_aravalli.png` | 1920×440 | 14.8 | 10.7 → 9.3 | no |
| `assets/modes/indian_roadways/maps/optional/map_04/locations/v3/parallax/dist_03_desert.png` | 1920×440 | 19.6 | 16.6 → 11.0 | no |
| `assets/modes/indian_roadways/maps/optional/map_04/locations/v3/parallax/dist_04_jodhpur.png` | 1920×440 | 20.8 | 16.3 → 11.8 | no |
| `assets/modes/indian_roadways/maps/optional/map_04/locations/v3/parallax/dist_05_jaisalmer.png` | 1920×440 | 20.1 | 13.7 → 10.3 | no |
| `assets/modes/indian_roadways/maps/optional/map_04/locations/v3/parallax/mid_01_jaipur.png` | 1920×420 | 28.5 | 25.4 → 16.0 | no |
| `assets/modes/indian_roadways/maps/optional/map_04/locations/v3/parallax/mid_02_aravalli.png` | 1920×420 | 14.7 | 13.3 → 8.6 | no |
| `assets/modes/indian_roadways/maps/optional/map_04/locations/v3/parallax/mid_03_desert.png` | 1920×420 | 21.0 | 18.1 → 10.1 | no |
| `assets/modes/indian_roadways/maps/optional/map_04/locations/v3/parallax/mid_04_jodhpur.png` | 1920×420 | 21.8 | 19.6 → 14.4 | no |
| `assets/modes/indian_roadways/maps/optional/map_04/locations/v3/parallax/mid_05_jaisalmer.png` | 1920×420 | 21.2 | 17.9 → 12.5 | no |
| `assets/modes/indian_roadways/maps/optional/map_04/locations/v3/parallax/sky_rj_01_sunrise.png` | 1920×720 | 73.4 | 46.5 → 8.3 | no |
| `assets/modes/indian_roadways/maps/optional/map_04/locations/v3/parallax/sky_rj_02_daylight.png` | 1920×720 | 72.3 | 44.6 → 7.4 | no |
| `assets/modes/indian_roadways/maps/optional/map_04/locations/v3/parallax/sky_rj_03_afternoon.png` | 1920×720 | 73.3 | 46.0 → 8.2 | no |
| `assets/modes/indian_roadways/maps/optional/map_04/locations/v3/parallax/sky_rj_04_sunset.png` | 1920×720 | 69.8 | 43.0 → 9.6 | no |
| `assets/modes/indian_roadways/maps/optional/map_04/locations/v3/props/bush_rj_dry_grass.png` | 128×72 | 4.6 | 4.0 → 1.6 | yes |
| `assets/modes/indian_roadways/maps/optional/map_04/locations/v3/props/bush_rj_thorn_scrub.png` | 150×95 | 7.2 | 6.1 → 1.6 | yes |
| `assets/modes/indian_roadways/maps/optional/map_04/locations/v3/props/house_rj_desert_bhunga.png` | 230×185 | 32.0 | 24.2 → 4.2 | no |
| `assets/modes/indian_roadways/maps/optional/map_04/locations/v3/props/house_rj_golden_haveli.png` | 250×200 | 39.3 | 27.9 → 3.2 | yes |
| `assets/modes/indian_roadways/maps/optional/map_04/locations/v3/props/house_rj_jodhpur_blue.png` | 240×195 | 36.4 | 25.5 → 3.1 | yes |
| `assets/modes/indian_roadways/maps/optional/map_04/locations/v3/props/house_rj_pink_haveli.png` | 260×200 | 41.0 | 29.5 → 3.6 | yes |
| `assets/modes/indian_roadways/maps/optional/map_04/locations/v3/props/prop_rajasthan_arch_jaisalmer.png` | 440×320 | 62.2 | 47.6 → 6.7 | yes |
| `assets/modes/indian_roadways/maps/optional/map_04/locations/v3/props/prop_rj_camel.png` | 170×125 | 14.9 | 12.2 → 3.5 | no |
| `assets/modes/indian_roadways/maps/optional/map_04/locations/v3/props/prop_rj_sandstone_wall.png` | 210×90 | 17.0 | 12.0 → 1.7 | yes |
| `assets/modes/indian_roadways/maps/optional/map_04/locations/v3/props/shop_rj_chai_dhaba.png` | 190×140 | 22.3 | 15.9 → 2.5 | no |
| `assets/modes/indian_roadways/maps/optional/map_04/locations/v3/props/tree_rj_acacia.png` | 250×210 | 17.0 | 13.4 → 3.2 | no |
| `assets/modes/indian_roadways/maps/optional/map_04/locations/v3/props/tree_rj_date_palm.png` | 190×270 | 19.6 | 17.5 → 5.6 | yes |
| `assets/modes/indian_roadways/maps/optional/map_04/locations/v3/props/tree_rj_khejri.png` | 220×240 | 37.9 | 27.8 → 5.8 | no |
| `assets/modes/indian_roadways/maps/optional/map_04/locations/vegetation/shrub_rajasthan_dry_tussock_grass.png` | 130×80 | 2.1 | 1.5 → 1.1 | no |
| `assets/modes/indian_roadways/maps/optional/map_04/locations/vegetation/shrub_rajasthan_ker_desert_berry.png` | 140×110 | 2.2 | 1.5 → 1.4 | no |
| `assets/modes/indian_roadways/maps/optional/map_04/locations/vegetation/shrub_rajasthan_thor_cactus.png` | 150×130 | 0.4 | 0.2 → 0.5 (larger) | no |
| `assets/modes/indian_roadways/maps/optional/map_04/locations/vegetation/tree_rajasthan_date_palm.png` | 190×280 | 5.7 | 3.9 → 2.7 | no |
| `assets/modes/indian_roadways/maps/optional/map_04/locations/vegetation/tree_rajasthan_khejri.png` | 220×240 | 3.6 | 2.4 → 2.0 | no |
| `assets/modes/indian_roadways/maps/optional/map_04/locations/vegetation/tree_rajasthan_rohida_blossom.png` | 200×220 | 3.6 | 2.2 → 2.2 | no |
| `assets/modes/indian_roadways/maps/optional/map_05/backgrounds/ahmedabad/dist_ahmedabad.png` | 1280×385 | 706.6 | 480.8 → 63.5 | yes |
| `assets/modes/indian_roadways/maps/optional/map_05/backgrounds/ahmedabad/mid_ahmedabad.png` | 1280×360 | 477.6 | 322.8 → 92.1 | no |
| `assets/modes/indian_roadways/maps/optional/map_05/backgrounds/great_rann/dist_great_rann.png` | 1280×415 | 988.7 | 737.2 → 236.9 | yes |
| `assets/modes/indian_roadways/maps/optional/map_05/backgrounds/great_rann/mid_great_rann.png` | 1280×405 | 764.5 | 513.0 → 84.7 | yes |
| `assets/modes/indian_roadways/maps/optional/map_05/backgrounds/little_rann/dist_little_rann.png` | 1280×380 | 622.0 | 451.0 → 51.7 | yes |
| `assets/modes/indian_roadways/maps/optional/map_05/backgrounds/little_rann/mid_little_rann.png` | 1280×370 | 672.4 | 464.9 → 54.2 | yes |
| `assets/modes/indian_roadways/maps/optional/map_05/backgrounds/props/bush_thorny_scrub.png` | 225×165 | 70.4 | 45.4 → 12.0 | yes |
| `assets/modes/indian_roadways/maps/optional/map_05/backgrounds/props/house_ahmedabad_pol.png` | 602×440 | 446.9 | 308.4 → 34.5 | yes |
| `assets/modes/indian_roadways/maps/optional/map_05/backgrounds/props/house_bhunga.png` | 488×480 | 404.1 | 273.4 → 52.7 | yes |
| `assets/modes/indian_roadways/maps/optional/map_05/backgrounds/props/house_saurashtra_cottage.png` | 459×360 | 295.8 | 207.7 → 30.6 | yes |
| `assets/modes/indian_roadways/maps/optional/map_05/backgrounds/props/prop_flamingos_group.png` | 440×145 | 121.7 | 95.6 → 28.1 | yes |
| `assets/modes/indian_roadways/maps/optional/map_05/backgrounds/props/prop_salt_mound.png` | 220×130 | 13.1 | 7.9 → 1.2 | yes |
| `assets/modes/indian_roadways/maps/optional/map_05/backgrounds/props/shop_dhaba.png` | 510×310 | 295.2 | 197.7 → 34.9 | yes |
| `assets/modes/indian_roadways/maps/optional/map_05/backgrounds/props/tree_babul_acacia.png` | 410×212 | 178.7 | 118.4 → 31.0 | yes |
| `assets/modes/indian_roadways/maps/optional/map_05/backgrounds/props/tree_neem.png` | 501×445 | 407.4 | 265.7 → 60.0 | yes |
| `assets/modes/indian_roadways/maps/optional/map_05/backgrounds/saurashtra/dist_saurashtra.png` | 1280×405 | 599.4 | 434.4 → 38.0 | yes |
| `assets/modes/indian_roadways/maps/optional/map_05/backgrounds/saurashtra/mid_saurashtra.png` | 1280×395 | 971.3 | 620.4 → 120.6 | yes |
| `assets/modes/indian_roadways/maps/optional/map_05/backgrounds/semi_arid/dist_semi_arid.png` | 1280×385 | 472.2 | 343.5 → 23.3 | yes |
| `assets/modes/indian_roadways/maps/optional/map_05/backgrounds/semi_arid/mid_semi_arid.png` | 1280×390 | 944.0 | 642.7 → 170.8 | yes |
| `assets/modes/indian_roadways/maps/optional/map_05/backgrounds/sky/clouds_gujarat.png` | 1280×240 | 228.2 | 192.2 → 42.4 | yes |
| `assets/modes/indian_roadways/maps/optional/map_05/backgrounds/sky/sky_gujarat_day.png` | 1280×720 | 569.4 | 501.3 → 6.0 | yes |
| `assets/modes/indian_roadways/maps/optional/map_05/locations/buildings/house_gujarat_ahmedabad_pol.png` | 280×250 | 0.9 | 0.3 → 1.3 (larger) | no |
| `assets/modes/indian_roadways/maps/optional/map_05/locations/buildings/house_gujarat_kutch_bhunga.png` | 250×180 | 2.1 | 1.0 → 1.9 (larger) | no |
| `assets/modes/indian_roadways/maps/optional/map_05/locations/buildings/house_gujarat_rann_salt_worker.png` | 240×160 | 1.2 | 0.7 → 1.0 (larger) | no |
| `assets/modes/indian_roadways/maps/optional/map_05/locations/buildings/house_gujarat_saurashtra_cottage.png` | 260×190 | 1.4 | 0.8 → 1.3 (larger) | no |
| `assets/modes/indian_roadways/maps/optional/map_05/locations/buildings/house_gujarat_stepwell_pavilion.png` | 280×240 | 0.7 | 0.2 → 0.7 (larger) | no |
| `assets/modes/indian_roadways/maps/optional/map_05/locations/buildings/house_gujarat_traditional_delo.png` | 300×220 | 1.1 | 0.3 → 1.1 (larger) | no |
| `assets/modes/indian_roadways/maps/optional/map_05/locations/flamingo_sanctuary_pass.png` | 520×360 | 4.3 | 2.2 → 3.8 (larger) | no |
| `assets/modes/indian_roadways/maps/optional/map_05/locations/illustrations/adalaj.png` | 1600×1050 | 62.8 | 13.7 → 38.4 (larger) | no |
| `assets/modes/indian_roadways/maps/optional/map_05/locations/illustrations/chanpaner.png` | 1600×1050 | 72.7 | 20.2 → 32.5 (larger) | no |
| `assets/modes/indian_roadways/maps/optional/map_05/locations/illustrations/dholaviras.png` | 1600×1050 | 113.0 | 63.0 → 46.2 | no |
| `assets/modes/indian_roadways/maps/optional/map_05/locations/illustrations/dwarkadish.png` | 1600×1050 | 72.0 | 33.6 → 39.1 (larger) | no |
| `assets/modes/indian_roadways/maps/optional/map_05/locations/illustrations/lakshmi_temple.png` | 1600×1050 | 98.9 | 33.3 → 45.8 (larger) | no |
| `assets/modes/indian_roadways/maps/optional/map_05/locations/illustrations/modhera.png` | 1600×1050 | 69.7 | 17.3 → 36.1 (larger) | no |
| `assets/modes/indian_roadways/maps/optional/map_05/locations/illustrations/mount.png` | 1600×1050 | 89.8 | 32.9 → 25.8 | no |
| `assets/modes/indian_roadways/maps/optional/map_05/locations/illustrations/rani.png` | 1600×1050 | 73.4 | 15.7 → 54.1 (larger) | no |
| `assets/modes/indian_roadways/maps/optional/map_05/locations/illustrations/somnath_temple.png` | 1600×1050 | 75.1 | 35.3 → 41.0 (larger) | no |
| `assets/modes/indian_roadways/maps/optional/map_05/locations/illustrations/statue_of_unity.png` | 1600×1050 | 94.1 | 29.2 → 20.8 | no |
| `assets/modes/indian_roadways/maps/optional/map_05/locations/illustrations_clean/adalaj.png` | 1526×875 | 1608.3 | 1142.4 → 103.9 | yes |
| `assets/modes/indian_roadways/maps/optional/map_05/locations/illustrations_clean/chanpaner.png` | 1526×977 | 1160.4 | 819.2 → 82.5 | yes |
| `assets/modes/indian_roadways/maps/optional/map_05/locations/illustrations_clean/dholaviras.png` | 1526×907 | 1150.3 | 772.8 → 89.0 | yes |
| `assets/modes/indian_roadways/maps/optional/map_05/locations/illustrations_clean/dwarkadish.png` | 1526×989 | 1309.4 | 923.0 → 93.9 | yes |
| `assets/modes/indian_roadways/maps/optional/map_05/locations/illustrations_clean/lakshmi_temple.png` | 1571×1013 | 1430.0 | 1008.8 → 104.9 | yes |
| `assets/modes/indian_roadways/maps/optional/map_05/locations/illustrations_clean/modhera.png` | 1536×895 | 1337.4 | 948.1 → 95.4 | yes |
| `assets/modes/indian_roadways/maps/optional/map_05/locations/illustrations_clean/mount.png` | 1600×982 | 1213.2 | 808.4 → 68.4 | yes |
| `assets/modes/indian_roadways/maps/optional/map_05/locations/illustrations_clean/rani.png` | 1566×886 | 1880.9 | 1332.3 → 141.8 | yes |
| `assets/modes/indian_roadways/maps/optional/map_05/locations/illustrations_clean/somnath_temple.png` | 1526×990 | 1236.2 | 855.8 → 92.9 | yes |
| `assets/modes/indian_roadways/maps/optional/map_05/locations/illustrations_clean/statue_of_peace.png` | 532×700 | 587.3 | 399.8 → 36.8 | yes |
| `assets/modes/indian_roadways/maps/optional/map_05/locations/illustrations_clean/statue_of_unity.png` | 1600×1000 | 823.9 | 556.8 → 53.0 | no |
| `assets/modes/indian_roadways/maps/optional/map_05/locations/landmarks/adalaj_stepwell.png` | 500×360 | 2.1 | 0.4 → 3.3 (larger) | no |
| `assets/modes/indian_roadways/maps/optional/map_05/locations/landmarks/great_rann_flamingos_vector.png` | 360×220 | 2.0 | 1.1 → 1.8 (larger) | no |
| `assets/modes/indian_roadways/maps/optional/map_05/locations/landmarks/modhera_sun_temple.png` | 520×380 | 3.5 | 1.2 → 7.2 (larger) | no |
| `assets/modes/indian_roadways/maps/optional/map_05/locations/landmarks/sabarmati_ashram.png` | 480×280 | 7.2 | 4.0 → 4.1 (larger) | no |
| `assets/modes/indian_roadways/maps/optional/map_05/locations/landmarks/somnath_temple.png` | 480×420 | 7.7 | 4.7 → 4.0 | no |
| `assets/modes/indian_roadways/maps/optional/map_05/locations/landmarks/statue_of_unity_vector.png` | 260×440 | 3.2 | 1.5 → 1.6 (larger) | no |
| `assets/modes/indian_roadways/maps/optional/map_05/locations/roadside_props/prop_gujarat_salt_harvest_pile.png` | 150×80 | 0.8 | 0.6 → 0.6 (larger) | no |
| `assets/modes/indian_roadways/maps/optional/map_05/locations/roadside_props/prop_gujarat_sanedo_cart.png` | 170×100 | 1.1 | 0.7 → 1.0 (larger) | no |
| `assets/modes/indian_roadways/maps/optional/map_05/locations/roadside_props/prop_gujarat_water_pot_stand.png` | 120×90 | 0.8 | 0.5 → 0.8 (larger) | no |
| `assets/modes/indian_roadways/maps/optional/map_05/locations/saurashtra_rann_oasis.png` | 520×380 | 1.5 | 0.2 → 1.9 (larger) | no |
| `assets/modes/indian_roadways/maps/optional/map_05/locations/shops/shop_gujarat_bandhani_textile.png` | 170×130 | 0.4 | 0.2 → 0.7 (larger) | no |
| `assets/modes/indian_roadways/maps/optional/map_05/locations/shops/shop_gujarat_clay_matka_pot.png` | 160×120 | 1.3 | 0.8 → 1.0 (larger) | no |
| `assets/modes/indian_roadways/maps/optional/map_05/locations/shops/shop_gujarat_fafda_jalebi.png` | 180×130 | 1.2 | 0.5 → 1.1 (larger) | no |
| `assets/modes/indian_roadways/maps/optional/map_05/locations/shops/shop_gujarat_kathiyawadi_dhaba.png` | 190×130 | 1.0 | 0.4 → 0.7 (larger) | no |
| `assets/modes/indian_roadways/maps/optional/map_05/locations/vegetation/shrub_gujarat_kutch_mangrove.png` | 150×110 | 2.6 | 2.1 → 1.5 | no |
| `assets/modes/indian_roadways/maps/optional/map_05/locations/vegetation/shrub_gujarat_white_salt_grass.png` | 130×80 | 2.1 | 1.5 → 1.0 | no |
| `assets/modes/indian_roadways/maps/optional/map_05/locations/vegetation/tree_gujarat_babul_acacia.png` | 210×230 | 3.4 | 2.2 → 1.9 | no |
| `assets/modes/indian_roadways/maps/optional/map_05/locations/vegetation/tree_gujarat_date_palm.png` | 180×270 | 4.7 | 3.1 → 2.2 | no |
| `assets/modes/indian_roadways/maps/optional/map_05/locations/vegetation/tree_gujarat_flame_of_forest.png` | 200×220 | 2.1 | 1.3 → 1.6 (larger) | no |
| `assets/modes/indian_roadways/maps/optional/map_05/locations/vegetation/tree_gujarat_neem_sprawling.png` | 240×220 | 3.6 | 2.2 → 2.1 | no |
| `assets/modes/indian_roadways/maps/optional/map_05/locations/white_desert_rann_kutch.png` | 540×380 | 4.5 | 1.7 → 2.7 (larger) | no |
| `assets/modes/indian_roadways/maps/optional/map_06/backgrounds/landmarks/birla_mandir.png` | 230×211 | 91.2 | 56.6 → 14.6 | yes |
| `assets/modes/indian_roadways/maps/optional/map_06/backgrounds/landmarks/buddha_statue_hussain_sagar.png` | 280×440 | 54.1 | 37.4 → 7.8 | yes |
| `assets/modes/indian_roadways/maps/optional/map_06/backgrounds/landmarks/charminar.png` | 290×344 | 173.5 | 111.5 → 25.3 | yes |
| `assets/modes/indian_roadways/maps/optional/map_06/backgrounds/landmarks/chowmahalla_palace.png` | 706×540 | 703.4 | 493.1 → 77.3 | yes |
| `assets/modes/indian_roadways/maps/optional/map_06/backgrounds/landmarks/falaknuma_palace.png` | 369×197 | 85.0 | 66.2 → 9.3 | yes |
| `assets/modes/indian_roadways/maps/optional/map_06/backgrounds/landmarks/golconda_fort.png` | 705×501 | 578.0 | 369.2 → 57.7 | yes |
| `assets/modes/indian_roadways/maps/optional/map_06/backgrounds/landmarks/hussain_sagar_lake.png` | 369×181 | 59.8 | 45.7 → 8.5 | yes |
| `assets/modes/indian_roadways/maps/optional/map_06/backgrounds/landmarks/laad_bazaar.png` | 517×540 | 520.5 | 374.7 → 58.0 | yes |
| `assets/modes/indian_roadways/maps/optional/map_06/backgrounds/landmarks/mecca_masjid.png` | 340×250 | 133.1 | 87.2 → 19.0 | yes |
| `assets/modes/indian_roadways/maps/optional/map_06/backgrounds/landmarks/necklace_road.png` | 339×198 | 57.8 | 46.1 → 10.0 | yes |
| `assets/modes/indian_roadways/maps/optional/map_06/backgrounds/landmarks/osmania_university.png` | 390×305 | 227.8 | 142.3 → 35.0 | yes |
| `assets/modes/indian_roadways/maps/optional/map_06/backgrounds/landmarks/qutb_shahi_tombs.png` | 420×290 | 195.3 | 125.7 → 23.8 | yes |
| `assets/modes/indian_roadways/maps/optional/map_06/backgrounds/landmarks/salar_jung_museum.png` | 240×163 | 57.3 | 37.1 → 9.6 | yes |
| `assets/modes/indian_roadways/maps/optional/map_06/backgrounds/landmarks/state_archaeology_museum.png` | 235×242 | 105.3 | 66.6 → 16.4 | no |
| `assets/modes/indian_roadways/maps/optional/map_06/backgrounds/landmarks/taramati_baradari.png` | 327×237 | 88.9 | 63.1 → 10.0 | yes |
| `assets/modes/indian_roadways/maps/optional/map_06/backgrounds/props/bush_hyd_bougainvillea.png` | 192×147 | 67.8 | 59.8 → 20.8 | yes |
| `assets/modes/indian_roadways/maps/optional/map_06/backgrounds/props/bush_hyd_scrub.png` | 120×66 | 8.2 | 6.2 → 3.9 | yes |
| `assets/modes/indian_roadways/maps/optional/map_06/backgrounds/props/fg_hyd_verge.png` | 99×43 | 3.1 | 2.7 → 0.9 | yes |
| `assets/modes/indian_roadways/maps/optional/map_06/backgrounds/props/house_hyd_heritage_mansion.png` | 604×440 | 430.0 | 277.5 → 52.6 | yes |
| `assets/modes/indian_roadways/maps/optional/map_06/backgrounds/props/house_hyd_oldcity_haveli.png` | 510×440 | 402.1 | 267.2 → 51.0 | yes |
| `assets/modes/indian_roadways/maps/optional/map_06/backgrounds/props/prop_hyd_arch_golconda.png` | 351×320 | 48.5 | 38.0 → 3.9 | yes |
| `assets/modes/indian_roadways/maps/optional/map_06/backgrounds/props/prop_hyd_golconda_wall.png` | 247×127 | 23.8 | 19.0 → 2.6 | yes |
| `assets/modes/indian_roadways/maps/optional/map_06/backgrounds/props/prop_hyd_granite_tor.png` | 185×158 | 20.2 | 15.6 → 2.5 | yes |
| `assets/modes/indian_roadways/maps/optional/map_06/backgrounds/props/prop_hyd_oldcity_gate.png` | 209×202 | 23.2 | 17.5 → 3.6 | yes |
| `assets/modes/indian_roadways/maps/optional/map_06/backgrounds/props/prop_hyd_streetlight.png` | 83×194 | 3.3 | 3.2 → 1.8 | yes |
| `assets/modes/indian_roadways/maps/optional/map_06/backgrounds/props/shop_hyd_irani_chai.png` | 205×115 | 12.9 | 10.5 → 2.3 | yes |
| `assets/modes/indian_roadways/maps/optional/map_06/backgrounds/props/tree_hyd_gulmohar.png` | 627×440 | 469.2 | 344.7 → 82.1 | yes |
| `assets/modes/indian_roadways/maps/optional/map_06/backgrounds/props/tree_hyd_neem.png` | 501×445 | 407.4 | 265.7 → 60.0 | yes |
| `assets/modes/indian_roadways/maps/optional/map_06/backgrounds/props/tree_hyd_palm.png` | 141×224 | 10.8 | 7.9 → 5.2 | yes |
| `assets/modes/indian_roadways/maps/optional/map_06/backgrounds/sky/clouds_hyd_day.png` | 1280×240 | 351.5 | 274.4 → 37.2 | no |
| `assets/modes/indian_roadways/maps/optional/map_06/backgrounds/sky/clouds_hyd_sunset.png` | 1280×240 | 345.4 | 268.6 → 33.5 | yes |
| `assets/modes/indian_roadways/maps/optional/map_06/backgrounds/sky/sky_golconda_sunset.png` | 1280×720 | 518.8 | 388.0 → 6.6 | yes |
| `assets/modes/indian_roadways/maps/optional/map_06/backgrounds/sky/sky_hyd_afternoon.png` | 1280×720 | 493.3 | 387.0 → 6.1 | no |
| `assets/modes/indian_roadways/maps/optional/map_06/backgrounds/sky/sky_hyd_morning.png` | 1280×720 | 497.0 | 388.9 → 6.2 | yes |
| `assets/modes/indian_roadways/maps/optional/map_06/backgrounds/zones/dist_01_old_hyderabad.png` | 1280×410 | 834.4 | 546.6 → 90.4 | yes |
| `assets/modes/indian_roadways/maps/optional/map_06/backgrounds/zones/dist_02_city_heritage.png` | 1280×410 | 970.4 | 629.6 → 119.4 | no |
| `assets/modes/indian_roadways/maps/optional/map_06/backgrounds/zones/dist_03_hussain_sagar.png` | 1280×410 | 923.8 | 631.6 → 115.1 | no |
| `assets/modes/indian_roadways/maps/optional/map_06/backgrounds/zones/dist_04_golconda.png` | 1280×410 | 756.8 | 511.3 → 76.0 | no |
| `assets/modes/indian_roadways/maps/optional/map_06/backgrounds/zones/dist_05_golconda_dest.png` | 1280×410 | 772.0 | 507.6 → 73.5 | yes |
| `assets/modes/indian_roadways/maps/optional/map_06/backgrounds/zones/mid_01_old_hyderabad.png` | 1280×410 | 142.0 | 117.4 → 40.9 | no |
| `assets/modes/indian_roadways/maps/optional/map_06/backgrounds/zones/mid_02_city_heritage.png` | 1280×410 | 138.4 | 174.0 → 39.2 | no |
| `assets/modes/indian_roadways/maps/optional/map_06/backgrounds/zones/mid_03_hussain_sagar.png` | 1280×410 | 82.0 | 71.1 → 14.2 | no |
| `assets/modes/indian_roadways/maps/optional/map_06/backgrounds/zones/mid_04_golconda.png` | 1280×410 | 142.2 | 162.4 → 39.7 | no |
| `assets/modes/indian_roadways/maps/optional/map_06/backgrounds/zones/mid_05_golconda_dest.png` | 1280×410 | 142.5 | 155.2 → 34.1 | yes |
| `assets/modes/indian_roadways/maps/optional/map_06/locations/buildings/house_telangana_artisan_quarter.png` | 260×190 | 1.3 | 0.8 → 1.3 (larger) | no |
| `assets/modes/indian_roadways/maps/optional/map_06/locations/buildings/house_telangana_deccan_stone.png` | 270×200 | 0.6 | 0.2 → 0.7 (larger) | no |
| `assets/modes/indian_roadways/maps/optional/map_06/locations/buildings/house_telangana_nizam_bungalow.png` | 300×230 | 1.4 | 0.5 → 0.8 (larger) | no |
| `assets/modes/indian_roadways/maps/optional/map_06/locations/buildings/house_telangana_rock_cut_terrace.png` | 280×230 | 2.2 | 1.2 → 1.1 | no |
| `assets/modes/indian_roadways/maps/optional/map_06/locations/buildings/house_telangana_rural_manduva.png` | 290×210 | 1.2 | 0.4 → 1.5 (larger) | no |
| `assets/modes/indian_roadways/maps/optional/map_06/locations/buildings/house_telangana_village_mud_house.png` | 250×170 | 0.5 | 0.2 → 0.8 (larger) | no |
| `assets/modes/indian_roadways/maps/optional/map_06/locations/golconda_fort_bastion.png` | 540×420 | 2.5 | 0.7 → 1.3 (larger) | no |
| `assets/modes/indian_roadways/maps/optional/map_06/locations/kakatiya_dynasty_torana.png` | 500×460 | 6.5 | 3.6 → 2.7 | no |
| `assets/modes/indian_roadways/maps/optional/map_06/locations/roadside_props/prop_telangana_copper_deg_hearth.png` | 120×80 | 1.1 | 0.8 → 0.7 | no |
| `assets/modes/indian_roadways/maps/optional/map_06/locations/roadside_props/prop_telangana_granite_boulder_tor.png` | 170×120 | 2.6 | 1.8 → 1.2 | no |
| `assets/modes/indian_roadways/maps/optional/map_06/locations/roadside_props/prop_telangana_nandi_shrine.png` | 130×90 | 0.8 | 0.5 → 0.5 | no |
| `assets/modes/indian_roadways/maps/optional/map_06/locations/shops/shop_telangana_biryani_deg.png` | 170×120 | 2.1 | 1.4 → 1.2 | no |
| `assets/modes/indian_roadways/maps/optional/map_06/locations/shops/shop_telangana_custard_apple_fruit.png` | 160×120 | 1.0 | 0.8 → 0.8 (larger) | no |
| `assets/modes/indian_roadways/maps/optional/map_06/locations/shops/shop_telangana_irani_chai.png` | 180×130 | 0.9 | 0.5 → 1.0 (larger) | no |
| `assets/modes/indian_roadways/maps/optional/map_06/locations/shops/shop_telangana_laad_bazaar_bangles.png` | 180×130 | 3.3 | 1.5 → 1.4 | no |
| `assets/modes/indian_roadways/maps/optional/map_06/locations/thousand_pillar_temple.png` | 540×400 | 1.7 | 0.5 → 2.1 (larger) | no |
| `assets/modes/indian_roadways/maps/optional/map_06/locations/v3/foreground/fg_hyd_road_verge.png` | 160×68 | 2.2 | 1.8 → 1.4 | no |
| `assets/modes/indian_roadways/maps/optional/map_06/locations/v3/landmarks/birla_mandir.png` | 440×400 | 13.9 | 9.2 → 6.5 | no |
| `assets/modes/indian_roadways/maps/optional/map_06/locations/v3/landmarks/buddha_statue_hussain_sagar.png` | 380×440 | 20.5 | 12.9 → 7.0 | no |
| `assets/modes/indian_roadways/maps/optional/map_06/locations/v3/landmarks/charminar.png` | 460×420 | 13.2 | 7.2 → 9.1 (larger) | no |
| `assets/modes/indian_roadways/maps/optional/map_06/locations/v3/landmarks/chowmahalla_palace.png` | 480×320 | 7.8 | 4.1 → 5.9 (larger) | no |
| `assets/modes/indian_roadways/maps/optional/map_06/locations/v3/landmarks/falaknuma_palace.png` | 480×310 | 4.7 | 2.5 → 4.9 (larger) | no |
| `assets/modes/indian_roadways/maps/optional/map_06/locations/v3/landmarks/golconda_fort.png` | 480×380 | 14.3 | 8.6 → 6.8 | no |
| `assets/modes/indian_roadways/maps/optional/map_06/locations/v3/landmarks/hussain_sagar_lake.png` | 480×260 | 4.6 | 3.2 → 3.3 (larger) | no |
| `assets/modes/indian_roadways/maps/optional/map_06/locations/v3/landmarks/laad_bazaar.png` | 460×300 | 9.7 | 4.7 → 7.5 (larger) | no |
| `assets/modes/indian_roadways/maps/optional/map_06/locations/v3/landmarks/mecca_masjid.png` | 460×320 | 10.0 | 6.0 → 6.7 (larger) | no |
| `assets/modes/indian_roadways/maps/optional/map_06/locations/v3/landmarks/necklace_road.png` | 460×270 | 7.8 | 4.9 → 5.4 (larger) | no |
| `assets/modes/indian_roadways/maps/optional/map_06/locations/v3/landmarks/osmania_university.png` | 480×320 | 9.0 | 5.6 → 5.6 (larger) | no |
| `assets/modes/indian_roadways/maps/optional/map_06/locations/v3/landmarks/qutb_shahi_tombs.png` | 460×350 | 11.8 | 7.2 → 5.9 | no |
| `assets/modes/indian_roadways/maps/optional/map_06/locations/v3/landmarks/salar_jung_museum.png` | 460×290 | 6.7 | 3.7 → 4.7 (larger) | no |
| `assets/modes/indian_roadways/maps/optional/map_06/locations/v3/landmarks/state_archaeology_museum.png` | 460×300 | 9.1 | 5.7 → 5.6 | no |
| `assets/modes/indian_roadways/maps/optional/map_06/locations/v3/landmarks/taramati_baradari.png` | 460×310 | 8.1 | 5.5 → 5.2 | no |
| `assets/modes/indian_roadways/maps/optional/map_06/locations/v3/parallax/clouds_hyd_natural.png` | 1920×230 | 20.2 | 12.7 → 10.9 | no |
| `assets/modes/indian_roadways/maps/optional/map_06/locations/v3/parallax/dist_01_old_hyderabad.png` | 1920×440 | 17.0 | 13.3 → 9.1 | no |
| `assets/modes/indian_roadways/maps/optional/map_06/locations/v3/parallax/dist_02_city_heritage.png` | 1920×440 | 15.3 | 10.6 → 8.4 | no |
| `assets/modes/indian_roadways/maps/optional/map_06/locations/v3/parallax/dist_03_hussain_sagar.png` | 1920×440 | 8.3 | 5.0 → 6.9 (larger) | no |
| `assets/modes/indian_roadways/maps/optional/map_06/locations/v3/parallax/dist_04_golconda.png` | 1920×440 | 22.2 | 16.4 → 10.9 | no |
| `assets/modes/indian_roadways/maps/optional/map_06/locations/v3/parallax/dist_05_golconda_dest.png` | 1920×440 | 14.4 | 12.0 → 8.0 | no |
| `assets/modes/indian_roadways/maps/optional/map_06/locations/v3/parallax/mid_01_old_hyderabad.png` | 1920×420 | 21.6 | 18.6 → 12.1 | no |
| `assets/modes/indian_roadways/maps/optional/map_06/locations/v3/parallax/mid_02_city_heritage.png` | 1920×420 | 19.4 | 17.6 → 12.1 | no |
| `assets/modes/indian_roadways/maps/optional/map_06/locations/v3/parallax/mid_03_hussain_sagar.png` | 1920×420 | 11.7 | 6.5 → 13.7 (larger) | no |
| `assets/modes/indian_roadways/maps/optional/map_06/locations/v3/parallax/mid_04_golconda.png` | 1920×420 | 15.5 | 14.4 → 8.8 | no |
| `assets/modes/indian_roadways/maps/optional/map_06/locations/v3/parallax/mid_05_golconda_dest.png` | 1920×420 | 15.0 | 13.0 → 8.3 | no |
| `assets/modes/indian_roadways/maps/optional/map_06/locations/v3/parallax/sky_hyd_01_morning.png` | 1920×720 | 37.1 | 17.8 → 8.7 | no |
| `assets/modes/indian_roadways/maps/optional/map_06/locations/v3/parallax/sky_hyd_02_lake_afternoon.png` | 1920×720 | 36.9 | 17.8 → 8.5 | no |
| `assets/modes/indian_roadways/maps/optional/map_06/locations/v3/parallax/sky_hyd_03_golconda_sunset.png` | 1920×720 | 34.4 | 16.3 → 9.7 | no |
| `assets/modes/indian_roadways/maps/optional/map_06/locations/v3/props/bush_hyd_bougainvillea.png` | 130×86 | 5.1 | 4.0 → 2.3 | no |
| `assets/modes/indian_roadways/maps/optional/map_06/locations/v3/props/bush_hyd_scrub.png` | 120×76 | 3.6 | 3.0 → 1.5 | no |
| `assets/modes/indian_roadways/maps/optional/map_06/locations/v3/props/house_hyd_heritage_mansion.png` | 260×210 | 4.1 | 2.6 → 2.3 | no |
| `assets/modes/indian_roadways/maps/optional/map_06/locations/v3/props/house_hyd_oldcity_haveli.png` | 260×200 | 2.4 | 1.0 → 1.4 (larger) | no |
| `assets/modes/indian_roadways/maps/optional/map_06/locations/v3/props/prop_hyd_arch_golconda.png` | 460×340 | 5.0 | 2.9 → 4.5 (larger) | no |
| `assets/modes/indian_roadways/maps/optional/map_06/locations/v3/props/prop_hyd_golconda_wall.png` | 240×130 | 0.8 | 0.4 → 1.0 (larger) | no |
| `assets/modes/indian_roadways/maps/optional/map_06/locations/v3/props/prop_hyd_granite_tor.png` | 200×150 | 7.6 | 4.9 → 2.6 | no |
| `assets/modes/indian_roadways/maps/optional/map_06/locations/v3/props/prop_hyd_oldcity_gate.png` | 220×170 | 2.3 | 0.9 → 0.9 | no |
| `assets/modes/indian_roadways/maps/optional/map_06/locations/v3/props/prop_hyd_streetlight.png` | 80×200 | 1.9 | 1.0 → 1.1 (larger) | no |
| `assets/modes/indian_roadways/maps/optional/map_06/locations/v3/props/shop_hyd_irani_chai.png` | 250×190 | 3.8 | 2.1 → 2.4 (larger) | no |
| `assets/modes/indian_roadways/maps/optional/map_06/locations/v3/props/tree_hyd_gulmohar.png` | 220×220 | 10.4 | 8.1 → 4.7 | no |
| `assets/modes/indian_roadways/maps/optional/map_06/locations/v3/props/tree_hyd_neem.png` | 200×220 | 8.1 | 6.3 → 3.0 | no |
| `assets/modes/indian_roadways/maps/optional/map_06/locations/v3/props/tree_hyd_palm.png` | 180×240 | 10.8 | 8.9 → 4.5 | no |
| `assets/modes/indian_roadways/maps/optional/map_06/locations/vegetation/shrub_telangana_granite_scrub.png` | 140×100 | 1.6 | 1.0 → 0.9 | no |
| `assets/modes/indian_roadways/maps/optional/map_06/locations/vegetation/tree_telangana_banyan_boulder.png` | 280×250 | 4.9 | 3.5 → 2.3 | no |
| `assets/modes/indian_roadways/maps/optional/map_06/locations/vegetation/tree_telangana_custard_apple.png` | 180×190 | 2.8 | 1.8 → 1.5 | no |
| `assets/modes/indian_roadways/maps/optional/map_06/locations/vegetation/tree_telangana_gulmohar_red.png` | 230×220 | 3.6 | 2.2 → 2.2 | no |
| `assets/modes/indian_roadways/maps/optional/map_06/locations/vegetation/tree_telangana_tamarind_shade.png` | 240×230 | 3.9 | 2.6 → 2.1 | no |
| `assets/modes/indian_roadways/maps/optional/map_06/locations/vegetation/tree_telangana_teak_forest.png` | 190×260 | 3.3 | 2.0 → 1.8 | no |
| `assets/modes/indian_roadways/maps/starter/tamil_nadu/backgrounds/landmarks/brihadeeswarar_temple.png` | 626×931 | 991.8 | 669.0 → 104.6 | yes |
| `assets/modes/indian_roadways/maps/starter/tamil_nadu/backgrounds/landmarks/courtallam_waterfalls.png` | 540×340 | 215.1 | 158.4 → 32.1 | yes |
| `assets/modes/indian_roadways/maps/starter/tamil_nadu/backgrounds/landmarks/fort_st_george.png` | 1344×756 | 1096.0 | 702.7 → 100.5 | yes |
| `assets/modes/indian_roadways/maps/starter/tamil_nadu/backgrounds/landmarks/kapaleeshwarar_temple.png` | 878×1124 | 1833.4 | 1225.8 → 199.7 | yes |
| `assets/modes/indian_roadways/maps/starter/tamil_nadu/backgrounds/landmarks/mahabalipuram_shore_temple.png` | 1344×756 | 1224.5 | 743.2 → 137.3 | yes |
| `assets/modes/indian_roadways/maps/starter/tamil_nadu/backgrounds/landmarks/marina_lighthouse.png` | 325×1071 | 422.8 | 313.9 → 31.7 | yes |
| `assets/modes/indian_roadways/maps/starter/tamil_nadu/backgrounds/landmarks/meenakshi_amman_temple.png` | 816×1093 | 1807.8 | 1193.7 → 212.2 | yes |
| `assets/modes/indian_roadways/maps/starter/tamil_nadu/backgrounds/landmarks/nellaiappar_temple.png` | 864×1152 | 1783.7 | 1117.3 → 223.9 | yes |
| `assets/modes/indian_roadways/maps/starter/tamil_nadu/backgrounds/landmarks/padmanabhapuram_palace.png` | 1231×800 | 1352.5 | 823.8 → 143.3 | yes |
| `assets/modes/indian_roadways/maps/starter/tamil_nadu/backgrounds/landmarks/perambalur_gopuram.png` | 1152×864 | 1364.8 | 861.7 → 162.1 | yes |
| `assets/modes/indian_roadways/maps/starter/tamil_nadu/backgrounds/landmarks/rockfort_temple.png` | 1285×820 | 1431.5 | 885.5 → 133.9 | yes |
| `assets/modes/indian_roadways/maps/starter/tamil_nadu/backgrounds/landmarks/samanar_hills.png` | 1152×864 | 1332.1 | 834.3 → 117.7 | yes |
| `assets/modes/indian_roadways/maps/starter/tamil_nadu/backgrounds/landmarks/san_thome_basilica.png` | 864×1152 | 892.4 | 523.1 → 86.4 | yes |
| `assets/modes/indian_roadways/maps/starter/tamil_nadu/backgrounds/landmarks/srirangam_temple.png` | 564×680 | 609.4 | 366.6 → 84.1 | yes |
| `assets/modes/indian_roadways/maps/starter/tamil_nadu/backgrounds/landmarks/srivilliputhur_andal_temple.png` | 1728×2304 | 7158.8 | 5387.8 → 751.9 | yes |
| `assets/modes/indian_roadways/maps/starter/tamil_nadu/backgrounds/landmarks/thirparappu_waterfalls.png` | 560×340 | 224.6 | 165.5 → 34.4 | no |
| `assets/modes/indian_roadways/maps/starter/tamil_nadu/backgrounds/landmarks/thirumalai_nayakkar_mahal.png` | 1344×756 | 1110.9 | 694.6 → 105.2 | yes |
| `assets/modes/indian_roadways/maps/starter/tamil_nadu/backgrounds/landmarks/thiruvalluvar_statue.png` | 432×680 | 335.7 | 215.5 → 45.0 | yes |
| `assets/modes/indian_roadways/maps/starter/tamil_nadu/backgrounds/landmarks/villupuram_gopuram.png` | 864×1152 | 1633.1 | 1002.4 → 193.2 | yes |
| `assets/modes/indian_roadways/maps/starter/tamil_nadu/backgrounds/landmarks/vivekananda_rock_memorial.png` | 1030×613 | 807.2 | 572.2 → 52.3 | yes |
| `assets/modes/indian_roadways/maps/starter/tamil_nadu/backgrounds/props/house_chettinad_mansion.png` | 328×196 | 65.4 | 49.7 → 7.7 | yes |
| `assets/modes/indian_roadways/maps/starter/tamil_nadu/backgrounds/props/house_tamil_tiled.png` | 1285×768 | 1703.5 | 1237.8 → 163.9 | yes |
| `assets/modes/indian_roadways/maps/starter/tamil_nadu/backgrounds/props/shop_tea_kadai.png` | 1152×864 | 1517.8 | 997.3 → 133.3 | yes |
| `assets/modes/indian_roadways/maps/starter/tamil_nadu/backgrounds/props/shop_tender_coconut.png` | 1216×822 | 1518.9 | 1113.1 → 139.6 | yes |
| `assets/modes/indian_roadways/maps/starter/tamil_nadu/backgrounds/sky/clouds_tn_day.png` | 1920×290 | 254.6 | 202.9 → 73.4 | no |
| `assets/modes/indian_roadways/maps/starter/tamil_nadu/backgrounds/sky/clouds_tn_evening.png` | 1920×290 | 274.1 | 220.7 → 59.3 | no |
| `assets/modes/indian_roadways/maps/starter/tamil_nadu/backgrounds/sky/sky_tn_01_coastal_morning.png` | 1920×720 | 73.0 | 33.1 → 9.9 | yes |
| `assets/modes/indian_roadways/maps/starter/tamil_nadu/backgrounds/sky/sky_tn_02_warm_day.png` | 1920×720 | 88.7 | 52.0 → 9.2 | no |
| `assets/modes/indian_roadways/maps/starter/tamil_nadu/backgrounds/sky/sky_tn_03_madurai_gold.png` | 1920×720 | 78.3 | 35.2 → 10.3 | no |
| `assets/modes/indian_roadways/maps/starter/tamil_nadu/backgrounds/sky/sky_tn_04_coromandel_sunset.png` | 1920×720 | 207.1 | 137.8 → 10.6 | no |
| `assets/modes/indian_roadways/maps/starter/tamil_nadu/backgrounds/z1_kanyakumari/dist_kanyakumari.png` | 1280×430 | 628.7 | 426.2 → 50.0 | no |
| `assets/modes/indian_roadways/maps/starter/tamil_nadu/backgrounds/z1_kanyakumari/mid_kanyakumari.png` | 1280×380 | 870.8 | 582.1 → 136.6 | no |
| `assets/modes/indian_roadways/maps/starter/tamil_nadu/backgrounds/z2_tirunelveli/dist_tirunelveli.png` | 1280×430 | 728.1 | 481.0 → 59.8 | no |
| `assets/modes/indian_roadways/maps/starter/tamil_nadu/backgrounds/z2_tirunelveli/mid_tirunelveli.png` | 1280×380 | 772.5 | 508.6 → 107.6 | no |
| `assets/modes/indian_roadways/maps/starter/tamil_nadu/backgrounds/z3_madurai/dist_madurai.png` | 1280×430 | 962.5 | 595.8 → 100.6 | yes |
| `assets/modes/indian_roadways/maps/starter/tamil_nadu/backgrounds/z3_madurai/mid_madurai.png` | 1280×380 | 793.2 | 512.5 → 90.3 | yes |
| `assets/modes/indian_roadways/maps/starter/tamil_nadu/backgrounds/z4_trichy/dist_trichy.png` | 1280×430 | 997.0 | 614.9 → 102.7 | no |
| `assets/modes/indian_roadways/maps/starter/tamil_nadu/backgrounds/z4_trichy/mid_trichy.png` | 1280×380 | 970.6 | 621.1 → 122.7 | no |
| `assets/modes/indian_roadways/maps/starter/tamil_nadu/backgrounds/z5_plains/dist_plains.png` | 1280×410 | 719.3 | 485.8 → 61.2 | no |
| `assets/modes/indian_roadways/maps/starter/tamil_nadu/backgrounds/z5_plains/mid_plains.png` | 1280×410 | 847.7 | 564.7 → 124.0 | no |
| `assets/modes/indian_roadways/maps/starter/tamil_nadu/backgrounds/z6_chennai/dist_chennai.png` | 1280×410 | 260.3 | 193.7 → 48.2 | no |
| `assets/modes/indian_roadways/maps/starter/tamil_nadu/backgrounds/z6_chennai/mid_chennai.png` | 1280×410 | 141.2 | 179.1 → 40.7 | no |
| `assets/modes/indian_roadways/maps/starter/tamil_nadu/locations/backgrounds/distant_landscape/kanyakumari_ocean_horizon.png` | 1920×720 | 36.8 | 20.8 → 15.1 | no |
| `assets/modes/indian_roadways/maps/starter/tamil_nadu/locations/backgrounds/distant_landscape/tamil_countryside_midground.png` | 1920×720 | 69.2 | 56.9 → 32.2 | no |
| `assets/modes/indian_roadways/maps/starter/tamil_nadu/locations/backgrounds/distant_landscape/tamil_nadu_bg_01_cape_comorin.png` | 1920×720 | 34.5 | 15.8 → 16.2 (larger) | no |
| `assets/modes/indian_roadways/maps/starter/tamil_nadu/locations/backgrounds/distant_landscape/tamil_nadu_bg_02_nagercoil.png` | 1920×720 | 37.5 | 16.0 → 15.3 | no |
| `assets/modes/indian_roadways/maps/starter/tamil_nadu/locations/backgrounds/distant_landscape/tamil_nadu_bg_02_western_ghats.png` | 1920×720 | 52.0 | 22.8 → 20.1 | no |
| `assets/modes/indian_roadways/maps/starter/tamil_nadu/locations/backgrounds/distant_landscape/tamil_nadu_bg_03_palmyra_plains.png` | 1920×720 | 49.7 | 24.5 → 20.1 | no |
| `assets/modes/indian_roadways/maps/starter/tamil_nadu/locations/backgrounds/distant_landscape/tamil_nadu_bg_03_tirunelveli.png` | 1920×720 | 26.4 | 11.2 → 14.3 (larger) | no |
| `assets/modes/indian_roadways/maps/starter/tamil_nadu/locations/backgrounds/distant_landscape/tamil_nadu_bg_04_granite_hills.png` | 1920×720 | 38.8 | 15.7 → 15.6 | no |
| `assets/modes/indian_roadways/maps/starter/tamil_nadu/locations/backgrounds/distant_landscape/tamil_nadu_bg_04_kovilpatti.png` | 1920×720 | 26.4 | 10.4 → 14.3 (larger) | no |
| `assets/modes/indian_roadways/maps/starter/tamil_nadu/locations/backgrounds/distant_landscape/tamil_nadu_bg_05_cauvery_paddy.png` | 1920×720 | 40.4 | 18.0 → 17.6 | no |
| `assets/modes/indian_roadways/maps/starter/tamil_nadu/locations/backgrounds/distant_landscape/tamil_nadu_bg_05_virudhunagar.png` | 1920×720 | 22.8 | 9.7 → 11.9 (larger) | no |
| `assets/modes/indian_roadways/maps/starter/tamil_nadu/locations/backgrounds/distant_landscape/tamil_nadu_bg_06_coromandel_coast.png` | 1920×720 | 25.1 | 11.3 → 14.6 (larger) | no |
| `assets/modes/indian_roadways/maps/starter/tamil_nadu/locations/backgrounds/distant_landscape/tamil_nadu_bg_06_madurai.png` | 1920×720 | 28.7 | 12.7 → 13.5 (larger) | no |
| `assets/modes/indian_roadways/maps/starter/tamil_nadu/locations/backgrounds/distant_landscape/tamil_nadu_bg_07_melur.png` | 1920×720 | 43.2 | 18.7 → 13.6 | no |
| `assets/modes/indian_roadways/maps/starter/tamil_nadu/locations/backgrounds/distant_landscape/tamil_nadu_bg_08_tiruchirappalli.png` | 1920×720 | 24.1 | 9.8 → 12.2 (larger) | no |
| `assets/modes/indian_roadways/maps/starter/tamil_nadu/locations/backgrounds/distant_landscape/tamil_nadu_bg_09_perambalur.png` | 1920×720 | 28.1 | 12.0 → 14.5 (larger) | no |
| `assets/modes/indian_roadways/maps/starter/tamil_nadu/locations/backgrounds/distant_landscape/tamil_nadu_bg_10_villupuram.png` | 1920×720 | 23.6 | 9.6 → 10.9 (larger) | no |
| `assets/modes/indian_roadways/maps/starter/tamil_nadu/locations/backgrounds/distant_landscape/tamil_nadu_bg_11_tindivanam.png` | 1920×720 | 26.5 | 11.9 → 12.8 (larger) | no |
| `assets/modes/indian_roadways/maps/starter/tamil_nadu/locations/backgrounds/distant_landscape/tamil_nadu_bg_12_chengalpattu.png` | 1920×720 | 24.2 | 10.6 → 12.4 (larger) | no |
| `assets/modes/indian_roadways/maps/starter/tamil_nadu/locations/backgrounds/distant_landscape/tamil_nadu_bg_13_chennai.png` | 1920×720 | 36.7 | 18.0 → 12.8 | no |
| `assets/modes/indian_roadways/maps/starter/tamil_nadu/locations/backgrounds/midground/tamil_nadu_mid_01_coastal_groves.png` | 1920×360 | 22.7 | 22.8 → 20.2 | no |
| `assets/modes/indian_roadways/maps/starter/tamil_nadu/locations/backgrounds/midground/tamil_nadu_mid_02_countryside_green.png` | 1920×360 | 18.2 | 14.8 → 12.9 | no |
| `assets/modes/indian_roadways/maps/starter/tamil_nadu/locations/backgrounds/midground/tamil_nadu_mid_02_thamirabarani_plains.png` | 1920×360 | 18.1 | 14.0 → 12.6 | no |
| `assets/modes/indian_roadways/maps/starter/tamil_nadu/locations/backgrounds/midground/tamil_nadu_mid_03_palmyra_countryside.png` | 1920×360 | 24.1 | 17.3 → 13.0 | no |
| `assets/modes/indian_roadways/maps/starter/tamil_nadu/locations/backgrounds/midground/tamil_nadu_mid_03_palmyra_scrub.png` | 1920×360 | 18.1 | 14.2 → 12.4 | no |
| `assets/modes/indian_roadways/maps/starter/tamil_nadu/locations/backgrounds/midground/tamil_nadu_mid_04_granite_boulders.png` | 1920×360 | 25.4 | 17.9 → 13.7 | no |
| `assets/modes/indian_roadways/maps/starter/tamil_nadu/locations/backgrounds/midground/tamil_nadu_mid_05_coromandel_suburb.png` | 1920×360 | 17.3 | 13.5 → 15.8 (larger) | no |
| `assets/modes/indian_roadways/maps/starter/tamil_nadu/locations/backgrounds/midground/tamil_nadu_mid_05_paddy_terraces.png` | 1920×360 | 23.0 | 18.1 → 14.7 | no |
| `assets/modes/indian_roadways/maps/starter/tamil_nadu/locations/backgrounds/midground/tamil_nadu_mid_06_urban_corridor.png` | 1920×360 | 11.6 | 8.5 → 8.1 | no |
| `assets/modes/indian_roadways/maps/starter/tamil_nadu/locations/backgrounds/sky/kanyakumari_sky_coastal.png` | 1920×720 | 76.0 | 49.8 → 8.6 | no |
| `assets/modes/indian_roadways/maps/starter/tamil_nadu/locations/buildings/house_tamil_agraharam.png` | 280×200 | 9.1 | 5.3 → 3.2 | no |
| `assets/modes/indian_roadways/maps/starter/tamil_nadu/locations/buildings/house_tamil_chettinad_mansion.png` | 340×260 | 1.8 | 0.7 → 2.4 (larger) | no |
| `assets/modes/indian_roadways/maps/starter/tamil_nadu/locations/buildings/house_tamil_coastal_cottage.png` | 260×180 | 1.5 | 0.8 → 1.5 (larger) | no |
| `assets/modes/indian_roadways/maps/starter/tamil_nadu/locations/buildings/house_tamil_modern_terrace.png` | 280×240 | 1.0 | 0.3 → 1.3 (larger) | yes |
| `assets/modes/indian_roadways/maps/starter/tamil_nadu/locations/buildings/house_tamil_temple_residence.png` | 290×210 | 1.9 | 1.1 → 2.4 (larger) | yes |
| `assets/modes/indian_roadways/maps/starter/tamil_nadu/locations/buildings/house_tamil_thatched_hut.png` | 240×160 | 1.8 | 0.9 → 1.8 (larger) | yes |
| `assets/modes/indian_roadways/maps/starter/tamil_nadu/locations/roadside_props/prop_tamil_boat_nets.png` | 170×90 | 0.8 | 0.7 → 1.2 (larger) | yes |
| `assets/modes/indian_roadways/maps/starter/tamil_nadu/locations/roadside_props/prop_tamil_bullock_cart.png` | 396×280 | 180.2 | 127.4 → 31.8 | yes |
| `assets/modes/indian_roadways/maps/starter/tamil_nadu/locations/roadside_props/prop_tamil_kolam_welcome.png` | 120×80 | 0.4 | 0.2 → 0.5 (larger) | yes |
| `assets/modes/indian_roadways/maps/starter/tamil_nadu/locations/shops/shop_tamil_flower_poo_kadai.png` | 170×130 | 1.3 | 0.9 → 1.5 (larger) | yes |
| `assets/modes/indian_roadways/maps/starter/tamil_nadu/locations/shops/shop_tamil_potti_kadai.png` | 160×140 | 1.2 | 0.7 → 1.4 (larger) | yes |
| `assets/modes/indian_roadways/maps/starter/tamil_nadu/locations/shops/shop_tamil_tea_kadai.png` | 180×140 | 0.9 | 0.4 → 1.6 (larger) | no |
| `assets/modes/indian_roadways/maps/starter/tamil_nadu/locations/shops/shop_tamil_tender_coconut_stall.png` | 160×120 | 1.4 | 0.8 → 1.2 (larger) | yes |
| `assets/modes/indian_roadways/maps/starter/tamil_nadu/locations/v3/landmarks/brihadeeswarar_temple.png` | 480×400 | 5.7 | 3.0 → 5.5 (larger) | no |
| `assets/modes/indian_roadways/maps/starter/tamil_nadu/locations/v3/landmarks/courtallam_waterfalls.png` | 349×480 | 91.4 | 65.5 → 21.6 | no |
| `assets/modes/indian_roadways/maps/starter/tamil_nadu/locations/v3/landmarks/fort_st_george.png` | 480×330 | 62.1 | 47.3 → 19.4 | no |
| `assets/modes/indian_roadways/maps/starter/tamil_nadu/locations/v3/landmarks/kapaleeshwarar_temple.png` | 420×420 | 9.6 | 9.0 → 7.8 | no |
| `assets/modes/indian_roadways/maps/starter/tamil_nadu/locations/v3/landmarks/mahabalipuram_shore_temple.png` | 480×326 | 52.9 | 39.0 → 16.0 | yes |
| `assets/modes/indian_roadways/maps/starter/tamil_nadu/locations/v3/landmarks/marina_lighthouse.png` | 98×359 | 1.5 | 0.8 → 1.7 (larger) | no |
| `assets/modes/indian_roadways/maps/starter/tamil_nadu/locations/v3/landmarks/meenakshi_amman_temple.png` | 312×480 | 136.0 | 112.6 → 39.4 | yes |
| `assets/modes/indian_roadways/maps/starter/tamil_nadu/locations/v3/landmarks/nellaiappar_temple.png` | 480×431 | 139.2 | 110.8 → 41.4 | yes |
| `assets/modes/indian_roadways/maps/starter/tamil_nadu/locations/v3/landmarks/padmanabhapuram_palace.png` | 480×313 | 61.4 | 48.0 → 20.1 | no |
| `assets/modes/indian_roadways/maps/starter/tamil_nadu/locations/v3/landmarks/perambalur_gopuram.png` | 347×480 | 127.2 | 98.3 → 37.6 | yes |
| `assets/modes/indian_roadways/maps/starter/tamil_nadu/locations/v3/landmarks/rockfort_temple.png` | 480×262 | 60.1 | 47.4 → 18.8 | yes |
| `assets/modes/indian_roadways/maps/starter/tamil_nadu/locations/v3/landmarks/samanar_hills.png` | 480×223 | 76.7 | 55.8 → 19.1 | yes |
| `assets/modes/indian_roadways/maps/starter/tamil_nadu/locations/v3/landmarks/san_thome_basilica.png` | 472×480 | 60.7 | 45.8 → 19.2 | yes |
| `assets/modes/indian_roadways/maps/starter/tamil_nadu/locations/v3/landmarks/srirangam_temple.png` | 480×392 | 91.6 | 74.5 → 30.3 | no |
| `assets/modes/indian_roadways/maps/starter/tamil_nadu/locations/v3/landmarks/srivilliputhur_andal_temple.png` | 293×480 | 106.7 | 87.7 → 32.6 | yes |
| `assets/modes/indian_roadways/maps/starter/tamil_nadu/locations/v3/landmarks/thirparappu_waterfalls.png` | 480×270 | 113.0 | 88.6 → 28.6 | no |
| `assets/modes/indian_roadways/maps/starter/tamil_nadu/locations/v3/landmarks/thirumalai_nayakkar_mahal.png` | 480×263 | 61.1 | 50.0 → 22.4 | no |
| `assets/modes/indian_roadways/maps/starter/tamil_nadu/locations/v3/landmarks/thiruvalluvar_statue.png` | 389×480 | 156.1 | 114.3 → 21.9 | yes |
| `assets/modes/indian_roadways/maps/starter/tamil_nadu/locations/v3/landmarks/villupuram_gopuram.png` | 410×480 | 133.1 | 104.8 → 38.4 | yes |
| `assets/modes/indian_roadways/maps/starter/tamil_nadu/locations/v3/landmarks/vivekananda_rock_memorial.png` | 328×220 | 4.0 | 2.6 → 2.2 | no |
| `assets/modes/indian_roadways/maps/starter/tamil_nadu/locations/v3/parallax/clouds_tn_natural.png` | 1920×230 | 16.7 | 8.2 → 9.2 (larger) | no |
| `assets/modes/indian_roadways/maps/starter/tamil_nadu/locations/v3/parallax/dist_01_kanyakumari.png` | 1920×440 | 21.6 | 14.3 → 14.6 (larger) | yes |
| `assets/modes/indian_roadways/maps/starter/tamil_nadu/locations/v3/parallax/dist_02_tirunelveli.png` | 1920×440 | 43.0 | 37.6 → 23.5 | no |
| `assets/modes/indian_roadways/maps/starter/tamil_nadu/locations/v3/parallax/dist_03_madurai.png` | 1920×440 | 41.8 | 33.9 → 27.3 | no |
| `assets/modes/indian_roadways/maps/starter/tamil_nadu/locations/v3/parallax/dist_04_trichy.png` | 1920×440 | 28.6 | 25.8 → 18.9 | no |
| `assets/modes/indian_roadways/maps/starter/tamil_nadu/locations/v3/parallax/dist_05_thanjavur.png` | 1920×440 | 28.0 | 23.8 → 17.6 | no |
| `assets/modes/indian_roadways/maps/starter/tamil_nadu/locations/v3/parallax/dist_06_chennai.png` | 1920×440 | 15.6 | 11.0 → 13.9 (larger) | no |
| `assets/modes/indian_roadways/maps/starter/tamil_nadu/locations/v3/parallax/mid_01_kanyakumari.png` | 1920×420 | 43.1 | 40.8 → 21.7 | no |
| `assets/modes/indian_roadways/maps/starter/tamil_nadu/locations/v3/parallax/mid_02_tirunelveli.png` | 1920×420 | 54.0 | 55.8 → 30.0 | no |
| `assets/modes/indian_roadways/maps/starter/tamil_nadu/locations/v3/parallax/mid_03_madurai.png` | 1920×420 | 18.6 | 18.8 → 13.9 | no |
| `assets/modes/indian_roadways/maps/starter/tamil_nadu/locations/v3/parallax/mid_04_trichy.png` | 1920×420 | 17.8 | 20.7 → 15.5 | no |
| `assets/modes/indian_roadways/maps/starter/tamil_nadu/locations/v3/parallax/mid_05_thanjavur.png` | 1920×420 | 19.8 | 22.6 → 16.1 | no |
| `assets/modes/indian_roadways/maps/starter/tamil_nadu/locations/v3/parallax/mid_06_chennai.png` | 1920×420 | 9.1 | 4.7 → 11.6 (larger) | no |
| `assets/modes/indian_roadways/maps/starter/tamil_nadu/locations/v3/parallax/sky_tn_01_sunrise.png` | 1920×720 | 105.3 | 59.8 → 8.4 | yes |
| `assets/modes/indian_roadways/maps/starter/tamil_nadu/locations/v3/parallax/sky_tn_02_warm_day.png` | 1920×720 | 102.9 | 57.0 → 9.0 | no |
| `assets/modes/indian_roadways/maps/starter/tamil_nadu/locations/v3/parallax/sky_tn_03_golden_hour.png` | 1920×720 | 100.6 | 56.5 → 9.7 | no |
| `assets/modes/indian_roadways/maps/starter/tamil_nadu/locations/v3/props/prop_tn_arch_chennai.png` | 540×320 | 40.1 | 30.6 → 4.2 | yes |
| `assets/modes/indian_roadways/maps/starter/tamil_nadu/locations/v3/props/prop_tn_banana_clump.png` | 180×160 | 21.2 | 15.7 → 3.2 | yes |
| `assets/modes/indian_roadways/maps/starter/tamil_nadu/locations/v3/props/prop_tn_mandapam.png` | 260×180 | 20.5 | 16.9 → 2.6 | yes |
| `assets/modes/indian_roadways/maps/starter/tamil_nadu/locations/v3/props/prop_tn_traffic_signal.png` | 90×220 | 6.8 | 5.3 → 1.2 | yes |
| `assets/modes/indian_roadways/maps/starter/tamil_nadu/locations/v3/props/prop_tn_wind_turbine.png` | 180×260 | 9.6 | 8.5 → 2.4 | yes |
| `assets/modes/indian_roadways/maps/starter/tamil_nadu/locations/vegetation/shrub_tamil_bougainvillea_pink.png` | 160×130 | 14.3 | 12.0 → 3.1 | yes |
| `assets/modes/indian_roadways/maps/starter/tamil_nadu/locations/vegetation/tree_tamil_banana_clump.png` | 180×180 | 4.4 | 3.1 → 2.1 | no |
| `assets/modes/indian_roadways/maps/starter/tamil_nadu/locations/vegetation/tree_tamil_banyan_sprawling.png` | 320×260 | 5.6 | 4.0 → 2.9 | no |
| `assets/modes/indian_roadways/maps/starter/tamil_nadu/locations/vegetation/tree_tamil_coconut_curved.png` | 200×280 | 10.3 | 7.8 → 4.6 | no |
| `assets/modes/indian_roadways/maps/starter/tamil_nadu/locations/vegetation/tree_tamil_neem_shade.png` | 240×230 | 4.1 | 2.9 → 2.2 | no |
| `assets/modes/indian_roadways/maps/starter/tamil_nadu/locations/vegetation/tree_tamil_palmyra_tall.png` | 160×320 | 9.3 | 7.3 → 4.6 | no |
| `assets/modes/indian_roadways/maps/starter/tamil_nadu/tamil_nadu_chennai_marina_lighthouse.png` | 160×360 | 1.7 | 0.8 → 1.8 (larger) | no |
| `assets/modes/indian_roadways/maps/starter/tamil_nadu/tamil_nadu_madurai_meenakshi_temple.png` | 380×480 | 5.5 | 2.9 → 10.0 (larger) | yes |
| `assets/modes/indian_roadways/maps/starter/tamil_nadu/tamil_nadu_madurai_meenakshi_temple_old.png` | 240×320 | 7.7 | 3.8 → 4.0 (larger) | no |
| `assets/modes/indian_roadways/maps/starter/tamil_nadu/tamil_nadu_thiruvalluvar_statue.png` | 1218×1500 | 1333.0 | 880.2 → 110.2 | yes |
| `assets/modes/indian_roadways/maps/starter/tamil_nadu/tamil_nadu_vivekananda_rock_memorial.png` | 340×240 | 4.1 | 2.6 → 2.3 | no |
| `assets/modes/indian_roadways/maps/starter/tamil_nadu/visual_upgrade_v2/tamil_nadu_madurai_meenakshi_temple.png` | 1281×1500 | 2946.9 | 2000.5 → 541.6 | yes |
| `assets/modes/indian_roadways/maps/starter/tamil_nadu/visual_upgrade_v2/tamil_nadu_madurai_meenakshi_temple_old.png` | 240×320 | 7.7 | 3.8 → 4.0 (larger) | no |
| `assets/modes/survival/abandoned_city/foreground/survival_city_barrel_dented.png` | 107×128 | 21.0 | 16.6 → 5.5 | no |
| `assets/modes/survival/abandoned_city/foreground/survival_city_barrel_upright.png` | 92×128 | 14.6 | 10.7 → 1.8 | no |
| `assets/modes/survival/abandoned_city/foreground/survival_city_car_wreck_bg.png` | 417×135 | 70.9 | 52.9 → 12.0 | no |
| `assets/modes/survival/abandoned_city/foreground/survival_city_car_wreck_fg.png` | 775×214 | 146.4 | 121.4 → 38.3 | no |
| `assets/modes/survival/abandoned_city/foreground/survival_city_metal_scrap.png` | 140×72 | 2.3 | 1.5 → 1.8 (larger) | no |
| `assets/modes/survival/abandoned_city/foreground/survival_city_tire_debris.png` | 96×60 | 2.3 | 1.5 → 1.0 | no |
| `assets/modes/survival/abandoned_city/landmarks/survival_city_water_tower_frame.png` | 270×340 | 139.9 | 116.3 → 40.5 | no |
| `assets/modes/survival/abandoned_city/landmarks/survival_city_water_tower_ladder.png` | 55×280 | 21.5 | 19.3 → 8.1 | no |
| `assets/modes/survival/abandoned_city/landmarks/survival_city_water_tower_platform.png` | 277×150 | 75.2 | 59.4 → 21.0 | no |
| `assets/modes/survival/abandoned_city/landmarks/survival_city_water_tower_roof.png` | 274×145 | 61.4 | 43.2 → 10.2 | no |
| `assets/modes/survival/abandoned_city/landmarks/survival_city_water_tower_tank.png` | 222×240 | 102.1 | 73.5 → 13.4 | no |
| `assets/modes/survival/abandoned_city/props/survival_city_fence_bent.png` | 311×190 | 62.9 | 56.3 → 23.6 | no |
| `assets/modes/survival/abandoned_city/props/survival_city_fence_gap.png` | 311×190 | 60.8 | 51.5 → 19.5 | no |
| `assets/modes/survival/abandoned_city/props/survival_city_fence_intact.png` | 313×190 | 55.3 | 49.0 → 20.4 | no |
| `assets/modes/survival/abandoned_city/props/survival_city_fence_post.png` | 54×185 | 17.5 | 14.5 → 5.2 | no |
| `assets/modes/survival/abandoned_city/rubble/survival_city_brick_rubble_01.png` | 179×110 | 31.2 | 24.4 → 6.8 | no |
| `assets/modes/survival/abandoned_city/rubble/survival_city_brick_rubble_02.png` | 168×115 | 33.7 | 26.7 → 7.2 | no |
| `assets/modes/survival/abandoned_city/rubble/survival_city_brick_rubble_03.png` | 184×125 | 39.3 | 29.9 → 8.5 | no |
| `assets/modes/survival/abandoned_city/rubble/survival_city_concrete_chunk_01.png` | 216×150 | 50.3 | 35.5 → 8.2 | no |
| `assets/modes/survival/abandoned_city/rubble/survival_city_concrete_chunk_02.png` | 220×160 | 56.0 | 39.4 → 9.8 | no |
| `assets/modes/survival/abandoned_city/rubble/survival_city_rebar_debris.png` | 134×130 | 26.3 | 21.0 → 6.7 | no |
| `assets/modes/survival/abandoned_city/rubble/survival_city_rock_med_01.png` | 152×128 | 32.6 | 23.4 → 5.4 | no |
| `assets/modes/survival/abandoned_city/rubble/survival_city_rock_med_02.png` | 162×128 | 35.0 | 24.5 → 5.7 | no |
| `assets/modes/survival/abandoned_city/rubble/survival_city_rock_small_01.png` | 81×72 | 10.6 | 8.0 → 2.5 | no |
| `assets/modes/survival/abandoned_city/rubble/survival_city_rock_small_02.png` | 93×64 | 10.5 | 8.1 → 2.6 | no |
| `assets/modes/survival/abandoned_city/rubble/survival_city_rock_small_03.png` | 82×72 | 11.2 | 8.6 → 2.6 | no |
| `assets/modes/survival/abandoned_city/sky/survival_city_cloud_01.png` | 617×210 | 42.4 | 32.6 → 17.9 | yes |
| `assets/modes/survival/abandoned_city/sky/survival_city_cloud_02.png` | 579×210 | 42.2 | 33.2 → 17.0 | yes |
| `assets/modes/survival/abandoned_city/sky/survival_city_cloud_03.png` | 573×195 | 37.1 | 28.9 → 15.8 | yes |
| `assets/modes/survival/abandoned_city/sky/survival_city_cloud_wisp_01.png` | 354×105 | 0.2 | 0.1 → 0.3 (larger) | yes |
| `assets/modes/survival/abandoned_city/sky/survival_city_cloud_wisp_02.png` | 262×95 | 9.9 | 8.3 → 4.4 | yes |
| `assets/modes/survival/abandoned_city/sky/survival_city_cloud_wisp_03.png` | 320×95 | 0.2 | 0.1 → 0.3 (larger) | yes |
| `assets/modes/survival/abandoned_city/sky/survival_city_sky_gradient.png` | 3840×1200 | 2110.1 | 1796.0 → 43.5 | yes |
| `assets/modes/survival/abandoned_city/skyline/survival_city_ruin_tower_01.png` | 239×440 | 180.9 | 125.0 → 22.1 | yes |
| `assets/modes/survival/abandoned_city/skyline/survival_city_ruin_tower_02.png` | 165×390 | 120.3 | 83.1 → 15.1 | yes |
| `assets/modes/survival/abandoned_city/skyline/survival_city_ruin_tower_03.png` | 187×410 | 140.1 | 97.2 → 16.9 | yes |
| `assets/modes/survival/abandoned_city/skyline/survival_city_skyline_far.png` | 2560×480 | 708.2 | 573.3 → 35.2 | no |
| `assets/modes/survival/abandoned_city/skyline/survival_city_skyline_mid.png` | 2560×560 | 1915.2 | 1301.2 → 196.0 | yes |
| `assets/modes/survival/abandoned_city/vegetation/survival_city_bush_01.png` | 307×160 | 81.2 | 62.9 → 14.4 | no |
| `assets/modes/survival/abandoned_city/vegetation/survival_city_bush_02.png` | 293×150 | 76.1 | 60.1 → 16.7 | no |
| `assets/modes/survival/abandoned_city/vegetation/survival_city_bush_03.png` | 260×140 | 64.9 | 49.8 → 12.5 | no |
| `assets/modes/survival/abandoned_city/vegetation/survival_city_grass_01.png` | 96×74 | 19.1 | 14.2 → 3.8 | no |
| `assets/modes/survival/abandoned_city/vegetation/survival_city_grass_02.png` | 96×74 | 19.5 | 14.5 → 4.0 | no |
| `assets/modes/survival/abandoned_city/vegetation/survival_city_grass_03.png` | 96×74 | 19.4 | 14.4 → 4.4 | no |
| `assets/modes/survival/abandoned_city/vegetation/survival_city_ivy_hanging_01.png` | 95×200 | 27.8 | 28.7 → 12.4 | no |
| `assets/modes/survival/abandoned_city/vegetation/survival_city_ivy_hanging_02.png` | 200×200 | 60.0 | 56.0 → 26.4 | no |
| `assets/modes/survival/abandoned_city/vegetation/survival_city_ivy_hanging_03.png` | 68×200 | 17.2 | 18.4 → 9.6 | no |
| `assets/modes/survival/abandoned_city/vegetation/survival_city_ivy_wall_01.png` | 54×220 | 19.0 | 18.1 → 7.5 | no |
| `assets/modes/survival/abandoned_city/vegetation/survival_city_ivy_wall_02.png` | 47×220 | 18.2 | 17.0 → 7.1 | no |
| `assets/modes/survival/abandoned_city/vegetation/survival_city_moss_01.png` | 130×52 | 15.3 | 10.4 → 2.5 | no |
| `assets/modes/survival/abandoned_city/vegetation/survival_city_moss_02.png` | 130×52 | 14.9 | 10.2 → 2.5 | no |
| `assets/modes/survival/abandoned_city/vegetation/survival_city_moss_03.png` | 130×52 | 15.7 | 10.7 → 2.6 | no |
| `assets/modes/survival/abandoned_city/vegetation/survival_city_tree_01.png` | 342×300 | 112.7 | 97.0 → 30.3 | no |
| `assets/modes/survival/abandoned_city/vegetation/survival_city_tree_02.png` | 342×300 | 113.1 | 97.9 → 29.7 | no |
| `assets/modes/survival/abandoned_city/vegetation/survival_city_weed_01.png` | 86×68 | 16.0 | 11.7 → 3.4 | no |
| `assets/modes/survival/abandoned_city/vegetation/survival_city_weed_02.png` | 86×68 | 16.3 | 11.9 → 4.2 | no |
| `assets/modes/survival/abandoned_city/vegetation/survival_city_weed_03.png` | 86×68 | 16.2 | 12.1 → 4.0 | no |
| `assets/modes/survival/abandoned_city_v2/debris/prop_12.png` | 301×192 | 99.3 | 69.9 → 9.5 | no |
| `assets/modes/survival/abandoned_city_v2/debris/prop_13.png` | 256×180 | 80.6 | 57.1 → 8.6 | no |
| `assets/modes/survival/abandoned_city_v2/debris/prop_14.png` | 161×543 | 140.2 | 105.7 → 20.6 | yes |
| `assets/modes/survival/abandoned_city_v2/debris/prop_15.png` | 177×558 | 130.5 | 96.9 → 12.2 | no |
| `assets/modes/survival/abandoned_city_v2/debris/prop_16.png` | 306×196 | 100.5 | 71.6 → 9.5 | no |
| `assets/modes/survival/abandoned_city_v2/debris/prop_17.png` | 245×184 | 79.6 | 56.1 → 8.5 | no |
| `assets/modes/survival/abandoned_city_v2/debris/prop_18.png` | 402×215 | 177.1 | 128.5 → 23.1 | no |
| `assets/modes/survival/abandoned_city_v2/debris/prop_19.png` | 290×166 | 106.6 | 80.9 → 15.4 | no |
| `assets/modes/survival/abandoned_city_v2/debris/prop_20.png` | 324×198 | 121.2 | 86.1 → 13.2 | no |
| `assets/modes/survival/abandoned_city_v2/debris/prop_21.png` | 314×190 | 110.2 | 77.4 → 11.7 | no |
| `assets/modes/survival/abandoned_city_v2/debris/prop_22.png` | 281×240 | 124.7 | 90.4 → 13.3 | no |
| `assets/modes/survival/abandoned_city_v2/debris/prop_23.png` | 278×172 | 94.5 | 61.8 → 9.6 | no |
| `assets/modes/survival/abandoned_city_v2/debris/prop_24.png` | 375×204 | 164.8 | 109.2 → 20.6 | no |
| `assets/modes/survival/abandoned_city_v2/debris/prop_25.png` | 368×204 | 142.8 | 98.1 → 14.7 | no |
| `assets/modes/survival/abandoned_city_v2/debris/prop_26.png` | 262×216 | 100.5 | 69.0 → 9.0 | no |
| `assets/modes/survival/abandoned_city_v2/debris/prop_27.png` | 281×210 | 102.8 | 72.0 → 9.2 | no |
| `assets/modes/survival/abandoned_city_v2/debris/prop_28.png` | 392×210 | 164.5 | 111.7 → 16.7 | no |
| `assets/modes/survival/abandoned_city_v2/debris/prop_29.png` | 315×168 | 109.6 | 79.3 → 16.1 | no |
| `assets/modes/survival/abandoned_city_v2/debris/prop_30.png` | 338×186 | 124.7 | 87.5 → 13.7 | no |
| `assets/modes/survival/abandoned_city_v2/debris/prop_31.png` | 312×157 | 97.2 | 69.6 → 13.2 | no |
| `assets/modes/survival/abandoned_city_v2/fences/prop_07.png` | 382×316 | 314.6 | 204.3 → 82.6 | no |
| `assets/modes/survival/abandoned_city_v2/fences/prop_08.png` | 403×340 | 340.2 | 220.5 → 81.5 | no |
| `assets/modes/survival/abandoned_city_v2/fences/prop_09.png` | 175×316 | 133.8 | 87.6 → 31.5 | no |
| `assets/modes/survival/abandoned_city_v2/fences/prop_10.png` | 177×316 | 128.6 | 85.0 → 28.6 | no |
| `assets/modes/survival/abandoned_city_v2/fences/prop_11.png` | 155×316 | 82.4 | 58.7 → 12.0 | no |
| `assets/modes/survival/abandoned_city_v2/landmarks/water_tower.png` | 634×1359 | 1553.9 | 1143.9 → 204.9 | yes |
| `assets/modes/survival/abandoned_city_v2/skyline/ruined_skyline.png` | 2688×516 | 1849.9 | 1431.8 → 157.6 | yes |
| `assets/modes/survival/abandoned_city_v2/vegetation/veg_00.png` | 673×714 | 772.1 | 583.9 → 91.0 | yes |
| `assets/modes/survival/abandoned_city_v2/vegetation/veg_01.png` | 552×682 | 615.8 | 470.8 → 86.3 | no |
| `assets/modes/survival/abandoned_city_v2/vegetation/veg_02.png` | 359×324 | 192.7 | 146.1 → 30.1 | yes |
| `assets/modes/survival/abandoned_city_v2/vegetation/veg_03.png` | 408×336 | 249.0 | 189.7 → 44.0 | no |
| `assets/modes/survival/abandoned_city_v2/vegetation/veg_04.png` | 273×294 | 148.5 | 114.6 → 28.7 | no |
| `assets/modes/survival/abandoned_city_v2/vegetation/veg_05.png` | 474×432 | 380.9 | 291.8 → 70.4 | no |
| `assets/modes/survival/abandoned_city_v2/vegetation/veg_06.png` | 270×416 | 197.1 | 148.1 → 34.5 | no |
| `assets/modes/survival/abandoned_city_v2/vegetation/veg_07.png` | 278×420 | 181.2 | 132.5 → 21.7 | no |
| `assets/modes/survival/abandoned_city_v2/vegetation/veg_08.png` | 188×311 | 94.7 | 68.2 → 12.2 | no |
| `assets/modes/survival/abandoned_city_v2/vegetation/veg_09.png` | 153×155 | 50.9 | 39.3 → 10.8 | no |
| `assets/modes/survival/abandoned_city_v2/vegetation/veg_10.png` | 368×476 | 305.0 | 234.1 → 45.9 | no |
| `assets/modes/survival/abandoned_city_v2/vegetation/veg_11.png` | 138×108 | 30.4 | 22.6 → 4.5 | no |
| `assets/modes/survival/abandoned_city_v2/vegetation/veg_12.png` | 388×372 | 258.8 | 199.2 → 40.3 | no |
| `assets/modes/survival/abandoned_city_v2/vegetation/veg_13.png` | 491×287 | 254.8 | 194.2 → 37.8 | yes |
| `assets/modes/survival/abandoned_city_v2/vegetation/veg_14.png` | 314×223 | 136.0 | 105.7 → 23.1 | no |
| `assets/modes/survival/abandoned_city_v2/vegetation/veg_15.png` | 220×260 | 110.8 | 85.4 → 22.3 | no |
| `assets/modes/survival/abandoned_city_v2/vegetation/veg_16.png` | 171×259 | 85.7 | 67.7 → 20.5 | no |
| `assets/modes/survival/abandoned_city_v2/vegetation/veg_17.png` | 388×235 | 173.1 | 138.1 → 40.5 | no |
| `assets/modes/survival/abandoned_city_v2/vegetation/veg_18.png` | 210×162 | 68.5 | 51.5 → 9.9 | no |
| `assets/modes/survival/abandoned_city_v2/vegetation/veg_19.png` | 141×117 | 37.7 | 28.4 → 8.2 | no |
| `assets/modes/survival/abandoned_city_v2/vegetation/veg_20.png` | 164×162 | 50.8 | 38.1 → 7.8 | no |
| `assets/modes/survival/abandoned_city_v2/vegetation/veg_21.png` | 538×295 | 284.5 | 219.6 → 45.1 | yes |
| `assets/modes/survival/abandoned_city_v2/vegetation/veg_22.png` | 415×319 | 266.1 | 205.4 → 59.3 | no |
| `assets/modes/survival/abandoned_city_v2/vegetation/veg_23.png` | 139×95 | 28.8 | 22.4 → 7.1 | no |
| `assets/modes/survival/abandoned_city_v2/vegetation/veg_24.png` | 332×138 | 90.9 | 69.4 → 14.7 | no |
| `assets/modes/survival/abandoned_city_v2/vegetation/veg_25.png` | 203×197 | 88.0 | 66.2 → 20.6 | no |
| `assets/modes/survival/abandoned_city_v2/vegetation/veg_26.png` | 271×86 | 49.0 | 39.5 → 11.6 | no |
| `assets/modes/survival/abandoned_city_v2/vegetation/veg_27.png` | 306×134 | 81.9 | 61.4 → 14.9 | no |
| `assets/modes/survival/abandoned_city_v2/vegetation/veg_28.png` | 231×192 | 96.1 | 72.9 → 19.9 | no |
| `assets/modes/survival/abandoned_city_v2/vegetation/veg_29.png` | 220×164 | 82.6 | 63.1 → 20.6 | no |
| `assets/modes/survival/abandoned_city_v2/vegetation/veg_30.png` | 406×156 | 123.2 | 96.0 → 20.8 | no |
| `assets/modes/survival/abandoned_city_v2/vegetation/veg_31.png` | 315×164 | 101.1 | 77.8 → 17.5 | no |
| `assets/modes/survival/abandoned_city_v2/vegetation/veg_32.png` | 303×136 | 87.5 | 66.9 → 18.2 | no |
| `assets/modes/survival/abandoned_city_v2/vegetation/veg_33.png` | 178×136 | 53.0 | 40.6 → 11.8 | no |
| `assets/modes/survival/abandoned_city_v2/vegetation/veg_34.png` | 252×194 | 104.1 | 79.6 → 23.5 | no |
| `assets/ui/home_screen/cloud_animations/clouds/home_cloud_cluster_01.png` | 840×300 | 27.0 | 23.3 → 13.2 | yes |
| `assets/ui/home_screen/cloud_animations/clouds/home_cloud_distant_01.png` | 400×100 | 16.0 | 14.9 → 8.5 | yes |
| `assets/ui/home_screen/cloud_animations/clouds/home_cloud_large_01.png` | 660×320 | 21.1 | 18.1 → 10.2 | yes |
| `assets/ui/home_screen/cloud_animations/clouds/home_cloud_large_02.png` | 680×310 | 22.1 | 19.0 → 10.7 | yes |
| `assets/ui/home_screen/cloud_animations/clouds/home_cloud_medium_01.png` | 460×240 | 15.2 | 13.0 → 7.3 | yes |
| `assets/ui/home_screen/cloud_animations/clouds/home_cloud_medium_02.png` | 440×220 | 14.4 | 12.8 → 7.0 | yes |
| `assets/ui/home_screen/cloud_animations/clouds/home_cloud_small_01.png` | 300×150 | 9.2 | 8.4 → 4.6 | yes |
| `assets/ui/home_screen/cloud_animations/effects/cloud_highlight.png` | 400×160 | 3.1 | 1.5 → 1.6 (larger) | yes |
| `assets/ui/home_screen/cloud_animations/effects/home_cloud_glow.png` | 512×512 | 91.9 | 57.6 → 42.2 | yes |
| `assets/ui/home_screen/cloud_animations/effects/home_horizon_glow.png` | 1280×720 | 5.2 | 1.4 → 5.6 (larger) | yes |
| `assets/ui/home_screen/cloud_animations/effects/home_sky_haze.png` | 1280×300 | 2.7 | 0.7 → 3.1 (larger) | yes |
| `assets/ui/home_screen/cloud_animations/effects/home_sun_rays.png` | 1280×720 | 152.2 | 165.1 → 92.4 | yes |
| `assets/ui/home_screen/environment/layer_01_sky.png` | 1920×1080 | 355.3 | 242.4 → 10.2 | yes |
| `assets/ui/home_screen/environment/layer_02_clouds.png` | 1920×1080 | 869.8 | 626.7 → 43.0 | yes |
| `assets/ui/home_screen/environment/layer_03_distant_mountains.png` | 1920×1080 | 2325.5 | 1747.9 → 94.0 | yes |
| `assets/ui/home_screen/environment/layer_04_midground_hills_forest.png` | 1920×1080 | 1506.0 | 1202.7 → 127.3 | yes |
| `assets/ui/home_screen/environment/layer_04b_sign_foliage_backing.png` | 1920×1080 | 2373.0 | 1811.2 → 72.0 | yes |
| `assets/ui/home_screen/environment/layer_05_wooden_fence.png` | 1920×1080 | 1765.8 | 1387.1 → 124.3 | yes |
| `assets/ui/home_screen/environment/layer_06_main_grass_terrain.png` | 1920×1080 | 1855.6 | 1486.0 → 84.4 | yes |
| `assets/ui/home_screen/environment/layer_07_foreground_plants.png` | 1920×1080 | 616.7 | 496.0 → 99.5 | yes |

### Roads and terrain (153): Lossy 0.8

| File | Dimensions | Source | Imported | Direct ref |
|---|---|---:|---:|---|
| `assets/environment/survival/destroyed_city/terrain/dusty_ground/apocalyptic_ground_seamless.png` | 575×512 | 150.6 | 119.1 → 14.0 | no |
| `assets/environment/survival/destroyed_city/terrain/dusty_ground/apocalyptic_subsoil_seamless.png` | 575×512 | 150.6 | 119.1 → 14.0 | no |
| `assets/environment/survival/destroyed_city/terrain/dusty_ground/survival_drivable_ground_strip.png` | 575×512 | 150.6 | 119.1 → 14.0 | no |
| `assets/environment/survival/destroyed_city/terrain/rocks/large_rock_01.png` | 533×459 | 348.7 | 213.7 → 45.3 | no |
| `assets/environment/survival/destroyed_city/terrain/rocks/large_rock_02.png` | 497×483 | 400.8 | 240.6 → 57.6 | no |
| `assets/environment/survival/destroyed_city/terrain/rocks/large_rock_03.png` | 526×380 | 362.6 | 219.9 → 46.0 | no |
| `assets/environment/survival/destroyed_city/terrain/rocks/small_stone_01.png` | 96×83 | 17.0 | 11.2 → 3.6 | no |
| `assets/environment/survival/destroyed_city/terrain/rocks/small_stone_02.png` | 96×93 | 17.0 | 12.0 → 3.3 | no |
| `assets/environment/survival/destroyed_city/terrain/rocks/small_stone_03.png` | 96×69 | 14.9 | 9.7 → 3.1 | no |
| `assets/environment/survival/finish_line/finish_ground.png` | 1774×242 | 507.9 | 384.9 → 31.2 | yes |
| `assets/environment/survival/finish_line/finish_line_marker.png` | 320×56 | 0.6 | 0.3 → 2.5 (larger) | yes |
| `assets/environment/survival/wasteland/environment/foreground_soil_ridge.png` | 2048×220 | 17.1 | 14.1 → 5.7 | no |
| `assets/environment/survival/wasteland/terrain/bones/bone_platform_01.png` | 256×79 | 6.5 | 5.0 → 2.0 | no |
| `assets/environment/survival/wasteland/terrain/bones/bone_platform_02.png` | 256×62 | 4.5 | 4.6 → 1.6 | no |
| `assets/environment/survival/wasteland/terrain/bones/desert_skull_rib_skeleton.png` | 150×51 | 8.0 | 7.9 → 2.8 | no |
| `assets/environment/survival/wasteland/terrain/cracks/crack_overlay_64.png` | 64×64 | 5.4 | 3.8 → 2.8 | no |
| `assets/environment/survival/wasteland/terrain/cracks/dusty_worn_patch_01.png` | 220×72 | 11.3 | 9.9 → 3.1 | no |
| `assets/environment/survival/wasteland/terrain/cracks/dusty_worn_patch_02.png` | 200×64 | 8.6 | 8.0 → 2.5 | no |
| `assets/environment/survival/wasteland/terrain/cracks/fine_crack_01.png` | 256×128 | 3.7 | 3.3 → 2.5 | no |
| `assets/environment/survival/wasteland/terrain/cracks/fine_crack_02.png` | 256×128 | 3.3 | 2.8 → 2.1 | no |
| `assets/environment/survival/wasteland/terrain/cracks/large_crack_cluster_01.png` | 256×160 | 6.4 | 5.3 → 3.2 | no |
| `assets/environment/survival/wasteland/terrain/layers/foreground_rock_silhouette_strip.png` | 512×96 | 3.2 | 2.4 → 1.8 | no |
| `assets/environment/survival/wasteland/terrain/layers/layer_transition_mid_to_bedrock.png` | 512×96 | 1.0 | 0.6 → 1.0 (larger) | no |
| `assets/environment/survival/wasteland/terrain/layers/layer_transition_upper_to_mid.png` | 512×96 | 1.0 | 0.6 → 1.5 (larger) | no |
| `assets/environment/survival/wasteland/terrain/layers/lower_dark_bedrock.png` | 512×512 | 30.8 | 14.0 → 1.3 | no |
| `assets/environment/survival/wasteland/terrain/layers/middle_reddish_earth.png` | 512×512 | 44.4 | 20.2 → 2.1 | no |
| `assets/environment/survival/wasteland/terrain/layers/surface_crust.png` | 512×512 | 81.1 | 49.0 → 3.0 | no |
| `assets/environment/survival/wasteland/terrain/layers/upper_compacted_soil.png` | 512×512 | 58.4 | 26.9 → 2.5 | no |
| `assets/environment/survival/wasteland/terrain/rocks/desert_rock_small_34.png` | 40×32 | 3.2 | 2.4 → 0.8 | no |
| `assets/environment/survival/wasteland/terrain/rocks/desert_rock_small_35.png` | 40×32 | 3.1 | 2.3 → 0.8 | no |
| `assets/environment/survival/wasteland/terrain/rocks/large_boulder_19.png` | 512×349 | 213.5 | 159.8 → 26.1 | no |
| `assets/environment/survival/wasteland/terrain/rocks/large_boulder_21.png` | 512×349 | 231.5 | 172.2 → 29.5 | no |
| `assets/environment/survival/wasteland/terrain/rocks/slab_ledge_23.png` | 425×180 | 84.4 | 60.7 → 9.9 | no |
| `assets/environment/survival/wasteland/terrain/rocks/slab_ledge_24.png` | 410×148 | 75.2 | 54.0 → 8.1 | no |
| `assets/environment/survival/wasteland/terrain/rocks/slab_ledge_25.png` | 425×180 | 85.5 | 61.7 → 10.1 | no |
| `assets/environment/survival/wasteland/terrain/rocks/slab_ledge_26.png` | 411×148 | 76.5 | 54.8 → 8.7 | no |
| `assets/environment/survival/wasteland/terrain/rubble/broken_concrete_chunk_01.png` | 160×96 | 4.3 | 4.2 → 2.1 | no |
| `assets/environment/survival/wasteland/terrain/rubble/broken_slab_01.png` | 220×90 | 4.9 | 4.9 → 2.4 | no |
| `assets/environment/survival/wasteland/terrain/rubble/broken_slab_02.png` | 190×84 | 3.4 | 3.5 → 2.2 | no |
| `assets/environment/survival/wasteland/terrain/rubble/buried_skull_01.png` | 160×110 | 6.2 | 4.3 → 2.4 | no |
| `assets/environment/survival/wasteland/terrain/rubble/masonry_ruins_debris.png` | 512×512 | 114.1 | 53.8 → 41.2 | no |
| `assets/environment/survival/wasteland/terrain/rubble/pipe_debris_01.png` | 180×90 | 4.2 | 4.0 → 1.7 | no |
| `assets/environment/survival/wasteland/terrain/rubble/pipe_debris_02.png` | 180×120 | 6.0 | 3.9 → 2.4 | no |
| `assets/environment/survival/wasteland/terrain/shadows/contact_shadow_01.png` | 192×48 | 4.1 | 3.9 → 1.6 | no |
| `assets/environment/survival/wasteland/terrain/shadows/contact_shadow_02.png` | 128×36 | 2.6 | 1.9 → 0.9 | no |
| `assets/environment/survival/wasteland/terrain/shadows/contact_shadow_03.png` | 256×56 | 5.8 | 5.3 → 2.3 | no |
| `assets/environment/survival/wasteland/terrain/slabs/giant_rib_segment_01.png` | 512×134 | 6.7 | 5.8 → 2.9 | no |
| `assets/environment/survival/wasteland/terrain/slabs/giant_rib_segment_03.png` | 512×136 | 6.7 | 7.1 → 2.9 | no |
| `assets/environment/survival/wasteland/terrain/slabs/giant_rib_segment_05.png` | 512×142 | 7.1 | 7.7 → 3.1 | no |
| `assets/environment/survival/wasteland/terrain/slabs/rib_bone_arch_01.png` | 512×150 | 7.8 | 8.5 → 3.6 | no |
| `assets/environment/survival/wasteland/terrain/slabs/rib_bone_arch_02.png` | 512×143 | 6.6 | 7.2 → 3.8 | no |
| `assets/environment/survival/wasteland/terrain/slabs/rib_bone_arch_03.png` | 512×148 | 7.9 | 8.0 → 3.9 | no |
| `assets/environment/survival/wasteland/terrain/slabs/rib_bone_arch_04.png` | 512×137 | 8.0 | 8.9 → 3.6 | no |
| `assets/environment/survival/wasteland/terrain/underground/embedded_stones_soil.png` | 256×96 | 4.9 | 5.2 → 2.2 | no |
| `assets/environment/survival/wasteland/terrain/underground/particleBrick1a.png` | 19×14 | 0.2 | 0.2 → 0.2 (larger) | no |
| `assets/environment/survival/wasteland/terrain/underground/particleBrick1b.png` | 21×21 | 0.4 | 0.3 → 0.4 (larger) | no |
| `assets/environment/survival/wasteland/terrain/underground/particleBrick2a.png` | 19×14 | 0.2 | 0.2 → 0.2 (larger) | no |
| `assets/environment/survival/wasteland/terrain/underground/particleBrick2b.png` | 21×21 | 0.4 | 0.3 → 0.3 (larger) | no |
| `assets/environment/survival/wasteland/terrain/underground/pebble_01.png` | 48×36 | 1.1 | 0.9 → 0.8 | no |
| `assets/environment/survival/wasteland/terrain/underground/pebble_02.png` | 48×36 | 1.1 | 0.9 → 0.7 | no |
| `assets/environment/survival/wasteland/terrain/underground/pebble_03.png` | 48×36 | 1.1 | 0.9 → 0.6 | no |
| `assets/environment/survival/wasteland/terrain/underground/pebble_04.png` | 48×36 | 1.1 | 0.9 → 0.7 | no |
| `assets/environment/survival/wasteland/terrain/underground/pebble_cluster_01.png` | 128×48 | 2.5 | 2.8 → 1.3 | no |
| `assets/environments/heaven/architecture/heaven_cloud_underside.png` | 1024×512 | 85.4 | 54.3 → 25.4 | yes |
| `assets/environments/heaven/architecture/heaven_marble_balustrade.png` | 640×96 | 2.8 | 2.3 → 7.5 (larger) | no |
| `assets/environments/heaven/architecture/heaven_marble_deck_inlaid.png` | 1920×80 | 17.1 | 7.5 → 6.7 | yes |
| `assets/environments/heaven/architecture/heaven_marble_deck_v2.png` | 1920×80 | 39.8 | 30.2 → 6.2 | yes |
| `assets/environments/heaven/architecture/heaven_marble_floor.png` | 1920×100 | 2.8 | 0.5 → 5.0 (larger) | no |
| `assets/environments/heaven/architecture/heaven_palace_entablature.png` | 1280×80 | 1.4 | 0.4 → 11.6 (larger) | yes |
| `assets/environments/heaven/architecture/heaven_viaduct_arch_cutout.png` | 640×280 | 5.1 | 2.4 → 6.7 (larger) | no |
| `assets/environments/heaven/architecture/heaven_viaduct_arch_v2.png` | 640×280 | 21.6 | 14.5 → 9.5 | yes |
| `assets/environments/hell/architecture/hell_bridge/hell_volcanic_bridge_arch_v2.png` | 640×280 | 87.5 | 64.9 → 20.3 | yes |
| `assets/environments/hell/architecture/hell_bridge/hell_volcanic_subsoil_v2.png` | 1024×1024 | 999.0 | 746.1 → 59.9 | yes |
| `assets/environments/hell/architecture/hell_bridge/stone_bridge_masonry.png` | 512×512 | 169.5 | 157.0 → 24.0 | yes |
| `assets/environments/hell/architecture/stone_terrain/hell_molten_edge_v2.png` | 512×32 | 12.3 | 12.7 → 3.7 | yes |
| `assets/environments/hell/architecture/stone_terrain/hell_volcanic_basalt_road_v2.png` | 1024×128 | 194.5 | 154.2 → 30.1 | yes |
| `assets/environments/hell/architecture/stone_terrain/hell_volcanic_brick_surface.png` | 512×128 | 66.3 | 47.4 → 8.0 | yes |
| `assets/modes/indian_roadways/common/roads/indian_guardrail_concrete.png` | 800×240 | 12.1 | 8.0 → 7.6 | yes |
| `assets/modes/indian_roadways/common/roads/indian_road_highway_divider.png` | 128×24 | 0.2 | 0.1 → 0.2 (larger) | no |
| `assets/modes/indian_roadways/common/roads/indian_road_yellow_stripes.png` | 128×24 | 0.2 | 0.1 → 0.2 (larger) | no |
| `assets/modes/indian_roadways/common/roads/visual_upgrade_v2/indian_guardrail_concrete.png` | 800×240 | 12.1 | 8.0 → 7.6 | yes |
| `assets/modes/indian_roadways/common/roads/visual_upgrade_v2/indian_road_highway_divider.png` | 128×24 | 0.2 | 0.1 → 0.2 (larger) | no |
| `assets/modes/indian_roadways/common/roads/visual_upgrade_v2/indian_road_yellow_stripes.png` | 128×24 | 0.2 | 0.1 → 0.2 (larger) | no |
| `assets/modes/survival/abandoned_city/bridge/survival_city_bridge_cracks_rebar.png` | 220×110 | 5.0 | 5.7 → 3.3 | no |
| `assets/modes/survival/abandoned_city/bridge/survival_city_bridge_deck_01.png` | 640×150 | 99.3 | 72.9 → 11.8 | no |
| `assets/modes/survival/abandoned_city/bridge/survival_city_bridge_deck_02.png` | 640×150 | 97.5 | 72.2 → 11.9 | no |
| `assets/modes/survival/abandoned_city/bridge/survival_city_bridge_pillar_01.png` | 150×400 | 68.1 | 45.5 → 6.2 | no |
| `assets/modes/survival/abandoned_city/bridge/survival_city_bridge_pillar_02.png` | 150×400 | 71.7 | 50.3 → 8.1 | no |
| `assets/modes/survival/abandoned_city/bridge/survival_city_bridge_pillar_footing.png` | 180×74 | 19.6 | 12.8 → 2.5 | no |
| `assets/modes/survival/abandoned_city/bridge/survival_city_bridge_railing_bent.png` | 520×96 | 1.9 | 1.4 → 3.6 (larger) | no |
| `assets/modes/survival/abandoned_city/bridge/survival_city_bridge_railing_intact.png` | 520×96 | 0.7 | 0.4 → 1.8 (larger) | no |
| `assets/modes/survival/abandoned_city/foreground/survival_city_fg_ground_strip.png` | 2048×230 | 514.0 | 394.7 → 54.5 | no |
| `assets/modes/survival/abandoned_city/terrain/survival_city_contact_shadow_01.png` | 192×48 | 3.3 | 3.2 → 1.8 | no |
| `assets/modes/survival/abandoned_city/terrain/survival_city_contact_shadow_02.png` | 256×56 | 4.2 | 4.0 → 2.5 | no |
| `assets/modes/survival/abandoned_city/terrain/survival_city_road_crack_01.png` | 256×128 | 3.3 | 3.1 → 1.7 | no |
| `assets/modes/survival/abandoned_city/terrain/survival_city_road_crack_02.png` | 256×128 | 2.7 | 2.7 → 1.7 | no |
| `assets/modes/survival/abandoned_city/terrain/survival_city_road_crack_03.png` | 256×128 | 3.3 | 2.9 → 1.5 | no |
| `assets/modes/survival/abandoned_city/terrain/survival_city_road_surface_crust.png` | 512×512 | 584.3 | 390.8 → 81.5 | no |
| `assets/modes/survival/abandoned_city/terrain/survival_city_wall_brick.png` | 512×512 | 253.8 | 216.7 → 57.2 | no |
| `assets/modes/survival/abandoned_city/terrain/survival_city_wall_brick_patch_01.png` | 260×140 | 59.3 | 57.0 → 7.8 | no |
| `assets/modes/survival/abandoned_city/terrain/survival_city_wall_brick_patch_02.png` | 220×130 | 47.9 | 45.3 → 6.9 | no |
| `assets/modes/survival/abandoned_city/terrain/survival_city_wall_concrete.png` | 512×512 | 476.0 | 351.1 → 45.9 | no |
| `assets/modes/survival/abandoned_city/terrain/survival_city_wall_crack_01.png` | 220×220 | 5.3 | 4.3 → 2.4 | no |
| `assets/modes/survival/abandoned_city/terrain/survival_city_wall_crack_02.png` | 220×220 | 4.5 | 3.7 → 2.1 | no |
| `assets/modes/survival/abandoned_city/terrain/survival_city_wall_crack_03.png` | 220×220 | 5.5 | 4.3 → 2.3 | no |
| `assets/modes/survival/abandoned_city/terrain/survival_city_wall_mixed_masonry.png` | 512×512 | 452.5 | 360.1 → 41.0 | no |
| `assets/modes/survival/abandoned_city/terrain/survival_city_wall_soil_base.png` | 512×512 | 494.8 | 350.1 → 56.9 | no |
| `assets/modes/survival/abandoned_city/terrain/survival_city_wall_transition_brick_soil.png` | 512×96 | 56.9 | 37.8 → 7.7 | no |
| `assets/modes/survival/abandoned_city/terrain/survival_city_wall_transition_concrete_brick.png` | 512×96 | 54.5 | 36.9 → 7.3 | no |
| `assets/modes/survival/abandoned_city_v2/landmarks/bridge_deck_broken.png` | 730×402 | 494.5 | 349.7 → 45.2 | yes |
| `assets/modes/survival/abandoned_city_v2/landmarks/bridge_elevated_full.png` | 1736×875 | 2232.6 | 1592.4 → 170.4 | yes |
| `assets/modes/survival/abandoned_city_v2/landmarks/bridge_pillar_broken.png` | 278×294 | 139.0 | 101.3 → 14.8 | yes |
| `assets/modes/survival/abandoned_city_v2/landmarks/bridge_pillar_tall.png` | 216×533 | 167.3 | 122.7 → 12.6 | yes |
| `assets/modes/survival/abandoned_city_v2/landmarks/guardrail_01.png` | 386×201 | 123.2 | 88.7 → 12.6 | no |
| `assets/modes/survival/abandoned_city_v2/landmarks/guardrail_02.png` | 436×260 | 173.5 | 124.7 → 17.0 | no |
| `assets/modes/survival/abandoned_city_v2/terrain/road_crust_tile.png` | 1080×74 | 163.6 | 118.4 → 14.6 | no |
| `assets/modes/survival/abandoned_city_v2/terrain/terrain_mod_00.png` | 632×383 | 457.7 | 332.9 → 39.1 | no |
| `assets/modes/survival/abandoned_city_v2/terrain/terrain_mod_01.png` | 632×562 | 647.6 | 469.1 → 47.1 | no |
| `assets/modes/survival/abandoned_city_v2/terrain/terrain_mod_02.png` | 633×495 | 580.2 | 419.4 → 43.1 | no |
| `assets/modes/survival/abandoned_city_v2/terrain/terrain_mod_03.png` | 633×274 | 348.9 | 254.1 → 31.8 | no |
| `assets/modes/survival/abandoned_city_v2/terrain/terrain_mod_04.png` | 632×510 | 592.0 | 428.7 → 43.8 | no |
| `assets/modes/survival/abandoned_city_v2/terrain/terrain_mod_05.png` | 632×436 | 538.4 | 390.2 → 46.8 | no |
| `assets/modes/survival/abandoned_city_v2/terrain/terrain_mod_06.png` | 632×337 | 413.0 | 297.6 → 36.2 | no |
| `assets/modes/survival/abandoned_city_v2/terrain/terrain_mod_07.png` | 633×328 | 329.5 | 228.7 → 25.7 | no |
| `assets/modes/survival/abandoned_city_v2/terrain/terrain_mod_08.png` | 280×132 | 78.3 | 56.8 → 8.9 | no |
| `assets/modes/survival/abandoned_city_v2/terrain/terrain_mod_09.png` | 274×226 | 100.1 | 71.7 → 10.1 | no |
| `assets/modes/survival/abandoned_city_v2/terrain/wall_brick_tile.png` | 400×270 | 222.5 | 168.5 → 21.2 | no |
| `assets/modes/survival/abandoned_city_v2/terrain/wall_concrete_tile.png` | 440×340 | 276.9 | 199.1 → 15.1 | no |
| `assets/modes/survival/abandoned_city_v2/walls/prop_00.png` | 822×139 | 210.6 | 155.1 → 22.7 | no |
| `assets/modes/survival/abandoned_city_v2/walls/prop_01.png` | 821×138 | 208.4 | 154.8 → 24.0 | no |
| `assets/modes/survival/abandoned_city_v2/walls/prop_02.png` | 821×216 | 354.4 | 254.7 → 35.3 | no |
| `assets/modes/survival/abandoned_city_v2/walls/prop_03.png` | 822×321 | 519.9 | 371.1 → 47.5 | no |
| `assets/modes/survival/abandoned_city_v2/walls/prop_04.png` | 821×332 | 532.8 | 381.4 → 46.5 | no |
| `assets/modes/survival/abandoned_city_v2/walls/prop_05.png` | 375×126 | 86.1 | 62.7 → 10.6 | no |
| `assets/modes/survival/abandoned_city_v2/walls/prop_06.png` | 415×119 | 98.7 | 73.0 → 12.3 | no |
| `assets/terrain/landslide/cracked_asphalt_road.png` | 512×128 | 74.5 | 59.2 → 6.7 | yes |
| `assets/terrain/landslide/falling_rock_01.png` | 64×64 | 1.9 | 1.7 → 0.5 | yes |
| `assets/terrain/landslide/falling_rock_02.png` | 64×64 | 1.9 | 1.6 → 0.5 | yes |
| `assets/terrain/landslide/landslide_collapse_surface.png` | 512×160 | 118.6 | 80.7 → 13.6 | yes |
| `assets/terrain/ramps/heaven_ramp_deck.png` | 512×128 | 4.1 | 2.5 → 3.9 (larger) | yes |
| `assets/terrain/ramps/heaven_ramp_post.png` | 180×140 | 4.6 | 4.8 → 2.8 | yes |
| `assets/terrain/ramps/heaven_ramp_support_beam.png` | 192×320 | 9.0 | 9.0 → 4.9 | yes |
| `assets/terrain/rocks/large_rock_boulder_01.png` | 180×131 | 43.9 | 30.6 → 7.9 | yes |
| `assets/terrain/rocks/rock_hill_slope_left.png` | 70×70 | 0.8 | 0.4 → 0.7 (larger) | no |
| `assets/terrain/rocks/rock_hill_slope_right.png` | 70×70 | 0.7 | 0.4 → 0.6 (larger) | no |
| `assets/terrain/rocks/small_stones_pebbles.png` | 70×70 | 1.8 | 1.3 → 0.8 | no |
| `assets/terrain/surfaces/brown_soil_subsurface.png` | 70×70 | 0.8 | 0.5 → 0.3 | yes |
| `assets/terrain/surfaces/countryside_earth_strata.png` | 256×256 | 20.8 | 15.0 → 1.8 | no |
| `assets/terrain/surfaces/countryside_grass_top.png` | 256×128 | 12.6 | 8.9 → 2.2 | no |
| `assets/terrain/surfaces/countryside_grass_top_rich.png` | 512×128 | 124.3 | 95.8 → 18.2 | yes |
| `assets/terrain/surfaces/countryside_soil_strata_rich.png` | 512×512 | 337.6 | 247.3 → 20.9 | yes |
| `assets/terrain/surfaces/grass_top_edge.png` | 70×70 | 1.2 | 0.6 → 0.6 | yes |
| `assets/terrain/transitions/dirt_pattern_01.png` | 70×70 | 0.9 | 0.6 → 0.5 | yes |

### Obstacles (77): Lossy 0.8

| File | Dimensions | Source | Imported | Direct ref |
|---|---|---:|---:|---|
| `assets/modes/indian_roadways/common/roads/indian_road_barricade_yellow_black.png` | 640×240 | 13.5 | 12.5 → 21.2 (larger) | yes |
| `assets/modes/indian_roadways/common/roads/indian_traffic_cone.png` | 512×512 | 19.6 | 12.9 → 11.2 | yes |
| `assets/modes/indian_roadways/common/roads/visual_upgrade_v2/indian_road_barricade_yellow_black.png` | 640×240 | 13.5 | 12.5 → 21.2 (larger) | yes |
| `assets/modes/indian_roadways/common/roads/visual_upgrade_v2/indian_traffic_cone.png` | 512×512 | 19.6 | 12.9 → 11.2 | yes |
| `assets/obstacles/survival/burning_asteroid/flaming_asteroid_512.png` | 512×512 | 137.0 | 110.7 → 22.6 | yes |
| `assets/obstacles/survival/foods/coconut/coconut.png` | 256×248 | 32.0 | 24.3 → 9.6 | yes |
| `assets/obstacles/survival/foods/dosa/dosa.png` | 1142×279 | 484.9 | 334.9 → 46.6 | yes |
| `assets/obstacles/survival/foods/idli/idli.png` | 870×870 | 595.7 | 453.2 → 21.2 | yes |
| `assets/obstacles/survival/foods/jalebi/jalebi.png` | 902×903 | 1080.2 | 804.0 → 120.5 | yes |
| `assets/obstacles/survival/foods/murukku/murukku.png` | 933×933 | 1359.0 | 988.9 → 168.0 | yes |
| `assets/obstacles/survival/foods/pani_puri/pani_puri.png` | 766×764 | 748.1 | 511.0 → 56.9 | yes |
| `assets/obstacles/survival/foods/pani_puri/pani_puri_cluster.png` | 863×677 | 575.2 | 405.7 → 37.5 | yes |
| `assets/obstacles/survival/foods/samosa/samosa.png` | 859×800 | 736.9 | 496.2 → 54.1 | yes |
| `assets/obstacles/survival/foods/vada/vada.png` | 792×792 | 833.2 | 595.8 → 76.2 | yes |
| `assets/obstacles/survival/pothole/pothole_crater_road_decal.png` | 280×110 | 2.3 | 1.3 → 2.3 (larger) | yes |
| `assets/obstacles/survival/pothole/pothole_edge_crack_detail.png` | 300×120 | 1.3 | 1.1 → 1.1 (larger) | yes |
| `assets/obstacles/survival/unburned_asteroid/rotation_animation_frames/asteroid_rot_01.png` | 180×180 | 3.6 | 1.8 → 2.9 (larger) | yes |
| `assets/obstacles/survival/unburned_asteroid/rotation_animation_frames/asteroid_rot_02.png` | 180×180 | 21.2 | 16.3 → 6.0 | yes |
| `assets/obstacles/survival/unburned_asteroid/rotation_animation_frames/asteroid_rot_03.png` | 180×180 | 3.6 | 1.8 → 2.9 (larger) | yes |
| `assets/obstacles/survival/unburned_asteroid/rotation_animation_frames/asteroid_rot_04.png` | 180×180 | 20.6 | 16.3 → 6.0 | yes |
| `assets/obstacles/survival/unburned_asteroid/rotation_animation_frames/asteroid_rot_05.png` | 180×180 | 3.6 | 1.8 → 2.8 (larger) | yes |
| `assets/obstacles/survival/unburned_asteroid/rotation_animation_frames/asteroid_rot_06.png` | 180×180 | 20.9 | 16.2 → 6.1 | yes |
| `assets/obstacles/survival/unburned_asteroid/rotation_animation_frames/asteroid_rot_07.png` | 180×180 | 3.6 | 1.8 → 2.9 (larger) | yes |
| `assets/obstacles/survival/unburned_asteroid/rotation_animation_frames/asteroid_rot_08.png` | 180×180 | 20.6 | 16.2 → 6.0 | yes |
| `assets/obstacles/survival/unburned_asteroid/unburned_asteroid_main_sprite.png` | 180×180 | 3.6 | 1.8 → 2.9 (larger) | yes |
| `assets/survival/obstacles/falling_ac_unit/ac_unit_damaged.png` | 168×135 | 58.1 | 41.2 → 10.4 | yes |
| `assets/survival/obstacles/falling_ac_unit/ac_unit_impact.png` | 110×144 | 41.6 | 29.2 → 11.1 | yes |
| `assets/survival/obstacles/falling_ac_unit/ac_unit_main.png` | 231×234 | 124.5 | 86.8 → 16.7 | yes |
| `assets/survival/obstacles/falling_ac_unit/ac_unit_pose_02.png` | 127×116 | 37.8 | 25.8 → 5.5 | yes |
| `assets/survival/obstacles/falling_ac_unit/ac_unit_pose_03.png` | 132×132 | 44.0 | 29.4 → 6.1 | yes |
| `assets/survival/obstacles/falling_ac_unit/ac_unit_pose_04.png` | 127×141 | 45.7 | 30.9 → 6.6 | yes |
| `assets/survival/obstacles/falling_ac_unit/ac_unit_pose_05.png` | 123×107 | 35.0 | 24.5 → 6.4 | yes |
| `assets/survival/obstacles/falling_concrete_chunks/concrete_chunk_large_01.png` | 170×126 | 48.8 | 34.8 → 6.4 | yes |
| `assets/survival/obstacles/falling_concrete_chunks/concrete_chunk_large_02.png` | 123×125 | 34.8 | 24.4 → 4.8 | yes |
| `assets/survival/obstacles/falling_concrete_chunks/concrete_chunk_large_03.png` | 120×121 | 32.5 | 22.3 → 4.2 | yes |
| `assets/survival/obstacles/falling_concrete_chunks/concrete_chunk_medium_01.png` | 117×94 | 25.5 | 17.2 → 3.2 | yes |
| `assets/survival/obstacles/falling_concrete_chunks/concrete_chunk_medium_02.png` | 98×78 | 18.7 | 12.8 → 3.0 | no |
| `assets/survival/obstacles/falling_concrete_chunks/concrete_chunk_small_01.png` | 91×68 | 15.6 | 10.3 → 2.7 | yes |
| `assets/survival/obstacles/falling_concrete_chunks/concrete_impact.png` | 314×256 | 167.7 | 127.3 → 36.0 | yes |
| `assets/survival/obstacles/falling_metal_sheet/metal_sheet_impact.png` | 112×140 | 40.6 | 28.7 → 10.0 | yes |
| `assets/survival/obstacles/falling_metal_sheet/metal_sheet_landed.png` | 176×81 | 36.3 | 26.0 → 7.1 | yes |
| `assets/survival/obstacles/falling_metal_sheet/metal_sheet_main.png` | 236×260 | 122.2 | 87.7 → 12.4 | yes |
| `assets/survival/obstacles/falling_metal_sheet/metal_sheet_pose_02.png` | 135×139 | 42.2 | 30.2 → 5.3 | yes |
| `assets/survival/obstacles/falling_metal_sheet/metal_sheet_pose_03.png` | 143×126 | 42.4 | 29.2 → 5.0 | yes |
| `assets/survival/obstacles/falling_metal_sheet/metal_sheet_pose_04.png` | 126×138 | 39.4 | 27.8 → 4.6 | yes |
| `assets/survival/obstacles/falling_metal_sheet/metal_sheet_pose_05.png` | 118×132 | 35.6 | 25.7 → 4.7 | yes |
| `assets/survival/obstacles/falling_satellite_dish/satellite_dish_broken.png` | 176×107 | 48.7 | 33.6 → 9.3 | yes |
| `assets/survival/obstacles/falling_satellite_dish/satellite_dish_impact.png` | 126×49 | 17.2 | 12.1 → 5.0 | yes |
| `assets/survival/obstacles/falling_satellite_dish/satellite_dish_main.png` | 135×168 | 54.9 | 38.9 → 7.8 | yes |
| `assets/survival/obstacles/falling_satellite_dish/satellite_dish_pose_02.png` | 118×140 | 39.9 | 27.6 → 5.5 | yes |
| `assets/survival/obstacles/falling_satellite_dish/satellite_dish_pose_03.png` | 117×135 | 38.4 | 26.6 → 5.5 | yes |
| `assets/survival/obstacles/falling_satellite_dish/satellite_dish_pose_04.png` | 118×133 | 37.9 | 26.7 → 6.0 | yes |
| `assets/survival/obstacles/falling_satellite_dish/satellite_dish_pose_05.png` | 122×114 | 34.4 | 23.6 → 5.3 | yes |
| `assets/survival/obstacles/falling_streetlight/streetlight_base.png` | 151×127 | 25.4 | 21.3 → 6.4 | yes |
| `assets/survival/obstacles/falling_streetlight/streetlight_fallen.png` | 168×90 | 20.8 | 18.4 → 6.2 | yes |
| `assets/survival/obstacles/falling_streetlight/streetlight_impact.png` | 201×125 | 61.4 | 46.1 → 16.3 | yes |
| `assets/survival/obstacles/falling_streetlight/streetlight_lean_01.png` | 167×307 | 29.4 | 25.3 → 7.6 | yes |
| `assets/survival/obstacles/falling_streetlight/streetlight_lean_02.png` | 221×279 | 30.2 | 26.2 → 7.8 | yes |
| `assets/survival/obstacles/falling_streetlight/streetlight_lean_03.png` | 274×240 | 29.9 | 25.7 → 7.7 | yes |
| `assets/survival/obstacles/falling_streetlight/streetlight_lean_04.png` | 292×154 | 26.7 | 23.6 → 7.0 | yes |
| `assets/survival/obstacles/falling_streetlight/streetlight_upright.png` | 167×320 | 33.4 | 29.7 → 9.2 | yes |
| `assets/survival/obstacles/falling_traffic_signal/traffic_signal_base.png` | 106×120 | 15.1 | 13.4 → 4.3 | yes |
| `assets/survival/obstacles/falling_traffic_signal/traffic_signal_fallen.png` | 321×122 | 50.3 | 44.5 → 13.9 | yes |
| `assets/survival/obstacles/falling_traffic_signal/traffic_signal_impact.png` | 139×68 | 23.8 | 18.1 → 6.8 | yes |
| `assets/survival/obstacles/falling_traffic_signal/traffic_signal_lean_01.png` | 155×350 | 46.2 | 38.7 → 10.5 | yes |
| `assets/survival/obstacles/falling_traffic_signal/traffic_signal_lean_02.png` | 211×334 | 48.2 | 39.9 → 10.6 | yes |
| `assets/survival/obstacles/falling_traffic_signal/traffic_signal_lean_03.png` | 266×257 | 46.6 | 38.7 → 10.1 | yes |
| `assets/survival/obstacles/falling_traffic_signal/traffic_signal_upright.png` | 130×351 | 48.6 | 41.6 → 11.3 | yes |
| `assets/survival/obstacles/rolling_giant_tire/giant_tire_dust.png` | 331×90 | 54.8 | 40.2 → 10.8 | yes |
| `assets/survival/obstacles/rolling_giant_tire/giant_tire_large.png` | 319×320 | 194.1 | 136.4 → 17.6 | yes |
| `assets/survival/obstacles/rolling_giant_tire/giant_tire_small_01.png` | 161×161 | 57.6 | 39.6 → 6.8 | no |
| `assets/survival/obstacles/rolling_giant_tire/giant_tire_small_02.png` | 150×160 | 54.7 | 37.9 → 6.7 | no |
| `assets/survival/obstacles/rusty_rolling_barrel/rusty_barrel_damaged.png` | 173×114 | 47.1 | 33.5 → 6.5 | yes |
| `assets/survival/obstacles/rusty_rolling_barrel/rusty_barrel_impact.png` | 244×66 | 35.9 | 26.2 → 8.1 | yes |
| `assets/survival/obstacles/rusty_rolling_barrel/rusty_barrel_main.png` | 292×204 | 116.6 | 86.2 → 11.7 | yes |
| `assets/survival/obstacles/rusty_rolling_barrel/rusty_barrel_variant_02.png` | 166×116 | 43.6 | 32.2 → 5.6 | yes |
| `assets/survival/obstacles/rusty_rolling_barrel/rusty_barrel_variant_03.png` | 164×117 | 43.3 | 31.9 → 5.6 | yes |

### Cars and vehicles (109): Lossy 0.9

| File | Dimensions | Source | Imported | Direct ref |
|---|---|---:|---:|---|
| `art/vehicles/jeep_body.png` | 320×160 | 7.2 | 6.4 → 4.5 | no |
| `assets/vehicles/blue_flame_truck/vehicle_assembled_preview.png` | 493×351 | 449.1 | 117.9 → 37.4 | yes |
| `assets/vehicles/blue_flame_truck/vehicle_body_truck_side.png` | 641×399 | 291.6 | 193.8 → 51.0 | yes |
| `assets/vehicles/blue_flame_truck/wheel.png` | 240×240 | 106.5 | 61.7 → 18.3 | yes |
| `assets/vehicles/blue_flame_truck/wheel_front.png` | 240×240 | 20.2 | 10.4 → 6.3 | no |
| `assets/vehicles/blue_flame_truck/wheel_rear.png` | 240×240 | 20.1 | 10.3 → 6.3 | no |
| `assets/vehicles/blue_flame_truck/wheel_rim_hub_detailed.png` | 140×140 | 19.7 | 13.6 → 6.7 | yes |
| `assets/vehicles/exhaust/exhaust_pipe.png` | 160×100 | 7.9 | 7.0 → 3.4 | yes |
| `assets/vehicles/garage/car_01/body.png` | 470×259 | 137.4 | 93.2 → 20.5 | yes |
| `assets/vehicles/garage/car_01/car_01.png` | 470×319 | 140.4 | 108.5 → 28.6 | yes |
| `assets/vehicles/garage/car_01/wheel.png` | 105×105 | 5.6 | 2.3 → 2.2 | no |
| `assets/vehicles/garage/car_01/wheel_front.png` | 105×105 | 37.7 | 12.9 → 4.5 | yes |
| `assets/vehicles/garage/car_01/wheel_rear.png` | 105×105 | 37.7 | 12.9 → 4.5 | yes |
| `assets/vehicles/garage/car_02/body.png` | 558×327 | 151.7 | 113.1 → 33.8 | yes |
| `assets/vehicles/garage/car_02/car_02.png` | 558×350 | 184.7 | 136.6 → 45.0 | yes |
| `assets/vehicles/garage/car_02/wheel.png` | 123×126 | 32.4 | 19.0 → 6.6 | yes |
| `assets/vehicles/garage/car_02/wheel_back.png` | 123×126 | 10.9 | 4.5 → 4.3 | no |
| `assets/vehicles/garage/car_02/wheel_front.png` | 123×126 | 48.5 | 19.6 → 6.2 | no |
| `assets/vehicles/garage/car_02/wheel_rear.png` | 123×126 | 48.5 | 19.5 → 6.4 | no |
| `assets/vehicles/garage/car_04/body.png` | 1791×800 | 1545.9 | 1041.6 → 110.7 | yes |
| `assets/vehicles/garage/car_04/car_04.png` | 1791×931 | 1455.5 | 1028.5 → 135.7 | yes |
| `assets/vehicles/garage/car_04/wheel.png` | 282×282 | 140.9 | 86.3 → 24.6 | yes |
| `assets/vehicles/garage/car_04/wheel_back.png` | 282×282 | 47.7 | 30.9 → 8.6 | no |
| `assets/vehicles/garage/car_04/wheel_front.png` | 282×282 | 47.7 | 30.9 → 8.6 | no |
| `assets/vehicles/garage/car_04/wheel_rear.png` | 282×282 | 47.7 | 30.9 → 8.6 | no |
| `assets/vehicles/garage/car_06/body.png` | 830×973 | 686.5 | 481.6 → 82.0 | yes |
| `assets/vehicles/garage/car_06/car_06.png` | 830×1052 | 777.9 | 534.7 → 109.0 | yes |
| `assets/vehicles/garage/car_06/wheel.png` | 217×211 | 83.4 | 48.9 → 14.6 | yes |
| `assets/vehicles/garage/car_06/wheel_back.png` | 217×211 | 9.8 | 3.9 → 4.1 (larger) | no |
| `assets/vehicles/garage/car_06/wheel_front.png` | 217×211 | 9.8 | 3.9 → 4.1 (larger) | no |
| `assets/vehicles/garage/car_06/wheel_rear.png` | 217×211 | 9.8 | 3.9 → 4.1 (larger) | no |
| `assets/vehicles/garage/car_07/body.png` | 740×336 | 186.2 | 139.5 → 29.6 | yes |
| `assets/vehicles/garage/car_07/car_07.png` | 740×336 | 187.7 | 143.0 → 35.0 | yes |
| `assets/vehicles/garage/car_07/wheel.png` | 88×88 | 17.6 | 10.4 → 4.3 | yes |
| `assets/vehicles/garage/car_07/wheel_back.png` | 88×88 | 9.0 | 6.1 → 3.0 | no |
| `assets/vehicles/garage/car_07/wheel_front.png` | 88×88 | 9.0 | 6.1 → 3.0 | no |
| `assets/vehicles/garage/car_07/wheel_rear.png` | 88×88 | 9.0 | 6.1 → 3.0 | no |
| `assets/vehicles/garage/car_08/body.png` | 2258×1310 | 1055.3 | 804.5 → 144.4 | yes |
| `assets/vehicles/garage/car_08/body_burnt.png` | 2258×1310 | 369.1 | 282.2 → 80.7 | no |
| `assets/vehicles/garage/car_08/car_08.png` | 2258×1310 | 1483.6 | 1186.5 → 239.2 | yes |
| `assets/vehicles/garage/car_08/wheel.png` | 512×512 | 322.8 | 198.7 → 43.3 | yes |
| `assets/vehicles/garage/car_08/wheel_burnt.png` | 512×512 | 83.8 | 52.3 → 19.4 | no |
| `assets/vehicles/garage/car_08/wheel_front.png` | 512×512 | 87.6 | 46.2 → 20.5 | no |
| `assets/vehicles/garage/car_08/wheel_rear.png` | 512×512 | 87.6 | 46.2 → 20.5 | no |
| `assets/vehicles/garage/car_10/body.png` | 759×376 | 257.8 | 177.8 → 44.1 | yes |
| `assets/vehicles/garage/car_10/car_10.png` | 759×433 | 313.6 | 235.2 → 65.6 | yes |
| `assets/vehicles/garage/car_10/wheel.png` | 171×170 | 54.4 | 34.3 → 11.1 | yes |
| `assets/vehicles/garage/car_10/wheel_front.png` | 171×170 | 32.5 | 21.8 → 8.2 | no |
| `assets/vehicles/garage/car_10/wheel_rear.png` | 171×170 | 32.5 | 21.8 → 8.2 | no |
| `assets/vehicles/garage/car_11/body.png` | 641×399 | 49.0 | 32.6 → 20.8 | no |
| `assets/vehicles/garage/car_11/body_no_driver.png` | 641×399 | 47.5 | 31.4 → 18.3 | yes |
| `assets/vehicles/garage/car_11/car_11.png` | 642×500 | 80.1 | 48.0 → 33.7 | yes |
| `assets/vehicles/garage/car_11/wheel.png` | 241×240 | 20.2 | 10.4 → 6.3 | no |
| `assets/vehicles/garage/car_11/wheel_back.png` | 240×240 | 20.2 | 10.4 → 6.3 | no |
| `assets/vehicles/garage/car_11/wheel_front.png` | 241×240 | 20.2 | 10.4 → 6.3 | yes |
| `assets/vehicles/garage/car_11/wheel_rear.png` | 240×240 | 20.2 | 10.4 → 6.3 | yes |
| `assets/vehicles/garage/car_14/body.png` | 796×422 | 390.2 | 258.0 → 74.0 | yes |
| `assets/vehicles/garage/car_14/car_14.png` | 863×483 | 459.2 | 319.8 → 101.5 | yes |
| `assets/vehicles/garage/car_14/wheel.png` | 256×255 | 108.9 | 69.2 → 24.7 | yes |
| `assets/vehicles/garage/car_14/wheel_front.png` | 256×255 | 25.5 | 13.2 → 11.2 | no |
| `assets/vehicles/garage/car_14/wheel_rear.png` | 256×255 | 25.5 | 13.2 → 11.2 | no |
| `assets/vehicles/garage/car_15/body.png` | 972×396 | 428.2 | 284.7 → 79.8 | yes |
| `assets/vehicles/garage/car_15/car_15.png` | 1016×482 | 528.6 | 366.0 → 119.6 | yes |
| `assets/vehicles/garage/car_15/wheel.png` | 265×266 | 127.5 | 78.5 → 29.1 | yes |
| `assets/vehicles/garage/car_15/wheel_front.png` | 265×266 | 26.3 | 13.8 → 11.6 | no |
| `assets/vehicles/garage/car_15/wheel_rear.png` | 265×266 | 26.3 | 13.8 → 11.6 | no |
| `assets/vehicles/garage/car_16/body.png` | 721×367 | 96.8 | 60.4 → 34.7 | yes |
| `assets/vehicles/garage/car_16/car_16.png` | 776×476 | 151.3 | 100.6 → 53.9 | yes |
| `assets/vehicles/garage/car_16/wheel.png` | 275×277 | 34.9 | 18.8 → 12.1 | no |
| `assets/vehicles/garage/car_16/wheel_front.png` | 275×277 | 34.9 | 18.8 → 12.1 | yes |
| `assets/vehicles/garage/car_16/wheel_rear.png` | 275×277 | 34.9 | 18.8 → 12.1 | yes |
| `assets/vehicles/garage/car_17/body.png` | 839×421 | 410.1 | 259.1 → 67.6 | yes |
| `assets/vehicles/garage/car_17/car_17.png` | 871×503 | 490.1 | 320.7 → 99.5 | yes |
| `assets/vehicles/garage/car_17/wheel.png` | 255×257 | 111.1 | 69.2 → 24.6 | yes |
| `assets/vehicles/garage/car_17/wheel_front.png` | 255×257 | 27.3 | 13.4 → 11.1 | no |
| `assets/vehicles/garage/car_17/wheel_rear.png` | 255×257 | 27.3 | 13.4 → 11.1 | no |
| `assets/vehicles/garage/car_18/body.png` | 560×250 | 138.9 | 97.7 → 19.5 | yes |
| `assets/vehicles/garage/car_18/car_18.png` | 560×273 | 155.1 | 118.7 → 30.4 | yes |
| `assets/vehicles/garage/car_18/wheel.png` | 123×126 | 10.9 | 4.5 → 4.3 | no |
| `assets/vehicles/garage/car_18/wheel_back.png` | 123×126 | 10.9 | 4.5 → 4.3 | no |
| `assets/vehicles/garage/car_18/wheel_front.png` | 123×126 | 49.3 | 20.1 → 6.1 | yes |
| `assets/vehicles/garage/car_18/wheel_rear.png` | 123×126 | 49.3 | 20.1 → 6.3 | yes |
| `assets/vehicles/garage/car_24/body.png` | 854×511 | 424.0 | 277.4 → 77.2 | yes |
| `assets/vehicles/garage/car_24/car_24.png` | 881×579 | 1341.0 | 315.8 → 95.0 | yes |
| `assets/vehicles/garage/car_24/wheel.png` | 217×216 | 99.7 | 57.4 → 22.6 | yes |
| `assets/vehicles/garage/car_24/wheel_front.png` | 217×216 | 21.1 | 11.1 → 9.1 | no |
| `assets/vehicles/garage/car_24/wheel_rear.png` | 217×216 | 21.1 | 11.1 → 9.1 | no |
| `assets/vehicles/garage/car_25/body.png` | 841×348 | 305.0 | 201.0 → 56.1 | yes |
| `assets/vehicles/garage/car_25/car_25.png` | 889×401 | 363.8 | 278.5 → 90.0 | yes |
| `assets/vehicles/garage/car_25/wheel.png` | 241×240 | 90.5 | 67.3 → 24.0 | yes |
| `assets/vehicles/garage/car_25/wheel_front.png` | 241×240 | 33.2 | 25.5 → 14.2 | no |
| `assets/vehicles/garage/car_25/wheel_rear.png` | 241×240 | 33.2 | 25.5 → 14.2 | no |
| `assets/vehicles/girl_buggy/body.png` | 599×209 | 21.2 | 21.3 → 15.0 | yes |
| `assets/vehicles/girl_buggy/dune_buggy_body.png` | 599×209 | 140.3 | 101.8 → 19.6 | yes |
| `assets/vehicles/girl_buggy/dune_buggy_preview.png` | 564×298 | 214.6 | 114.9 → 27.7 | yes |
| `assets/vehicles/girl_buggy/wheel_front.png` | 119×119 | 34.3 | 19.1 → 6.2 | yes |
| `assets/vehicles/girl_buggy/wheel_rear.png` | 118×119 | 34.1 | 19.0 → 6.1 | yes |
| `assets/vehicles/orc_racer/body.png` | 636×220 | 202.6 | 137.3 → 41.2 | yes |
| `assets/vehicles/orc_racer/preview.png` | 436×270 | 274.1 | 71.5 → 26.4 | yes |
| `assets/vehicles/orc_racer/wheel.png` | 187×187 | 54.5 | 35.0 → 12.5 | yes |
| `assets/vehicles/orc_racer/wheel_front.png` | 187×187 | 11.3 | 10.3 → 5.8 | no |
| `assets/vehicles/orc_racer/wheel_rear.png` | 187×187 | 11.5 | 12.2 → 5.7 | no |
| `assets/vehicles/suspension/suspension_shock_absorber.png` | 80×160 | 5.1 | 6.6 → 3.5 | yes |
| `assets/vehicles/trophy_truck/assembled.png` | 475×241 | 318.9 | 83.9 → 30.9 | yes |
| `assets/vehicles/trophy_truck/body.png` | 691×194 | 152.1 | 110.4 → 30.4 | yes |
| `assets/vehicles/trophy_truck/wheel.png` | 120×119 | 29.4 | 20.1 → 7.0 | yes |
| `assets/vehicles/wheels/rims/wheel_rim_hub_detailed.png` | 140×140 | 19.7 | 13.6 → 6.7 | no |
| `assets/vehicles/wheels/wheel_front.png` | 240×240 | 20.2 | 10.4 → 6.3 | no |
| `assets/vehicles/wheels/wheel_rear.png` | 240×240 | 20.1 | 10.3 → 6.3 | no |

### Characters (11): Lossy 0.9

| File | Dimensions | Source | Imported | Direct ref |
|---|---|---:|---:|---|
| `assets/vehicles/blue_flame_truck/driver_sprite.png` | 300×261 | 25.8 | 21.5 → 13.9 | no |
| `assets/vehicles/drivers/driver_sprite.png` | 300×261 | 25.8 | 21.5 → 13.9 | no |
| `assets/vehicles/drivers/indian_driver_cabin.png` | 420×420 | 157.1 | 183.1 → 62.2 | yes |
| `assets/vehicles/drivers/indian_driver_cabin_head.png` | 420×420 | 64.9 | 44.8 → 12.5 | yes |
| `assets/vehicles/drivers/indian_driver_cabin_torso.png` | 420×420 | 103.3 | 81.9 → 26.7 | yes |
| `assets/vehicles/drivers/indian_driver_full.png` | 417×512 | 187.0 | 146.8 → 44.3 | no |
| `assets/vehicles/drivers/indian_rider_motorcycle.png` | 242×439 | 174.7 | 185.3 → 44.1 | yes |
| `assets/vehicles/drivers/indian_rider_motorcycle_head.png` | 242×439 | 95.0 | 58.1 → 9.4 | yes |
| `assets/vehicles/drivers/indian_rider_motorcycle_torso.png` | 242×439 | 139.7 | 99.3 → 18.7 | yes |
| `assets/vehicles/girl_buggy/driver.png` | 422×303 | 32.0 | 34.9 → 20.5 | yes |
| `assets/vehicles/orc_racer/driver.png` | 313×246 | 23.3 | 23.0 → 13.1 | no |

### Garage assets (29): Lossy 0.85

| File | Dimensions | Source | Imported | Direct ref |
|---|---|---:|---:|---|
| `assets/garage/01_background/dark_brick_wall_background.png` | 1920×1080 | 14.9 | 2.0 → 16.2 (larger) | yes |
| `assets/garage/01_background/garage_floor_dark.png` | 1672×191 | 213.8 | 176.3 → 6.3 | no |
| `assets/garage/01_background/pillar_left_brick.png` | 140×941 | 115.5 | 91.8 → 8.3 | yes |
| `assets/garage/01_background/pillar_right_brick.png` | 142×941 | 115.4 | 91.2 → 8.2 | yes |
| `assets/garage/01_background/shelf_lower_metal.png` | 1390×30 | 9.0 | 10.0 → 1.1 | no |
| `assets/garage/01_background/shelf_upper_metal.png` | 1390×30 | 26.2 | 20.4 → 1.9 | no |
| `assets/garage/01_background/wall_details_brick_variation.png` | 240×120 | 29.7 | 21.9 → 2.4 | no |
| `assets/garage/01_background/workshop_background.png` | 1280×720 | 1374.3 | 971.4 → 120.8 | yes |
| `assets/garage/02_decorations/gear_large_side.png` | 200×200 | 3.3 | 1.7 → 4.5 (larger) | no |
| `assets/garage/02_decorations/gear_small_side.png` | 240×180 | 2.6 | 1.3 → 3.7 (larger) | no |
| `assets/garage/02_decorations/industrial_machinery_details.png` | 120×180 | 32.1 | 23.1 → 3.7 | no |
| `assets/garage/02_decorations/pipe_vertical_left.png` | 40×580 | 31.4 | 21.3 → 3.5 | yes |
| `assets/garage/02_decorations/pipe_vertical_right.png` | 40×580 | 24.1 | 16.9 → 2.1 | yes |
| `assets/garage/02_decorations/pipes_horizontal_brackets.png` | 180×60 | 19.2 | 13.3 → 2.5 | no |
| `assets/garage/02_decorations/pipes_vertical_metal.png` | 100×580 | 58.5 | 42.7 → 6.5 | no |
| `assets/garage/02_decorations/shelf_supports_brackets.png` | 40×65 | 2.7 | 2.0 → 0.4 | no |
| `assets/garage/02_decorations/tire_stack_left.png` | 260×160 | 29.8 | 17.2 → 8.0 | no |
| `assets/garage/02_decorations/tire_stack_right.png` | 260×160 | 29.8 | 17.2 → 7.8 | no |
| `assets/garage/02_decorations/tire_stacks_black.png` | 542×145 | 63.4 | 46.3 → 6.6 | no |
| `assets/garage/02_decorations/workshop_lift_platform.png` | 660×124 | 84.9 | 53.6 → 11.8 | yes |
| `assets/garage/03_vehicle/details/wheel_front.png` | 100×100 | 13.5 | 10.7 → 2.9 | no |
| `assets/garage/03_vehicle/details/wheel_rear.png` | 80×80 | 7.8 | 6.6 → 2.4 | no |
| `assets/garage/04_lighting_and_vfx/ambient_vignette_overlay.png` | 1920×1080 | 68.3 | 63.7 → 76.2 (larger) | yes |
| `assets/garage/04_lighting_and_vfx/car_glossy_highlight.png` | 600×220 | 18.3 | 12.1 → 10.5 | no |
| `assets/garage/04_lighting_and_vfx/car_shadow_soft_dark_oval.png` | 850×220 | 31.9 | 23.7 → 16.7 | yes |
| `assets/garage/04_lighting_and_vfx/floor_glow_yellow_soft.png` | 1000×320 | 89.0 | 76.3 → 27.4 | yes |
| `assets/garage/04_lighting_and_vfx/spotlight_beam_yellow.png` | 1920×1080 | 218.6 | 164.4 → 60.3 | yes |
| `assets/garage/04_lighting_and_vfx/ui_feedback_sparkle.png` | 128×128 | 2.4 | 1.6 → 3.0 (larger) | no |
| `assets/garage/04_lighting_and_vfx/vehicle_selection_marker.png` | 950×320 | 22.6 | 26.8 → 24.7 | no |

### Coins and gems (25): Lossless

| File | Dimensions | Source | Imported | Direct ref |
|---|---|---:|---:|---|
| `art/pickups/coin_star.png` | 80×80 | 5.1 | 5.2 → 5.2 | no |
| `assets/garage/05_ui/icons/icon_gold_coin.png` | 50×50 | 4.9 | 4.6 → 4.6 | yes |
| `assets/survival/collectibles/coins/coin_pop_01.png` | 256×256 | 5.4 | 3.6 → 3.6 | no |
| `assets/survival/collectibles/coins/coin_pop_02.png` | 256×256 | 13.8 | 10.7 → 10.7 | no |
| `assets/survival/collectibles/coins/coin_pop_03.png` | 256×256 | 18.4 | 16.2 → 16.2 | no |
| `assets/survival/collectibles/coins/coin_pop_04.png` | 256×256 | 16.4 | 13.9 → 13.9 | no |
| `assets/survival/collectibles/coins/coin_pop_05.png` | 256×256 | 14.8 | 11.5 → 11.5 | no |
| `assets/survival/collectibles/coins/coin_pop_06.png` | 256×256 | 15.4 | 8.7 → 8.7 | no |
| `assets/survival/collectibles/coins/coin_rotate_01.png` | 256×256 | 26.4 | 20.7 → 20.7 | yes |
| `assets/survival/collectibles/coins/coin_rotate_02.png` | 256×256 | 28.4 | 22.5 → 22.5 | yes |
| `assets/survival/collectibles/coins/coin_rotate_03.png` | 256×256 | 19.1 | 15.5 → 15.5 | yes |
| `assets/survival/collectibles/coins/coin_rotate_04.png` | 256×256 | 4.6 | 3.2 → 3.2 | yes |
| `assets/survival/collectibles/coins/coin_rotate_05.png` | 256×256 | 19.3 | 15.8 → 15.8 | yes |
| `assets/survival/collectibles/coins/coin_rotate_06.png` | 256×256 | 28.4 | 22.5 → 22.5 | yes |
| `assets/survival/collectibles/gems/gem_blue_glow.png` | 128×128 | 6.0 | 5.4 → 5.4 | no |
| `assets/survival/collectibles/gems/gem_blue_idle.png` | 128×128 | 1.5 | 0.7 → 0.7 | no |
| `assets/survival/collectibles/gems/gem_collect_burst.png` | 192×192 | 49.3 | 44.0 → 44.0 | no |
| `assets/survival/collectibles/gems/gem_pickup_effect.png` | 192×192 | 23.3 | 17.0 → 17.0 | no |
| `assets/survival/collectibles/gems/gem_purple_burst.png` | 960×192 | 51.5 | 49.5 → 49.5 | yes |
| `assets/survival/collectibles/gems/gem_purple_crystal.png` | 128×128 | 12.6 | 12.0 → 12.0 | yes |
| `assets/survival/collectibles/gems/gem_purple_glow.png` | 128×128 | 6.1 | 4.5 → 4.5 | yes |
| `assets/survival/collectibles/gems/gem_purple_shard.png` | 32×60 | 1.1 | 0.6 → 0.6 | yes |
| `assets/survival/collectibles/gems/gem_purple_sparkle.png` | 64×64 | 3.0 | 2.5 → 2.5 | yes |
| `assets/survival/collectibles/gems/gem_spin_animation.png` | 210×150 | 38.7 | 43.6 → 43.6 | no |
| `assets/ui/hud/coin_hud/coin_icon.png` | 47×47 | 1.4 | 1.0 → 1.0 | yes |

### UI: text and icons (138): Lossless

| File | Dimensions | Source | Imported | Direct ref |
|---|---|---:|---:|---|
| `art/ui/coin_pill.png` | 220×70 | 1.7 | 1.1 → 1.1 | no |
| `assets/garage/05_ui/icons/icon_crown.png` | 79×58 | 8.5 | 7.0 → 7.0 | yes |
| `assets/garage/05_ui/icons/icon_home.png` | 77×66 | 8.9 | 7.4 → 7.4 | yes |
| `assets/garage/05_ui/icons/icon_share.png` | 58×58 | 5.9 | 4.9 → 4.9 | yes |
| `assets/garage/05_ui/icons/icon_trophy.png` | 62×62 | 6.8 | 5.9 → 5.9 | yes |
| `assets/garage/05_ui/wooden_panels/banner_center_coin_wood.png` | 447×95 | 51.4 | 38.4 → 38.4 | no |
| `assets/garage/05_ui/wooden_panels/banner_center_coin_wood_empty.png` | 447×95 | 37.1 | 27.8 → 27.8 | no |
| `assets/garage/05_ui/wooden_panels/panel_borders_inner_backing.png` | 130×95 | 0.5 | 0.2 → 0.2 | no |
| `assets/garage/05_ui/wooden_panels/panel_left_orange_wood.png` | 312×130 | 23.0 | 19.4 → 19.4 | no |
| `assets/garage/05_ui/wooden_panels/panel_right_orange_wood.png` | 291×131 | 20.4 | 18.2 → 18.2 | no |
| `assets/modes/indian_roadways/common/ui/india_map_states.png` | 720×800 | 376.6 | 245.8 → 245.8 | yes |
| `assets/modes/indian_roadways/common/ui/state_select_goa.png` | 400×440 | 110.5 | 69.9 → 69.9 | yes |
| `assets/modes/indian_roadways/common/ui/state_select_gujarat.png` | 400×440 | 110.9 | 70.3 → 70.3 | yes |
| `assets/modes/indian_roadways/common/ui/state_select_kerala.png` | 400×440 | 110.8 | 70.0 → 70.0 | yes |
| `assets/modes/indian_roadways/common/ui/state_select_rajasthan.png` | 400×440 | 111.1 | 71.5 → 71.5 | yes |
| `assets/modes/indian_roadways/common/ui/state_select_tamil_nadu.png` | 400×440 | 110.9 | 70.6 → 70.6 | yes |
| `assets/modes/indian_roadways/common/ui/state_select_telangana.png` | 400×440 | 115.2 | 72.8 → 72.8 | yes |
| `assets/modes/indian_roadways/maps/optional/map_06/locations/v3/maps/hyderabad_city_map.png` | 680×760 | 98.5 | 64.2 → 64.2 | yes |
| `assets/ui/buttons/button_home.png` | 192×192 | 5.8 | 2.9 → 2.9 | yes |
| `assets/ui/buttons/button_map.png` | 64×64 | 3.7 | 3.4 → 3.4 | yes |
| `assets/ui/buttons/button_map_pressed.png` | 64×64 | 3.3 | 3.0 → 3.0 | yes |
| `assets/ui/buttons/button_pause.png` | 64×64 | 5.5 | 5.6 → 5.6 | no |
| `assets/ui/buttons/button_pause_pressed.png` | 64×64 | 5.2 | 5.1 → 5.1 | no |
| `assets/ui/buttons/button_play_normal.png` | 192×64 | 0.6 | 0.5 → 0.5 | no |
| `assets/ui/buttons/button_play_pressed.png` | 192×64 | 0.3 | 0.3 → 0.3 | no |
| `assets/ui/buttons/button_resume_normal.png` | 192×64 | 0.6 | 0.5 → 0.5 | yes |
| `assets/ui/buttons/button_resume_pressed.png` | 192×64 | 0.3 | 0.3 → 0.3 | yes |
| `assets/ui/buttons/button_retry_normal.png` | 192×64 | 0.6 | 0.5 → 0.5 | yes |
| `assets/ui/buttons/button_retry_pressed.png` | 192×64 | 0.3 | 0.3 → 0.3 | yes |
| `assets/ui/controls/accelerator_pedal_normal.png` | 512×512 | 25.0 | 18.2 → 18.2 | yes |
| `assets/ui/controls/accelerator_pedal_pressed.png` | 512×512 | 23.9 | 19.1 → 19.1 | yes |
| `assets/ui/controls/brake_pedal_normal.png` | 512×512 | 25.0 | 18.2 → 18.2 | yes |
| `assets/ui/controls/brake_pedal_pressed.png` | 512×512 | 23.9 | 19.1 → 19.1 | yes |
| `assets/ui/controls/control_button_base.png` | 128×128 | 1.5 | 0.8 → 0.8 | yes |
| `assets/ui/controls/control_button_highlight.png` | 128×128 | 1.4 | 0.7 → 0.7 | yes |
| `assets/ui/controls/nitro_btn_disabled.png` | 80×80 | 6.1 | 5.2 → 5.2 | no |
| `assets/ui/controls/nitro_btn_normal.png` | 80×80 | 7.3 | 7.8 → 7.8 | no |
| `assets/ui/controls/nitro_btn_pressed.png` | 80×80 | 6.9 | 8.0 → 8.0 | no |
| `assets/ui/controls/pause_button_normal.png` | 64×64 | 5.5 | 5.6 → 5.6 | yes |
| `assets/ui/endless_hud/endless_hud_brake.png` | 253×368 | 129.8 | 105.0 → 105.0 | yes |
| `assets/ui/endless_hud/endless_hud_brake_pressed.png` | 253×368 | 118.3 | 95.9 → 95.9 | yes |
| `assets/ui/endless_hud/endless_hud_coin_panel.png` | 397×177 | 92.7 | 75.8 → 75.8 | no |
| `assets/ui/endless_hud/endless_hud_gas.png` | 248×378 | 130.3 | 105.1 → 105.1 | yes |
| `assets/ui/endless_hud/endless_hud_gas_pressed.png` | 248×378 | 118.0 | 96.0 → 96.0 | yes |
| `assets/ui/endless_hud/endless_hud_nitro.png` | 325×323 | 171.5 | 134.4 → 134.4 | yes |
| `assets/ui/endless_hud/endless_hud_nitro_pressed.png` | 325×323 | 156.8 | 122.7 → 122.7 | yes |
| `assets/ui/endless_hud/endless_hud_pause.png` | 252×254 | 93.5 | 73.9 → 73.9 | no |
| `assets/ui/endless_hud/endless_hud_pause_pressed.png` | 252×254 | 85.5 | 67.8 → 67.8 | no |
| `assets/ui/endless_hud/endless_hud_speedo_hub.png` | 51×51 | 5.1 | 3.9 → 3.9 | no |
| `assets/ui/endless_hud/endless_hud_speedometer.png` | 388×385 | 221.8 | 170.9 → 170.9 | no |
| `assets/ui/endless_hud/endless_hud_stats_panel.png` | 745×321 | 275.1 | 215.8 → 215.8 | no |
| `assets/ui/gameover_wood/gameover_button_plank.png` | 828×157 | 87.7 | 71.7 → 71.7 | no |
| `assets/ui/gameover_wood/gameover_button_plank_hover.png` | 828×157 | 76.8 | 63.7 → 63.7 | no |
| `assets/ui/gameover_wood/gameover_button_plank_pressed.png` | 828×157 | 76.7 | 64.2 → 64.2 | no |
| `assets/ui/gameover_wood/gameover_panel.png` | 1000×894 | 606.1 | 528.6 → 528.6 | no |
| `assets/ui/home_screen/navigation/button_quit_sky_cyan.png` | 180×180 | 23.2 | 16.2 → 16.2 | yes |
| `assets/ui/home_screen/navigation/button_settings_sky_cyan.png` | 2000×2000 | 3205.8 | 2290.2 → 2290.2 | yes |
| `assets/ui/home_screen/navigation/chain_link.png` | 16×32 | 0.9 | 0.9 → 0.9 | no |
| `assets/ui/home_screen/navigation/signboard_endless_map.png` | 704×268 | 129.2 | 107.1 → 107.1 | yes |
| `assets/ui/home_screen/navigation/signboard_indian_roads.png` | 704×268 | 123.9 | 102.2 → 102.2 | yes |
| `assets/ui/home_screen/navigation/signboard_my_cars_garage.png` | 704×268 | 128.9 | 108.0 → 108.0 | yes |
| `assets/ui/home_screen/navigation/signboard_survival_map.png` | 704×268 | 129.2 | 105.9 → 105.9 | yes |
| `assets/ui/hud/coin_hud/coin_counter_display_panel.png` | 220×52 | 0.4 | 0.2 → 0.2 | yes |
| `assets/ui/hud/fuel_hud/fuel_bar_background.png` | 260×38 | 0.4 | 0.2 → 0.2 | yes |
| `assets/ui/hud/fuel_hud/fuel_bar_fill.png` | 252×30 | 0.3 | 0.2 → 0.2 | yes |
| `assets/ui/hud/fuel_hud/fuel_icon.png` | 128×144 | 1.9 | 1.0 → 1.0 | yes |
| `assets/ui/hud/hearts/hud_heart_empty.png` | 125×125 | 8.1 | 6.3 → 6.3 | yes |
| `assets/ui/hud/hearts/hud_heart_full.png` | 125×125 | 4.7 | 5.3 → 5.3 | yes |
| `assets/ui/hud/rpm_gauge/rpm_gauge_dial_background.png` | 483×483 | 52.4 | 23.5 → 23.5 | yes |
| `assets/ui/hud/rpm_gauge/rpm_gauge_frame.png` | 483×483 | 52.4 | 23.5 → 23.5 | yes |
| `assets/ui/hud/rpm_gauge/rpm_gauge_needle.png` | 24×200 | 0.4 | 0.3 → 0.3 | yes |
| `assets/ui/indian_roads_hud/ir_hud_brake.png` | 371×391 | 193.0 | 167.7 → 167.7 | yes |
| `assets/ui/indian_roads_hud/ir_hud_brake_pressed.png` | 371×391 | 158.0 | 141.1 → 141.1 | yes |
| `assets/ui/indian_roads_hud/ir_hud_gas.png` | 374×388 | 192.4 | 166.3 → 166.3 | yes |
| `assets/ui/indian_roads_hud/ir_hud_gas_pressed.png` | 374×388 | 157.9 | 140.7 → 140.7 | yes |
| `assets/ui/indian_roads_hud/ir_hud_nitro.png` | 374×391 | 190.9 | 159.4 → 159.4 | yes |
| `assets/ui/indian_roads_hud/ir_hud_nitro_pressed.png` | 374×391 | 157.2 | 132.9 → 132.9 | yes |
| `assets/ui/indian_roads_hud/ir_hud_pause.png` | 315×331 | 119.6 | 101.9 → 101.9 | yes |
| `assets/ui/indian_roads_hud/ir_hud_pause_pressed.png` | 315×331 | 101.5 | 85.2 → 85.2 | yes |
| `assets/ui/loading/percent_numbers.png` | 992×780 | 498.2 | 442.1 → 442.1 | yes |
| `assets/ui/loading/wildroute_banner.png` | 682×325 | 383.5 | 303.0 → 303.0 | yes |
| `assets/ui/loading/wooden_bar.png` | 724×264 | 165.3 | 120.7 → 120.7 | yes |
| `assets/ui/panels/game_over_panel_background.png` | 480×420 | 3.8 | 1.0 → 1.0 | yes |
| `assets/ui/panels/pause_panel_background.png` | 480×360 | 3.2 | 0.9 → 0.9 | yes |
| `assets/ui/pause_wood/pause_button_plank.png` | 385×89 | 33.4 | 28.3 → 28.3 | no |
| `assets/ui/pause_wood/pause_button_plank_hover.png` | 385×89 | 29.0 | 25.3 → 25.3 | no |
| `assets/ui/pause_wood/pause_button_plank_pressed.png` | 385×89 | 29.5 | 25.2 → 25.2 | no |
| `assets/ui/pause_wood/pause_panel.png` | 537×527 | 236.8 | 211.5 → 211.5 | no |
| `assets/ui/speedometer/speedometer_needle_centered.png` | 512×512 | 18.4 | 15.0 → 15.0 | yes |
| `assets/ui/speedometer/speedometer_racing_background.png` | 512×512 | 274.6 | 208.3 → 208.3 | yes |
| `assets/ui/survival/gem_counter_panel_blank.png` | 839×334 | 239.2 | 291.2 → 291.2 | yes |
| `assets/ui/survival/shield_ready_badge_751_no_nails.png` | 543×570 | 357.0 | 295.0 → 295.0 | yes |
| `assets/ui/survival_difficulty/back_button.png` | 140×60 | 1.0 | 0.5 → 0.5 | no |
| `assets/ui/survival_difficulty/back_button_pressed.png` | 140×60 | 1.0 | 0.5 → 0.5 | no |
| `assets/ui/survival_difficulty/back_wooden_button.png` | 661×293 | 239.4 | 208.4 → 208.4 | yes |
| `assets/ui/survival_difficulty/signboard_easy.png` | 660×445 | 312.1 | 261.0 → 261.0 | yes |
| `assets/ui/survival_difficulty/signboard_easy_highlight.png` | 660×445 | 54.3 | 35.0 → 35.0 | yes |
| `assets/ui/survival_difficulty/signboard_hard.png` | 665×445 | 308.9 | 256.1 → 256.1 | yes |
| `assets/ui/survival_difficulty/signboard_hard_highlight.png` | 665×445 | 55.6 | 35.3 → 35.3 | yes |
| `assets/ui/survival_difficulty/signboard_medium.png` | 676×445 | 310.2 | 262.1 → 262.1 | yes |
| `assets/ui/survival_difficulty/signboard_medium_highlight.png` | 676×445 | 55.5 | 35.9 → 35.9 | yes |
| `assets/ui/survival_difficulty/start_survival_button.png` | 280×70 | 1.5 | 0.7 → 0.7 | no |
| `assets/ui/survival_difficulty/start_survival_button_pressed.png` | 280×70 | 1.5 | 0.7 → 0.7 | no |
| `assets/ui/survival_difficulty/start_survival_wooden_button.png` | 1132×319 | 419.0 | 373.6 → 373.6 | yes |
| `assets/ui/survival_difficulty/survival_menu_glow_back.png` | 438×214 | 8.3 | 5.2 → 5.2 | yes |
| `assets/ui/survival_difficulty/survival_menu_glow_easy.png` | 636×316 | 9.7 | 5.5 → 5.5 | yes |
| `assets/ui/survival_difficulty/survival_menu_glow_hard.png` | 650×316 | 9.6 | 5.6 → 5.6 | yes |
| `assets/ui/survival_difficulty/survival_menu_glow_medium.png` | 630×316 | 9.7 | 5.6 → 5.6 | yes |
| `assets/ui/survival_difficulty/survival_menu_glow_start.png` | 794×222 | 9.1 | 5.2 → 5.2 | yes |
| `assets/ui/survival_difficulty/survival_menu_press_back.png` | 438×214 | 12.4 | 8.5 → 8.5 | yes |
| `assets/ui/survival_difficulty/survival_menu_press_start.png` | 794×222 | 13.4 | 8.5 → 8.5 | yes |
| `assets/ui/survival_difficulty/survival_menu_wooden_board.png` | 1600×820 | 1661.3 | 1396.0 → 1396.0 | yes |
| `assets/ui/survival_difficulty/survival_mode_title.png` | 640×160 | 4.4 | 1.7 → 1.7 | no |
| `assets/ui/survival_difficulty/survival_mode_wooden_header.png` | 1049×299 | 368.2 | 322.5 → 322.5 | yes |
| `assets/ui/survival_hud/hud_gem_counter_bg.png` | 256×96 | 0.4 | 0.2 → 0.2 | no |
| `assets/ui/survival_hud/hud_gem_icon.png` | 64×64 | 7.0 | 6.5 → 6.5 | no |
| `assets/ui/survival_hud/shield_button_active.png` | 128×128 | 0.7 | 0.4 → 0.4 | no |
| `assets/ui/survival_hud/shield_button_locked.png` | 128×128 | 0.7 | 0.4 → 0.4 | no |
| `assets/ui/survival_hud/shield_button_pressed.png` | 128×128 | 0.7 | 0.3 → 0.3 | no |
| `assets/ui/survival_hud/shield_button_ready.png` | 128×128 | 0.7 | 0.4 → 0.4 | no |
| `assets/ui/survival_hud/shield_timer_icon.png` | 64×64 | 10.7 | 9.7 → 9.7 | no |
| `assets/ui/survival_hud/shield_timer_ring.png` | 256×256 | 46.4 | 36.8 → 36.8 | yes |
| `assets/ui/survival_hud/survival_hud_brake.png` | 149×152 | 35.5 | 32.5 → 32.5 | no |
| `assets/ui/survival_hud/survival_hud_brake_pressed.png` | 149×152 | 32.5 | 30.1 → 30.1 | no |
| `assets/ui/survival_hud/survival_hud_coin_panel.png` | 232×111 | 35.6 | 33.0 → 33.0 | no |
| `assets/ui/survival_hud/survival_hud_fuel_nitro_panel.png` | 745×245 | 194.9 | 156.7 → 156.7 | no |
| `assets/ui/survival_hud/survival_hud_fuel_only_panel.png` | 745×146 | 106.7 | 91.3 → 91.3 | no |
| `assets/ui/survival_hud/survival_hud_fuel_panel.png` | 475×143 | 71.2 | 63.3 → 63.3 | no |
| `assets/ui/survival_hud/survival_hud_gas.png` | 148×166 | 35.1 | 31.9 → 31.9 | no |
| `assets/ui/survival_hud/survival_hud_gas_pressed.png` | 148×166 | 32.0 | 29.5 → 29.5 | no |
| `assets/ui/survival_hud/survival_hud_heart_empty.png` | 56×54 | 5.0 | 3.8 → 3.8 | yes |
| `assets/ui/survival_hud/survival_hud_heart_full.png` | 56×54 | 5.9 | 4.7 → 4.7 | yes |
| `assets/ui/survival_hud/survival_hud_pause.png` | 165×149 | 29.6 | 27.1 → 27.1 | no |
| `assets/ui/survival_hud/survival_hud_pause_pressed.png` | 165×149 | 27.5 | 25.3 → 25.3 | no |
| `assets/ui/survival_hud/survival_hud_speedo_hub.png` | 29×29 | 2.3 | 1.6 → 1.6 | no |
| `assets/ui/survival_hud/survival_hud_speedometer.png` | 247×215 | 64.9 | 56.2 → 56.2 | no |
| `assets/ui/survival_hud/survival_popup_extra_chance.png` | 1691×645 | 1218.0 | 1033.6 → 1033.6 | yes |
| `assets/ui/survival_hud/survival_popup_game_over.png` | 1363×755 | 1158.1 | 966.4 → 966.4 | yes |

### UI: large panels (4): Lossy 0.9

| File | Dimensions | Source | Imported | Direct ref |
|---|---|---:|---:|---|
| `assets/ui/home_screen/navigation/timber_frame_left.png` | 920×1080 | 529.2 | 441.9 → 19.3 | yes |
| `assets/ui/home_screen/navigation/timber_frame_right.png` | 920×1080 | 528.1 | 441.6 → 19.1 | yes |
| `assets/ui/survival_hud/survival_hud_stats_panel.png` | 458×146 | 56.9 | 54.5 → 24.2 | no |
| `assets/ui/survival_hud/survival_popup_wood_board.png` | 1000×488 | 255.2 | 226.6 → 46.0 | yes |

### Loading animation sheets (6): Lossy 0.8 (dimensions unchanged)

| File | Dimensions | Source | Imported | Direct ref |
|---|---|---:|---:|---|
| `assets/ui/loading/car_destruction_atlas_0.png` | 2048×2048 | 2163.6 | 8388.7 → 283.5 | yes |
| `assets/ui/loading/car_destruction_atlas_1.png` | 2048×2048 | 3324.8 | 8388.7 → 404.4 | yes |
| `assets/ui/loading/car_destruction_atlas_2.png` | 2048×2048 | 3631.5 | 8388.7 → 441.5 | yes |
| `assets/ui/loading/car_destruction_atlas_3.png` | 2048×2048 | 3903.8 | 8388.7 → 517.5 | yes |
| `assets/ui/loading/car_destruction_atlas_4.png` | 2048×2048 | 4391.3 | 8388.7 → 604.5 | yes |
| `assets/ui/loading/car_destruction_atlas_5.png` | 2048×1300 | 2909.2 | 5324.9 → 439.2 | yes |

### Pixel-art (43): Lossless

| File | Dimensions | Source | Imported | Direct ref |
|---|---|---:|---:|---|
| `assets/effects/nitro/nitro_flame_01.png` | 105×105 | 0.5 | 0.3 → 0.3 | yes |
| `assets/effects/nitro/nitro_flame_02.png` | 105×105 | 0.6 | 0.3 → 0.3 | yes |
| `assets/effects/nitro/nitro_flame_03.png` | 105×105 | 0.6 | 0.3 → 0.3 | yes |
| `assets/effects/survival/gem_shield/crystal_cluster_purple.png` | 160×128 | 3.2 | 3.1 → 3.1 | yes |
| `assets/environment/parallax/layer_02_distant_mountains.png` | 272×160 | 1.1 | 0.5 → 0.5 | yes |
| `assets/environment/parallax/layer_03_distant_hills.png` | 544×160 | 4.7 | 0.9 → 0.9 | yes |
| `assets/environment/parallax/layer_04_forest_silhouettes.png` | 160×224 | 4.2 | 2.1 → 2.1 | yes |
| `assets/environment/parallax/layer_05_midground_forest.png` | 544×160 | 4.5 | 0.6 → 0.6 | yes |
| `assets/environment/parallax/layer_06_foreground_scenery.png` | 544×160 | 6.7 | 2.9 → 2.9 | yes |
| `assets/environment/survival/destroyed_city/background/cloud_layers/dark_cloud_layer_01.png` | 1920×1080 | 34.0 | 10.6 → 10.6 | no |
| `assets/environment/survival/destroyed_city/background/cloud_layers/dark_cloud_layer_02.png` | 1920×1080 | 31.5 | 11.6 → 11.6 | no |
| `assets/environment/survival/destroyed_city/background/distant_city_silhouettes/city_skyline_parallax_layer.png` | 480×320 | 86.4 | 88.5 → 88.5 | no |
| `assets/environment/survival/destroyed_city/background/distant_city_silhouettes/damaged_buildings_parallax.png` | 480×320 | 2.1 | 0.6 → 0.6 | no |
| `assets/environment/survival/destroyed_city/background/distant_city_silhouettes/distant_city_silhouettes_wide.png` | 1920×1080 | 16.7 | 3.2 → 3.2 | no |
| `assets/environment/survival/destroyed_city/background/distant_city_silhouettes/distant_damaged_building_silhouettes.png` | 1920×1080 | 12.6 | 1.1 → 1.1 | no |
| `assets/environment/survival/destroyed_city/background/distant_city_silhouettes/distant_ruined_city_skyline.png` | 1120×800 | 12.1 | 1.1 → 1.1 | no |
| `assets/environment/survival/destroyed_city/background/distant_towers/distant_electrical_transmission_towers.png` | 1920×1080 | 63.1 | 24.4 → 24.4 | no |
| `assets/environment/survival/destroyed_city/background/distant_towers/transmission_tower_single.png` | 460×336 | 15.0 | 6.7 → 6.7 | no |
| `assets/environment/survival/destroyed_city/background/sunset_sky/orange_sunset_sky.png` | 1920×1080 | 18.2 | 4.5 → 4.5 | no |
| `assets/environment/survival/destroyed_city/buildings/apartments/destroyed_apartment_block_01.png` | 750×730 | 23.0 | 8.0 → 8.0 | no |
| `assets/environment/survival/destroyed_city/buildings/apartments/destroyed_apartment_buildings.png` | 1920×1080 | 111.2 | 47.1 → 47.1 | no |
| `assets/environment/survival/destroyed_city/buildings/broken_facades/broken_facade_structures.png` | 1920×1080 | 148.9 | 60.9 → 60.9 | no |
| `assets/environment/survival/destroyed_city/buildings/broken_facades/broken_wall_facade_sections.png` | 1920×1080 | 170.7 | 80.1 → 80.1 | no |
| `assets/environment/survival/destroyed_city/buildings/collapsed_structures/collapsed_building_sections.png` | 1920×1080 | 130.5 | 53.6 → 53.6 | no |
| `assets/environment/survival/destroyed_city/buildings/offices/damaged_commercial_office_buildings.png` | 1120×800 | 11.6 | 0.8 → 0.8 | no |
| `assets/environment/survival/destroyed_city/props/barriers_and_fences/damaged_fence_chainlink.png` | 1920×1080 | 36.6 | 13.6 → 13.6 | no |
| `assets/environment/survival/destroyed_city/props/barriers_and_fences/damaged_fence_metal.png` | 1920×1080 | 34.7 | 11.8 → 11.8 | no |
| `assets/environment/survival/destroyed_city/props/dead_trees/dead_tree_tall_03.png` | 64×64 | 1.2 | 0.6 → 0.6 | no |
| `assets/environment/survival/destroyed_city/props/electric_poles/broken_electric_pole.png` | 460×336 | 15.0 | 6.7 → 6.7 | no |
| `assets/environment/survival/destroyed_city/props/electric_poles/damaged_transmission_structure.png` | 1920×1080 | 63.1 | 24.4 → 24.4 | no |
| `assets/environment/survival/destroyed_city/terrain/cracks/ground_crack_detail_01.png` | 650×180 | 7.5 | 3.2 → 3.2 | no |
| `assets/environment/survival/destroyed_city/terrain/cracks/ground_crack_detail_02.png` | 600×180 | 6.5 | 2.6 → 2.6 | no |
| `assets/environment/survival/destroyed_city/terrain/dusty_ground/apocalyptic_road_ribbon.png` | 256×64 | 2.7 | 2.4 → 2.4 | no |
| `assets/environment/survival/destroyed_city/terrain/dusty_ground/dusty_ground_with_objects.png` | 1920×1080 | 67.0 | 33.6 → 33.6 | no |
| `assets/environment/survival/destroyed_city/terrain/dusty_ground/main_dusty_terrain_strip.png` | 1920×1080 | 31.3 | 11.8 → 11.8 | no |
| `assets/environment/survival/destroyed_city/terrain/dusty_ground/uneven_dusty_ground_variation.png` | 1920×1080 | 12.3 | 1.3 → 1.3 | no |
| `assets/environment/survival/destroyed_city/terrain/rubble/concrete_debris_chunk_01.png` | 600×380 | 19.1 | 7.9 → 7.9 | no |
| `assets/environment/survival/destroyed_city/terrain/rubble/concrete_debris_chunk_02.png` | 550×400 | 22.7 | 9.4 → 9.4 | no |
| `assets/environment/survival/destroyed_city/terrain/rubble/rubble_piles_variation_01.png` | 1920×1080 | 227.2 | 115.3 → 115.3 | no |
| `assets/environment/survival/destroyed_city/terrain/rubble/rubble_piles_variation_02.png` | 1920×1080 | 140.8 | 66.7 → 66.7 | no |
| `assets/environment/survival/wasteland/terrain/vegetation/dead_trunk_128.png` | 128×128 | 9.2 | 4.8 → 4.8 | no |
| `assets/environments/hell/foreground/skeletons/skeleton_remains_prop.png` | 128×96 | 1.2 | 1.3 → 1.3 | yes |
| `assets/environments/hell/vfx/lava/lava_strip8.png` | 128×32 | 0.3 | 0.2 → 0.2 | yes |

### Skipped (249): unchanged

| File | Dimensions | Source | Imported | Direct ref |
|---|---|---:|---:|---|
| `assets/effects/heaven_feathers/feather_01_white.png` | 64×64 | 3.0 | 2.6 → 2.6 | yes |
| `assets/effects/heaven_feathers/feather_02_white_curved.png` | 64×64 | 2.9 | 2.5 → 2.5 | yes |
| `assets/effects/heaven_feathers/feather_03_gold_tipped.png` | 64×64 | 3.2 | 3.0 → 3.0 | yes |
| `assets/effects/heaven_feathers/feather_04_pale_gold.png` | 64×64 | 2.8 | 2.6 → 2.6 | yes |
| `assets/effects/hell_embers/ash_01_charcoal.png` | 48×48 | 1.5 | 1.4 → 1.4 | yes |
| `assets/effects/hell_embers/ash_02_slate.png` | 48×48 | 1.4 | 1.3 → 1.3 | yes |
| `assets/effects/hell_embers/ember_01_magma.png` | 48×48 | 2.1 | 1.8 → 1.8 | yes |
| `assets/effects/hell_embers/ember_02_spark.png` | 48×48 | 2.1 | 1.8 → 1.8 | yes |
| `assets/effects/landing_dust/frames/candidate_01_mushroom_cloud/frame_01.png` | 512×512 | 2.5 | 0.9 → 0.9 | yes |
| `assets/effects/landing_dust/frames/candidate_01_mushroom_cloud/frame_02.png` | 512×512 | 4.2 | 1.5 → 1.5 | yes |
| `assets/effects/landing_dust/frames/candidate_01_mushroom_cloud/frame_03.png` | 512×512 | 6.2 | 2.3 → 2.3 | yes |
| `assets/effects/landing_dust/frames/candidate_01_mushroom_cloud/frame_04.png` | 512×512 | 9.7 | 3.6 → 3.6 | yes |
| `assets/effects/landing_dust/frames/candidate_01_mushroom_cloud/frame_05.png` | 512×512 | 12.6 | 4.9 → 4.9 | yes |
| `assets/effects/landing_dust/frames/candidate_01_mushroom_cloud/frame_06.png` | 512×512 | 12.4 | 4.9 → 4.9 | yes |
| `assets/effects/landing_dust/frames/candidate_01_mushroom_cloud/frame_07.png` | 512×512 | 12.7 | 5.2 → 5.2 | yes |
| `assets/effects/landing_dust/frames/candidate_01_mushroom_cloud/frame_08.png` | 512×512 | 8.7 | 3.7 → 3.7 | yes |
| `assets/effects/landing_dust/frames/candidate_01_mushroom_cloud/frame_09.png` | 512×512 | 5.9 | 2.6 → 2.6 | yes |
| `assets/effects/landing_dust/frames/candidate_01_mushroom_cloud/frame_10.png` | 512×512 | 3.9 | 1.8 → 1.8 | yes |
| `assets/effects/landing_dust/frames/candidate_01_mushroom_cloud/frame_11.png` | 512×512 | 2.2 | 1.0 → 1.0 | yes |
| `assets/effects/landing_dust/frames/candidate_01_mushroom_cloud/frame_12.png` | 512×512 | 1.5 | 0.5 → 0.5 | yes |
| `assets/effects/landing_dust/frames/candidate_02_ground_ring/frame_01.png` | 512×512 | 3.5 | 1.1 → 1.1 | yes |
| `assets/effects/landing_dust/frames/candidate_02_ground_ring/frame_02.png` | 512×512 | 4.1 | 1.4 → 1.4 | yes |
| `assets/effects/landing_dust/frames/candidate_02_ground_ring/frame_03.png` | 512×512 | 4.8 | 1.8 → 1.8 | yes |
| `assets/effects/landing_dust/frames/candidate_02_ground_ring/frame_04.png` | 512×512 | 5.1 | 1.8 → 1.8 | yes |
| `assets/effects/landing_dust/frames/candidate_02_ground_ring/frame_05.png` | 512×512 | 5.1 | 2.0 → 2.0 | yes |
| `assets/effects/landing_dust/frames/candidate_02_ground_ring/frame_06.png` | 512×512 | 5.3 | 2.2 → 2.2 | yes |
| `assets/effects/landing_dust/frames/candidate_02_ground_ring/frame_07.png` | 512×512 | 4.4 | 2.1 → 2.1 | yes |
| `assets/effects/landing_dust/frames/candidate_02_ground_ring/frame_08.png` | 512×512 | 1.1 | 0.1 → 0.1 | yes |
| `assets/effects/landing_dust/frames/candidate_03_impact_poof/frame_01.png` | 512×512 | 3.2 | 1.1 → 1.1 | yes |
| `assets/effects/landing_dust/frames/candidate_03_impact_poof/frame_02.png` | 512×512 | 4.5 | 1.8 → 1.8 | yes |
| `assets/effects/landing_dust/frames/candidate_03_impact_poof/frame_03.png` | 512×512 | 5.7 | 2.3 → 2.3 | yes |
| `assets/effects/landing_dust/frames/candidate_03_impact_poof/frame_04.png` | 512×512 | 6.6 | 2.8 → 2.8 | yes |
| `assets/effects/landing_dust/frames/candidate_03_impact_poof/frame_05.png` | 512×512 | 7.3 | 3.2 → 3.2 | yes |
| `assets/effects/landing_dust/frames/candidate_03_impact_poof/frame_06.png` | 512×512 | 6.7 | 3.0 → 3.0 | yes |
| `assets/effects/landing_dust/frames/candidate_03_impact_poof/frame_07.png` | 512×512 | 6.7 | 3.0 → 3.0 | yes |
| `assets/effects/landing_dust/frames/candidate_03_impact_poof/frame_08.png` | 512×512 | 1.1 | 0.1 → 0.1 | yes |
| `assets/effects/landing_dust/particles/dust_puff_particle.png` | 256×256 | 2.7 | 1.3 → 1.3 | no |
| `assets/effects/landing_dust/particles/floating_dust_speck_01.png` | 128×128 | 0.5 | 0.3 → 0.3 | yes |
| `assets/effects/landing_dust/particles/floating_dust_speck_02.png` | 128×128 | 0.5 | 0.3 → 0.3 | no |
| `assets/effects/landing_dust/particles/floating_dust_speck_03.png` | 128×128 | 0.6 | 0.4 → 0.4 | no |
| `assets/effects/landing_dust/particles/ground_shockwave_ring.png` | 256×256 | 1.8 | 0.9 → 0.9 | no |
| `assets/effects/landing_dust/particles/mushroom_stem_plume.png` | 256×256 | 3.5 | 1.6 → 1.6 | no |
| `assets/effects/nitro/nitro_boost.png` | 256×256 | 45.7 | 22.6 → 22.6 | yes |
| `assets/effects/nitro/nitro_bottle.png` | 400×400 | 68.6 | 34.5 → 34.5 | yes |
| `assets/effects/nitro/nitro_flame.png` | 320×140 | 65.2 | 23.7 → 23.7 | yes |
| `assets/effects/nitro/nitro_flame_burst.png` | 360×180 | 102.0 | 37.3 → 37.3 | yes |
| `assets/effects/nitro/nitro_particle_spark.png` | 64×64 | 2.0 | 1.2 → 1.2 | yes |
| `assets/effects/snowfall/fog_overlay.png` | 1920×400 | 165.7 | 123.1 → 123.1 | yes |
| `assets/effects/snowfall/snowflake_01.png` | 64×64 | 1.6 | 0.8 → 0.8 | yes |
| `assets/effects/snowfall/snowstorm_overlay.png` | 1920×1080 | 299.5 | 270.4 → 270.4 | yes |
| `assets/effects/spring_leaf_fall/petal_01_pink.png` | 64×64 | 3.1 | 2.7 → 2.7 | yes |
| `assets/effects/spring_leaf_fall/petal_02_white.png` | 64×64 | 2.9 | 2.3 → 2.3 | yes |
| `assets/effects/survival/gem_shield/activation_burst_sheet.png` | 512×512 | 178.3 | 151.3 → 151.3 | yes |
| `assets/effects/survival/gem_shield/bubble_shield.png` | 1980×1280 | 152.1 | 78.8 → 78.8 | yes |
| `assets/effects/survival/gem_shield/crystal_facet_pattern.png` | 1024×1024 | 183.7 | 167.5 → 167.5 | yes |
| `assets/effects/survival/gem_shield/crystal_shard_pink_sheet.png` | 256×32 | 13.2 | 14.2 → 14.2 | yes |
| `assets/effects/survival/gem_shield/crystal_shard_violet.png` | 308×308 | 53.4 | 40.7 → 40.7 | yes |
| `assets/effects/survival/gem_shield/glow_ring.png` | 512×512 | 60.3 | 37.9 → 37.9 | yes |
| `assets/effects/survival/gem_shield/ground_aura_sheet.png` | 1024×512 | 505.0 | 440.5 → 440.5 | yes |
| `assets/effects/survival/gem_shield/shield_white_rim.png` | 556×556 | 153.2 | 109.0 → 109.0 | yes |
| `assets/effects/survival/gem_shield/soft_glow_dot.png` | 512×512 | 27.6 | 22.6 → 22.6 | yes |
| `assets/effects/survival/gem_shield/star_sparkle_4pt.png` | 512×512 | 25.2 | 12.4 → 12.4 | yes |
| `assets/effects/survival/gem_shield/star_sparkle_flare.png` | 512×512 | 21.7 | 10.9 → 10.9 | yes |
| `assets/effects/survival/shield/obstacle_bounce_effect.png` | 192×192 | 27.7 | 22.2 → 22.2 | yes |
| `assets/effects/survival/shield/obstacle_deflect_flash.png` | 192×192 | 35.9 | 29.1 → 29.1 | yes |
| `assets/effects/survival/shield/obstacle_deflect_trail.png` | 256×256 | 25.4 | 19.1 → 19.1 | yes |
| `assets/effects/survival/shield/obstacle_dust_effect.png` | 256×256 | 92.4 | 71.3 → 71.3 | yes |
| `assets/effects/survival/shield/shield_activate_effect.png` | 256×256 | 22.6 | 16.1 → 16.1 | no |
| `assets/effects/survival/shield/shield_deactivate_effect.png` | 256×256 | 71.7 | 58.7 → 58.7 | no |
| `assets/effects/survival/shield/shield_glow.png` | 384×224 | 128.7 | 110.8 → 110.8 | no |
| `assets/effects/survival/shield/shield_hit_flash.png` | 256×256 | 31.7 | 23.2 → 23.2 | yes |
| `assets/effects/survival/shield/shield_impact_ring.png` | 256×256 | 50.3 | 39.5 → 39.5 | yes |
| `assets/effects/survival/shield/shield_pulse.png` | 384×224 | 61.5 | 50.4 → 50.4 | no |
| `assets/effects/survival/shield/shield_spark_particles.png` | 256×256 | 39.4 | 28.1 → 28.1 | yes |
| `assets/effects/wind/dust/dust_01_soft_puff.png` | 256×256 | 9.2 | 5.5 → 5.5 | yes |
| `assets/effects/wind/dust/dust_02_wispy_cloud.png` | 256×256 | 7.1 | 4.1 → 4.1 | yes |
| `assets/effects/wind/leaves/leaf_01_oval.png` | 256×256 | 9.5 | 8.2 → 8.2 | yes |
| `assets/effects/wind/leaves/leaf_02_teardrop.png` | 256×256 | 9.5 | 8.5 → 8.5 | yes |
| `assets/effects/wind/leaves/leaf_03_lobed.png` | 256×256 | 10.8 | 9.8 → 9.8 | yes |
| `assets/effects/wind/leaves/leaf_04_maple.png` | 256×256 | 10.6 | 9.2 → 9.2 | yes |
| `assets/effects/wind/leaves/leaf_05_heart.png` | 256×256 | 9.7 | 8.0 → 8.0 | yes |
| `assets/effects/wind/leaves/leaf_06_serrated.png` | 256×256 | 10.4 | 8.7 → 8.7 | yes |
| `assets/effects/wind/streaks/wind_streak_01_single_wave.png` | 512×128 | 17.3 | 12.6 → 12.6 | yes |
| `assets/effects/wind/streaks/wind_streak_02_double_stream.png` | 512×128 | 16.6 | 12.3 → 12.3 | yes |
| `assets/environment/sky/sun_daylight_element.svg` | SVG | 11.8 | 7.1 → 7.1 | yes |
| `assets/environment/survival/destroyed_city/background/haze/dusty_atmospheric_haze_layer.png` | 1920×1080 | 10.8 | 0.9 → 0.9 | no |
| `assets/environment/survival/destroyed_city/background/smoke_plumes/distant_smoke_plumes_strip.png` | 1280×768 | 412.7 | 268.4 → 268.4 | no |
| `assets/environment/survival/destroyed_city/effects/fog_haze/dust_fog_overlay.png` | 1920×1080 | 10.9 | 0.9 → 0.9 | no |
| `assets/environment/survival/destroyed_city/effects/sunset_overlay/warm_sunset_lighting_overlay.png` | 1920×1080 | 10.8 | 0.9 → 0.9 | no |
| `assets/environment/survival/finish_line/finish_beacon.png` | 96×85 | 16.3 | 13.6 → 13.6 | yes |
| `assets/environment/survival/finish_line/finish_dust_burst.png` | 512×370 | 246.4 | 187.0 → 187.0 | yes |
| `assets/environment/survival/finish_line/finish_glow_beacon.png` | 256×256 | 26.9 | 15.2 → 15.2 | yes |
| `assets/environment/survival/finish_line/finish_glow_lamp.png` | 192×192 | 19.3 | 11.3 → 11.3 | yes |
| `assets/environment/survival/finish_line/finish_haze.png` | 1774×400 | 101.6 | 61.7 → 61.7 | yes |
| `assets/environment/survival/finish_line/finish_sign.png` | 618×200 | 125.4 | 95.2 → 95.2 | yes |
| `assets/environment/survival/finish_line/finish_sign_bolts_brackets.png` | 618×200 | 12.7 | 9.6 → 9.6 | yes |
| `assets/environment/survival/finish_line/finish_sign_complete.png` | 618×200 | 187.9 | 148.6 → 148.6 | yes |
| `assets/environment/survival/finish_line/finish_sign_text.png` | 530×128 | 60.1 | 56.3 → 56.3 | yes |
| `assets/environment/survival/finish_line/finish_sparks.png` | 512×373 | 160.8 | 171.7 → 171.7 | yes |
| `assets/environment/survival/finish_line/finish_sunburst.png` | 384×256 | 53.8 | 33.3 → 33.3 | yes |
| `assets/environment/survival/wasteland/environment/wasteland_vignette.png` | 640×360 | 15.8 | 9.2 → 9.2 | no |
| `assets/environment/survival/wasteland/sky/wasteland_haze.png` | 640×480 | 26.6 | 14.7 → 14.7 | no |
| `assets/environments/heaven/vfx/clouds/heaven_transition_cloud_far.png` | 768×384 | 75.7 | 59.7 → 59.7 | yes |
| `assets/environments/heaven/vfx/clouds/heaven_transition_cloud_mid.png` | 768×384 | 82.6 | 64.2 → 64.2 | yes |
| `assets/environments/heaven/vfx/clouds/heaven_transition_cloud_near.png` | 768×384 | 70.4 | 61.8 → 61.8 | yes |
| `assets/environments/heaven/vfx/clouds/white_puff_01.png` | 345×374 | 112.7 | 86.2 → 86.2 | no |
| `assets/environments/heaven/vfx/clouds/white_puff_01_celestial.png` | 345×374 | 42.7 | 30.3 → 30.3 | yes |
| `assets/environments/heaven/vfx/clouds/white_puff_06.png` | 400×383 | 115.6 | 86.4 → 86.4 | yes |
| `assets/environments/heaven/vfx/clouds/white_puff_06_celestial.png` | 400×383 | 43.6 | 30.8 → 30.8 | yes |
| `assets/environments/heaven/vfx/clouds/white_puff_08_celestial.png` | 419×384 | 49.1 | 35.0 → 35.0 | yes |
| `assets/environments/heaven/vfx/clouds/white_puff_15.png` | 394×377 | 121.5 | 93.7 → 93.7 | no |
| `assets/environments/heaven/vfx/clouds/white_puff_15_celestial.png` | 394×377 | 45.7 | 32.9 → 32.9 | yes |
| `assets/environments/heaven/vfx/clouds/white_puff_18.png` | 360×364 | 118.2 | 91.1 → 91.1 | yes |
| `assets/environments/heaven/vfx/clouds/white_puff_18_celestial.png` | 360×364 | 44.6 | 32.7 → 32.7 | yes |
| `assets/environments/heaven/vfx/clouds/white_puff_22.png` | 361×391 | 130.4 | 100.6 → 100.6 | yes |
| `assets/environments/heaven/vfx/clouds/white_puff_22_celestial.png` | 361×391 | 52.5 | 37.9 → 37.9 | yes |
| `assets/environments/heaven/vfx/light_masks/cone_composed_a.png` | 512×512 | 20.9 | 13.0 → 13.0 | yes |
| `assets/environments/heaven/vfx/particles/light_01.png` | 512×512 | 65.2 | 41.5 → 41.5 | yes |
| `assets/environments/heaven/vfx/particles/spark_01.png` | 512×512 | 44.2 | 24.2 → 24.2 | yes |
| `assets/environments/heaven/wildlife/dove_atlas.png` | 2048×2048 | 665.5 | 580.0 → 580.0 | yes |
| `assets/environments/hell/vfx/lava/foreground_lava_river.png` | 512×128 | 60.4 | 37.4 → 37.4 | yes |
| `assets/environments/hell/vfx/lava/hell_exit_lava_body_v2.png` | 512×512 | 345.0 | 299.7 → 299.7 | yes |
| `assets/environments/hell/vfx/particles/floating_ember_orb.png` | 512×512 | 50.6 | 29.5 → 29.5 | yes |
| `assets/environments/hell/vfx/particles/subterranean_magma_glow_mask.png` | 512×512 | 42.8 | 31.3 → 31.3 | yes |
| `assets/environments/hell/vfx/particles/volcanic_ash_cloud_02.png` | 512×512 | 77.9 | 48.8 → 48.8 | no |
| `assets/environments/hell/vfx/particles/volcanic_cinder_spark_01.png` | 512×512 | 82.5 | 58.7 → 58.7 | yes |
| `assets/environments/portals/heaven_portal_arch.png` | 440×340 | 64.1 | 48.7 → 48.7 | yes |
| `assets/environments/portals/heaven_portal_vortex.png` | 256×256 | 70.1 | 47.9 → 47.9 | yes |
| `assets/environments/portals/hell_portal_arch.png` | 400×320 | 4.5 | 2.3 → 2.3 | yes |
| `assets/environments/portals/hell_portal_vortex.png` | 256×256 | 29.9 | 18.6 → 18.6 | yes |
| `assets/environments/portals/portal_glow_soft.png` | 512×512 | 32.5 | 21.0 → 21.0 | yes |
| `assets/environments/portals/return_portal_arch.png` | 400×320 | 105.0 | 84.1 → 84.1 | yes |
| `assets/environments/portals/return_portal_vortex.png` | 256×256 | 41.9 | 30.4 → 30.4 | yes |
| `assets/images/fuel_can.png` | 679×767 | 767.8 | 544.5 → 544.5 | yes |
| `assets/modes/indian_roadways/common/roads/indian_checkpoint_banner.png` | 1200×200 | 32.7 | 18.5 → 18.5 | yes |
| `assets/modes/indian_roadways/common/roads/indian_checkpoint_gate.png` | 800×400 | 21.0 | 14.3 → 14.3 | yes |
| `assets/modes/indian_roadways/common/roads/indian_finish_arch.png` | 1200×720 | 26.7 | 17.2 → 17.2 | yes |
| `assets/modes/indian_roadways/common/roads/indian_marker_destination.png` | 40×80 | 0.2 | 0.1 → 0.1 | no |
| `assets/modes/indian_roadways/common/roads/indian_marker_start.png` | 40×80 | 0.2 | 0.1 → 0.1 | no |
| `assets/modes/indian_roadways/common/roads/indian_parallax_deccan_plateau.svg` | SVG | 1.3 | 12.0 → 12.0 | no |
| `assets/modes/indian_roadways/common/roads/indian_parallax_rann_kutch.svg` | SVG | 1.3 | 3.8 → 3.8 | no |
| `assets/modes/indian_roadways/common/roads/indian_parallax_rural_plains.svg` | SVG | 1.9 | 18.9 → 18.9 | no |
| `assets/modes/indian_roadways/common/roads/indian_parallax_tamil_nadu_coast.svg` | SVG | 1.3 | 7.2 → 7.2 | no |
| `assets/modes/indian_roadways/common/roads/indian_parallax_thar_desert.svg` | SVG | 1.5 | 14.0 → 14.0 | no |
| `assets/modes/indian_roadways/common/roads/indian_road_sign_nh44.png` | 512×640 | 30.0 | 17.7 → 17.7 | yes |
| `assets/modes/indian_roadways/common/roads/indian_roadside_milestone_km.png` | 512×680 | 31.0 | 20.0 → 20.0 | yes |
| `assets/modes/indian_roadways/common/roads/visual_upgrade_v2/indian_checkpoint_banner.png` | 1200×200 | 32.7 | 18.5 → 18.5 | yes |
| `assets/modes/indian_roadways/common/roads/visual_upgrade_v2/indian_finish_arch.png` | 1200×720 | 26.7 | 17.2 → 17.2 | yes |
| `assets/modes/indian_roadways/common/roads/visual_upgrade_v2/indian_marker_destination.png` | 40×80 | 0.2 | 0.1 → 0.1 | no |
| `assets/modes/indian_roadways/common/roads/visual_upgrade_v2/indian_marker_start.png` | 40×80 | 0.2 | 0.1 → 0.1 | no |
| `assets/modes/indian_roadways/common/roads/visual_upgrade_v2/indian_road_sign_curve_ahead.png` | 512×640 | 22.1 | 15.1 → 15.1 | yes |
| `assets/modes/indian_roadways/common/roads/visual_upgrade_v2/indian_road_sign_nh44.png` | 512×640 | 30.0 | 17.7 → 17.7 | no |
| `assets/modes/indian_roadways/common/roads/visual_upgrade_v2/indian_road_sign_speed_breaker.png` | 512×640 | 21.5 | 14.8 → 14.8 | yes |
| `assets/modes/indian_roadways/common/roads/visual_upgrade_v2/indian_road_sign_speed_limit.png` | 512×640 | 36.6 | 19.6 → 19.6 | yes |
| `assets/modes/indian_roadways/common/roads/visual_upgrade_v2/indian_roadside_milestone_km.png` | 512×680 | 31.0 | 20.0 → 20.0 | yes |
| `assets/modes/indian_roadways/maps/optional/map_02/goa_state_map.svg` | SVG | 2499.4 | 246.0 → 246.0 | yes |
| `assets/modes/indian_roadways/maps/optional/map_03/kerala_state_map.svg` | SVG | 2499.4 | 246.8 → 246.8 | yes |
| `assets/modes/indian_roadways/maps/optional/map_04/rajasthan_state_map.svg` | SVG | 2499.5 | 249.7 → 249.7 | yes |
| `assets/modes/indian_roadways/maps/optional/map_05/gujarat_state_map.svg` | SVG | 2499.4 | 247.3 → 247.3 | yes |
| `assets/modes/indian_roadways/maps/optional/map_06/telangana_state_map.svg` | SVG | 1636.7 | 228.5 → 228.5 | yes |
| `assets/modes/indian_roadways/maps/starter/tamil_nadu/locations/backgrounds/distant_landscape/tamil_nadu_bg_01_cape_comorin.svg` | SVG | 2.0 | 16.2 → 16.2 | no |
| `assets/modes/indian_roadways/maps/starter/tamil_nadu/locations/backgrounds/distant_landscape/tamil_nadu_bg_02_nagercoil.svg` | SVG | 1.3 | 16.7 → 16.7 | no |
| `assets/modes/indian_roadways/maps/starter/tamil_nadu/locations/backgrounds/distant_landscape/tamil_nadu_bg_02_western_ghats.svg` | SVG | 2.1 | 23.2 → 23.2 | no |
| `assets/modes/indian_roadways/maps/starter/tamil_nadu/locations/backgrounds/distant_landscape/tamil_nadu_bg_03_palmyra_plains.svg` | SVG | 2.6 | 25.0 → 25.0 | no |
| `assets/modes/indian_roadways/maps/starter/tamil_nadu/locations/backgrounds/distant_landscape/tamil_nadu_bg_03_tirunelveli.svg` | SVG | 1.0 | 11.4 → 11.4 | no |
| `assets/modes/indian_roadways/maps/starter/tamil_nadu/locations/backgrounds/distant_landscape/tamil_nadu_bg_04_granite_hills.svg` | SVG | 1.7 | 15.7 → 15.7 | no |
| `assets/modes/indian_roadways/maps/starter/tamil_nadu/locations/backgrounds/distant_landscape/tamil_nadu_bg_04_kovilpatti.svg` | SVG | 1.1 | 11.0 → 11.0 | no |
| `assets/modes/indian_roadways/maps/starter/tamil_nadu/locations/backgrounds/distant_landscape/tamil_nadu_bg_05_cauvery_paddy.svg` | SVG | 1.9 | 18.7 → 18.7 | no |
| `assets/modes/indian_roadways/maps/starter/tamil_nadu/locations/backgrounds/distant_landscape/tamil_nadu_bg_05_virudhunagar.svg` | SVG | 1.3 | 10.2 → 10.2 | no |
| `assets/modes/indian_roadways/maps/starter/tamil_nadu/locations/backgrounds/distant_landscape/tamil_nadu_bg_06_coromandel_coast.svg` | SVG | 2.2 | 11.7 → 11.7 | no |
| `assets/modes/indian_roadways/maps/starter/tamil_nadu/locations/backgrounds/distant_landscape/tamil_nadu_bg_06_madurai.svg` | SVG | 1.9 | 13.2 → 13.2 | no |
| `assets/modes/indian_roadways/maps/starter/tamil_nadu/locations/backgrounds/distant_landscape/tamil_nadu_bg_07_melur.svg` | SVG | 1.1 | 18.9 → 18.9 | no |
| `assets/modes/indian_roadways/maps/starter/tamil_nadu/locations/backgrounds/distant_landscape/tamil_nadu_bg_08_tiruchirappalli.svg` | SVG | 1.5 | 10.2 → 10.2 | no |
| `assets/modes/indian_roadways/maps/starter/tamil_nadu/locations/backgrounds/distant_landscape/tamil_nadu_bg_09_perambalur.svg` | SVG | 1.1 | 12.2 → 12.2 | no |
| `assets/modes/indian_roadways/maps/starter/tamil_nadu/locations/backgrounds/distant_landscape/tamil_nadu_bg_10_villupuram.svg` | SVG | 1.1 | 10.0 → 10.0 | no |
| `assets/modes/indian_roadways/maps/starter/tamil_nadu/locations/backgrounds/distant_landscape/tamil_nadu_bg_11_tindivanam.svg` | SVG | 1.1 | 12.7 → 12.7 | no |
| `assets/modes/indian_roadways/maps/starter/tamil_nadu/locations/backgrounds/distant_landscape/tamil_nadu_bg_12_chengalpattu.svg` | SVG | 1.4 | 11.4 → 11.4 | no |
| `assets/modes/indian_roadways/maps/starter/tamil_nadu/locations/backgrounds/distant_landscape/tamil_nadu_bg_13_chennai.svg` | SVG | 3.2 | 18.7 → 18.7 | no |
| `assets/modes/indian_roadways/maps/starter/tamil_nadu/locations/backgrounds/midground/tamil_nadu_mid_01_coastal_groves.svg` | SVG | 0.8 | 25.3 → 25.3 | no |
| `assets/modes/indian_roadways/maps/starter/tamil_nadu/locations/backgrounds/midground/tamil_nadu_mid_02_countryside_green.svg` | SVG | 0.8 | 15.4 → 15.4 | no |
| `assets/modes/indian_roadways/maps/starter/tamil_nadu/locations/backgrounds/midground/tamil_nadu_mid_02_thamirabarani_plains.svg` | SVG | 0.8 | 15.2 → 15.2 | no |
| `assets/modes/indian_roadways/maps/starter/tamil_nadu/locations/backgrounds/midground/tamil_nadu_mid_03_palmyra_countryside.svg` | SVG | 0.7 | 17.9 → 17.9 | no |
| `assets/modes/indian_roadways/maps/starter/tamil_nadu/locations/backgrounds/midground/tamil_nadu_mid_03_palmyra_scrub.svg` | SVG | 0.8 | 15.3 → 15.3 | no |
| `assets/modes/indian_roadways/maps/starter/tamil_nadu/locations/backgrounds/midground/tamil_nadu_mid_04_granite_boulders.svg` | SVG | 0.7 | 18.8 → 18.8 | no |
| `assets/modes/indian_roadways/maps/starter/tamil_nadu/locations/backgrounds/midground/tamil_nadu_mid_05_coromandel_suburb.svg` | SVG | 0.8 | 17.4 → 17.4 | no |
| `assets/modes/indian_roadways/maps/starter/tamil_nadu/locations/backgrounds/midground/tamil_nadu_mid_05_paddy_terraces.svg` | SVG | 0.7 | 20.4 → 20.4 | no |
| `assets/modes/indian_roadways/maps/starter/tamil_nadu/locations/backgrounds/midground/tamil_nadu_mid_06_urban_corridor.svg` | SVG | 1.3 | 9.8 → 9.8 | no |
| `assets/modes/indian_roadways/maps/starter/tamil_nadu/tamil_nadu_state_map.svg` | SVG | 2499.4 | 249.5 → 249.5 | yes |
| `assets/modes/survival/abandoned_city/sky/survival_city_haze.png` | 1024×360 | 44.4 | 27.2 → 27.2 | yes |
| `assets/modes/survival/abandoned_city/sky/survival_city_sunbeams.png` | 1280×720 | 82.9 | 51.1 → 51.1 | yes |
| `assets/obstacles/survival/burning_asteroid/01_animated_flame_trail/flame_trail_frame_01.png` | 256×256 | 9.3 | 8.1 → 8.1 | yes |
| `assets/obstacles/survival/burning_asteroid/01_animated_flame_trail/flame_trail_frame_02.png` | 256×256 | 10.0 | 8.8 → 8.8 | yes |
| `assets/obstacles/survival/burning_asteroid/01_animated_flame_trail/flame_trail_frame_03.png` | 256×256 | 10.1 | 9.0 → 9.0 | yes |
| `assets/obstacles/survival/burning_asteroid/01_animated_flame_trail/flame_trail_frame_04.png` | 256×256 | 9.7 | 8.7 → 8.7 | yes |
| `assets/obstacles/survival/burning_asteroid/01_animated_flame_trail/flame_trail_frame_05.png` | 256×256 | 9.7 | 8.7 → 8.7 | yes |
| `assets/obstacles/survival/burning_asteroid/01_animated_flame_trail/flame_trail_frame_06.png` | 256×256 | 9.5 | 8.4 → 8.4 | yes |
| `assets/obstacles/survival/burning_asteroid/01_animated_flame_trail/flame_trail_frame_07.png` | 256×256 | 9.2 | 8.0 → 8.0 | yes |
| `assets/obstacles/survival/burning_asteroid/01_animated_flame_trail/flame_trail_frame_08.png` | 256×256 | 9.4 | 8.3 → 8.3 | yes |
| `assets/obstacles/survival/burning_asteroid/01_animated_flame_trail/flame_trail_spritesheet_grid.png` | 1024×512 | 73.7 | 65.4 → 65.4 | no |
| `assets/obstacles/survival/burning_asteroid/01_animated_flame_trail/flame_trail_spritesheet_horizontal.png` | 2048×256 | 73.4 | 65.4 → 65.4 | no |
| `assets/obstacles/survival/burning_asteroid/02_fire_sparks_particles/fire_sparks_spritesheet_grid.png` | 384×256 | 56.7 | 46.4 → 46.4 | no |
| `assets/obstacles/survival/burning_asteroid/02_fire_sparks_particles/fire_sparks_spritesheet_horizontal.png` | 768×128 | 56.6 | 46.5 → 46.5 | no |
| `assets/obstacles/survival/burning_asteroid/02_fire_sparks_particles/spark_diamond_glow.png` | 128×128 | 9.8 | 7.7 → 7.7 | yes |
| `assets/obstacles/survival/burning_asteroid/02_fire_sparks_particles/spark_ember_star.png` | 128×128 | 16.0 | 13.0 → 13.0 | yes |
| `assets/obstacles/survival/burning_asteroid/02_fire_sparks_particles/spark_fleck_sharp_01.png` | 128×128 | 2.0 | 1.2 → 1.2 | no |
| `assets/obstacles/survival/burning_asteroid/02_fire_sparks_particles/spark_fleck_sharp_02.png` | 128×128 | 2.7 | 2.2 → 2.2 | no |
| `assets/obstacles/survival/burning_asteroid/02_fire_sparks_particles/spark_round_ember.png` | 128×128 | 11.7 | 9.7 → 9.7 | no |
| `assets/obstacles/survival/burning_asteroid/02_fire_sparks_particles/spark_streak_motion.png` | 128×128 | 13.9 | 11.4 → 11.4 | no |
| `assets/obstacles/survival/burning_asteroid/03_landing_burst/landing_burst_frame_01.png` | 256×256 | 3.4 | 2.6 → 2.6 | yes |
| `assets/obstacles/survival/burning_asteroid/03_landing_burst/landing_burst_frame_02.png` | 256×256 | 8.3 | 8.3 → 8.3 | yes |
| `assets/obstacles/survival/burning_asteroid/03_landing_burst/landing_burst_frame_03.png` | 256×256 | 10.4 | 11.5 → 11.5 | yes |
| `assets/obstacles/survival/burning_asteroid/03_landing_burst/landing_burst_frame_04.png` | 256×256 | 13.5 | 10.0 → 10.0 | yes |
| `assets/obstacles/survival/burning_asteroid/03_landing_burst/landing_burst_frame_05.png` | 256×256 | 14.1 | 12.3 → 12.3 | yes |
| `assets/obstacles/survival/burning_asteroid/03_landing_burst/landing_burst_frame_06.png` | 256×256 | 8.0 | 5.4 → 5.4 | yes |
| `assets/obstacles/survival/burning_asteroid/03_landing_burst/landing_burst_frame_07.png` | 256×256 | 3.3 | 2.2 → 2.2 | yes |
| `assets/obstacles/survival/burning_asteroid/03_landing_burst/landing_burst_frame_08.png` | 256×256 | 2.4 | 1.5 → 1.5 | yes |
| `assets/obstacles/survival/burning_asteroid/03_landing_burst/landing_burst_spritesheet_grid.png` | 1024×512 | 64.8 | 60.5 → 60.5 | no |
| `assets/obstacles/survival/burning_asteroid/03_landing_burst/landing_burst_spritesheet_horizontal.png` | 2048×256 | 66.2 | 60.9 → 60.9 | no |
| `assets/obstacles/survival/burning_asteroid/04_warm_glow/warm_asteroid_glow_256.png` | 256×256 | 32.8 | 21.3 → 21.3 | yes |
| `assets/obstacles/survival/burning_asteroid/04_warm_glow/warm_asteroid_glow_512.png` | 512×512 | 71.5 | 46.8 → 46.8 | no |
| `assets/obstacles/survival/burning_asteroid/04_warm_glow/warm_asteroid_glow_directional.png` | 512×512 | 66.9 | 38.9 → 38.9 | no |
| `assets/obstacles/survival/burning_asteroid/burning_asteroid_impact_effect.png` | 260×180 | 30.7 | 25.9 → 25.9 | yes |
| `assets/obstacles/survival/burning_asteroid/flame_animation_frames/flame_01.png` | 140×140 | 3.7 | 3.1 → 3.1 | no |
| `assets/obstacles/survival/burning_asteroid/flame_animation_frames/flame_02.png` | 140×140 | 3.8 | 3.2 → 3.2 | no |
| `assets/obstacles/survival/burning_asteroid/flame_animation_frames/flame_03.png` | 140×140 | 3.2 | 2.5 → 2.5 | no |
| `assets/obstacles/survival/pothole/road_impact_dust_smoke_effect.png` | 200×110 | 12.1 | 8.3 → 8.3 | yes |
| `assets/obstacles/survival/support/impact_effects/generic_collision_impact_effect.png` | 365×354 | 5.5 | 2.5 → 2.5 | yes |
| `assets/obstacles/survival/support/impact_effects/ground_contact_impact_burst.png` | 1024×1024 | 6.5 | 0.1 → 0.1 | yes |
| `assets/obstacles/survival/support/impact_effects/obstacle_shadow.png` | 180×60 | 4.3 | 3.1 → 3.1 | yes |
| `assets/obstacles/survival/support/impact_effects/small_dust_impact_particles.png` | 16×16 | 0.1 | 0.1 → 0.1 | yes |
| `assets/obstacles/survival/support/warnings/obstacle_warning_indicator.png` | 128×128 | 0.8 | 0.5 → 0.5 | yes |
| `assets/obstacles/survival/support/warnings/warning_marker_ground_ring.png` | 192×192 | 1.9 | 1.2 → 1.2 | yes |
| `assets/obstacles/survival/unburned_asteroid/asteroid_impact_dust_effect.png` | 220×130 | 23.2 | 16.1 → 16.1 | yes |
| `assets/survival/collectibles/fuel/fuel_frame_01.png` | 256×256 | 13.8 | 11.3 → 11.3 | no |
| `assets/survival/collectibles/fuel/fuel_frame_02.png` | 256×256 | 29.3 | 24.7 → 24.7 | no |
| `assets/survival/collectibles/fuel/fuel_frame_03.png` | 256×256 | 29.3 | 24.7 → 24.7 | no |
| `assets/survival/collectibles/fuel/fuel_frame_04.png` | 256×256 | 13.8 | 11.3 → 11.3 | no |
| `assets/survival/collectibles/fuel/fuel_frame_05.png` | 256×256 | 26.9 | 22.7 → 22.7 | no |
| `assets/survival/collectibles/fuel/fuel_frame_06.png` | 256×256 | 26.9 | 22.7 → 22.7 | no |
| `assets/survival/collectibles/fuel/fuel_pop_01.png` | 256×256 | 30.6 | 19.7 → 19.7 | no |
| `assets/survival/collectibles/fuel/fuel_pop_02.png` | 256×256 | 20.0 | 13.3 → 13.3 | no |
| `assets/survival/collectibles/fuel/fuel_pop_03.png` | 256×256 | 17.1 | 14.5 → 14.5 | no |
| `assets/survival/collectibles/fuel/fuel_pop_04.png` | 256×256 | 12.0 | 11.9 → 11.9 | no |
| `assets/survival/collectibles/fuel/fuel_pop_05.png` | 256×256 | 11.8 | 10.0 → 10.0 | no |
| `assets/survival/collectibles/fuel/fuel_pop_06.png` | 256×256 | 11.1 | 5.0 → 5.0 | no |
| `assets/terrain/ramps/heaven_ramp_sign.png` | 160×220 | 7.0 | 4.1 → 4.1 | yes |
| `assets/vehicles/effects/dust_effects/ground_movement_dust/ground_dust_01.png` | 381×346 | 119.1 | 93.6 → 93.6 | yes |
| `assets/vehicles/effects/exhaust_smoke_particle_01.png` | 362×336 | 101.8 | 82.9 → 82.9 | yes |
| `icon.svg` | SVG | 1.0 | 3.4 → 3.4 | yes |
