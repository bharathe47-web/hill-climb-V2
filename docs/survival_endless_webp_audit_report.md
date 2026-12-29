# Survival & Endless PNG to Lossless WebP Audit Report

> **AUDIT ONLY — ZERO project files, images, scenes, scripts, `.import` sidecars, or Git state were modified.**

---

## A. Repository Status

| Field | Verified Value |
|---|---|
| Working directory | `/home/daniel/hill-climb-V2` |
| Expected branch | `garage-and-vehicle` (`45bb750`) |
| **Actual checked-out branch** | **`reClean`** (same commit as `clean-folder`, **did not switch branches**) |
| Latest commit hash | `8185c76` (`Pre-AAB restructuring: modular Indian Roadways packs, lossless PNG optimization, and broken ref fixes`) |
| Working-tree status | Clean prior to writing this audit report (`0` uncommitted changes) |
| Godot project features | `config/features=PackedStringArray("4.7", "Mobile")` |
| Installed Godot binary | `4.8.stable.arch_linux.6b1d9928d` |
| Renderer | `renderer/rendering_method="mobile"` |
| Global VRAM setting | `textures/vram_compression/import_etc2_astc=true` |
| Existing `.webp` files in `assets/` | `0` |

### Available Conversion & Verification Tools

| Tool | Status | Version / Note |
|---|---|---|
| `cwebp` | **MISSING** | Not installed (candidate command `cwebp -lossless -exact -metadata all` cannot run yet without installing `libwebp`) |
| `dwebp` | **MISSING** | Not installed |
| `webpmux` | **MISSING** | Not installed |
| ImageMagick (`magick` / `identify`) | **AVAILABLE** | `7.1.2-38 Q16-HDRI`, **built with `libwebp 1.6.0` (`WEBP* rw+`)** |
| `ffmpeg` / `ffprobe` | **AVAILABLE** | `n9.1`, includes `libwebp` & `libwebp_anim` encoders |
| Python imaging libs (`PIL`, `cv2`, `numpy`, `imageio`, `skimage`, `webp`) | **MISSING** | None installed in system `python3` |

**Recommended tool:** Since `cwebp`/`dwebp` are not installed, a temporary benchmark can use `magick input.png -define webp:lossless=true -define webp:exact=true output.webp` (powered by `libwebp 1.6.0`) and verify exact decoded RGBA pixels via `magick input.png -depth 8 rgba:- | sha256sum` vs `magick output.webp -depth 8 rgba:- | sha256sum`. Installing `libwebp` (`cwebp`/`dwebp`/`webpmux`) is optional if finer CLI control (`-z 9`, `-metadata all`) is desired later.

---

## B. Actual Survival & Endless Structure

### Survival Mode
- **Main scene:** `scenes/modes/survival/Survival.tscn`
- **Environment scene:** `scenes/environment/survival/destroyed_city_environment.tscn` (`DestroyedCityEnvironment.gd`)
- **Terrain visuals:** `scripts/terrain/AbandonedCityTerrainVisuals.gd`, `scripts/terrain/WastelandTerrainVisuals.gd` (note: both use `const ROOT := ...` prefix concatenation!)
- **HUD & menus:** `scenes/ui/hud/game_hud.tscn` (`scripts/ui/game_hud.gd` with `SKIN_DIR`), `scenes/ui/survival/SurvivalDifficultyMenu.tscn`
- **Collectibles / hazards / obstacles:** `scenes/modes/survival/{collectibles,finish,hazards,obstacles,shadows,shield,warnings}/*.tscn` (`SurvivalCollectible.gd` loads `%s%s%02d.png` dynamically from `COIN_DIR` and `FUEL_DIR`!)
- **Primary PNG folders:** `assets/modes/survival/`, `assets/environment/survival/`, `assets/obstacles/survival/`, `assets/survival/`, `assets/ui/survival_hud/`, `assets/ui/survival_difficulty/`, `assets/ui/survival/`, `assets/effects/survival/`

### Endless Mode (Normal, Heaven, Hell)
- **Main scene:** `scenes/game/Game.tscn`
- **Shared Endless environment host:** `scenes/environment/BiomeEnvironmentHost.tscn`, `scenes/environment/ParallaxEnvironment.tscn`, `scenes/environment/SnowfallManager.tscn`, `scenes/terrain/{TerrainSegment,TestTrack}.tscn`
- **Heaven scenes:** `scenes/environment/heaven/HeavenEnvironment.tscn`, `scenes/environment/heaven/wildlife/HeavenDove.tscn`, `scenes/environment/HeavenExitBreak.tscn`, `scenes/environment/HeavenExitGuardian.tscn`, `scenes/environment/HeavenGuardian.tscn`, `scenes/environment/portals/HeavenPortal.tscn`
- **Hell scenes:** `scenes/environment/hell/HellEnvironment.tscn`, `scenes/environment/HellGuardian.tscn`, `scenes/environment/hazards/LavaRiverHazard.tscn`, `scenes/environment/portals/{HellPortal,ReturnPortal}.tscn`
- **HUD:** `scenes/ui/HUD.tscn` (`scripts/ui/HUDController.gd` with `WOOD_DIR`)
- **Primary PNG folders:** `assets/environments/heaven/`, `assets/environments/hell/`, `assets/environment/parallax/`, `assets/environment/sky/`, `assets/environment/countryside/`, `assets/terrain/`, `assets/ui/endless_hud/`, `assets/ui/speedometer/`, `assets/effects/snowfall/`, `assets/effects/nitro/`

### Dynamic Path Loaders Detected (Not Missed by Audit)
- `scripts/modes/survival/collectibles/SurvivalCollectible.gd`: `COIN_DIR` & `FUEL_DIR` with `"%s%s%02d.png"`
- `scripts/pickups/Coin.gd`: `COIN_DIR` (`res://assets/survival/collectibles/coins/`) — marks coins as **Category C** (shared with Endless/common pickups!)
- `scripts/terrain/WastelandTerrainVisuals.gd` & `AbandonedCityTerrainVisuals.gd`: `ROOT` / `ROOT_V2` / `ENV_ROOT` `preload(ROOT + "...")`
- `scripts/ui/game_hud.gd` (`SKIN_DIR`), `scripts/ui/HUDController.gd` (`WOOD_DIR`), `scripts/ui/PauseMenuController.gd` (`WOOD_PAUSE_DIR`), `scripts/ui/WoodenGameOverSkin.gd` (`DIR`)
- **Indian Roadways cross-reference check:** `0` PNGs inside `assets/modes/indian_roadways/` are referenced by Survival or Endless. `1` shared icon (`assets/ui/hud/coin_hud/coin_icon.png`, `1,387 B`) is used by both `HUD.tscn` and Indian Roadways (`Category C`).

---

## F. Storage Analysis Summary

| Group | PNG Count | Original Size (bytes) | Original Size (MiB) | Transparent | Exceeds `16383` Limit | Actual WebP Size / Savings |
|---|---:|---:|---:|---:|---:|---|
| **1. Survival-only (Category A)** | `346` | `47,105,127` | `44.92` | `332` | `0` | **not measured** |
| **2. Endless-only (Category B)** | `131` | `13,208,107` | `12.60` | `111` | `0` | **not measured** |
|   └─ Endless Normal | `63` | `5,855,983` | `5.58` | `58` | `0` | **not measured** |
|   └─ Endless Heaven | `43` | `3,154,727` | `3.01` | `40` | `0` | **not measured** |
|   └─ Endless Hell | `25` | `4,197,397` | `4.00` | `13` | `0` | **not measured** |
| **3. Shared Survival + Endless (Cat C subset)** | `7` | `893,415` | `0.85` | `7` | `0` | **not measured** |
| **4. Shared with other modes/global (Cat C subset)** | `30` | `5,309,554` | `5.06` | `26` | `0` | **not measured** |
| **5. Unclear / potentially unused (Category D)** | `265` | `17,419,329` | `16.61` | `248` | `0` | **not measured** |
| **Total Audited In-Scope PNGs** | `779` | `83,935,532` | `80.05` | `724` | `0` | **not measured** |

> Note: Total `.png` files across all of `assets/` (including Indian Roadways, Garage, Vehicles, UI) = `1724`. Actual WebP sizes and savings are **not measured** because this is a read-only audit with zero conversions executed.

---

## E. WebP Suitability Assessment (Categories A & B)

- **Suitable 8-bit lossless WebP candidates (`>= 4 KiB`):** **`394` PNGs** (`57.33 MiB`).
- **Unsuitable — MUST SKIP (`bit_depth=16`):** **`1` PNG:**
  - `assets/effects/nitro/nitro_boost.png` (`256×256`, `16-bit`, `45,721 B`) — lossless WebP is strictly 8-bit per channel; converting would silently truncate bit depth.
- **Manual review — 1-bit PNG masks/particles:** **`4` PNGs** (skip unless benchmark proves smaller):
  - `assets/modes/survival/abandoned_city/sky/survival_city_cloud_wisp_01.png` (`354×105`, `1-bit`, `224 B`)
  - `assets/modes/survival/abandoned_city/sky/survival_city_cloud_wisp_03.png` (`320×95`, `1-bit`, `198 B`)
  - `assets/obstacles/survival/support/impact_effects/ground_contact_impact_burst.png` (`1024×1024`, `1-bit`, `6,488 B`)
  - `assets/obstacles/survival/support/impact_effects/small_dust_impact_particles.png` (`16×16`, `1-bit`, `116 B`)
- **Low-ROI tiny PNGs (`< 4 KiB`, 8-bit):** **`78` PNGs** (`145,800 B` total) — WebP header overhead may offset savings; skip or test last.
- **Exceeds WebP max dimension (`16,383 × 16,383`):** **`0` PNGs** (largest audited image is `3,840 × 1,200`).

### Recommended Temporary Benchmark Sample (Outside Project)
Run a future trial conversion in `/tmp/webp_bench/` on these 8 representative largest Category A & B assets (mix of opaque sky, transparent parallax, UI, and sprites):
- `assets/modes/survival/abandoned_city_v2/landmarks/bridge_elevated_full.png` (`1736×875`, `transp=True`, `2,232,560 B`)
- `assets/modes/survival/abandoned_city/sky/survival_city_sky_gradient.png` (`3840×1200`, `transp=False`, `2,110,052 B`)
- `assets/modes/survival/abandoned_city/skyline/survival_city_skyline_mid.png` (`2560×560`, `transp=True`, `1,915,183 B`)
- `assets/modes/survival/abandoned_city_v2/skyline/ruined_skyline.png` (`2688×516`, `transp=True`, `1,849,867 B`)
- `assets/ui/survival_difficulty/survival_menu_wooden_board.png` (`1600×820`, `transp=True`, `1,661,331 B`)
- `assets/environments/hell/background/sky/hell_sky_crimson_panorama.png` (`1440×720`, `transp=False`, `1,479,892 B`)
- `assets/environment/parallax/layer_02_mountains_illustrated.png` (`2560×560`, `transp=True`, `1,222,456 B`)
- `assets/environment/sky/sky_daylight_1920x1200.png` (`1920×1200`, `transp=False`, `1,077,508 B`)

---

## G. Godot & Android Compatibility

- **WebP import support:** Godot `4.8.stable` natively imports `.webp` textures as `CompressedTexture2D` (`importer="texture"`).
- **Current PNG import params:** Sampled assets use `compress/mode=0` (lossless), `mipmaps/generate=false`, `vram_texture=false`, while `project.godot` keeps `textures/vram_compression/import_etc2_astc=true`.
- **Important distinction for Android APK/AAB size:** In Godot, `compress/mode=0` compiles source PNG **and** lossless WebP into `.godot/imported/*.ctex` using Godot's internal lossless WebP/Zstd container! Therefore, **replacing source `.png` with source `.webp` reduces Git repository & source-folder size immediately, but Android exported APK/AAB size may change little or not at all** unless you test an actual export before/after (because Godot re-encodes textures into `.ctex` during import!).
- **`.import` sidecars & UIDs:** Replacing `foo.png` with `foo.webp` changes the source path, requiring new `.webp.import` files (new UIDs) and updating every direct `.png` path in `.tscn`, `.tres`, and `.gd` files — notably **including `SurvivalCollectible.gd`'s hardcoded `"%s%s%02d.png"` format string**!
- **Dynamic path risk:** `SurvivalCollectible.gd` loads `.png` by extension dynamically; if coin/fuel frames are converted without updating that format string, collectibles fail silently/error at runtime.
- **Android runtime testing required:** Verify transparent premultiplied alpha edges, shader sampling (especially `heat_distortion_shimmer.gdshader`, `molten_lava_flow.gdshader`, `vehicle_glass_overlay.gdshader`), and ETC2/ASTC export behavior on a real Android device/emulator.

---

## H. Recommended Staged Conversion Plan (Future Phase)

1. **Install or verify tools:** Optionally install `libwebp` (`cwebp`, `dwebp`, `webpmux`) or confirm `magick` (`libwebp 1.6.0`) lossless flags.
2. **Benchmark outside the repo first:** Convert the 8-image sample above into `/tmp/webp_bench/`, measure actual WebP bytes vs PNG bytes, verify exact RGBA SHA-256 identity, and test whether `.godot/imported/*.ctex` size actually shrinks!
3. **Pilot Stage 1 (small, zero-dynamic-path):** Convert top 10 largest Category B (`endless_hell` / `endless_normal`) 8-bit PNGs, update `.tscn`/`.gd` refs, reimport, run tests & visual checks.
4. **Stage 2 (Category A Survival-only):** Convert eligible 8-bit `>= 4 KiB` Category A PNGs (excluding 1-bit masks and keeping `SurvivalCollectible.gd` extension update synchronized if coin/fuel frames are ever touched).
5. **Stage 3 (Category B remaining):** Convert remaining eligible 8-bit `>= 4 KiB` Category B PNGs (skipping `nitro_boost.png` 16-bit).
6. **Do NOT auto-convert Category C or D:** Review shared assets across all teams first; audit Category D (`225` unreferenced PNGs, `16.31 MiB`) separately before deleting or converting.
7. **Measure real Android export delta:** Only proceed broadly if benchmark shows meaningful `.ctex` / APK / AAB savings (not just raw source PNG size).

---

## I. Unresolved Questions Before Conversion

1. **Branch confirmation:** Audit ran on **`reClean`** (`8185c76`), not `garage-and-vehicle` (`45bb750`). Confirm which branch should host any future conversion.
2. **Repository size vs exported APK/AAB size:** Since Godot stores imported lossless textures as `.ctex`, confirm whether the primary goal is shrinking the **Git repo** or shrinking the **exported Android APK/AAB** (the latter benefits far more from VRAM compression/BasisU or PAD splitting than PNG→WebP source replacement).
3. **Category D cleanup (`225` unreferenced PNGs, `16.31 MiB`):** Confirm with Survival/Endless owners whether legacy folders (`abandoned_city_v2`, `abandoned_city`, `destroyed_city`, `wasteland`, `burning_asteroid` unused variants) are intentionally kept or safe to remove.
4. **Category C ownership (`37` shared PNGs, `5.92 MiB`):** Confirm which team owns shared assets like `fuel_can.png`, `dove_atlas.png`, `endless_hud_*.png`, `coin_rotate_*.png`, and `layer_04_forest_illustrated.png`.
5. **`spark_01.png` (`44 KiB`) classification:** Flagged as `shared_with_other` because `HeavenExitBreak.tscn` / `HeavenGuardian.tscn` matched outside `scenes/environment/heaven/` in the heuristic; verify manually if it is Endless-Heaven-exclusive.

---

## J. Final Recommendation

- **Safe candidates for a future benchmark & staged conversion:** **`394` 8-bit PNGs `>= 4 KiB`** across Category A (Survival-only, excl. 4× 1-bit & tiny) and Category B (Endless-only, excl. `nitro_boost.png` 16-bit & tiny), totaling **`57.33 MiB`** of source PNGs.
- **Do NOT convert:** `assets/effects/nitro/nitro_boost.png` (`16-bit`), the `4` 1-bit masks, all `37` **Category C** shared PNGs, all `265` **Category D** unclear/unreferenced PNGs, and all **Indian Roadways** assets.
- **Stop here:** Waiting for user approval and branch confirmation before running any WebP benchmark or conversion.

---

## C & D. Complete PNG Inventory & Classification (All 779 Audited Files)

### Category A — Safe Survival-Only Candidates (346 PNGs, 44.92 MiB)

