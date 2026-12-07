# Hell Road Hump Visual Defect — Diagnose & Fix

*Build spec for agy — Hill Climb V2 (bharathe47-web/hill-climb-V2)*

This is a single, scoped fix for one specific visual defect in Hell, flagged by a screenshot at roughly 752m (deep inside Hell's normal 700–1000m stretch, not near any biome transition). It does not touch the Heaven guardian fix, the lava-melt fix, the Hell reverse-cap fix, the foreboding-runway fix, the Normal-road thickness/color fix, the Heaven rim fix, or the Hell rim molten-lava-texture fix — those are separate and already address the known stale-texture bugs near biome transitions.

## Problem

On a hump/dip section of the Hell road, a lighter, differently-colored/textured patch breaks the otherwise-consistent dark brick/lava road pattern — visible in the attached screenshot, circled in green. Everywhere else on the same stretch looks correct; it's localized to that one hump.

## Why this needs a diagnose-first approach

Unlike the other Hell/Heaven texture bugs already fixed in this project (the Heaven landing apron and the foreboding-runway window), this defect doesn't line up with any of the known trigger points we already found and fixed — 752m isn't near the Hell entry, the 600–700m foreboding window, or any ramp/transition boundary. So before changing anything, confirm which of these it actually is — they need different fixes, and guessing wrong risks "fixing" something that wasn't broken while leaving the real bug in place:

1. **Wrong texture/profile bleeding through** — the same class of bug already found and fixed elsewhere in this project: a segment ends up with a stale `active_terrain_profile` (e.g. `normal_terrain_profile` instead of `hell_terrain_profile`) because it was created through a code path that bypasses the profile refresh `_generate_next_procedural_segment()` normally does. Check `scripts/terrain/TerrainGenerator.gd` for any `_create_segment()` call in the normal endless-mode generation path (not just the branching-encounter or finish-line paths, which don't apply to standard endless play) that doesn't wrap its call in the same `prev_prof := active_terrain_profile ... active_terrain_profile = hell_terrain_profile ... active_terrain_profile = prev_prof` pattern already used correctly for the Hell apron.
2. **Geometry not following the slope at a sharp hump/dip** — in `scripts/terrain/TerrainSegment.gd`, the road crust (`ground_band_pts`) is built with a fixed *vertical* offset per point (`Vector2(pt.x, pt.y + visual_surface_band_depth)`), not an offset along the surface's actual normal direction. On a sharp crest or dip (like the hump in the screenshot), a pure vertical offset can make the crust read as thinner or oddly shaped at that specific point, rather than a clean, consistent band thickness. This would look like a shape/thickness anomaly right at the hump, not necessarily a different color.
3. **Subsoil showing through a gap** — if the ground crust doesn't fully cover the terrain at that same sharp hump/dip (related to #2), the lighter `stone_bridge_masonry.png` subsoil texture underneath could be visible through a gap, which would look exactly like a lighter patch breaking the dark brick pattern.

## What to do

1. Reproduce the defect in the editor or a debug build at roughly world-x 75,200 (752m, accounting for whichever cycle this falls in — `floor(752 / 100) * 100` relative to the current 1000m cycle). Confirm the segment's actual `segment_type`, `biome_type`, and `terrain_profile.profile_name` at runtime (a temporary `print()` in `TerrainSegment._ready()` or wherever these are set is fine for diagnosis — remove it before committing).
2. If `biome_type` or `terrain_profile` is wrong for that segment (cause #1): find the specific `_create_segment()` call responsible, and wrap it with the same `prev_prof := active_terrain_profile` / set `hell_terrain_profile` / restore pattern already used correctly in the Hell apron code (`_update_recurring_900m_generation()`), rather than inventing a new pattern.
3. If `biome_type` and `terrain_profile` are both correct for Hell, but the hump/dip shape itself still shows a visible crust-thickness or gap anomaly (causes #2/#3): fix the `ground_band_pts` construction in `TerrainSegment.gd` to offset each point along the local surface normal (perpendicular to the segment's slope at that point) instead of a flat vertical `+visual_surface_band_depth`, so the crust keeps a consistent visual thickness through sharp humps and dips. Verify this doesn't change band thickness or appearance on ordinary flat/gentle terrain — it should only visibly affect sharp curvature.
4. Whichever cause it turns out to be, verify the fix specifically on a hump/dip shape in Hell (reproduce the exact terrain if needed), not just on flat road.

## Acceptance criteria

- The circled patch no longer appears — the hump/dip renders with consistent dark brick/lava coloring and crust thickness, matching the rest of the Hell road.
- State clearly in your report which of the three causes it actually was, with the evidence (the printed `segment_type`/`biome_type`/`terrain_profile` values, or a description of the geometry issue) — don't just report "fixed," since this doc was written without being able to confirm the cause directly.
- No change to the Heaven guardian fix, the lava-melt fix, the Hell reverse-cap fix, the foreboding-runway fix, the Normal-road thickness/color fix, the Heaven rim fix, or the Hell molten-lava rim texture fix.
- No change to ordinary flat/gentle Hell terrain's crust thickness or appearance, if the fix ends up being the normal-offset change in #3 above.
- No frame-rate regression.

## Report back

Confirm the exact commit hash pushed to `main`, which of the three causes above it turned out to be (with evidence), and confirm you visually checked the fix on the actual hump/dip shape from the screenshot, not just a generic flat stretch.
