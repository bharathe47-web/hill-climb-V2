# Hill Climb V2 — Heaven Transition Build Spec (for Agy)

Prepared for: Agy (AI dev agent) · Project: Hill Climb V2 · Scope: Endless Mode, Normal Land → Heaven transition only (Hell transition comes later, do not touch Hell code in this pass)

## 1. Goal

Replace the current instant drive-through portal transition (flat archway, hard environment cut, single screen flash) with a physical ramp-launch-and-fly sequence: the car drives up a ramp, launches into the air, ascends nose-up through three layered cloud bands with drifting fog, and the world swaps to Heaven *while airborne and hidden in cloud*, then the car levels out and lands smoothly on the Heaven road already in progress. Reference sketch: car on ground → ramp → car banking upward through clouds → car leveled out on far side, already in the new environment.

This must read as one continuous, physically grounded flight, not a cutscene and not a teleport. No fixed scripted path that fights player input — the car's actual rigid-body velocity off the ramp should carry it through the arc.

## 2. Current Behavior (what we are replacing)

- `HeavenPortal.gd`: a flat `Area2D` archway at the 300m mark. Touching it triggers a one-shot particle bump + audio clip + `traversed` signal. No airtime, no ramp, full momentum preserved on flat ground.
- `TerrainGenerator.gd` / `BiomeEnvironmentHost.gd`: in `ScheduleMode.RECURRING_900M` (the mode actually running in Endless Mode today), `_should_spawn_sequential_ramps()` returns `false`, so the existing `spawn_transition_ramp(TerrainSegment.SegmentType.RAMP_NORMAL_TO_HEAVEN, ...)` call never fires. The ramp code exists but is dead in this mode.
- `BiomeEnvironmentHost.activate_biome_exclusive()` performs a hard, same-frame cut: Normal Land layers hidden, Heaven layers shown instantly. Comment in code explicitly says "no visual opacity crossfades — atomic portal switching only."
- Transition dressing today is one golden `ColorRect` flash (radial shader, blooms to 32% alpha over 0.35s, fades over 1.3s) plus a single stinger chime plus a small camera kick. All of this happens on flat ground with no vertical motion.

## 3. New Sequence Design

Five phases, all within one continuous unpaused physics simulation:

**Phase A — Approach (ground, \~150m before the 300m mark)** Normal Land as today. No changes. Optionally a sparse wisp of ambient cloud starts drifting in from the top of the screen in the far background layer as an early tell that something is coming (subtle, not a hard cue).

