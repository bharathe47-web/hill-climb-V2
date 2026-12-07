# Hell Road Rim — Molten Lava Racing Track Texture

*Build spec for agy — Hill Climb V2 (bharathe47-web/hill-climb-V2)*

This is a single, scoped fix for Hell's rim line only. It does not touch Hell's base road surface texture, Heaven's rim (separate doc: Heaven Road Gold Rim Upgrade), Normal-land, the foreboding runway, or the landslide ramp.

## Goal

Add the supplied `Molten Lava Racing Track` image as the actual texture for Hell's road rim, replacing the current flat orange line.

## Root cause / current state (verified in current `main`)

Hell's road currently has two separate visual layers in `scripts/terrain/TerrainSegment.gd`:

1. **Base surface** (`ground_polygon`) — tiled with `hell_volcanic_brick_surface.png` via `hell_terrain_profile.ground_texture` (set in `scripts/terrain/BiomeTerrainProfile.gd`'s `create_hell_profile()`). This is working correctly and is **not** part of this fix.
2. **Rim line** (`grass_line`) — for Hell, this is currently just a flat color, no texture:

```
active_grass_col = Color(1.0, 0.52, 0.10, 1.0) # Radiant molten crust rim
active_grass_hl = Color(1.0, 0.75, 0.25, 0.95)
active_grass_width = 3.0
active_grass_hl_width = 1.5
```

...and later, where the line is actually drawn:

```
if grass_line:
    grass_line.visible = true
    grass_line.points = generated_surface_points
    grass_line.width = 2.0
    grass_line.default_color = active_grass_col
    grass_line.joint_mode = Line2D.LINE_JOINT_ROUND
    grass_line.begin_cap_mode = Line2D.LINE_CAP_ROUND
    grass_line.end_cap_mode = Line2D.LINE_CAP_ROUND
    grass_line.antialiased = true
    grass_line.z_index = 0
```

Note `grass_line.width` is hardcoded to `2.0` for every biome, completely ignoring the `active_grass_width` variable computed just above it (Hell's is `3.0`) — that variable is dead code today. `grass_line` also never has a `.texture` set anywhere in the file; it's always a flat color line. The supplied image is shaped like a rim/edge trim (not a fill pattern) and matches the "radiant molten crust rim" description in the code almost exactly — this is the layer it belongs on.

## Fix

Scoped to Hell only (`is_hell`):

1. Add the supplied file to the project alongside Hell's existing textures, matching the existing folder convention: `res://assets/environments/hell/architecture/stone_terrain/molten_lava_racing_track.png`.
2. Declare it alongside the other `TEX_*` constants near the top of `TerrainSegment.gd`:

```
const TEX_HELL_MOLTEN_RIM: Texture2D = preload("res://assets/environments/hell/architecture/stone_terrain/molten_lava_racing_track.png")
```

3. In the Hell branch of the color/texture setup (where `active_grass_col`, `active_grass_hl`, etc. are assigned for `is_hell`), nothing needs to change — those values stay as fallback/tint reference. The actual wiring happens where `grass_line` is built: for Hell specifically, set `grass_line.texture = TEX_HELL_MOLTEN_RIM`, set `grass_line.texture_mode = Line2D.LINE_TEXTURE_TILE` so the image repeats along the road's length rather than stretching into one smear, and set `grass_line.default_color = Color(1, 1, 1, 1)` for Hell only so the texture's own baked color shows through undistorted instead of being multiplied by the flat orange tint. Every other biome keeps its current flat-color behavior (no texture, `default_color = active_grass_col`, unchanged).
4. Widen the rim for Hell so the texture's crack/glow detail is actually visible — a flat 2px line would flatten any texture into an unreadable sliver. Use `active_grass_width` (`3.0`) as a starting point and tune up from there by eye; this is independent of the Heaven rim doc's own width fix and should only affect Hell.
5. Check the new PNG's import settings in Godot (Import dock → texture repeat/flags) and make sure repeat is enabled — `Line2D.LINE_TEXTURE_TILE` needs the texture's own import settings to allow repeating, or it will clamp/stretch instead of tiling.
6. The image has clean, rounded/faded ends rather than a confirmed seamless tile. Check in-engine whether tiling it along a long road segment produces a visible repeating seam. Lava cracks are irregular enough that this is often forgiving, but if the repeated ends are visually obvious, switch to `Line2D.LINE_TEXTURE_STRETCH` instead (one continuous stretch per segment, no repeat) — use whichever actually looks right in-game, and note in your report which one you landed on and why.

Leave `grass_highlight_line` hidden for Hell (same as it is today) — that's a separate possible future enhancement, not part of this fix. Leave `ground_polygon`, `active_ground_tex`, and everything in the `SubsoilPolygon` block completely untouched.

## Acceptance criteria

- Hell's road rim now visibly shows the molten lava texture (cracks, glow) instead of a flat orange line.
- The rim is wide enough that the texture's detail actually reads, not just a thin colored sliver.
- The rim correctly follows the terrain contour on slopes, crests, and dips in Hell — not just flat stretches.
- No visible repeating-seam artifact from tiling (or, if `STRETCH` mode was used instead, no obvious squish/distortion on long segments).
- Hell's base brick surface, `grass_highlight_line`'s hidden state, and every other biome's rim (Heaven, Normal, foreboding runway, landslide) are pixel-for-pixel unchanged.
- No frame-rate regression.

## Report back

Confirm the exact commit hash pushed to `main`, the final rim width you landed on, which texture mode you used (tile vs stretch) and why, and confirm you checked it on a slope/crest in Hell, not just flat road.
