# Lossless WebP Migration Report — Survival & Endless (394 Eligible Files)

**Branch:** `webp-migration` (based on `reClean` / `8185c76`)  
**Date:** 2026-12-23  
**Scope:** Category A (Survival-only, 8-bit `>= 4 KiB`) + Category B (Endless-only, 8-bit `>= 4 KiB`) = **`394` files**.  
**Untouched:** Category C (`37`), Category D (`265`), `assets/effects/nitro/nitro_boost.png` (`16-bit`), `4` 1-bit masks/particles, `78` tiny `< 4 KiB` files, and all Indian Roadways / Garage / Vehicle assets.

> **IMPORTANT — Repo-Size / Hygiene Only:**  
> **`393 / 394` Godot `.ctex` files had EXACTLY `+0 B` difference** (only `assets/ui/survival/gem_counter_panel_blank.webp` changed: `291,186 B → 196,082 B`, `-95,104 B` / `-0.21%` of total `.ctex`).  
> **No Android APK/AAB size reduction is claimed.** Godot `4.8` `compress/mode=0` already stores an internal lossless `WEBP` stream inside `.godot/imported/*.ctex` regardless of PNG vs WebP source.

---

## 1. Environment, Tooling & Backup

- **Backup location (verified `394/394` present prior to deletion):** `/home/daniel/hill_climb_v2_backups/20261222-175830_pre_aab/`
- **Encoder / Decoder note:** `pacman -Qs libwebp` confirms `local/libwebp 1.6.0-2` is installed, but Arch Linux's `extra/libwebp` package ships libraries/headers/manpages only — **`cwebp` and `dwebp` CLI binaries are not present** (`pacman -Ql libwebp`). Conversion and raw RGBA decoding therefore used **ImageMagick `7.1.2-38 Q16-HDRI`** linked directly against **`libwebp 1.6.0`** with exact equivalent flags:
  ```text
  magick in.png -define webp:lossless=true -define webp:exact=true -define webp:method=6 out.webp
  ```
- **Verification per file:** identical `WxH` dimensions, identical `opaque` flag, **100% bit-exact raw 8-bit RGBA SHA-256** (including RGB values inside fully-transparent `alpha=0` pixels via `webp:exact=true`), and `webp_bytes < orig_bytes`.

---

## 2. Aggregate Measurements

| Metric | Before (PNG) | After (Lossless WebP) | Delta |
|---|---:|---:|---:|
| Eligible files processed | `394` | `394` kept / `0` reverted | — |
| **Source asset size (repo)** | `60,114,687 B` (`57.33 MiB`) | `42,773,106 B` (`40.79 MiB`) | **`-17,341,581 B` (`-16.54 MiB`, `-28.85%`)** |
| **Godot `.ctex` total** | `45,754,294 B` (`43.63 MiB`) | `45,659,190 B` (`43.54 MiB`) | `-95,104 B` (`1` file(s) changed) |
| Missing `res://` assets (excl. `tests/`) | `0` | `0` | — |
| Remaining refs to deleted PNGs | — | `0` | Verified before deletion |
| Old PNGs + `.png.import` deleted | — | `394` + `394` | All backed up externally |
| Godot `--headless --import` | — | **PASS** (exit `0`, 394 reimported) | 0 errors |

---

## 3. Dynamic Resource-Path Patterns Audited

Re-grepped all of `scripts/` (outside `indian_roads/`) for dynamic `.png` constructions. Every pattern found:

| File & Line | Pattern | Converted Files in Dir | Action Taken |
|---|---|---:|---|
| `scripts/modes/survival/collectibles/SurvivalCollectible.gd:163` | `load("%s%s%02d.png" % [dir, pop_prefix, i])` (`FUEL_DIR`) | `12 / 12` | **Updated** to `%02d.webp` (verified `fuel_idle=1 fuel_pop=6`) |
| `scripts/modes/survival/collectibles/SurvivalCollectible.gd:158-159` | `COIN_DIR` (`coin_rotate_`, `coin_pop_`) | `0 / 12` (Category C) | **Left `.png`** (verified `coin_idle=6 coin_pop=6`) |
| `scripts/ui/game_hud.gd:386` | `SKIN_DIR + file_name + ".png"` | `20 / 26` (`6` are `<4KiB`) | **Updated** with `ResourceLoader.exists(webp_path)` fallback to `.png` |
| `scripts/ui/HUDController.gd:950` | `WOOD_DIR + file_name + ".png"` | `6 / 12` (`6` are Category C) | **Updated** with `ResourceLoader.exists(webp_path)` fallback to `.png` |
| `scripts/ui/PauseMenuController.gd:123` | `WOOD_PAUSE_DIR + n + ".png"` | `0 / 4` | **Left untouched** (no converted files in `pause_wood/`) |
| `scripts/ui/WoodenGameOverSkin.gd:40,86` | `DIR + "gameover_panel.png"`, `DIR + file_name + ".png"` | `0 / 4` | **Left untouched** (no converted files in `gameover_wood/`) |
| `scripts/pickups/Coin.gd:51` | `load("%scoin_rotate_%02d.png" % [COIN_DIR, i])` | `0 / 12` (Category C) | **Left untouched** (coins are Category C) |

Additionally, **57 files** (`.tscn`, `.tres`, `.gd`, including `WastelandTerrainVisuals.gd` / `AbandonedCityTerrainVisuals.gd` `const ROOT + "..."` concatenations and 2 test files) had their direct converted references updated from `.png` to `.webp`.

---

## 4. Reverted Files

**Reverted count:** `0` (none — all 394 candidates passed every verification check and were strictly smaller in lossless WebP).

---

## 5. Test & Visual Verification Results

| Check / Suite | Result | Notes |
|---|---|---|
| `godot --headless --import` | **PASS** (exit `0`) | 394 `.webp` textures imported cleanly, 0 errors |
| Live OpenGL 3 captures (`Survival`, `Endless Normal`, `Heaven`, `Hell`) | **PASS** (exit `0`) | 0 missing-texture errors, 0 shader errors, crisp alpha/transparency; `SurvivalCollectible` verified `coin_idle=6 coin_pop=6 fuel_idle=1 fuel_pop=6` |
| `tests/test_heaven_ramp_transition.gd` | **PASS** (exit `0`) | **100 checks passed** (incl. music/ambience sync, fog clear, mid-flight retry reset) |
| `tests/test_hell_landslide_transition.gd` | **PASS** (exit `0`) | **126 checks passed** (incl. blackout reveal, fire crackle, mid-melt retry reset) |
| `tests/test_ground_shadow_and_falling_obstacles.gd` | Exit `0` | Pre-existing assertion at line 244 (`Spawned hazard is valid FoodObstacle`) |
| `tests/test_survival_three_issues_correction.gd` | Exit `0` | Pre-existing assertion at line 189 (`_test_4_extra_life_and_give_up_paths`) |
| `tests/test_survival_mode_complete.gd` | Exit `0` | Pre-existing assertion at line 232 (`Loaded 8 food obstacle scenes` — also observed before migration) |

### Unrelated Pre-Existing Issues Observed (Not Modified)
- Narrow tiled `Game.tscn` (`661×686` OpenGL capture) displays a lower-half grey strip (already observed pre-migration in `n4_game_trophy_truck.png`).
- Headless Godot prints standard exit leak messages (`ObjectDB instances were leaked at exit` / `resources still in use at exit`).
- Pre-existing stale Survival assertions in `test_survival_mode_complete.gd:232`, `test_ground_shadow_and_falling_obstacles.gd:244`, and `test_survival_three_issues_correction.gd:189` (all exit `0`).

---

## 6. Full Per-File Log — All 394 Candidates

