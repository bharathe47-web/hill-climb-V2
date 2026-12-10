# Hell Exit Lava Chase — Make the Wave Visible On-Screen

*Build spec for agy — Hill Climb V2 (bharathe47-web/hill-climb-V2)*

This is a single, scoped camera-framing fix for the Hell-exit rising lava chase. It does not touch the wave's trigger/advance/catch/stop logic, the guardian-barrier fixes, the Heaven exit sequence, or either of the other two Hell-exit visual docs already in flight — those are untouched by this.

## Problem

During the lava chase, the player can't see the wave chasing them. The only way they discover it's there is by reversing into it and dying — which defeats the point of a "rush to the portal" mechanic. The tension needs to be visible, not invisible until it kills you.

## Root cause (verified in current `main`)

In `scripts/core/FollowCamera.gd`, the chase state already exists and already does something — just not the right thing. `_lava_chase_active` is correctly set `true`/`false` at exactly the right moments (`trigger_lava_chase_rumble()` / `end_lava_chase_rumble()`, already wired from `HellExitLavaWave`/`BiomeEnvironmentHost`/`Game.gd` at wave-start, escape, death, and reset — all of that wiring is correct and shouldn't be touched). But inside `_physics_process`, that state only feeds the screen-shake trauma floor:

```
if _lava_chase_active:
	_lava_chase_time += delta
	chase_floor = 0.22 + 0.08 * sin(_lava_chase_time * 7.5)
```

It never touches `follow_offset.x`, which stays locked at its normal forward-biased value (`_base_follow_offset_x = 180.0`, meaning the camera shows 180px more world ahead of the car than behind it). So the chasing wave, which is behind the car, stays off-screen by design the entire time — the rumble tells the player something is happening, but nothing shows them what.

There's already a proven pattern for exactly this kind of camera-framing shift elsewhere in the same file, for a different moment: the Hell-melt sequence blends `follow_offset.x` toward `hell_melt_horizontal_offset` via `_hell_melt_blend`:

```
_hell_melt_blend = lerpf(_hell_melt_blend, 1.0 if _hell_melt_active else 0.0, clampf(delta * 3.8, 0.0, 1.0))
follow_offset.x = lerpf(_base_follow_offset_x, hell_melt_horizontal_offset, _hell_melt_blend)
```

## Fix

Add the same pattern for the lava chase instead of inventing a new one:

1. Add a new exported tunable near the existing `@export_group("Hell Melt Focus")` group, e.g.:

```
@export_group("Lava Chase Framing")
@export var lava_chase_horizontal_offset: float = -40.0
```

A negative-ish value (or at least noticeably smaller than the base `180.0`) pulls the camera back so more of the screen shows what's behind the car. Start here and tune by eye — it needs to clearly reveal the wave without making forward visibility (oncoming terrain) feel cramped. 2. Add `var _lava_chase_offset_blend: float = 0.0` alongside the existing `_lava_chase_active` / `_lava_chase_time` state. 3. In `_physics_process`, blend it in the same way the melt blend works, and apply it to `follow_offset.x` right after the existing melt-offset line so it takes over when active:

```
_lava_chase_offset_blend = lerpf(_lava_chase_offset_blend, 1.0 if _lava_chase_active else 0.0, clampf(delta * 3.8, 0.0, 1.0))
follow_offset.x = lerpf(_base_follow_offset_x, hell_melt_horizontal_offset, _hell_melt_blend)
follow_offset.x = lerpf(follow_offset.x, lava_chase_horizontal_offset, _lava_chase_offset_blend)
```

4. Reset `_lava_chase_offset_blend` to `0.0` everywhere `_lava_chase_active`/`_lava_chase_time` are already reset (`end_lava_chase_rumble()`, `reset_camera()`, and the two other reset sites already in the file) — same places, same pattern, don't add a new reset path.
5. Leave the existing shake/trauma behavior (`chase_floor`) completely untouched — this fix is additive, only the offset is new.

Don't change `_base_follow_offset_x`, the Hell-melt offset/blend, or anything about how `hell_melt_horizontal_offset` behaves — the two blends should coexist exactly the way the code above layers them (melt first, chase second), since they happen at different moments and shouldn't conflict, but verify that assumption in testing (confirm the melt sequence and the exit chase never overlap in a way that would fight over `follow_offset.x`).

## Acceptance criteria

- During the lava chase, the wave is actually visible on screen as it closes in — the player can see it coming, not just feel a rumble.
- Forward visibility (what's ahead on the road) doesn't feel cramped or unsafe as a result of the pulled-back framing — tune `lava_chase_horizontal_offset` until both work.
- The offset blends in and out smoothly at the same moments the rumble already does (chase start, escape, death, reset) — no snapping.
- The Hell-melt camera focus, the Heaven ascent framing, trauma/shake, and every other existing camera behavior are unaffected.
- No frame-rate regression.

## Report back

Confirm the exact commit hash, the final `lava_chase_horizontal_offset` value you landed on, and confirm you tested that forward visibility still feels fine during the pulled-back framing, not just that the wave is now visible.
