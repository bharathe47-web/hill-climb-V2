# Hill Climb V2 — Hell Transition Build Spec (for Agy)

Prepared for: Agy (AI dev agent) · Project: Hill Climb V2 · Scope: Endless Mode, Normal Land → Hell transition + revised world cycle schedule. Heaven transition (already specced and approved) is untouched by this doc.

## 1. Goal

Replace the current flat, pass-through Hell portal with a forced, out-of-control sequence: the road collapses in a landslide, the player loses all input control, the car is swept down a steep collapsing slope, plunges into a lava river, visibly begins to melt/sink, the screen cuts to black for 2 seconds, then the car reappears already inside Hell with control returned. This must feel like a genuine loss of agency and a punishing, violent beat — the deliberate opposite of the smooth, player-retained Heaven flight.

## 2. Current Behavior (what we are replacing)

- **Cycle schedule today** (`WorldCycleSchedule.gd`, `init_default_schedule()`): a fixed recurring **900m** loop — Normal Land 0–300m → Heaven 300–600m → Hell 600–900m → repeat. There is no second Normal segment inside the cycle, and Hell is entered directly from **Heaven**, not from Normal Land.
- **Hell entry today** (`HellPortal.gd`): a flat obsidian archway `Area2D` at the 600m mark. Touching it bumps ember particles, plays one audio clip, emits `traversed` — full momentum preserved, no hazard, no forced sequence. Functionally identical in structure to the old flat Heaven portal.
- **Lava today is 100% cosmetic.** `HellEnvironment.gd` only uses lava as a background decoration (`LavaThermalLayer` + `molten_lava_flow.gdshader` heat-shimmer) — it has no collision, cannot be touched, and triggers nothing.
- **No input-lock system exists anywhere.** `VehicleController.gd` reads `Input.is_action_pressed("nitro")` directly with no concept of a disable/override flag — there is no precedent "cutscene" or "autopilot" state to repurpose. This is new gameplay, not a reskin.
- **Useful existing hooks:** `VehicleController.reset_vehicle(at_position: Vector2)` already exists and can reposition the car cleanly — reuse this to place the car in Hell after the black screen rather than writing a new teleport method. `BiomeEnvironmentHost.gd` already has the full-screen `ColorRect` + `Tween` pattern (used for the Heaven golden flash) — reuse that same architecture for the black screen overlay rather than inventing a new one. `ReturnPortal.gd` (Hell → Normal, at the old 900m mark) is untouched by this doc but its spawn distance in `TerrainGenerator.gd` will need to move to match the new cycle math (see §3).

## 3. Revised World Cycle Schedule

You specified: Normal 300m → Heaven 300m → Normal 100m → Hell 300m → Normal 300m, "then repeats."

**Assumption made (flag this for a quick confirm with the user before Agy locks it in):** the closing "Normal 300m" is the *same* segment as the next loop's opening "Normal 300m" — i.e. the true repeating unit is **1000m**: Heaven 300 → Normal 100 → Hell 300 → Normal 300 → loops back into Heaven 300. One continuous 300m Normal run connects the end of one cycle to the start of the next, rather than two separate 300m Normal stretches sitting back-to-back (which would read as one flat 600m run and defeat the pacing). If the intent was genuinely 5 distinct segments totaling 1300m, swap the numbers in `init_default_schedule()` accordingly — the structure below works either way, only the `start_m`/`end_m` values and `cycle_length_m` change.

**New segment layout** (`WorldCycleSchedule.gd`):

1. Normal Land: 0–300m (unchanged biome, same as today)
2. Heaven: 300–600m (unchanged — existing approved transition, untouched)
3. Normal Land (short runway): 600–700m — **new** short segment. This is the brief stretch after returning from Heaven and before the ground gives way. Keep it visually plain/foreboding (cracked road, dust, unstable-looking terrain) to telegraph the landslide ahead without a hard warning sign — see Phase A below.
4. Hell: 700–1000m — entered via the new landslide sequence (replaces the flat `HellPortal` trigger), not a portal archway.
5. Normal Land (full): 1000–1300m — exits Hell via the existing `ReturnPortal` concept, then runs 300m before the cycle repeats into Heaven at the new local 1300m mark (which is 0m of the next cycle).

`cycle_length_m` becomes **1300.0**. `return_portal` spawn distance moves from the old `900.0` to the new Hell-exit boundary (**1000.0** in local-cycle terms). The Hell *entry* point (**700.0**) no longer spawns `HellPortal` at all — see §4.

## 4. New Hell Entry Sequence Design

Five phases, replacing the single `HellPortal` trigger:

**Phase A — Short Normal runway (600–700m)** The 100m Normal stretch after Heaven. Visually unsettling but still fully drivable — cracked asphalt, small dust puffs, maybe a few loose rocks already tumbling in the background. No portal, no archway. This replaces the old `HellPortal` archway entirely — there is no object to touch here, just a countdown to the edge.

