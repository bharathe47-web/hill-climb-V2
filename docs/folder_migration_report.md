# Folder Migration Report — Pre-AAB Restructuring

**Project:** Hill Climb V2 (`/home/daniel/hill-climb-V2`)  
**Branch:** `garage-and-vehicle` (based on `45bb750`)  
**Date:** 2026-12-22  
**External backup:** `/home/daniel/hill_climb_v2_backups/20261222-175830_pre_aab/` (`375 MiB`, `4,455` files)

---

## Summary

- Migrated **50 Git-tracked entries** (32 asset directories/files + 18 matching `.import` sidecars) via `git mv` into the modular Play Asset Delivery-ready layout under `assets/modes/indian_roadways/`.
- Removed the now-empty legacy directories `assets/backgrounds/` and `assets/indian_locations/`.
- Updated **`res://` and bare `assets/` references across `49` non-`.import` files** (`resources/`, `scenes/`, `scripts/`, `tests/`) plus **`731` `.import` sidecars**.
- Replaced 4 dynamic path-format lines in `scripts/modes/indian_roads/IndianRoadTerrainV2.gd` with `_get_state_locations_base(state_id)` and updated the `visual_upgrade_v2/` path replacement in `scripts/modes/indian_roads/LandmarkV2.gd:62`.
- Reimported **`983` assets** cleanly via `godot --headless --import` (exit `0`, zero errors).
- Verified **0 obsolete references** to `assets/backgrounds/`, `assets/indian_locations/`, or `assets/indian_roads/` remain in `scripts/`, `scenes/`, `resources/`, or `tests/`.

---

## Complete Move Table (`git mv`)

| Original Path | New Path | Role |
|---|---|---|
| `assets/indian_roads` | `assets/modes/indian_roadways/common/roads` | Common Indian Roadways roads/props/signs |
| `assets/indian_locations/india_map_states.png` | `assets/modes/indian_roadways/common/ui/india_map_states.png` | Common StateSelection hub map |
| `assets/indian_locations/state_select_goa.png` | `assets/modes/indian_roadways/common/ui/state_select_goa.png` | Common StateSelection card |
| `assets/indian_locations/state_select_gujarat.png` | `assets/modes/indian_roadways/common/ui/state_select_gujarat.png` | Common StateSelection card |
| `assets/indian_locations/state_select_kerala.png` | `assets/modes/indian_roadways/common/ui/state_select_kerala.png` | Common StateSelection card |
| `assets/indian_locations/state_select_rajasthan.png` | `assets/modes/indian_roadways/common/ui/state_select_rajasthan.png` | Common StateSelection card |
| `assets/indian_locations/state_select_tamil_nadu.png` | `assets/modes/indian_roadways/common/ui/state_select_tamil_nadu.png` | Common StateSelection card |
| `assets/indian_locations/state_select_telangana.png` | `assets/modes/indian_roadways/common/ui/state_select_telangana.png` | Common StateSelection card |
| `assets/backgrounds/tamil_nadu` | `assets/modes/indian_roadways/maps/starter/tamil_nadu/backgrounds` | Starter map (`tamil_nadu`) |
| `assets/indian_locations/tamil_nadu` | `assets/modes/indian_roadways/maps/starter/tamil_nadu/locations` | Starter map (`tamil_nadu`) |
| `assets/indian_locations/visual_upgrade_v2` | `assets/modes/indian_roadways/maps/starter/tamil_nadu/visual_upgrade_v2` | Starter map (`tamil_nadu` Meenakshi V2) |
| `assets/indian_locations/tamil_nadu_chennai_marina_lighthouse.png` | `assets/modes/indian_roadways/maps/starter/tamil_nadu/tamil_nadu_chennai_marina_lighthouse.png` | Starter map (`tamil_nadu`) |
| `assets/indian_locations/tamil_nadu_madurai_meenakshi_temple.png` | `assets/modes/indian_roadways/maps/starter/tamil_nadu/tamil_nadu_madurai_meenakshi_temple.png` | Starter map (`tamil_nadu`) |
| `assets/indian_locations/tamil_nadu_madurai_meenakshi_temple_old.png` | `assets/modes/indian_roadways/maps/starter/tamil_nadu/tamil_nadu_madurai_meenakshi_temple_old.png` | Starter map (`tamil_nadu`, unreferenced legacy) |
| `assets/indian_locations/tamil_nadu_state_map.svg` | `assets/modes/indian_roadways/maps/starter/tamil_nadu/tamil_nadu_state_map.svg` | Starter map (`tamil_nadu`) |
| `assets/indian_locations/tamil_nadu_thiruvalluvar_statue.png` | `assets/modes/indian_roadways/maps/starter/tamil_nadu/tamil_nadu_thiruvalluvar_statue.png` | Starter map (`tamil_nadu`) |
| `assets/indian_locations/tamil_nadu_vivekananda_rock_memorial.png` | `assets/modes/indian_roadways/maps/starter/tamil_nadu/tamil_nadu_vivekananda_rock_memorial.png` | Starter map (`tamil_nadu`) |
| `assets/backgrounds/goa` | `assets/modes/indian_roadways/maps/optional/map_02/backgrounds` | Optional pack `map_02` (Goa) |
| `assets/indian_locations/goa` | `assets/modes/indian_roadways/maps/optional/map_02/locations` | Optional pack `map_02` (Goa) |
| `assets/indian_locations/goa_state_map.svg` | `assets/modes/indian_roadways/maps/optional/map_02/goa_state_map.svg` | Optional pack `map_02` (Goa) |
| `assets/backgrounds/kerala` | `assets/modes/indian_roadways/maps/optional/map_03/backgrounds` | Optional pack `map_03` (Kerala) |
| `assets/indian_locations/kerala` | `assets/modes/indian_roadways/maps/optional/map_03/locations` | Optional pack `map_03` (Kerala) |
| `assets/indian_locations/kerala_state_map.svg` | `assets/modes/indian_roadways/maps/optional/map_03/kerala_state_map.svg` | Optional pack `map_03` (Kerala) |
| `assets/backgrounds/rajasthan` | `assets/modes/indian_roadways/maps/optional/map_04/backgrounds` | Optional pack `map_04` (Rajasthan) |
| `assets/indian_locations/rajasthan` | `assets/modes/indian_roadways/maps/optional/map_04/locations` | Optional pack `map_04` (Rajasthan) |
| `assets/indian_locations/rajasthan_state_map.svg` | `assets/modes/indian_roadways/maps/optional/map_04/rajasthan_state_map.svg` | Optional pack `map_04` (Rajasthan) |
| `assets/backgrounds/gujarat` | `assets/modes/indian_roadways/maps/optional/map_05/backgrounds` | Optional pack `map_05` (Gujarat) |
| `assets/indian_locations/gujarat` | `assets/modes/indian_roadways/maps/optional/map_05/locations` | Optional pack `map_05` (Gujarat) |
| `assets/indian_locations/gujarat_state_map.svg` | `assets/modes/indian_roadways/maps/optional/map_05/gujarat_state_map.svg` | Optional pack `map_05` (Gujarat) |
| `assets/backgrounds/telangana` | `assets/modes/indian_roadways/maps/optional/map_06/backgrounds` | Optional pack `map_06` (Telangana) |
| `assets/indian_locations/telangana` | `assets/modes/indian_roadways/maps/optional/map_06/locations` | Optional pack `map_06` (Telangana) |
| `assets/indian_locations/telangana_state_map.svg` | `assets/modes/indian_roadways/maps/optional/map_06/telangana_state_map.svg` | Optional pack `map_06` (Telangana) |

