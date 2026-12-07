# Normal-Land Road Thickness & Color Gradient Fix

*Build spec for agy — Hill Climb V2 (bharathe47-web/hill-climb-V2)*

This is a single, scoped visual-quality fix for the standard Normal-land road surface. It does not touch the Heaven guardian fix, the lava-melt fix, the Hell reverse-cap fix, the foreboding-runway texture fix, or the suspension/drivetrain fix — those are separate docs. It also does not touch the soil/subsoil layer in any way.

## Problem

The Normal-land road reads as thin and flat compared to the other biomes, and its shading doesn't give it the richer, more "painted" look a higher-quality reference image has. It needs to look thicker and have a warmer, multi-tone color gradient instead of its current flat near-grey shading — while the soil layer underneath stays exactly as it is.

## Root cause (verified in current `main`)

In `scripts/terrain/TerrainSegment.gd`, the visible road crust is the `GroundPolygon`, whose depth is set per segment type:

```
if is_heaven:
    visual_surface_band_depth = 68.0
elif segment_type == SegmentType.RAMP_NORMAL_TO_HEAVEN:
    visual_surface_band_depth = 52.0
elif segment_type == SegmentType.LANDSLIDE_COLLAPSE:
    visual_surface_band_depth = 56.0
elif is_foreboding_runway and not is_heaven and not is_hell:
    visual_surface_band_depth = 56.0
elif is_hell:
    visual_surface_band_depth = 56.0
else:
    # Clean, slim countryside grass crest (38px depth) seamlessly transitioning to the earth body
    visual_surface_band_depth = 38.0
```

Standard Normal land falls into that final `else` branch at **38px** — the thinnest road band of any biome in the game (Hell/landslide/foreboding runway are 56px, Heaven is 68px). That's the main reason it looks undersized next to everything else.

Its shading is also flatter than the rest. Right after the band is built, it's colored with just two vertex-color stops:

```
var ground_colors := PackedColorArray()
for pt in generated_surface_points:
    ground_colors.append(Color(1.1, 1.1, 1.02, 1.0))
for i in range(generated_surface_points.size() - 1, -1, -1):
    ground_colors.append(Color(0.88, 0.88, 0.88, 1.0))
ground_polygon.vertex_colors = ground_colors
```

This multiplies the `countryside_grass_top` texture from a near-white highlight at the top down to a flat, near-neutral `(0.88, 0.88, 0.88)` grey at the bottom. Multiplying toward grey desaturates whatever warmth is in the texture as it goes down, which is what makes the band read as flat/washed-out instead of a rich, worn dirt road.

Neither of these changes touches `SubsoilPolygon`, `active_subsoil_col`, or `subsoil_texture` (the `countryside_earth_strata` soil layer) — that part of the code is untouched and must stay that way.

## Fix

### 1. Thickness

In the `else` branch above, raise Normal land's `visual_surface_band_depth` from `38.0` to `62.0` — thick enough to sit confidently next to Hell's 56px and Heaven's 68px instead of looking undersized. Leave every other branch (Heaven, ramp, landslide, foreboding runway, Hell) exactly as they are.

### 2. Color — a real 4-stop warm gradient, not a flatten-to-grey

Replace the two-stop grey-converging gradient with four warm stops across the band, from a sunlit rim at the top down to a shadowed edge at the bottom (still multiplying over the existing `countryside_grass_top` texture, not replacing it):

| Stop (top → bottom) | Color | Feel |
|---|---|---|
| Top rim | `#F2D9A8` — `Color(0.95, 0.85, 0.66, 1.0)` | sunlit crest |
| Upper-mid | `#C99A62` — `Color(0.79, 0.60, 0.39, 1.0)` | sandy worn path |
| Lower-mid | `#8B5E3C` — `Color(0.55, 0.37, 0.24, 1.0)` | packed dirt |
| Bottom edge | `#5A3D28` — `Color(0.35, 0.24, 0.16, 1.0)` | shadow, blends toward soil |

The current code only has two vertex rows (top row = `generated_surface_points`, bottom row = the same points offset by `visual_surface_band_depth`), which is why it can only ever do a 2-stop gradient. To get a smooth 4-stop gradient across the now-thicker band, you'll need intermediate vertex rows (e.g. at 0%, 33%, 66%, 100% of `visual_surface_band_depth`) with these four colors assigned in order, built however renders cleanly in Godot's Polygon2D triangulation across sloped terrain — the acceptance criteria below is what actually matters, not the exact geometry method. Whatever approach you use, verify it holds up on slopes and hill crests, not just flat ground, since `generated_surface_points` follows the terrain contour.

This stays a tint on top of the existing `countryside_grass_top` texture — don't swap the texture asset itself, and don't touch `ground_color`, `active_subsoil_col`, `subsoil_texture`, or anything in the `SubsoilPolygon` block.

## Acceptance criteria

- Normal-land road band is visibly thicker (62px) and no longer looks thin next to Heaven/Hell/foreboding-runway sections.
- The band shows a real warm 4-tone gradient (sunlit tan → sandy brown → umber → shadow brown) from top to bottom, not a flat wash toward grey.
- Gradient holds up correctly on slopes, crests, and dips — not just flat stretches.
- Soil/subsoil layer (`SubsoilPolygon`, its texture, and its color) is pixel-for-pixel unchanged.
- No change to Heaven, Hell, the foreboding runway, the landslide ramp, or any other segment type's band depth or coloring.
- No frame-rate or generation-timing regression.

## Report back

Confirm the exact commit hash pushed to `main`, and confirm you checked the gradient on a slope/hill crest specifically, not just flat ground.
