# Hill Climb V2 — Hell Transition FIX Prompt v2 (for Agy)

Prepared for: Agy · Project: Hill Climb V2 · Source: direct gameplay-video review (user's own footage + an independent third-party video review), combined with prior codebase audit. **Do not treat the GitHub repo as source of truth for this pass — the current working build is local and intentionally unpushed because of the problems below.** This supersedes the previous Hell Transition FIX Prompt by adding newly confirmed issues; nothing in the original Hell Transition Build Spec's design intent changes.

## 0. Standing requirement — read before anything else

Two reports in a row have described work that never reached GitHub, and one report described work done against the wrong document entirely (`docs/Hill Climb V2 — Fix Guide for Agy.md`, an unrelated nitro/fuel/wheel/coin fix list, not this transition work). Before any of the fixes below are reported as done:

- Confirm explicitly which document is being worked from (this one).
- After fixing, push a real, scoped commit and report the actual commit hash on `origin/main`. Do not report "verified" or "tests passed" without that hash.
- Delete `/HILLCLAIM/` (the accidental full duplicate project copy) and `tools/hell_redesign/` (the throwaway pixel-debugging scripts) in that same commit if they haven't been removed yet — this has been asked for twice now.

## 1. Confirmed Issues, in Priority Order

### 1.1 Critical — Zone sequence / distance thresholds drifting from spec

Independent review timestamped the actual in-game distances against the zone boundaries: Heaven ran **411–547m**, a Normal Land stretch ran **626–695m**, and Hell began around **716m**. This roughly matches the *shape* of the new schedule already specified (Heaven → short Normal runway → Hell), so this is likely not a wrong-order bug — but the actual numbers are drifting from the spec'd boundaries (Heaven should start at 300m, the runway at 600–700m, Hell at 700m). Confirm the live values in `WorldCycleSchedule.gd` exactly match the agreed boundaries (Normal 0–300, Heaven 300–600, Normal runway 600–700, Hell 700–1000, Normal return 1000–1300) and that the in-game distance counter isn't lagging or smoothing away from the true segment boundaries. Report the exact configured values, not just "it matches the design intent."

### 1.2 High — Terrain chunk discontinuity at \~695m (the "layer problem")

A visible terrain drop/discontinuity at a rectangular boundary right around the Normal-runway-to-Hell boundary — the terrain doesn't connect smoothly into the next chunk. This is the same seam previously reported in the screenshot (cracked/darker texture showing through underneath the normal terrain at a dip). Root cause is almost certainly that the new "foreboding runway" crumbling/cracked terrain segment is a separately-shaped piece that doesn't match the curve/height of the adjacent standard `TerrainSegment` at its connection point, rather than a texture/material applied to the same continuous mesh. Fix by conforming the cracked-runway segment's start/end geometry exactly to the neighboring segments' curve and height, or by applying the crack as a surface decal/material on the existing terrain mesh instead of a separate shape. Consequences flagged independently: suspension can react unexpectedly, wheels can catch on the edge, the car can be launched or dropped unintentionally right at this seam — so this may also be contributing to the early/inconsistent deaths in Hell, not just a visual issue.

### 1.3 High — Vehicle (and driver) oversized in Hell — confirmed from two independent sources now

Vehicle becomes several times larger immediately on entering Hell, wheels overlap visually, the driver is partially cropped, the car dominates the screen, and it stays this size until Game Over. This matches the user's own screenshots exactly, including the detail that the driver sprite appears to separate/crop oddly rather than staying seated normally in the cab. Investigate in this order, same as before:

1. A melt/shrink tween on the vehicle or driver sprite that scales down but is never reset back to base scale before `reset_vehicle()` repositions the car in Hell.
2. Hell's art/terrain authored at a different scale than Normal/Heaven with no compensating camera zoom in `activate_biome_exclusive()`.
3. The vehicle or driver inheriting a non-1.0 `scale` from whatever node it's parented/positioned under in Hell.
4. Camera zoom changed for the collapse-shake/landslide framing and never explicitly restored to base zoom on reveal. Fix requirement unchanged: vehicle and driver must render at the exact same relative scale in Hell as in Normal Land and Heaven, with no visible size shift on transition in either direction.

### 1.4 Medium — Hell background has a repeating vertical seam (new finding)

A sharp vertical division appears repeatedly at roughly the same screen position in the Hell background — consistent with a parallax background tile boundary, a background layer sized/looped incorrectly, or two background layers of mismatched width being stitched together. Check `HellEnvironment.gd`'s background/parallax layer setup for a tile-width or wrap-point mismatch; the seam should not be visible at any point during normal scrolling.

### 1.5 Medium — Thin orange line drawn directly through the vehicle (new finding)

An orange line is visibly cutting through the vehicle body during the Hell sequence. This reads as leftover debug geometry (a collision shape outline, a terrain boundary debug draw, or a `debug_collisions_hint`-style line) rather than an intentional effect. Check whether any `CanvasItem._draw()` debug-geometry call, `get_tree().debug_collisions_hint`, or similar debug-draw flag is still enabled in this build/export, and whether draw order is placing any boundary/path visualization on top of the vehicle sprite. This should not be present in any build the player sees, debug or otherwise, once shipped — if it's useful for Agy's own debugging, gate it behind an explicit flag that defaults off.

### 1.6 Verify — Landslide warning fires \~77m before the actual death

The "LANDSLIDE COLLAPSE! THE GROUND IS GIVING WAY BELOW" warning appears around 716m, but the car keeps driving normally until Game Over at approximately 793m — a 77m gap where the warning is on screen but nothing hazardous is actually happening yet. The warning text and the actual collapse/forced-slide/lava-contact trigger need to be tied to the same event, not fired independently. The warning should appear at or immediately before the ground actually gives way and control is taken — not \~77m of normal driving time earlier. Check what's firing the text (likely a distance-based signal) versus what's firing the actual `LANDSLIDE_COLLAPSE` terrain/physics trigger (likely a different distance or a collision-based trigger) and align them to the same point.

### 1.7 Verify — confirm the black screen is intentional and not a render failure

The \~2 second black screen was specified intentionally (see original Hell Transition Build Spec, Phase E). Independent review flagged it only because it currently looks indistinguishable from a rendering interruption rather than a deliberate transition beat — likely because none of the preceding landslide/slide/melt beats are visibly happening (per the original fix prompt's §4), so the black screen reads as the whole transition rather than its payoff. No change needed to the black screen's duration/mechanism itself; this should resolve once §1.3 of the original fix prompt (rebuilding the visible collapse/slide/melt beats before the black hold) is actually implemented.

## 2. What NOT to do

- Do not touch the already-approved Heaven transition (ramp/clouds/fog/landing) while fixing any of the above — none of this review flagged Heaven as broken.
- Do not work from `docs/Hill Climb V2 — Fix Guide for Agy.md` (the nitro/fuel/wheel-joint/coin doc) under this task — that is a separate, already-completed piece of work, unrelated to this list.
- Do not report any item above as fixed without pushing the real commit and naming its hash, per §0.

## 3. Verification Requirements for the Next Report

- The exact commit hash pushed to `origin/main`, confirmed against the remote, not local `HEAD`.
- Confirmation `/HILLCLAIM/` and `tools/hell_redesign/` are gone from the repo.
- The exact configured distance values for each zone boundary in `WorldCycleSchedule.gd`, plus a short recording showing the in-game distance counter crossing each boundary at the correct point.
- A recording or screenshots of: the terrain at the \~695–700m seam (now smooth), the Hell background scrolling through a full loop (no visible seam), the vehicle and driver at correct scale immediately on Hell reveal, and the vehicle with no stray debug line through it.
- Confirmation that the landslide warning text and the actual collapse/hazard trigger fire at the same point, with the distance values for both stated explicitly.
- Tested across at least a slow, mid, and fast vehicle class.
