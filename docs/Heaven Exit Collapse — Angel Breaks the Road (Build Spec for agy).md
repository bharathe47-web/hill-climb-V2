# Heaven Exit Collapse — Angel Breaks the Road

*Build spec for agy — Hill Climb V2 (bharathe47-web/hill-climb-V2)*

This is a single, scoped new feature for the Heaven→Normal exit only (the 600m + 1000×k mark). It does not touch the Heaven entry guardian-barrier fix, the Heaven gold rim fix, any Hell doc, or the Normal-road thickness/color fix — but it does **reuse** the guardian-barrier helper from the entry fix (see below), so build that one first if it isn't in `main` yet.

## Problem

Right now, exiting Heaven is a non-event. Confirmed in `scripts/terrain/TerrainGenerator.gd`'s `_update_recurring_900m_generation()` (the function that actually drives the endless mode being played) — at `heaven_exit_x` the terrain generator just starts building with `normal_terrain_profile` instead of `heaven_terrain_profile` on the very next segment. Same flat, continuous ground, no event, no camera beat. The only transition logic that exists at all (`_enter_transition_from_heaven()` in `scripts/environment/BiomeEnvironmentHost.gd`) just flips the active profile and fades a cloud-tunnel overlay — and that overlay only plays in a different, sequential game mode that isn't the one in use. This is exactly the hard cut visible in the reference screenshot (Heaven's marble road and Normal's dirt hill meeting with no transition at all).

## Goal

When the car approaches the Heaven exit point, an angel appears ahead on the road, swings a sword, and breaks the road apart. The broken section gives way, the car drops safely through the gap, and lands on Normal land below — a real moment, not a flip. Total sequence should read as a deliberate beat, not a delay — target roughly 2 seconds for the actual falling portion (tune this by feel in-engine; see the Physics/Timing section below for a starting-point estimate, not a fixed number to hit blindly).

## Design, stage by stage

1. **Approach (no input change yet)** — as the car gets within a few hundred px of `heaven_exit_x`, the angel asset appears ahead on/above the road and raises its sword. This plays out while the car is still driving normally — it's a warning beat, not a freeze. (\~0.4–0.6s, tune by feel.)
2. **Strike** — right as the car reaches the break point, the angel swings. This is the trigger moment for everything below.
3. **Break + fall** — the road ahead visibly fractures into pieces that fall away (new visual, see below), the ground gives way under the car, and the car drops through a real gap down to Normal land's actual ground level. Lock player input for this phase (`set_input_locked(true)`, same pattern already used for the Hell landslide/lava sequence in `_commit_hell_biome_swap()`), trigger a camera shake distinct from the existing Hell-collapse one (add a new `FollowCamera` method, e.g. `trigger_heaven_road_break_shake()`, rather than reusing/overloading `trigger_hell_collapse_shake()`), and let gravity carry the car down for real rather than faking the drop with a position tween — it should look and feel like an actual fall, not a cutscene.
4. **Landing + resume** — car lands on the real Normal-land terrain that continues generating right after the gap, a brief settle, then `set_input_locked(false)` and normal play resumes.

## Implementation — reuse the proven Heaven-launch gap pattern, don't invent a new one

The Heaven *entry* already has exactly this kind of mechanic — a deliberate terrain gap the car flies/falls across (`HEAVEN_LAUNCH_GAP`, `HEAVEN_LANDING_DROP` in `TerrainGenerator.gd`). Build the exit the same way rather than a new system:

- Add new constants mirroring those, e.g. `HEAVEN_EXIT_BREAK_GAP` and `HEAVEN_EXIT_FALL_DROP`, used the same way `HEAVEN_LAUNCH_GAP`/`HEAVEN_LANDING_DROP` are: when the break triggers at `heaven_exit_x`, teleport `next_attach_point` forward by the gap distance and down by the drop height, exactly like the existing launch-gap teleport, so terrain generation naturally produces a real void there and resumes on solid Normal-land ground on the far side.
- **Critical — do not reintroduce the reverse-into-the-gap bug we just fixed at the Heaven entry.** Any new terrain gap needs the same reverse-safety treatment: reuse the `spawn_edge_guardian()` helper and `edge_guard_reverse_scale` taper from the Heaven Guardian doc at the landing side of this new gap too, so a player who reverses back toward it after landing can't fall through it. This is the same bug class, just a new location — don't skip it because this is a "new feature" doc rather than a "bug fix" doc.

### Physics / timing starting point

A real unassisted fall of height `d` under gravity `g` takes `t = sqrt(2d / g)`. Godot's default gravity is 980 px/s² unless this project overrides it (check the vehicle body's `gravity_scale` and the project's physics settings before assuming the default) — at that gravity, roughly 2 seconds of fall needs a drop of around 1900–2000px, noticeably more than the entry's 960px `HEAVEN_LANDING_DROP` (which was tuned for a shorter arc). Treat this as a rough starting point only, not a number to hit blindly: a full silent 2 seconds of falling with nothing else happening would likely feel too long and undercut the "don't irritate the player" goal. Consider splitting the time instead — a shorter real freefall (something in the 1–1.3s range) combined with the approach/strike beats and a settle on landing, so the *total* moment reads as about 2 seconds without the fall itself dragging. Keep falling road debris pieces (see below) visible throughout the drop so there's always something happening on screen, not empty sky.

### New visual work needed (not a reuse — build from scratch)

There's currently no "terrain breaks into pieces" system anywhere in this project. This needs:

- An angel-with-sword asset/animation for the strike (can reuse the Heaven entry guardian's angel art for visual consistency if you want the same angel "bookending" Heaven, or use a distinct one — your call, just confirm which with the person before finalizing).
- A handful of road-fragment sprites that tween-scatter (rotate + fall with gravity-like motion) when the break triggers, timed to start right at the strike and continue falling alongside the car through the gap.
- Stabilize the car's fall visually (e.g. gently damp excessive spin/rotation during the drop) so it reads as a controlled, safe fall rather than a chaotic tumble — matching "the car wants to fall down safely" in the brief.

## Acceptance criteria

- Approaching the Heaven exit now shows the angel appear, raise, and strike — not an instant profile flip.
- The road visibly fractures and the car falls through a real gap, landing cleanly on Normal land's actual generated terrain (not a teleport-only fake).
- Total sequence (approach through landing) feels like a deliberate \~2s beat, not a delay — verify this by actually playing it, not just checking the numbers.
- Reversing after landing cannot send the car back into the new gap — confirm the guardian/taper from the Heaven Guardian doc is present at this new gap too.
- Car's fall looks controlled/safe, not a chaotic tumble.
- No change to the Heaven entry guardian, the Heaven gold rim, any Hell doc, or the Normal-road thickness/color fix.
- Works across multiple cycles (`cycle_idx` 0, 1, 2…), not just the first Heaven exit.
- No frame-rate regression from the new debris pieces.

## Report back

Confirm the exact commit hash pushed to `main`, the final gap/drop/timing numbers you landed on and why, which angel asset you used (shared with the entry or distinct), and confirm you tested reversing after landing without falling back through the gap.
