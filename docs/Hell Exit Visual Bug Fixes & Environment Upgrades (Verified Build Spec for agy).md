# Hell Exit — Visual Bug Fixes & Environment Upgrades (Verified)

*Build spec for agy — Hill Climb V2 (bharathe47-web/hill-climb-V2)*

This follows up on the task list from the recorded gameplay video. I checked every claim against the actual code in current `main` before writing this — some are confirmed with an exact cause, one is already covered by an existing doc (don't duplicate it), and a couple can't be verified from scripts alone (they live in scene files / art assets I don't have access to here) and need in-engine inspection first. Scope, preservation list, phases, and reporting requirements below follow the original task's structure, now grounded in what's actually in the code.

**Already covered by other docs — do not duplicate here:**

- The molten-lava-vs-brick-texture mismatch on the road surface itself is the subject of the already-written **Hell Road Rim — Molten Lava Racing Track Texture** doc (adds a real lava-crust texture to the rim). Build that one if it isn't in yet, rather than re-solving it here.
- The rising lava wave's "flat, jagged mass" silhouette is already flagged as item 3 in the **Heaven & Hell Ending Visual Polish Pass** doc (the `WaveCrestWall` 6-point polygon needs an irregular jagged-top edge). Same bug, already specced — don't write a second fix for it.

## A. Underground terrain — confirmed, exact cause found

In `scripts/terrain/TerrainSegment.gd`, every segment's subsoil goes all the way down to a single fixed global depth:

```
const GLOBAL_DEEP_BOTTOM_Y: float = 3500.0
var local_bottom_y: float = GLOBAL_DEEP_BOTTOM_Y - global_position.y
...
subsoil_polygon.texture = active_subsoil_tex
subsoil_polygon.texture_scale = Vector2(1.0, 1.0)
subsoil_polygon.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
```

That's a huge, uniform slab (3500px deep from the world origin, same for every segment everywhere in the game) tiled with the same `hell_volcanic_brick_surface`-style texture at a flat 1:1 scale with no variation. This is exactly why it reads as "a giant artificial brick wall" rather than natural layered underground — there's no depth gradient, no texture variation, and no tapering; it's one repeating pattern filling a large, constant-depth rectangle under every bit of Hell road.

**Fix direction**: don't change `GLOBAL_DEEP_BOTTOM_Y` or the collision-relevant geometry (that's shared across all biomes and other systems may depend on it) — instead, improve how it reads visually for Hell specifically: a vertical multi-stop vertex-color gradient on `subsoil_polygon` (darkening with depth, same technique already proposed for the Normal-road color fix) so it fades into darkness rather than showing a flat, fully-lit repeating pattern all the way down, plus breaking up the texture tiling with scattered rock/strata color variation if the texture supports it. The goal is "looks like it fades into deep underground" rather than "obviously tiled wallpaper," without touching the actual depth value or collision.

## B. Hell-to-Normal terrain connection — confirmed, no blending exists anywhere

Checked every biome boundary in this codebase (Normal→Heaven, Heaven→Normal, Normal→Hell, Hell→Normal): none of them blend ground or subsoil textures across the seam. The Heaven entry/exit boundaries get away with this because they're masked by a scripted event (launch/landing, the angel-break sequence) that distracts from the seam. The Hell→Normal exit has no such masking on the terrain itself — the portal and (once built) the rising lava wave sit right at that boundary and help visually, but the raw ground/subsoil texture still flips instantly underneath them.

**Fix direction**: add a short blended transition zone (a handful of meters) straddling `hell_return_x` where the ground and subsoil polygons cross-fade between Hell's and Normal's colors/textures via vertex-color alpha, rather than a hard cut. Keep this to color/texture blending only — don't change terrain geometry, slope, or collision at the boundary itself.

## C. Hell exit portal — can't verify specifics from code, needs in-engine check first

`scripts/environment/portals/ReturnPortal.gd` only handles rotation/pulse animation, trigger detection, and a particle/sound burst on traversal — the actual look (the white rectangular frame, the green-white glow, how suddenly it pops into view) is defined in the portal's scene file and texture assets, which aren't in this scripts-only checkout and I can't inspect from here. Before changing anything: open `ReturnPortal.tscn` in the editor and look at what's actually driving the "rectangular frame" (is it a sprite border, a `ColorRect`, an `Area2D` debug outline left visible?) and the glow (a `Light2D`? a bright sprite with high modulate alpha?).

Once you can see what's actually there: fade the portal in gradually as the car approaches (rather than it just appearing, e.g. an alpha/scale tween starting a short distance before `hell_return_x`) instead of a hard pop-in, tone down the glow's brightness/alpha so it reads as inviting rather than harsh, and replace or reshape anything that looks like a raw rectangular frame with something that reads as a natural stone/vine archway, consistent with the "warm limestone pillars entwined with green countryside vines" the script's own header comment describes it as supposed to be — if the in-game look doesn't match that description, that's the actual mismatch to fix.

## D. Environmental depth & atmosphere

Checked `scripts/environment/HellEnvironment.gd`: there's already a real parallax layer (`DistantCragsLayer`) and an existing floating-cinders particle system (`LavaThermalLayer/FloatingCinders`) — so foreground/background layering and embers aren't missing from scratch. What's genuinely absent: there's no heat-distortion/shimmer effect anywhere at the environment level (the only distortion shader in the project is on the vehicle itself, for the lava-melt sequence, which is unrelated). Add a subtle screen-space or background-layer heat-haze shader over the Hell backdrop — keep it cheap (a simple low-frequency UV wobble, not a full-screen post-process) per the performance constraints below. Don't duplicate the existing cinders system; if more ash/ember density is wanted, tune its existing `amount`/`speed_scale` rather than adding a second particle system.

## Preserve exactly as the original task specified

Car physics and suspension, wheel handling, road collision/terrain behavior, camera behavior, fuel/nitro, HUD, touch controls, collectibles, and all existing gameplay mechanics in both Hell and Normal. This is a visual-only pass layered on top of working systems — none of the above should change. Also do not touch: the guardian-barrier reverse-protection logic, the rising-lava wave's trigger/catch/escape timing, or the `finish_run`/biome-swap signal wiring from the other docs.

## Performance

Reuse `active_subsoil_tex`/`active_ground_tex` and existing particle nodes where possible rather than adding new ones. Any new heat-distortion shader should be the cheapest version that reads as atmospheric (simple UV offset, not multi-pass). Keep the vertex-color gradient/blending additions to color math only, no new draw calls beyond what's already there.

## Implementation order

**Phase 1**: A (underground subsoil gradient), B (Hell→Normal blend zone), C (portal — inspect scene first, then fix). **Phase 2**: D (heat distortion). The road-texture and wave-jaggedness items are handled by the two existing docs referenced at the top — sequence those independently.

## Testing

Play through the full Hell section into Normal land at least twice (different cycles). Confirm: no new terrain gaps or collision changes, road alignment unchanged, no flickering/texture popping, the rising-lava wave (once built) still triggers/escapes/stops correctly, and car physics/HUD/fuel/nitro/controls are all unaffected.

## Report back

Confirm the exact commit hash, which of A–D you implemented, what you actually found in `ReturnPortal.tscn` for item C and what you changed, and confirm the preserved-systems list above tested clean.
