# Foreboding Runway Texture Removal (600–700m Window)

*Build spec for agy — Hill Climb V2 (bharathe47-web/hill-climb-V2)*

This is a single, scoped fix for the wrong road texture on the Normal-land stretch right after Heaven (the 600–700m window before the Hell landslide). It does not touch the Heaven guardian fix, the lava-melt fix, the Hell reverse-cap fix, or the suspension/drivetrain doc — those are separate.

## Problem

Screenshot comparison: the correct look (a normal 96m shot) shows the standard green countryside road. The wrong look (a 626m shot, which falls inside the 600–700m window right after Heaven) shows a dark, cracked road instead — it should look the same as the correct screenshot, not different.

## Root cause (verified in current `main`) — two separate flags set the same wrong texture

The 600–700m stretch is an intentional named design state — `scripts/progression/WorldCycleSchedule.gd` calls it `"Normal Land (Foreboding Runway)"` with `profile_key: "normal_land_foreboding"` — used to foreshadow the upcoming Hell transition. That naming/state-machine layer is fine and should stay (it may drive music or other cues); the problem is specifically the ground texture it currently renders with.

In `scripts/terrain/TerrainSegment.gd`, there's a branch that overrides the normal ground texture whenever `is_foreboding_runway` is true:

```
elif is_foreboding_runway and not is_heaven and not is_hell:
    is_floating_platform = false
    active_ground_col = Color(0.92, 0.88, 0.84, 1.0)
    active_subsoil_col = Color(0.78, 0.70, 0.64, 1.0)
    active_grass_col = Color(0.56, 0.48, 0.26, 0.95)
    active_grass_hl = Color(0.76, 0.64, 0.34, 0.65)
    active_ground_tex = TEX_CRACKED_ASPHALT
    active_subsoil_tex = TEX_SOIL_SUBSURFACE
    active_ground_tex_scale = Vector2(0.65, 0.85)
```

This is what paints the dark cracked road. It's set to `true` from two separate places in `scripts/terrain/TerrainGenerator.gd`, both of which need to change together or the texture will keep reappearing from whichever one is missed:

1. The explicit call: `_spawn_normal_runway_step(landslide_start_x, true)` (around line 492) — this is the only call site anywhere in the file that passes `true` for the `foreboding` parameter.
2. The automatic per-segment assignment in `_create_segment()`: `seg.is_foreboding_runway = _is_foreboding_normal_x(seg.start_world_x) and type != TerrainSegment.SegmentType.LANDSLIDE_COLLAPSE`, where `_is_foreboding_normal_x(world_x)` independently returns `true` for the exact same 600–700m (+1000m×cycle) window — so even a segment spawned some other way in that x-range gets the same override, regardless of the `foreboding` parameter above.

Confirmed: `get_profile_for_world_x()` in `TerrainGenerator.gd` only ever resolves to one of `normal_terrain_profile` / `heaven_terrain_profile` / `hell_terrain_profile` based on biome type — it does not read `profile_key` from the schedule at all. So the segment's actual `terrain_profile` for this window is already the correct, plain Normal profile; the cracked-asphalt look is coming entirely from the `is_foreboding_runway` branch above, not from a profile mismatch.

## Fix

Two small changes, both needed:

1. In `TerrainGenerator.gd`, change the explicit call from `_spawn_normal_runway_step(landslide_start_x, true)` to `_spawn_normal_runway_step(landslide_start_x, false)`.
2. In `TerrainGenerator.gd`, make `_is_foreboding_normal_x()` always return `false` (simplest: replace its body with `return false`, keep the function and its signature intact since it's still called from both places above — don't delete it, just neutralize it).

Do not touch `WorldCycleSchedule.gd`'s `"normal_land_foreboding"` profile key, state name, or the `from_biome`/`to_biome` transition fields — none of that is the problem, and changing it risks affecting music or other systems that may read that state name. This fix is scoped to the two texture-trigger points above only.

Also leave `_build_foreboding_runway_decorations()` in `TerrainSegment.gd` as-is (it becomes unreachable once `is_foreboding_runway` is never true, which is fine — don't delete it in case it's wanted again later).

## Acceptance criteria

- The 600–700m stretch (and the equivalent window in every later 1000m cycle) now renders with the same green/standard Normal-land road as the rest of the Normal sections — no cracked/dark asphalt anywhere in that window.
- Verify across at least two cycles (`cycle_idx` 0 and 1), not just the first occurrence.
- No change to any other Normal-land stretch, the Heaven or Hell sections, or the `"Normal Land (Foreboding Runway)"` state name / `profile_key` / biome-transition metadata in `WorldCycleSchedule.gd`.
- No change to the Heaven guardian fix, the lava-melt fix, the Hell reverse-cap fix, or the suspension/drivetrain fix.
- No frame-rate or generation-timing regression — this is two small, targeted changes.

## Report back

Confirm the exact commit hash pushed to `main`, and confirm you verified both of the two trigger points were changed (not just one) by actually watching the 600–700m stretch in at least two cycles.
