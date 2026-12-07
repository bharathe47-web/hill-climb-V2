# Hill Climb V2 — Hell Melt Duration & Camera Update (for Agy)

Prepared for: Agy · Project: Hill Climb V2 · Scope: lengthen and dramatize the lava-melt beat only. The landslide collapse, forced slide, lava contact, and 2-second black screen are all confirmed working and merged — none of that changes. This is a focused tuning pass on one beat, not a redesign.

## 1. Confirmed Current State (verified directly against `origin/main`, commit `3a21227`)

Great news first: the scale-explosion bug, the duplicate `/HILLCLAIM/` folder, and the `tools/hell_redesign/` debug-script dump are all confirmed gone from the repo. `cycle_length_m = 1300.0` is live, `is_input_locked`, `LANDSLIDE_COLLAPSE`, and `LavaRiverHazard.gd` are all in place and wired up correctly. This update builds on a genuinely working foundation.

The melt itself currently runs through `VehicleController.gd`:

- `freeze_for_lava_melt(duration_sec: float = 0.92)` — freezes vehicle physics on lava contact, then calls `start_lava_melt_vfx(duration_sec)`.
- `start_lava_melt_vfx(duration_sec: float = 0.92)` — runs a parallel `Tween` over `duration_sec` that: ramps a `melt_progress` shader parameter from 0 to 1 on the vehicle's material (`vehicle_lava_melt.gdshader`), sinks the vehicle sprite down 34px, squashes its scale to roughly 86%×35% of original, and fades its alpha down to 0.08.

At the current default, this entire sequence happens in **under one second** — too fast to read clearly before the black screen takes over.

## 2. The Change

**Lengthen the melt to a full, clearly visible 3.0 seconds.**

- Update the call site(s) that invoke `freeze_for_lava_melt()` (from `LavaRiverHazard.gd`'s `vehicle_entered_lava` handler, wherever that's connected in `VehicleController.gd` or `BiomeEnvironmentHost.gd`) to pass `3.0` instead of relying on the `0.92` default. Update the function signature defaults themselves to `3.0` as well, so the new pacing is the actual default, not just an override at one call site.
- Re-tune the tween's easing/curve for the longer duration — at 3 seconds, a straight linear ramp on `melt_progress`, position, scale, and alpha will likely read as slow and flat rather than dramatic. Consider weighting the sink/squash/fade to accelerate through the back half (e.g. `Tween.EASE_IN`, already used for position/scale — keep that, but check the shader's `melt_progress` curve isn't linear-only) so the car holds recognizable shape for roughly the first 1–1.5 seconds before visibly dissolving/sinking faster through the remaining time. The goal: the player should clearly see "that's my car, and it's melting" before it's gone, not watch a slow fade the whole way.
- Confirm total sequence timing still flows correctly: landslide trigger → forced slide → lava contact → **3.0s melt** → 2.0s black screen → reveal in Hell. Total time from losing control to regaining it is now roughly 2–3 seconds longer than before — confirm this still feels acceptable in playtesting and doesn't make the forced-sequence portion drag.

## 3. Camera During the Melt (new, not previously specified)

While the 3-second melt plays, the camera should **push in close and hold on the vehicle** — tighter framing than the forced-slide's urgent/shaky framing, but steady rather than shaking, so the melt itself is the clear visual focus with nothing else competing for attention. This mirrors how Heaven's transition already uses deliberate camera framing (pull-back/tilt for the climb) to sell its signature beat — Hell's signature beat (the melt) should get the same intentional treatment rather than staying on default follow framing.

- Add or extend a camera trigger in `FollowCamera.gd` (alongside the existing `trigger_hell_collapse_shake()`) — e.g. `trigger_hell_melt_focus()` — called at the moment `freeze_for_lava_melt()` fires, that eases zoom in and stabilizes (shake, if any was still running from the collapse/slide, should settle out by the start of the melt).
- Ease back out to normal zoom/framing as part of the black-screen hold or immediately after, so the reveal in Hell starts from standard gameplay framing, not still zoomed in.

## 4. Acceptance Checklist

- [ ] Melt visibly takes \~3.0 seconds from lava contact to the point the black screen begins, confirmed by direct observation/recording, not just the code default.
- [ ] Melt reads as a clear visual event — recognizable car shape sinking/dissolving — not a flat slow fade for the full 3 seconds.
- [ ] Camera pushes in and holds steady on the vehicle during the melt, then returns to normal framing by the time Hell is revealed.
- [ ] No regression to the already-working landslide collapse, forced slide, lava contact trigger, or 2.0s black screen — this is an isolated change to the melt beat and camera only.
- [ ] Tested across at least a slow, mid, and fast vehicle class to confirm the longer melt doesn't expose any new timing/physics edge cases (e.g. vehicle still fully frozen for the entire 3 seconds, no input leaking through).
