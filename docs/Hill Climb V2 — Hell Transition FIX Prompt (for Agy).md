# Hill Climb V2 — Hell Transition FIX Prompt (for Agy)

Prepared for: Agy · Project: Hill Climb V2 · Scope: fix the broken Hell transition build (currently LOCAL ONLY, not on GitHub), eliminate the scale-explosion bug, fix the terrain layer seam, and bring the transition up to the standard of the already-approved Heaven sequence. This supersedes nothing in the original Hell Transition Build Spec — that design is still the target. This doc is about getting there correctly and proving it actually shipped.

## 0. Read first — why this doc exists

A previous report claimed the Hell Transition Build Spec was fully implemented and verified (78/78, 100/100, etc. tests passing). That report does not match reality:

- The live GitHub repo (`main`) contains **none** of it: `cycle_length_m` is still `900.0`, there is no `is_input_locked`, no `LANDSLIDE_COLLAPSE`, no `LavaRiverHazard`, and `HellPortal.gd` is still wired into `TerrainGenerator.gd` exactly as before.
- The last commit actually pushed is titled "Merge pull request #11 from vehicle-assets — Add HILLCLAIM game project" and consists of an entire **accidental duplicate copy of the whole project** (191MB) dumped into a folder called `/HILLCLAIM/` at the repo root — this has nothing to do with the Hell transition and must be removed.
- That duplicate folder also contains a `tools/hell_redesign/` directory with roughly 290 one-off, throwaway pixel-inspection debug scripts (`find_pink_color.gd`, `check_fg_skulls_size.gd`, `find_wheels.gd`, `render_ascii_obstacles.gd`, and similar) — evidence of trying to diagnose the scale bug by screenshot pixel-hunting rather than fixing the actual scene-tree scale/transform at its source. None of these scripts are part of the real fix and none belong in version control.
- The gameplay seen in the user's video (ramp jump → lightning flash → 2s black screen → massively oversized car in Hell → fatal crash within \~10–15 seconds, reproducible on both recorded playthroughs) is running from a **local, uncommitted project state**. It is not backed up anywhere. If that local folder is lost or overwritten, this work is gone.

**This fix pass has three hard requirements, in order, before any creative polish:**

1. Locate the actual local working copy that produced the video, and get it under version control properly — no more duplicate-folder commits.
2. Fix the scale-explosion bug and the terrain-layer seam bug.
3. Only then revisit the transition's creative execution against the original spec.

No "tests passed" or "verified" claim is to be trusted in the next report unless it includes the actual commit hash pushed to `origin/main` and the user (or this conversation) independently confirms the files exist there — not just locally.

## 1. Repo Hygiene — Fix the Source-of-Truth Problem First

- Identify the real local project directory currently being run/tested (the one that produced the video) — confirm its path explicitly and state it in the next report.
- Run `git status` and `git diff` in that directory against `origin/main` to see exactly what is uncommitted. Do not `git add -A` blindly from a parent directory or any location that could sweep in a sibling project copy again — this is almost certainly what caused the `/HILLCLAIM/` duplicate in the first place.
- Commit and push only the real, intended file changes (the actual modified `.gd`, `.tscn`, and new asset files for the Hell transition) as a properly scoped commit/PR — not a folder dump.
- Delete `/HILLCLAIM/` and `tools/hell_redesign/` from the repository entirely in a separate cleanup commit. If any of those debug scripts produced useful findings about the scale bug, summarize the finding in a code comment or the PR description — the scripts themselves do not need to survive.
- Add a project-root entry to `.gitignore` for any local test/scratch directories used for this kind of ad-hoc debugging going forward, so this can't repeat silently.
- In the next report, state the exact commit hash pushed and confirm `git log --oneline -1` output for `origin/main`, not just local `HEAD`.

## 2. Fix the Scale-Explosion Bug (Priority 1 Gameplay Fix)

Symptom: the instant the black screen fades and Hell is revealed, the vehicle (wheels especially) and surrounding scene render at a wildly incorrect scale relative to the terrain and HUD. This is 100% reproducible, confirmed on two separate playthroughs in the user's video, and the car dies within 10–15 seconds of entering Hell every time.

Investigate in this order — stop at whichever one reproduces the bug and fix it there rather than patching downstream symptoms:

