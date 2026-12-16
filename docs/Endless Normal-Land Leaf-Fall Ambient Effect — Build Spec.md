# Endless Mode — Normal Land Spring Leaf-Fall Ambient Effect

**Build spec for agy.** Purely visual/ambient — no gameplay, physics, or collision impact on the car. Do not touch Heaven, Hell, biome-transition code, road textures/gradients, or any existing Normal-land terrain work from prior specs.

## 1. Where this applies

- Endless Mode only.
- Normal land only, and specifically only the **long 300m Normal segments** in the cycle `Normal(300m) → Heaven(300m) → Normal(100m) → Hell(300m) → Normal(300m)` (repeating).
- The **short 100m Normal segment** (the runway between Heaven and Hell) is explicitly excluded — never trigger leaf-fall there.
- Never active in Heaven or Hell.

## 2. Trigger rule

- Each time the player enters a 300m Normal segment, roll a **75% chance** (acceptable range 70–80%, pick one constant and expose it as a named tunable, e.g. `LEAF_FALL_CHANCE`) that this particular instance of the segment will have leaf-fall.
- If the roll succeeds, leaf-fall does **not** start at the beginning of the segment. It starts once the player has traveled **150m into that 300m segment** (i.e., at the segment's local midpoint), and continues for the **remaining 150m** of that segment, stopping cleanly at the segment boundary before any Heaven/Hell transition begins.
- If the roll fails, that segment instance plays with no leaves at all — normal ambient only.
- This roll is independent each time a 300m Normal segment is entered (so across a full Endless run, some Normal(300m) stretches have leaves, some don't, roughly 3-in-4).
- Leaf-fall must fully stop/clear out before the road crosses into Heaven's launch ramp or Hell's landslide trigger zone — no leaves should visually persist into those transition sequences.

## 3. Leaf visuals

- Theme: **spring**, not autumn. Mix of:
  - Fresh green leaves (small, simple leaf shapes)
  - Pink/white blossom petals (smaller, lighter, more delicate motion than the leaves)
- Use a small set of leaf/petal sprite variants (recommend 3–5 total between the two types) with slight random scale and rotation per instance to avoid an obviously repeating pattern.
- Leaves/petals should rotate and tumble gently as they fall, not just translate straight down — petals should feel lighter/floatier than leaves (slower fall speed, more horizontal sway).
- Spawn from above the visible camera area and despawn once below the road line or off the side of the screen — pool/reuse instances rather than spawning unbounded particles, since this needs to run continuously whenever active without a performance hit.
- Depth: spawn leaves across at least two depth layers (some slightly behind the car/foreground scenery, some in front) so the effect reads as surrounding the player rather than a flat overlay.
- Density should read as a gentle, pleasant spring flurry — not a blizzard obscuring the road or the car. Expose leaf spawn rate as a tunable.

## 4. Wind behavior

- Wind is **not fixed** — both direction and strength should drift randomly over time while leaf-fall is active (e.g. driven by a slowly-varying noise function, not instant random jumps), so the push on the leaves feels organic rather than mechanical.
- Wind affects horizontal drift/sway of falling leaves and petals (petals should be more sensitive to wind than leaves, per their lighter feel).
- Wind is purely cosmetic: it must not affect the car, camera, or any other gameplay system — scope it entirely to the leaf-fall particle/sprite system.

## 5. Technical implementation notes

- Hook into whatever system already tracks current biome/segment type and in-segment distance for the Normal/Heaven/Hell cycle (the same logic driving the existing biome cycling) to detect: (a) current segment is Normal, (b) current segment's total length is 300m (to exclude the 100m runway), and (c) distance traveled within this segment instance.
- Do the 75% roll once per segment-entry event, store the result for that segment instance, and only evaluate the 150m-in start condition if that roll succeeded.
- Keep this as a self-contained ambient effect module (e.g. a LeafFallController/EmitterSystem) rather than scattering spawn logic into existing biome-transition scripts — this makes it easy to disable or tune independently later.
- Must not alter Normal-land road textures, colors, or geometry from prior specs (thickness/gradient work, foreboding-runway fix, etc.) — this is a layer rendered above/around the scene, not a terrain change.

## 6. Non-goals / explicit constraints

- No gameplay effect whatsoever (no slowdown, no collision, no score/coin interaction).
- No leaves/wind in Heaven, Hell, the 100m short Normal segment, Survival mode, or Indian Roads mode.
- No leaf-fall audio requested — visual only unless a future spec asks for sound.
- Do not let leaf-fall visuals bleed into or overlap the Heaven ramp-launch or Hell landslide trigger zones at segment boundaries.

## 7. Testing checklist for agy to confirm before reporting done

- [ ] Across multiple consecutive 300m Normal segments in one Endless run, roughly 3 out of 4 have leaf-fall, roughly 1 out of 4 doesn't (confirms the 75% roll is actually wired up, not always-on or always-off).
- [ ] In a segment where it triggers, leaves are absent for the first 150m and only begin at/after the 150m mark.
- [ ] Leaf-fall stops before the 300m segment ends — nothing visually carries into the Heaven ramp or Hell landslide.
- [ ] The short 100m Normal runway segment never shows leaf-fall, under any roll.
- [ ] Wind direction/strength visibly changes over the course of a single leaf-fall window (not constant), and petals visibly drift more than leaves.
- [ ] No frame-rate drop/stutter when leaf-fall is active (pooling confirmed, not unbounded spawning).
- [ ] Car collision, scoring, and camera are unaffected — purely cosmetic confirmed by playtest.
