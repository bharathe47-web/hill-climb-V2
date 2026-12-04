# Realistic Lava Melt Fix — Submerge, Char & Surface Reaction

*Build spec for agy — Hill Climb V2 (bharathe47-web/hill-climb-V2)*

This is a single, scoped fix for the Hell lava-melt sequence only. Do not touch the Heaven guardian fix (separate doc), the Hell reverse-cap fix (coming separately), or the Normal\[100m\] runway seam. Take this one seriously — it's been asked for twice now and shipped low-poly both times. Verify everything before reporting done.

## Problem

The car melting into the lava still reads as a sprite being squashed and faded, not a vehicle sinking into liquid. This has already been requested once before (realistic melt + extra fall camera shake) and the result wasn't realistic. It needs to be right this time.

## Root cause (verified in current `main`)

The whole melt is currently one parallel tween in `scripts/vehicle/VehicleController.gd` (`start_lava_melt_vfx`), per vehicle part:

```
_melt_tween.tween_property(vt, "position:y", vt.position.y + 34.0, duration_sec)...
_melt_tween.tween_property(vt, "scale", Vector2(vt.scale.x * 0.86, vt.scale.y * 0.35), duration_sec)...
_melt_tween.tween_property(vt, "modulate:a", 0.08, duration_sec)...
```

plus `scripts/shaders/vehicle_lava_melt.gdshader`, which does a wave-distortion UV warp and a bottom-up alpha dissolve toward a magma tint, driven by a single `melt_progress` (0–1) uniform set from the same tween's elapsed time.

The duration driving all of this is `HELL_MELT_DURATION = 0.92` in `scripts/environment/BiomeEnvironmentHost.gd` (`HELL_BLACK_HOLD_DURATION = 2.0` stays as-is — do not change that one). At under a second there's no time for any melt detail to register, and the shrink+fade motion itself doesn't read as "sinking."

## Fix overview

Five parts, all required:

1. Stretch `HELL_MELT_DURATION` from `0.92` to `3.0`.
2. Replace the uniform shrink/fade with a **submerge mask** tied to the lava's actual surface Y, so the car visibly sinks below the lava line — roof last, chassis/tires first.
3. Add a brief **char/glow pre-stage** (\~0.3–0.4s) before the dissolve starts, so the metal visibly heats before it melts.
4. Add a **lava surface reaction** (ripple/displacement ring) at the point the vehicle is sinking, so the lava visibly responds to the car.
5. Increase ember/smoke density specifically around the sinking silhouette, not just the existing ambient particles.

## Implementation

### 1. Duration

In `scripts/environment/BiomeEnvironmentHost.gd`:

```
const HELL_MELT_DURATION: float = 3.0
```

Leave `HELL_BLACK_HOLD_DURATION` untouched. Confirm nothing else in the file assumes sub-1-second melt timing (e.g. any hardcoded SFX/VFX cue tied to the old length) — if you find one, extend it to match, don't leave it firing early.

### 2. Submerge mask (replaces the scale/position-y tween)

Goal: instead of shrinking the whole sprite in place, the car should progressively disappear from the bottom up as it sinks past the lava's surface line, at a rate tied to how far below the surface it currently is — not just a flat time-based progress bar.

Suggested approach (adjust as needed, acceptance criteria below is what actually matters):

- Extend `vehicle_lava_melt.gdshader` with a new uniform, e.g. `submerge_fraction : hint_range(0.0, 1.0)`, representing how much of *this specific part* (chassis, wheel, etc.) is currently below the lava line.
- In `start_lava_melt_vfx` / the per-frame melt update in `VehicleController.gd`, compute each part's world-space top/bottom extent once (snapshot, same place `_snapshot_melt_base_transform` already runs), then every frame during the melt compute `submerge_fraction` per part from `(lava_surface_world_y - part_bottom_world_y) / part_height`, clamped 0–1. This needs the lava's surface world Y — pass it in from `LavaRiverHazard` (it already knows its own `global_position` and configured depth from `configure()`) via `freeze_for_lava_melt()` or a new setter, rather than hardcoding it.
- In the shader fragment, use `submerge_fraction` to drive the dissolve boundary (replace the current `bottom_factor` calc, which is purely `melt_progress`-based) — fragments below the submerge line fade out through the existing magma-tint mix, fragments above stay intact until their own part's fraction rises.
- Keep the existing UV wave-warp, it's fine — just drive its strength off `submerge_fraction` instead of `melt_progress` so distortion intensifies specifically as each part goes under, not uniformly over the full duration.
- Replace the `scale` tween entirely (no artificial squashing). The `position:y` sink tween can stay only as the small physical settle as the car loses buoyancy — keep it subtle (a few px), since the submerge mask is now doing the actual "disappearing" work.