| Path | Bytes | MiB | W×H | Depth/CS | Alpha / Transp | Classification / Reason | Refs (sample) |
|---|---:|---:|---|---|---|---|---|
| `assets/modes/survival/abandoned_city_v2/landmarks/bridge_elevated_full.png` | `2,232,560` | `2.13` | `1736×875` | `8b/sRGB` | `Y / Y` | `survival_only` | scenes/environment/survival/destroyed_city_environment.tscn |
| `assets/modes/survival/abandoned_city/sky/survival_city_sky_gradient.png` | `2,110,052` | `2.01` | `3840×1200` | `8b/sRGB` | `N / N` | `survival_only` | scenes/environment/survival/destroyed_city_environment.tscn |
| `assets/modes/survival/abandoned_city/skyline/survival_city_skyline_mid.png` | `1,915,183` | `1.83` | `2560×560` | `8b/sRGB` | `Y / Y` | `survival_only` | scenes/environment/survival/destroyed_city_environment.tscn |
| `assets/modes/survival/abandoned_city_v2/skyline/ruined_skyline.png` | `1,849,867` | `1.76` | `2688×516` | `8b/sRGB` | `Y / Y` | `survival_only` | scenes/environment/survival/destroyed_city_environment.tscn |
| `assets/ui/survival_difficulty/survival_menu_wooden_board.png` | `1,661,331` | `1.58` | `1600×820` | `8b/sRGB` | `Y / Y` | `survival_only` | scenes/ui/survival/SurvivalDifficultyMenu.tscn |
| `assets/modes/survival/abandoned_city_v2/landmarks/water_tower.png` | `1,553,861` | `1.48` | `634×1359` | `8b/sRGB` | `Y / Y` | `survival_only` | scenes/environment/survival/destroyed_city_environment.tscn |
| `assets/environment/survival/finish_line/finish_sky.png` | `1,474,160` | `1.41` | `1774×887` | `8b/sRGB` | `Y / N` | `survival_only` | scenes/modes/survival/finish/SurvivalFinishLine.tscn |
| `assets/obstacles/survival/foods/murukku/murukku.png` | `1,359,020` | `1.30` | `933×933` | `8b/sRGB` | `Y / Y` | `survival_only` | scenes/modes/survival/obstacles/murukku_obstacle.tscn |
| `assets/ui/survival_hud/survival_popup_extra_chance.png` | `1,217,972` | `1.16` | `1691×645` | `8b/sRGB` | `Y / Y` | `survival_only` | scenes/modes/survival/Survival.tscn, scripts/ui/game_hud.gd [dir] |
| `assets/ui/survival_hud/survival_popup_game_over.png` | `1,158,133` | `1.10` | `1363×755` | `8b/sRGB` | `Y / Y` | `survival_only` | scenes/modes/survival/Survival.tscn, scripts/ui/game_hud.gd [dir] |
| `assets/obstacles/survival/foods/jalebi/jalebi.png` | `1,080,230` | `1.03` | `902×903` | `8b/sRGB` | `Y / Y` | `survival_only` | scenes/modes/survival/obstacles/jalebi_obstacle.tscn |
| `assets/obstacles/survival/foods/vada/vada.png` | `833,240` | `0.79` | `792×792` | `8b/sRGB` | `Y / Y` | `survival_only` | scenes/modes/survival/obstacles/vada_obstacle.tscn |
| `assets/modes/survival/abandoned_city_v2/vegetation/veg_00.png` | `772,126` | `0.74` | `673×714` | `8b/sRGB` | `Y / Y` | `survival_only` | scenes/environment/survival/destroyed_city_environment.tscn, scripts/terrain/AbandonedCityTerrainVisuals.gd |
| `assets/obstacles/survival/foods/pani_puri/pani_puri.png` | `748,136` | `0.71` | `766×764` | `8b/sRGB` | `Y / Y` | `survival_only` | scenes/modes/survival/obstacles/pani_puri_obstacle.tscn |
| `assets/obstacles/survival/foods/samosa/samosa.png` | `736,879` | `0.70` | `859×800` | `8b/sRGB` | `Y / Y` | `survival_only` | scenes/modes/survival/obstacles/samosa_obstacle.tscn |
| `assets/modes/survival/abandoned_city_v2/vegetation/veg_01.png` | `615,768` | `0.59` | `552×682` | `8b/sRGB` | `Y / Y` | `survival_only` | scripts/terrain/AbandonedCityTerrainVisuals.gd |
| `assets/obstacles/survival/foods/idli/idli.png` | `595,651` | `0.57` | `870×870` | `8b/sRGB` | `Y / Y` | `survival_only` | scenes/modes/survival/obstacles/idli_obstacle.tscn |
| `assets/obstacles/survival/foods/pani_puri/pani_puri_cluster.png` | `575,208` | `0.55` | `863×677` | `8b/sRGB` | `Y / Y` | `survival_only` | scenes/modes/survival/obstacles/pani_puri_obstacle.tscn |
| `assets/modes/survival/abandoned_city_v2/walls/prop_04.png` | `532,776` | `0.51` | `821×332` | `8b/sRGB` | `Y / Y` | `survival_only` | scripts/terrain/AbandonedCityTerrainVisuals.gd |
| `assets/modes/survival/abandoned_city_v2/walls/prop_03.png` | `519,853` | `0.50` | `822×321` | `8b/sRGB` | `Y / Y` | `survival_only` | scripts/terrain/AbandonedCityTerrainVisuals.gd |
| `assets/environment/survival/finish_line/finish_ground.png` | `507,944` | `0.48` | `1774×242` | `8b/sRGB` | `Y / Y` | `survival_only` | scenes/modes/survival/finish/SurvivalFinishLine.tscn |
| `assets/effects/survival/gem_shield/ground_aura_sheet.png` | `504,965` | `0.48` | `1024×512` | `8b/sRGB` | `Y / Y` | `survival_only` | scripts/modes/survival/shield/SurvivalShield.gd |
| `assets/modes/survival/abandoned_city/terrain/survival_city_wall_soil_base.png` | `494,791` | `0.47` | `512×512` | `8b/sRGB` | `N / N` | `survival_only` | scripts/terrain/AbandonedCityTerrainVisuals.gd |
| `assets/modes/survival/abandoned_city_v2/landmarks/bridge_deck_broken.png` | `494,460` | `0.47` | `730×402` | `8b/sRGB` | `Y / Y` | `survival_only` | scenes/environment/survival/destroyed_city_environment.tscn |
| `assets/obstacles/survival/foods/dosa/dosa.png` | `484,875` | `0.46` | `1142×279` | `8b/sRGB` | `Y / Y` | `survival_only` | scenes/modes/survival/obstacles/dosa_obstacle.tscn |
| `assets/modes/survival/abandoned_city/terrain/survival_city_wall_mixed_masonry.png` | `452,453` | `0.43` | `512×512` | `8b/sRGB` | `N / N` | `survival_only` | scripts/terrain/AbandonedCityTerrainVisuals.gd |
| `assets/ui/survival_difficulty/start_survival_wooden_button.png` | `418,998` | `0.40` | `1132×319` | `8b/sRGB` | `Y / Y` | `survival_only` | scenes/ui/survival/SurvivalDifficultyMenu.tscn |
| `assets/modes/survival/abandoned_city_v2/vegetation/veg_05.png` | `380,893` | `0.36` | `474×432` | `8b/sRGB` | `Y / Y` | `survival_only` | scripts/terrain/AbandonedCityTerrainVisuals.gd |
| `assets/ui/survival_difficulty/survival_mode_wooden_header.png` | `368,183` | `0.35` | `1049×299` | `8b/sRGB` | `Y / Y` | `survival_only` | scenes/ui/survival/SurvivalDifficultyMenu.tscn |
| `assets/ui/survival/shield_ready_badge_751_no_nails.png` | `357,019` | `0.34` | `543×570` | `8b/sRGB` | `Y / Y` | `survival_only` | scripts/ui/game_hud.gd |
| `assets/modes/survival/abandoned_city_v2/walls/prop_02.png` | `354,407` | `0.34` | `821×216` | `8b/sRGB` | `Y / Y` | `survival_only` | scripts/terrain/AbandonedCityTerrainVisuals.gd |
| `assets/modes/survival/abandoned_city_v2/fences/prop_08.png` | `340,182` | `0.32` | `403×340` | `8b/sRGB` | `Y / Y` | `survival_only` | scripts/terrain/AbandonedCityTerrainVisuals.gd |
| `assets/modes/survival/abandoned_city_v2/fences/prop_07.png` | `314,555` | `0.30` | `382×316` | `8b/sRGB` | `Y / Y` | `survival_only` | scripts/terrain/AbandonedCityTerrainVisuals.gd |
| `assets/ui/survival_difficulty/signboard_easy.png` | `312,107` | `0.30` | `660×445` | `8b/sRGB` | `Y / Y` | `survival_only` | scenes/ui/survival/SurvivalDifficultyMenu.tscn |
| `assets/ui/survival_difficulty/signboard_medium.png` | `310,201` | `0.30` | `676×445` | `8b/sRGB` | `Y / Y` | `survival_only` | scenes/ui/survival/SurvivalDifficultyMenu.tscn |
| `assets/ui/survival_difficulty/signboard_hard.png` | `308,871` | `0.29` | `665×445` | `8b/sRGB` | `Y / Y` | `survival_only` | scenes/ui/survival/SurvivalDifficultyMenu.tscn |
| `assets/modes/survival/abandoned_city_v2/vegetation/veg_10.png` | `304,955` | `0.29` | `368×476` | `8b/sRGB` | `Y / Y` | `survival_only` | scripts/terrain/AbandonedCityTerrainVisuals.gd |
| `assets/modes/survival/abandoned_city_v2/vegetation/veg_21.png` | `284,455` | `0.27` | `538×295` | `8b/sRGB` | `Y / Y` | `survival_only` | scenes/environment/survival/destroyed_city_environment.tscn, scripts/terrain/AbandonedCityTerrainVisuals.gd |
| `assets/environment/survival/finish_line/finish_building_right.png` | `281,024` | `0.27` | `304×638` | `8b/sRGB` | `Y / Y` | `survival_only` | scenes/modes/survival/finish/SurvivalFinishLine.tscn |
| `assets/modes/survival/abandoned_city_v2/terrain/wall_concrete_tile.png` | `276,865` | `0.26` | `440×340` | `8b/sRGB` | `Y / Y` | `survival_only` | scripts/terrain/AbandonedCityTerrainVisuals.gd |
| `assets/modes/survival/abandoned_city_v2/vegetation/veg_22.png` | `266,115` | `0.25` | `415×319` | `8b/sRGB` | `Y / Y` | `survival_only` | scripts/terrain/AbandonedCityTerrainVisuals.gd |
| `assets/modes/survival/abandoned_city_v2/vegetation/veg_12.png` | `258,837` | `0.25` | `388×372` | `8b/sRGB` | `Y / Y` | `survival_only` | scripts/terrain/AbandonedCityTerrainVisuals.gd |
| `assets/ui/survival_hud/survival_popup_wood_board.png` | `255,229` | `0.24` | `1000×488` | `8b/sRGB` | `Y / Y` | `survival_only` | scripts/ui/game_hud.gd [dir], scripts/ui/survival/SurvivalLevelCompletePanel.gd |
| `assets/modes/survival/abandoned_city_v2/vegetation/veg_13.png` | `254,797` | `0.24` | `491×287` | `8b/sRGB` | `Y / Y` | `survival_only` | scenes/environment/survival/destroyed_city_environment.tscn, scripts/terrain/AbandonedCityTerrainVisuals.gd |
| `assets/modes/survival/abandoned_city_v2/vegetation/veg_03.png` | `248,959` | `0.24` | `408×336` | `8b/sRGB` | `Y / Y` | `survival_only` | scripts/terrain/AbandonedCityTerrainVisuals.gd |
| `assets/environment/survival/finish_line/finish_dust_burst.png` | `246,388` | `0.23` | `512×370` | `8b/sRGB` | `Y / Y` | `survival_only` | scenes/modes/survival/finish/SurvivalFinishLine.tscn |
| `assets/ui/survival_difficulty/back_wooden_button.png` | `239,377` | `0.23` | `661×293` | `8b/sRGB` | `Y / Y` | `survival_only` | scenes/ui/survival/SurvivalDifficultyMenu.tscn |
| `assets/ui/survival/gem_counter_panel_blank.png` | `239,236` | `0.23` | `839×334` | `8b/sRGB` | `Y / Y` | `survival_only` | scripts/ui/game_hud.gd |
| `assets/modes/survival/abandoned_city_v2/terrain/wall_brick_tile.png` | `222,495` | `0.21` | `400×270` | `8b/sRGB` | `Y / N` | `survival_only` | scripts/terrain/AbandonedCityTerrainVisuals.gd |
| `assets/modes/survival/abandoned_city_v2/walls/prop_00.png` | `210,564` | `0.20` | `822×139` | `8b/sRGB` | `Y / Y` | `survival_only` | scripts/terrain/AbandonedCityTerrainVisuals.gd |
| `assets/modes/survival/abandoned_city_v2/walls/prop_01.png` | `208,403` | `0.20` | `821×138` | `8b/sRGB` | `Y / Y` | `survival_only` | scripts/terrain/AbandonedCityTerrainVisuals.gd |
| `assets/modes/survival/abandoned_city_v2/vegetation/veg_06.png` | `197,052` | `0.19` | `270×416` | `8b/sRGB` | `Y / Y` | `survival_only` | scripts/terrain/AbandonedCityTerrainVisuals.gd |
| `assets/ui/survival_hud/survival_hud_fuel_nitro_panel.png` | `194,872` | `0.19` | `745×245` | `8b/sRGB` | `Y / Y` | `survival_hud_skin_dir` | scripts/ui/game_hud.gd [dir] |
| `assets/survival/obstacles/rolling_giant_tire/giant_tire_large.png` | `194,129` | `0.19` | `319×320` | `8b/sRGB` | `Y / Y` | `survival_only` | scenes/modes/survival/obstacles/SurvivalRollingGiantTire.tscn |
| `assets/modes/survival/abandoned_city_v2/vegetation/veg_02.png` | `192,662` | `0.18` | `359×324` | `8b/sRGB` | `Y / Y` | `survival_only` | scenes/environment/survival/destroyed_city_environment.tscn, scripts/terrain/AbandonedCityTerrainVisuals.gd |
| `assets/environment/survival/finish_line/finish_sign_complete.png` | `187,950` | `0.18` | `618×200` | `8b/sRGB` | `Y / Y` | `survival_only` | scripts/ui/survival/SurvivalLevelCompletePanel.gd |
| `assets/effects/survival/gem_shield/crystal_facet_pattern.png` | `183,653` | `0.18` | `1024×1024` | `8b/sRGB` | `Y / Y` | `survival_only` | scripts/modes/survival/shield/SurvivalShield.gd |
| `assets/modes/survival/abandoned_city/skyline/survival_city_ruin_tower_01.png` | `180,935` | `0.17` | `239×440` | `8b/sRGB` | `Y / Y` | `survival_only` | scenes/environment/survival/destroyed_city_environment.tscn |
| `assets/effects/survival/gem_shield/activation_burst_sheet.png` | `178,350` | `0.17` | `512×512` | `8b/sRGB` | `Y / Y` | `survival_only` | scripts/modes/survival/shield/SurvivalShield.gd |
| `assets/modes/survival/abandoned_city_v2/debris/prop_18.png` | `177,123` | `0.17` | `402×215` | `8b/sRGB` | `Y / Y` | `survival_only` | scripts/terrain/AbandonedCityTerrainVisuals.gd |
| `assets/modes/survival/abandoned_city_v2/vegetation/veg_17.png` | `173,110` | `0.17` | `388×235` | `8b/sRGB` | `Y / Y` | `survival_only` | scripts/terrain/AbandonedCityTerrainVisuals.gd |
| `assets/survival/obstacles/falling_concrete_chunks/concrete_impact.png` | `167,740` | `0.16` | `314×256` | `8b/sRGB` | `Y / Y` | `survival_only` | scenes/modes/survival/obstacles/SurvivalFallingConcreteChunks.tscn |
| `assets/modes/survival/abandoned_city_v2/landmarks/bridge_pillar_tall.png` | `167,309` | `0.16` | `216×533` | `8b/sRGB` | `Y / Y` | `survival_only` | scenes/environment/survival/destroyed_city_environment.tscn |
| `assets/modes/survival/abandoned_city_v2/debris/prop_28.png` | `164,518` | `0.16` | `392×210` | `8b/sRGB` | `Y / Y` | `survival_only` | scripts/terrain/AbandonedCityTerrainVisuals.gd |
| `assets/modes/survival/abandoned_city_v2/terrain/road_crust_tile.png` | `163,606` | `0.16` | `1080×74` | `8b/sRGB` | `Y / Y` | `survival_only` | scripts/terrain/AbandonedCityTerrainVisuals.gd |
| `assets/environment/survival/finish_line/finish_sparks.png` | `160,764` | `0.15` | `512×373` | `8b/sRGB` | `Y / Y` | `survival_only` | scenes/modes/survival/finish/SurvivalFinishLine.tscn |
| `assets/environment/survival/finish_line/finish_building_left.png` | `155,888` | `0.15` | `165×646` | `8b/sRGB` | `Y / Y` | `survival_only` | scenes/modes/survival/finish/SurvivalFinishLine.tscn |
| `assets/effects/survival/gem_shield/shield_white_rim.png` | `153,222` | `0.15` | `556×556` | `8b/sRGB` | `Y / Y` | `survival_only` | scripts/modes/survival/shield/SurvivalShield.gd |
| `assets/effects/survival/gem_shield/bubble_shield.png` | `152,143` | `0.15` | `1980×1280` | `8b/sRGB` | `Y / Y` | `survival_only` | scripts/modes/survival/shield/SurvivalShield.gd |
| `assets/modes/survival/abandoned_city_v2/vegetation/veg_04.png` | `148,511` | `0.14` | `273×294` | `8b/sRGB` | `Y / Y` | `survival_only` | scripts/terrain/AbandonedCityTerrainVisuals.gd |
| `assets/modes/survival/abandoned_city_v2/debris/prop_25.png` | `142,827` | `0.14` | `368×204` | `8b/sRGB` | `Y / Y` | `survival_only` | scripts/terrain/AbandonedCityTerrainVisuals.gd |
| `assets/modes/survival/abandoned_city_v2/debris/prop_14.png` | `140,191` | `0.13` | `161×543` | `8b/sRGB` | `Y / Y` | `survival_only` | scenes/environment/survival/destroyed_city_environment.tscn, scripts/terrain/AbandonedCityTerrainVisuals.gd |
| `assets/modes/survival/abandoned_city/skyline/survival_city_ruin_tower_03.png` | `140,135` | `0.13` | `187×410` | `8b/sRGB` | `Y / Y` | `survival_only` | scenes/environment/survival/destroyed_city_environment.tscn |
| `assets/modes/survival/abandoned_city_v2/landmarks/bridge_pillar_broken.png` | `139,037` | `0.13` | `278×294` | `8b/sRGB` | `Y / Y` | `survival_only` | scenes/environment/survival/destroyed_city_environment.tscn |
| `assets/obstacles/survival/burning_asteroid/flaming_asteroid_512.png` | `136,956` | `0.13` | `512×512` | `8b/sRGB` | `Y / Y` | `survival_only` | scenes/modes/survival/obstacles/burning_asteroid_obstacle.tscn |
| `assets/modes/survival/abandoned_city_v2/vegetation/veg_14.png` | `136,037` | `0.13` | `314×223` | `8b/sRGB` | `Y / Y` | `survival_only` | scripts/terrain/AbandonedCityTerrainVisuals.gd |
| `assets/modes/survival/abandoned_city_v2/fences/prop_09.png` | `133,812` | `0.13` | `175×316` | `8b/sRGB` | `Y / Y` | `survival_only` | scripts/terrain/AbandonedCityTerrainVisuals.gd |
| `assets/modes/survival/abandoned_city_v2/debris/prop_15.png` | `130,544` | `0.12` | `177×558` | `8b/sRGB` | `Y / Y` | `survival_only` | scripts/terrain/AbandonedCityTerrainVisuals.gd |
| `assets/modes/survival/abandoned_city_v2/fences/prop_10.png` | `128,571` | `0.12` | `177×316` | `8b/sRGB` | `Y / Y` | `survival_only` | scripts/terrain/AbandonedCityTerrainVisuals.gd |
| `assets/environment/survival/finish_line/finish_gate_right.png` | `127,702` | `0.12` | `178×405` | `8b/sRGB` | `Y / Y` | `survival_only` | scenes/modes/survival/finish/SurvivalFinishLine.tscn |
| `assets/environment/survival/finish_line/finish_gate_left.png` | `126,455` | `0.12` | `177×405` | `8b/sRGB` | `Y / Y` | `survival_only` | scenes/modes/survival/finish/SurvivalFinishLine.tscn |
| `assets/environment/survival/finish_line/finish_sign.png` | `125,372` | `0.12` | `618×200` | `8b/sRGB` | `Y / Y` | `survival_only` | scenes/modes/survival/finish/SurvivalFinishLine.tscn |
| `assets/modes/survival/abandoned_city_v2/debris/prop_22.png` | `124,747` | `0.12` | `281×240` | `8b/sRGB` | `Y / Y` | `survival_only` | scripts/terrain/AbandonedCityTerrainVisuals.gd |
| `assets/survival/obstacles/falling_ac_unit/ac_unit_main.png` | `124,506` | `0.12` | `231×234` | `8b/sRGB` | `Y / Y` | `survival_only` | scenes/modes/survival/obstacles/SurvivalFallingACUnit.tscn |
| `assets/modes/survival/abandoned_city_v2/vegetation/veg_30.png` | `123,208` | `0.12` | `406×156` | `8b/sRGB` | `Y / Y` | `survival_only` | scripts/terrain/AbandonedCityTerrainVisuals.gd |
| `assets/survival/obstacles/falling_metal_sheet/metal_sheet_main.png` | `122,166` | `0.12` | `236×260` | `8b/sRGB` | `Y / Y` | `survival_only` | scenes/modes/survival/obstacles/SurvivalFallingMetalSheet.tscn |
| `assets/modes/survival/abandoned_city_v2/debris/prop_20.png` | `121,193` | `0.12` | `324×198` | `8b/sRGB` | `Y / Y` | `survival_only` | scripts/terrain/AbandonedCityTerrainVisuals.gd |
| `assets/modes/survival/abandoned_city/skyline/survival_city_ruin_tower_02.png` | `120,254` | `0.11` | `165×390` | `8b/sRGB` | `Y / Y` | `survival_only` | scenes/environment/survival/destroyed_city_environment.tscn |
| `assets/environment/survival/wasteland/terrain/landmarks/caravan_wreck.png` | `117,097` | `0.11` | `512×512` | `8b/sRGB` | `Y / Y` | `survival_only` | scripts/terrain/WastelandTerrainVisuals.gd |
| `assets/survival/obstacles/rusty_rolling_barrel/rusty_barrel_main.png` | `116,601` | `0.11` | `292×204` | `8b/sRGB` | `Y / Y` | `survival_only` | scenes/modes/survival/obstacles/SurvivalRustyRollingBarrel.tscn |
| `assets/environment/survival/finish_line/finish_dead_tree.png` | `112,463` | `0.11` | `190×395` | `8b/sRGB` | `Y / Y` | `survival_only` | scenes/modes/survival/finish/SurvivalFinishLine.tscn |
| `assets/modes/survival/abandoned_city_v2/vegetation/veg_15.png` | `110,779` | `0.11` | `220×260` | `8b/sRGB` | `Y / Y` | `survival_only` | scripts/terrain/AbandonedCityTerrainVisuals.gd |
| `assets/modes/survival/abandoned_city_v2/debris/prop_21.png` | `110,233` | `0.11` | `314×190` | `8b/sRGB` | `Y / Y` | `survival_only` | scripts/terrain/AbandonedCityTerrainVisuals.gd |
| `assets/ui/survival_hud/survival_hud_fuel_only_panel.png` | `106,712` | `0.10` | `745×146` | `8b/sRGB` | `Y / Y` | `survival_hud_skin_dir` | scripts/ui/game_hud.gd [dir] |
| `assets/modes/survival/abandoned_city_v2/debris/prop_19.png` | `106,595` | `0.10` | `290×166` | `8b/sRGB` | `Y / Y` | `survival_only` | scripts/terrain/AbandonedCityTerrainVisuals.gd |
| `assets/modes/survival/abandoned_city_v2/vegetation/veg_34.png` | `104,139` | `0.10` | `252×194` | `8b/sRGB` | `Y / Y` | `survival_only` | scripts/terrain/AbandonedCityTerrainVisuals.gd |
| `assets/modes/survival/abandoned_city_v2/debris/prop_27.png` | `102,787` | `0.10` | `281×210` | `8b/sRGB` | `Y / Y` | `survival_only` | scripts/terrain/AbandonedCityTerrainVisuals.gd |
| `assets/environment/survival/finish_line/finish_haze.png` | `101,564` | `0.10` | `1774×400` | `8b/sRGB` | `Y / Y` | `survival_only` | scenes/modes/survival/finish/SurvivalFinishLine.tscn |
| `assets/modes/survival/abandoned_city_v2/vegetation/veg_31.png` | `101,080` | `0.10` | `315×164` | `8b/sRGB` | `Y / Y` | `survival_only` | scripts/terrain/AbandonedCityTerrainVisuals.gd |
| `assets/modes/survival/abandoned_city_v2/debris/prop_26.png` | `100,523` | `0.10` | `262×216` | `8b/sRGB` | `Y / Y` | `survival_only` | scripts/terrain/AbandonedCityTerrainVisuals.gd |
| `assets/modes/survival/abandoned_city_v2/debris/prop_16.png` | `100,482` | `0.10` | `306×196` | `8b/sRGB` | `Y / Y` | `survival_only` | scripts/terrain/AbandonedCityTerrainVisuals.gd |
| `assets/modes/survival/abandoned_city_v2/debris/prop_12.png` | `99,331` | `0.09` | `301×192` | `8b/sRGB` | `Y / Y` | `survival_only` | scripts/terrain/AbandonedCityTerrainVisuals.gd |
| `assets/modes/survival/abandoned_city_v2/debris/prop_23.png` | `94,536` | `0.09` | `278×172` | `8b/sRGB` | `Y / Y` | `survival_only` | scripts/terrain/AbandonedCityTerrainVisuals.gd |
| `assets/effects/survival/shield/obstacle_dust_effect.png` | `92,368` | `0.09` | `256×256` | `8b/sRGB` | `Y / Y` | `survival_only` | scripts/modes/survival/shield/SurvivalShield.gd |
| `assets/modes/survival/abandoned_city_v2/vegetation/veg_24.png` | `90,913` | `0.09` | `332×138` | `8b/sRGB` | `Y / Y` | `survival_only` | scripts/terrain/AbandonedCityTerrainVisuals.gd |
| `assets/modes/survival/abandoned_city_v2/vegetation/veg_32.png` | `87,496` | `0.08` | `303×136` | `8b/sRGB` | `Y / Y` | `survival_only` | scripts/terrain/AbandonedCityTerrainVisuals.gd |
| `assets/modes/survival/abandoned_city_v2/vegetation/veg_16.png` | `85,692` | `0.08` | `171×259` | `8b/sRGB` | `Y / Y` | `survival_only` | scripts/terrain/AbandonedCityTerrainVisuals.gd |
| `assets/environment/survival/wasteland/terrain/rocks/slab_ledge_25.png` | `85,543` | `0.08` | `425×180` | `8b/sRGB` | `Y / Y` | `survival_only` | scripts/terrain/WastelandTerrainVisuals.gd |
| `assets/environment/survival/wasteland/terrain/rocks/slab_ledge_23.png` | `84,372` | `0.08` | `425×180` | `8b/sRGB` | `Y / Y` | `survival_only` | scripts/terrain/WastelandTerrainVisuals.gd |
| `assets/modes/survival/abandoned_city/sky/survival_city_sunbeams.png` | `82,866` | `0.08` | `1280×720` | `8b/sRGB` | `Y / Y` | `survival_only` | scenes/environment/survival/destroyed_city_environment.tscn |
| `assets/modes/survival/abandoned_city_v2/fences/prop_11.png` | `82,372` | `0.08` | `155×316` | `8b/sRGB` | `Y / Y` | `survival_only` | scripts/terrain/AbandonedCityTerrainVisuals.gd |
| `assets/modes/survival/abandoned_city_v2/vegetation/veg_27.png` | `81,901` | `0.08` | `306×134` | `8b/sRGB` | `Y / Y` | `survival_only` | scripts/terrain/AbandonedCityTerrainVisuals.gd |
| `assets/environment/survival/wasteland/terrain/layers/surface_crust.png` | `81,129` | `0.08` | `512×512` | `8b/sRGB` | `Y / N` | `survival_only` | scripts/terrain/WastelandTerrainVisuals.gd |
| `assets/modes/survival/abandoned_city_v2/debris/prop_13.png` | `80,591` | `0.08` | `256×180` | `8b/sRGB` | `Y / Y` | `survival_only` | scripts/terrain/AbandonedCityTerrainVisuals.gd |
| `assets/modes/survival/abandoned_city_v2/debris/prop_17.png` | `79,590` | `0.08` | `245×184` | `8b/sRGB` | `Y / Y` | `survival_only` | scripts/terrain/AbandonedCityTerrainVisuals.gd |
| `assets/environment/survival/wasteland/terrain/rocks/slab_ledge_26.png` | `76,472` | `0.07` | `411×148` | `8b/sRGB` | `Y / Y` | `survival_only` | scripts/terrain/WastelandTerrainVisuals.gd |
| `assets/environment/survival/wasteland/terrain/rocks/slab_ledge_24.png` | `75,211` | `0.07` | `410×148` | `8b/sRGB` | `Y / Y` | `survival_only` | scripts/terrain/WastelandTerrainVisuals.gd |
| `assets/ui/survival_hud/survival_hud_fuel_panel.png` | `71,156` | `0.07` | `475×143` | `8b/sRGB` | `Y / Y` | `survival_hud_skin_dir` | scripts/ui/game_hud.gd [dir] |
| `assets/modes/survival/abandoned_city/foreground/survival_city_car_wreck_bg.png` | `70,879` | `0.07` | `417×135` | `8b/sRGB` | `Y / Y` | `survival_only` | scripts/terrain/AbandonedCityTerrainVisuals.gd |
| `assets/ui/survival_hud/survival_hud_speedometer.png` | `64,889` | `0.06` | `247×215` | `8b/sRGB` | `Y / Y` | `survival_hud_skin_dir` | scripts/ui/game_hud.gd [dir] |
| `assets/survival/obstacles/falling_streetlight/streetlight_impact.png` | `61,433` | `0.06` | `201×125` | `8b/sRGB` | `Y / Y` | `survival_only` | scenes/modes/survival/obstacles/SurvivalFallingStreetlight.tscn |
| `assets/effects/survival/gem_shield/glow_ring.png` | `60,327` | `0.06` | `512×512` | `8b/sRGB` | `Y / N` | `survival_only` | scripts/modes/survival/shield/SurvivalShield.gd |
| `assets/environment/survival/finish_line/finish_sign_text.png` | `60,134` | `0.06` | `530×128` | `8b/sRGB` | `Y / Y` | `survival_only` | scenes/modes/survival/finish/SurvivalFinishLine.tscn |
| `assets/modes/survival/abandoned_city/terrain/survival_city_wall_brick_patch_01.png` | `59,323` | `0.06` | `260×140` | `8b/sRGB` | `Y / Y` | `survival_only` | scripts/terrain/AbandonedCityTerrainVisuals.gd |
| `assets/environment/survival/wasteland/terrain/layers/upper_compacted_soil.png` | `58,368` | `0.06` | `512×512` | `8b/sRGB` | `Y / N` | `survival_only` | scripts/terrain/WastelandTerrainVisuals.gd |
| `assets/survival/obstacles/falling_ac_unit/ac_unit_damaged.png` | `58,136` | `0.06` | `168×135` | `8b/sRGB` | `Y / Y` | `survival_only` | scenes/modes/survival/obstacles/SurvivalFallingACUnit.tscn |
| `assets/modes/survival/abandoned_city/terrain/survival_city_wall_transition_brick_soil.png` | `56,925` | `0.05` | `512×96` | `8b/sRGB` | `Y / Y` | `survival_only` | scripts/terrain/AbandonedCityTerrainVisuals.gd |
| `assets/ui/survival_hud/survival_hud_stats_panel.png` | `56,854` | `0.05` | `458×146` | `8b/sRGB` | `Y / Y` | `survival_hud_skin_dir` | scripts/ui/game_hud.gd [dir] |
| `assets/ui/survival_difficulty/signboard_hard_highlight.png` | `55,598` | `0.05` | `665×445` | `8b/sRGB` | `Y / Y` | `survival_only` | scenes/ui/survival/SurvivalDifficultyMenu.tscn |
| `assets/ui/survival_difficulty/signboard_medium_highlight.png` | `55,530` | `0.05` | `676×445` | `8b/sRGB` | `Y / Y` | `survival_only` | scenes/ui/survival/SurvivalDifficultyMenu.tscn |
| `assets/survival/obstacles/falling_satellite_dish/satellite_dish_main.png` | `54,890` | `0.05` | `135×168` | `8b/sRGB` | `Y / Y` | `survival_only` | scenes/modes/survival/obstacles/SurvivalFallingSatelliteDish.tscn |
| `assets/survival/obstacles/rolling_giant_tire/giant_tire_dust.png` | `54,775` | `0.05` | `331×90` | `8b/sRGB` | `Y / Y` | `survival_only` | scenes/modes/survival/obstacles/SurvivalRollingGiantTire.tscn |
| `assets/modes/survival/abandoned_city/terrain/survival_city_wall_transition_concrete_brick.png` | `54,482` | `0.05` | `512×96` | `8b/sRGB` | `Y / Y` | `survival_only` | scripts/terrain/AbandonedCityTerrainVisuals.gd |
| `assets/ui/survival_difficulty/signboard_easy_highlight.png` | `54,319` | `0.05` | `660×445` | `8b/sRGB` | `Y / Y` | `survival_only` | scenes/ui/survival/SurvivalDifficultyMenu.tscn |
| `assets/environment/survival/finish_line/finish_sunburst.png` | `53,801` | `0.05` | `384×256` | `8b/sRGB` | `Y / Y` | `survival_only` | scenes/modes/survival/finish/SurvivalFinishLine.tscn |
| `assets/effects/survival/gem_shield/crystal_shard_violet.png` | `53,410` | `0.05` | `308×308` | `8b/sRGB` | `Y / Y` | `survival_only` | scripts/modes/survival/shield/SurvivalShield.gd |
| `assets/modes/survival/abandoned_city_v2/vegetation/veg_33.png` | `53,013` | `0.05` | `178×136` | `8b/sRGB` | `Y / Y` | `survival_only` | scripts/terrain/AbandonedCityTerrainVisuals.gd |
| `assets/survival/collectibles/gems/gem_purple_burst.png` | `51,520` | `0.05` | `960×192` | `8b/sRGB` | `Y / Y` | `survival_only` | scripts/modes/survival/collectibles/SurvivalGem.gd |
| `assets/survival/obstacles/falling_traffic_signal/traffic_signal_fallen.png` | `50,344` | `0.05` | `321×122` | `8b/sRGB` | `Y / Y` | `survival_only` | scenes/modes/survival/obstacles/SurvivalFallingTrafficSignal.tscn |
| `assets/effects/survival/shield/shield_impact_ring.png` | `50,323` | `0.05` | `256×256` | `8b/sRGB` | `Y / Y` | `survival_only` | scripts/modes/survival/shield/SurvivalShield.gd |
| `assets/modes/survival/abandoned_city_v2/vegetation/veg_26.png` | `48,971` | `0.05` | `271×86` | `8b/sRGB` | `Y / Y` | `survival_only` | scripts/terrain/AbandonedCityTerrainVisuals.gd |
| `assets/survival/obstacles/falling_concrete_chunks/concrete_chunk_large_01.png` | `48,812` | `0.05` | `170×126` | `8b/sRGB` | `Y / Y` | `survival_only` | scenes/modes/survival/obstacles/SurvivalFallingConcreteChunks.tscn |
| `assets/survival/obstacles/falling_satellite_dish/satellite_dish_broken.png` | `48,706` | `0.05` | `176×107` | `8b/sRGB` | `Y / Y` | `survival_only` | scenes/modes/survival/obstacles/SurvivalFallingSatelliteDish.tscn |
| `assets/survival/obstacles/falling_traffic_signal/traffic_signal_upright.png` | `48,592` | `0.05` | `130×351` | `8b/sRGB` | `Y / Y` | `survival_only` | scenes/modes/survival/obstacles/SurvivalFallingTrafficSignal.tscn |
| `assets/survival/obstacles/falling_traffic_signal/traffic_signal_lean_02.png` | `48,187` | `0.05` | `211×334` | `8b/sRGB` | `Y / Y` | `survival_only` | scenes/modes/survival/obstacles/SurvivalFallingTrafficSignal.tscn |
| `assets/modes/survival/abandoned_city/terrain/survival_city_wall_brick_patch_02.png` | `47,920` | `0.05` | `220×130` | `8b/sRGB` | `Y / Y` | `survival_only` | scripts/terrain/AbandonedCityTerrainVisuals.gd |
| `assets/survival/obstacles/rusty_rolling_barrel/rusty_barrel_damaged.png` | `47,126` | `0.04` | `173×114` | `8b/sRGB` | `Y / Y` | `survival_only` | scenes/modes/survival/obstacles/SurvivalRustyRollingBarrel.tscn |
| `assets/survival/obstacles/falling_traffic_signal/traffic_signal_lean_03.png` | `46,613` | `0.04` | `266×257` | `8b/sRGB` | `Y / Y` | `survival_only` | scenes/modes/survival/obstacles/SurvivalFallingTrafficSignal.tscn |
| `assets/ui/survival_hud/shield_timer_ring.png` | `46,403` | `0.04` | `256×256` | `8b/sRGB` | `Y / Y` | `survival_only` | scripts/ui/game_hud.gd [dir], scripts/ui/survival/ShieldTimerRing.gd |
| `assets/survival/obstacles/falling_traffic_signal/traffic_signal_lean_01.png` | `46,205` | `0.04` | `155×350` | `8b/sRGB` | `Y / Y` | `survival_only` | scenes/modes/survival/obstacles/SurvivalFallingTrafficSignal.tscn |
| `assets/survival/obstacles/falling_ac_unit/ac_unit_pose_04.png` | `45,726` | `0.04` | `127×141` | `8b/sRGB` | `Y / Y` | `survival_only` | scenes/modes/survival/obstacles/SurvivalFallingACUnit.tscn |
| `assets/environment/survival/wasteland/terrain/layers/middle_reddish_earth.png` | `44,440` | `0.04` | `512×512` | `8b/sRGB` | `Y / N` | `survival_only` | scripts/terrain/WastelandTerrainVisuals.gd |
| `assets/modes/survival/abandoned_city/sky/survival_city_haze.png` | `44,440` | `0.04` | `1024×360` | `8b/sRGB` | `Y / Y` | `survival_only` | scenes/environment/survival/destroyed_city_environment.tscn |
| `assets/survival/obstacles/falling_ac_unit/ac_unit_pose_03.png` | `44,044` | `0.04` | `132×132` | `8b/sRGB` | `Y / Y` | `survival_only` | scenes/modes/survival/obstacles/SurvivalFallingACUnit.tscn |
| `assets/survival/obstacles/rusty_rolling_barrel/rusty_barrel_variant_02.png` | `43,635` | `0.04` | `166×116` | `8b/sRGB` | `Y / Y` | `survival_only` | scenes/modes/survival/obstacles/SurvivalRustyRollingBarrel.tscn |
| `assets/survival/obstacles/rusty_rolling_barrel/rusty_barrel_variant_03.png` | `43,295` | `0.04` | `164×117` | `8b/sRGB` | `Y / Y` | `survival_only` | scenes/modes/survival/obstacles/SurvivalRustyRollingBarrel.tscn |
| `assets/survival/obstacles/falling_metal_sheet/metal_sheet_pose_03.png` | `42,379` | `0.04` | `143×126` | `8b/sRGB` | `Y / Y` | `survival_only` | scenes/modes/survival/obstacles/SurvivalFallingMetalSheet.tscn |
| `assets/modes/survival/abandoned_city/sky/survival_city_cloud_01.png` | `42,351` | `0.04` | `617×210` | `8b/sRGB` | `Y / Y` | `survival_only` | scenes/environment/survival/destroyed_city_environment.tscn |
| `assets/modes/survival/abandoned_city/sky/survival_city_cloud_02.png` | `42,234` | `0.04` | `579×210` | `8b/sRGB` | `Y / Y` | `survival_only` | scenes/environment/survival/destroyed_city_environment.tscn |
| `assets/survival/obstacles/falling_metal_sheet/metal_sheet_pose_02.png` | `42,214` | `0.04` | `135×139` | `8b/sRGB` | `Y / Y` | `survival_only` | scenes/modes/survival/obstacles/SurvivalFallingMetalSheet.tscn |
| `assets/survival/obstacles/falling_ac_unit/ac_unit_impact.png` | `41,637` | `0.04` | `110×144` | `8b/sRGB` | `Y / Y` | `survival_only` | scenes/modes/survival/obstacles/SurvivalFallingACUnit.tscn |
| `assets/survival/obstacles/falling_metal_sheet/metal_sheet_impact.png` | `40,552` | `0.04` | `112×140` | `8b/sRGB` | `Y / Y` | `survival_only` | scenes/modes/survival/obstacles/SurvivalFallingMetalSheet.tscn |
| `assets/survival/obstacles/falling_satellite_dish/satellite_dish_pose_02.png` | `39,912` | `0.04` | `118×140` | `8b/sRGB` | `Y / Y` | `survival_only` | scenes/modes/survival/obstacles/SurvivalFallingSatelliteDish.tscn |
| `assets/effects/survival/shield/shield_spark_particles.png` | `39,434` | `0.04` | `256×256` | `8b/sRGB` | `Y / Y` | `survival_only` | scripts/modes/survival/shield/SurvivalShield.gd |
| `assets/survival/obstacles/falling_metal_sheet/metal_sheet_pose_04.png` | `39,395` | `0.04` | `126×138` | `8b/sRGB` | `Y / Y` | `survival_only` | scenes/modes/survival/obstacles/SurvivalFallingMetalSheet.tscn |
| `assets/survival/obstacles/falling_satellite_dish/satellite_dish_pose_03.png` | `38,361` | `0.04` | `117×135` | `8b/sRGB` | `Y / Y` | `survival_only` | scenes/modes/survival/obstacles/SurvivalFallingSatelliteDish.tscn |
| `assets/survival/obstacles/falling_satellite_dish/satellite_dish_pose_04.png` | `37,889` | `0.04` | `118×133` | `8b/sRGB` | `Y / Y` | `survival_only` | scenes/modes/survival/obstacles/SurvivalFallingSatelliteDish.tscn |
| `assets/survival/obstacles/falling_ac_unit/ac_unit_pose_02.png` | `37,787` | `0.04` | `127×116` | `8b/sRGB` | `Y / Y` | `survival_only` | scenes/modes/survival/obstacles/SurvivalFallingACUnit.tscn |
| `assets/modes/survival/abandoned_city/sky/survival_city_cloud_03.png` | `37,135` | `0.04` | `573×195` | `8b/sRGB` | `Y / Y` | `survival_only` | scenes/environment/survival/destroyed_city_environment.tscn |
| `assets/environment/survival/finish_line/finish_barricade_left.png` | `36,725` | `0.04` | `170×113` | `8b/sRGB` | `Y / Y` | `survival_only` | scenes/modes/survival/finish/SurvivalFinishLine.tscn |
| `assets/survival/obstacles/falling_metal_sheet/metal_sheet_landed.png` | `36,279` | `0.03` | `176×81` | `8b/sRGB` | `Y / Y` | `survival_only` | scenes/modes/survival/obstacles/SurvivalFallingMetalSheet.tscn |
| `assets/survival/obstacles/rusty_rolling_barrel/rusty_barrel_impact.png` | `35,894` | `0.03` | `244×66` | `8b/sRGB` | `Y / Y` | `survival_only` | scenes/modes/survival/obstacles/SurvivalRustyRollingBarrel.tscn |
| `assets/effects/survival/shield/obstacle_deflect_flash.png` | `35,854` | `0.03` | `192×192` | `8b/sRGB` | `Y / Y` | `survival_only` | scripts/modes/survival/shield/SurvivalShield.gd |
| `assets/ui/survival_hud/survival_hud_coin_panel.png` | `35,628` | `0.03` | `232×111` | `8b/sRGB` | `Y / Y` | `survival_hud_skin_dir` | scripts/ui/game_hud.gd [dir] |
| `assets/survival/obstacles/falling_metal_sheet/metal_sheet_pose_05.png` | `35,570` | `0.03` | `118×132` | `8b/sRGB` | `Y / Y` | `survival_only` | scenes/modes/survival/obstacles/SurvivalFallingMetalSheet.tscn |
| `assets/ui/survival_hud/survival_hud_brake.png` | `35,514` | `0.03` | `149×152` | `8b/sRGB` | `Y / Y` | `survival_hud_skin_dir` | scripts/ui/game_hud.gd [dir] |
| `assets/ui/survival_hud/survival_hud_gas.png` | `35,115` | `0.03` | `148×166` | `8b/sRGB` | `Y / Y` | `survival_hud_skin_dir` | scripts/ui/game_hud.gd [dir] |
| `assets/survival/obstacles/falling_ac_unit/ac_unit_pose_05.png` | `35,041` | `0.03` | `123×107` | `8b/sRGB` | `Y / Y` | `survival_only` | scenes/modes/survival/obstacles/SurvivalFallingACUnit.tscn |
| `assets/survival/obstacles/falling_concrete_chunks/concrete_chunk_large_02.png` | `34,837` | `0.03` | `123×125` | `8b/sRGB` | `Y / Y` | `survival_only` | scenes/modes/survival/obstacles/SurvivalFallingConcreteChunks.tscn |
| `assets/environment/survival/finish_line/finish_barricade_right.png` | `34,625` | `0.03` | `162×106` | `8b/sRGB` | `Y / Y` | `survival_only` | scenes/modes/survival/finish/SurvivalFinishLine.tscn |
| `assets/survival/obstacles/falling_satellite_dish/satellite_dish_pose_05.png` | `34,416` | `0.03` | `122×114` | `8b/sRGB` | `Y / Y` | `survival_only` | scenes/modes/survival/obstacles/SurvivalFallingSatelliteDish.tscn |
| `assets/survival/obstacles/falling_streetlight/streetlight_upright.png` | `33,396` | `0.03` | `167×320` | `8b/sRGB` | `Y / Y` | `survival_only` | scenes/modes/survival/obstacles/SurvivalFallingStreetlight.tscn |
| `assets/obstacles/survival/burning_asteroid/04_warm_glow/warm_asteroid_glow_256.png` | `32,815` | `0.03` | `256×256` | `8b/sRGB` | `Y / Y` | `survival_only` | scenes/modes/survival/obstacles/burning_asteroid_obstacle.tscn |
| `assets/survival/obstacles/falling_concrete_chunks/concrete_chunk_large_03.png` | `32,532` | `0.03` | `120×121` | `8b/sRGB` | `Y / Y` | `survival_only` | scenes/modes/survival/obstacles/SurvivalFallingConcreteChunks.tscn |
| `assets/ui/survival_hud/survival_hud_brake_pressed.png` | `32,457` | `0.03` | `149×152` | `8b/sRGB` | `Y / Y` | `survival_hud_skin_dir` | scripts/ui/game_hud.gd [dir] |
| `assets/ui/survival_hud/survival_hud_gas_pressed.png` | `32,021` | `0.03` | `148×166` | `8b/sRGB` | `Y / Y` | `survival_hud_skin_dir` | scripts/ui/game_hud.gd [dir] |
| `assets/obstacles/survival/foods/coconut/coconut.png` | `31,961` | `0.03` | `256×248` | `8b/sRGB` | `Y / Y` | `survival_only` | scenes/modes/survival/obstacles/coconut_obstacle.tscn |
| `assets/effects/survival/shield/shield_hit_flash.png` | `31,704` | `0.03` | `256×256` | `8b/sRGB` | `Y / Y` | `survival_only` | scripts/modes/survival/shield/SurvivalShield.gd |
| `assets/environment/survival/wasteland/terrain/layers/lower_dark_bedrock.png` | `30,843` | `0.03` | `512×512` | `8b/sRGB` | `Y / N` | `survival_only` | scripts/terrain/WastelandTerrainVisuals.gd |
| `assets/obstacles/survival/burning_asteroid/burning_asteroid_impact_effect.png` | `30,723` | `0.03` | `260×180` | `8b/sRGB` | `Y / Y` | `survival_only` | scripts/components/survival_obstacles/burning_asteroid.gd |
| `assets/survival/collectibles/fuel/fuel_pop_01.png` | `30,563` | `0.03` | `256×256` | `8b/sRGB` | `Y / Y` | `survival_dynamic_dir` | scripts/modes/survival/collectibles/SurvivalCollectible.gd [dir] |
| `assets/survival/obstacles/falling_streetlight/streetlight_lean_02.png` | `30,192` | `0.03` | `221×279` | `8b/sRGB` | `Y / Y` | `survival_only` | scenes/modes/survival/obstacles/SurvivalFallingStreetlight.tscn |
| `assets/survival/obstacles/falling_streetlight/streetlight_lean_03.png` | `29,876` | `0.03` | `274×240` | `8b/sRGB` | `Y / Y` | `survival_only` | scenes/modes/survival/obstacles/SurvivalFallingStreetlight.tscn |
| `assets/ui/survival_hud/survival_hud_pause.png` | `29,584` | `0.03` | `165×149` | `8b/sRGB` | `Y / Y` | `survival_hud_skin_dir` | scripts/ui/game_hud.gd [dir] |
| `assets/survival/obstacles/falling_streetlight/streetlight_lean_01.png` | `29,379` | `0.03` | `167×307` | `8b/sRGB` | `Y / Y` | `survival_only` | scenes/modes/survival/obstacles/SurvivalFallingStreetlight.tscn |
| `assets/survival/collectibles/fuel/fuel_frame_02.png` | `29,297` | `0.03` | `256×256` | `8b/sRGB` | `Y / Y` | `survival_dynamic_dir` | scripts/modes/survival/collectibles/SurvivalCollectible.gd [dir] |
| `assets/survival/collectibles/fuel/fuel_frame_03.png` | `29,297` | `0.03` | `256×256` | `8b/sRGB` | `Y / Y` | `survival_dynamic_dir` | scripts/modes/survival/collectibles/SurvivalCollectible.gd [dir] |
| `assets/environment/survival/finish_line/finish_footing_left.png` | `28,476` | `0.03` | `165×99` | `8b/sRGB` | `Y / Y` | `survival_only` | scenes/modes/survival/finish/SurvivalFinishLine.tscn |
| `assets/effects/survival/shield/obstacle_bounce_effect.png` | `27,710` | `0.03` | `192×192` | `8b/sRGB` | `Y / Y` | `survival_only` | scripts/modes/survival/shield/SurvivalShield.gd |
| `assets/effects/survival/gem_shield/soft_glow_dot.png` | `27,583` | `0.03` | `512×512` | `8b/sRGB` | `N / N` | `survival_only` | scripts/modes/survival/shield/SurvivalShield.gd |
| `assets/ui/survival_hud/survival_hud_pause_pressed.png` | `27,480` | `0.03` | `165×149` | `8b/sRGB` | `Y / Y` | `survival_hud_skin_dir` | scripts/ui/game_hud.gd [dir] |
| `assets/environment/survival/finish_line/finish_footing_right.png` | `27,052` | `0.03` | `165×99` | `8b/sRGB` | `Y / Y` | `survival_only` | scenes/modes/survival/finish/SurvivalFinishLine.tscn |
| `assets/survival/collectibles/fuel/fuel_frame_05.png` | `26,949` | `0.03` | `256×256` | `8b/sRGB` | `Y / Y` | `survival_dynamic_dir` | scripts/modes/survival/collectibles/SurvivalCollectible.gd [dir] |
| `assets/survival/collectibles/fuel/fuel_frame_06.png` | `26,949` | `0.03` | `256×256` | `8b/sRGB` | `Y / Y` | `survival_dynamic_dir` | scripts/modes/survival/collectibles/SurvivalCollectible.gd [dir] |
| `assets/environment/survival/finish_line/finish_glow_beacon.png` | `26,938` | `0.03` | `256×256` | `8b/sRGB` | `Y / Y` | `survival_only` | scenes/modes/survival/finish/SurvivalFinishLine.tscn |
| `assets/survival/obstacles/falling_streetlight/streetlight_lean_04.png` | `26,687` | `0.03` | `292×154` | `8b/sRGB` | `Y / Y` | `survival_only` | scenes/modes/survival/obstacles/SurvivalFallingStreetlight.tscn |
| `assets/survival/obstacles/falling_concrete_chunks/concrete_chunk_medium_01.png` | `25,487` | `0.02` | `117×94` | `8b/sRGB` | `Y / Y` | `survival_only` | scenes/modes/survival/obstacles/SurvivalFallingConcreteChunks.tscn |
| `assets/effects/survival/shield/obstacle_deflect_trail.png` | `25,450` | `0.02` | `256×256` | `8b/sRGB` | `Y / Y` | `survival_only` | scripts/modes/survival/shield/SurvivalShield.gd |
| `assets/survival/obstacles/falling_streetlight/streetlight_base.png` | `25,438` | `0.02` | `151×127` | `8b/sRGB` | `Y / Y` | `survival_only` | scenes/modes/survival/obstacles/SurvivalFallingStreetlight.tscn |
| `assets/effects/survival/gem_shield/star_sparkle_4pt.png` | `25,156` | `0.02` | `512×512` | `8b/sRGB` | `Y / N` | `survival_only` | scripts/modes/survival/shield/SurvivalShield.gd |
| `assets/survival/obstacles/falling_traffic_signal/traffic_signal_impact.png` | `23,812` | `0.02` | `139×68` | `8b/sRGB` | `Y / Y` | `survival_only` | scenes/modes/survival/obstacles/SurvivalFallingTrafficSignal.tscn |
| `assets/obstacles/survival/unburned_asteroid/asteroid_impact_dust_effect.png` | `23,161` | `0.02` | `220×130` | `8b/sRGB` | `Y / Y` | `survival_only` | scripts/components/survival_obstacles/unburned_asteroid.gd |
| `assets/effects/survival/gem_shield/star_sparkle_flare.png` | `21,740` | `0.02` | `512×512` | `8b/sRGB` | `N / N` | `survival_only` | scripts/modes/survival/shield/SurvivalShield.gd |
| `assets/obstacles/survival/unburned_asteroid/rotation_animation_frames/asteroid_rot_02.png` | `21,207` | `0.02` | `180×180` | `8b/sRGB` | `Y / Y` | `survival_only` | scripts/components/survival_obstacles/unburned_asteroid.gd |
| `assets/environment/survival/wasteland/terrain/vegetation/dead_tree_stump_01.png` | `21,126` | `0.02` | `256×267` | `8b/sRGB` | `Y / Y` | `survival_only` | scripts/terrain/WastelandTerrainVisuals.gd |
| `assets/obstacles/survival/unburned_asteroid/rotation_animation_frames/asteroid_rot_06.png` | `20,892` | `0.02` | `180×180` | `8b/sRGB` | `Y / Y` | `survival_only` | scripts/components/survival_obstacles/unburned_asteroid.gd |
| `assets/survival/obstacles/falling_streetlight/streetlight_fallen.png` | `20,777` | `0.02` | `168×90` | `8b/sRGB` | `Y / Y` | `survival_only` | scenes/modes/survival/obstacles/SurvivalFallingStreetlight.tscn |
| `assets/obstacles/survival/unburned_asteroid/rotation_animation_frames/asteroid_rot_08.png` | `20,563` | `0.02` | `180×180` | `8b/sRGB` | `Y / Y` | `survival_only` | scripts/components/survival_obstacles/unburned_asteroid.gd |
| `assets/obstacles/survival/unburned_asteroid/rotation_animation_frames/asteroid_rot_04.png` | `20,557` | `0.02` | `180×180` | `8b/sRGB` | `Y / Y` | `survival_only` | scripts/components/survival_obstacles/unburned_asteroid.gd |
| `assets/environment/survival/finish_line/finish_rocks_right.png` | `20,529` | `0.02` | `205×47` | `8b/sRGB` | `Y / Y` | `survival_only` | scenes/modes/survival/finish/SurvivalFinishLine.tscn |
| `assets/environment/survival/finish_line/finish_skyline.png` | `20,171` | `0.02` | `1774×420` | `8b/sRGB` | `Y / Y` | `survival_only` | scenes/modes/survival/finish/SurvivalFinishLine.tscn |
| `assets/survival/collectibles/fuel/fuel_pop_02.png` | `20,043` | `0.02` | `256×256` | `8b/sRGB` | `Y / Y` | `survival_dynamic_dir` | scripts/modes/survival/collectibles/SurvivalCollectible.gd [dir] |
| `assets/environment/survival/finish_line/finish_glow_lamp.png` | `19,286` | `0.02` | `192×192` | `8b/sRGB` | `Y / Y` | `survival_only` | scenes/modes/survival/finish/SurvivalFinishLine.tscn |
| `assets/environment/survival/finish_line/finish_hazard_right.png` | `18,568` | `0.02` | `88×123` | `8b/sRGB` | `Y / Y` | `survival_only` | scenes/modes/survival/finish/SurvivalFinishLine.tscn |
| `assets/environment/survival/finish_line/finish_hazard_left.png` | `18,505` | `0.02` | `88×123` | `8b/sRGB` | `Y / N` | `survival_only` | scenes/modes/survival/finish/SurvivalFinishLine.tscn |
| `assets/survival/obstacles/falling_satellite_dish/satellite_dish_impact.png` | `17,178` | `0.02` | `126×49` | `8b/sRGB` | `Y / Y` | `survival_only` | scenes/modes/survival/obstacles/SurvivalFallingSatelliteDish.tscn |
| `assets/survival/collectibles/fuel/fuel_pop_03.png` | `17,105` | `0.02` | `256×256` | `8b/sRGB` | `Y / Y` | `survival_dynamic_dir` | scripts/modes/survival/collectibles/SurvivalCollectible.gd [dir] |
| `assets/environment/survival/finish_line/finish_beacon.png` | `16,258` | `0.02` | `96×85` | `8b/sRGB` | `Y / Y` | `survival_only` | scenes/modes/survival/finish/SurvivalFinishLine.tscn |
| `assets/obstacles/survival/burning_asteroid/02_fire_sparks_particles/spark_ember_star.png` | `16,033` | `0.02` | `128×128` | `8b/sRGB` | `Y / Y` | `survival_only` | scenes/modes/survival/obstacles/burning_asteroid_obstacle.tscn |
| `assets/environment/survival/wasteland/environment/midground_totem_stump.png` | `15,582` | `0.01` | `240×280` | `8b/sRGB` | `Y / Y` | `survival_only` | scripts/terrain/WastelandTerrainVisuals.gd |
| `assets/survival/obstacles/falling_concrete_chunks/concrete_chunk_small_01.png` | `15,571` | `0.01` | `91×68` | `8b/sRGB` | `Y / Y` | `survival_only` | scenes/modes/survival/obstacles/SurvivalFallingConcreteChunks.tscn |
| `assets/survival/obstacles/falling_traffic_signal/traffic_signal_base.png` | `15,100` | `0.01` | `106×120` | `8b/sRGB` | `Y / Y` | `survival_only` | scenes/modes/survival/obstacles/SurvivalFallingTrafficSignal.tscn |
| `assets/environment/survival/wasteland/terrain/vegetation/dry_dead_branches_02.png` | `14,259` | `0.01` | `256×582` | `8b/sRGB` | `Y / Y` | `survival_only` | scripts/terrain/WastelandTerrainVisuals.gd |
| `assets/environment/survival/finish_line/finish_rocks_left.png` | `14,155` | `0.01` | `145×45` | `8b/sRGB` | `Y / Y` | `survival_only` | scenes/modes/survival/finish/SurvivalFinishLine.tscn |
| `assets/obstacles/survival/burning_asteroid/03_landing_burst/landing_burst_frame_05.png` | `14,140` | `0.01` | `256×256` | `8b/sRGB` | `Y / Y` | `survival_only` | scenes/modes/survival/hazards/landing_burst.tscn |
| `assets/survival/collectibles/fuel/fuel_frame_01.png` | `13,766` | `0.01` | `256×256` | `8b/sRGB` | `Y / Y` | `survival_dynamic_dir` | scripts/modes/survival/collectibles/SurvivalCollectible.gd [dir] |
| `assets/survival/collectibles/fuel/fuel_frame_04.png` | `13,766` | `0.01` | `256×256` | `8b/sRGB` | `Y / Y` | `survival_dynamic_dir` | scripts/modes/survival/collectibles/SurvivalCollectible.gd [dir] |
| `assets/obstacles/survival/burning_asteroid/03_landing_burst/landing_burst_frame_04.png` | `13,466` | `0.01` | `256×256` | `8b/sRGB` | `Y / Y` | `survival_only` | scenes/modes/survival/hazards/landing_burst.tscn |
| `assets/ui/survival_difficulty/survival_menu_press_start.png` | `13,378` | `0.01` | `794×222` | `8b/sRGB` | `Y / Y` | `survival_only` | scenes/ui/survival/SurvivalDifficultyMenu.tscn |
| `assets/effects/survival/gem_shield/crystal_shard_pink_sheet.png` | `13,188` | `0.01` | `256×32` | `8b/sRGB` | `Y / Y` | `survival_only` | scripts/modes/survival/shield/SurvivalShield.gd |
| `assets/environment/survival/finish_line/finish_sign_bolts_brackets.png` | `12,676` | `0.01` | `618×200` | `8b/sRGB` | `Y / Y` | `survival_only` | scenes/modes/survival/finish/SurvivalFinishLine.tscn |
| `assets/survival/collectibles/gems/gem_purple_crystal.png` | `12,608` | `0.01` | `128×128` | `8b/sRGB` | `Y / Y` | `survival_only` | scenes/modes/survival/collectibles/survival_gem.tscn, scripts/modes/survival/collectibles/SurvivalGem.gd |
| `assets/ui/survival_difficulty/survival_menu_press_back.png` | `12,405` | `0.01` | `438×214` | `8b/sRGB` | `Y / Y` | `survival_only` | scenes/ui/survival/SurvivalDifficultyMenu.tscn |
| `assets/obstacles/survival/pothole/road_impact_dust_smoke_effect.png` | `12,108` | `0.01` | `200×110` | `8b/sRGB` | `Y / Y` | `survival_only` | scripts/components/survival_obstacles/pothole_hazard.gd |
| `assets/survival/collectibles/fuel/fuel_pop_04.png` | `12,042` | `0.01` | `256×256` | `8b/sRGB` | `Y / Y` | `survival_dynamic_dir` | scripts/modes/survival/collectibles/SurvivalCollectible.gd [dir] |
| `assets/environment/survival/wasteland/terrain/vegetation/dry_dead_branches_03.png` | `11,979` | `0.01` | `256×289` | `8b/sRGB` | `Y / Y` | `survival_only` | scripts/terrain/WastelandTerrainVisuals.gd |
| `assets/survival/collectibles/fuel/fuel_pop_05.png` | `11,838` | `0.01` | `256×256` | `8b/sRGB` | `Y / Y` | `survival_dynamic_dir` | scripts/modes/survival/collectibles/SurvivalCollectible.gd [dir] |
| `assets/environment/survival/wasteland/terrain/cracks/dusty_worn_patch_01.png` | `11,341` | `0.01` | `220×72` | `8b/sRGB` | `Y / Y` | `survival_only` | scripts/terrain/WastelandTerrainVisuals.gd |
| `assets/survival/collectibles/fuel/fuel_pop_06.png` | `11,136` | `0.01` | `256×256` | `8b/sRGB` | `Y / Y` | `survival_dynamic_dir` | scripts/modes/survival/collectibles/SurvivalCollectible.gd [dir] |
| `assets/ui/survival_hud/shield_timer_icon.png` | `10,670` | `0.01` | `64×64` | `8b/sRGB` | `Y / Y` | `survival_hud_skin_dir` | scripts/ui/game_hud.gd [dir] |
| `assets/obstacles/survival/burning_asteroid/03_landing_burst/landing_burst_frame_03.png` | `10,426` | `0.01` | `256×256` | `8b/sRGB` | `Y / Y` | `survival_only` | scenes/modes/survival/hazards/landing_burst.tscn |
| `assets/obstacles/survival/burning_asteroid/01_animated_flame_trail/flame_trail_frame_03.png` | `10,104` | `0.01` | `256×256` | `8b/sRGB` | `Y / Y` | `survival_only` | scenes/modes/survival/obstacles/burning_asteroid_obstacle.tscn |
| `assets/environment/survival/finish_line/finish_lamp_right.png` | `10,057` | `0.01` | `70×73` | `8b/sRGB` | `Y / Y` | `survival_only` | scenes/modes/survival/finish/SurvivalFinishLine.tscn |
| `assets/obstacles/survival/burning_asteroid/01_animated_flame_trail/flame_trail_frame_02.png` | `10,049` | `0.01` | `256×256` | `8b/sRGB` | `Y / Y` | `survival_only` | scenes/modes/survival/obstacles/burning_asteroid_obstacle.tscn |
| `assets/environment/survival/wasteland/terrain/vegetation/dry_dead_branches_01.png` | `10,018` | `0.01` | `256×272` | `8b/sRGB` | `Y / Y` | `survival_only` | scripts/terrain/WastelandTerrainVisuals.gd |
| `assets/environment/survival/finish_line/finish_lamp_left.png` | `10,012` | `0.01` | `70×73` | `8b/sRGB` | `Y / Y` | `survival_only` | scenes/modes/survival/finish/SurvivalFinishLine.tscn |
| `assets/modes/survival/abandoned_city/sky/survival_city_cloud_wisp_02.png` | `9,909` | `0.01` | `262×95` | `8b/sRGB` | `Y / Y` | `survival_only` | scenes/environment/survival/destroyed_city_environment.tscn |
| `assets/obstacles/survival/burning_asteroid/02_fire_sparks_particles/spark_diamond_glow.png` | `9,799` | `0.01` | `128×128` | `8b/sRGB` | `Y / Y` | `survival_only` | scenes/modes/survival/hazards/landing_burst.tscn |
| `assets/obstacles/survival/burning_asteroid/01_animated_flame_trail/flame_trail_frame_04.png` | `9,687` | `0.01` | `256×256` | `8b/sRGB` | `Y / Y` | `survival_only` | scenes/modes/survival/obstacles/burning_asteroid_obstacle.tscn |
| `assets/ui/survival_difficulty/survival_menu_glow_easy.png` | `9,670` | `0.01` | `636×316` | `8b/sRGB` | `Y / Y` | `survival_only` | scenes/ui/survival/SurvivalDifficultyMenu.tscn |
| `assets/ui/survival_difficulty/survival_menu_glow_medium.png` | `9,667` | `0.01` | `630×316` | `8b/sRGB` | `Y / Y` | `survival_only` | scenes/ui/survival/SurvivalDifficultyMenu.tscn |
| `assets/obstacles/survival/burning_asteroid/01_animated_flame_trail/flame_trail_frame_05.png` | `9,665` | `0.01` | `256×256` | `8b/sRGB` | `Y / Y` | `survival_only` | scenes/modes/survival/obstacles/burning_asteroid_obstacle.tscn |
| `assets/ui/survival_difficulty/survival_menu_glow_hard.png` | `9,601` | `0.01` | `650×316` | `8b/sRGB` | `Y / Y` | `survival_only` | scenes/ui/survival/SurvivalDifficultyMenu.tscn |
| `assets/obstacles/survival/burning_asteroid/01_animated_flame_trail/flame_trail_frame_06.png` | `9,483` | `0.01` | `256×256` | `8b/sRGB` | `Y / Y` | `survival_only` | scenes/modes/survival/obstacles/burning_asteroid_obstacle.tscn |
| `assets/obstacles/survival/burning_asteroid/01_animated_flame_trail/flame_trail_frame_08.png` | `9,450` | `0.01` | `256×256` | `8b/sRGB` | `Y / Y` | `survival_only` | scenes/modes/survival/obstacles/burning_asteroid_obstacle.tscn |
| `assets/obstacles/survival/burning_asteroid/01_animated_flame_trail/flame_trail_frame_01.png` | `9,251` | `0.01` | `256×256` | `8b/sRGB` | `Y / Y` | `survival_only` | scenes/modes/survival/obstacles/burning_asteroid_obstacle.tscn |
| `assets/obstacles/survival/burning_asteroid/01_animated_flame_trail/flame_trail_frame_07.png` | `9,153` | `0.01` | `256×256` | `8b/sRGB` | `Y / Y` | `survival_only` | scenes/modes/survival/obstacles/burning_asteroid_obstacle.tscn |
| `assets/ui/survival_difficulty/survival_menu_glow_start.png` | `9,093` | `0.01` | `794×222` | `8b/sRGB` | `Y / Y` | `survival_only` | scenes/ui/survival/SurvivalDifficultyMenu.tscn |
| `assets/environment/survival/wasteland/terrain/cracks/dusty_worn_patch_02.png` | `8,576` | `0.01` | `200×64` | `8b/sRGB` | `Y / Y` | `survival_only` | scripts/terrain/WastelandTerrainVisuals.gd |
| `assets/ui/survival_difficulty/survival_menu_glow_back.png` | `8,310` | `0.01` | `438×214` | `8b/sRGB` | `Y / Y` | `survival_only` | scenes/ui/survival/SurvivalDifficultyMenu.tscn |
| `assets/obstacles/survival/burning_asteroid/03_landing_burst/landing_burst_frame_02.png` | `8,265` | `0.01` | `256×256` | `8b/sRGB` | `Y / Y` | `survival_only` | scenes/modes/survival/hazards/landing_burst.tscn |
| `assets/environment/survival/wasteland/terrain/vegetation/dead_bush_01.png` | `8,132` | `0.01` | `131×74` | `8b/sRGB` | `Y / Y` | `survival_only` | scripts/terrain/WastelandTerrainVisuals.gd |
| `assets/environment/survival/wasteland/terrain/bones/desert_skull_rib_skeleton.png` | `8,034` | `0.01` | `150×51` | `8b/sRGB` | `Y / Y` | `survival_only` | scripts/terrain/WastelandTerrainVisuals.gd |
| `assets/obstacles/survival/burning_asteroid/03_landing_burst/landing_burst_frame_06.png` | `7,988` | `0.01` | `256×256` | `8b/sRGB` | `Y / Y` | `survival_only` | scenes/modes/survival/hazards/landing_burst.tscn |
| `assets/environment/survival/wasteland/terrain/landmarks/half_buried_vehicle_wreck.png` | `7,435` | `0.01` | `280×140` | `8b/sRGB` | `Y / Y` | `survival_only` | scripts/terrain/WastelandTerrainVisuals.gd |
| `assets/environment/survival/finish_line/finish_grass_01.png` | `7,351` | `0.01` | `69×44` | `8b/sRGB` | `Y / Y` | `survival_only` | scenes/modes/survival/finish/SurvivalFinishLine.tscn |
| `assets/ui/survival_hud/hud_gem_icon.png` | `7,050` | `0.01` | `64×64` | `8b/sRGB` | `Y / Y` | `survival_hud_skin_dir` | scripts/ui/game_hud.gd [dir] |
| `assets/environment/survival/wasteland/terrain/bones/bone_platform_01.png` | `6,512` | `0.01` | `256×79` | `8b/sRGB` | `Y / Y` | `survival_only` | scripts/terrain/WastelandTerrainVisuals.gd |
| `assets/obstacles/survival/support/impact_effects/ground_contact_impact_burst.png` | `6,488` | `0.01` | `1024×1024` | `1b/sRGB` | `Y / Y` | `survival_only` | scripts/components/survival_obstacles/food_obstacle.gd |
| `assets/environment/survival/wasteland/terrain/cracks/large_crack_cluster_01.png` | `6,386` | `0.01` | `256×160` | `8b/sRGB` | `Y / Y` | `survival_only` | scripts/terrain/WastelandTerrainVisuals.gd |
| `assets/environment/survival/wasteland/terrain/rubble/buried_skull_01.png` | `6,229` | `0.01` | `160×110` | `8b/sRGB` | `Y / Y` | `survival_only` | scripts/terrain/WastelandTerrainVisuals.gd |
| `assets/survival/collectibles/gems/gem_purple_glow.png` | `6,107` | `0.01` | `128×128` | `8b/sRGB` | `Y / Y` | `survival_only` | scenes/modes/survival/collectibles/survival_gem.tscn, scripts/modes/survival/collectibles/SurvivalGem.gd |
| `assets/environment/survival/wasteland/terrain/rubble/pipe_debris_02.png` | `5,995` | `0.01` | `180×120` | `8b/sRGB` | `Y / Y` | `survival_only` | scripts/terrain/WastelandTerrainVisuals.gd |
| `assets/ui/survival_hud/survival_hud_heart_full.png` | `5,880` | `0.01` | `56×54` | `8b/sRGB` | `Y / Y` | `survival_only` | scripts/ui/game_hud.gd, scripts/ui/game_hud.gd [dir] |
| `assets/environment/survival/wasteland/terrain/shadows/contact_shadow_03.png` | `5,811` | `0.01` | `256×56` | `8b/sRGB` | `Y / Y` | `survival_only` | scripts/terrain/WastelandTerrainVisuals.gd |
| `assets/obstacles/survival/support/impact_effects/generic_collision_impact_effect.png` | `5,489` | `0.01` | `365×354` | `8b/sRGB` | `Y / Y` | `survival_only` | scripts/components/survival_obstacles/food_obstacle.gd |
| `assets/modes/survival/abandoned_city/terrain/survival_city_wall_crack_03.png` | `5,471` | `0.01` | `220×220` | `8b/sRGB` | `Y / Y` | `survival_only` | scripts/terrain/AbandonedCityTerrainVisuals.gd |
| `assets/environment/survival/wasteland/terrain/cracks/crack_overlay_64.png` | `5,408` | `0.01` | `64×64` | `8b/sRGB` | `Y / Y` | `survival_only` | scripts/terrain/WastelandTerrainVisuals.gd |
| `assets/modes/survival/abandoned_city/terrain/survival_city_wall_crack_01.png` | `5,285` | `0.01` | `220×220` | `8b/sRGB` | `Y / Y` | `survival_only` | scripts/terrain/AbandonedCityTerrainVisuals.gd |
| `assets/environment/survival/finish_line/finish_rocks_02.png` | `5,229` | `0.00` | `91×34` | `8b/sRGB` | `Y / Y` | `survival_only` | scenes/modes/survival/finish/SurvivalFinishLine.tscn |
| `assets/ui/survival_hud/survival_hud_heart_empty.png` | `4,965` | `0.00` | `56×54` | `8b/sRGB` | `Y / Y` | `survival_only` | scripts/ui/game_hud.gd, scripts/ui/game_hud.gd [dir] |
| `assets/environment/survival/wasteland/terrain/underground/embedded_stones_soil.png` | `4,929` | `0.00` | `256×96` | `8b/sRGB` | `Y / Y` | `survival_only` | scripts/terrain/WastelandTerrainVisuals.gd |
| `assets/environment/survival/wasteland/terrain/rubble/broken_slab_01.png` | `4,904` | `0.00` | `220×90` | `8b/sRGB` | `Y / Y` | `survival_only` | scripts/terrain/WastelandTerrainVisuals.gd |
| `assets/environment/survival/wasteland/terrain/vegetation/dry_grass_tuft.png` | `4,639` | `0.00` | `102×50` | `8b/sRGB` | `Y / Y` | `survival_only` | scripts/terrain/WastelandTerrainVisuals.gd |
| `assets/environment/survival/wasteland/terrain/bones/bone_platform_02.png` | `4,518` | `0.00` | `256×62` | `8b/sRGB` | `Y / Y` | `survival_only` | scripts/terrain/WastelandTerrainVisuals.gd |
| `assets/modes/survival/abandoned_city/terrain/survival_city_wall_crack_02.png` | `4,453` | `0.00` | `220×220` | `8b/sRGB` | `Y / Y` | `survival_only` | scripts/terrain/AbandonedCityTerrainVisuals.gd |
| `assets/environment/survival/wasteland/terrain/rubble/broken_concrete_chunk_01.png` | `4,323` | `0.00` | `160×96` | `8b/sRGB` | `Y / Y` | `survival_only` | scripts/terrain/WastelandTerrainVisuals.gd |
| `assets/obstacles/survival/support/impact_effects/obstacle_shadow.png` | `4,323` | `0.00` | `180×60` | `8b/sRGB` | `Y / Y` | `survival_only` | scenes/modes/survival/shadows/ground_shadow.tscn, scripts/components/survival_obstacles/ground_shadow.gd |
| `assets/modes/survival/abandoned_city/terrain/survival_city_contact_shadow_02.png` | `4,242` | `0.00` | `256×56` | `8b/sRGB` | `Y / Y` | `survival_only` | scripts/terrain/AbandonedCityTerrainVisuals.gd |
| `assets/environment/survival/wasteland/terrain/rubble/pipe_debris_01.png` | `4,197` | `0.00` | `180×90` | `8b/sRGB` | `Y / Y` | `survival_only` | scripts/terrain/WastelandTerrainVisuals.gd |
| `assets/environment/survival/wasteland/terrain/shadows/contact_shadow_01.png` | `4,069` | `0.00` | `192×48` | `8b/sRGB` | `Y / Y` | `survival_only` | scripts/terrain/WastelandTerrainVisuals.gd |
| `assets/environment/survival/wasteland/terrain/cracks/fine_crack_01.png` | `3,725` | `0.00` | `256×128` | `8b/sRGB` | `Y / Y` | `survival_only` | scripts/terrain/WastelandTerrainVisuals.gd |
| `assets/obstacles/survival/unburned_asteroid/rotation_animation_frames/asteroid_rot_01.png` | `3,608` | `0.00` | `180×180` | `8b/sRGB` | `Y / Y` | `survival_only` | scripts/components/survival_obstacles/unburned_asteroid.gd |
| `assets/obstacles/survival/unburned_asteroid/unburned_asteroid_main_sprite.png` | `3,608` | `0.00` | `180×180` | `8b/sRGB` | `Y / Y` | `survival_only` | scenes/modes/survival/obstacles/unburned_asteroid_obstacle.tscn |
| `assets/obstacles/survival/unburned_asteroid/rotation_animation_frames/asteroid_rot_05.png` | `3,598` | `0.00` | `180×180` | `8b/sRGB` | `Y / Y` | `survival_only` | scripts/components/survival_obstacles/unburned_asteroid.gd |
| `assets/obstacles/survival/unburned_asteroid/rotation_animation_frames/asteroid_rot_07.png` | `3,555` | `0.00` | `180×180` | `8b/sRGB` | `Y / Y` | `survival_only` | scripts/components/survival_obstacles/unburned_asteroid.gd |
| `assets/obstacles/survival/unburned_asteroid/rotation_animation_frames/asteroid_rot_03.png` | `3,551` | `0.00` | `180×180` | `8b/sRGB` | `Y / Y` | `survival_only` | scripts/components/survival_obstacles/unburned_asteroid.gd |
| `assets/obstacles/survival/burning_asteroid/03_landing_burst/landing_burst_frame_01.png` | `3,449` | `0.00` | `256×256` | `8b/sRGB` | `Y / Y` | `survival_only` | scenes/modes/survival/hazards/landing_burst.tscn |
| `assets/environment/survival/wasteland/terrain/rubble/broken_slab_02.png` | `3,376` | `0.00` | `190×84` | `8b/sRGB` | `Y / Y` | `survival_only` | scripts/terrain/WastelandTerrainVisuals.gd |
| `assets/modes/survival/abandoned_city/terrain/survival_city_contact_shadow_01.png` | `3,319` | `0.00` | `192×48` | `8b/sRGB` | `Y / Y` | `survival_only` | scripts/terrain/AbandonedCityTerrainVisuals.gd |
| `assets/obstacles/survival/burning_asteroid/03_landing_burst/landing_burst_frame_07.png` | `3,282` | `0.00` | `256×256` | `8b/sRGB` | `Y / Y` | `survival_only` | scenes/modes/survival/hazards/landing_burst.tscn |
| `assets/environment/survival/wasteland/terrain/cracks/fine_crack_02.png` | `3,279` | `0.00` | `256×128` | `8b/sRGB` | `Y / Y` | `survival_only` | scripts/terrain/WastelandTerrainVisuals.gd |
| `assets/modes/survival/abandoned_city/terrain/survival_city_road_crack_03.png` | `3,266` | `0.00` | `256×128` | `8b/sRGB` | `Y / Y` | `survival_only` | scripts/terrain/AbandonedCityTerrainVisuals.gd |
| `assets/modes/survival/abandoned_city/terrain/survival_city_road_crack_01.png` | `3,262` | `0.00` | `256×128` | `8b/sRGB` | `Y / Y` | `survival_only` | scripts/terrain/AbandonedCityTerrainVisuals.gd |
| `assets/environment/survival/wasteland/terrain/layers/foreground_rock_silhouette_strip.png` | `3,224` | `0.00` | `512×96` | `8b/sRGB` | `Y / Y` | `survival_only` | scripts/terrain/WastelandTerrainVisuals.gd |
| `assets/effects/survival/gem_shield/crystal_cluster_purple.png` | `3,157` | `0.00` | `160×128` | `8b/sRGB` | `Y / Y` | `survival_only` | scripts/modes/survival/shield/SurvivalShield.gd |
| `assets/survival/collectibles/gems/gem_purple_sparkle.png` | `3,030` | `0.00` | `64×64` | `8b/sRGB` | `Y / Y` | `survival_only` | scripts/modes/survival/collectibles/SurvivalGem.gd, scripts/ui/game_hud.gd |
| `assets/modes/survival/abandoned_city/terrain/survival_city_road_crack_02.png` | `2,737` | `0.00` | `256×128` | `8b/sRGB` | `Y / Y` | `survival_only` | scripts/terrain/AbandonedCityTerrainVisuals.gd |
| `assets/environment/survival/finish_line/finish_grass_02.png` | `2,699` | `0.00` | `45×23` | `8b/sRGB` | `Y / Y` | `survival_only` | scenes/modes/survival/finish/SurvivalFinishLine.tscn |
| `assets/environment/survival/finish_line/finish_gate_beam.png` | `2,569` | `0.00` | `680×84` | `8b/sRGB` | `Y / Y` | `survival_only` | scenes/modes/survival/finish/SurvivalFinishLine.tscn |
| `assets/environment/survival/wasteland/terrain/shadows/contact_shadow_02.png` | `2,568` | `0.00` | `128×36` | `8b/sRGB` | `Y / Y` | `survival_only` | scripts/terrain/WastelandTerrainVisuals.gd |
| `assets/environment/survival/wasteland/terrain/underground/pebble_cluster_01.png` | `2,481` | `0.00` | `128×48` | `8b/sRGB` | `Y / Y` | `survival_only` | scripts/terrain/WastelandTerrainVisuals.gd |
| `assets/obstacles/survival/burning_asteroid/03_landing_burst/landing_burst_frame_08.png` | `2,448` | `0.00` | `256×256` | `8b/sRGB` | `Y / Y` | `survival_only` | scenes/modes/survival/hazards/landing_burst.tscn |
| `assets/ui/survival_hud/survival_hud_speedo_hub.png` | `2,308` | `0.00` | `29×29` | `8b/sRGB` | `Y / Y` | `survival_hud_skin_dir` | scripts/ui/game_hud.gd [dir] |
| `assets/obstacles/survival/pothole/pothole_crater_road_decal.png` | `2,306` | `0.00` | `280×110` | `8b/sRGB` | `Y / Y` | `survival_only` | scenes/modes/survival/hazards/pothole_hazard.tscn |
| `assets/obstacles/survival/support/warnings/warning_marker_ground_ring.png` | `1,863` | `0.00` | `192×192` | `8b/sRGB` | `Y / Y` | `survival_only` | scenes/modes/survival/warnings/obstacle_warning.tscn |
| `assets/environment/survival/finish_line/finish_rocks_01.png` | `1,727` | `0.00` | `37×20` | `8b/sRGB` | `Y / Y` | `survival_only` | scenes/modes/survival/finish/SurvivalFinishLine.tscn |
| `assets/obstacles/survival/pothole/pothole_edge_crack_detail.png` | `1,274` | `0.00` | `300×120` | `8b/sRGB` | `Y / Y` | `survival_only` | scenes/modes/survival/hazards/pothole_hazard.tscn |
| `assets/survival/collectibles/gems/gem_purple_shard.png` | `1,133` | `0.00` | `32×60` | `8b/sRGB` | `Y / Y` | `survival_only` | scripts/modes/survival/collectibles/SurvivalGem.gd |
| `assets/environment/survival/wasteland/terrain/underground/pebble_04.png` | `1,115` | `0.00` | `48×36` | `8b/sRGB` | `Y / Y` | `survival_only` | scripts/terrain/WastelandTerrainVisuals.gd |
| `assets/environment/survival/wasteland/terrain/underground/pebble_03.png` | `1,110` | `0.00` | `48×36` | `8b/sRGB` | `Y / Y` | `survival_only` | scripts/terrain/WastelandTerrainVisuals.gd |
| `assets/environment/survival/wasteland/terrain/underground/pebble_01.png` | `1,105` | `0.00` | `48×36` | `8b/sRGB` | `Y / Y` | `survival_only` | scripts/terrain/WastelandTerrainVisuals.gd |
| `assets/environment/survival/wasteland/terrain/underground/pebble_02.png` | `1,092` | `0.00` | `48×36` | `8b/sRGB` | `Y / Y` | `survival_only` | scripts/terrain/WastelandTerrainVisuals.gd |
| `assets/environment/survival/wasteland/terrain/layers/layer_transition_upper_to_mid.png` | `1,014` | `0.00` | `512×96` | `8b/sRGB` | `Y / Y` | `survival_only` | scripts/terrain/WastelandTerrainVisuals.gd |
| `assets/environment/survival/wasteland/terrain/layers/layer_transition_mid_to_bedrock.png` | `955` | `0.00` | `512×96` | `8b/sRGB` | `Y / Y` | `survival_only` | scripts/terrain/WastelandTerrainVisuals.gd |
| `assets/obstacles/survival/support/warnings/obstacle_warning_indicator.png` | `844` | `0.00` | `128×128` | `8b/sRGB` | `Y / Y` | `survival_only` | scenes/modes/survival/warnings/obstacle_warning.tscn |
| `assets/environment/survival/finish_line/finish_debris_01.png` | `794` | `0.00` | `256×64` | `8b/sRGB` | `Y / Y` | `survival_only` | scenes/modes/survival/finish/SurvivalFinishLine.tscn |
| `assets/ui/survival_hud/shield_button_active.png` | `725` | `0.00` | `128×128` | `8b/sRGB` | `Y / Y` | `survival_hud_skin_dir` | scripts/ui/game_hud.gd [dir] |
| `assets/ui/survival_hud/shield_button_ready.png` | `716` | `0.00` | `128×128` | `8b/sRGB` | `Y / Y` | `survival_hud_skin_dir` | scripts/ui/game_hud.gd [dir] |
| `assets/ui/survival_hud/shield_button_locked.png` | `684` | `0.00` | `128×128` | `8b/sRGB` | `Y / Y` | `survival_hud_skin_dir` | scripts/ui/game_hud.gd [dir] |
| `assets/ui/survival_hud/shield_button_pressed.png` | `666` | `0.00` | `128×128` | `8b/sRGB` | `Y / Y` | `survival_hud_skin_dir` | scripts/ui/game_hud.gd [dir] |
| `assets/environment/survival/finish_line/finish_line_marker.png` | `615` | `0.00` | `320×56` | `8b/sRGB` | `Y / Y` | `survival_only` | scenes/modes/survival/finish/SurvivalFinishLine.tscn |
| `assets/ui/survival_hud/hud_gem_counter_bg.png` | `366` | `0.00` | `256×96` | `8b/sRGB` | `Y / Y` | `survival_hud_skin_dir` | scripts/ui/game_hud.gd [dir] |
| `assets/modes/survival/abandoned_city/sky/survival_city_cloud_wisp_01.png` | `224` | `0.00` | `354×105` | `1b/sRGB` | `Y / Y` | `survival_only` | scenes/environment/survival/destroyed_city_environment.tscn |
| `assets/modes/survival/abandoned_city/sky/survival_city_cloud_wisp_03.png` | `198` | `0.00` | `320×95` | `1b/sRGB` | `Y / Y` | `survival_only` | scenes/environment/survival/destroyed_city_environment.tscn |
| `assets/obstacles/survival/support/impact_effects/small_dust_impact_particles.png` | `116` | `0.00` | `16×16` | `1b/sRGB` | `Y / Y` | `survival_only` | scripts/components/survival_obstacles/food_obstacle.gd |

