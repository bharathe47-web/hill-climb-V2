# Asset Optimization Report — Pre-AAB Pass

**Project:** Hill Climb V2 (`/home/daniel/hill-climb-V2`)  
**Branch:** `garage-and-vehicle` (based on `45bb750`)  
**Date:** 2026-12-22  
**Tooling:** ImageMagick `7.1.2-38 Q16-HDRI` (`oxipng`, `optipng`, `zopflipng`, `pngcrush` not installed)  
**External backup:** `/home/daniel/hill_climb_v2_backups/20261222-175830_pre_aab/`

---

## Overall Verified Project Size Comparison (excl. `.git/`, `.godot/`)

| Metric | Before | After | Change |
|---|---:|---:|---:|
| Total workspace (`du -sb`) | `601,860,055 B` (`573.98 MiB`) | `594,407,334 B` (`566.87 MiB`) | **`-7,452,721 B` (`-7.11 MiB`)** |
| `assets/` (`du -sh`) | `361 MiB` | `354 MiB` | **`-7 MiB`** |
| `aaaaa/` (`.gdignore`d raw packs) | `219 MiB` | `219 MiB` | `0` (untouched) |
| Optimized PNG subset (`>= 100 KiB`, 520 files) | `262,869,853 B` (`250.69 MiB`) | `255,299,584 B` (`243.47 MiB`) | **`-7,570,269 B` (`-7.22 MiB`, `2.88%`)** |

*(Total workspace delta includes new report/metadata overhead; actual verified PNG byte savings = **`7,570,269` bytes / `7.22 MiB`**.)*

---

## Lossless PNG Optimization Summary

- **Method:** `magick <src> -define png:compression-level=9 -define png:compression-strategy=1 -define png:compression-filter=5 <tmp>` (strictly lossless zlib/deflate recompression; **no** `-strip`, **no** `pngquant`, **no** downscaling, **no** color reduction).
- **Verification per file:** Every candidate was replaced **only** if:
  1. `new_bytes < orig_bytes`
  2. Dimensions, bit-depth, colorspace, and embedded color profile presence matched identically
  3. SHA-256 hash of raw decoded RGBA pixels (`-depth <original_bit_depth> rgba:-`) was **100% identical**
- **Results across 520 PNGs `>= 100 KiB` (`90.0%` of `assets/` PNG bytes):**
  - **Optimized (pixel-identical):** **`491` files**
  - **Skipped (no size gain):** **`26` files**
  - **Skipped (metadata/profile difference guard):** **`3` files** (`has_profile_true=3`)
  - **Skipped (pixel mismatch):** **`0` files**
  - **Errors:** **`0` files**

### Top 25 Verified Savings

*(Paths shown at the time of optimization, prior to the Indian Roadways folder migration.)*