**Phase B — Landslide trigger (the edge, \~700m)** At a fixed point near the end of the runway, the ground physically gives way: a `TerrainSegment` of a new type (e.g. `SegmentType.LANDSLIDE_COLLAPSE`) replaces normal flat terrain with a collapsing, steep downward slope. The moment the vehicle crosses the collapse trigger line:

- All player input is locked (new flag on `VehicleController`, e.g. `is_input_locked: bool`, checked before reading steering/accelerate/brake/nitro input — scoped only to this sequence, never applied elsewhere).
- The vehicle is given a forced forward+downward impulse/torque so it visibly accelerates and tips down the collapsing slope rather than just losing control passively — this should feel like the ground actively throwing the car forward, not the car simply failing to steer.
- Camera reacts: a sharp, urgent framing shift (faster, tighter follow, slight shake) — the opposite of Heaven's smooth pull-back — to sell "this is happening to you, not something you're doing."
- Collapse VFX: dust/debris particles, falling rock chunks, a rumble/crack sound cue.

**Phase C — Forced slide (airtime/ground, \~1.5–2 seconds)** Car slides/tumbles down the collapsing slope with input still locked. Speed increases noticeably beyond normal driving speed (this is the "car moves faster" you described) — implement as a forced velocity ramp or multiplier applied only while `is_input_locked` is true, not a change to normal physics tuning. Vehicle rotation can tip/tumble somewhat (controlled, not fully ragdoll) to read as "out of control" without becoming unreadable. Sliding dust/sparks trail behind.

**Phase D — Lava plunge & melt (\~1 second)** Car reaches the bottom and contacts a new **physical** lava hazard — not the cosmetic background layer. A new `Area2D` (e.g. `LavaRiverHazard.gd`) with real collision at the base of the slide detects vehicle contact and immediately:

- Freezes vehicle physics (stop normal movement/rotation) at the contact point.
- Plays a melt/sink visual: vehicle sprite sinks downward (position tween) while a heat-distortion shader (reuse `heat_distortion_shimmer.gdshader`) intensifies over the sprite, with scale/alpha reducing to sell "melting into" the lava rather than just disappearing.
- Plays a sizzle/hiss sound cue, layered under a bass rumble.