### Category B — Safe Endless-Only Candidates (131 PNGs, 12.60 MiB)

| Path | Bytes | MiB | W×H | Depth/CS | Alpha / Transp | Classification / Reason | Refs (sample) |
|---|---:|---:|---|---|---|---|---|
| `assets/environments/hell/background/sky/hell_sky_crimson_panorama.png` | `1,479,892` | `1.41` | `1440×720` | `8b/sRGB` | `Y / N` | `endless_hell` | scenes/environment/hell/HellEnvironment.tscn |
| `assets/environment/parallax/layer_02_mountains_illustrated.png` | `1,222,456` | `1.17` | `2560×560` | `8b/sRGB` | `Y / Y` | `endless_normal` | scenes/environment/ParallaxEnvironment.tscn |
| `assets/environment/sky/sky_daylight_1920x1200.png` | `1,077,508` | `1.03` | `1920×1200` | `8b/sRGB` | `N / N` | `endless_normal` | scenes/environment/ParallaxEnvironment.tscn |
| `assets/environments/hell/architecture/chains/hell_cavern_ceiling_chains.png` | `548,273` | `0.52` | `1600×200` | `8b/sRGB` | `Y / Y` | `endless_hell` | scenes/environment/hell/HellEnvironment.tscn |
| `assets/environments/heaven/architecture/heaven_grand_palace_v2.png` | `502,129` | `0.48` | `920×492` | `8b/sRGB` | `Y / Y` | `endless_heaven` | scenes/environment/heaven/HeavenEnvironment.tscn |
| `assets/environment/parallax/countryside_hill_meadow_tex.png` | `436,042` | `0.42` | `512×512` | `8b/sRGB` | `Y / N` | `endless_normal` | scenes/environment/ParallaxEnvironment.tscn |
| `assets/environments/hell/vfx/lava/hell_exit_lava_body_v2.png` | `345,001` | `0.33` | `512×512` | `8b/sRGB` | `Y / N` | `endless_hell` | scripts/environment/hazards/HellExitLavaWave.gd |
| `assets/environments/hell/background/distant_mountains/hell_volcanic_ridges_left.png` | `300,931` | `0.29` | `560×280` | `8b/sRGB` | `Y / N` | `endless_hell` | scenes/environment/hell/HellEnvironment.tscn |
| `assets/effects/snowfall/snowstorm_overlay.png` | `299,492` | `0.29` | `1920×1080` | `8b/sRGB` | `Y / Y` | `endless_normal` | scenes/environment/SnowfallManager.tscn |
| `assets/environments/hell/background/fortress/hell_giant_demon_fortress.png` | `283,457` | `0.27` | `420×350` | `8b/sRGB` | `Y / Y` | `endless_hell` | scenes/environment/hell/HellEnvironment.tscn |
| `assets/environment/countryside/trees/tree_oak_illustrated.png` | `278,111` | `0.27` | `456×460` | `8b/sRGB` | `Y / Y` | `endless_normal` | scenes/environment/ParallaxEnvironment.tscn |
| `assets/environment/countryside/trees/tree_elm_illustrated.png` | `275,743` | `0.26` | `456×460` | `8b/sRGB` | `Y / Y` | `endless_normal` | scenes/environment/ParallaxEnvironment.tscn |
| `assets/ui/endless_hud/endless_hud_stats_panel.png` | `275,116` | `0.26` | `745×321` | `8b/sRGB` | `Y / Y` | `endless_normal` | scripts/ui/HUDController.gd [dir] |
| `assets/ui/speedometer/speedometer_racing_background.png` | `274,556` | `0.26` | `512×512` | `8b/sRGB` | `Y / Y` | `endless_normal` | scenes/ui/HUD.tscn |
| `assets/environments/hell/background/distant_mountains/hell_volcanic_ridges_right.png` | `256,330` | `0.24` | `460×280` | `8b/sRGB` | `Y / N` | `endless_hell` | scenes/environment/hell/HellEnvironment.tscn |
| `assets/environments/heaven/architecture/heaven_floating_island_right_v2.png` | `233,176` | `0.22` | `385×420` | `8b/sRGB` | `Y / Y` | `endless_heaven` | scenes/environment/heaven/HeavenEnvironment.tscn |
| `assets/ui/endless_hud/endless_hud_speedometer.png` | `221,760` | `0.21` | `388×385` | `8b/sRGB` | `Y / Y` | `endless_normal` | scripts/ui/HUDController.gd [dir] |
| `assets/environments/heaven/architecture/heaven_arch_stained_glass_v2.png` | `188,286` | `0.18` | `240×360` | `8b/sRGB` | `Y / Y` | `endless_heaven` | scenes/environment/heaven/HeavenEnvironment.tscn |
| `assets/environments/heaven/architecture/heaven_floating_island_left_v2.png` | `187,766` | `0.18` | `380×351` | `8b/sRGB` | `Y / Y` | `endless_heaven` | scenes/environment/heaven/HeavenEnvironment.tscn |
| `assets/environments/heaven/decorations/celestial_garden_bed_v2.png` | `174,662` | `0.17` | `460×207` | `8b/sRGB` | `Y / Y` | `endless_heaven` | scripts/terrain/TerrainSegment.gd |
| `assets/environments/hell/architecture/hell_bridge/stone_bridge_masonry.png` | `169,501` | `0.16` | `512×512` | `8b/sRGB` | `N / N` | `endless_hell` | scenes/environment/HellGuardian.tscn, scripts/terrain/TerrainSegment.gd |
| `assets/effects/snowfall/fog_overlay.png` | `165,680` | `0.16` | `1920×400` | `8b/sRGB` | `Y / Y` | `endless_normal` | scenes/environment/SnowfallManager.tscn |
| `assets/environment/countryside/trees/tree_pine_illustrated.png` | `153,807` | `0.15` | `298×480` | `8b/sRGB` | `Y / Y` | `endless_normal` | scenes/environment/ParallaxEnvironment.tscn |
| `assets/environments/heaven/decorations/heaven_angel_statue.png` | `151,963` | `0.14` | `900×900` | `8b/sRGB` | `Y / Y` | `endless_heaven` | scenes/environment/HeavenExitBreak.tscn, scenes/environment/HeavenExitGuardian.tscn (+4) |
| `assets/environments/heaven/architecture/heaven_golden_archway.png` | `145,494` | `0.14` | `800×700` | `8b/sRGB` | `Y / Y` | `endless_heaven` | scenes/environment/heaven/HeavenEnvironment.tscn, scripts/terrain/BiomeTerrainProfile.gd (+2) |
| `assets/environments/heaven/vfx/clouds/white_puff_22.png` | `130,412` | `0.12` | `361×391` | `8b/sRGB` | `Y / Y` | `endless_heaven` | scripts/terrain/BranchingEncounter.gd |
| `assets/environments/heaven/architecture/heaven_palace_column.png` | `124,876` | `0.12` | `210×938` | `8b/sRGB` | `Y / Y` | `endless_heaven` | scenes/environment/HeavenExitGuardian.tscn, scripts/terrain/BiomeTerrainProfile.gd (+2) |
| `assets/environments/heaven/architecture/heaven_column_corinthian_gold.png` | `124,710` | `0.12` | `210×938` | `8b/sRGB` | `Y / Y` | `endless_heaven` | scenes/environment/HeavenGuardian.tscn, scenes/environment/heaven/HeavenEnvironment.tscn |
| `assets/terrain/landslide/landslide_collapse_surface.png` | `118,630` | `0.11` | `512×160` | `8b/sRGB` | `Y / Y` | `endless_normal` | scripts/terrain/TerrainSegment.gd |
| `assets/environments/heaven/vfx/clouds/white_puff_18.png` | `118,222` | `0.11` | `360×364` | `8b/sRGB` | `Y / Y` | `endless_heaven` | scripts/terrain/BiomeTerrainProfile.gd, scripts/terrain/BranchingEncounter.gd |
| `assets/environment/countryside/trees/tree_birch_illustrated.png` | `117,527` | `0.11` | `202×480` | `8b/sRGB` | `Y / Y` | `endless_normal` | scenes/environment/ParallaxEnvironment.tscn |
| `assets/environments/heaven/vfx/clouds/white_puff_06.png` | `115,594` | `0.11` | `400×383` | `8b/sRGB` | `Y / Y` | `endless_heaven` | scripts/terrain/BiomeTerrainProfile.gd, scripts/terrain/BranchingEncounter.gd |
| `assets/environments/hell/foreground/skulls/skulls_cluster_prop.png` | `110,163` | `0.11` | `258×220` | `8b/sRGB` | `Y / Y` | `endless_hell` | scripts/terrain/BiomeTerrainProfile.gd, scripts/terrain/BranchingEncounter.gd (+1) |
| `assets/environments/portals/return_portal_arch.png` | `105,014` | `0.10` | `400×320` | `8b/sRGB` | `Y / Y` | `endless_normal` | scenes/environment/portals/ReturnPortal.tscn |
| `assets/ui/endless_hud/endless_hud_pause.png` | `93,548` | `0.09` | `252×254` | `8b/sRGB` | `Y / Y` | `endless_normal` | scripts/ui/HUDController.gd [dir] |
| `assets/ui/endless_hud/endless_hud_coin_panel.png` | `92,650` | `0.09` | `397×177` | `8b/sRGB` | `Y / Y` | `endless_normal` | scripts/ui/HUDController.gd [dir] |
| `assets/environments/hell/architecture/hell_bridge/hell_volcanic_bridge_arch_v2.png` | `87,469` | `0.08` | `640×280` | `8b/sRGB` | `Y / Y` | `endless_hell` | scripts/terrain/TerrainSegment.gd |
| `assets/ui/endless_hud/endless_hud_pause_pressed.png` | `85,498` | `0.08` | `252×254` | `8b/sRGB` | `Y / Y` | `endless_normal` | scripts/ui/HUDController.gd [dir] |
| `assets/environments/heaven/vfx/clouds/heaven_transition_cloud_mid.png` | `82,574` | `0.08` | `768×384` | `8b/sRGB` | `Y / Y` | `endless_heaven` | scripts/environment/BiomeEnvironmentHost.gd |
| `assets/environments/hell/vfx/particles/volcanic_cinder_spark_01.png` | `82,487` | `0.08` | `512×512` | `8b/sRGB` | `N / N` | `endless_hell` | scenes/environment/HellGuardian.tscn, scenes/environment/portals/HellPortal.tscn (+1) |
| `assets/environments/heaven/decorations/celestial_planter_urn_v2.png` | `76,898` | `0.07` | `179×260` | `8b/sRGB` | `Y / Y` | `endless_heaven` | scripts/terrain/TerrainSegment.gd |
| `assets/environments/heaven/vfx/clouds/heaven_transition_cloud_far.png` | `75,677` | `0.07` | `768×384` | `8b/sRGB` | `Y / Y` | `endless_heaven` | scripts/environment/BiomeEnvironmentHost.gd |
| `assets/terrain/landslide/cracked_asphalt_road.png` | `74,522` | `0.07` | `512×128` | `8b/sRGB` | `Y / Y` | `endless_normal` | scripts/terrain/TerrainSegment.gd |
| `assets/environments/heaven/vfx/clouds/heaven_transition_cloud_near.png` | `70,389` | `0.07` | `768×384` | `8b/sRGB` | `Y / Y` | `endless_heaven` | scripts/environment/BiomeEnvironmentHost.gd |
| `assets/environments/portals/heaven_portal_vortex.png` | `70,105` | `0.07` | `256×256` | `8b/sRGB` | `Y / Y` | `endless_heaven` | scenes/environment/portals/HeavenPortal.tscn |
| `assets/environments/heaven/architecture/heaven_golden_archway_front.png` | `69,959` | `0.07` | `800×700` | `8b/sRGB` | `Y / Y` | `endless_heaven` | scripts/terrain/BiomeTerrainProfile.gd, scripts/terrain/BranchingEncounter.gd |
| `assets/environments/hell/architecture/stone_terrain/hell_volcanic_brick_surface.png` | `66,320` | `0.06` | `512×128` | `8b/sRGB` | `Y / N` | `endless_hell` | scripts/terrain/TerrainSegment.gd |
| `assets/environments/heaven/vfx/particles/light_01.png` | `65,198` | `0.06` | `512×512` | `8b/sRGB` | `Y / Y` | `endless_heaven` | scenes/environment/heaven/HeavenEnvironment.tscn |
| `assets/environments/portals/heaven_portal_arch.png` | `64,101` | `0.06` | `440×340` | `8b/sRGB` | `Y / Y` | `endless_heaven` | scenes/environment/portals/HeavenPortal.tscn |
| `assets/environments/hell/vfx/lava/foreground_lava_river.png` | `60,441` | `0.06` | `512×128` | `8b/sRGB` | `Y / Y` | `endless_hell` | scripts/environment/hazards/LavaRiverHazard.gd |
| `assets/environments/hell/background/blood_moon/hell_blood_moon.png` | `55,828` | `0.05` | `180×170` | `8b/sRGB` | `Y / Y` | `endless_hell` | scenes/environment/hell/HellEnvironment.tscn |
| `assets/environments/hell/midground/lavafalls/hell_lavafall_cascade_left.png` | `54,831` | `0.05` | `140×200` | `8b/sRGB` | `Y / N` | `endless_hell` | scenes/environment/hell/HellEnvironment.tscn |
| `assets/environments/hell/midground/lavafalls/hell_lavafall_cascade_right.png` | `53,726` | `0.05` | `130×200` | `8b/sRGB` | `Y / N` | `endless_hell` | scenes/environment/hell/HellEnvironment.tscn |
| `assets/environments/heaven/vfx/clouds/white_puff_22_celestial.png` | `52,500` | `0.05` | `361×391` | `8b/sRGB` | `Y / Y` | `endless_heaven` | scenes/environment/heaven/HeavenEnvironment.tscn |
| `assets/ui/hud/rpm_gauge/rpm_gauge_dial_background.png` | `52,433` | `0.05` | `483×483` | `8b/sRGB` | `Y / Y` | `endless_normal` | scenes/ui/HUD.tscn |
| `assets/ui/hud/rpm_gauge/rpm_gauge_frame.png` | `52,433` | `0.05` | `483×483` | `8b/sRGB` | `Y / Y` | `endless_normal` | scenes/ui/HUD.tscn |
| `assets/environments/hell/vfx/particles/floating_ember_orb.png` | `50,634` | `0.05` | `512×512` | `8b/sRGB` | `Y / Y` | `endless_hell` | scenes/environment/hell/HellEnvironment.tscn, scripts/environment/hazards/LavaRiverHazard.gd |
| `assets/environments/heaven/vfx/clouds/white_puff_08_celestial.png` | `49,112` | `0.05` | `419×384` | `8b/sRGB` | `Y / Y` | `endless_heaven` | scenes/environment/heaven/HeavenEnvironment.tscn |
| `assets/effects/nitro/nitro_boost.png` | `45,721` | `0.04` | `256×256` | `16b/sRGB` | `Y / Y` | `endless_normal` | scenes/ui/HUD.tscn |
| `assets/environments/heaven/vfx/clouds/white_puff_15_celestial.png` | `45,671` | `0.04` | `394×377` | `8b/sRGB` | `Y / Y` | `endless_heaven` | scenes/environment/heaven/HeavenEnvironment.tscn |
| `assets/environments/heaven/vfx/clouds/white_puff_18_celestial.png` | `44,647` | `0.04` | `360×364` | `8b/sRGB` | `Y / Y` | `endless_heaven` | scenes/environment/heaven/HeavenEnvironment.tscn |
| `assets/environments/heaven/vfx/clouds/white_puff_06_celestial.png` | `43,601` | `0.04` | `400×383` | `8b/sRGB` | `Y / Y` | `endless_heaven` | scenes/environment/heaven/HeavenEnvironment.tscn |
| `assets/environments/hell/vfx/particles/subterranean_magma_glow_mask.png` | `42,778` | `0.04` | `512×512` | `8b/sRGB` | `Y / Y` | `endless_hell` | scenes/environment/hell/HellEnvironment.tscn, scripts/terrain/BranchingEncounter.gd |
| `assets/environments/heaven/vfx/clouds/white_puff_01_celestial.png` | `42,671` | `0.04` | `345×374` | `8b/sRGB` | `Y / Y` | `endless_heaven` | scenes/environment/heaven/HeavenEnvironment.tscn |
| `assets/environments/portals/return_portal_vortex.png` | `41,904` | `0.04` | `256×256` | `8b/sRGB` | `Y / Y` | `endless_normal` | scenes/environment/portals/ReturnPortal.tscn |
| `assets/environments/hell/architecture/banners/hell_skull_banner_left.png` | `41,289` | `0.04` | `90×210` | `8b/sRGB` | `Y / N` | `endless_hell` | scenes/environment/hell/HellEnvironment.tscn |
| `assets/environments/hell/architecture/banners/hell_skull_banner_right.png` | `38,289` | `0.04` | `90×210` | `8b/sRGB` | `Y / N` | `endless_hell` | scenes/environment/hell/HellEnvironment.tscn |
| `assets/environments/portals/portal_glow_soft.png` | `32,499` | `0.03` | `512×512` | `8b/sRGB` | `Y / Y` | `endless_normal` | scenes/environment/HeavenExitBreak.tscn, scenes/environment/HeavenExitGuardian.tscn (+5) |
| `assets/environments/portals/hell_portal_vortex.png` | `29,913` | `0.03` | `256×256` | `8b/sRGB` | `Y / Y` | `endless_hell` | scenes/environment/portals/HellPortal.tscn |
| `assets/environment/countryside/plants/fern_wild.png` | `29,022` | `0.03` | `256×128` | `8b/sRGB` | `Y / Y` | `endless_normal` | scripts/terrain/BiomeTerrainProfile.gd, scripts/terrain/TerrainSegment.gd |
| `assets/ui/controls/accelerator_pedal_normal.png` | `24,952` | `0.02` | `512×512` | `8b/sRGB` | `Y / Y` | `endless_normal` | scenes/ui/HUD.tscn |
| `assets/ui/controls/brake_pedal_normal.png` | `24,952` | `0.02` | `512×512` | `8b/sRGB` | `Y / Y` | `endless_normal` | scenes/ui/HUD.tscn |
| `assets/environment/countryside/bushes/bush_berry.png` | `24,067` | `0.02` | `128×128` | `8b/sRGB` | `Y / Y` | `endless_normal` | scenes/environment/ParallaxEnvironment.tscn, scripts/terrain/BiomeTerrainProfile.gd (+1) |
| `assets/ui/controls/accelerator_pedal_pressed.png` | `23,930` | `0.02` | `512×512` | `8b/sRGB` | `Y / Y` | `endless_normal` | scenes/ui/HUD.tscn |
| `assets/ui/controls/brake_pedal_pressed.png` | `23,930` | `0.02` | `512×512` | `8b/sRGB` | `Y / Y` | `endless_normal` | scenes/ui/HUD.tscn |
| `assets/environments/heaven/architecture/heaven_viaduct_arch_v2.png` | `21,567` | `0.02` | `640×280` | `8b/sRGB` | `Y / Y` | `endless_heaven` | scripts/terrain/TerrainSegment.gd |
| `assets/environments/hell/architecture/cages/hell_hanging_cage_skeleton.png` | `21,534` | `0.02` | `100×120` | `8b/sRGB` | `Y / N` | `endless_hell` | scenes/environment/hell/HellEnvironment.tscn |
| `assets/environments/heaven/vfx/light_masks/cone_composed_a.png` | `20,906` | `0.02` | `512×512` | `8b/sRGB` | `Y / Y` | `endless_heaven` | scenes/environment/heaven/HeavenEnvironment.tscn, scripts/environment/BiomeEnvironmentHost.gd |
| `assets/ui/speedometer/speedometer_needle_centered.png` | `18,386` | `0.02` | `512×512` | `8b/sRGB` | `Y / Y` | `endless_normal` | scenes/ui/HUD.tscn |
| `assets/environments/heaven/architecture/heaven_marble_deck_inlaid.png` | `17,085` | `0.02` | `1920×80` | `8b/sRGB` | `Y / Y` | `endless_heaven` | scripts/environment/HeavenExitBreak.gd |
| `assets/environments/hell/architecture/stone_terrain/hell_molten_edge_v2.png` | `12,287` | `0.01` | `512×32` | `8b/sRGB` | `Y / Y` | `endless_hell` | scripts/terrain/TerrainSegment.gd |
| `assets/environments/heaven/sky/puffy_sky_blue_01.png` | `11,192` | `0.01` | `1920×1080` | `8b/sRGB` | `Y / N` | `endless_heaven` | scenes/environment/heaven/HeavenEnvironment.tscn |
| `assets/environment/countryside/plants/grass_clump_dense.png` | `10,144` | `0.01` | `128×128` | `8b/sRGB` | `Y / Y` | `endless_normal` | scripts/terrain/BiomeTerrainProfile.gd, scripts/terrain/TerrainSegment.gd |
| `assets/terrain/ramps/heaven_ramp_support_beam.png` | `9,043` | `0.01` | `192×320` | `8b/sRGB` | `Y / Y` | `endless_heaven` | scripts/terrain/TerrainSegment.gd |
| `assets/ui/hud/hearts/hud_heart_empty.png` | `8,054` | `0.01` | `125×125` | `8b/sRGB` | `Y / Y` | `endless_normal` | scenes/ui/HUD.tscn |
| `assets/terrain/ramps/heaven_ramp_sign.png` | `6,963` | `0.01` | `160×220` | `8b/sRGB` | `Y / Y` | `endless_heaven` | scripts/terrain/TerrainSegment.gd |
| `assets/environment/parallax/layer_06_foreground_scenery.png` | `6,703` | `0.01` | `544×160` | `8b/sRGB` | `Y / Y` | `endless_normal` | scenes/environment/ParallaxEnvironment.tscn |
| `assets/ui/controls/pause_button_normal.png` | `5,545` | `0.01` | `64×64` | `8b/sRGB` | `Y / Y` | `endless_normal` | scenes/ui/HUD.tscn |
| `assets/environment/countryside/props/stone_cluster_small.png` | `5,434` | `0.01` | `256×128` | `8b/sRGB` | `Y / Y` | `endless_normal` | scripts/terrain/BiomeTerrainProfile.gd, scripts/terrain/TerrainSegment.gd |
| `assets/ui/endless_hud/endless_hud_speedo_hub.png` | `5,070` | `0.00` | `51×51` | `8b/sRGB` | `Y / Y` | `endless_normal` | scripts/ui/HUDController.gd [dir] |
| `assets/environment/parallax/layer_03_distant_hills.png` | `4,729` | `0.00` | `544×160` | `8b/sRGB` | `Y / Y` | `endless_normal` | scenes/environment/ParallaxEnvironment.tscn |
| `assets/ui/hud/hearts/hud_heart_full.png` | `4,693` | `0.00` | `125×125` | `8b/sRGB` | `Y / Y` | `endless_normal` | scenes/ui/HUD.tscn |
| `assets/terrain/ramps/heaven_ramp_post.png` | `4,580` | `0.00` | `180×140` | `8b/sRGB` | `Y / Y` | `endless_heaven` | scripts/terrain/TerrainSegment.gd |
| `assets/environments/portals/hell_portal_arch.png` | `4,546` | `0.00` | `400×320` | `8b/sRGB` | `Y / Y` | `endless_hell` | scenes/environment/portals/HellPortal.tscn |
| `assets/environment/parallax/layer_05_midground_forest.png` | `4,500` | `0.00` | `544×160` | `8b/sRGB` | `Y / Y` | `endless_normal` | scenes/environment/ParallaxEnvironment.tscn |
| `assets/environment/parallax/layer_04_forest_silhouettes.png` | `4,169` | `0.00` | `160×224` | `8b/sRGB` | `Y / Y` | `endless_normal` | scenes/environment/ParallaxEnvironment.tscn |
| `assets/terrain/ramps/heaven_ramp_deck.png` | `4,062` | `0.00` | `512×128` | `8b/sRGB` | `N / N` | `endless_heaven` | scripts/terrain/TerrainSegment.gd |
| `assets/environment/countryside/plants/flower_yellow.png` | `3,772` | `0.00` | `70×70` | `8b/sRGB` | `Y / Y` | `endless_normal` | scenes/environment/ParallaxEnvironment.tscn |
| `assets/environment/countryside/bushes/bush_round_green.png` | `3,628` | `0.00` | `70×70` | `8b/sRGB` | `Y / Y` | `endless_normal` | scenes/environment/ParallaxEnvironment.tscn |
| `assets/environment/countryside/props/fallen_log_01.png` | `3,138` | `0.00` | `70×70` | `8b/sRGB` | `Y / Y` | `endless_normal` | scenes/environment/ParallaxEnvironment.tscn |
| `assets/environment/countryside/fences/wooden_fence_broken.png` | `1,966` | `0.00` | `70×70` | `8b/sRGB` | `Y / Y` | `endless_normal` | scenes/environment/ParallaxEnvironment.tscn |
| `assets/terrain/landslide/falling_rock_01.png` | `1,917` | `0.00` | `64×64` | `8b/sRGB` | `Y / Y` | `endless_normal` | scripts/terrain/TerrainSegment.gd |
| `assets/ui/hud/fuel_hud/fuel_icon.png` | `1,916` | `0.00` | `128×144` | `8b/sRGB` | `Y / Y` | `endless_normal` | scenes/ui/HUD.tscn |
| `assets/terrain/landslide/falling_rock_02.png` | `1,864` | `0.00` | `64×64` | `8b/sRGB` | `Y / Y` | `endless_normal` | scripts/terrain/TerrainSegment.gd |
| `assets/effects/snowfall/snowflake_01.png` | `1,605` | `0.00` | `64×64` | `8b/sRGB` | `Y / Y` | `endless_normal` | scenes/environment/SnowfallManager.tscn |
| `assets/environment/countryside/props/hay_bale_round.png` | `1,517` | `0.00` | `140×100` | `8b/sRGB` | `Y / Y` | `endless_normal` | scenes/environment/ParallaxEnvironment.tscn |
| `assets/ui/controls/control_button_base.png` | `1,501` | `0.00` | `128×128` | `8b/sRGB` | `Y / Y` | `endless_normal` | scenes/ui/HUD.tscn |
| `assets/environment/countryside/fences/wooden_fence_01.png` | `1,486` | `0.00` | `70×70` | `8b/sRGB` | `Y / Y` | `endless_normal` | scenes/environment/ParallaxEnvironment.tscn, scenes/terrain/TestTrack.tscn |
| `assets/environments/heaven/architecture/heaven_palace_entablature.png` | `1,416` | `0.00` | `1280×80` | `8b/sRGB` | `Y / N` | `endless_heaven` | scenes/environment/heaven/HeavenEnvironment.tscn |
| `assets/ui/controls/control_button_highlight.png` | `1,370` | `0.00` | `128×128` | `8b/sRGB` | `Y / Y` | `endless_normal` | scenes/ui/HUD.tscn |
| `assets/environment/clouds/cloud_cumulus_01.png` | `1,318` | `0.00` | `128×71` | `8b/sRGB` | `Y / Y` | `endless_normal` | scenes/environment/ParallaxEnvironment.tscn |
| `assets/environment/clouds/cloud_cumulus_02.png` | `1,305` | `0.00` | `129×71` | `8b/sRGB` | `Y / Y` | `endless_normal` | scenes/environment/ParallaxEnvironment.tscn |
| `assets/environment/clouds/cloud_cirrus_03.png` | `1,298` | `0.00` | `129×71` | `8b/sRGB` | `Y / Y` | `endless_normal` | scenes/environment/ParallaxEnvironment.tscn |
| `assets/terrain/surfaces/grass_top_edge.png` | `1,201` | `0.00` | `70×70` | `8b/sRGB` | `Y / N` | `endless_normal` | scenes/terrain/TestTrack.tscn |
| `assets/environments/hell/foreground/skeletons/skeleton_remains_prop.png` | `1,190` | `0.00` | `128×96` | `8b/sRGB` | `Y / Y` | `endless_hell` | scripts/terrain/BranchingEncounter.gd |
| `assets/environment/parallax/layer_02_distant_mountains.png` | `1,093` | `0.00` | `272×160` | `8b/sRGB` | `Y / Y` | `endless_normal` | scenes/environment/ParallaxEnvironment.tscn |
| `assets/environments/heaven/decorations/flowers/flower_01.png` | `954` | `0.00` | `110×100` | `8b/sRGB` | `Y / Y` | `endless_heaven` | scenes/environment/heaven/HeavenEnvironment.tscn, scripts/terrain/BranchingEncounter.gd |
| `assets/environments/heaven/decorations/flowers/flower_03.png` | `954` | `0.00` | `110×100` | `8b/sRGB` | `Y / Y` | `endless_heaven` | scenes/environment/heaven/HeavenEnvironment.tscn, scripts/terrain/BranchingEncounter.gd |
| `assets/environments/heaven/decorations/flowers/flower_05.png` | `954` | `0.00` | `110×100` | `8b/sRGB` | `Y / Y` | `endless_heaven` | scenes/environment/heaven/HeavenEnvironment.tscn, scripts/terrain/BranchingEncounter.gd |
| `assets/environments/heaven/decorations/flowers/flower_07.png` | `954` | `0.00` | `110×100` | `8b/sRGB` | `Y / Y` | `endless_heaven` | scenes/environment/heaven/HeavenEnvironment.tscn, scripts/terrain/BranchingEncounter.gd |
| `assets/terrain/transitions/dirt_pattern_01.png` | `938` | `0.00` | `70×70` | `8b/sRGB` | `Y / N` | `endless_normal` | scenes/terrain/TestTrack.tscn |
| `assets/environments/heaven/decorations/flowers/flower_02.png` | `926` | `0.00` | `110×100` | `8b/sRGB` | `Y / Y` | `endless_heaven` | scenes/environment/heaven/HeavenEnvironment.tscn, scripts/terrain/BranchingEncounter.gd |
| `assets/environments/heaven/decorations/flowers/flower_04.png` | `926` | `0.00` | `110×100` | `8b/sRGB` | `Y / Y` | `endless_heaven` | scenes/environment/heaven/HeavenEnvironment.tscn |
| `assets/environments/heaven/decorations/flowers/flower_06.png` | `926` | `0.00` | `110×100` | `8b/sRGB` | `Y / Y` | `endless_heaven` | scenes/environment/heaven/HeavenEnvironment.tscn |
| `assets/environments/heaven/decorations/flowers/flower_08.png` | `926` | `0.00` | `110×100` | `8b/sRGB` | `Y / Y` | `endless_heaven` | scenes/environment/heaven/HeavenEnvironment.tscn |
| `assets/terrain/surfaces/brown_soil_subsurface.png` | `753` | `0.00` | `70×70` | `8b/sRGB` | `Y / N` | `endless_normal` | scenes/terrain/TestTrack.tscn |
| `assets/ui/hud/rpm_gauge/rpm_gauge_needle.png` | `437` | `0.00` | `24×200` | `8b/sRGB` | `Y / Y` | `endless_normal` | scenes/ui/HUD.tscn |
| `assets/ui/hud/coin_hud/coin_counter_display_panel.png` | `422` | `0.00` | `220×52` | `8b/sRGB` | `Y / Y` | `endless_normal` | scenes/ui/HUD.tscn |
| `assets/ui/hud/fuel_hud/fuel_bar_background.png` | `351` | `0.00` | `260×38` | `8b/sRGB` | `Y / Y` | `endless_normal` | scenes/ui/HUD.tscn |
| `assets/environments/hell/vfx/lava/lava_strip8.png` | `287` | `0.00` | `128×32` | `8b/sRGB` | `Y / Y` | `endless_hell` | scenes/environment/hell/HellEnvironment.tscn, scripts/environment/hazards/LavaRiverHazard.gd |
| `assets/ui/hud/fuel_hud/fuel_bar_fill.png` | `257` | `0.00` | `252×30` | `8b/sRGB` | `Y / Y` | `endless_normal` | scenes/ui/HUD.tscn |

