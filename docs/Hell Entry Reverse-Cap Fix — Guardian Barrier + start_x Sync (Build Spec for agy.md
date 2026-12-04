# Hell Entry Reverse-Cap Fix — Guardian Barrier + start\_x Sync Bug

*Build spec for agy — Hill Climb V2 (bharathe47-web/hill-climb-V2)*

This is a single, scoped fix for the Hell-entry reverse issue only. It depends on the Heaven guardian-barrier doc already sent (same `spawn_edge_guardian()` helper and the same `edge_guard_reverse_scale` field on the vehicle) — implement that one first if it hasn't landed yet, then reuse its primitives here instead of writing a second, divergent system. Do not touch the lava-melt fix, the Normal\[100m\] runway seam, or anything in the Heaven doc beyond calling its shared helper.

## Problem

Near the start of Hell (right after the lava-melt/black-hold sequence teleports the car onto the Hell terrace), reversing hits an abrupt "cap" — the ground visibly ends and there's nothing good stopping the car from going past it. A flat hard stop alone isn't acceptable (it just trades "falls forever" for "slams into a wall"), same as the Heaven case.

## Root cause (verified in current `main`) — two separate bugs stacking

**Bug A — no ground behind the Hell landing terrace.** In `scripts/terrain/TerrainGenerator.gd`, the landslide/lava transition skips terrain the same way the Heaven launch does:

```
const LANDSLIDE_HELL_GAP_END: float = 2500.0 # Hell terrain terrace starts at +25m past collapse lip
...
var hell_terrace_x: float = landslide_start_x + LANDSLIDE_HELL_GAP_END
next_attach_point = Vector2(hell_terrace_x, 420.0)
...
_hell_spawn_points[cycle_idx] = Vector2(hell_terrace_x + 250.0, 420.0)
```

Terrain only generates forward from `hell_terrace_x`. The vehicle actually spawns \~250px (2.5m) past that point (`get_hell_entry_spawn_point`), so there's barely any runway before the collision simply ends — that edge is the visible "cap" in the screenshot.

**Bug B — the existing reverse safety net never engages here.** `scripts/core/Game.gd` already has a distance-based reverse guard:

```
var dist_meters: float = maxf(0.0, (vehicle.global_position.x - start_x) / 100.0)
...
vehicle.is_reverse_blocked = dist_meters < 10.0
```

`start_x` is only ever set in `_setup_vehicle()` (run start) and in the hard-landed reset path (`PHASE 6` in `Game.gd`). It is **not** updated when `BiomeEnvironmentHost._commit_hell_biome_swap()` calls `veh.reset_vehicle(hell_spawn_pos)` to teleport the car onto the Hell terrace. So at the moment the car lands in Hell, `start_x` is still wherever the run (or last hard-landed reset) began — near 0, or wherever the last Normal-biome respawn was — while `vehicle.global_position.x` is now \~72,750 + 100,000×cycle. `dist_meters` comes out huge, `dist_meters < 10.0` is false, and `is_reverse_blocked` is never set `true` for the Hell entry. The one safety net that already exists in this game for exactly this situation is silently skipped here.

## Fix overview

Three parts:

1. Fix the `start_x` sync bug in `Game.gd` so the existing reverse-guard actually engages on the Hell teleport (cheap, low-risk, and fixes the same class of gap for any future mid-run teleport too).
2. Reuse the Heaven doc's `spawn_edge_guardian()` helper to place a themed, solid barrier at the back edge of the Hell terrace, with a matching short safety apron of real ground behind it.
3. Reuse the Heaven doc's `edge_guard_reverse_scale` taper so the car coasts to a stop at the barrier instead of hitting a hard cap — do not introduce a second taper mechanism.

## Implementation

### 1. Fix `start_x` sync (Game.gd)

Wherever `BiomeEnvironmentHost` teleports the vehicle mid-run (currently just the Hell entry in `_commit_hell_biome_swap()`, but check for any other `reset_vehicle()` call sites too), `Game.gd`'s `start_x` needs to be updated to match, the same way it already is in the `PHASE 6` hard-landed reset:

```
start_x = hell_spawn_pos.x
if "is_reverse_blocked" in vehicle:
    vehicle.is_reverse_blocked = true
```

Simplest approach: have `BiomeEnvironmentHost` emit a signal (or call a new small public method on `Game.gd`, e.g. `notify_vehicle_teleported(new_x: float)`) right after `reset_vehicle(hell_spawn_pos)` in `_commit_hell_biome_swap()`, and have `Game.gd` update `start_x` and `is_reverse_blocked` from that. Don't just reach into `Game.gd`'s private state from `BiomeEnvironmentHost` — keep it a clean call/signal.

Verify this doesn't change behavior anywhere else: the only effect should be that the existing 10m reverse-protection window now actually applies right after the Hell teleport, same as it already does after a hard-landed reset.

### 2. Guardian barrier at the Hell terrace's back edge

Using the `spawn_edge_guardian()` helper added for the Heaven fix, add a second call site in `_spawn_landslide_and_lava()` right after:

```
next_attach_point = Vector2(hell_terrace_x, 420.0)
```

Spawn the guardian at `hell_terrace_x` (facing back toward the chasm/lava the player just fell from), plus the same short flat safety apron of real ground behind it that the helper already adds for Heaven — this should fall out of reusing the shared helper rather than writing bespoke logic here.

Art direction: this should read as Hell-appropriate, not a copy-pasted angel — collapsed rockslide rubble, a chained demon gate, or a similar obstruction that fits the horned-skull-banner/chain imagery already present in the Hell environment art. If final art isn't ready, use a placeholder blocker shape (same policy as the Heaven doc) and flag it in your report — don't delay the collision fix for art.

Must work for every Hell cycle (`cycle_idx`), not just the first, using the same per-cycle spawn-guard dictionary pattern already used elsewhere in this file (e.g. `_spawned_landslide_cycles`).

### 3. Reverse taper

Reuse `edge_guard_reverse_scale` and the taper-zone `Area2D` pattern from the Heaven fix as-is — attach the same taper zone to this guardian instance. Do not add a second field or a separate lerp implementation; if the Heaven zone script is generic enough, this should just be another instance of it with Hell-flavored visuals.

## Acceptance criteria

- After the Hell teleport, the existing 10m reverse-protection window now actually engages (verify with a debug print or breakpoint that `is_reverse_blocked` goes `true` immediately after `_commit_hell_biome_swap()`, not stuck `false`).
- From a standstill on the Hell terrace, holding reverse: the car decelerates smoothly via the taper zone and stops at the guardian — it never falls into the void, and the stop doesn't feel like an instant wall.
- No visible void/gap behind the guardian from any camera angle reachable during normal play, matching the Heaven fix's standard.
- Works identically across multiple Hell cycles (`cycle_idx` 0, 1, 2…).
- No change to: the Heaven guardian itself, the lava-melt VFX/timing, `HELL_BLACK_HOLD_DURATION`, the Normal\[100m\] runway seam, or any other `reset_vehicle()` / reverse-protection behavior outside the Hell-teleport path specifically touched here.
- No frame-rate regression.

## Report back

Confirm the exact commit hash pushed to `main`, confirm you verified the `start_x`/`is_reverse_blocked` fix with an actual check (not just "should work"), and confirm you reused the Heaven doc's `spawn_edge_guardian()` / `edge_guard_reverse_scale` rather than writing parallel logic — state explicitly if the Heaven fix wasn't in `main` yet when you did this one, since the order matters.