| File | Original (B) | Optimized (B) | Saved (B / %) | Pixel Identical |
|---|---:|---:|---:|---|
| `assets/backgrounds/tamil_nadu/landmarks/srivilliputhur_andal_temple.png` | `8,180,166` | `7,158,832` | `1,021,334` (`12.5%`) | `True` |
| `assets/modes/survival/abandoned_city/sky/survival_city_sky_gradient.png` | `2,299,044` | `2,110,052` | `188,992` (`8.2%`) | `True` |
| `assets/ui/home_screen/environment/layer_03_distant_mountains.png` | `2,508,650` | `2,325,510` | `183,140` (`7.3%`) | `True` |
| `assets/ui/home_screen/environment/layer_05_wooden_fence.png` | `1,899,954` | `1,765,843` | `134,111` (`7.1%`) | `True` |
| `assets/ui/home_screen/environment/layer_02_clouds.png` | `998,953` | `869,757` | `129,196` (`12.9%`) | `True` |
| `assets/environment/survival/finish_line/finish_sky.png` | `1,594,699` | `1,474,160` | `120,539` (`7.6%`) | `True` |
| `assets/ui/home_screen/environment/layer_06_main_grass_terrain.png` | `1,962,032` | `1,855,619` | `106,413` (`5.4%`) | `True` |
| `assets/environments/heaven/vfx/clouds/heaven_transition_cloud_mid.png` | `179,040` | `82,574` | `96,466` (`53.9%`) | `True` |
| `assets/ui/home_screen/navigation/button_settings_sky_cyan.png` | `3,296,461` | `3,205,839` | `90,622` (`2.7%`) | `True` |
| `assets/ui/home_screen/environment/layer_04_midground_hills_forest.png` | `1,586,495` | `1,505,990` | `80,505` (`5.1%`) | `True` |
| `assets/environments/heaven/vfx/clouds/heaven_transition_cloud_near.png` | `150,280` | `70,389` | `79,891` (`53.2%`) | `True` |
| `assets/modes/survival/abandoned_city_v2/landmarks/bridge_elevated_full.png` | `2,312,432` | `2,232,560` | `79,872` (`3.5%`) | `True` |
| `assets/modes/survival/abandoned_city_v2/skyline/ruined_skyline.png` | `1,925,104` | `1,849,867` | `75,237` (`3.9%`) | `True` |
| `assets/environment/parallax/layer_02_mountains_illustrated.png` | `1,292,397` | `1,222,456` | `69,941` (`5.4%`) | `True` |
| `assets/ui/survival_hud/survival_popup_game_over.png` | `1,222,426` | `1,158,133` | `64,293` (`5.3%`) | `True` |
| `assets/modes/survival/abandoned_city/skyline/survival_city_skyline_far.png` | `772,245` | `708,207` | `64,038` (`8.3%`) | `True` |
| `assets/ui/survival_difficulty/survival_menu_wooden_board.png` | `1,724,090` | `1,661,331` | `62,759` (`3.6%`) | `True` |
| `assets/ui/home_screen/environment/layer_04b_sign_foliage_backing.png` | `2,435,290` | `2,372,981` | `62,309` (`2.6%`) | `True` |
| `assets/backgrounds/gujarat/sky/sky_gujarat_day.png` | `631,301` | `569,359` | `61,942` (`9.8%`) | `True` |
| `assets/environments/hell/architecture/hell_bridge/hell_volcanic_subsoil_v2.png` | `1,060,483` | `998,974` | `61,509` (`5.8%`) | `True` |
| `assets/ui/home_screen/navigation/timber_frame_right.png` | `588,556` | `528,069` | `60,487` (`10.3%`) | `True` |
| `assets/ui/home_screen/navigation/timber_frame_left.png` | `589,593` | `529,189` | `60,404` (`10.2%`) | `True` |
| `assets/ui/survival_hud/survival_popup_extra_chance.png` | `1,276,614` | `1,217,972` | `58,642` (`4.6%`) | `True` |
| `assets/environments/heaven/vfx/clouds/heaven_transition_cloud_far.png` | `133,258` | `75,677` | `57,581` (`43.2%`) | `True` |
| `assets/ui/home_screen/environment/layer_01_sky.png` | `412,017` | `355,326` | `56,691` (`13.8%`) | `True` |

---

## Skipped Asset Categories

- **PNGs `< 100 KiB` (`1,201` files, `27.96 MiB` total):** Skipped in this pass to focus on the `90%` largest PNG bytes; safe to run later with `oxipng`/`zopflipng` if installed.
- **JPEG / WebP:** Skipped — no lossy recompression applied.
- **3D models (`.glb`, `.gltf`, `.obj`, `.fbx`):** **0 files** exist in `assets/` (project is purely 2D).
- **Godot import settings (`project.godot`):** `textures/vram_compression/import_etc2_astc=true` was **retained unchanged**. Sampled `.png.import` files (`srivilliputhur_andal_temple.png.import`, vehicle sprites) use `compress/mode=0` (lossless) with `vram_texture=false`. Switching selected large backgrounds/props to VRAM compression (Basis Universal / ETC2-ASTC) can materially reduce runtime GPU RAM and exported APK/AAB size in a future pass, pending visual review on Android.
- **Large non-PNG media noted for future review:**
  - `assets/effects/survival/confetti/confetti_packed_alpha.ogv` (`8.09 MiB`)
  - 6× `*_state_map.svg` files (`1.56–2.38 MiB` each, **`13.47 MiB` total**) — SVG maps inside `assets/modes/indian_roadways/maps/`
  - `videos/hell_exit_rising_lava.mp4` (`5.05 MiB`) — reference video outside `assets/`
  - `aaaaa/` (`219 MiB`) — `.gdignore`d raw third-party reference packs (ignored on export)