**Phase B — Ramp (ground → launch)** A real terrain ramp segment is spawned and physically driven over — re-enable and repurpose the existing `RAMP_NORMAL_TO_HEAVEN` terrain segment type instead of leaving it dormant. The ramp must be steep enough and long enough that normal driving speed produces genuine upward launch velocity (target launch angle \~35–45° depending on vehicle class and current speed — use the vehicle's existing suspension/physics, do not fake the arc). No contact with `HeavenPortal`'s old archway/particle logic is needed here; the ramp itself is the trigger. Keep the existing wheel-contact/airtime detection in `VehicleController.gd` — this is a standard jump as far as the physics system is concerned, just a longer and more dramatic one than a normal bump.

**Phase C — Ascent through clouds (airborne, \~2.5–3 seconds target airtime)** While the car is airborne and rising:

- Car should auto-tilt nose-up slightly beyond its natural rotation from launch velocity (a gentle additional torque or rotation lerp, capped, so it visually "climbs" rather than just arcs like a normal jump — see sketch, the mid-air car is banked upward).
- Camera pulls back slightly (lower zoom) and tilts/pans up with the car to keep it in frame through the climb, rather than staying flat and close as on normal ground. This is the dramatic framing moment.
- Three parallax cloud layers (near/mid/far, see Asset Requirements) scroll past at different speeds as the car rises through them, each layer's opacity increasing as the camera moves through its altitude band, so the car visibly disappears into whiteness for a brief moment at the peak of the climb before reappearing in Heaven's palette.
- A soft drifting fog/mist overlay (not a hard flash) ramps in during this phase and is what actually conceals the environment swap — see Phase D.

**Phase D — Environment swap (hidden inside Phase C, not a separate beat)** The hard cut in `activate_biome_exclusive()` must happen while fog/cloud opacity is at or near its peak (fully or near-fully obscuring the screen), not on a visible frame. Concretely: trigger the biome swap call when the fog overlay's alpha crosses a threshold (e.g. \~0.75), not on portal-touch as today. Audio crossfade (already exists, 2s duration) should be re-timed to start at the same moment, not after. Replace the single golden flash with the fog/cloud opacity curve itself doing that job — the golden flash can remain as a secondary warm highlight at the crest of the climb, but should no longer be the primary way the player perceives the switch.

**Phase E — Descent & landing (air → ground, smooth)** As the car clears the cloud layers on the Heaven side, fog opacity fades out, camera eases back to its normal close/flat framing, and the car's nose-up tilt releases back to a natural falling attitude. Landing should use the existing landing systems already in the codebase (`landing_dust_effect.gd`, `play_landing_thud()`, suspension compression) rather than inventing new ones — this should feel like a normal, slightly-longer-than-usual jump landing, with Heaven's road already fully active and visible underneath by the time wheels touch down. No teleport-style snap after landing.

## 4. Decisions Made (so Agy doesn't have to guess)

- **Airtime duration:** \~2.5–3 seconds total, tuned by ramp angle/length and existing vehicle physics, not a fixed timer — if it naturally lands a bit short or long per vehicle class, that's fine, as long as it clears all three cloud layers before Heaven becomes visible.
- **Camera:** pulls back and tilts up to frame the climb (more dramatic, not a flat static follow), returns to normal framing by Phase E.
- **Landing:** smooth touchdown using existing landing/suspension systems, not a hard snap or new bounce mechanic.
- **Environment swap timing:** always hidden inside the fog/cloud peak, never on a clear frame.

## 5. Script / System Touch List

- `scripts/environment/portals/HeavenPortal.gd` — repurpose or retire; the ramp becomes the real trigger. If kept for compatibility/signal wiring, it should fire from the ramp's exit point rather than a flat archway area, and drop the "100% momentum preservation / zero nitro" framing since momentum now genuinely changes (it's a launch).
- `scripts/terrain/TerrainGenerator.gd` — enable ramp spawning in `ScheduleMode.RECURRING_900M` specifically for the Normal→Heaven boundary (do not change Hell's behavior yet). This means `_should_spawn_sequential_ramps()` needs a Heaven-specific exception, or a new dedicated path that calls `spawn_transition_ramp(TerrainSegment.SegmentType.RAMP_NORMAL_TO_HEAVEN, ...)` unconditionally at the 300m boundary regardless of schedule mode.
- `scripts/terrain/TerrainSegment.gd` — confirm `RAMP_NORMAL_TO_HEAVEN` segment geometry is long/steep enough for the target launch angle; adjust ramp length/angle/height parameters passed into `spawn_transition_ramp` as needed (current sequential-mode call uses `1200.0, -100.0, 95.0, 0.0` — re-tune these for Endless Mode's speeds).
- `scripts/environment/BiomeEnvironmentHost.gd` — this is the core of the work:
  - Add the three new cloud-layer parallax nodes and the fog/mist overlay (new `ColorRect`/`Sprite2D` nodes alongside the existing `_heaven_golden_flash` etc. in `_init_transition_overlays()`).
  - Replace the instant call to `activate_biome_exclusive()` in `_enter_transition_to_heaven()` / `_enter_heaven_state()` with a sequence gated on fog opacity crossing threshold, driven by a `Tween` or `_process` watcher tied to the car's altitude/airtime rather than a fixed timer, so it stays synced even if airtime varies.
  - Re-time `crossfade_music` / `crossfade_ambience` calls to start at the same gate point as the environment swap, not before.
  - Keep `flash_realm_tint`, `trigger_heaven_launch_surge` calls, but shift the golden flash to be a secondary accent at the climb's peak rather than the primary swap cue.
- `scripts/core/FollowCamera.gd` — add the pull-back/tilt-up framing behavior for the climb phase and the ease-back for Phase E. Likely a new `trigger_heaven_ascent_climb()` method alongside the existing `trigger_heaven_launch_surge()`, called from the ramp launch moment and held until landing.
- `scripts/vehicle/VehicleController.gd` — add the capped nose-up rotation assist during the climb (only during this specific transition airtime, not general jumps — gate it on a flag set by the ramp/portal system, not applied to every jump in the game).

## 6. Asset Requirements

You flagged this correctly — new art is needed, not just code:

**Ramp**

- A dedicated ramp terrain texture/sprite distinct from normal road — reads as an intentional launch structure (e.g. weathered wood-and-rope construction ramp, or a stylized golden-edged stone ramp foreshadowing Heaven, your call on art direction). Needs a clean silhouette at a steep rising angle and a matching collision shape to slot into `TerrainSegment`.
- Small foreground decoration set (support beams, warning signage, chain/rope details) consistent with existing roadside prop style so it doesn't look like a bare collision ramp.

**Clouds (3 parallax layers)**

- **Far layer:** soft, low-contrast, large cloud masses, slow scroll — sets early altitude read.
- **Mid layer:** medium-density clouds, moderate scroll speed, slightly higher contrast.
- **Near layer:** denser, higher-contrast clouds that the car visibly passes *between* (not just behind) — these should have some pieces designed to pass in front of the car briefly for the "flying through" read.
- All three need a soft, semi-transparent edge (not hard-cut sprite borders) so they blend into the fog overlay rather than popping.

**Fog / mist overlay**

- A soft, non-hard-edged white/pale radial or full-screen gradient texture (can reuse the existing `screen_radial_mask.gdshader` approach already used for the golden flash and hell vignette — same shader, new parameters) that ramps up to near-full coverage at the climb's peak and dissolves on the Heaven side. This is the actual swap-concealment layer, distinct from the decorative cloud sprites above.
- Optional: a subtle light-ray/god-ray texture to add warmth at the moment fog clears into Heaven, reusing the existing golden color palette already defined in `_heaven_golden_flash`.

**Audio (reuse existing where possible)**

- Existing `STREAM_HEAVEN_STINGER` (wind chimes) can still play at the crest of the climb.
- Consider a new short "rushing wind / ascent" loop or whoosh that plays only during Phase C airtime, crossfading out on landing — this is the one clearly new audio asset needed; everything else already exists in `BiomeEnvironmentHost.gd`'s preloaded streams.

## 7. Acceptance Checklist

- [ ] Car visibly launches off a real ramp (not a flat portal) at the Normal→Heaven boundary.
- [ ] Airtime is driven by actual physics velocity off the ramp, not a scripted/fixed path.
- [ ] Car passes through three distinguishable cloud layers during ascent, with camera pulled back/tilted to frame it.
- [ ] Environment swap (`activate_biome_exclusive`) only ever happens while fog/cloud opacity is near peak — never visible on a clear frame.
- [ ] Audio crossfade is synced to the same moment as the visual swap, not offset from it.
- [ ] Landing on the Heaven side uses existing landing/suspension/dust/thud systems — no new hard snap.
- [ ] Hell transition code and behavior are completely untouched in this pass.
- [ ] Works correctly at different entry speeds/vehicle classes (test with at least a slow, a mid, and a fast vehicle to confirm the ramp produces a sensible launch angle across the roster, not just the default car).
