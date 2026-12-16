# Endless Mode — Heaven Feathers & Hell Ash/Embers Ambient Effects

**Build spec for agy.** Companion spec to the existing Normal-land leaf-fall system. Purely visual/ambient — no gameplay, physics, or collision impact on the car. Do not touch the Normal-land leaf system, road textures/gradients, biome-transition code, or any other existing work from prior specs.

## 0. The three lands — which effect goes where

Endless Mode's cycle is `Normal(300m) → Heaven(300m) → Normal(100m) → Hell(300m) → Normal(300m)` (repeating). Each land has its own distinct ambient effect — these must never mix or bleed across land types:

- **Normal land** — already has its own leaf-fall system (spring leaves + blossom petals). **Do not change, reuse, or merge with it.** Not covered by this spec.
- **Heaven land** — this spec adds **floating feathers** (white/gold, drifting down and sideways, slower/lighter than Normal's leaves, with a faint shimmer/sparkle trail).
- **Hell land** — this spec adds **falling ash/embers** (dark ash flakes + glowing embers, some flickering/pulsing like the existing lava rim).
- The short 100m Normal runway segment gets neither effect (same as it already gets no leaves).

Build these as two separate, independent modules (e.g. `HeavenFeatherController`, `HellEmberController`) mirroring the existing `LeafFallController` pattern — not one shared "land weather" system — so each land's effect can be tuned or disabled on its own later.

## 1. Trigger rule (same shape as Normal's leaves, applied per land)

Both Heaven and Hell are 300m segments, so each follows the same timing rule as the Normal leaf system:

- Each time the player enters a Heaven segment, roll a **75% chance** (range 70–80%, expose as a named tunable, e.g. `HEAVEN_FEATHER_CHANCE`) that this instance of Heaven will have feathers.
- Each time the player enters a Hell segment, roll its own independent **75% chance** (range 70–80%, tunable `HELL_EMBER_CHANCE`) that this instance of Hell will have ash/embers.
- If a roll succeeds, the effect starts once the player has traveled **150m into that 300m segment** (the local midpoint), and continues for the **remaining 150m**, stopping cleanly at the segment boundary before the next transition (Heaven→Normal angel-break exit, or Hell→Normal rising-lava exit) begins.
- If a roll fails, that segment instance plays with no feathers/embers — just the existing ambient visuals for that land.
- Heaven's roll and Hell's roll are fully independent of each other and of Normal's leaf roll — one land having its effect active says nothing about whether the others will.
- The effect must fully clear out before the road crosses into the next biome transition's trigger zone — no feathers lingering into the Heaven-exit angel-break sequence, no embers lingering into the Hell-exit rising-lava-wave sequence.

## 2. Heaven feathers — visual design

- White/gold feathers, a small set of sprite variants (3–5) with slight random scale/rotation per instance.
- Motion: **slower and lighter** than Normal's leaves — longer hang time, more horizontal sway, gentle tumble (not a fast straight drop).
- Add a faint shimmer/sparkle trail or glint on each feather (subtle, not a bright flashy particle — should read as gentle and heavenly, consistent with Heaven's existing gold-rim/marble aesthetic).
- Spawn across at least two depth layers (some behind car/foreground scenery, some in front) so it reads as surrounding the player.
- Pool/reuse instances; despawn once below the road line or off-screen. Density should read as a gentle drift, not a snowstorm — expose spawn rate as a tunable.
- Wind: direction/strength drifts randomly over time (same noise-driven approach as Normal's leaves), affecting feathers' horizontal sway. Purely cosmetic — never touches the car/camera.

## 3. Hell ash/embers — visual design

- Dark ash flakes (small, drifting, light swaying) mixed with glowing embers (brighter, some flickering/pulsing in brightness like the existing lava-rim glow already uses).
- Purely visual — confirmed no extra interaction (no lighting the road, no camera flare triggers, no gameplay hooks). Just falling particles.
- Motion: embers can fall slightly faster/more erratically than ash (embers feel heavier/hotter; ash drifts lighter), both affected by the same randomly-drifting wind system as Heaven's feathers (independent wind instance — Hell's wind must not be tied to or copy Heaven's wind state).
- Depth layering and pooling/despawn rules same as Heaven's feathers (two depth layers, reused instances, density tunable, not overwhelming the brick/lava-rim road visuals already in place).
- Keep embers' flicker/pulse subtle and consistent with the existing lava-rim glow style so it doesn't look like a mismatched separate effect.

## 4. Non-goals / explicit constraints

- No gameplay effect whatsoever in either land (no slowdown, no collision, no score/coin interaction).
- No feathers in Hell, no ash/embers in Heaven, no leaves in either — each land's effect stays exclusive to that land.
- Neither effect active in the 100m short Normal runway, Survival mode, or Indian Roads mode.
- No audio requested for either — visual only unless a future spec asks for sound.
- Must not bleed into or overlap the Heaven-exit angel-break sequence or the Hell-exit rising-lava-wave sequence at segment boundaries.
- Must not alter existing Heaven (gold rim, marble, cloud layers) or Hell (molten lava rim, cracked brick, landslide/lava-melt sequences) visuals from prior specs — these are additive ambient layers only.

## 5. Testing checklist for agy to confirm before reporting done

- [ ] Across multiple Heaven segment instances in one run, roughly 3 out of 4 show feathers, roughly 1 out of 4 don't.
- [ ] Across multiple Hell segment instances in one run, roughly 3 out of 4 show ash/embers, roughly 1 out of 4 don't — and this roll is independent from Heaven's.
- [ ] In a triggered segment, the effect is absent for the first 150m and only begins at/after the 150m mark, for both Heaven and Hell.
- [ ] Effect stops before each segment ends — nothing visually carries into the Heaven-exit or Hell-exit transition sequences.
- [ ] Feathers never appear in Hell, ash/embers never appear in Heaven, neither appears in Normal land or the 100m runway.
- [ ] Heaven's wind and Hell's wind each drift independently over time (not a shared/copied state), and feathers visibly sway slower/lighter than Hell's ash/embers.
- [ ] Ember flicker/pulse reads as consistent with the existing lava-rim glow, not a visually mismatched effect.
- [ ] No frame-rate drop/stutter when either effect is active (pooling confirmed, not unbounded spawning).
- [ ] Car collision, scoring, and camera are unaffected in both lands — purely cosmetic confirmed by playtest.