*(Matching `.import` sidecars for the 18 loose files moved identically alongside each file.)*

---

## Directories Intentionally Retained at Existing Paths

Per Phase 1 (*"If moving a resource would create significant risk, retain its existing location and document the reason"*), these base-install directories were kept stable to avoid unnecessary cross-project churn across 103 `.tscn` and 238 `.gd` files:

- `assets/vehicles/`, `assets/garage/`, `assets/ui/`, `assets/fonts/`, `assets/images/`, `assets/effects/`, `assets/audio/`, `assets/environments/`, `assets/environment/`, `assets/modes/survival/`, `assets/obstacles/`, `assets/survival/`, `assets/terrain/` — all part of the **initial base installation**.
- `assets/audio/indian_roads/music/hitslab-indian-indian-music-634358.mp3` — kept with the audio tree (shared Indian Roadways music, belongs in the base install).
- `scenes/`, `scripts/`, `resources/`, `tests/`, `docs/`, `videos/`, `art/` — already cleanly separated at project root.
- `aaaaa/` (`219 MiB`) — raw third-party reference asset pack archive containing `.gdignore` (ignored by Godot import/export). **Not modified or deleted** without explicit user approval; note it accounts for `36.4%` of the repo working tree size.

---

## Post-Migration Broken-Path Check

- `grep -rnE 'assets/(backgrounds|indian_locations|indian_roads)/' scripts/ scenes/ resources/ tests/` → **0 matches**.
- Full-project `res://` asset existence scan (`.png/.jpg/.jpeg/.webp/.svg/.wav/.ogg/.mp3/.ttf/.otf/.tscn/.tres/.gdshader`) → **0 missing assets**.
