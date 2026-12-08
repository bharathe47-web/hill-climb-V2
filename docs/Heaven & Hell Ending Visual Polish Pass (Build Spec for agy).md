# Heaven & Hell Ending Visual Polish Pass

*Build spec for agy — Hill Climb V2 (bharathe47-web/hill-climb-V2)*

I pulled the current `main` and read both `environment/HeavenExitBreak.gd` and `environment/hazards/HellExitLavaWave.gd` end to end. Good news first: **these are not stubs** — both are genuinely built out (proper phase state machines, tweened animation beats, particles, SFX, camera-shake hooks, failsafe catch logic). The "poor/cheap" feeling isn't a missing system, it's specific, fixable polish gaps. This doc targets those directly rather than redoing either feature.

This does not touch the underlying mechanics already working correctly — the gap/drop physics, the guardian-barrier reverse protection, the lava wave's chase/catch/stop logic, or the signal wiring to `finish_run`/biome swap. Those are confirmed working from the code and should be left alone.

## 1. Heaven exit — the debris fragments are almost certainly the biggest culprit

Found a concrete, specific bug in `HeavenExitBreak.gd`'s `_build_fragments()`, not just a vague "needs more polish":

```
const FRAGMENT_COUNT: int = 8
...
var piece_w: float = break_gap_px / float(FRAGMENT_COUNT) # 300 / 8 = 37.5px
...
poly.uv = PackedVector2Array([
    Vector2(0.0, 0.0),
    Vector2(piece_w, 0.0),
    Vector2(piece_w, 96.0),
    Vector2(0.0, 96.0),
])
poly.texture = TEX_MARBLE_DECK
```

Each fragment is only **37.5px wide** and samples just a 37.5×96px sliver of the marble deck texture. If that texture's actual pattern (inlay lines, tile seams, the gold rim detail) repeats at a scale anywhere near or larger than \~40px — which is likely, since it's meant to tile across a 68px-deep, many-hundred-px-wide road band — each fragment shows almost no visible pattern at all, just a near-solid color sliver. Combined with being perfectly flat rectangles (`Vector2(-hw,-hh)` etc., no jagged edges), this is very likely why the break reads as cheap plastic blocks rather than shattered marble.

**Fix**: Reduce `FRAGMENT_COUNT` to something like 4–5 (wider pieces, more of the texture actually visible per piece) and/or scale the UV sampling up independently of the piece's physical width (sample a fixed, larger UV window — e.g. always 120–160px of source texture — regardless of how narrow the rendered piece is, so the marble pattern is recognizable even on a narrower piece). Also replace the perfectly straight rectangular silhouette (`PackedVector2Array` with 4 clean corners) with an irregular, jagged-edge polygon per fragment — vary each one's corner offsets randomly (seeded, like the existing `rng` already in this function) so pieces read as broken stone, not cut blocks.

If an actual pre-broken marble-shard art asset is wanted instead of a procedural polygon (higher quality, and you've said downloading new assets is fine) — here's a prompt for generating one:

> A set of 4-6 broken marble/stone pavement shards, flat cartoon vector game-art style matching a bright heavenly castle aesthetic (white/cream marble with a thin gold inlay rim along one edge of each piece, like a broken piece of a gold-trimmed white road). Each shard a different irregular jagged polygon shape (not rectangles), transparent background, no drop shadow baked in, clean flat colors, no photorealism, no texture noise/grain.

## 2. Heaven exit — add impact weight at the strike

Right now the strike (`trigger_strike()`) goes straight into tweens — sword swing, slash arc, sparks, debris — with nothing marking the actual moment of impact as special. Two cheap, well-proven additions, no new art needed for either:

- **A brief hit-stop**: freeze gameplay (e.g. `Engine.time_scale` dipped briefly, or pause the relevant tweens/physics for a few frames) for roughly 0.05–0.08s at the exact instant the sword connects, before the debris starts falling. This single technique does a lot of the work of making an impact feel real instead of just "two animations playing near each other."
- **A quick flash**: a full-screen or localized additive white/gold flash sprite that pops in and fades over \~0.1–0.15s at the same instant, layered with the existing `impact_sparks` and `slash_arc`. Currently there's color and particles but no actual brightness spike, which is most of what reads as "impact" to the eye.

## 3. Hell exit — the wave's leading edge is a clean 6-point silhouette

`_setup_wave_front_visuals()` builds `WaveCrestWall` as a simple, smooth 6-vertex `Polygon2D`. It's layered well (glow sprite, ember particles, surge cinders all stacked on top), but the base silhouette itself is a clean geometric shape, which can undercut the "molten wall" feel the particles are trying to sell. Consider adding a jagged/irregular top edge to that polygon (several more vertices with randomized height variation, similar to how you'd rough up a rock silhouette) rather than the current smooth slope.

## 4. Hell exit — the stop-at-portal moment is anticlimactic

When the wave reaches `stop_leading_x`, the code just halts movement and tweaks two shader parameters (`thermal_pulse_speed`/`thermal_pulse_amount`) — there's no actual impact callout for what should be a satisfying "slams to a halt" beat:

```
is_advancing = false
is_stopped_at_portal = true
if _lava_material:
    _lava_material.set_shader_parameter("thermal_pulse_speed", 3.6)
    _lava_material.set_shader_parameter("thermal_pulse_amount", 0.30)
wave_stopped_at_portal.emit(self, cycle_index)
```

Add a one-time burst when this fires — a quick steam/ember puff (reuse the existing `_surge_cinders` or `_ember_particles` with a brief amount spike), a short camera shake (small, distinct from the chase itself), and a sound thud, all triggered off the existing `wave_stopped_at_portal` signal that's already emitted here. This is cheap since the signal already exists and just needs a listener to react to it.

## Scope guard

Do not change: the gap/drop physics or timing values already tuned in `HeavenExitBreak`/`TerrainGenerator.gd`, the guardian-barrier reverse-protection logic, the lava wave's trigger/catch/escape-speed logic, or the `finish_run`/biome-swap signal wiring. This is a visual-polish pass layered on top of already-working systems, not a rebuild.

## Acceptance criteria

- Heaven road debris fragments visibly show the marble/gold-rim pattern instead of reading as flat colored blocks, and have irregular (not rectangular) silhouettes.
- The sword strike has a distinct, felt moment of impact (hit-stop + flash), not just overlapping tweens.
- Hell's advancing wave front reads as a rough, molten wall rather than a smooth geometric shape.
- The wave stopping at the portal has its own distinct impact beat (burst + shake + sound), not a silent halt.
- None of the underlying timing, physics, trigger logic, or signal wiring for either sequence changed — verify by replaying both sequences and confirming they still trigger, escape, and resolve exactly as before.
- No frame-rate regression from the added particles/flash effects.

## Report back

Confirm the exact commit hash pushed to `main`, which of the above you implemented (all four areas, or a subset), and whether you used the procedural jagged-polygon approach or the suggested art-asset prompt for the Heaven debris shards.
