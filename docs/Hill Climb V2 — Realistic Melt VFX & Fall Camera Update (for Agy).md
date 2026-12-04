# Hill Climb V2 — Realistic Melt VFX & Fall Camera Update (for Agy)

Prepared for: Agy · Project: Hill Climb V2 · Scope: two focused upgrades — make the lava melt visually read as real melting (not a simple shrink/fade), and give the car's fall into the lava its own distinct camera shake. The landslide collapse, forced slide, lava contact trigger, 3.0s melt timing, and 2.0s black screen all stay exactly as already specced — this changes *how* the melt looks and *how* the fall feels, not the sequence or timing.

## 1. Why the Current Melt Reads as Flat

Checked directly against the current implementation:

- **`vehicle_lava_melt.gdshader`**: applies a horizontal sine-wave UV ripple, blends the texture color toward a flat magma-orange tint as `melt_progress` rises, and fades alpha from the bottom up. This is a reasonable heat-shimmer effect, but it never changes shape — it's a color/alpha wash over a static silhouette, which is why it reads as "fading out" rather than "melting."
- **`start_lava_melt_vfx()` in `VehicleController.gd`**: tweens the vehicle sprite's position down 34px, scales it uniformly to \~86%×35% of original (x and y shrink together), and fades alpha to 0.08. A uniform shrink keeps the car's proportions intact the whole time — real melting droops and spreads unevenly, it doesn't shrink like a zoom-out.

Neither of these actually deforms the car's shape, so no matter how long the duration is (3.0s now), it will always read as "shrinking and fading," not "melting."

## 2. Shader Changes — `vehicle_lava_melt.gdshader`

- **Add downward sag, not just ripple.** Bias the UV vertical offset so it increases with `melt_progress` *and* is stronger at the bottom of the sprite than the top (e.g. weight the existing `wave_y` term by `uv.y` so lower pixels droop/stretch downward more than upper ones) — this is what actually sells "losing structural shape" instead of a shimmer.
- **Make the glow progressive and emissive, not a flat tint blend.** Right now `magma_tint` mixes in at a constant ratio scaled only by `bottom_factor`. Add a brightness/bloom curve that increases non-linearly in the last third of `melt_progress` (e.g. `pow(melt_progress, 2.2)`), so the car looks like it's heating up and glowing hotter right before it fully dissolves, rather than uniformly tinting from the start.
- **Add an edge-crumble/dissolve pattern instead of a clean alpha wipe.** `fade_alpha` currently fades smoothly bottom-to-top. Feed in a noise texture (or a procedural noise function) so the dissolve edge is ragged/irregular rather than a clean horizontal wipe — this alone is one of the biggest visual differences between "fading" and "melting."

## 3. VehicleController Changes — `start_lava_melt_vfx()`

- **Replace the uniform scale-down with an asymmetric sag.** Scale X and Y independently and on different curves: keep X relatively stable early (car still reads as a car) while Y compresses faster and further as `melt_progress` increases, so the silhouette visibly squashes downward/outward rather than shrinking toward its center. A touch of shear (slight skew increasing over time) sells "losing rigidity" even further if cheap to add.
- **Add dripping particles.** `LavaRiverHazard.gd` already preloads `TEX_EMBER_ORB` and `TEX_SPARK` for its ambient/splash effects — reuse those textures for a small particle emitter parented to the vehicle during the melt that spawns a handful of glowing drip particles falling from the bottom edge of the sprite, increasing in rate as `melt_progress` rises. This is a relatively cheap addition that adds a lot of perceived realism.
- **Add a light rising steam/smoke wisp** once `melt_progress` passes roughly the halfway point, so the last second of the melt has something ascending as well as something dripping — sells heat and combustion, not just dissolving.

## 4. Camera — Distinct Shake for the Fall Itself

Checked `FollowCamera.gd`: there's already a solid trauma-based shake system (`add_trauma()`, decaying over time, with `trigger_hell_collapse_shake()` adding 0.55 trauma for the collapse, and a separate 0.38 trauma hit documented as "harder, heavier hit for crossing into Hell"). The gap: trauma is currently added as single pulses at specific trigger moments (collapse start, landing/crossing), not something that **builds progressively while the car is actually airborne and falling** toward the lava.

- Add a new camera method, e.g. `trigger_hell_fall_shake(fall_duration_sec: float)`, called the moment the car leaves the ground after the landslide collapse (goes airborne toward the lava basin), that ramps trauma up gradually through the fall rather than applying it all at once — start low, escalate as the car descends, so the shake intensifies the closer the car gets to lava contact. This should feel distinct from the sharp, single-hit trauma already used for the collapse trigger and the hard landing.
- On lava contact, layer a final sharp impact pulse on top of whatever trauma the fall has built up (reuse or extend the existing 0.38 entry-hit trauma for this), then hand off cleanly into the steady melt-focus push-in (`trigger_hell_melt_focus()` from the previous update) — the transition from "falling and shaking" to "landed and dissolving" should feel like one continuous beat, not two disconnected camera states.
- Confirm the fall-shake decays out as the melt-focus push-in takes over, rather than both fighting for control of the camera at once — shake should be fully settled by roughly the first third of the 3-second melt, consistent with the melt-focus camera holding steady for the rest.

## 5. Acceptance Checklist

- [ ] Melt visibly deforms the car's shape (sagging/drooping), not just shrinking uniformly and fading.
- [ ] Melt edge looks irregular/dissolving, not a clean horizontal wipe.
- [ ] Glow intensifies progressively through the melt rather than applying a flat tint from the start.
- [ ] Dripping particles and a rising heat wisp are visible during the melt.
- [ ] Camera shake is clearly felt during the fall itself (before lava contact), escalating as the car descends — not just a single pulse on impact.
- [ ] Transition from fall-shake into melt-focus push-in feels like one continuous camera beat, no jarring snap or overlap fighting between the two.
- [ ] No regression to the already-working collapse, forced slide, lava contact trigger, 3.0s melt timing, or 2.0s black screen.
- [ ] Tested across at least a slow, mid, and fast vehicle class.