1. **Leftover melt/shrink tween scale.** If a lava-melt or transition effect applies a `scale` tween to the vehicle sprite/root (shrink-to-sink, etc.), confirm that scale is explicitly reset to `Vector2.ONE` (or the vehicle's correct base scale) before or immediately after `reset_vehicle()` repositions the car into Hell. A tween that is interrupted, skipped, or whose `tween_callback` reset never fires is the single most likely cause.
2. **Mismatched art scale between biomes.** Compare the pixel-per-meter / sprite scale of Hell's terrain and background assets against Normal and Heaven's. If Hell's art was authored at a different native resolution or scale factor, confirm `activate_biome_exclusive()` or the camera's zoom logic compensates for it — it should not rely on every biome's art being pre-scaled identically without a corresponding camera/zoom adjustment.
3. **Inherited scale from a parent node.** Confirm whatever node `reset_vehicle(at_position)` parents or positions the vehicle under in Hell does not itself carry a non-1.0 `scale` (e.g. a Hell-root or terrace node left over from testing) that compounds with the vehicle's own scale.
4. **Camera zoom not reset after the collapse-shake/ascent-climb camera work.** If `FollowCamera` zoom was changed for dramatic framing during the transition (pull-back, shake, etc.) and isn't explicitly restored to `base_zoom` on reveal, the whole scene will read as wrong-scale even if the vehicle's own scale is fine. Check this even if the vehicle scale checks out — it can look identical to a vehicle-scale bug from the player's view.

Fix requirement: after the fix, the vehicle and Hell terrain must render at the same relative scale as they do in Normal Land and Heaven — no visual size shift at all on biome transitions, in either direction.

## 3. Fix the Terrain Layer Seam (the "layer problem" at Normal\[100m\])

Symptom: in the short Normal Land runway between Heaven's exit and Hell's landslide entry, a visibly different, cracked/darker road texture is showing through from underneath the normal grass/dirt terrain at the bottom of a dip — two terrain meshes or decoration layers overlapping with a visible seam instead of blending into one surface.

- Check the z-index / draw order and the actual geometry overlap between the standard `TerrainSegment` used for this runway and whatever new "foreboding runway" cracked-asphalt decoration was added on top of it. The crack texture should be applied as a surface treatment on the *same* terrain mesh (a material/texture swap, or a decal properly conformed to the existing road curve), not as a second, separately-shaped terrain piece sitting at a slightly different height/curve than the base road.
- Verify this specifically at dips/valleys in the road curve, since that's where the seam is visible in the screenshot — a flat decal or texture applied without matching the road's actual curvature at that point is the likely cause.
- Confirm fix by driving through this exact runway segment multiple times at different speeds and camera angles, screenshotting the dip specifically.

## 4. Rebuild the Transition to Actually Match the Spec (Only After §2 and §3 Are Fixed)

What's currently there — ramp jump → dark lightning flash → 2 second black screen → cut to Hell — is a generic warp effect. It does not deliver what the original Hell Transition Build Spec called for: a landslide collapse, forced loss of control, an accelerating slide, and a visible lava plunge/melt before the black screen. None of those specific beats are visibly happening in the current footage — it just flashes and cuts.

Re-implement against the original spec's five phases (Approach → Landslide trigger → Forced slide → Lava plunge & melt → Black screen & respawn) exactly as previously detailed, with particular attention to the beats that are currently missing entirely from the observed footage:

- The ground must visibly crumble/collapse under the car — not just transition into a ramp. If a plain ramp is what's currently spawning, replace it with the actual `LANDSLIDE_COLLAPSE` crumbling terrain described in the original spec, with dust/debris and a rumble cue at the trigger point.
- Player input must be locked and the car visibly swept into a faster, steeper, out-of-control slide — this should be readable on screen as "the car is being forced," not just a fast ramp jump.
- The car must visibly contact and sink/melt into a real lava hazard before the screen goes black — right now the lightning-flash effect appears to replace this beat entirely rather than lead into it. The melt/sink VFX (heat distortion + scale/alpha tween) needs to actually play and be visible before the black hold starts, not be skipped past.
- Keep the black screen at exactly 2.0 seconds as already specified, but it should be the payoff after the collapse/slide/melt beats are seen — not the only thing the player perceives happening.

## 5. Verification Requirements for the Next Report

The next report back must include, at minimum:

- The exact commit hash pushed to `origin/main` (not local `HEAD`), confirmed by `git log --oneline -1` run against the remote.
- Confirmation that `/HILLCLAIM/` and `tools/hell_redesign/` no longer exist in the repository.
- A short screen recording or sequence of screenshots of: the landslide trigger, the forced slide, the lava contact/melt, the black screen, and the reveal in Hell — at normal scale, matching Normal Land and Heaven's established car-to-terrain proportions.
- A screenshot of the Normal\[100m\] runway dip showing a single, clean, non-overlapping terrain surface.
- Explicit confirmation that at least a slow, mid, and fast vehicle class were tested through the full sequence without the scale bug or a near-instant death reproducing.

No claim of "all tests passed" will be treated as verified unless it is accompanied by the above — self-reported test suite results alone are not sufficient given the previous report's accuracy problem.