### Category C — Shared Assets (Review Before Conversion) (37 PNGs, 5.92 MiB)

| Path | Bytes | MiB | W×H | Depth/CS | Alpha / Transp | Classification / Reason | Refs (sample) |
|---|---:|---:|---|---|---|---|---|
| `assets/environments/hell/architecture/hell_bridge/hell_volcanic_subsoil_v2.png` | `998,974` | `0.95` | `1024×1024` | `8b/sRGB` | `Y / N` | `shared_with_shared_common` | assets/terrain/profiles/hell_terrain_profile.tres, assets/terrain/profiles/hell_terrain_profile.tres<-endless (+2) |
| `assets/images/fuel_can.png` | `767,827` | `0.73` | `679×767` | `8b/sRGB` | `Y / Y` | `shared_with_shared_common` | scenes/pickups/FuelPickup.tscn, scripts/modes/survival/collectibles/SurvivalCollectible.gd (+1) |
| `assets/environments/heaven/wildlife/dove_atlas.png` | `665,517` | `0.63` | `2048×2048` | `8b/sRGB` | `Y / Y` | `shared_with_shared_common` | assets/environments/heaven/wildlife/dove_flight.tres, assets/environments/heaven/wildlife/dove_flight.tres<-endless |
| `assets/environment/parallax/layer_04_forest_illustrated.png` | `523,263` | `0.50` | `2240×340` | `8b/sRGB` | `Y / Y` | `shared_with_menu_core_shared` | scenes/environment/ParallaxEnvironment.tscn, scripts/core/Game.gd |
| `assets/environments/hell/architecture/banners/banner_wave_strip35.png` | `465,432` | `0.44` | `776×945` | `8b/sRGB` | `Y / Y` | `shared_with_shared_common` | assets/environments/hell/architecture/banners/banner_wave.tres, assets/environments/hell/architecture/banners/banner_wave.tres<-endless |
| `assets/environments/hell/architecture/braziers/brazier_fire_strip26.png` | `379,822` | `0.36` | `1096×588` | `8b/sRGB` | `Y / Y` | `shared_with_shared_common` | assets/environments/hell/architecture/braziers/brazier_fire.tres, assets/environments/hell/architecture/braziers/brazier_fire.tres<-endless |
| `assets/terrain/surfaces/countryside_soil_strata_rich.png` | `337,613` | `0.32` | `512×512` | `8b/sRGB` | `Y / N` | `shared_with_shared_common` | assets/terrain/profiles/normal_land_profile.tres, assets/terrain/profiles/normal_land_profile.tres<-endless (+2) |
| `assets/environments/hell/architecture/stone_terrain/hell_volcanic_basalt_road_v2.png` | `194,518` | `0.19` | `1024×128` | `8b/sRGB` | `Y / N` | `shared_with_shared_common` | assets/terrain/profiles/hell_terrain_profile.tres, assets/terrain/profiles/hell_terrain_profile.tres<-endless (+2) |
| `assets/ui/endless_hud/endless_hud_nitro.png` | `171,537` | `0.16` | `325×323` | `8b/sRGB` | `Y / Y` | `shared_survival_and_endless` | scripts/ui/HUDController.gd [dir], scripts/ui/game_hud.gd |
| `assets/ui/endless_hud/endless_hud_nitro_pressed.png` | `156,786` | `0.15` | `325×323` | `8b/sRGB` | `Y / Y` | `shared_survival_and_endless` | scripts/ui/HUDController.gd [dir], scripts/ui/game_hud.gd |
| `assets/environments/hell/architecture/torches/torch_burn_strip26.png` | `154,947` | `0.15` | `312×692` | `8b/sRGB` | `Y / Y` | `shared_with_shared_common` | assets/environments/hell/architecture/torches/torch_burn.tres, assets/environments/hell/architecture/torches/torch_burn.tres<-endless |
| `assets/environment/countryside/bushes/bush_cozy_green.png` | `144,892` | `0.14` | `280×225` | `8b/sRGB` | `Y / Y` | `shared_with_menu_core_shared` | scenes/environment/ParallaxEnvironment.tscn, scenes/terrain/TestTrack.tscn (+1) |
| `assets/ui/endless_hud/endless_hud_gas.png` | `130,312` | `0.12` | `248×378` | `8b/sRGB` | `Y / Y` | `shared_survival_and_endless` | scripts/ui/HUDController.gd [dir], scripts/ui/game_hud.gd |
| `assets/ui/endless_hud/endless_hud_brake.png` | `129,848` | `0.12` | `253×368` | `8b/sRGB` | `Y / Y` | `shared_survival_and_endless` | scripts/ui/HUDController.gd [dir], scripts/ui/game_hud.gd |
| `assets/terrain/surfaces/countryside_grass_top_rich.png` | `124,293` | `0.12` | `512×128` | `8b/sRGB` | `Y / Y` | `shared_with_shared_common` | assets/terrain/profiles/normal_land_profile.tres, assets/terrain/profiles/normal_land_profile.tres<-endless (+2) |
| `assets/ui/endless_hud/endless_hud_brake_pressed.png` | `118,336` | `0.11` | `253×368` | `8b/sRGB` | `Y / Y` | `shared_survival_and_endless` | scripts/ui/HUDController.gd [dir], scripts/ui/game_hud.gd |
| `assets/ui/endless_hud/endless_hud_gas_pressed.png` | `118,045` | `0.11` | `248×378` | `8b/sRGB` | `Y / Y` | `shared_survival_and_endless` | scripts/ui/HUDController.gd [dir], scripts/ui/game_hud.gd |
| `assets/environments/heaven/architecture/heaven_cloud_underside.png` | `85,418` | `0.08` | `1024×512` | `8b/sRGB` | `Y / Y` | `shared_with_shared_common` | assets/terrain/profiles/heaven_terrain_profile.tres, assets/terrain/profiles/heaven_terrain_profile.tres<-endless (+2) |
| `assets/environment/survival/finish_line/finish_flag_left.png` | `75,188` | `0.07` | `250×179` | `8b/sRGB` | `Y / Y` | `shared_with_menu_core_shared` | scenes/loading/CarLoadingScreen.tscn, scenes/modes/survival/finish/SurvivalFinishLine.tscn |
| `assets/environment/survival/finish_line/finish_flag_right.png` | `72,896` | `0.07` | `245×179` | `8b/sRGB` | `Y / Y` | `shared_with_menu_core_shared` | scenes/loading/CarLoadingScreen.tscn, scenes/modes/survival/finish/SurvivalFinishLine.tscn |
| `assets/effects/nitro/nitro_bottle.png` | `68,551` | `0.07` | `400×400` | `16b/sRGB` | `Y / Y` | `shared_survival_and_endless` | scenes/pickups/NitroPickup.tscn, scenes/ui/HUD.tscn (+1) |
| `assets/environments/heaven/vfx/particles/spark_01.png` | `44,202` | `0.04` | `512×512` | `8b/sRGB` | `Y / Y` | `shared_with_other` | scenes/environment/HeavenExitBreak.tscn, scenes/environment/HeavenExitGuardian.tscn (+7) |
| `assets/environments/heaven/architecture/heaven_marble_deck_v2.png` | `39,812` | `0.04` | `1920×80` | `8b/sRGB` | `Y / N` | `shared_with_shared_common` | assets/terrain/profiles/heaven_terrain_profile.tres, assets/terrain/profiles/heaven_terrain_profile.tres<-endless (+2) |
| `assets/survival/collectibles/coins/coin_rotate_06.png` | `28,430` | `0.03` | `256×256` | `8b/sRGB` | `Y / Y` | `shared_with_shared_common` | scenes/pickups/Coin.tscn, scripts/modes/survival/collectibles/SurvivalCollectible.gd [dir] (+1) |
| `assets/survival/collectibles/coins/coin_rotate_02.png` | `28,363` | `0.03` | `256×256` | `8b/sRGB` | `Y / Y` | `shared_with_shared_common` | scenes/pickups/Coin.tscn, scripts/modes/survival/collectibles/SurvivalCollectible.gd [dir] (+1) |
| `assets/survival/collectibles/coins/coin_rotate_01.png` | `26,388` | `0.03` | `256×256` | `8b/sRGB` | `Y / Y` | `shared_with_shared_common` | scenes/pickups/Coin.tscn, scripts/modes/survival/collectibles/SurvivalCollectible.gd [dir] (+1) |
| `assets/environment/countryside/signs/wooden_signpost.png` | `23,199` | `0.02` | `114×180` | `8b/sRGB` | `Y / Y` | `shared_with_menu_core_shared` | scenes/environment/ParallaxEnvironment.tscn, scenes/terrain/TestTrack.tscn (+1) |
| `assets/survival/collectibles/coins/coin_rotate_05.png` | `19,279` | `0.02` | `256×256` | `8b/sRGB` | `Y / Y` | `shared_with_shared_common` | scenes/pickups/Coin.tscn, scripts/modes/survival/collectibles/SurvivalCollectible.gd [dir] (+1) |
| `assets/survival/collectibles/coins/coin_rotate_03.png` | `19,077` | `0.02` | `256×256` | `8b/sRGB` | `Y / Y` | `shared_with_shared_common` | scenes/pickups/Coin.tscn, scripts/modes/survival/collectibles/SurvivalCollectible.gd [dir] (+1) |
| `assets/survival/collectibles/coins/coin_pop_03.png` | `18,417` | `0.02` | `256×256` | `8b/sRGB` | `Y / Y` | `shared_with_shared_common` | scripts/modes/survival/collectibles/SurvivalCollectible.gd [dir], scripts/pickups/Coin.gd [dir] |
| `assets/survival/collectibles/coins/coin_pop_04.png` | `16,432` | `0.02` | `256×256` | `8b/sRGB` | `Y / Y` | `shared_with_shared_common` | scripts/modes/survival/collectibles/SurvivalCollectible.gd [dir], scripts/pickups/Coin.gd [dir] |
| `assets/survival/collectibles/coins/coin_pop_06.png` | `15,386` | `0.01` | `256×256` | `8b/sRGB` | `Y / Y` | `shared_with_shared_common` | scripts/modes/survival/collectibles/SurvivalCollectible.gd [dir], scripts/pickups/Coin.gd [dir] |
| `assets/survival/collectibles/coins/coin_pop_05.png` | `14,803` | `0.01` | `256×256` | `8b/sRGB` | `Y / Y` | `shared_with_shared_common` | scripts/modes/survival/collectibles/SurvivalCollectible.gd [dir], scripts/pickups/Coin.gd [dir] |
| `assets/survival/collectibles/coins/coin_pop_02.png` | `13,843` | `0.01` | `256×256` | `8b/sRGB` | `Y / Y` | `shared_with_shared_common` | scripts/modes/survival/collectibles/SurvivalCollectible.gd [dir], scripts/pickups/Coin.gd [dir] |
| `assets/survival/collectibles/coins/coin_pop_01.png` | `5,372` | `0.01` | `256×256` | `8b/sRGB` | `Y / Y` | `shared_with_shared_common` | scripts/modes/survival/collectibles/SurvivalCollectible.gd [dir], scripts/pickups/Coin.gd [dir] |
| `assets/survival/collectibles/coins/coin_rotate_04.png` | `4,564` | `0.00` | `256×256` | `8b/sRGB` | `Y / Y` | `shared_with_shared_common` | scenes/pickups/Coin.tscn, scripts/modes/survival/collectibles/SurvivalCollectible.gd (+3) |
| `assets/ui/hud/coin_hud/coin_icon.png` | `1,387` | `0.00` | `47×47` | `8b/sRGB` | `Y / Y` | `shared_with_indian_roadways` | scenes/modes/indian_roads/IndianRoadsHUD.tscn, scenes/modes/indian_roads/RouteCompleteScreen.tscn (+1) |

