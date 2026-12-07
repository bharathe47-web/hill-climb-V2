# Heaven Reverse-Fall Fix — Guardian Barrier

*Build spec for agy — Hill Climb V2 (bharathe47-web/hill-climb-V2)*

This is a single, scoped fix. Do not touch anything outside the Scope section below — other known issues (Hell landslide reverse-cap, lava melt realism, Normal\[100m\] runway seam) are separate fix passes and will be sent separately.

## Problem

On the Heaven road, driving in reverse past the landing point causes the car to fall infinitely. There is no ground to catch it.

## Root cause (verified in current `main`)

In `scripts/terrain/TerrainGenerator.gd`, the Normal→Heaven sky-launch deliberately skips terrain generation across the launch gap:

```
const HEAVEN_LAUNCH_GAP: float = 350.0
const HEAVEN_LANDING_DROP: float = 960.0
...
next_attach_point = Vector2(lip_point.x + HEAVEN_LAUNCH_GAP, lip_point.y + HEAVEN_LANDING_DROP)
```

This is correct and intentional for the forward flight (car launches off the ramp, flies through the cloud layers, lands on the lowered Heaven viaduct). But nothing exists to stop the player reversing back off the landing viaduct into that same gap — there is genuinely no collision geometry there, so the car falls forever.

## Fix overview

Two parts, both required:

1. **A real, solid guardian barrier** at the back edge of the Heaven landing viaduct (where `next_attach_point` lands after the gap) — an angel/guardian asset with actual `StaticBody2D` collision, not just a decorative sprite. The car physically cannot pass it.
2. **A smooth reverse taper** as the car approaches the barrier, so it coasts to a stop instead of slamming into a wall. This must be a *new, additive* mechanism — do not repurpose or override the existing `is_reverse_blocked` / `reverse_torque_scale` fields, since those already drive the 10m-from-spawn protection (`Game.gd`) and the Survival Mode reverse-torque reduction. Breaking either of those is a regression.

## Implementation

### 1. New guardian scene

Create `scenes/environment/HeavenGuardian.tscn` (name at agy's discretion, keep consistent with existing environment scene naming):

- `StaticBody2D` with a `CollisionShape2D` (simple rectangle, full gap width + margin, tall enough to block the car and camera-visible flight arc) — this is the actual blocker.
- An angel/guardian sprite: benevolent, Heaven-themed, matches the existing white-and-gold architecture already in the Heaven environment art (columns, domes, cloud layers). If final art isn't ready, ship with a placeholder (e.g. a glowing light-gate / pillar silhouette) rather than delaying or skipping the collision fix — flag the placeholder clearly in your report so art can be swapped in later without another code pass.
- A child `Area2D` "taper zone" extending \~500px in front of the barrier (on the side the player approaches from when reversing), used only for the reverse-taper logic below.

### 2. Spawn helper in TerrainGenerator.gd

Add a single reusable helper, e.g.:

```
func spawn_edge_guardian(position: Vector2, cycle_idx: int, guardian_type: String) -> void
```

- Instances the guardian scene at `position`.
- Also spawns a short flat safety apron of real ground immediately behind the barrier (reuse the existing `_create_segment(TerrainSegment.SegmentType.FLAT, ...)` pattern already used elsewhere in this file) so there is no visible void behind it if the camera pans past.
- Track spawned guardians in a dedicated array (mirror the existing `active_portals` pattern) so they can be culled on the same generous distance threshold used for portals (`portal_despawn_behind_distance`), not the tighter terrain despawn distance — avoids despawning a guardian the player is still near.
- Guard against duplicate spawns per cycle using a dictionary keyed by `cycle_idx`, same pattern as `_spawned_heaven_ramp_cycles` / `_spawned_heaven_portal_cycles`.

Call this helper from `_spawn_heaven_ramp_and_portal()`, right after:

```
next_attach_point = Vector2(lip_point.x + HEAVEN_LAUNCH_GAP, lip_point.y + HEAVEN_LANDING_DROP)
```

using that same resulting position (this is the landing point / back edge of the viaduct where the guardian needs to stand).

This must work correctly for every Heaven cycle (the world cycle repeats every 100,000m — `heaven_cycle_idx` increments each time), not just cycle 0.

### 3. Smooth reverse taper (new, additive — do not touch existing reverse fields)

In `scripts/vehicle/VehicleController.gd`, add a new field:

```
var edge_guard_reverse_scale: float = 1.0
```

Multiply this into the existing reverse-torque calculation alongside (not instead of) `reverse_torque_scale`, so both the spawn-protection system and Survival Mode's reverse scaling keep working exactly as before:

```
var can_reverse: bool = allow_reverse and not is_reverse_blocked
... apply_torque(reverse_torque * reverse_torque_scale * edge_guard_reverse_scale * accel_input * ...)
```

On the guardian's `Area2D` taper zone script (`scripts/environment/HeavenGuardian.gd` or similar):

- Every physics frame the vehicle is inside the zone, compute the vehicle's distance to the barrier and lerp `edge_guard_reverse_scale` from `1.0` (zone edge) down to `0.0` (at the barrier), only while the car is moving backward (don't throttle forward acceleration).
- Reset `edge_guard_reverse_scale` back to `1.0` as soon as the vehicle exits the zone or starts moving forward again.
- Forward driving must be completely unaffected — this only ever throttles reverse input near the barrier.

## Acceptance criteria

- Driving forward through the Heaven ramp → launch → landing sequence is unchanged (no new collisions, no visual pop, no change to the existing portal trigger).
- From a standstill on the Heaven landing viaduct, holding reverse: the car decelerates smoothly over the taper zone and comes to rest against the guardian — it never falls, and the stop does not feel like hitting an instant invisible wall.
- No visible void/gap behind the guardian from any camera angle reachable during normal play.
- Works identically on Heaven cycle 0, 1, 2, etc. — not just the first occurrence.
- No change in behavior to: `is_reverse_blocked`, the 10m-from-spawn reverse protection in `Game.gd`, Survival Mode's `reverse_torque_scale`, the Hell landslide/lava sequence, the lava melt VFX, or the Normal\[100m\] runway seam area.
- No frame-rate regression — collision shape stays simple (rectangle), taper logic is a cheap per-frame lerp, not per-frame allocation.

## Report back

When done, confirm: the exact commit hash pushed to `main`, that you manually tested reverse-into-the-barrier at least twice across two different Heaven cycles, and whether you used final art or the placeholder guardian visual.
