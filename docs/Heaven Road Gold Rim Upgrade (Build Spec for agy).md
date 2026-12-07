# Heaven Road Gold Rim Upgrade

*Build spec for agy — Hill Climb V2 (bharathe47-web/hill-climb-V2)*

This is a single, scoped visual fix for the Heaven road's edge trim only. It does not touch Normal-land or Hell's road rims, the road-thickness/color doc, the lava-melt fix, the guardian-barrier fix, the Hell reverse-cap fix, or the foreboding-runway fix — those are separate.

## Reference

The target look (reference screenshot) shows the Heaven road with a bold, rounded, glossy gold rim along its top edge — clearly a two-tone trim (a solid gold base plus a brighter highlight catching the light along the very top), not a thin flat line. The current in-game Heaven road has only a thin, single-tone line along that edge, which is why it looks flat next to the reference.

## Root cause (verified in current `main`) — the highlight line already exists in code, it's just never drawn

In `scripts/terrain/TerrainSegment.gd`, the per-biome rim color and width are already computed for exactly this purpose and are currently unused:

```
var active_grass_hl: Color = Color(0.70, 0.92, 0.45, 0.65) # Subtle sunlit grass crest
...
var active_grass_hl_width: float = 1.6
...
# Heaven:
active_grass_hl = Color(1.0, 0.96, 0.70, 0.95)
active_grass_hl_width = 1.2
```

There's also a second `Line2D` node specifically for this, `grass_highlight_line`, already created and ready to use — but it's unconditionally hidden every time the segment is built, for every biome:

```
if grass_line:
    grass_line.visible = true
    grass_line.points = generated_surface_points
    grass_line.width = 2.0
    grass_line.default_color = active_grass_col
    ...
if grass_highlight_line:
    grass_highlight_line.visible = false
```

So today the road edge is drawn as one flat 2px line (`grass_line`, using only `active_grass_col`) and the brighter `active_grass_hl` tone / `active_grass_hl_width` are computed every time and then thrown away. That's the whole gap — the two-tone rim this image needs was already designed into the data, it was just never wired up to actually render.

## Fix

Scoped to Heaven only (`is_heaven`):

1. Increase the base rim's width specifically for Heaven. `grass_line.width` is currently a flat `2.0` for every biome — for Heaven, use a noticeably thicker width (start around `10.0–12.0`, then eyeball it against the reference image) so the gold base reads as a bold rounded tube rather than a thin line. Leave the `2.0` width as-is for every other biome (Normal, Hell, foreboding runway, landslide) — this fix is Heaven-only.
2. Actually enable `grass_highlight_line` for Heaven: set `visible = true`, `points = generated_surface_points` (same path as the base line), `default_color = active_grass_hl` (the champagne/cream tone already computed above), `width = active_grass_hl_width` scaled up proportionally to the new base width (e.g. if you widen the base rim by \~5–6×, scale the highlight width by roughly the same factor so it still reads as a thin bright stripe relative to the base, not an equally-thick second line), and the same round joint/cap settings and `antialiased = true` as `grass_line`.
3. Offset the highlight line slightly — shift its points a few pixels upward (toward negative Y, i.e. visually "up") relative to the base line's points, so it sits along the top portion of the thick gold base rather than dead-center on top of it. This is what sells the rounded, glossy "shine catching the light" look rather than two stacked flat lines. Tune the offset by eye against the reference — it should look like a highlight riding the top curve of a rounded tube, not a separate parallel line floating above it.
4. For every other biome, leave both `grass_line` (unchanged width/color) and `grass_highlight_line` (still hidden, `visible = false`) exactly as they are today — do not widen or enable the highlight line anywhere except the Heaven branch.
5. Double-check the `z_index` ordering so the highlight line renders above the base line and both still render above `ground_polygon` but never across the vehicle body or wheels (matching the existing comment on `grass_line`'s `z_index = 0`).

Do not touch `active_ground_tex` (the `heaven_marble_deck_inlaid` texture), `visual_surface_band_depth` for Heaven (already 68px, untouched by this fix), or anything in the `SubsoilPolygon` / bridge-facade block.

## Acceptance criteria

- Heaven road's top edge now shows a bold, rounded, two-tone gold rim (thicker gold base + brighter highlight stripe along the top), closely matching the reference screenshot's look.
- The rim holds up correctly across slopes, crests, dips, and the viaduct arch sections — not just flat stretches.
- No change to Normal-land, Hell, the foreboding runway, or the landslide ramp's rim width/color — verify by comparing a Normal-land and a Hell screenshot before/after to confirm neither changed.
- No change to the Heaven road's texture, band depth, bridge facade, or subsoil.
- No frame-rate regression.

## Report back

Confirm the exact commit hash pushed to `main`, the final base-rim and highlight widths you landed on, and confirm you checked the look on a slope/crest and on a viaduct arch section, not just flat road.