**Phase E — Black screen & respawn (exactly 2 seconds, then reveal)** Full-screen black `ColorRect` (reuse the existing overlay-tween architecture from `BiomeEnvironmentHost`'s golden flash, new black variant) snaps to full opacity the instant the melt finishes, holds for **2.0 seconds** per your spec, then fades back out over a short reveal (\~0.3–0.5s, quick but not jarring). During the black hold: call `VehicleController.reset_vehicle(at_position)` to place the car at the Hell biome's start position, switch `activate_biome_exclusive()` to Hell (same hard-cut pattern already used for biome swaps, now hidden by black instead of fog), crossfade in Hell ambience/music. The instant black fades out, `is_input_locked` is cleared and full control returns — car should already be sitting correctly on Hell terrain, not falling or mid-animation, when the player regains the screen.

## 5. Decisions Made (so Agy doesn't have to guess)

- **No stat/score penalty.** This is a mandatory story beat, not a fail state — no damage, no combo/streak break, no currency loss. Purely positional and visual. (Flag to the user: confirm this is right, since it wasn't fully settled — easy to add a penalty later if wanted.)
- **Forced-slide duration:** \~1.5–2 seconds of locked-input sliding before lava contact, tuned by slope length/angle, not a fixed timer — same philosophy as Heaven's physics-driven airtime, just steeper and rougher.
- **Black screen duration:** exactly 2.0 seconds, as you specified — not physics-driven, a fixed hold.
- **Input lock scope:** only active between the Phase B trigger and the Phase E reveal. Fully released afterward; this flag must never leak into normal gameplay or other transitions.
- **Cycle math:** 1000m repeating unit as described in §3 — flag for a quick user confirm, but build against this unless corrected.

## 6. Script / System Touch List

- `scripts/progression/WorldCycleSchedule.gd` — rewrite `init_default_schedule()` with the five segments and boundaries in §3; update `cycle_length_m` to 1300.0; add a `LANDSLIDE_TO_HELL` transition marker so other systems can query "is this the landslide segment" cleanly, separate from the plain Normal Land state.
- `scripts/terrain/TerrainGenerator.gd` — remove the unconditional `hell_portal_scene` spawn at the old 600m-local boundary; replace with spawning the new collapsing-slope `TerrainSegment` (`LANDSLIDE_COLLAPSE`) at the new 700m-local boundary. Move `return_portal_scene` spawn distance to the new 1000m-local boundary to match §3. `HellPortal.gd`/`HellPortal.tscn` can be retired or repurposed purely as the visual dressing at the collapse edge (obsidian columns as foreground set-dressing) with its trigger logic removed — Agy's call based on whether the existing art is worth keeping.
- `scripts/terrain/TerrainSegment.gd` — add `SegmentType.LANDSLIDE_COLLAPSE` geometry: a steep, visually crumbling downward slope profile, long enough to produce the \~1.5–2s forced-slide duration at Endless Mode speeds.
- **New script** `scripts/environment/hazards/LavaRiverHazard.gd` — `Area2D` with real collision at the base of the collapse slope. On vehicle contact: freeze physics, kick off the melt sequence (Phase D), signal the black-screen sequence (Phase E) to begin. This is new, not a reskin of `HellPortal`.
- `scripts/vehicle/VehicleController.gd` — add `is_input_locked: bool` (default false), gate all input reads behind `if not is_input_locked`. Add a forced-slide impulse/velocity-ramp method (e.g. `apply_landslide_force()`) called only from the landslide trigger, scoped to Phase B/C. Reuse the existing `reset_vehicle(at_position)` for the Phase E respawn — do not write a new teleport method.
- `scripts/environment/BiomeEnvironmentHost.gd` — add a new full-screen black overlay node alongside the existing `_heaven_golden_flash` pattern (e.g. `_hell_black_overlay`), driven by a `Tween`: snap-to-full → hold 2.0s → fade out. Move the `activate_biome_exclusive()` call for the Hell swap to fire during the black hold (mirrors how the Heaven swap now fires during fog peak — same architecture, different concealment layer).
- `scripts/core/FollowCamera.gd` — add a sharp, urgent camera reaction for the collapse trigger (tighter follow distance, faster response, slight shake) — new method alongside the existing `trigger_heaven_ascent_climb()` / `trigger_heaven_launch_surge()`, e.g. `trigger_hell_collapse_shake()`.

## 7. Asset Requirements

**Landslide / collapsing terrain**

- A crumbling-ground terrain texture distinct from normal road — cracked asphalt giving way to loose rock/soil, with a few tumbling-rock-chunk sprites as foreground debris during the collapse.
- Dust/debris particle set for the collapse moment and the slide itself (loose dirt, small rocks kicked up behind the car).

**Lava river (the "lava river flowing" you flagged — confirmed as a new asset need, not just the existing background shader)**

- A **physical, foreground** lava river sprite/shader at the base of the slope, distinct from the cosmetic `molten_lava_flow.gdshader` background layer already in Hell — this one needs real visual presence where the car actually contacts it, with animated flow/current, not just distant shimmer. Reusing the existing `molten_lava_flow.gdshader` as the base for this (scaled up, placed in the foreground, given collision via `LavaRiverHazard.gd`) is the efficient path rather than building a new shader from scratch.
- A melt/sink VFX layer for the vehicle: combine the existing `heat_distortion_shimmer.gdshader` (intensified) with a position/scale/alpha tween on the vehicle sprite so it visibly sinks and dissolves rather than just vanishing.
- Splash/ember particles at the point of impact.

**Black screen overlay**

- No new art needed — this reuses the existing full-screen `ColorRect` + shader-mask pattern already built for the Heaven golden flash, just a plain black fill with no radial mask (full coverage, not a bloom-from-center effect).

**Audio**

- Collapse rumble/crack (new, plays at Phase B trigger).
- Sliding/scraping loop for the forced descent (new, loops through Phase C, cuts at impact).
- Lava sizzle/hiss + bass impact thud (new, Phase D).
- Hell ambience/music crossfade can reuse what already exists in `BiomeEnvironmentHost.gd`'s preloaded Hell streams — just re-timed to start during the black hold instead of on old portal-touch.

## 8. Acceptance Checklist

- [ ] No `HellPortal` archway trigger remains as the Hell entry point — entry is via the landslide collapse at the new 700m-local boundary.
- [ ] Player input is fully locked from the collapse trigger through the black-screen reveal, and never locked outside this window.
- [ ] Car visibly accelerates and tips down a real collapsing slope (not a scripted camera-only cutscene) — physics-driven, consistent with how Heaven's airtime is physics-driven.
- [ ] Lava contact is a real collision (`LavaRiverHazard.gd`), not a distance/timer guess.
- [ ] Melt/sink VFX plays fully before the black screen snaps in — no hard cut straight from "driving" to "black."
- [ ] Black screen holds for exactly 2.0 seconds.
- [ ] Car is correctly positioned on Hell terrain, biome fully swapped, and control restored the instant black fades out — no falling/mid-animation reveal.
- [ ] New cycle schedule matches §3 exactly: Normal 300 → Heaven 300 → Normal 100 → Hell 300 → Normal 300 → loop, with `ReturnPortal` spawn distance updated to match.
- [ ] Existing Heaven transition (ramp/clouds/fog) is completely unaffected by any of these changes.
- [ ] Tested across at least a slow, mid, and fast vehicle class to confirm the forced-slide speed and landslide slope produce a consistent, fair, non-buggy sequence regardless of entry speed.