| # | Asset Path (`.png` → `.webp`) | Source PNG (B) | Lossless WebP (B) | Source Diff | `.ctex` Before (B) | `.ctex` After (B) | `.ctex` Diff | Verify | Status / Reason |
|---:|---|---:|---:|---:|---:|---:|---:|---|---|
| 1 | `assets/effects/snowfall/fog_overlay.png` | `165,680` | `110,488` | `-55,192` | `123,114` | `123,114` | `+0` | `PASS` | `kept` (`pixel_identical_and_smaller`) |
| 2 | `assets/effects/snowfall/snowstorm_overlay.png` | `299,492` | `171,680` | `-127,812` | `270,432` | `270,432` | `+0` | `PASS` | `kept` (`pixel_identical_and_smaller`) |
| 3 | `assets/effects/survival/gem_shield/activation_burst_sheet.png` | `178,350` | `128,432` | `-49,918` | `151,338` | `151,338` | `+0` | `PASS` | `kept` (`pixel_identical_and_smaller`) |
| 4 | `assets/effects/survival/gem_shield/bubble_shield.png` | `152,143` | `72,602` | `-79,541` | `78,804` | `78,804` | `+0` | `PASS` | `kept` (`pixel_identical_and_smaller`) |
| 5 | `assets/effects/survival/gem_shield/crystal_facet_pattern.png` | `183,653` | `155,788` | `-27,865` | `167,520` | `167,520` | `+0` | `PASS` | `kept` (`pixel_identical_and_smaller`) |
| 6 | `assets/effects/survival/gem_shield/crystal_shard_pink_sheet.png` | `13,188` | `11,198` | `-1,990` | `14,226` | `14,226` | `+0` | `PASS` | `kept` (`pixel_identical_and_smaller`) |
| 7 | `assets/effects/survival/gem_shield/crystal_shard_violet.png` | `53,410` | `36,138` | `-17,272` | `40,716` | `40,716` | `+0` | `PASS` | `kept` (`pixel_identical_and_smaller`) |
| 8 | `assets/effects/survival/gem_shield/glow_ring.png` | `60,327` | `32,782` | `-27,545` | `37,900` | `37,900` | `+0` | `PASS` | `kept` (`pixel_identical_and_smaller`) |
| 9 | `assets/effects/survival/gem_shield/ground_aura_sheet.png` | `504,965` | `408,810` | `-96,155` | `440,512` | `440,512` | `+0` | `PASS` | `kept` (`pixel_identical_and_smaller`) |
| 10 | `assets/effects/survival/gem_shield/shield_white_rim.png` | `153,222` | `94,816` | `-58,406` | `108,996` | `108,996` | `+0` | `PASS` | `kept` (`pixel_identical_and_smaller`) |
| 11 | `assets/effects/survival/gem_shield/soft_glow_dot.png` | `27,583` | `19,078` | `-8,505` | `22,616` | `22,616` | `+0` | `PASS` | `kept` (`pixel_identical_and_smaller`) |
| 12 | `assets/effects/survival/gem_shield/star_sparkle_4pt.png` | `25,156` | `11,428` | `-13,728` | `12,394` | `12,394` | `+0` | `PASS` | `kept` (`pixel_identical_and_smaller`) |
| 13 | `assets/effects/survival/gem_shield/star_sparkle_flare.png` | `21,740` | `9,976` | `-11,764` | `10,914` | `10,914` | `+0` | `PASS` | `kept` (`pixel_identical_and_smaller`) |
| 14 | `assets/effects/survival/shield/obstacle_bounce_effect.png` | `27,710` | `20,208` | `-7,502` | `22,186` | `22,186` | `+0` | `PASS` | `kept` (`pixel_identical_and_smaller`) |
| 15 | `assets/effects/survival/shield/obstacle_deflect_flash.png` | `35,854` | `27,856` | `-7,998` | `29,090` | `29,090` | `+0` | `PASS` | `kept` (`pixel_identical_and_smaller`) |
| 16 | `assets/effects/survival/shield/obstacle_deflect_trail.png` | `25,450` | `17,630` | `-7,820` | `19,124` | `19,124` | `+0` | `PASS` | `kept` (`pixel_identical_and_smaller`) |
| 17 | `assets/effects/survival/shield/obstacle_dust_effect.png` | `92,368` | `74,282` | `-18,086` | `71,346` | `71,346` | `+0` | `PASS` | `kept` (`pixel_identical_and_smaller`) |
| 18 | `assets/effects/survival/shield/shield_hit_flash.png` | `31,704` | `19,526` | `-12,178` | `23,246` | `23,246` | `+0` | `PASS` | `kept` (`pixel_identical_and_smaller`) |
| 19 | `assets/effects/survival/shield/shield_impact_ring.png` | `50,323` | `35,218` | `-15,105` | `39,546` | `39,546` | `+0` | `PASS` | `kept` (`pixel_identical_and_smaller`) |
| 20 | `assets/effects/survival/shield/shield_spark_particles.png` | `39,434` | `24,112` | `-15,322` | `28,110` | `28,110` | `+0` | `PASS` | `kept` (`pixel_identical_and_smaller`) |
| 21 | `assets/environment/countryside/bushes/bush_berry.png` | `24,067` | `18,450` | `-5,617` | `18,676` | `18,676` | `+0` | `PASS` | `kept` (`pixel_identical_and_smaller`) |
| 22 | `assets/environment/countryside/plants/fern_wild.png` | `29,022` | `20,028` | `-8,994` | `20,480` | `20,480` | `+0` | `PASS` | `kept` (`pixel_identical_and_smaller`) |
| 23 | `assets/environment/countryside/plants/grass_clump_dense.png` | `10,144` | `7,010` | `-3,134` | `6,936` | `6,936` | `+0` | `PASS` | `kept` (`pixel_identical_and_smaller`) |
| 24 | `assets/environment/countryside/props/stone_cluster_small.png` | `5,434` | `4,370` | `-1,064` | `3,672` | `3,672` | `+0` | `PASS` | `kept` (`pixel_identical_and_smaller`) |
| 25 | `assets/environment/countryside/trees/tree_birch_illustrated.png` | `117,527` | `84,420` | `-33,107` | `97,300` | `97,300` | `+0` | `PASS` | `kept` (`pixel_identical_and_smaller`) |
| 26 | `assets/environment/countryside/trees/tree_elm_illustrated.png` | `275,743` | `185,692` | `-90,051` | `209,642` | `209,642` | `+0` | `PASS` | `kept` (`pixel_identical_and_smaller`) |
| 27 | `assets/environment/countryside/trees/tree_oak_illustrated.png` | `278,111` | `196,586` | `-81,525` | `209,012` | `209,012` | `+0` | `PASS` | `kept` (`pixel_identical_and_smaller`) |
| 28 | `assets/environment/countryside/trees/tree_pine_illustrated.png` | `153,807` | `107,460` | `-46,347` | `119,808` | `119,808` | `+0` | `PASS` | `kept` (`pixel_identical_and_smaller`) |
| 29 | `assets/environment/parallax/countryside_hill_meadow_tex.png` | `436,042` | `278,018` | `-158,024` | `285,988` | `285,988` | `+0` | `PASS` | `kept` (`pixel_identical_and_smaller`) |
| 30 | `assets/environment/parallax/layer_02_mountains_illustrated.png` | `1,222,456` | `813,238` | `-409,218` | `861,446` | `861,446` | `+0` | `PASS` | `kept` (`pixel_identical_and_smaller`) |
| 31 | `assets/environment/parallax/layer_03_distant_hills.png` | `4,729` | `796` | `-3,933` | `854` | `854` | `+0` | `PASS` | `kept` (`pixel_identical_and_smaller`) |
| 32 | `assets/environment/parallax/layer_04_forest_silhouettes.png` | `4,169` | `1,984` | `-2,185` | `2,074` | `2,074` | `+0` | `PASS` | `kept` (`pixel_identical_and_smaller`) |
| 33 | `assets/environment/parallax/layer_05_midground_forest.png` | `4,500` | `576` | `-3,924` | `638` | `638` | `+0` | `PASS` | `kept` (`pixel_identical_and_smaller`) |
| 34 | `assets/environment/parallax/layer_06_foreground_scenery.png` | `6,703` | `2,442` | `-4,261` | `2,876` | `2,876` | `+0` | `PASS` | `kept` (`pixel_identical_and_smaller`) |
| 35 | `assets/environment/sky/sky_daylight_1920x1200.png` | `1,077,508` | `779,242` | `-298,266` | `889,112` | `889,112` | `+0` | `PASS` | `kept` (`pixel_identical_and_smaller`) |
| 36 | `assets/environment/survival/finish_line/finish_barricade_left.png` | `36,725` | `26,610` | `-10,115` | `27,946` | `27,946` | `+0` | `PASS` | `kept` (`pixel_identical_and_smaller`) |
| 37 | `assets/environment/survival/finish_line/finish_barricade_right.png` | `34,625` | `23,980` | `-10,645` | `25,384` | `25,384` | `+0` | `PASS` | `kept` (`pixel_identical_and_smaller`) |
| 38 | `assets/environment/survival/finish_line/finish_beacon.png` | `16,258` | `12,926` | `-3,332` | `13,584` | `13,584` | `+0` | `PASS` | `kept` (`pixel_identical_and_smaller`) |
| 39 | `assets/environment/survival/finish_line/finish_building_left.png` | `155,888` | `112,288` | `-43,600` | `116,152` | `116,152` | `+0` | `PASS` | `kept` (`pixel_identical_and_smaller`) |
| 40 | `assets/environment/survival/finish_line/finish_building_right.png` | `281,024` | `203,438` | `-77,586` | `206,216` | `206,216` | `+0` | `PASS` | `kept` (`pixel_identical_and_smaller`) |
| 41 | `assets/environment/survival/finish_line/finish_dead_tree.png` | `112,463` | `79,910` | `-32,553` | `83,016` | `83,016` | `+0` | `PASS` | `kept` (`pixel_identical_and_smaller`) |
| 42 | `assets/environment/survival/finish_line/finish_dust_burst.png` | `246,388` | `157,532` | `-88,856` | `186,996` | `186,996` | `+0` | `PASS` | `kept` (`pixel_identical_and_smaller`) |
| 43 | `assets/environment/survival/finish_line/finish_footing_left.png` | `28,476` | `19,588` | `-8,888` | `21,240` | `21,240` | `+0` | `PASS` | `kept` (`pixel_identical_and_smaller`) |
| 44 | `assets/environment/survival/finish_line/finish_footing_right.png` | `27,052` | `20,048` | `-7,004` | `20,396` | `20,396` | `+0` | `PASS` | `kept` (`pixel_identical_and_smaller`) |
| 45 | `assets/environment/survival/finish_line/finish_gate_left.png` | `126,455` | `93,218` | `-33,237` | `97,406` | `97,406` | `+0` | `PASS` | `kept` (`pixel_identical_and_smaller`) |
| 46 | `assets/environment/survival/finish_line/finish_gate_right.png` | `127,702` | `93,970` | `-33,732` | `97,874` | `97,874` | `+0` | `PASS` | `kept` (`pixel_identical_and_smaller`) |
| 47 | `assets/environment/survival/finish_line/finish_glow_beacon.png` | `26,938` | `13,186` | `-13,752` | `15,172` | `15,172` | `+0` | `PASS` | `kept` (`pixel_identical_and_smaller`) |
| 48 | `assets/environment/survival/finish_line/finish_glow_lamp.png` | `19,286` | `10,156` | `-9,130` | `11,262` | `11,262` | `+0` | `PASS` | `kept` (`pixel_identical_and_smaller`) |
| 49 | `assets/environment/survival/finish_line/finish_grass_01.png` | `7,351` | `5,354` | `-1,997` | `4,958` | `4,958` | `+0` | `PASS` | `kept` (`pixel_identical_and_smaller`) |
| 50 | `assets/environment/survival/finish_line/finish_ground.png` | `507,944` | `379,464` | `-128,480` | `384,950` | `384,950` | `+0` | `PASS` | `kept` (`pixel_identical_and_smaller`) |
| 51 | `assets/environment/survival/finish_line/finish_hazard_left.png` | `18,505` | `13,168` | `-5,337` | `14,892` | `14,892` | `+0` | `PASS` | `kept` (`pixel_identical_and_smaller`) |
| 52 | `assets/environment/survival/finish_line/finish_hazard_right.png` | `18,568` | `13,814` | `-4,754` | `14,220` | `14,220` | `+0` | `PASS` | `kept` (`pixel_identical_and_smaller`) |
| 53 | `assets/environment/survival/finish_line/finish_haze.png` | `101,564` | `50,912` | `-50,652` | `61,676` | `61,676` | `+0` | `PASS` | `kept` (`pixel_identical_and_smaller`) |
| 54 | `assets/environment/survival/finish_line/finish_lamp_left.png` | `10,012` | `7,800` | `-2,212` | `8,372` | `8,372` | `+0` | `PASS` | `kept` (`pixel_identical_and_smaller`) |
| 55 | `assets/environment/survival/finish_line/finish_lamp_right.png` | `10,057` | `7,794` | `-2,263` | `8,288` | `8,288` | `+0` | `PASS` | `kept` (`pixel_identical_and_smaller`) |
| 56 | `assets/environment/survival/finish_line/finish_rocks_02.png` | `5,229` | `3,728` | `-1,501` | `3,896` | `3,896` | `+0` | `PASS` | `kept` (`pixel_identical_and_smaller`) |
| 57 | `assets/environment/survival/finish_line/finish_rocks_left.png` | `14,155` | `9,612` | `-4,543` | `9,918` | `9,918` | `+0` | `PASS` | `kept` (`pixel_identical_and_smaller`) |
| 58 | `assets/environment/survival/finish_line/finish_rocks_right.png` | `20,529` | `14,282` | `-6,247` | `14,576` | `14,576` | `+0` | `PASS` | `kept` (`pixel_identical_and_smaller`) |
| 59 | `assets/environment/survival/finish_line/finish_sign.png` | `125,372` | `92,268` | `-33,104` | `95,178` | `95,178` | `+0` | `PASS` | `kept` (`pixel_identical_and_smaller`) |
| 60 | `assets/environment/survival/finish_line/finish_sign_bolts_brackets.png` | `12,676` | `8,498` | `-4,178` | `9,562` | `9,562` | `+0` | `PASS` | `kept` (`pixel_identical_and_smaller`) |
| 61 | `assets/environment/survival/finish_line/finish_sign_complete.png` | `187,950` | `141,406` | `-46,544` | `148,574` | `148,574` | `+0` | `PASS` | `kept` (`pixel_identical_and_smaller`) |
| 62 | `assets/environment/survival/finish_line/finish_sign_text.png` | `60,134` | `45,418` | `-14,716` | `56,316` | `56,316` | `+0` | `PASS` | `kept` (`pixel_identical_and_smaller`) |
| 63 | `assets/environment/survival/finish_line/finish_sky.png` | `1,474,160` | `1,075,276` | `-398,884` | `1,079,376` | `1,079,376` | `+0` | `PASS` | `kept` (`pixel_identical_and_smaller`) |
| 64 | `assets/environment/survival/finish_line/finish_skyline.png` | `20,171` | `10,240` | `-9,931` | `17,396` | `17,396` | `+0` | `PASS` | `kept` (`pixel_identical_and_smaller`) |
| 65 | `assets/environment/survival/finish_line/finish_sparks.png` | `160,764` | `122,886` | `-37,878` | `171,706` | `171,706` | `+0` | `PASS` | `kept` (`pixel_identical_and_smaller`) |
| 66 | `assets/environment/survival/finish_line/finish_sunburst.png` | `53,801` | `30,296` | `-23,505` | `33,260` | `33,260` | `+0` | `PASS` | `kept` (`pixel_identical_and_smaller`) |
| 67 | `assets/environment/survival/wasteland/environment/midground_totem_stump.png` | `15,582` | `7,754` | `-7,828` | `11,556` | `11,556` | `+0` | `PASS` | `kept` (`pixel_identical_and_smaller`) |
| 68 | `assets/environment/survival/wasteland/terrain/bones/bone_platform_01.png` | `6,512` | `3,562` | `-2,950` | `5,022` | `5,022` | `+0` | `PASS` | `kept` (`pixel_identical_and_smaller`) |
| 69 | `assets/environment/survival/wasteland/terrain/bones/bone_platform_02.png` | `4,518` | `2,700` | `-1,818` | `4,624` | `4,624` | `+0` | `PASS` | `kept` (`pixel_identical_and_smaller`) |
| 70 | `assets/environment/survival/wasteland/terrain/bones/desert_skull_rib_skeleton.png` | `8,034` | `5,560` | `-2,474` | `7,874` | `7,874` | `+0` | `PASS` | `kept` (`pixel_identical_and_smaller`) |
| 71 | `assets/environment/survival/wasteland/terrain/cracks/crack_overlay_64.png` | `5,408` | `2,966` | `-2,442` | `3,766` | `3,766` | `+0` | `PASS` | `kept` (`pixel_identical_and_smaller`) |
| 72 | `assets/environment/survival/wasteland/terrain/cracks/dusty_worn_patch_01.png` | `11,341` | `9,252` | `-2,089` | `9,924` | `9,924` | `+0` | `PASS` | `kept` (`pixel_identical_and_smaller`) |
| 73 | `assets/environment/survival/wasteland/terrain/cracks/dusty_worn_patch_02.png` | `8,576` | `6,862` | `-1,714` | `7,958` | `7,958` | `+0` | `PASS` | `kept` (`pixel_identical_and_smaller`) |
| 74 | `assets/environment/survival/wasteland/terrain/cracks/large_crack_cluster_01.png` | `6,386` | `2,832` | `-3,554` | `5,290` | `5,290` | `+0` | `PASS` | `kept` (`pixel_identical_and_smaller`) |
| 75 | `assets/environment/survival/wasteland/terrain/landmarks/caravan_wreck.png` | `117,097` | `66,702` | `-50,395` | `80,614` | `80,614` | `+0` | `PASS` | `kept` (`pixel_identical_and_smaller`) |
| 76 | `assets/environment/survival/wasteland/terrain/landmarks/half_buried_vehicle_wreck.png` | `7,435` | `4,010` | `-3,425` | `6,050` | `6,050` | `+0` | `PASS` | `kept` (`pixel_identical_and_smaller`) |
| 77 | `assets/environment/survival/wasteland/terrain/layers/lower_dark_bedrock.png` | `30,843` | `14,120` | `-16,723` | `14,040` | `14,040` | `+0` | `PASS` | `kept` (`pixel_identical_and_smaller`) |
| 78 | `assets/environment/survival/wasteland/terrain/layers/middle_reddish_earth.png` | `44,440` | `20,318` | `-24,122` | `20,230` | `20,230` | `+0` | `PASS` | `kept` (`pixel_identical_and_smaller`) |
| 79 | `assets/environment/survival/wasteland/terrain/layers/surface_crust.png` | `81,129` | `46,998` | `-34,131` | `48,956` | `48,956` | `+0` | `PASS` | `kept` (`pixel_identical_and_smaller`) |
| 80 | `assets/environment/survival/wasteland/terrain/layers/upper_compacted_soil.png` | `58,368` | `26,690` | `-31,678` | `26,950` | `26,950` | `+0` | `PASS` | `kept` (`pixel_identical_and_smaller`) |
| 81 | `assets/environment/survival/wasteland/terrain/rocks/slab_ledge_23.png` | `84,372` | `58,698` | `-25,674` | `60,736` | `60,736` | `+0` | `PASS` | `kept` (`pixel_identical_and_smaller`) |
| 82 | `assets/environment/survival/wasteland/terrain/rocks/slab_ledge_24.png` | `75,211` | `51,188` | `-24,023` | `53,974` | `53,974` | `+0` | `PASS` | `kept` (`pixel_identical_and_smaller`) |
| 83 | `assets/environment/survival/wasteland/terrain/rocks/slab_ledge_25.png` | `85,543` | `56,398` | `-29,145` | `61,690` | `61,690` | `+0` | `PASS` | `kept` (`pixel_identical_and_smaller`) |
| 84 | `assets/environment/survival/wasteland/terrain/rocks/slab_ledge_26.png` | `76,472` | `50,970` | `-25,502` | `54,754` | `54,754` | `+0` | `PASS` | `kept` (`pixel_identical_and_smaller`) |
| 85 | `assets/environment/survival/wasteland/terrain/rubble/broken_concrete_chunk_01.png` | `4,323` | `2,268` | `-2,055` | `4,236` | `4,236` | `+0` | `PASS` | `kept` (`pixel_identical_and_smaller`) |
| 86 | `assets/environment/survival/wasteland/terrain/rubble/broken_slab_01.png` | `4,904` | `2,870` | `-2,034` | `4,882` | `4,882` | `+0` | `PASS` | `kept` (`pixel_identical_and_smaller`) |
| 87 | `assets/environment/survival/wasteland/terrain/rubble/buried_skull_01.png` | `6,229` | `2,956` | `-3,273` | `4,276` | `4,276` | `+0` | `PASS` | `kept` (`pixel_identical_and_smaller`) |
| 88 | `assets/environment/survival/wasteland/terrain/rubble/pipe_debris_01.png` | `4,197` | `2,444` | `-1,753` | `4,016` | `4,016` | `+0` | `PASS` | `kept` (`pixel_identical_and_smaller`) |
| 89 | `assets/environment/survival/wasteland/terrain/rubble/pipe_debris_02.png` | `5,995` | `2,792` | `-3,203` | `3,882` | `3,882` | `+0` | `PASS` | `kept` (`pixel_identical_and_smaller`) |
| 90 | `assets/environment/survival/wasteland/terrain/shadows/contact_shadow_03.png` | `5,811` | `3,938` | `-1,873` | `5,336` | `5,336` | `+0` | `PASS` | `kept` (`pixel_identical_and_smaller`) |
| 91 | `assets/environment/survival/wasteland/terrain/underground/embedded_stones_soil.png` | `4,929` | `2,724` | `-2,205` | `5,172` | `5,172` | `+0` | `PASS` | `kept` (`pixel_identical_and_smaller`) |
| 92 | `assets/environment/survival/wasteland/terrain/vegetation/dead_bush_01.png` | `8,132` | `4,380` | `-3,752` | `7,080` | `7,080` | `+0` | `PASS` | `kept` (`pixel_identical_and_smaller`) |
| 93 | `assets/environment/survival/wasteland/terrain/vegetation/dead_tree_stump_01.png` | `21,126` | `14,308` | `-6,818` | `20,608` | `20,608` | `+0` | `PASS` | `kept` (`pixel_identical_and_smaller`) |
| 94 | `assets/environment/survival/wasteland/terrain/vegetation/dry_dead_branches_01.png` | `10,018` | `3,426` | `-6,592` | `7,630` | `7,630` | `+0` | `PASS` | `kept` (`pixel_identical_and_smaller`) |
| 95 | `assets/environment/survival/wasteland/terrain/vegetation/dry_dead_branches_02.png` | `14,259` | `5,026` | `-9,233` | `10,634` | `10,634` | `+0` | `PASS` | `kept` (`pixel_identical_and_smaller`) |
| 96 | `assets/environment/survival/wasteland/terrain/vegetation/dry_dead_branches_03.png` | `11,979` | `4,120` | `-7,859` | `8,772` | `8,772` | `+0` | `PASS` | `kept` (`pixel_identical_and_smaller`) |
| 97 | `assets/environment/survival/wasteland/terrain/vegetation/dry_grass_tuft.png` | `4,639` | `2,554` | `-2,085` | `3,788` | `3,788` | `+0` | `PASS` | `kept` (`pixel_identical_and_smaller`) |
| 98 | `assets/environments/heaven/architecture/heaven_arch_stained_glass_v2.png` | `188,286` | `129,196` | `-59,090` | `136,026` | `136,026` | `+0` | `PASS` | `kept` (`pixel_identical_and_smaller`) |
| 99 | `assets/environments/heaven/architecture/heaven_column_corinthian_gold.png` | `124,710` | `88,266` | `-36,444` | `96,050` | `96,050` | `+0` | `PASS` | `kept` (`pixel_identical_and_smaller`) |
| 100 | `assets/environments/heaven/architecture/heaven_floating_island_left_v2.png` | `187,766` | `132,232` | `-55,534` | `142,988` | `142,988` | `+0` | `PASS` | `kept` (`pixel_identical_and_smaller`) |
| 101 | `assets/environments/heaven/architecture/heaven_floating_island_right_v2.png` | `233,176` | `165,376` | `-67,800` | `175,996` | `175,996` | `+0` | `PASS` | `kept` (`pixel_identical_and_smaller`) |
| 102 | `assets/environments/heaven/architecture/heaven_golden_archway.png` | `145,494` | `87,400` | `-58,094` | `93,926` | `93,926` | `+0` | `PASS` | `kept` (`pixel_identical_and_smaller`) |
| 103 | `assets/environments/heaven/architecture/heaven_golden_archway_front.png` | `69,959` | `55,276` | `-14,683` | `72,714` | `72,714` | `+0` | `PASS` | `kept` (`pixel_identical_and_smaller`) |
| 104 | `assets/environments/heaven/architecture/heaven_grand_palace_v2.png` | `502,129` | `318,456` | `-183,673` | `345,380` | `345,380` | `+0` | `PASS` | `kept` (`pixel_identical_and_smaller`) |
| 105 | `assets/environments/heaven/architecture/heaven_marble_deck_inlaid.png` | `17,085` | `7,072` | `-10,013` | `7,454` | `7,454` | `+0` | `PASS` | `kept` (`pixel_identical_and_smaller`) |
| 106 | `assets/environments/heaven/architecture/heaven_palace_column.png` | `124,876` | `88,498` | `-36,378` | `96,624` | `96,624` | `+0` | `PASS` | `kept` (`pixel_identical_and_smaller`) |
| 107 | `assets/environments/heaven/architecture/heaven_viaduct_arch_v2.png` | `21,567` | `14,760` | `-6,807` | `14,484` | `14,484` | `+0` | `PASS` | `kept` (`pixel_identical_and_smaller`) |
| 108 | `assets/environments/heaven/decorations/celestial_garden_bed_v2.png` | `174,662` | `123,132` | `-51,530` | `133,916` | `133,916` | `+0` | `PASS` | `kept` (`pixel_identical_and_smaller`) |
| 109 | `assets/environments/heaven/decorations/celestial_planter_urn_v2.png` | `76,898` | `54,198` | `-22,700` | `60,092` | `60,092` | `+0` | `PASS` | `kept` (`pixel_identical_and_smaller`) |
| 110 | `assets/environments/heaven/decorations/heaven_angel_statue.png` | `151,963` | `83,594` | `-68,369` | `105,328` | `105,328` | `+0` | `PASS` | `kept` (`pixel_identical_and_smaller`) |
| 111 | `assets/environments/heaven/sky/puffy_sky_blue_01.png` | `11,192` | `1,742` | `-9,450` | `1,882` | `1,882` | `+0` | `PASS` | `kept` (`pixel_identical_and_smaller`) |
| 112 | `assets/environments/heaven/vfx/clouds/heaven_transition_cloud_far.png` | `75,677` | `46,176` | `-29,501` | `59,726` | `59,726` | `+0` | `PASS` | `kept` (`pixel_identical_and_smaller`) |
| 113 | `assets/environments/heaven/vfx/clouds/heaven_transition_cloud_mid.png` | `82,574` | `51,150` | `-31,424` | `64,154` | `64,154` | `+0` | `PASS` | `kept` (`pixel_identical_and_smaller`) |
| 114 | `assets/environments/heaven/vfx/clouds/heaven_transition_cloud_near.png` | `70,389` | `41,304` | `-29,085` | `61,818` | `61,818` | `+0` | `PASS` | `kept` (`pixel_identical_and_smaller`) |
| 115 | `assets/environments/heaven/vfx/clouds/white_puff_01_celestial.png` | `42,671` | `23,428` | `-19,243` | `30,316` | `30,316` | `+0` | `PASS` | `kept` (`pixel_identical_and_smaller`) |
| 116 | `assets/environments/heaven/vfx/clouds/white_puff_06.png` | `115,594` | `75,322` | `-40,272` | `86,434` | `86,434` | `+0` | `PASS` | `kept` (`pixel_identical_and_smaller`) |
| 117 | `assets/environments/heaven/vfx/clouds/white_puff_06_celestial.png` | `43,601` | `23,266` | `-20,335` | `30,786` | `30,786` | `+0` | `PASS` | `kept` (`pixel_identical_and_smaller`) |
| 118 | `assets/environments/heaven/vfx/clouds/white_puff_08_celestial.png` | `49,112` | `26,196` | `-22,916` | `34,994` | `34,994` | `+0` | `PASS` | `kept` (`pixel_identical_and_smaller`) |
| 119 | `assets/environments/heaven/vfx/clouds/white_puff_15_celestial.png` | `45,671` | `24,652` | `-21,019` | `32,932` | `32,932` | `+0` | `PASS` | `kept` (`pixel_identical_and_smaller`) |
| 120 | `assets/environments/heaven/vfx/clouds/white_puff_18.png` | `118,222` | `78,068` | `-40,154` | `91,098` | `91,098` | `+0` | `PASS` | `kept` (`pixel_identical_and_smaller`) |
| 121 | `assets/environments/heaven/vfx/clouds/white_puff_18_celestial.png` | `44,647` | `24,440` | `-20,207` | `32,748` | `32,748` | `+0` | `PASS` | `kept` (`pixel_identical_and_smaller`) |
| 122 | `assets/environments/heaven/vfx/clouds/white_puff_22.png` | `130,412` | `86,220` | `-44,192` | `100,566` | `100,566` | `+0` | `PASS` | `kept` (`pixel_identical_and_smaller`) |
| 123 | `assets/environments/heaven/vfx/clouds/white_puff_22_celestial.png` | `52,500` | `28,968` | `-23,532` | `37,886` | `37,886` | `+0` | `PASS` | `kept` (`pixel_identical_and_smaller`) |
| 124 | `assets/environments/heaven/vfx/light_masks/cone_composed_a.png` | `20,906` | `11,860` | `-9,046` | `12,956` | `12,956` | `+0` | `PASS` | `kept` (`pixel_identical_and_smaller`) |
| 125 | `assets/environments/heaven/vfx/particles/light_01.png` | `65,198` | `32,176` | `-33,022` | `41,544` | `41,544` | `+0` | `PASS` | `kept` (`pixel_identical_and_smaller`) |
| 126 | `assets/environments/hell/architecture/banners/hell_skull_banner_left.png` | `41,289` | `33,176` | `-8,113` | `34,694` | `34,694` | `+0` | `PASS` | `kept` (`pixel_identical_and_smaller`) |
| 127 | `assets/environments/hell/architecture/banners/hell_skull_banner_right.png` | `38,289` | `30,430` | `-7,859` | `31,596` | `31,596` | `+0` | `PASS` | `kept` (`pixel_identical_and_smaller`) |
| 128 | `assets/environments/hell/architecture/cages/hell_hanging_cage_skeleton.png` | `21,534` | `16,996` | `-4,538` | `17,458` | `17,458` | `+0` | `PASS` | `kept` (`pixel_identical_and_smaller`) |
| 129 | `assets/environments/hell/architecture/chains/hell_cavern_ceiling_chains.png` | `548,273` | `445,094` | `-103,179` | `448,672` | `448,672` | `+0` | `PASS` | `kept` (`pixel_identical_and_smaller`) |
| 130 | `assets/environments/hell/architecture/hell_bridge/hell_volcanic_bridge_arch_v2.png` | `87,469` | `54,782` | `-32,687` | `64,916` | `64,916` | `+0` | `PASS` | `kept` (`pixel_identical_and_smaller`) |
| 131 | `assets/environments/hell/architecture/hell_bridge/stone_bridge_masonry.png` | `169,501` | `141,756` | `-27,745` | `157,048` | `157,048` | `+0` | `PASS` | `kept` (`pixel_identical_and_smaller`) |
| 132 | `assets/environments/hell/architecture/stone_terrain/hell_molten_edge_v2.png` | `12,287` | `9,618` | `-2,669` | `12,698` | `12,698` | `+0` | `PASS` | `kept` (`pixel_identical_and_smaller`) |
| 133 | `assets/environments/hell/architecture/stone_terrain/hell_volcanic_brick_surface.png` | `66,320` | `44,162` | `-22,158` | `47,366` | `47,366` | `+0` | `PASS` | `kept` (`pixel_identical_and_smaller`) |
| 134 | `assets/environments/hell/background/blood_moon/hell_blood_moon.png` | `55,828` | `44,914` | `-10,914` | `45,612` | `45,612` | `+0` | `PASS` | `kept` (`pixel_identical_and_smaller`) |
| 135 | `assets/environments/hell/background/distant_mountains/hell_volcanic_ridges_left.png` | `300,931` | `229,170` | `-71,761` | `243,218` | `243,218` | `+0` | `PASS` | `kept` (`pixel_identical_and_smaller`) |
| 136 | `assets/environments/hell/background/distant_mountains/hell_volcanic_ridges_right.png` | `256,330` | `195,758` | `-60,572` | `203,996` | `203,996` | `+0` | `PASS` | `kept` (`pixel_identical_and_smaller`) |
| 137 | `assets/environments/hell/background/fortress/hell_giant_demon_fortress.png` | `283,457` | `224,134` | `-59,323` | `227,450` | `227,450` | `+0` | `PASS` | `kept` (`pixel_identical_and_smaller`) |
| 138 | `assets/environments/hell/background/sky/hell_sky_crimson_panorama.png` | `1,479,892` | `1,126,782` | `-353,110` | `1,160,494` | `1,160,494` | `+0` | `PASS` | `kept` (`pixel_identical_and_smaller`) |
| 139 | `assets/environments/hell/foreground/skulls/skulls_cluster_prop.png` | `110,163` | `68,828` | `-41,335` | `74,830` | `74,830` | `+0` | `PASS` | `kept` (`pixel_identical_and_smaller`) |
| 140 | `assets/environments/hell/midground/lavafalls/hell_lavafall_cascade_left.png` | `54,831` | `42,732` | `-12,099` | `44,618` | `44,618` | `+0` | `PASS` | `kept` (`pixel_identical_and_smaller`) |
| 141 | `assets/environments/hell/midground/lavafalls/hell_lavafall_cascade_right.png` | `53,726` | `42,492` | `-11,234` | `43,474` | `43,474` | `+0` | `PASS` | `kept` (`pixel_identical_and_smaller`) |
| 142 | `assets/environments/hell/vfx/lava/foreground_lava_river.png` | `60,441` | `32,758` | `-27,683` | `37,356` | `37,356` | `+0` | `PASS` | `kept` (`pixel_identical_and_smaller`) |
| 143 | `assets/environments/hell/vfx/lava/hell_exit_lava_body_v2.png` | `345,001` | `241,282` | `-103,719` | `299,722` | `299,722` | `+0` | `PASS` | `kept` (`pixel_identical_and_smaller`) |
| 144 | `assets/environments/hell/vfx/particles/floating_ember_orb.png` | `50,634` | `25,092` | `-25,542` | `29,528` | `29,528` | `+0` | `PASS` | `kept` (`pixel_identical_and_smaller`) |
| 145 | `assets/environments/hell/vfx/particles/subterranean_magma_glow_mask.png` | `42,778` | `21,796` | `-20,982` | `31,342` | `31,342` | `+0` | `PASS` | `kept` (`pixel_identical_and_smaller`) |
| 146 | `assets/environments/hell/vfx/particles/volcanic_cinder_spark_01.png` | `82,487` | `44,484` | `-38,003` | `58,700` | `58,700` | `+0` | `PASS` | `kept` (`pixel_identical_and_smaller`) |
| 147 | `assets/environments/portals/heaven_portal_arch.png` | `64,101` | `40,406` | `-23,695` | `48,718` | `48,718` | `+0` | `PASS` | `kept` (`pixel_identical_and_smaller`) |
| 148 | `assets/environments/portals/heaven_portal_vortex.png` | `70,105` | `44,718` | `-25,387` | `47,932` | `47,932` | `+0` | `PASS` | `kept` (`pixel_identical_and_smaller`) |
| 149 | `assets/environments/portals/hell_portal_arch.png` | `4,546` | `1,950` | `-2,596` | `2,254` | `2,254` | `+0` | `PASS` | `kept` (`pixel_identical_and_smaller`) |
| 150 | `assets/environments/portals/hell_portal_vortex.png` | `29,913` | `15,700` | `-14,213` | `18,648` | `18,648` | `+0` | `PASS` | `kept` (`pixel_identical_and_smaller`) |
| 151 | `assets/environments/portals/portal_glow_soft.png` | `32,499` | `16,136` | `-16,363` | `21,044` | `21,044` | `+0` | `PASS` | `kept` (`pixel_identical_and_smaller`) |
| 152 | `assets/environments/portals/return_portal_arch.png` | `105,014` | `74,392` | `-30,622` | `84,084` | `84,084` | `+0` | `PASS` | `kept` (`pixel_identical_and_smaller`) |
| 153 | `assets/environments/portals/return_portal_vortex.png` | `41,904` | `25,406` | `-16,498` | `30,412` | `30,412` | `+0` | `PASS` | `kept` (`pixel_identical_and_smaller`) |
| 154 | `assets/modes/survival/abandoned_city/foreground/survival_city_car_wreck_bg.png` | `70,879` | `51,990` | `-18,889` | `52,906` | `52,906` | `+0` | `PASS` | `kept` (`pixel_identical_and_smaller`) |
| 155 | `assets/modes/survival/abandoned_city/sky/survival_city_cloud_01.png` | `42,351` | `28,312` | `-14,039` | `32,646` | `32,646` | `+0` | `PASS` | `kept` (`pixel_identical_and_smaller`) |
| 156 | `assets/modes/survival/abandoned_city/sky/survival_city_cloud_02.png` | `42,234` | `29,840` | `-12,394` | `33,192` | `33,192` | `+0` | `PASS` | `kept` (`pixel_identical_and_smaller`) |
| 157 | `assets/modes/survival/abandoned_city/sky/survival_city_cloud_03.png` | `37,135` | `25,216` | `-11,919` | `28,938` | `28,938` | `+0` | `PASS` | `kept` (`pixel_identical_and_smaller`) |
| 158 | `assets/modes/survival/abandoned_city/sky/survival_city_cloud_wisp_02.png` | `9,909` | `6,062` | `-3,847` | `8,290` | `8,290` | `+0` | `PASS` | `kept` (`pixel_identical_and_smaller`) |
| 159 | `assets/modes/survival/abandoned_city/sky/survival_city_haze.png` | `44,440` | `21,978` | `-22,462` | `27,200` | `27,200` | `+0` | `PASS` | `kept` (`pixel_identical_and_smaller`) |
| 160 | `assets/modes/survival/abandoned_city/sky/survival_city_sky_gradient.png` | `2,110,052` | `1,548,740` | `-561,312` | `1,795,994` | `1,795,994` | `+0` | `PASS` | `kept` (`pixel_identical_and_smaller`) |
| 161 | `assets/modes/survival/abandoned_city/sky/survival_city_sunbeams.png` | `82,866` | `43,268` | `-39,598` | `51,098` | `51,098` | `+0` | `PASS` | `kept` (`pixel_identical_and_smaller`) |
| 162 | `assets/modes/survival/abandoned_city/skyline/survival_city_ruin_tower_01.png` | `180,935` | `114,404` | `-66,531` | `124,962` | `124,962` | `+0` | `PASS` | `kept` (`pixel_identical_and_smaller`) |
| 163 | `assets/modes/survival/abandoned_city/skyline/survival_city_ruin_tower_02.png` | `120,254` | `77,786` | `-42,468` | `83,096` | `83,096` | `+0` | `PASS` | `kept` (`pixel_identical_and_smaller`) |
| 164 | `assets/modes/survival/abandoned_city/skyline/survival_city_ruin_tower_03.png` | `140,135` | `89,362` | `-50,773` | `97,184` | `97,184` | `+0` | `PASS` | `kept` (`pixel_identical_and_smaller`) |
| 165 | `assets/modes/survival/abandoned_city/skyline/survival_city_skyline_mid.png` | `1,915,183` | `1,321,448` | `-593,735` | `1,301,204` | `1,301,204` | `+0` | `PASS` | `kept` (`pixel_identical_and_smaller`) |
| 166 | `assets/modes/survival/abandoned_city/terrain/survival_city_contact_shadow_02.png` | `4,242` | `2,820` | `-1,422` | `4,002` | `4,002` | `+0` | `PASS` | `kept` (`pixel_identical_and_smaller`) |
| 167 | `assets/modes/survival/abandoned_city/terrain/survival_city_wall_brick_patch_01.png` | `59,323` | `53,460` | `-5,863` | `56,980` | `56,980` | `+0` | `PASS` | `kept` (`pixel_identical_and_smaller`) |
| 168 | `assets/modes/survival/abandoned_city/terrain/survival_city_wall_brick_patch_02.png` | `47,920` | `42,422` | `-5,498` | `45,346` | `45,346` | `+0` | `PASS` | `kept` (`pixel_identical_and_smaller`) |
| 169 | `assets/modes/survival/abandoned_city/terrain/survival_city_wall_crack_01.png` | `5,285` | `2,222` | `-3,063` | `4,266` | `4,266` | `+0` | `PASS` | `kept` (`pixel_identical_and_smaller`) |
| 170 | `assets/modes/survival/abandoned_city/terrain/survival_city_wall_crack_02.png` | `4,453` | `1,972` | `-2,481` | `3,652` | `3,652` | `+0` | `PASS` | `kept` (`pixel_identical_and_smaller`) |
| 171 | `assets/modes/survival/abandoned_city/terrain/survival_city_wall_crack_03.png` | `5,471` | `2,136` | `-3,335` | `4,276` | `4,276` | `+0` | `PASS` | `kept` (`pixel_identical_and_smaller`) |
| 172 | `assets/modes/survival/abandoned_city/terrain/survival_city_wall_mixed_masonry.png` | `452,453` | `357,012` | `-95,441` | `360,106` | `360,106` | `+0` | `PASS` | `kept` (`pixel_identical_and_smaller`) |
| 173 | `assets/modes/survival/abandoned_city/terrain/survival_city_wall_soil_base.png` | `494,791` | `345,592` | `-149,199` | `350,124` | `350,124` | `+0` | `PASS` | `kept` (`pixel_identical_and_smaller`) |
| 174 | `assets/modes/survival/abandoned_city/terrain/survival_city_wall_transition_brick_soil.png` | `56,925` | `35,288` | `-21,637` | `37,840` | `37,840` | `+0` | `PASS` | `kept` (`pixel_identical_and_smaller`) |
| 175 | `assets/modes/survival/abandoned_city/terrain/survival_city_wall_transition_concrete_brick.png` | `54,482` | `34,088` | `-20,394` | `36,932` | `36,932` | `+0` | `PASS` | `kept` (`pixel_identical_and_smaller`) |
| 176 | `assets/modes/survival/abandoned_city_v2/debris/prop_12.png` | `99,331` | `68,242` | `-31,089` | `69,938` | `69,938` | `+0` | `PASS` | `kept` (`pixel_identical_and_smaller`) |
| 177 | `assets/modes/survival/abandoned_city_v2/debris/prop_13.png` | `80,591` | `55,992` | `-24,599` | `57,090` | `57,090` | `+0` | `PASS` | `kept` (`pixel_identical_and_smaller`) |
| 178 | `assets/modes/survival/abandoned_city_v2/debris/prop_14.png` | `140,191` | `102,106` | `-38,085` | `105,676` | `105,676` | `+0` | `PASS` | `kept` (`pixel_identical_and_smaller`) |
| 179 | `assets/modes/survival/abandoned_city_v2/debris/prop_15.png` | `130,544` | `94,148` | `-36,396` | `96,874` | `96,874` | `+0` | `PASS` | `kept` (`pixel_identical_and_smaller`) |
| 180 | `assets/modes/survival/abandoned_city_v2/debris/prop_16.png` | `100,482` | `70,126` | `-30,356` | `71,558` | `71,558` | `+0` | `PASS` | `kept` (`pixel_identical_and_smaller`) |
| 181 | `assets/modes/survival/abandoned_city_v2/debris/prop_17.png` | `79,590` | `55,750` | `-23,840` | `56,104` | `56,104` | `+0` | `PASS` | `kept` (`pixel_identical_and_smaller`) |
| 182 | `assets/modes/survival/abandoned_city_v2/debris/prop_18.png` | `177,123` | `121,950` | `-55,173` | `128,472` | `128,472` | `+0` | `PASS` | `kept` (`pixel_identical_and_smaller`) |
| 183 | `assets/modes/survival/abandoned_city_v2/debris/prop_19.png` | `106,595` | `77,372` | `-29,223` | `80,902` | `80,902` | `+0` | `PASS` | `kept` (`pixel_identical_and_smaller`) |
| 184 | `assets/modes/survival/abandoned_city_v2/debris/prop_20.png` | `121,193` | `83,230` | `-37,963` | `86,096` | `86,096` | `+0` | `PASS` | `kept` (`pixel_identical_and_smaller`) |
| 185 | `assets/modes/survival/abandoned_city_v2/debris/prop_21.png` | `110,233` | `74,436` | `-35,797` | `77,420` | `77,420` | `+0` | `PASS` | `kept` (`pixel_identical_and_smaller`) |
| 186 | `assets/modes/survival/abandoned_city_v2/debris/prop_22.png` | `124,747` | `89,322` | `-35,425` | `90,446` | `90,446` | `+0` | `PASS` | `kept` (`pixel_identical_and_smaller`) |
| 187 | `assets/modes/survival/abandoned_city_v2/debris/prop_23.png` | `94,536` | `61,478` | `-33,058` | `61,796` | `61,796` | `+0` | `PASS` | `kept` (`pixel_identical_and_smaller`) |
| 188 | `assets/modes/survival/abandoned_city_v2/debris/prop_25.png` | `142,827` | `94,300` | `-48,527` | `98,146` | `98,146` | `+0` | `PASS` | `kept` (`pixel_identical_and_smaller`) |
| 189 | `assets/modes/survival/abandoned_city_v2/debris/prop_26.png` | `100,523` | `67,766` | `-32,757` | `68,960` | `68,960` | `+0` | `PASS` | `kept` (`pixel_identical_and_smaller`) |
| 190 | `assets/modes/survival/abandoned_city_v2/debris/prop_27.png` | `102,787` | `71,292` | `-31,495` | `72,038` | `72,038` | `+0` | `PASS` | `kept` (`pixel_identical_and_smaller`) |
| 191 | `assets/modes/survival/abandoned_city_v2/debris/prop_28.png` | `164,518` | `109,738` | `-54,780` | `111,688` | `111,688` | `+0` | `PASS` | `kept` (`pixel_identical_and_smaller`) |
| 192 | `assets/modes/survival/abandoned_city_v2/fences/prop_07.png` | `314,555` | `203,464` | `-111,091` | `204,274` | `204,274` | `+0` | `PASS` | `kept` (`pixel_identical_and_smaller`) |
| 193 | `assets/modes/survival/abandoned_city_v2/fences/prop_08.png` | `340,182` | `232,304` | `-107,878` | `220,514` | `220,514` | `+0` | `PASS` | `kept` (`pixel_identical_and_smaller`) |
| 194 | `assets/modes/survival/abandoned_city_v2/fences/prop_09.png` | `133,812` | `86,326` | `-47,486` | `87,562` | `87,562` | `+0` | `PASS` | `kept` (`pixel_identical_and_smaller`) |
| 195 | `assets/modes/survival/abandoned_city_v2/fences/prop_10.png` | `128,571` | `83,052` | `-45,519` | `85,018` | `85,018` | `+0` | `PASS` | `kept` (`pixel_identical_and_smaller`) |
| 196 | `assets/modes/survival/abandoned_city_v2/fences/prop_11.png` | `82,372` | `55,666` | `-26,706` | `58,674` | `58,674` | `+0` | `PASS` | `kept` (`pixel_identical_and_smaller`) |
| 197 | `assets/modes/survival/abandoned_city_v2/landmarks/bridge_deck_broken.png` | `494,460` | `351,822` | `-142,638` | `349,716` | `349,716` | `+0` | `PASS` | `kept` (`pixel_identical_and_smaller`) |
| 198 | `assets/modes/survival/abandoned_city_v2/landmarks/bridge_elevated_full.png` | `2,232,560` | `1,602,126` | `-630,434` | `1,592,426` | `1,592,426` | `+0` | `PASS` | `kept` (`pixel_identical_and_smaller`) |
| 199 | `assets/modes/survival/abandoned_city_v2/landmarks/bridge_pillar_broken.png` | `139,037` | `99,106` | `-39,931` | `101,254` | `101,254` | `+0` | `PASS` | `kept` (`pixel_identical_and_smaller`) |
| 200 | `assets/modes/survival/abandoned_city_v2/landmarks/bridge_pillar_tall.png` | `167,309` | `122,724` | `-44,585` | `122,708` | `122,708` | `+0` | `PASS` | `kept` (`pixel_identical_and_smaller`) |
| 201 | `assets/modes/survival/abandoned_city_v2/landmarks/water_tower.png` | `1,553,861` | `1,143,078` | `-410,783` | `1,143,918` | `1,143,918` | `+0` | `PASS` | `kept` (`pixel_identical_and_smaller`) |
| 202 | `assets/modes/survival/abandoned_city_v2/skyline/ruined_skyline.png` | `1,849,867` | `1,437,532` | `-412,335` | `1,431,834` | `1,431,834` | `+0` | `PASS` | `kept` (`pixel_identical_and_smaller`) |
| 203 | `assets/modes/survival/abandoned_city_v2/terrain/road_crust_tile.png` | `163,606` | `115,078` | `-48,528` | `118,380` | `118,380` | `+0` | `PASS` | `kept` (`pixel_identical_and_smaller`) |
| 204 | `assets/modes/survival/abandoned_city_v2/terrain/wall_brick_tile.png` | `222,495` | `160,068` | `-62,427` | `168,464` | `168,464` | `+0` | `PASS` | `kept` (`pixel_identical_and_smaller`) |
| 205 | `assets/modes/survival/abandoned_city_v2/terrain/wall_concrete_tile.png` | `276,865` | `202,818` | `-74,047` | `199,130` | `199,130` | `+0` | `PASS` | `kept` (`pixel_identical_and_smaller`) |
| 206 | `assets/modes/survival/abandoned_city_v2/vegetation/veg_00.png` | `772,126` | `564,228` | `-207,898` | `583,918` | `583,918` | `+0` | `PASS` | `kept` (`pixel_identical_and_smaller`) |
| 207 | `assets/modes/survival/abandoned_city_v2/vegetation/veg_01.png` | `615,768` | `465,830` | `-149,938` | `470,750` | `470,750` | `+0` | `PASS` | `kept` (`pixel_identical_and_smaller`) |
| 208 | `assets/modes/survival/abandoned_city_v2/vegetation/veg_02.png` | `192,662` | `139,848` | `-52,814` | `146,082` | `146,082` | `+0` | `PASS` | `kept` (`pixel_identical_and_smaller`) |
| 209 | `assets/modes/survival/abandoned_city_v2/vegetation/veg_03.png` | `248,959` | `183,978` | `-64,981` | `189,664` | `189,664` | `+0` | `PASS` | `kept` (`pixel_identical_and_smaller`) |
| 210 | `assets/modes/survival/abandoned_city_v2/vegetation/veg_04.png` | `148,511` | `113,560` | `-34,951` | `114,572` | `114,572` | `+0` | `PASS` | `kept` (`pixel_identical_and_smaller`) |
| 211 | `assets/modes/survival/abandoned_city_v2/vegetation/veg_05.png` | `380,893` | `284,600` | `-96,293` | `291,830` | `291,830` | `+0` | `PASS` | `kept` (`pixel_identical_and_smaller`) |
| 212 | `assets/modes/survival/abandoned_city_v2/vegetation/veg_06.png` | `197,052` | `143,136` | `-53,916` | `148,062` | `148,062` | `+0` | `PASS` | `kept` (`pixel_identical_and_smaller`) |
| 213 | `assets/modes/survival/abandoned_city_v2/vegetation/veg_10.png` | `304,955` | `228,470` | `-76,485` | `234,096` | `234,096` | `+0` | `PASS` | `kept` (`pixel_identical_and_smaller`) |
| 214 | `assets/modes/survival/abandoned_city_v2/vegetation/veg_12.png` | `258,837` | `189,048` | `-69,789` | `199,190` | `199,190` | `+0` | `PASS` | `kept` (`pixel_identical_and_smaller`) |
| 215 | `assets/modes/survival/abandoned_city_v2/vegetation/veg_13.png` | `254,797` | `188,316` | `-66,481` | `194,154` | `194,154` | `+0` | `PASS` | `kept` (`pixel_identical_and_smaller`) |
| 216 | `assets/modes/survival/abandoned_city_v2/vegetation/veg_14.png` | `136,037` | `101,818` | `-34,219` | `105,714` | `105,714` | `+0` | `PASS` | `kept` (`pixel_identical_and_smaller`) |
| 217 | `assets/modes/survival/abandoned_city_v2/vegetation/veg_15.png` | `110,779` | `82,796` | `-27,983` | `85,356` | `85,356` | `+0` | `PASS` | `kept` (`pixel_identical_and_smaller`) |
| 218 | `assets/modes/survival/abandoned_city_v2/vegetation/veg_16.png` | `85,692` | `64,964` | `-20,728` | `67,658` | `67,658` | `+0` | `PASS` | `kept` (`pixel_identical_and_smaller`) |
| 219 | `assets/modes/survival/abandoned_city_v2/vegetation/veg_17.png` | `173,110` | `132,522` | `-40,588` | `138,122` | `138,122` | `+0` | `PASS` | `kept` (`pixel_identical_and_smaller`) |
| 220 | `assets/modes/survival/abandoned_city_v2/vegetation/veg_21.png` | `284,455` | `211,798` | `-72,657` | `219,626` | `219,626` | `+0` | `PASS` | `kept` (`pixel_identical_and_smaller`) |
| 221 | `assets/modes/survival/abandoned_city_v2/vegetation/veg_22.png` | `266,115` | `196,598` | `-69,517` | `205,420` | `205,420` | `+0` | `PASS` | `kept` (`pixel_identical_and_smaller`) |
| 222 | `assets/modes/survival/abandoned_city_v2/vegetation/veg_24.png` | `90,913` | `67,700` | `-23,213` | `69,364` | `69,364` | `+0` | `PASS` | `kept` (`pixel_identical_and_smaller`) |
| 223 | `assets/modes/survival/abandoned_city_v2/vegetation/veg_26.png` | `48,971` | `39,614` | `-9,357` | `39,480` | `39,480` | `+0` | `PASS` | `kept` (`pixel_identical_and_smaller`) |
| 224 | `assets/modes/survival/abandoned_city_v2/vegetation/veg_27.png` | `81,901` | `59,720` | `-22,181` | `61,388` | `61,388` | `+0` | `PASS` | `kept` (`pixel_identical_and_smaller`) |
| 225 | `assets/modes/survival/abandoned_city_v2/vegetation/veg_30.png` | `123,208` | `93,988` | `-29,220` | `96,046` | `96,046` | `+0` | `PASS` | `kept` (`pixel_identical_and_smaller`) |
| 226 | `assets/modes/survival/abandoned_city_v2/vegetation/veg_31.png` | `101,080` | `75,912` | `-25,168` | `77,808` | `77,808` | `+0` | `PASS` | `kept` (`pixel_identical_and_smaller`) |
| 227 | `assets/modes/survival/abandoned_city_v2/vegetation/veg_32.png` | `87,496` | `66,602` | `-20,894` | `66,890` | `66,890` | `+0` | `PASS` | `kept` (`pixel_identical_and_smaller`) |
| 228 | `assets/modes/survival/abandoned_city_v2/vegetation/veg_33.png` | `53,013` | `39,628` | `-13,385` | `40,556` | `40,556` | `+0` | `PASS` | `kept` (`pixel_identical_and_smaller`) |
| 229 | `assets/modes/survival/abandoned_city_v2/vegetation/veg_34.png` | `104,139` | `75,770` | `-28,369` | `79,648` | `79,648` | `+0` | `PASS` | `kept` (`pixel_identical_and_smaller`) |
| 230 | `assets/modes/survival/abandoned_city_v2/walls/prop_00.png` | `210,564` | `150,434` | `-60,130` | `155,140` | `155,140` | `+0` | `PASS` | `kept` (`pixel_identical_and_smaller`) |
| 231 | `assets/modes/survival/abandoned_city_v2/walls/prop_01.png` | `208,403` | `150,390` | `-58,013` | `154,838` | `154,838` | `+0` | `PASS` | `kept` (`pixel_identical_and_smaller`) |
| 232 | `assets/modes/survival/abandoned_city_v2/walls/prop_02.png` | `354,407` | `247,964` | `-106,443` | `254,674` | `254,674` | `+0` | `PASS` | `kept` (`pixel_identical_and_smaller`) |
| 233 | `assets/modes/survival/abandoned_city_v2/walls/prop_03.png` | `519,853` | `356,064` | `-163,789` | `371,086` | `371,086` | `+0` | `PASS` | `kept` (`pixel_identical_and_smaller`) |
| 234 | `assets/modes/survival/abandoned_city_v2/walls/prop_04.png` | `532,776` | `377,152` | `-155,624` | `381,360` | `381,360` | `+0` | `PASS` | `kept` (`pixel_identical_and_smaller`) |
| 235 | `assets/obstacles/survival/burning_asteroid/01_animated_flame_trail/flame_trail_frame_01.png` | `9,251` | `5,222` | `-4,029` | `8,126` | `8,126` | `+0` | `PASS` | `kept` (`pixel_identical_and_smaller`) |
| 236 | `assets/obstacles/survival/burning_asteroid/01_animated_flame_trail/flame_trail_frame_02.png` | `10,049` | `5,462` | `-4,587` | `8,790` | `8,790` | `+0` | `PASS` | `kept` (`pixel_identical_and_smaller`) |
| 237 | `assets/obstacles/survival/burning_asteroid/01_animated_flame_trail/flame_trail_frame_03.png` | `10,104` | `5,506` | `-4,598` | `8,998` | `8,998` | `+0` | `PASS` | `kept` (`pixel_identical_and_smaller`) |
| 238 | `assets/obstacles/survival/burning_asteroid/01_animated_flame_trail/flame_trail_frame_04.png` | `9,687` | `5,584` | `-4,103` | `8,708` | `8,708` | `+0` | `PASS` | `kept` (`pixel_identical_and_smaller`) |
| 239 | `assets/obstacles/survival/burning_asteroid/01_animated_flame_trail/flame_trail_frame_05.png` | `9,665` | `5,498` | `-4,167` | `8,712` | `8,712` | `+0` | `PASS` | `kept` (`pixel_identical_and_smaller`) |
| 240 | `assets/obstacles/survival/burning_asteroid/01_animated_flame_trail/flame_trail_frame_06.png` | `9,483` | `5,378` | `-4,105` | `8,362` | `8,362` | `+0` | `PASS` | `kept` (`pixel_identical_and_smaller`) |
| 241 | `assets/obstacles/survival/burning_asteroid/01_animated_flame_trail/flame_trail_frame_07.png` | `9,153` | `5,220` | `-3,933` | `8,014` | `8,014` | `+0` | `PASS` | `kept` (`pixel_identical_and_smaller`) |
| 242 | `assets/obstacles/survival/burning_asteroid/01_animated_flame_trail/flame_trail_frame_08.png` | `9,450` | `5,100` | `-4,350` | `8,268` | `8,268` | `+0` | `PASS` | `kept` (`pixel_identical_and_smaller`) |
| 243 | `assets/obstacles/survival/burning_asteroid/02_fire_sparks_particles/spark_diamond_glow.png` | `9,799` | `7,526` | `-2,273` | `7,714` | `7,714` | `+0` | `PASS` | `kept` (`pixel_identical_and_smaller`) |
| 244 | `assets/obstacles/survival/burning_asteroid/02_fire_sparks_particles/spark_ember_star.png` | `16,033` | `11,994` | `-4,039` | `12,962` | `12,962` | `+0` | `PASS` | `kept` (`pixel_identical_and_smaller`) |
| 245 | `assets/obstacles/survival/burning_asteroid/03_landing_burst/landing_burst_frame_02.png` | `8,265` | `4,396` | `-3,869` | `8,320` | `8,320` | `+0` | `PASS` | `kept` (`pixel_identical_and_smaller`) |
| 246 | `assets/obstacles/survival/burning_asteroid/03_landing_burst/landing_burst_frame_03.png` | `10,426` | `5,634` | `-4,792` | `11,496` | `11,496` | `+0` | `PASS` | `kept` (`pixel_identical_and_smaller`) |
| 247 | `assets/obstacles/survival/burning_asteroid/03_landing_burst/landing_burst_frame_04.png` | `13,466` | `6,536` | `-6,930` | `10,030` | `10,030` | `+0` | `PASS` | `kept` (`pixel_identical_and_smaller`) |
| 248 | `assets/obstacles/survival/burning_asteroid/03_landing_burst/landing_burst_frame_05.png` | `14,140` | `7,140` | `-7,000` | `12,300` | `12,300` | `+0` | `PASS` | `kept` (`pixel_identical_and_smaller`) |
| 249 | `assets/obstacles/survival/burning_asteroid/03_landing_burst/landing_burst_frame_06.png` | `7,988` | `3,754` | `-4,234` | `5,440` | `5,440` | `+0` | `PASS` | `kept` (`pixel_identical_and_smaller`) |
| 250 | `assets/obstacles/survival/burning_asteroid/04_warm_glow/warm_asteroid_glow_256.png` | `32,815` | `20,248` | `-12,567` | `21,336` | `21,336` | `+0` | `PASS` | `kept` (`pixel_identical_and_smaller`) |
| 251 | `assets/obstacles/survival/burning_asteroid/burning_asteroid_impact_effect.png` | `30,723` | `19,836` | `-10,887` | `25,854` | `25,854` | `+0` | `PASS` | `kept` (`pixel_identical_and_smaller`) |
| 252 | `assets/obstacles/survival/burning_asteroid/flaming_asteroid_512.png` | `136,956` | `101,806` | `-35,150` | `110,698` | `110,698` | `+0` | `PASS` | `kept` (`pixel_identical_and_smaller`) |
| 253 | `assets/obstacles/survival/foods/coconut/coconut.png` | `31,961` | `16,654` | `-15,307` | `24,316` | `24,316` | `+0` | `PASS` | `kept` (`pixel_identical_and_smaller`) |
| 254 | `assets/obstacles/survival/foods/dosa/dosa.png` | `484,875` | `316,476` | `-168,399` | `334,898` | `334,898` | `+0` | `PASS` | `kept` (`pixel_identical_and_smaller`) |
| 255 | `assets/obstacles/survival/foods/idli/idli.png` | `595,651` | `394,432` | `-201,219` | `453,240` | `453,240` | `+0` | `PASS` | `kept` (`pixel_identical_and_smaller`) |
| 256 | `assets/obstacles/survival/foods/jalebi/jalebi.png` | `1,080,230` | `739,204` | `-341,026` | `804,018` | `804,018` | `+0` | `PASS` | `kept` (`pixel_identical_and_smaller`) |
| 257 | `assets/obstacles/survival/foods/murukku/murukku.png` | `1,359,020` | `927,862` | `-431,158` | `988,908` | `988,908` | `+0` | `PASS` | `kept` (`pixel_identical_and_smaller`) |
| 258 | `assets/obstacles/survival/foods/pani_puri/pani_puri.png` | `748,136` | `495,098` | `-253,038` | `510,962` | `510,962` | `+0` | `PASS` | `kept` (`pixel_identical_and_smaller`) |
| 259 | `assets/obstacles/survival/foods/pani_puri/pani_puri_cluster.png` | `575,208` | `375,266` | `-199,942` | `405,670` | `405,670` | `+0` | `PASS` | `kept` (`pixel_identical_and_smaller`) |
| 260 | `assets/obstacles/survival/foods/samosa/samosa.png` | `736,879` | `469,000` | `-267,879` | `496,188` | `496,188` | `+0` | `PASS` | `kept` (`pixel_identical_and_smaller`) |
| 261 | `assets/obstacles/survival/foods/vada/vada.png` | `833,240` | `580,426` | `-252,814` | `595,788` | `595,788` | `+0` | `PASS` | `kept` (`pixel_identical_and_smaller`) |
| 262 | `assets/obstacles/survival/pothole/road_impact_dust_smoke_effect.png` | `12,108` | `6,904` | `-5,204` | `8,330` | `8,330` | `+0` | `PASS` | `kept` (`pixel_identical_and_smaller`) |
| 263 | `assets/obstacles/survival/support/impact_effects/generic_collision_impact_effect.png` | `5,489` | `2,382` | `-3,107` | `2,452` | `2,452` | `+0` | `PASS` | `kept` (`pixel_identical_and_smaller`) |
| 264 | `assets/obstacles/survival/support/impact_effects/obstacle_shadow.png` | `4,323` | `2,832` | `-1,491` | `3,104` | `3,104` | `+0` | `PASS` | `kept` (`pixel_identical_and_smaller`) |
| 265 | `assets/obstacles/survival/unburned_asteroid/asteroid_impact_dust_effect.png` | `23,161` | `13,554` | `-9,607` | `16,138` | `16,138` | `+0` | `PASS` | `kept` (`pixel_identical_and_smaller`) |
| 266 | `assets/obstacles/survival/unburned_asteroid/rotation_animation_frames/asteroid_rot_02.png` | `21,207` | `11,002` | `-10,205` | `16,290` | `16,290` | `+0` | `PASS` | `kept` (`pixel_identical_and_smaller`) |
| 267 | `assets/obstacles/survival/unburned_asteroid/rotation_animation_frames/asteroid_rot_04.png` | `20,557` | `11,442` | `-9,115` | `16,268` | `16,268` | `+0` | `PASS` | `kept` (`pixel_identical_and_smaller`) |
| 268 | `assets/obstacles/survival/unburned_asteroid/rotation_animation_frames/asteroid_rot_06.png` | `20,892` | `11,040` | `-9,852` | `16,244` | `16,244` | `+0` | `PASS` | `kept` (`pixel_identical_and_smaller`) |
| 269 | `assets/obstacles/survival/unburned_asteroid/rotation_animation_frames/asteroid_rot_08.png` | `20,563` | `11,468` | `-9,095` | `16,192` | `16,192` | `+0` | `PASS` | `kept` (`pixel_identical_and_smaller`) |
| 270 | `assets/survival/collectibles/fuel/fuel_frame_01.png` | `13,766` | `9,220` | `-4,546` | `11,308` | `11,308` | `+0` | `PASS` | `kept` (`pixel_identical_and_smaller`) |
| 271 | `assets/survival/collectibles/fuel/fuel_frame_02.png` | `29,297` | `20,762` | `-8,535` | `24,676` | `24,676` | `+0` | `PASS` | `kept` (`pixel_identical_and_smaller`) |
| 272 | `assets/survival/collectibles/fuel/fuel_frame_03.png` | `29,297` | `20,762` | `-8,535` | `24,676` | `24,676` | `+0` | `PASS` | `kept` (`pixel_identical_and_smaller`) |
| 273 | `assets/survival/collectibles/fuel/fuel_frame_04.png` | `13,766` | `9,220` | `-4,546` | `11,308` | `11,308` | `+0` | `PASS` | `kept` (`pixel_identical_and_smaller`) |
| 274 | `assets/survival/collectibles/fuel/fuel_frame_05.png` | `26,949` | `19,456` | `-7,493` | `22,676` | `22,676` | `+0` | `PASS` | `kept` (`pixel_identical_and_smaller`) |
| 275 | `assets/survival/collectibles/fuel/fuel_frame_06.png` | `26,949` | `19,456` | `-7,493` | `22,676` | `22,676` | `+0` | `PASS` | `kept` (`pixel_identical_and_smaller`) |
| 276 | `assets/survival/collectibles/fuel/fuel_pop_01.png` | `30,563` | `16,920` | `-13,643` | `19,734` | `19,734` | `+0` | `PASS` | `kept` (`pixel_identical_and_smaller`) |
| 277 | `assets/survival/collectibles/fuel/fuel_pop_02.png` | `20,043` | `11,700` | `-8,343` | `13,286` | `13,286` | `+0` | `PASS` | `kept` (`pixel_identical_and_smaller`) |
| 278 | `assets/survival/collectibles/fuel/fuel_pop_03.png` | `17,105` | `11,870` | `-5,235` | `14,470` | `14,470` | `+0` | `PASS` | `kept` (`pixel_identical_and_smaller`) |
| 279 | `assets/survival/collectibles/fuel/fuel_pop_04.png` | `12,042` | `7,696` | `-4,346` | `11,928` | `11,928` | `+0` | `PASS` | `kept` (`pixel_identical_and_smaller`) |
| 280 | `assets/survival/collectibles/fuel/fuel_pop_05.png` | `11,838` | `7,460` | `-4,378` | `9,998` | `9,998` | `+0` | `PASS` | `kept` (`pixel_identical_and_smaller`) |
| 281 | `assets/survival/collectibles/fuel/fuel_pop_06.png` | `11,136` | `3,340` | `-7,796` | `5,010` | `5,010` | `+0` | `PASS` | `kept` (`pixel_identical_and_smaller`) |
| 282 | `assets/survival/collectibles/gems/gem_purple_burst.png` | `51,520` | `32,840` | `-18,680` | `49,476` | `49,476` | `+0` | `PASS` | `kept` (`pixel_identical_and_smaller`) |
| 283 | `assets/survival/collectibles/gems/gem_purple_crystal.png` | `12,608` | `9,490` | `-3,118` | `11,998` | `11,998` | `+0` | `PASS` | `kept` (`pixel_identical_and_smaller`) |
| 284 | `assets/survival/collectibles/gems/gem_purple_glow.png` | `6,107` | `3,452` | `-2,655` | `4,510` | `4,510` | `+0` | `PASS` | `kept` (`pixel_identical_and_smaller`) |
| 285 | `assets/survival/obstacles/falling_ac_unit/ac_unit_damaged.png` | `58,136` | `40,870` | `-17,266` | `41,192` | `41,192` | `+0` | `PASS` | `kept` (`pixel_identical_and_smaller`) |
| 286 | `assets/survival/obstacles/falling_ac_unit/ac_unit_impact.png` | `41,637` | `30,730` | `-10,907` | `29,182` | `29,182` | `+0` | `PASS` | `kept` (`pixel_identical_and_smaller`) |
| 287 | `assets/survival/obstacles/falling_ac_unit/ac_unit_main.png` | `124,506` | `84,974` | `-39,532` | `86,850` | `86,850` | `+0` | `PASS` | `kept` (`pixel_identical_and_smaller`) |
| 288 | `assets/survival/obstacles/falling_ac_unit/ac_unit_pose_02.png` | `37,787` | `25,082` | `-12,705` | `25,806` | `25,806` | `+0` | `PASS` | `kept` (`pixel_identical_and_smaller`) |
| 289 | `assets/survival/obstacles/falling_ac_unit/ac_unit_pose_03.png` | `44,044` | `28,438` | `-15,606` | `29,402` | `29,402` | `+0` | `PASS` | `kept` (`pixel_identical_and_smaller`) |
| 290 | `assets/survival/obstacles/falling_ac_unit/ac_unit_pose_04.png` | `45,726` | `30,090` | `-15,636` | `30,940` | `30,940` | `+0` | `PASS` | `kept` (`pixel_identical_and_smaller`) |
| 291 | `assets/survival/obstacles/falling_ac_unit/ac_unit_pose_05.png` | `35,041` | `24,540` | `-10,501` | `24,540` | `24,540` | `+0` | `PASS` | `kept` (`pixel_identical_and_smaller`) |
| 292 | `assets/survival/obstacles/falling_concrete_chunks/concrete_chunk_large_01.png` | `48,812` | `32,772` | `-16,040` | `34,766` | `34,766` | `+0` | `PASS` | `kept` (`pixel_identical_and_smaller`) |
| 293 | `assets/survival/obstacles/falling_concrete_chunks/concrete_chunk_large_02.png` | `34,837` | `24,180` | `-10,657` | `24,416` | `24,416` | `+0` | `PASS` | `kept` (`pixel_identical_and_smaller`) |
| 294 | `assets/survival/obstacles/falling_concrete_chunks/concrete_chunk_large_03.png` | `32,532` | `21,772` | `-10,760` | `22,336` | `22,336` | `+0` | `PASS` | `kept` (`pixel_identical_and_smaller`) |
| 295 | `assets/survival/obstacles/falling_concrete_chunks/concrete_chunk_medium_01.png` | `25,487` | `17,050` | `-8,437` | `17,164` | `17,164` | `+0` | `PASS` | `kept` (`pixel_identical_and_smaller`) |
| 296 | `assets/survival/obstacles/falling_concrete_chunks/concrete_chunk_small_01.png` | `15,571` | `10,682` | `-4,889` | `10,338` | `10,338` | `+0` | `PASS` | `kept` (`pixel_identical_and_smaller`) |
| 297 | `assets/survival/obstacles/falling_concrete_chunks/concrete_impact.png` | `167,740` | `124,076` | `-43,664` | `127,338` | `127,338` | `+0` | `PASS` | `kept` (`pixel_identical_and_smaller`) |
| 298 | `assets/survival/obstacles/falling_metal_sheet/metal_sheet_impact.png` | `40,552` | `29,298` | `-11,254` | `28,718` | `28,718` | `+0` | `PASS` | `kept` (`pixel_identical_and_smaller`) |
| 299 | `assets/survival/obstacles/falling_metal_sheet/metal_sheet_landed.png` | `36,279` | `25,424` | `-10,855` | `26,018` | `26,018` | `+0` | `PASS` | `kept` (`pixel_identical_and_smaller`) |
| 300 | `assets/survival/obstacles/falling_metal_sheet/metal_sheet_main.png` | `122,166` | `88,090` | `-34,076` | `87,740` | `87,740` | `+0` | `PASS` | `kept` (`pixel_identical_and_smaller`) |
| 301 | `assets/survival/obstacles/falling_metal_sheet/metal_sheet_pose_02.png` | `42,214` | `30,144` | `-12,070` | `30,222` | `30,222` | `+0` | `PASS` | `kept` (`pixel_identical_and_smaller`) |
| 302 | `assets/survival/obstacles/falling_metal_sheet/metal_sheet_pose_03.png` | `42,379` | `28,644` | `-13,735` | `29,196` | `29,196` | `+0` | `PASS` | `kept` (`pixel_identical_and_smaller`) |
| 303 | `assets/survival/obstacles/falling_metal_sheet/metal_sheet_pose_04.png` | `39,395` | `27,522` | `-11,873` | `27,768` | `27,768` | `+0` | `PASS` | `kept` (`pixel_identical_and_smaller`) |
| 304 | `assets/survival/obstacles/falling_metal_sheet/metal_sheet_pose_05.png` | `35,570` | `25,748` | `-9,822` | `25,714` | `25,714` | `+0` | `PASS` | `kept` (`pixel_identical_and_smaller`) |
| 305 | `assets/survival/obstacles/falling_satellite_dish/satellite_dish_broken.png` | `48,706` | `33,122` | `-15,584` | `33,602` | `33,602` | `+0` | `PASS` | `kept` (`pixel_identical_and_smaller`) |
| 306 | `assets/survival/obstacles/falling_satellite_dish/satellite_dish_impact.png` | `17,178` | `13,110` | `-4,068` | `12,148` | `12,148` | `+0` | `PASS` | `kept` (`pixel_identical_and_smaller`) |
| 307 | `assets/survival/obstacles/falling_satellite_dish/satellite_dish_main.png` | `54,890` | `36,212` | `-18,678` | `38,946` | `38,946` | `+0` | `PASS` | `kept` (`pixel_identical_and_smaller`) |
| 308 | `assets/survival/obstacles/falling_satellite_dish/satellite_dish_pose_02.png` | `39,912` | `26,450` | `-13,462` | `27,608` | `27,608` | `+0` | `PASS` | `kept` (`pixel_identical_and_smaller`) |
| 309 | `assets/survival/obstacles/falling_satellite_dish/satellite_dish_pose_03.png` | `38,361` | `25,750` | `-12,611` | `26,642` | `26,642` | `+0` | `PASS` | `kept` (`pixel_identical_and_smaller`) |
| 310 | `assets/survival/obstacles/falling_satellite_dish/satellite_dish_pose_04.png` | `37,889` | `25,616` | `-12,273` | `26,736` | `26,736` | `+0` | `PASS` | `kept` (`pixel_identical_and_smaller`) |
| 311 | `assets/survival/obstacles/falling_satellite_dish/satellite_dish_pose_05.png` | `34,416` | `22,618` | `-11,798` | `23,606` | `23,606` | `+0` | `PASS` | `kept` (`pixel_identical_and_smaller`) |
| 312 | `assets/survival/obstacles/falling_streetlight/streetlight_base.png` | `25,438` | `18,660` | `-6,778` | `21,306` | `21,306` | `+0` | `PASS` | `kept` (`pixel_identical_and_smaller`) |
| 313 | `assets/survival/obstacles/falling_streetlight/streetlight_fallen.png` | `20,777` | `15,680` | `-5,097` | `18,386` | `18,386` | `+0` | `PASS` | `kept` (`pixel_identical_and_smaller`) |
| 314 | `assets/survival/obstacles/falling_streetlight/streetlight_impact.png` | `61,433` | `46,236` | `-15,197` | `46,138` | `46,138` | `+0` | `PASS` | `kept` (`pixel_identical_and_smaller`) |
| 315 | `assets/survival/obstacles/falling_streetlight/streetlight_lean_01.png` | `29,379` | `19,814` | `-9,565` | `25,288` | `25,288` | `+0` | `PASS` | `kept` (`pixel_identical_and_smaller`) |
| 316 | `assets/survival/obstacles/falling_streetlight/streetlight_lean_02.png` | `30,192` | `20,288` | `-9,904` | `26,224` | `26,224` | `+0` | `PASS` | `kept` (`pixel_identical_and_smaller`) |
| 317 | `assets/survival/obstacles/falling_streetlight/streetlight_lean_03.png` | `29,876` | `19,856` | `-10,020` | `25,656` | `25,656` | `+0` | `PASS` | `kept` (`pixel_identical_and_smaller`) |
| 318 | `assets/survival/obstacles/falling_streetlight/streetlight_lean_04.png` | `26,687` | `17,938` | `-8,749` | `23,574` | `23,574` | `+0` | `PASS` | `kept` (`pixel_identical_and_smaller`) |
| 319 | `assets/survival/obstacles/falling_streetlight/streetlight_upright.png` | `33,396` | `23,514` | `-9,882` | `29,708` | `29,708` | `+0` | `PASS` | `kept` (`pixel_identical_and_smaller`) |
| 320 | `assets/survival/obstacles/falling_traffic_signal/traffic_signal_base.png` | `15,100` | `11,216` | `-3,884` | `13,362` | `13,362` | `+0` | `PASS` | `kept` (`pixel_identical_and_smaller`) |
| 321 | `assets/survival/obstacles/falling_traffic_signal/traffic_signal_fallen.png` | `50,344` | `36,656` | `-13,688` | `44,488` | `44,488` | `+0` | `PASS` | `kept` (`pixel_identical_and_smaller`) |
| 322 | `assets/survival/obstacles/falling_traffic_signal/traffic_signal_impact.png` | `23,812` | `18,706` | `-5,106` | `18,074` | `18,074` | `+0` | `PASS` | `kept` (`pixel_identical_and_smaller`) |
| 323 | `assets/survival/obstacles/falling_traffic_signal/traffic_signal_lean_01.png` | `46,205` | `31,776` | `-14,429` | `38,712` | `38,712` | `+0` | `PASS` | `kept` (`pixel_identical_and_smaller`) |
| 324 | `assets/survival/obstacles/falling_traffic_signal/traffic_signal_lean_02.png` | `48,187` | `32,456` | `-15,731` | `39,870` | `39,870` | `+0` | `PASS` | `kept` (`pixel_identical_and_smaller`) |
| 325 | `assets/survival/obstacles/falling_traffic_signal/traffic_signal_lean_03.png` | `46,613` | `30,128` | `-16,485` | `38,720` | `38,720` | `+0` | `PASS` | `kept` (`pixel_identical_and_smaller`) |
| 326 | `assets/survival/obstacles/falling_traffic_signal/traffic_signal_upright.png` | `48,592` | `34,436` | `-14,156` | `41,600` | `41,600` | `+0` | `PASS` | `kept` (`pixel_identical_and_smaller`) |
| 327 | `assets/survival/obstacles/rolling_giant_tire/giant_tire_dust.png` | `54,775` | `42,082` | `-12,693` | `40,250` | `40,250` | `+0` | `PASS` | `kept` (`pixel_identical_and_smaller`) |
| 328 | `assets/survival/obstacles/rolling_giant_tire/giant_tire_large.png` | `194,129` | `136,278` | `-57,851` | `136,418` | `136,418` | `+0` | `PASS` | `kept` (`pixel_identical_and_smaller`) |
| 329 | `assets/survival/obstacles/rusty_rolling_barrel/rusty_barrel_damaged.png` | `47,126` | `32,906` | `-14,220` | `33,488` | `33,488` | `+0` | `PASS` | `kept` (`pixel_identical_and_smaller`) |
| 330 | `assets/survival/obstacles/rusty_rolling_barrel/rusty_barrel_impact.png` | `35,894` | `27,324` | `-8,570` | `26,196` | `26,196` | `+0` | `PASS` | `kept` (`pixel_identical_and_smaller`) |
| 331 | `assets/survival/obstacles/rusty_rolling_barrel/rusty_barrel_main.png` | `116,601` | `83,366` | `-33,235` | `86,226` | `86,226` | `+0` | `PASS` | `kept` (`pixel_identical_and_smaller`) |
| 332 | `assets/survival/obstacles/rusty_rolling_barrel/rusty_barrel_variant_02.png` | `43,635` | `30,470` | `-13,165` | `32,154` | `32,154` | `+0` | `PASS` | `kept` (`pixel_identical_and_smaller`) |
| 333 | `assets/survival/obstacles/rusty_rolling_barrel/rusty_barrel_variant_03.png` | `43,295` | `29,698` | `-13,597` | `31,940` | `31,940` | `+0` | `PASS` | `kept` (`pixel_identical_and_smaller`) |
| 334 | `assets/terrain/landslide/cracked_asphalt_road.png` | `74,522` | `48,602` | `-25,920` | `59,228` | `59,228` | `+0` | `PASS` | `kept` (`pixel_identical_and_smaller`) |
| 335 | `assets/terrain/landslide/landslide_collapse_surface.png` | `118,630` | `73,834` | `-44,796` | `80,656` | `80,656` | `+0` | `PASS` | `kept` (`pixel_identical_and_smaller`) |
| 336 | `assets/terrain/ramps/heaven_ramp_post.png` | `4,580` | `2,422` | `-2,158` | `4,784` | `4,784` | `+0` | `PASS` | `kept` (`pixel_identical_and_smaller`) |
| 337 | `assets/terrain/ramps/heaven_ramp_sign.png` | `6,963` | `3,582` | `-3,381` | `4,058` | `4,058` | `+0` | `PASS` | `kept` (`pixel_identical_and_smaller`) |
| 338 | `assets/terrain/ramps/heaven_ramp_support_beam.png` | `9,043` | `6,158` | `-2,885` | `9,014` | `9,014` | `+0` | `PASS` | `kept` (`pixel_identical_and_smaller`) |
| 339 | `assets/ui/controls/accelerator_pedal_normal.png` | `24,952` | `14,392` | `-10,560` | `18,202` | `18,202` | `+0` | `PASS` | `kept` (`pixel_identical_and_smaller`) |
| 340 | `assets/ui/controls/accelerator_pedal_pressed.png` | `23,930` | `13,352` | `-10,578` | `19,150` | `19,150` | `+0` | `PASS` | `kept` (`pixel_identical_and_smaller`) |
| 341 | `assets/ui/controls/brake_pedal_normal.png` | `24,952` | `14,392` | `-10,560` | `18,202` | `18,202` | `+0` | `PASS` | `kept` (`pixel_identical_and_smaller`) |
| 342 | `assets/ui/controls/brake_pedal_pressed.png` | `23,930` | `13,352` | `-10,578` | `19,150` | `19,150` | `+0` | `PASS` | `kept` (`pixel_identical_and_smaller`) |
| 343 | `assets/ui/controls/pause_button_normal.png` | `5,545` | `4,486` | `-1,059` | `5,626` | `5,626` | `+0` | `PASS` | `kept` (`pixel_identical_and_smaller`) |
| 344 | `assets/ui/endless_hud/endless_hud_coin_panel.png` | `92,650` | `71,846` | `-20,804` | `75,812` | `75,812` | `+0` | `PASS` | `kept` (`pixel_identical_and_smaller`) |
| 345 | `assets/ui/endless_hud/endless_hud_pause.png` | `93,548` | `67,100` | `-26,448` | `73,914` | `73,914` | `+0` | `PASS` | `kept` (`pixel_identical_and_smaller`) |
| 346 | `assets/ui/endless_hud/endless_hud_pause_pressed.png` | `85,498` | `60,932` | `-24,566` | `67,758` | `67,758` | `+0` | `PASS` | `kept` (`pixel_identical_and_smaller`) |
| 347 | `assets/ui/endless_hud/endless_hud_speedo_hub.png` | `5,070` | `3,950` | `-1,120` | `3,854` | `3,854` | `+0` | `PASS` | `kept` (`pixel_identical_and_smaller`) |
| 348 | `assets/ui/endless_hud/endless_hud_speedometer.png` | `221,760` | `159,092` | `-62,668` | `170,876` | `170,876` | `+0` | `PASS` | `kept` (`pixel_identical_and_smaller`) |
| 349 | `assets/ui/endless_hud/endless_hud_stats_panel.png` | `275,116` | `203,356` | `-71,760` | `215,754` | `215,754` | `+0` | `PASS` | `kept` (`pixel_identical_and_smaller`) |
| 350 | `assets/ui/hud/hearts/hud_heart_empty.png` | `8,054` | `3,094` | `-4,960` | `6,254` | `6,254` | `+0` | `PASS` | `kept` (`pixel_identical_and_smaller`) |
| 351 | `assets/ui/hud/hearts/hud_heart_full.png` | `4,693` | `3,040` | `-1,653` | `5,320` | `5,320` | `+0` | `PASS` | `kept` (`pixel_identical_and_smaller`) |
| 352 | `assets/ui/hud/rpm_gauge/rpm_gauge_dial_background.png` | `52,433` | `18,252` | `-34,181` | `23,538` | `23,538` | `+0` | `PASS` | `kept` (`pixel_identical_and_smaller`) |
| 353 | `assets/ui/hud/rpm_gauge/rpm_gauge_frame.png` | `52,433` | `18,252` | `-34,181` | `23,538` | `23,538` | `+0` | `PASS` | `kept` (`pixel_identical_and_smaller`) |
| 354 | `assets/ui/speedometer/speedometer_needle_centered.png` | `18,386` | `13,370` | `-5,016` | `15,034` | `15,034` | `+0` | `PASS` | `kept` (`pixel_identical_and_smaller`) |
| 355 | `assets/ui/speedometer/speedometer_racing_background.png` | `274,556` | `201,878` | `-72,678` | `208,298` | `208,298` | `+0` | `PASS` | `kept` (`pixel_identical_and_smaller`) |
| 356 | `assets/ui/survival/gem_counter_panel_blank.png` | `239,236` | `174,438` | `-64,798` | `291,186` | `196,082` | `-95,104` | `PASS` | `kept` (`pixel_identical_and_smaller`) |
| 357 | `assets/ui/survival/shield_ready_badge_751_no_nails.png` | `357,019` | `270,718` | `-86,301` | `295,028` | `295,028` | `+0` | `PASS` | `kept` (`pixel_identical_and_smaller`) |
| 358 | `assets/ui/survival_difficulty/back_wooden_button.png` | `239,377` | `192,486` | `-46,891` | `208,360` | `208,360` | `+0` | `PASS` | `kept` (`pixel_identical_and_smaller`) |
| 359 | `assets/ui/survival_difficulty/signboard_easy.png` | `312,107` | `246,226` | `-65,881` | `261,002` | `261,002` | `+0` | `PASS` | `kept` (`pixel_identical_and_smaller`) |
| 360 | `assets/ui/survival_difficulty/signboard_easy_highlight.png` | `54,319` | `28,658` | `-25,661` | `34,990` | `34,990` | `+0` | `PASS` | `kept` (`pixel_identical_and_smaller`) |
| 361 | `assets/ui/survival_difficulty/signboard_hard.png` | `308,871` | `236,388` | `-72,483` | `256,090` | `256,090` | `+0` | `PASS` | `kept` (`pixel_identical_and_smaller`) |
| 362 | `assets/ui/survival_difficulty/signboard_hard_highlight.png` | `55,598` | `29,248` | `-26,350` | `35,288` | `35,288` | `+0` | `PASS` | `kept` (`pixel_identical_and_smaller`) |
| 363 | `assets/ui/survival_difficulty/signboard_medium.png` | `310,201` | `244,498` | `-65,703` | `262,110` | `262,110` | `+0` | `PASS` | `kept` (`pixel_identical_and_smaller`) |
| 364 | `assets/ui/survival_difficulty/signboard_medium_highlight.png` | `55,530` | `29,486` | `-26,044` | `35,890` | `35,890` | `+0` | `PASS` | `kept` (`pixel_identical_and_smaller`) |
| 365 | `assets/ui/survival_difficulty/start_survival_wooden_button.png` | `418,998` | `328,928` | `-90,070` | `373,568` | `373,568` | `+0` | `PASS` | `kept` (`pixel_identical_and_smaller`) |
| 366 | `assets/ui/survival_difficulty/survival_menu_glow_back.png` | `8,310` | `4,100` | `-4,210` | `5,160` | `5,160` | `+0` | `PASS` | `kept` (`pixel_identical_and_smaller`) |
| 367 | `assets/ui/survival_difficulty/survival_menu_glow_easy.png` | `9,670` | `4,318` | `-5,352` | `5,512` | `5,512` | `+0` | `PASS` | `kept` (`pixel_identical_and_smaller`) |
| 368 | `assets/ui/survival_difficulty/survival_menu_glow_hard.png` | `9,601` | `4,358` | `-5,243` | `5,602` | `5,602` | `+0` | `PASS` | `kept` (`pixel_identical_and_smaller`) |
| 369 | `assets/ui/survival_difficulty/survival_menu_glow_medium.png` | `9,667` | `4,356` | `-5,311` | `5,606` | `5,606` | `+0` | `PASS` | `kept` (`pixel_identical_and_smaller`) |
| 370 | `assets/ui/survival_difficulty/survival_menu_glow_start.png` | `9,093` | `4,134` | `-4,959` | `5,212` | `5,212` | `+0` | `PASS` | `kept` (`pixel_identical_and_smaller`) |
| 371 | `assets/ui/survival_difficulty/survival_menu_press_back.png` | `12,405` | `4,808` | `-7,597` | `8,496` | `8,496` | `+0` | `PASS` | `kept` (`pixel_identical_and_smaller`) |
| 372 | `assets/ui/survival_difficulty/survival_menu_press_start.png` | `13,378` | `4,686` | `-8,692` | `8,482` | `8,482` | `+0` | `PASS` | `kept` (`pixel_identical_and_smaller`) |
| 373 | `assets/ui/survival_difficulty/survival_menu_wooden_board.png` | `1,661,331` | `1,316,570` | `-344,761` | `1,396,014` | `1,396,014` | `+0` | `PASS` | `kept` (`pixel_identical_and_smaller`) |
| 374 | `assets/ui/survival_difficulty/survival_mode_wooden_header.png` | `368,183` | `304,528` | `-63,655` | `322,534` | `322,534` | `+0` | `PASS` | `kept` (`pixel_identical_and_smaller`) |
| 375 | `assets/ui/survival_hud/hud_gem_icon.png` | `7,050` | `5,522` | `-1,528` | `6,464` | `6,464` | `+0` | `PASS` | `kept` (`pixel_identical_and_smaller`) |
| 376 | `assets/ui/survival_hud/shield_timer_icon.png` | `10,670` | `10,096` | `-574` | `9,710` | `9,710` | `+0` | `PASS` | `kept` (`pixel_identical_and_smaller`) |
| 377 | `assets/ui/survival_hud/shield_timer_ring.png` | `46,403` | `32,782` | `-13,621` | `36,760` | `36,760` | `+0` | `PASS` | `kept` (`pixel_identical_and_smaller`) |
| 378 | `assets/ui/survival_hud/survival_hud_brake.png` | `35,514` | `28,962` | `-6,552` | `32,508` | `32,508` | `+0` | `PASS` | `kept` (`pixel_identical_and_smaller`) |
| 379 | `assets/ui/survival_hud/survival_hud_brake_pressed.png` | `32,457` | `27,016` | `-5,441` | `30,120` | `30,120` | `+0` | `PASS` | `kept` (`pixel_identical_and_smaller`) |
| 380 | `assets/ui/survival_hud/survival_hud_coin_panel.png` | `35,628` | `31,264` | `-4,364` | `33,028` | `33,028` | `+0` | `PASS` | `kept` (`pixel_identical_and_smaller`) |
| 381 | `assets/ui/survival_hud/survival_hud_fuel_nitro_panel.png` | `194,872` | `141,330` | `-53,542` | `156,716` | `156,716` | `+0` | `PASS` | `kept` (`pixel_identical_and_smaller`) |
| 382 | `assets/ui/survival_hud/survival_hud_fuel_only_panel.png` | `106,712` | `78,874` | `-27,838` | `91,252` | `91,252` | `+0` | `PASS` | `kept` (`pixel_identical_and_smaller`) |
| 383 | `assets/ui/survival_hud/survival_hud_fuel_panel.png` | `71,156` | `59,156` | `-12,000` | `63,284` | `63,284` | `+0` | `PASS` | `kept` (`pixel_identical_and_smaller`) |
| 384 | `assets/ui/survival_hud/survival_hud_gas.png` | `35,115` | `28,790` | `-6,325` | `31,912` | `31,912` | `+0` | `PASS` | `kept` (`pixel_identical_and_smaller`) |
| 385 | `assets/ui/survival_hud/survival_hud_gas_pressed.png` | `32,021` | `26,782` | `-5,239` | `29,536` | `29,536` | `+0` | `PASS` | `kept` (`pixel_identical_and_smaller`) |
| 386 | `assets/ui/survival_hud/survival_hud_heart_empty.png` | `4,965` | `3,666` | `-1,299` | `3,756` | `3,756` | `+0` | `PASS` | `kept` (`pixel_identical_and_smaller`) |
| 387 | `assets/ui/survival_hud/survival_hud_heart_full.png` | `5,880` | `4,302` | `-1,578` | `4,678` | `4,678` | `+0` | `PASS` | `kept` (`pixel_identical_and_smaller`) |
| 388 | `assets/ui/survival_hud/survival_hud_pause.png` | `29,584` | `23,972` | `-5,612` | `27,080` | `27,080` | `+0` | `PASS` | `kept` (`pixel_identical_and_smaller`) |
| 389 | `assets/ui/survival_hud/survival_hud_pause_pressed.png` | `27,480` | `22,466` | `-5,014` | `25,348` | `25,348` | `+0` | `PASS` | `kept` (`pixel_identical_and_smaller`) |
| 390 | `assets/ui/survival_hud/survival_hud_speedometer.png` | `64,889` | `49,648` | `-15,241` | `56,156` | `56,156` | `+0` | `PASS` | `kept` (`pixel_identical_and_smaller`) |
| 391 | `assets/ui/survival_hud/survival_hud_stats_panel.png` | `56,854` | `49,366` | `-7,488` | `54,514` | `54,514` | `+0` | `PASS` | `kept` (`pixel_identical_and_smaller`) |
| 392 | `assets/ui/survival_hud/survival_popup_extra_chance.png` | `1,217,972` | `953,096` | `-264,876` | `1,033,554` | `1,033,554` | `+0` | `PASS` | `kept` (`pixel_identical_and_smaller`) |
| 393 | `assets/ui/survival_hud/survival_popup_game_over.png` | `1,158,133` | `880,250` | `-277,883` | `966,370` | `966,370` | `+0` | `PASS` | `kept` (`pixel_identical_and_smaller`) |
| 394 | `assets/ui/survival_hud/survival_popup_wood_board.png` | `255,229` | `200,628` | `-54,601` | `226,600` | `226,600` | `+0` | `PASS` | `kept` (`pixel_identical_and_smaller`) |
