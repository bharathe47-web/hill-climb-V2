# Suspension Tuning + Front/Rear Drivetrain Split

*Build spec for agy — Hill Climb V2 (bharathe47-web/hill-climb-V2)*

This is a single, scoped fix for the vehicle's suspension feel and its forward/reverse drivetrain split. It does not touch the Heaven guardian fix, the lava-melt fix, the Hell reverse-cap fix, or the Heaven road-texture fix — those are separate docs.

## Important: verify before building anything new

Before writing any new suspension code, read `scripts/vehicle/VehicleController.gd` around the `# =========================================================================
# VISUAL SUSPENSION (render-only — car physics is NOT changed)` block. **A render-only visual suspension system already exists in `main`**, and it was built specifically to fix the exact wheel-detachment bug you're worried about repeating. Its own code comment documents the original bug directly:

> "The physics wheels hang on soft PinJoint2Ds, so they drift relative to the chassis (measured: up to ~18 px sideways and ~29 px up into the body on landings). The baked body art cannot follow that, so wheels looked detached / pushed into the body."

The existing fix re-positions only the *drawn sprites* each frame (sideways drift clamped to `visual_wheel_slide`, vertical travel clamped to `visual_travel_up` / `visual_travel_down`, with any excess absorbed by lifting/tilting the drawn body via `visual_body_max_offset`) while leaving the physics wheels, joints, collision shapes and chassis completely untouched. There's also a physics-side suspension already wired into the upgrade system: `rear_joint` / `front_joint` are `PinJoint2D`s with a `softness` value (`base_suspension_softness`, tightened per `suspension_level` tier, clamped `0.02–0.09` in `_recalculate_upgrades()`).

**Do not rebuild suspension from scratch.** If what's live today doesn't feel like enough suspension, this is a tuning pass on the existing system, not a new implementation — reusing untested new joint types or disabling the existing visual-correction layer is exactly how the old detachment bug would come back.

## What to actually change

### 1. Suspension feel (tuning only)

- Increase the exported travel values in the Visual Suspension block — `visual_travel_up` (currently `7.0`), `visual_travel_down` (currently `6.0`), and `visual_wheel_slide` (currently `2.0`) — enough to read as noticeable suspension bounce over bumps and landings, without exceeding `visual_body_max_offset` (currently `20.0`) by enough that the body itself starts visibly detaching from the wheels at the extremes. Test on the bumpiest Normal-land terrain and on a hard Heaven-launch landing specifically, since that's the scenario the original bug comment measured.
- If more physical (not just visual) give is wanted, widen the upgrade-tier softness range in `_recalculate_upgrades()` (`eff_softness` clamp, currently `0.02–0.09`) rather than touching the joints directly elsewhere — keep it inside this one already-tested code path.
- Whatever values you land on, re-test the full sequence at least once: normal driving, a Heaven-launch landing, and a Hell landslide impact — the three hardest hits in the game — to confirm the wheels never visually separate from the body at any of them.

### 2. Front/rear drivetrain split

Currently (in `_physics_process`'s drive block) both wheels are driven in both directions, with the rear wheel always primary and the front wheel always a 0.75× assist — forward: `rear_wheel` gets full `motor_torque`, `front_wheel` gets `0.75×`; reverse: same split with `reverse_torque`.

Change this so each wheel is responsible for one direction only:

- **Forward drive**: `front_wheel` becomes the primary driven wheel (full `motor_torque`), `rear_wheel` becomes the 0.75× assist (or no assist at all if you want a true front-wheel-only forward drive — confirm which before building, since it changes handling feel noticeably; default to keeping a small rear assist at 0.75× unless told otherwise, since that mirrors the existing asymmetry just swapped).
- **Reverse drive**: `rear_wheel` becomes the primary driven wheel (full `reverse_torque`), `front_wheel` becomes the 0.75× assist (same note as above on whether to drop the assist entirely).
- **Braking** (decelerating while still moving forward, the `angular_velocity > 0.0` branch using `brake_torque`) is a separate mechanic from reverse propulsion and should stay as it is now — applied to both wheels — since the user didn't ask to change braking, and changing it risks handling regressions this fix doesn't need.

This only touches the `accel_input > 0.05` and `accel_input < -0.05` branches already in `_physics_process` — don't touch the air-rotation/tilt code right below them, the fuel/sputter logic, or `can_reverse` / `is_reverse_blocked` (the Hell reverse-cap fix depends on that flag working exactly as it does today).

## Acceptance criteria

- Suspension is visibly more pronounced over bumps and on hard landings than it is today, with the wheels never visually detaching from or sinking into the body at any point — test specifically on a Heaven-launch landing and a Hell landslide impact.
- Driving forward is now primarily front-wheel-powered, reversing is now primarily rear-wheel-powered, matching the direction split above.
- Braking (slowing down while still moving forward) is unchanged — both wheels still contribute as they do today.
- No change to: the Heaven guardian fix, the lava-melt fix, the Hell reverse-cap fix (`is_reverse_blocked` / `edge_guard_reverse_scale` must keep working exactly as specced), the Heaven road-texture fix, or the upgrade system's stat math beyond the softness range noted above.
- No frame-rate regression.

## Report back

Confirm the exact commit hash pushed to `main`, state the final suspension travel values you landed on, and confirm you tested all three hard-impact scenarios above without any visible wheel/body separation.