### 3. Char/glow pre-stage

Before submerge-masking starts (first \~0.3–0.4s of `HELL_MELT_DURATION`), run a separate short tween/shader stage that reddens and brightens the vehicle texture (heat glow) with no masking or distortion yet — sells "the metal is heating up" before "the metal is dissolving." This can be a second uniform (`char_progress`) or a simple `modulate` tween toward a warm tint before the submerge logic takes over; either is fine as long as it's visually a distinct first beat.

### 4. Lava surface reaction

In `scripts/environment/hazards/LavaRiverHazard.gd`, there's already `play_splash_burst(world_impact_pos)` for the initial impact. Add a second effect for the sinking duration itself — e.g. a looping/tweened ripple ring sprite (radial scale-out + fade, or a small shader displacement on the lava surface shader `molten_lava_flow.gdshader` localized around the vehicle's x position) that runs for the duration of the melt, following the vehicle's x position, so the lava surface visibly reacts around the car the whole time it's sinking — not just once on impact.

### 5. Sinking ember/smoke density

The hazard already has `_ember_particles` (ambient, ongoing) and `_splash_particles` (one-shot, impact). Add a third particle emitter (or reuse `_splash_particles` config pattern) specifically following the vehicle's position during the melt, with higher density/velocity than the ambient embers, so there's a visible plume concentrated at the sinking point. Stop/clean it up when the melt ends (same place `clear_lava_melt_vfx` already resets other melt state).

### Also fold in (previously requested, never shipped)

The earlier "realistic melt" ask also included a distinct camera shake while the car is falling/sinking into the lava, on top of the existing landslide-collapse shake (`follow_camera.trigger_hell_collapse_shake()`, which only fires at the collapse lip, not during the melt). Checked `_enter_lava_melt_phase()` in `BiomeEnvironmentHost.gd` — it currently calls no camera shake at all. Add a second, distinct shake call there (lighter/different character than the collapse shake — a low, heat-shimmer-adjacent trauma rather than the hard landslide jolt) so the melt has its own camera presence. If `FollowCamera.gd` doesn't already expose a suitable method, add a small one rather than overloading `trigger_hell_collapse_shake()`.

## Acceptance criteria

- Full melt sequence is now \~3s before the 2s black hold (5s total from lava contact to black), not under 1s.
- Car visibly sinks below the lava's surface line progressively — roof clearly visible after wheels/chassis are already gone — not a uniform shrink of the whole sprite.
- A visible heat/char beat happens before the dissolve, not simultaneously with it.
- Lava surface visibly reacts (ripple/displacement) around the car for the duration of the sink, not just a single splash at first contact.
- A denser, localized ember/smoke plume is visible at the sinking point, distinguishable from the ambient background embers.
- A distinct camera shake plays during the melt itself, separate from and in addition to the existing landslide-collapse shake.
- No change to: `HELL_BLACK_HOLD_DURATION`, the Heaven guardian fix, the Hell reverse-cap, the Normal\[100m\] seam, or the landslide-collapse shake's own trigger/timing.
- No frame-rate regression from the extra shader uniforms or particles — keep per-frame work cheap (no per-frame allocations, particle counts reasonable).

## Report back

Confirm the exact commit hash pushed to `main`, and describe in your own words (not just "done") what the melt looks like now stage by stage — char beat, submerge order, surface reaction, camera shake — so it's clear each piece was actually implemented and tested, not just the duration number changed.
