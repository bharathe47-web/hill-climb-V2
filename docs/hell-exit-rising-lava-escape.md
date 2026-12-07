# Hell Exit Escape \u2014 Rising Lava Chase

*Build spec for agy \u2014 Hill Climb V2 (bharathe47-web/hill-climb-V2)*

This is a single, scoped new feature for the Hell exit (the Return Portal area, 1000m + 1000\u00d7k). It does not touch the Hell entry (landslide/lava-melt sequence, the Hell reverse-cap fix), the Heaven docs, or the Normal-road fix \u2014 and it must not touch the existing landslide lava hazard or its wiring at all. These are two separate `LavaRiverHazard` instances serving two completely different purposes (one is a non-lethal scripted story beat, the new one is a real death hazard) and they need to stay independent.

## Goal

In the final stretch before the Hell exit portal, a lava wave starts rising/advancing behind the car. If the player doesn't keep moving toward the portal, it catches up and kills them. If they make it through the portal into Normal land, the wave stops right around the portal's position instead of disappearing \u2014 so reversing back into Hell afterward drives straight into it and is also lethal. This should read as rush-and-relief tension, not a cheap ambush \u2014 give the player a clear warning and a fair amount of room to react.

## What already exists (verified in current `main`) \u2014 reuse this, don't rebuild it

Two pieces already do almost exactly what's needed, just not wired together for this purpose yet:

1. **`LavaRiverHazard`** (`scripts/environment/hazards/LavaRiverHazard.gd`) is a self-contained `Area2D` hazard. It already detects the vehicle entering it and emits a signal: `signal vehicle_entered_lava(hazard: LavaRiverHazard, vehicle: Node)`. There's currently exactly one instance of it, spawned in `TerrainGenerator._spawn_landslide_and_lava()` at the Hell *entry*, and its signal is wired (via `TerrainGenerator.lava_river_entered` \u2192 `BiomeEnvironmentHost._on_lava_river_entered`) to the non-lethal scripted "fall into Hell" melt sequence. **Do not touch that wiring or that instance.** This fix spawns a **second, independent** `LavaRiverHazard` instance near the Hell exit with its own signal connection, going to a genuinely lethal handler instead.
2. **Ending a run with a reason already works today**: `scripts/core/Game.gd` calls `game_manager.finish_run("out_of_fuel")` when fuel runs out, which drives the existing Game Over screen (`WoodenGameOverSkin` / `ResultsScreenController`, which already reads a reason string). Reuse this exact call for the new death, with its own reason string (e.g. `game_manager.finish_run(\"caught_by_lava\")`), rather than building a new game-over flow.

Also reuse the existing per-cycle trigger-area pattern already used for the landslide lip (`lip_trigger`, an `Area2D` with `body_entered` that fires once per cycle) \u2014 same shape, new location.

## Implementation

### 1. Trigger point and spawn

In `TerrainGenerator.gd`'s Hell section of `_update_recurring_900m_generation()` (section \"4. Hell Playable Section\", before section \"5. Return Portal\"), add a new per-cycle guard dictionary (e.g. `_spawned_hell_exit_lava_cycles`, same pattern as `_spawned_landslide_cycles`). When the car is approaching `hell_return_x` for a given `cycle_idx` and hasn't triggered this yet:

- Spawn a trigger `Area2D` (same construction as the landslide's `lip_trigger`) at roughly `hell_return_x - HELL_EXIT_LAVA_WARN_DISTANCE` (start with something like `4000.0` px / 40m as a first guess \u2014 tune this in actual playtesting so a normally-paced player always has room to escape without feeling rushed).
- On that trigger firing, spawn a new `LavaRiverHazardClass` instance (same `lava_river_hazard_scene.instantiate()` pattern used at the entry), positioned at the trigger point, and start it advancing.

### 2. The advancing wave

The new hazard instance needs to move forward (increase its `global_position.x`) over time once triggered, rather than sitting still like the entry instance does. Add a simple per-frame or tweened advance (e.g. in a small new script extending the existing hazard, or driven from `TerrainGenerator`'s `_process`) at a tuned speed:

- Must be clearly **slower than a normally-driving player's forward speed**, so playing normally always outruns it.
- Must be **faster than standing still**, so idling or reversing lets it catch up.
- There's no single hardcoded \"player speed\" constant to copy a number from \u2014 tune this empirically against actual test drives rather than guessing a number up front.
- Once the wave's leading edge reaches roughly `hell_return_x` (the portal's position), **stop advancing** \u2014 don't despawn it, don't let it keep going into Normal land. It should just sit there from then on, becoming the natural \"can't reverse back into Hell\" hazard.

### 3. Wiring the death (separate from the existing lava signal)

Add a new signal on `TerrainGenerator.gd`, e.g. `signal lethal_lava_entered(hazard: LavaRiverHazardClass, vehicle: Node, cycle_idx: int)`, emitted from this new instance's `vehicle_entered_lava` connection \u2014 mirroring the existing `lava_river_entered` pattern exactly, but as its own separate signal so it can never be confused with or accidentally routed through the entry instance's non-lethal handler.

In `core/Game.gd`, connect directly to this new signal (the same way `Game.gd` already connects directly to `terrain_generator`'s `biome_changed` signal \u2014 follow that existing pattern rather than routing it through `BiomeEnvironmentHost`, which has no access to `game_manager` today). On the signal firing, call `game_manager.finish_run(\"caught_by_lava\")`.

### 4. Warning / fairness cues

Before the wave becomes genuinely dangerous, give a clear, distinct warning so this never feels like an ambush:

- A camera rumble distinct from the existing Hell-collapse shake and the Heaven-exit break shake \u2014 add a new `FollowCamera` method (e.g. `trigger_lava_chase_rumble()`) rather than reusing either of those, since this is a sustained warning, not a one-off impact.
- Some visual tell that the wave is rising/approaching (glow, rumble on the hazard sprite itself, or a screen-edge pulse) starting right when the trigger fires, so the player has a clear \"go now\" signal before it's actually close enough to matter.
- Keep the warning distance (step 1) generous enough in testing that a player driving at a normal pace never feels like they barely made it by luck.

### 5. Cleanup

Add the new hazard instance to `active_hazards` (same as the entry instance) so it's tracked and cleaned up the same way existing hazards are across cycles and on run reset. Make sure a new instance spawns fresh for each cycle (`cycle_idx`) independently \u2014 a stopped wave from cycle 0 should not persist or interfere with cycle 1's fresh encounter.

## Acceptance criteria

- Approaching the Hell exit, the lava wave visibly starts rising/advancing with a clear warning cue before it's dangerous.
- Driving at a normal forward pace always clears the portal safely.
- Idling or reversing in the warning zone lets the wave catch up and ends the run via `finish_run(\"caught_by_lava\")`, showing the existing Game Over screen correctly.
- After successfully crossing into Normal land, the wave has stopped at/near the portal rather than disappearing \u2014 reversing back into it is lethal the same way.
- The existing Hell-entry landslide lava instance, its signal wiring, and its non-lethal melt sequence are completely unaffected \u2014 verify by replaying the entry sequence and confirming nothing changed there.
- Works independently across multiple cycles (`cycle_idx` 0, 1, 2\u2026) \u2014 each cycle gets its own fresh trigger and wave.
- No frame-rate regression.

## Report back

Confirm the exact commit hash pushed to `main`, the final warning distance and wave-advance speed you landed on (and how you tuned them), and confirm you tested both outcomes \u2014 escaping safely at a normal pace, and dying both from idling in the warning zone and from reversing into the stopped wave after crossing.
