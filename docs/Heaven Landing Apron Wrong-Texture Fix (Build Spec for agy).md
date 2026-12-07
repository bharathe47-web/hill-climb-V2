# Heaven Landing Apron Wrong-Texture Fix

*Build spec for agy — Hill Climb V2 (bharathe47-web/hill-climb-V2)*

This is a single, scoped fix for the road-texture mismatch right after the Heaven sky-launch lands. It does not touch the guardian-barrier fix, the lava-melt fix, the Hell reverse-cap fix, or the Normal\[100m\] seam — those are separate docs.

## Problem

For a stretch of road right after landing in Heaven, the terrain still renders with the Normal-land (dirt/brown) road texture against the Heaven sky/castle background, instead of Heaven's white viaduct road. It eventually corrects itself further in, but that first stretch is visibly wrong (confirmed in-game screenshot at 321m, which is inside the Heaven section).

## Root cause (verified in current `main`) — and it's a precise, provable asymmetry

In `scripts/terrain/TerrainGenerator.gd`, `_update_recurring_900m_generation()` spawns a flat "landing apron" segment immediately after both the Heaven gap and the Hell gap, using `_pending_heaven_apron_cycles` / `_pending_hell_apron_cycles`. **The Hell version does this correctly; the Heaven version is missing one step.**

Hell apron (correct):

```
if _pending_hell_apron_cycles.has(cycle_idx):
    _pending_hell_apron_cycles.erase(cycle_idx)
    var apron_len := minf(950.0, dist_to_return)
    var prev_prof := active_terrain_profile
    active_terrain_profile = hell_terrain_profile
    var apron_seg := _create_segment(TerrainSegment.SegmentType.FLAT, apron_len, 0.0, 0.0, 0.0, 0.0, 0.0)
    _attach_segment(apron_seg, enable_pickups)
    active_terrain_profile = prev_prof
    return
```

Heaven apron (missing the profile swap):

```
if _pending_heaven_apron_cycles.has(cycle_idx):
    _pending_heaven_apron_cycles.erase(cycle_idx)
    var apron_len := minf(1350.0, dist_to_normal)
    var apron_seg := _create_segment(TerrainSegment.SegmentType.FLAT, apron_len, 0.0, -35.0, 0.0, 0.0, 0.0)
    _attach_segment(apron_seg, enable_pickups)
    return
```

The Heaven apron never sets `active_terrain_profile = heaven_terrain_profile` before calling `_create_segment`. Inside `_create_segment`, the segment's `terrain_profile` (which drives the road's visual texture/color, separate from `biome_type`) is assigned from whatever `active_terrain_profile` currently holds — and at this exact moment that variable is still left over as `normal_terrain_profile` from before the launch (it's only normally refreshed inside `_generate_next_procedural_segment()`, which this apron path bypasses entirely by calling `_create_segment` directly). So the apron — the first visible chunk of road after landing — gets built with the Normal-land texture, and only looks right again once the next procedural segment generates normally and refreshes `active_terrain_profile` itself.

This also explains why `biome_type` (and therefore the floating-platform physics) is unaffected — that's computed independently from world-x, not from `active_terrain_profile`. It's specifically the road's visual texture that's wrong.

## Fix

Make the Heaven apron match the Hell apron's existing, already-correct pattern exactly:

```
if _pending_heaven_apron_cycles.has(cycle_idx):
    _pending_heaven_apron_cycles.erase(cycle_idx)
    var apron_len := minf(1350.0, dist_to_normal)
    var prev_prof := active_terrain_profile
    active_terrain_profile = heaven_terrain_profile
    var apron_seg := _create_segment(TerrainSegment.SegmentType.FLAT, apron_len, 0.0, -35.0, 0.0, 0.0, 0.0)
    _attach_segment(apron_seg, enable_pickups)
    active_terrain_profile = prev_prof
    return
```

That's the whole fix — three added lines, mirroring code that already exists and already works two sections below in the same function. Do not refactor `_create_segment`'s broader profile-selection logic while you're in there (it has its own quirks, including a redundant/no-op comparison that always resolves to using `active_terrain_profile`) — that's out of scope here and touching it risks regressing segments this fix doesn't need to change. The minimal, targeted change above is sufficient and lowest-risk.

## Acceptance criteria

- Land in Heaven after the sky-launch: the apron segment immediately uses the correct white/Heaven road texture from the first frame it's visible, with no dirt/Normal-land texture showing at any point in the Heaven section.
- Verify across at least two different Heaven cycles (`cycle_idx` 0 and 1), not just the first.
- No change to `biome_type`, floating-platform behavior, apron length/height/shape, or the Hell apron's existing (already-correct) behavior.
- No change to the guardian-barrier fix, lava-melt fix, Hell reverse-cap fix, or the Normal\[100m\] seam.
- No frame-rate or generation-timing regression — this is a three-line addition, nothing structural.

## Report back

Confirm the exact commit hash pushed to `main`, and confirm you tested it by actually watching the Heaven landing (not just reading the diff) across at least two Heaven cycles.