### Category D — Unclear / Unreferenced / Target-Folder Non-Mode Assets (265 PNGs, 16.61 MiB)

| Path | Bytes | MiB | W×H | Depth/CS | Alpha / Transp | Classification / Reason | Refs (sample) |
|---|---:|---:|---|---|---|---|---|
| `assets/modes/survival/abandoned_city/skyline/survival_city_skyline_far.png` | `708,207` | `0.68` | `2560×480` | `8b/sRGB` | `Y / Y` | `unreferenced_in_target_folder` | — |
| `assets/modes/survival/abandoned_city_v2/terrain/terrain_mod_01.png` | `647,557` | `0.62` | `632×562` | `8b/sRGB` | `Y / Y` | `unreferenced_in_target_folder` | — |
| `assets/modes/survival/abandoned_city_v2/terrain/terrain_mod_04.png` | `591,999` | `0.56` | `632×510` | `8b/sRGB` | `Y / Y` | `unreferenced_in_target_folder` | — |
| `assets/modes/survival/abandoned_city/terrain/survival_city_road_surface_crust.png` | `584,344` | `0.56` | `512×512` | `8b/sRGB` | `N / N` | `unreferenced_in_target_folder` | — |
| `assets/modes/survival/abandoned_city_v2/terrain/terrain_mod_02.png` | `580,157` | `0.55` | `633×495` | `8b/sRGB` | `Y / Y` | `unreferenced_in_target_folder` | — |
| `assets/modes/survival/abandoned_city_v2/terrain/terrain_mod_05.png` | `538,356` | `0.51` | `632×436` | `8b/sRGB` | `Y / Y` | `unreferenced_in_target_folder` | — |
| `assets/modes/survival/abandoned_city/foreground/survival_city_fg_ground_strip.png` | `513,999` | `0.49` | `2048×230` | `8b/sRGB` | `Y / Y` | `unreferenced_in_target_folder` | — |
| `assets/modes/survival/abandoned_city/terrain/survival_city_wall_concrete.png` | `475,987` | `0.45` | `512×512` | `8b/sRGB` | `N / N` | `unreferenced_in_target_folder` | — |
| `assets/modes/survival/abandoned_city_v2/terrain/terrain_mod_00.png` | `457,702` | `0.44` | `632×383` | `8b/sRGB` | `Y / Y` | `unreferenced_in_target_folder` | — |
| `assets/modes/survival/abandoned_city_v2/terrain/terrain_mod_06.png` | `412,963` | `0.39` | `632×337` | `8b/sRGB` | `Y / Y` | `unreferenced_in_target_folder` | — |
| `assets/environment/survival/destroyed_city/background/smoke_plumes/distant_smoke_plumes_strip.png` | `412,712` | `0.39` | `1280×768` | `8b/sRGB` | `Y / Y` | `unreferenced_in_target_folder` | — |
| `assets/environment/survival/destroyed_city/terrain/rocks/large_rock_02.png` | `400,787` | `0.38` | `497×483` | `8b/sRGB` | `Y / Y` | `unreferenced_in_target_folder` | — |
| `assets/environment/survival/destroyed_city/terrain/rocks/large_rock_03.png` | `362,580` | `0.35` | `526×380` | `8b/sRGB` | `Y / Y` | `unreferenced_in_target_folder` | — |
| `assets/modes/survival/abandoned_city_v2/terrain/terrain_mod_03.png` | `348,881` | `0.33` | `633×274` | `8b/sRGB` | `Y / Y` | `unreferenced_in_target_folder` | — |
| `assets/environment/survival/destroyed_city/terrain/rocks/large_rock_01.png` | `348,698` | `0.33` | `533×459` | `8b/sRGB` | `Y / Y` | `unreferenced_in_target_folder` | — |
| `assets/modes/survival/abandoned_city_v2/terrain/terrain_mod_07.png` | `329,478` | `0.31` | `633×328` | `8b/sRGB` | `Y / Y` | `unreferenced_in_target_folder` | — |
| `assets/modes/survival/abandoned_city/terrain/survival_city_wall_brick.png` | `253,842` | `0.24` | `512×512` | `8b/sRGB` | `N / N` | `unreferenced_in_target_folder` | — |
| `assets/environment/survival/wasteland/terrain/rocks/large_boulder_21.png` | `231,543` | `0.22` | `512×349` | `8b/sRGB` | `Y / Y` | `unreferenced_in_target_folder` | — |
| `assets/environment/survival/destroyed_city/terrain/rubble/rubble_piles_variation_01.png` | `227,203` | `0.22` | `1920×1080` | `8b/sRGB` | `Y / Y` | `unreferenced_in_target_folder` | — |
| `assets/environment/survival/wasteland/terrain/rocks/large_boulder_19.png` | `213,459` | `0.20` | `512×349` | `8b/sRGB` | `Y / Y` | `unreferenced_in_target_folder` | — |
| `assets/modes/survival/abandoned_city_v2/vegetation/veg_07.png` | `181,230` | `0.17` | `278×420` | `8b/sRGB` | `Y / Y` | `unreferenced_in_target_folder` | — |
| `assets/modes/survival/abandoned_city_v2/landmarks/guardrail_02.png` | `173,451` | `0.17` | `436×260` | `8b/sRGB` | `Y / Y` | `unreferenced_in_target_folder` | — |
| `assets/environment/survival/destroyed_city/buildings/broken_facades/broken_wall_facade_sections.png` | `170,731` | `0.16` | `1920×1080` | `8b/sRGB` | `Y / Y` | `unreferenced_in_target_folder` | — |
| `assets/modes/survival/abandoned_city_v2/debris/prop_24.png` | `164,765` | `0.16` | `375×204` | `8b/sRGB` | `Y / Y` | `unreferenced_in_target_folder` | — |
| `assets/environment/survival/destroyed_city/terrain/dusty_ground/apocalyptic_ground_seamless.png` | `150,622` | `0.14` | `575×512` | `8b/sRGB` | `N / N` | `unreferenced_in_target_folder` | — |
| `assets/environment/survival/destroyed_city/terrain/dusty_ground/apocalyptic_subsoil_seamless.png` | `150,622` | `0.14` | `575×512` | `8b/sRGB` | `N / N` | `unreferenced_in_target_folder` | — |
| `assets/environment/survival/destroyed_city/terrain/dusty_ground/survival_drivable_ground_strip.png` | `150,622` | `0.14` | `575×512` | `8b/sRGB` | `N / N` | `unreferenced_in_target_folder` | — |
| `assets/environment/survival/destroyed_city/buildings/broken_facades/broken_facade_structures.png` | `148,892` | `0.14` | `1920×1080` | `8b/sRGB` | `Y / Y` | `unreferenced_in_target_folder` | — |
| `assets/modes/survival/abandoned_city/foreground/survival_city_car_wreck_fg.png` | `146,423` | `0.14` | `775×214` | `8b/sRGB` | `Y / Y` | `unreferenced_in_target_folder` | — |
| `assets/environment/survival/destroyed_city/terrain/rubble/rubble_piles_variation_02.png` | `140,766` | `0.13` | `1920×1080` | `8b/sRGB` | `Y / Y` | `unreferenced_in_target_folder` | — |
| `assets/modes/survival/abandoned_city/landmarks/survival_city_water_tower_frame.png` | `139,909` | `0.13` | `270×340` | `8b/sRGB` | `Y / Y` | `unreferenced_in_target_folder` | — |
| `assets/environment/survival/destroyed_city/buildings/collapsed_structures/collapsed_building_sections.png` | `130,512` | `0.12` | `1920×1080` | `8b/sRGB` | `Y / Y` | `unreferenced_in_target_folder` | — |
| `assets/modes/survival/abandoned_city_v2/debris/prop_30.png` | `124,714` | `0.12` | `338×186` | `8b/sRGB` | `Y / Y` | `unreferenced_in_target_folder` | — |
| `assets/modes/survival/abandoned_city_v2/landmarks/guardrail_01.png` | `123,196` | `0.12` | `386×201` | `8b/sRGB` | `Y / Y` | `unreferenced_in_target_folder` | — |
| `assets/environments/heaven/vfx/clouds/white_puff_15.png` | `121,453` | `0.12` | `394×377` | `8b/sRGB` | `Y / Y` | `unreferenced_in_target_folder` | — |
| `assets/environment/survival/wasteland/terrain/rubble/masonry_ruins_debris.png` | `114,110` | `0.11` | `512×512` | `8b/sRGB` | `Y / Y` | `unreferenced_in_target_folder` | — |
| `assets/modes/survival/abandoned_city/vegetation/survival_city_tree_02.png` | `113,114` | `0.11` | `342×300` | `8b/sRGB` | `Y / Y` | `unreferenced_in_target_folder` | — |
| `assets/environments/heaven/vfx/clouds/white_puff_01.png` | `112,730` | `0.11` | `345×374` | `8b/sRGB` | `Y / Y` | `unreferenced_in_target_folder` | — |
| `assets/modes/survival/abandoned_city/vegetation/survival_city_tree_01.png` | `112,679` | `0.11` | `342×300` | `8b/sRGB` | `Y / Y` | `unreferenced_in_target_folder` | — |
| `assets/environment/survival/destroyed_city/buildings/apartments/destroyed_apartment_buildings.png` | `111,173` | `0.11` | `1920×1080` | `8b/sRGB` | `Y / Y` | `unreferenced_in_target_folder` | — |
| `assets/modes/survival/abandoned_city_v2/debris/prop_29.png` | `109,575` | `0.10` | `315×168` | `8b/sRGB` | `Y / Y` | `unreferenced_in_target_folder` | — |
| `assets/modes/survival/abandoned_city/landmarks/survival_city_water_tower_tank.png` | `102,079` | `0.10` | `222×240` | `8b/sRGB` | `Y / Y` | `unreferenced_in_target_folder` | — |
| `assets/environment/survival/wasteland/environment/giant_fossil_skull_landmark.png` | `101,876` | `0.10` | `1100×540` | `8b/sRGB` | `Y / Y` | `unreferenced_in_target_folder` | — |
| `assets/environment/survival/destroyed_city/background/sunset_sky/sunset_sky_vertical_parallax.png` | `101,525` | `0.10` | `480×800` | `8b/sRGB` | `Y / N` | `unreferenced_in_target_folder` | — |
| `assets/modes/survival/abandoned_city_v2/terrain/terrain_mod_09.png` | `100,113` | `0.10` | `274×226` | `8b/sRGB` | `Y / Y` | `unreferenced_in_target_folder` | — |
| `assets/modes/survival/abandoned_city/bridge/survival_city_bridge_deck_01.png` | `99,263` | `0.09` | `640×150` | `8b/sRGB` | `Y / Y` | `unreferenced_in_target_folder` | — |
| `assets/modes/survival/abandoned_city_v2/walls/prop_06.png` | `98,702` | `0.09` | `415×119` | `8b/sRGB` | `Y / Y` | `unreferenced_in_target_folder` | — |
| `assets/modes/survival/abandoned_city/bridge/survival_city_bridge_deck_02.png` | `97,531` | `0.09` | `640×150` | `8b/sRGB` | `Y / Y` | `unreferenced_in_target_folder` | — |
| `assets/modes/survival/abandoned_city_v2/debris/prop_31.png` | `97,250` | `0.09` | `312×157` | `8b/sRGB` | `Y / Y` | `unreferenced_in_target_folder` | — |
| `assets/modes/survival/abandoned_city_v2/vegetation/veg_28.png` | `96,107` | `0.09` | `231×192` | `8b/sRGB` | `Y / Y` | `unreferenced_in_target_folder` | — |
| `assets/modes/survival/abandoned_city_v2/vegetation/veg_08.png` | `94,739` | `0.09` | `188×311` | `8b/sRGB` | `Y / Y` | `unreferenced_in_target_folder` | — |
| `assets/environments/heaven/architecture/heaven_floating_island_right.png` | `91,029` | `0.09` | `340×260` | `8b/sRGB` | `Y / Y` | `unreferenced_in_target_folder` | — |
| `assets/environment/survival/destroyed_city/props/dead_trees/dead_tree_02.png` | `89,507` | `0.09` | `960×540` | `8b/sRGB` | `N / N` | `unreferenced_in_target_folder` | — |
| `assets/modes/survival/abandoned_city_v2/vegetation/veg_25.png` | `88,038` | `0.08` | `203×197` | `8b/sRGB` | `Y / Y` | `unreferenced_in_target_folder` | — |
| `assets/environment/survival/destroyed_city/background/distant_city_silhouettes/city_skyline_parallax_layer.png` | `86,370` | `0.08` | `480×320` | `8b/sRGB` | `N / N` | `unreferenced_in_target_folder` | — |
| `assets/modes/survival/abandoned_city_v2/walls/prop_05.png` | `86,108` | `0.08` | `375×126` | `8b/sRGB` | `Y / Y` | `unreferenced_in_target_folder` | — |
| `assets/modes/survival/abandoned_city_v2/vegetation/veg_29.png` | `82,629` | `0.08` | `220×164` | `8b/sRGB` | `Y / Y` | `unreferenced_in_target_folder` | — |
| `assets/modes/survival/abandoned_city/vegetation/survival_city_bush_01.png` | `81,217` | `0.08` | `307×160` | `8b/sRGB` | `Y / Y` | `unreferenced_in_target_folder` | — |
| `assets/environments/heaven/architecture/heaven_floating_island_left.png` | `80,430` | `0.08` | `300×250` | `8b/sRGB` | `Y / Y` | `unreferenced_in_target_folder` | — |
| `assets/modes/survival/abandoned_city_v2/terrain/terrain_mod_08.png` | `78,264` | `0.07` | `280×132` | `8b/sRGB` | `Y / Y` | `unreferenced_in_target_folder` | — |
| `assets/environments/hell/vfx/particles/volcanic_ash_cloud_02.png` | `77,863` | `0.07` | `512×512` | `8b/sRGB` | `Y / N` | `unreferenced_in_target_folder` | — |
| `assets/modes/survival/abandoned_city/vegetation/survival_city_bush_02.png` | `76,054` | `0.07` | `293×150` | `8b/sRGB` | `Y / Y` | `unreferenced_in_target_folder` | — |
| `assets/modes/survival/abandoned_city/landmarks/survival_city_water_tower_platform.png` | `75,189` | `0.07` | `277×150` | `8b/sRGB` | `Y / Y` | `unreferenced_in_target_folder` | — |
| `assets/environment/survival/destroyed_city/buildings/broken_facades/exposed_structures_tileset.png` | `74,194` | `0.07` | `1024×512` | `8b/sRGB` | `Y / Y` | `unreferenced_in_target_folder` | — |
| `assets/obstacles/survival/burning_asteroid/01_animated_flame_trail/flame_trail_spritesheet_grid.png` | `73,694` | `0.07` | `1024×512` | `8b/sRGB` | `Y / Y` | `unreferenced_in_target_folder` | — |
| `assets/obstacles/survival/burning_asteroid/01_animated_flame_trail/flame_trail_spritesheet_horizontal.png` | `73,443` | `0.07` | `2048×256` | `8b/sRGB` | `Y / Y` | `unreferenced_in_target_folder` | — |
| `assets/modes/survival/abandoned_city/bridge/survival_city_bridge_pillar_02.png` | `71,685` | `0.07` | `150×400` | `8b/sRGB` | `Y / Y` | `unreferenced_in_target_folder` | — |
| `assets/obstacles/survival/burning_asteroid/04_warm_glow/warm_asteroid_glow_512.png` | `71,491` | `0.07` | `512×512` | `8b/sRGB` | `Y / Y` | `unreferenced_in_target_folder` | — |
| `assets/modes/survival/abandoned_city_v2/vegetation/veg_18.png` | `68,494` | `0.07` | `210×162` | `8b/sRGB` | `Y / Y` | `unreferenced_in_target_folder` | — |
| `assets/modes/survival/abandoned_city/bridge/survival_city_bridge_pillar_01.png` | `68,103` | `0.06` | `150×400` | `8b/sRGB` | `Y / Y` | `unreferenced_in_target_folder` | — |
| `assets/environment/survival/destroyed_city/terrain/dusty_ground/dusty_ground_with_objects.png` | `66,954` | `0.06` | `1920×1080` | `8b/sRGB` | `Y / Y` | `unreferenced_in_target_folder` | — |
| `assets/obstacles/survival/burning_asteroid/04_warm_glow/warm_asteroid_glow_directional.png` | `66,889` | `0.06` | `512×512` | `8b/sRGB` | `Y / Y` | `unreferenced_in_target_folder` | — |
| `assets/obstacles/survival/burning_asteroid/03_landing_burst/landing_burst_spritesheet_horizontal.png` | `66,184` | `0.06` | `2048×256` | `8b/sRGB` | `Y / Y` | `unreferenced_in_target_folder` | — |
| `assets/modes/survival/abandoned_city/vegetation/survival_city_bush_03.png` | `64,925` | `0.06` | `260×140` | `8b/sRGB` | `Y / Y` | `unreferenced_in_target_folder` | — |
| `assets/obstacles/survival/burning_asteroid/03_landing_burst/landing_burst_spritesheet_grid.png` | `64,750` | `0.06` | `1024×512` | `8b/sRGB` | `Y / Y` | `unreferenced_in_target_folder` | — |
| `assets/environment/survival/destroyed_city/background/distant_towers/distant_electrical_transmission_towers.png` | `63,085` | `0.06` | `1920×1080` | `8b/sRGB` | `Y / Y` | `unreferenced_in_target_folder` | — |
| `assets/environment/survival/destroyed_city/props/electric_poles/damaged_transmission_structure.png` | `63,085` | `0.06` | `1920×1080` | `8b/sRGB` | `Y / Y` | `unreferenced_in_target_folder` | — |
| `assets/modes/survival/abandoned_city/props/survival_city_fence_bent.png` | `62,927` | `0.06` | `311×190` | `8b/sRGB` | `Y / Y` | `unreferenced_in_target_folder` | — |
| `assets/modes/survival/abandoned_city/landmarks/survival_city_water_tower_roof.png` | `61,383` | `0.06` | `274×145` | `8b/sRGB` | `Y / Y` | `unreferenced_in_target_folder` | — |
| `assets/modes/survival/abandoned_city/props/survival_city_fence_gap.png` | `60,827` | `0.06` | `311×190` | `8b/sRGB` | `Y / Y` | `unreferenced_in_target_folder` | — |
| `assets/modes/survival/abandoned_city/vegetation/survival_city_ivy_hanging_02.png` | `60,036` | `0.06` | `200×200` | `8b/sRGB` | `Y / Y` | `unreferenced_in_target_folder` | — |
| `assets/environment/survival/destroyed_city/props/barriers_and_fences/concrete_road_barrier_single.png` | `58,040` | `0.06` | `280×92` | `8b/sRGB` | `Y / Y` | `unreferenced_in_target_folder` | — |
| `assets/survival/obstacles/rolling_giant_tire/giant_tire_small_01.png` | `57,602` | `0.05` | `161×161` | `8b/sRGB` | `Y / Y` | `unreferenced_in_target_folder` | — |
| `assets/obstacles/survival/burning_asteroid/02_fire_sparks_particles/fire_sparks_spritesheet_grid.png` | `56,739` | `0.05` | `384×256` | `8b/sRGB` | `Y / Y` | `unreferenced_in_target_folder` | — |
| `assets/obstacles/survival/burning_asteroid/02_fire_sparks_particles/fire_sparks_spritesheet_horizontal.png` | `56,583` | `0.05` | `768×128` | `8b/sRGB` | `Y / Y` | `unreferenced_in_target_folder` | — |
| `assets/modes/survival/abandoned_city/rubble/survival_city_concrete_chunk_02.png` | `55,966` | `0.05` | `220×160` | `8b/sRGB` | `Y / Y` | `unreferenced_in_target_folder` | — |
| `assets/modes/survival/abandoned_city/props/survival_city_fence_intact.png` | `55,320` | `0.05` | `313×190` | `8b/sRGB` | `Y / Y` | `unreferenced_in_target_folder` | — |
| `assets/survival/obstacles/rolling_giant_tire/giant_tire_small_02.png` | `54,713` | `0.05` | `150×160` | `8b/sRGB` | `Y / Y` | `unreferenced_in_target_folder` | — |
| `assets/modes/survival/abandoned_city_v2/vegetation/veg_09.png` | `50,923` | `0.05` | `153×155` | `8b/sRGB` | `Y / Y` | `unreferenced_in_target_folder` | — |
| `assets/modes/survival/abandoned_city_v2/vegetation/veg_20.png` | `50,798` | `0.05` | `164×162` | `8b/sRGB` | `Y / Y` | `unreferenced_in_target_folder` | — |
| `assets/modes/survival/abandoned_city/rubble/survival_city_concrete_chunk_01.png` | `50,261` | `0.05` | `216×150` | `8b/sRGB` | `Y / Y` | `unreferenced_in_target_folder` | — |
| `assets/survival/collectibles/gems/gem_collect_burst.png` | `49,300` | `0.05` | `192×192` | `8b/sRGB` | `Y / Y` | `unreferenced_in_target_folder` | — |
| `assets/environment/survival/wasteland/environment/distant_rib_field.png` | `45,198` | `0.04` | `1000×320` | `8b/sRGB` | `Y / Y` | `unreferenced_in_target_folder` | — |
| `assets/terrain/rocks/large_rock_boulder_01.png` | `43,880` | `0.04` | `180×131` | `8b/sRGB` | `Y / Y` | `in_target_folder_but_ref_by_menu_core_shared` | scripts/core/Game.gd |
| `assets/modes/survival/abandoned_city/rubble/survival_city_brick_rubble_03.png` | `39,301` | `0.04` | `184×125` | `8b/sRGB` | `Y / Y` | `unreferenced_in_target_folder` | — |
| `assets/survival/collectibles/gems/gem_spin_animation.png` | `38,707` | `0.04` | `210×150` | `8b/sRGB` | `Y / Y` | `unreferenced_in_target_folder` | — |
| `assets/modes/survival/abandoned_city_v2/vegetation/veg_19.png` | `37,730` | `0.04` | `141×117` | `8b/sRGB` | `Y / Y` | `unreferenced_in_target_folder` | — |
| `assets/environment/survival/destroyed_city/props/barriers_and_fences/damaged_fence_chainlink.png` | `36,552` | `0.03` | `1920×1080` | `8b/sRGB` | `Y / Y` | `unreferenced_in_target_folder` | — |
| `assets/modes/survival/abandoned_city/rubble/survival_city_rock_med_02.png` | `34,977` | `0.03` | `162×128` | `8b/sRGB` | `Y / Y` | `unreferenced_in_target_folder` | — |
| `assets/environment/survival/destroyed_city/props/barriers_and_fences/damaged_fence_metal.png` | `34,749` | `0.03` | `1920×1080` | `8b/sRGB` | `Y / Y` | `unreferenced_in_target_folder` | — |
| `assets/environment/survival/destroyed_city/background/cloud_layers/dark_cloud_layer_01.png` | `34,023` | `0.03` | `1920×1080` | `8b/sRGB` | `Y / N` | `unreferenced_in_target_folder` | — |
| `assets/modes/survival/abandoned_city/rubble/survival_city_brick_rubble_02.png` | `33,655` | `0.03` | `168×115` | `8b/sRGB` | `Y / Y` | `unreferenced_in_target_folder` | — |
| `assets/environment/survival/wasteland/environment/distant_desert_horizon.png` | `33,595` | `0.03` | `1920×420` | `8b/sRGB` | `Y / Y` | `unreferenced_in_target_folder` | — |
| `assets/modes/survival/abandoned_city/rubble/survival_city_rock_med_01.png` | `32,566` | `0.03` | `152×128` | `8b/sRGB` | `Y / Y` | `unreferenced_in_target_folder` | — |
| `assets/environment/survival/destroyed_city/background/cloud_layers/dark_cloud_layer_02.png` | `31,457` | `0.03` | `1920×1080` | `8b/sRGB` | `Y / Y` | `unreferenced_in_target_folder` | — |
| `assets/environment/survival/destroyed_city/terrain/dusty_ground/main_dusty_terrain_strip.png` | `31,329` | `0.03` | `1920×1080` | `8b/sRGB` | `Y / Y` | `unreferenced_in_target_folder` | — |
| `assets/modes/survival/abandoned_city/rubble/survival_city_brick_rubble_01.png` | `31,176` | `0.03` | `179×110` | `8b/sRGB` | `Y / Y` | `unreferenced_in_target_folder` | — |
| `assets/modes/survival/abandoned_city_v2/vegetation/veg_11.png` | `30,387` | `0.03` | `138×108` | `8b/sRGB` | `Y / Y` | `unreferenced_in_target_folder` | — |
| `assets/modes/survival/abandoned_city_v2/vegetation/veg_23.png` | `28,834` | `0.03` | `139×95` | `8b/sRGB` | `Y / Y` | `unreferenced_in_target_folder` | — |
| `assets/modes/survival/abandoned_city/vegetation/survival_city_ivy_hanging_01.png` | `27,756` | `0.03` | `95×200` | `8b/sRGB` | `Y / Y` | `unreferenced_in_target_folder` | — |
| `assets/environment/survival/wasteland/sky/wasteland_haze.png` | `26,556` | `0.03` | `640×480` | `8b/sRGB` | `Y / Y` | `unreferenced_in_target_folder` | — |
| `assets/modes/survival/abandoned_city/rubble/survival_city_rebar_debris.png` | `26,307` | `0.03` | `134×130` | `8b/sRGB` | `Y / Y` | `unreferenced_in_target_folder` | — |
| `assets/survival/collectibles/gems/gem_pickup_effect.png` | `23,310` | `0.02` | `192×192` | `8b/sRGB` | `Y / Y` | `unreferenced_in_target_folder` | — |
| `assets/environment/survival/destroyed_city/buildings/apartments/destroyed_apartment_block_01.png` | `23,038` | `0.02` | `750×730` | `8b/sRGB` | `Y / Y` | `unreferenced_in_target_folder` | — |
| `assets/environment/survival/wasteland/terrain/vegetation/treedead3_1.png` | `22,829` | `0.02` | `157×215` | `8b/sRGB` | `Y / Y` | `unreferenced_in_target_folder` | — |
| `assets/environment/survival/destroyed_city/terrain/rubble/concrete_debris_chunk_02.png` | `22,695` | `0.02` | `550×400` | `8b/sRGB` | `Y / N` | `unreferenced_in_target_folder` | — |
| `assets/environment/survival/destroyed_city/props/streetlights/damaged_streetlight.png` | `22,527` | `0.02` | `379×501` | `8b/sRGB` | `Y / Y` | `unreferenced_in_target_folder` | — |
| `assets/environment/survival/wasteland/sky/wasteland_cloud_03.png` | `21,745` | `0.02` | `373×111` | `8b/sRGB` | `Y / Y` | `unreferenced_in_target_folder` | — |
| `assets/modes/survival/abandoned_city/landmarks/survival_city_water_tower_ladder.png` | `21,469` | `0.02` | `55×280` | `8b/sRGB` | `Y / Y` | `unreferenced_in_target_folder` | — |
| `assets/modes/survival/abandoned_city/foreground/survival_city_barrel_dented.png` | `21,031` | `0.02` | `107×128` | `8b/sRGB` | `Y / Y` | `unreferenced_in_target_folder` | — |
| `assets/terrain/surfaces/countryside_earth_strata.png` | `20,830` | `0.02` | `256×256` | `8b/sRGB` | `Y / N` | `unreferenced_in_target_folder` | — |
| `assets/environment/survival/wasteland/sky/wasteland_cloud_01.png` | `20,230` | `0.02` | `298×123` | `8b/sRGB` | `Y / Y` | `unreferenced_in_target_folder` | — |
| `assets/environment/survival/wasteland/sky/wasteland_cloud_02.png` | `20,230` | `0.02` | `298×123` | `8b/sRGB` | `Y / Y` | `unreferenced_in_target_folder` | — |
| `assets/modes/survival/abandoned_city/bridge/survival_city_bridge_pillar_footing.png` | `19,553` | `0.02` | `180×74` | `8b/sRGB` | `Y / Y` | `unreferenced_in_target_folder` | — |
| `assets/modes/survival/abandoned_city/vegetation/survival_city_grass_02.png` | `19,465` | `0.02` | `96×74` | `8b/sRGB` | `Y / Y` | `unreferenced_in_target_folder` | — |
| `assets/modes/survival/abandoned_city/vegetation/survival_city_grass_03.png` | `19,413` | `0.02` | `96×74` | `8b/sRGB` | `Y / Y` | `unreferenced_in_target_folder` | — |
| `assets/modes/survival/abandoned_city/vegetation/survival_city_grass_01.png` | `19,147` | `0.02` | `96×74` | `8b/sRGB` | `Y / Y` | `unreferenced_in_target_folder` | — |
| `assets/environment/survival/destroyed_city/terrain/rubble/concrete_debris_chunk_01.png` | `19,098` | `0.02` | `600×380` | `8b/sRGB` | `Y / N` | `unreferenced_in_target_folder` | — |
| `assets/modes/survival/abandoned_city/vegetation/survival_city_ivy_wall_01.png` | `19,026` | `0.02` | `54×220` | `8b/sRGB` | `Y / Y` | `unreferenced_in_target_folder` | — |
| `assets/survival/obstacles/falling_concrete_chunks/concrete_chunk_medium_02.png` | `18,734` | `0.02` | `98×78` | `8b/sRGB` | `Y / Y` | `unreferenced_in_target_folder` | — |
| `assets/environment/survival/wasteland/sky/wasteland_cloud_wisp.png` | `18,540` | `0.02` | `900×180` | `8b/sRGB` | `Y / Y` | `unreferenced_in_target_folder` | — |
| `assets/environment/survival/destroyed_city/background/sunset_sky/orange_sunset_sky.png` | `18,224` | `0.02` | `1920×1080` | `8b/sRGB` | `Y / N` | `unreferenced_in_target_folder` | — |
| `assets/modes/survival/abandoned_city/vegetation/survival_city_ivy_wall_02.png` | `18,210` | `0.02` | `47×220` | `8b/sRGB` | `Y / Y` | `unreferenced_in_target_folder` | — |
| `assets/modes/survival/abandoned_city/props/survival_city_fence_post.png` | `17,461` | `0.02` | `54×185` | `8b/sRGB` | `Y / Y` | `unreferenced_in_target_folder` | — |
| `assets/effects/wind/streaks/wind_streak_01_single_wave.png` | `17,306` | `0.02` | `512×128` | `8b/sRGB` | `Y / Y` | `in_target_folder_but_ref_by_shared_common` | scripts/ui/home/HomeWindController.gd |
| `assets/modes/survival/abandoned_city/vegetation/survival_city_ivy_hanging_03.png` | `17,172` | `0.02` | `68×200` | `8b/sRGB` | `Y / Y` | `unreferenced_in_target_folder` | — |
| `assets/environment/survival/wasteland/environment/foreground_soil_ridge.png` | `17,096` | `0.02` | `2048×220` | `8b/sRGB` | `Y / Y` | `unreferenced_in_target_folder` | — |
| `assets/environment/survival/destroyed_city/terrain/rocks/small_stone_02.png` | `17,038` | `0.02` | `96×93` | `8b/sRGB` | `Y / Y` | `unreferenced_in_target_folder` | — |
| `assets/environment/survival/destroyed_city/terrain/rocks/small_stone_01.png` | `16,974` | `0.02` | `96×83` | `8b/sRGB` | `Y / Y` | `unreferenced_in_target_folder` | — |
| `assets/environment/survival/destroyed_city/background/distant_city_silhouettes/distant_city_silhouettes_wide.png` | `16,702` | `0.02` | `1920×1080` | `8b/sRGB` | `Y / Y` | `unreferenced_in_target_folder` | — |
| `assets/effects/wind/streaks/wind_streak_02_double_stream.png` | `16,650` | `0.02` | `512×128` | `8b/sRGB` | `Y / Y` | `in_target_folder_but_ref_by_shared_common` | scripts/ui/home/HomeWindController.gd |
| `assets/environment/survival/wasteland/sky/wasteland_cloud_04.png` | `16,567` | `0.02` | `253×106` | `8b/sRGB` | `Y / Y` | `unreferenced_in_target_folder` | — |
| `assets/modes/survival/abandoned_city/vegetation/survival_city_weed_02.png` | `16,347` | `0.02` | `86×68` | `8b/sRGB` | `Y / Y` | `unreferenced_in_target_folder` | — |
| `assets/modes/survival/abandoned_city/vegetation/survival_city_weed_03.png` | `16,225` | `0.02` | `86×68` | `8b/sRGB` | `Y / Y` | `unreferenced_in_target_folder` | — |
| `assets/modes/survival/abandoned_city/vegetation/survival_city_weed_01.png` | `16,003` | `0.02` | `86×68` | `8b/sRGB` | `Y / Y` | `unreferenced_in_target_folder` | — |
| `assets/environment/survival/wasteland/environment/wasteland_vignette.png` | `15,788` | `0.02` | `640×360` | `8b/sRGB` | `Y / Y` | `unreferenced_in_target_folder` | — |
| `assets/modes/survival/abandoned_city/vegetation/survival_city_moss_03.png` | `15,700` | `0.01` | `130×52` | `8b/sRGB` | `Y / Y` | `unreferenced_in_target_folder` | — |
| `assets/modes/survival/abandoned_city/vegetation/survival_city_moss_01.png` | `15,268` | `0.01` | `130×52` | `8b/sRGB` | `Y / Y` | `unreferenced_in_target_folder` | — |
| `assets/environment/survival/wasteland/terrain/landmarks/giant_fossil_rib_silhouette.png` | `15,107` | `0.01` | `512×256` | `8b/sRGB` | `Y / Y` | `unreferenced_in_target_folder` | — |
| `assets/environment/survival/destroyed_city/background/distant_towers/transmission_tower_single.png` | `15,000` | `0.01` | `460×336` | `8b/sRGB` | `Y / Y` | `unreferenced_in_target_folder` | — |
| `assets/environment/survival/destroyed_city/props/electric_poles/broken_electric_pole.png` | `15,000` | `0.01` | `460×336` | `8b/sRGB` | `Y / Y` | `unreferenced_in_target_folder` | — |
| `assets/environment/survival/destroyed_city/terrain/rocks/small_stone_03.png` | `14,927` | `0.01` | `96×69` | `8b/sRGB` | `Y / Y` | `unreferenced_in_target_folder` | — |
| `assets/modes/survival/abandoned_city/vegetation/survival_city_moss_02.png` | `14,891` | `0.01` | `130×52` | `8b/sRGB` | `Y / Y` | `unreferenced_in_target_folder` | — |
| `assets/modes/survival/abandoned_city/foreground/survival_city_barrel_upright.png` | `14,577` | `0.01` | `92×128` | `8b/sRGB` | `Y / Y` | `unreferenced_in_target_folder` | — |
| `assets/obstacles/survival/burning_asteroid/02_fire_sparks_particles/spark_streak_motion.png` | `13,928` | `0.01` | `128×128` | `8b/sRGB` | `Y / Y` | `unreferenced_in_target_folder` | — |
| `assets/environment/survival/wasteland/environment/foreground_stump_01.png` | `13,720` | `0.01` | `280×340` | `8b/sRGB` | `Y / Y` | `unreferenced_in_target_folder` | — |
| `assets/environment/survival/destroyed_city/props/dead_trees/dead_tree_01.png` | `13,487` | `0.01` | `400×225` | `8b/sRGB` | `Y / Y` | `unreferenced_in_target_folder` | — |
| `assets/effects/landing_dust/frames/candidate_01_mushroom_cloud/frame_07.png` | `12,684` | `0.01` | `512×512` | `8b/sRGB` | `Y / Y` | `in_target_folder_but_ref_by_shared_common` | assets/effects/landing_dust/landing_dust_frames.tres, assets/effects/landing_dust/landing_dust_frames.tres<-shared_common |
| `assets/terrain/surfaces/countryside_grass_top.png` | `12,640` | `0.01` | `256×128` | `8b/sRGB` | `Y / N` | `unreferenced_in_target_folder` | — |
| `assets/environment/survival/destroyed_city/background/distant_city_silhouettes/distant_damaged_building_silhouettes.png` | `12,612` | `0.01` | `1920×1080` | `8b/sRGB` | `Y / Y` | `unreferenced_in_target_folder` | — |
| `assets/effects/landing_dust/frames/candidate_01_mushroom_cloud/frame_05.png` | `12,555` | `0.01` | `512×512` | `8b/sRGB` | `Y / Y` | `in_target_folder_but_ref_by_shared_common` | assets/effects/landing_dust/landing_dust_frames.tres, assets/effects/landing_dust/landing_dust_frames.tres<-shared_common |
| `assets/effects/landing_dust/frames/candidate_01_mushroom_cloud/frame_06.png` | `12,422` | `0.01` | `512×512` | `8b/sRGB` | `Y / Y` | `in_target_folder_but_ref_by_shared_common` | assets/effects/landing_dust/landing_dust_frames.tres, assets/effects/landing_dust/landing_dust_frames.tres<-shared_common |
| `assets/environment/survival/wasteland/terrain/vegetation/dry_dead_branches_04.png` | `12,388` | `0.01` | `256×261` | `8b/sRGB` | `Y / Y` | `unreferenced_in_target_folder` | — |
| `assets/environment/survival/destroyed_city/terrain/dusty_ground/uneven_dusty_ground_variation.png` | `12,287` | `0.01` | `1920×1080` | `8b/sRGB` | `Y / Y` | `unreferenced_in_target_folder` | — |
| `assets/environment/survival/destroyed_city/background/distant_city_silhouettes/distant_ruined_city_skyline.png` | `12,131` | `0.01` | `1120×800` | `8b/sRGB` | `Y / Y` | `unreferenced_in_target_folder` | — |
| `assets/obstacles/survival/burning_asteroid/02_fire_sparks_particles/spark_round_ember.png` | `11,739` | `0.01` | `128×128` | `8b/sRGB` | `Y / Y` | `unreferenced_in_target_folder` | — |
| `assets/environment/survival/destroyed_city/buildings/offices/damaged_commercial_office_buildings.png` | `11,589` | `0.01` | `1120×800` | `8b/sRGB` | `Y / Y` | `unreferenced_in_target_folder` | — |
| `assets/modes/survival/abandoned_city/rubble/survival_city_rock_small_03.png` | `11,190` | `0.01` | `82×72` | `8b/sRGB` | `Y / Y` | `unreferenced_in_target_folder` | — |
| `assets/environment/survival/wasteland/environment/foreground_stump_02.png` | `11,106` | `0.01` | `260×300` | `8b/sRGB` | `Y / Y` | `unreferenced_in_target_folder` | — |
| `assets/environment/survival/destroyed_city/effects/fog_haze/dust_fog_overlay.png` | `10,911` | `0.01` | `1920×1080` | `8b/sRGB` | `Y / Y` | `unreferenced_in_target_folder` | — |
| `assets/environment/survival/destroyed_city/effects/sunset_overlay/warm_sunset_lighting_overlay.png` | `10,809` | `0.01` | `1920×1080` | `8b/sRGB` | `Y / Y` | `unreferenced_in_target_folder` | — |
| `assets/effects/wind/leaves/leaf_03_lobed.png` | `10,789` | `0.01` | `256×256` | `8b/sRGB` | `Y / Y` | `in_target_folder_but_ref_by_shared_common` | scripts/ui/home/HomeWindController.gd |
| `assets/environment/survival/destroyed_city/background/haze/dusty_atmospheric_haze_layer.png` | `10,787` | `0.01` | `1920×1080` | `8b/sRGB` | `Y / Y` | `unreferenced_in_target_folder` | — |
| `assets/environment/survival/wasteland/terrain/vegetation/dry_dead_branches_05.png` | `10,668` | `0.01` | `256×256` | `8b/sRGB` | `Y / Y` | `unreferenced_in_target_folder` | — |
| `assets/modes/survival/abandoned_city/rubble/survival_city_rock_small_01.png` | `10,605` | `0.01` | `81×72` | `8b/sRGB` | `Y / Y` | `unreferenced_in_target_folder` | — |
| `assets/effects/wind/leaves/leaf_04_maple.png` | `10,574` | `0.01` | `256×256` | `8b/sRGB` | `Y / Y` | `in_target_folder_but_ref_by_shared_common` | scripts/ui/home/HomeWindController.gd |
| `assets/modes/survival/abandoned_city/rubble/survival_city_rock_small_02.png` | `10,471` | `0.01` | `93×64` | `8b/sRGB` | `Y / Y` | `unreferenced_in_target_folder` | — |
| `assets/effects/wind/leaves/leaf_06_serrated.png` | `10,420` | `0.01` | `256×256` | `8b/sRGB` | `Y / Y` | `in_target_folder_but_ref_by_shared_common` | scripts/ui/home/HomeWindController.gd |
| `assets/environments/heaven/architecture/heaven_arch_stained_glass.png` | `10,174` | `0.01` | `320×320` | `8b/sRGB` | `Y / Y` | `unreferenced_in_target_folder` | — |
| `assets/environment/survival/wasteland/terrain/vegetation/deadtree3.png` | `9,753` | `0.01` | `256×128` | `8b/sRGB` | `Y / Y` | `unreferenced_in_target_folder` | — |
| `assets/effects/landing_dust/frames/candidate_01_mushroom_cloud/frame_04.png` | `9,714` | `0.01` | `512×512` | `8b/sRGB` | `Y / Y` | `in_target_folder_but_ref_by_shared_common` | assets/effects/landing_dust/landing_dust_frames.tres, assets/effects/landing_dust/landing_dust_frames.tres<-shared_common |
| `assets/effects/wind/leaves/leaf_05_heart.png` | `9,710` | `0.01` | `256×256` | `8b/sRGB` | `Y / Y` | `in_target_folder_but_ref_by_other+shared_common` | scripts/environment/LeafFallController.gd, scripts/ui/home/HomeWindController.gd |
| `assets/effects/wind/leaves/leaf_02_teardrop.png` | `9,516` | `0.01` | `256×256` | `8b/sRGB` | `Y / Y` | `in_target_folder_but_ref_by_other+shared_common` | scripts/environment/LeafFallController.gd, scripts/ui/home/HomeWindController.gd |
| `assets/effects/wind/leaves/leaf_01_oval.png` | `9,452` | `0.01` | `256×256` | `8b/sRGB` | `Y / Y` | `in_target_folder_but_ref_by_indian_roadways+other+shared_common` | scripts/environment/LeafFallController.gd, scripts/modes/indian_roads/IndianRoadsAmbienceFX.gd (+1) |
| `assets/effects/wind/dust/dust_01_soft_puff.png` | `9,220` | `0.01` | `256×256` | `8b/sRGB` | `Y / Y` | `in_target_folder_but_ref_by_shared_common` | scripts/ui/home/HomeWindController.gd |
| `assets/environment/survival/wasteland/terrain/vegetation/dead_trunk_128.png` | `9,171` | `0.01` | `128×128` | `8b/sRGB` | `Y / Y` | `unreferenced_in_target_folder` | — |
| `assets/effects/landing_dust/frames/candidate_01_mushroom_cloud/frame_08.png` | `8,717` | `0.01` | `512×512` | `8b/sRGB` | `Y / Y` | `in_target_folder_but_ref_by_shared_common` | assets/effects/landing_dust/landing_dust_frames.tres, assets/effects/landing_dust/landing_dust_frames.tres<-shared_common |
| `assets/environment/survival/destroyed_city/props/fallen_branches/fallen_tree_branch_02.png` | `8,702` | `0.01` | `208×218` | `8b/sRGB` | `Y / Y` | `unreferenced_in_target_folder` | — |
| `assets/environment/survival/wasteland/terrain/slabs/rib_bone_arch_04.png` | `7,998` | `0.01` | `512×137` | `8b/sRGB` | `Y / Y` | `unreferenced_in_target_folder` | — |
| `assets/environment/survival/wasteland/terrain/slabs/rib_bone_arch_03.png` | `7,907` | `0.01` | `512×148` | `8b/sRGB` | `Y / Y` | `unreferenced_in_target_folder` | — |
| `assets/environment/survival/wasteland/terrain/slabs/rib_bone_arch_01.png` | `7,828` | `0.01` | `512×150` | `8b/sRGB` | `Y / Y` | `unreferenced_in_target_folder` | — |
| `assets/environment/survival/destroyed_city/terrain/cracks/ground_crack_detail_01.png` | `7,486` | `0.01` | `650×180` | `8b/sRGB` | `Y / Y` | `unreferenced_in_target_folder` | — |
| `assets/effects/landing_dust/frames/candidate_03_impact_poof/frame_05.png` | `7,297` | `0.01` | `512×512` | `8b/sRGB` | `Y / Y` | `in_target_folder_but_ref_by_shared_common` | assets/effects/landing_dust/landing_dust_frames.tres, assets/effects/landing_dust/landing_dust_frames.tres<-shared_common |
| `assets/effects/wind/dust/dust_02_wispy_cloud.png` | `7,078` | `0.01` | `256×256` | `8b/sRGB` | `Y / Y` | `in_target_folder_but_ref_by_shared_common` | scripts/ui/home/HomeWindController.gd |
| `assets/environment/survival/wasteland/terrain/slabs/giant_rib_segment_05.png` | `7,051` | `0.01` | `512×142` | `8b/sRGB` | `Y / Y` | `unreferenced_in_target_folder` | — |
| `assets/environment/survival/wasteland/terrain/slabs/giant_rib_segment_01.png` | `6,732` | `0.01` | `512×134` | `8b/sRGB` | `Y / Y` | `unreferenced_in_target_folder` | — |
| `assets/effects/landing_dust/frames/candidate_03_impact_poof/frame_07.png` | `6,702` | `0.01` | `512×512` | `8b/sRGB` | `Y / Y` | `in_target_folder_but_ref_by_shared_common` | assets/effects/landing_dust/landing_dust_frames.tres, assets/effects/landing_dust/landing_dust_frames.tres<-shared_common |
| `assets/effects/landing_dust/frames/candidate_03_impact_poof/frame_06.png` | `6,695` | `0.01` | `512×512` | `8b/sRGB` | `Y / Y` | `in_target_folder_but_ref_by_shared_common` | assets/effects/landing_dust/landing_dust_frames.tres, assets/effects/landing_dust/landing_dust_frames.tres<-shared_common |
| `assets/environment/survival/wasteland/terrain/slabs/giant_rib_segment_03.png` | `6,679` | `0.01` | `512×136` | `8b/sRGB` | `Y / Y` | `unreferenced_in_target_folder` | — |
| `assets/environment/survival/wasteland/terrain/slabs/rib_bone_arch_02.png` | `6,634` | `0.01` | `512×143` | `8b/sRGB` | `Y / Y` | `unreferenced_in_target_folder` | — |
| `assets/effects/landing_dust/frames/candidate_03_impact_poof/frame_04.png` | `6,593` | `0.01` | `512×512` | `8b/sRGB` | `Y / Y` | `in_target_folder_but_ref_by_shared_common` | assets/effects/landing_dust/landing_dust_frames.tres, assets/effects/landing_dust/landing_dust_frames.tres<-shared_common |
| `assets/environment/survival/destroyed_city/props/fallen_branches/fallen_tree_branch_01.png` | `6,586` | `0.01` | `234×234` | `8b/sRGB` | `Y / Y` | `unreferenced_in_target_folder` | — |
| `assets/environment/survival/destroyed_city/terrain/cracks/ground_crack_detail_02.png` | `6,481` | `0.01` | `600×180` | `8b/sRGB` | `Y / Y` | `unreferenced_in_target_folder` | — |
| `assets/environment/survival/wasteland/terrain/vegetation/deadtree4_0.png` | `6,352` | `0.01` | `256×128` | `8b/sRGB` | `Y / Y` | `unreferenced_in_target_folder` | — |
| `assets/effects/landing_dust/frames/candidate_01_mushroom_cloud/frame_03.png` | `6,184` | `0.01` | `512×512` | `8b/sRGB` | `Y / Y` | `in_target_folder_but_ref_by_shared_common` | assets/effects/landing_dust/landing_dust_frames.tres, assets/effects/landing_dust/landing_dust_frames.tres<-shared_common |
| `assets/environment/survival/wasteland/terrain/landmarks/broken_road_slab_01.png` | `6,153` | `0.01` | `320×112` | `8b/sRGB` | `Y / Y` | `unreferenced_in_target_folder` | — |
| `assets/survival/collectibles/gems/gem_blue_glow.png` | `6,044` | `0.01` | `128×128` | `8b/sRGB` | `Y / Y` | `unreferenced_in_target_folder` | — |
| `assets/effects/landing_dust/frames/candidate_01_mushroom_cloud/frame_09.png` | `5,907` | `0.01` | `512×512` | `8b/sRGB` | `Y / Y` | `in_target_folder_but_ref_by_shared_common` | assets/effects/landing_dust/landing_dust_frames.tres, assets/effects/landing_dust/landing_dust_frames.tres<-shared_common |
| `assets/effects/landing_dust/frames/candidate_03_impact_poof/frame_03.png` | `5,672` | `0.01` | `512×512` | `8b/sRGB` | `Y / Y` | `in_target_folder_but_ref_by_shared_common` | assets/effects/landing_dust/landing_dust_frames.tres, assets/effects/landing_dust/landing_dust_frames.tres<-shared_common |
| `assets/environments/heaven/decorations/celestial_garden_bed.png` | `5,306` | `0.01` | `420×130` | `8b/sRGB` | `Y / Y` | `unreferenced_in_target_folder` | — |
| `assets/effects/landing_dust/frames/candidate_02_ground_ring/frame_06.png` | `5,281` | `0.01` | `512×512` | `8b/sRGB` | `Y / Y` | `in_target_folder_but_ref_by_shared_common` | assets/effects/landing_dust/landing_dust_frames.tres, assets/effects/landing_dust/landing_dust_frames.tres<-shared_common |
| `assets/environments/heaven/architecture/heaven_viaduct_arch_cutout.png` | `5,102` | `0.00` | `640×280` | `8b/sRGB` | `Y / Y` | `unreferenced_in_target_folder` | — |
| `assets/effects/landing_dust/frames/candidate_02_ground_ring/frame_05.png` | `5,088` | `0.00` | `512×512` | `8b/sRGB` | `Y / Y` | `in_target_folder_but_ref_by_shared_common` | assets/effects/landing_dust/landing_dust_frames.tres, assets/effects/landing_dust/landing_dust_frames.tres<-shared_common |
| `assets/effects/landing_dust/frames/candidate_02_ground_ring/frame_04.png` | `5,087` | `0.00` | `512×512` | `8b/sRGB` | `Y / Y` | `in_target_folder_but_ref_by_shared_common` | assets/effects/landing_dust/landing_dust_frames.tres, assets/effects/landing_dust/landing_dust_frames.tres<-shared_common |
| `assets/modes/survival/abandoned_city/bridge/survival_city_bridge_cracks_rebar.png` | `5,050` | `0.00` | `220×110` | `8b/sRGB` | `Y / Y` | `unreferenced_in_target_folder` | — |
| `assets/effects/landing_dust/frames/candidate_02_ground_ring/frame_03.png` | `4,839` | `0.00` | `512×512` | `8b/sRGB` | `Y / Y` | `in_target_folder_but_ref_by_shared_common` | assets/effects/landing_dust/landing_dust_frames.tres, assets/effects/landing_dust/landing_dust_frames.tres<-shared_common |
| `assets/effects/landing_dust/frames/candidate_03_impact_poof/frame_02.png` | `4,517` | `0.00` | `512×512` | `8b/sRGB` | `Y / Y` | `in_target_folder_but_ref_by_shared_common` | assets/effects/landing_dust/landing_dust_frames.tres, assets/effects/landing_dust/landing_dust_frames.tres<-shared_common |
| `assets/effects/landing_dust/frames/candidate_02_ground_ring/frame_07.png` | `4,446` | `0.00` | `512×512` | `8b/sRGB` | `Y / Y` | `in_target_folder_but_ref_by_shared_common` | assets/effects/landing_dust/landing_dust_frames.tres, assets/effects/landing_dust/landing_dust_frames.tres<-shared_common |
| `assets/ui/survival_difficulty/survival_mode_title.png` | `4,399` | `0.00` | `640×160` | `8b/sRGB` | `Y / Y` | `unreferenced_in_target_folder` | — |
| `assets/effects/landing_dust/frames/candidate_01_mushroom_cloud/frame_02.png` | `4,247` | `0.00` | `512×512` | `8b/sRGB` | `Y / Y` | `in_target_folder_but_ref_by_shared_common` | assets/effects/landing_dust/landing_dust_frames.tres, assets/effects/landing_dust/landing_dust_frames.tres<-shared_common |
| `assets/effects/landing_dust/frames/candidate_02_ground_ring/frame_02.png` | `4,080` | `0.00` | `512×512` | `8b/sRGB` | `Y / Y` | `in_target_folder_but_ref_by_shared_common` | assets/effects/landing_dust/landing_dust_frames.tres, assets/effects/landing_dust/landing_dust_frames.tres<-shared_common |
| `assets/effects/landing_dust/frames/candidate_01_mushroom_cloud/frame_10.png` | `3,904` | `0.00` | `512×512` | `8b/sRGB` | `Y / Y` | `in_target_folder_but_ref_by_shared_common` | assets/effects/landing_dust/landing_dust_frames.tres, assets/effects/landing_dust/landing_dust_frames.tres<-shared_common |
| `assets/obstacles/survival/burning_asteroid/flame_animation_frames/flame_02.png` | `3,774` | `0.00` | `140×140` | `8b/sRGB` | `Y / Y` | `unreferenced_in_target_folder` | — |
| `assets/obstacles/survival/burning_asteroid/flame_animation_frames/flame_01.png` | `3,712` | `0.00` | `140×140` | `8b/sRGB` | `Y / Y` | `unreferenced_in_target_folder` | — |
| `assets/effects/landing_dust/frames/candidate_02_ground_ring/frame_01.png` | `3,544` | `0.00` | `512×512` | `8b/sRGB` | `Y / Y` | `in_target_folder_but_ref_by_shared_common` | assets/effects/landing_dust/landing_dust_frames.tres, assets/effects/landing_dust/landing_dust_frames.tres<-shared_common |
| `assets/effects/landing_dust/particles/mushroom_stem_plume.png` | `3,492` | `0.00` | `256×256` | `8b/sRGB` | `Y / Y` | `unreferenced_in_target_folder` | — |
| `assets/environment/survival/wasteland/terrain/rocks/desert_rock_small_34.png` | `3,239` | `0.00` | `40×32` | `8b/sRGB` | `Y / Y` | `unreferenced_in_target_folder` | — |
| `assets/obstacles/survival/burning_asteroid/flame_animation_frames/flame_03.png` | `3,227` | `0.00` | `140×140` | `8b/sRGB` | `Y / Y` | `unreferenced_in_target_folder` | — |
| `assets/effects/landing_dust/frames/candidate_03_impact_poof/frame_01.png` | `3,196` | `0.00` | `512×512` | `8b/sRGB` | `Y / Y` | `in_target_folder_but_ref_by_shared_common` | assets/effects/landing_dust/landing_dust_frames.tres, assets/effects/landing_dust/landing_dust_frames.tres<-shared_common |
| `assets/environment/survival/wasteland/terrain/rocks/desert_rock_small_35.png` | `3,144` | `0.00` | `40×32` | `8b/sRGB` | `Y / Y` | `unreferenced_in_target_folder` | — |
| `assets/environments/heaven/decorations/celestial_planter_urn.png` | `2,927` | `0.00` | `180×240` | `8b/sRGB` | `Y / Y` | `unreferenced_in_target_folder` | — |
| `assets/environments/heaven/architecture/heaven_marble_floor.png` | `2,848` | `0.00` | `1920×100` | `8b/sRGB` | `Y / Y` | `unreferenced_in_target_folder` | — |
| `assets/environments/heaven/architecture/heaven_marble_balustrade.png` | `2,768` | `0.00` | `640×96` | `8b/sRGB` | `Y / Y` | `unreferenced_in_target_folder` | — |
| `assets/environment/survival/destroyed_city/terrain/dusty_ground/apocalyptic_road_ribbon.png` | `2,724` | `0.00` | `256×64` | `8b/sRGB` | `Y / Y` | `unreferenced_in_target_folder` | — |
| `assets/effects/landing_dust/particles/dust_puff_particle.png` | `2,722` | `0.00` | `256×256` | `8b/sRGB` | `Y / Y` | `unreferenced_in_target_folder` | — |
| `assets/obstacles/survival/burning_asteroid/02_fire_sparks_particles/spark_fleck_sharp_02.png` | `2,704` | `0.00` | `128×128` | `8b/sRGB` | `Y / Y` | `unreferenced_in_target_folder` | — |
| `assets/effects/landing_dust/frames/candidate_01_mushroom_cloud/frame_01.png` | `2,547` | `0.00` | `512×512` | `8b/sRGB` | `Y / Y` | `in_target_folder_but_ref_by_shared_common` | assets/effects/landing_dust/landing_dust_frames.tres, assets/effects/landing_dust/landing_dust_frames.tres<-shared_common |
| `assets/modes/survival/abandoned_city/foreground/survival_city_metal_scrap.png` | `2,314` | `0.00` | `140×72` | `8b/sRGB` | `Y / Y` | `unreferenced_in_target_folder` | — |
| `assets/environment/survival/wasteland/sky/wasteland_sky_gradient.png` | `2,284` | `0.00` | `64×1024` | `8b/sRGB` | `Y / N` | `unreferenced_in_target_folder` | — |
| `assets/modes/survival/abandoned_city/foreground/survival_city_tire_debris.png` | `2,281` | `0.00` | `96×60` | `8b/sRGB` | `Y / Y` | `unreferenced_in_target_folder` | — |
| `assets/effects/landing_dust/frames/candidate_01_mushroom_cloud/frame_11.png` | `2,183` | `0.00` | `512×512` | `8b/sRGB` | `Y / Y` | `in_target_folder_but_ref_by_shared_common` | assets/effects/landing_dust/landing_dust_frames.tres, assets/effects/landing_dust/landing_dust_frames.tres<-shared_common |
| `assets/environment/survival/destroyed_city/background/distant_city_silhouettes/damaged_buildings_parallax.png` | `2,077` | `0.00` | `480×320` | `8b/sRGB` | `Y / Y` | `unreferenced_in_target_folder` | — |
| `assets/obstacles/survival/burning_asteroid/02_fire_sparks_particles/spark_fleck_sharp_01.png` | `2,005` | `0.00` | `128×128` | `8b/sRGB` | `Y / Y` | `unreferenced_in_target_folder` | — |
| `assets/modes/survival/abandoned_city/bridge/survival_city_bridge_railing_bent.png` | `1,870` | `0.00` | `520×96` | `8b/sRGB` | `Y / Y` | `unreferenced_in_target_folder` | — |
| `assets/effects/landing_dust/particles/ground_shockwave_ring.png` | `1,848` | `0.00` | `256×256` | `8b/sRGB` | `Y / Y` | `unreferenced_in_target_folder` | — |
| `assets/terrain/rocks/small_stones_pebbles.png` | `1,751` | `0.00` | `70×70` | `8b/sRGB` | `Y / Y` | `unreferenced_in_target_folder` | — |
| `assets/survival/collectibles/gems/gem_blue_idle.png` | `1,526` | `0.00` | `128×128` | `8b/sRGB` | `Y / Y` | `unreferenced_in_target_folder` | — |
| `assets/ui/survival_difficulty/start_survival_button.png` | `1,487` | `0.00` | `280×70` | `8b/sRGB` | `Y / Y` | `unreferenced_in_target_folder` | — |
| `assets/ui/survival_difficulty/start_survival_button_pressed.png` | `1,486` | `0.00` | `280×70` | `8b/sRGB` | `Y / Y` | `unreferenced_in_target_folder` | — |
| `assets/effects/landing_dust/frames/candidate_01_mushroom_cloud/frame_12.png` | `1,455` | `0.00` | `512×512` | `8b/sRGB` | `Y / Y` | `in_target_folder_but_ref_by_shared_common` | assets/effects/landing_dust/landing_dust_frames.tres, assets/effects/landing_dust/landing_dust_frames.tres<-shared_common |
| `assets/environment/survival/destroyed_city/props/dead_trees/dead_tree_tall_03.png` | `1,156` | `0.00` | `64×64` | `8b/sRGB` | `Y / Y` | `unreferenced_in_target_folder` | — |
| `assets/effects/landing_dust/frames/candidate_02_ground_ring/frame_08.png` | `1,096` | `0.00` | `512×512` | `1b/sRGB` | `Y / Y` | `in_target_folder_but_ref_by_shared_common` | assets/effects/landing_dust/landing_dust_frames.tres, assets/effects/landing_dust/landing_dust_frames.tres<-shared_common |
| `assets/effects/landing_dust/frames/candidate_03_impact_poof/frame_08.png` | `1,096` | `0.00` | `512×512` | `1b/sRGB` | `Y / Y` | `in_target_folder_but_ref_by_shared_common` | assets/effects/landing_dust/landing_dust_frames.tres, assets/effects/landing_dust/landing_dust_frames.tres<-shared_common |
| `assets/ui/survival_difficulty/back_button_pressed.png` | `1,007` | `0.00` | `140×60` | `8b/sRGB` | `Y / Y` | `unreferenced_in_target_folder` | — |
| `assets/ui/survival_difficulty/back_button.png` | `994` | `0.00` | `140×60` | `8b/sRGB` | `Y / Y` | `unreferenced_in_target_folder` | — |
| `assets/terrain/rocks/rock_hill_slope_left.png` | `767` | `0.00` | `70×70` | `8b/sRGB` | `Y / Y` | `unreferenced_in_target_folder` | — |
| `assets/modes/survival/abandoned_city/bridge/survival_city_bridge_railing_intact.png` | `728` | `0.00` | `520×96` | `8b/sRGB` | `Y / Y` | `unreferenced_in_target_folder` | — |
| `assets/terrain/rocks/rock_hill_slope_right.png` | `682` | `0.00` | `70×70` | `8b/sRGB` | `Y / Y` | `unreferenced_in_target_folder` | — |
| `assets/effects/landing_dust/particles/floating_dust_speck_03.png` | `612` | `0.00` | `128×128` | `8b/sRGB` | `Y / Y` | `unreferenced_in_target_folder` | — |
| `assets/effects/landing_dust/particles/floating_dust_speck_02.png` | `535` | `0.00` | `128×128` | `8b/sRGB` | `Y / Y` | `unreferenced_in_target_folder` | — |
| `assets/effects/landing_dust/particles/floating_dust_speck_01.png` | `476` | `0.00` | `128×128` | `8b/sRGB` | `Y / Y` | `in_target_folder_but_ref_by_shared_common` | scenes/components/effects/landing_dust_effect.tscn |
| `assets/environment/survival/wasteland/terrain/underground/particleBrick1b.png` | `356` | `0.00` | `21×21` | `8b/sRGB` | `Y / Y` | `unreferenced_in_target_folder` | — |
| `assets/environment/survival/wasteland/terrain/underground/particleBrick2b.png` | `353` | `0.00` | `21×21` | `8b/sRGB` | `Y / Y` | `unreferenced_in_target_folder` | — |
| `assets/environment/survival/wasteland/terrain/underground/particleBrick1a.png` | `201` | `0.00` | `19×14` | `8b/sRGB` | `Y / Y` | `unreferenced_in_target_folder` | — |
| `assets/environment/survival/wasteland/terrain/underground/particleBrick2a.png` | `191` | `0.00` | `19×14` | `8b/sRGB` | `Y / Y` | `unreferenced_in_target_folder` | — |

