# Haptics \u2014 Trimmed Implementation (High / Mid / Low only)

*Build spec for agy \u2014 Hill Climb V2 (bharathe47-web/hill-climb-V2)*

This replaces the broader haptics draft with a deliberately smaller list \u2014 the goal is a few meaningful buzzes, not a vibration for every camera shake. Frequent moments stay light or get cut; rare, dramatic moments get the strong feedback. Confirmed in current `main`: no haptics system exists anywhere yet, so this is new.

**Assumption, state if wrong**: keeping a minimal "Low" tier for nitro/coins rather than cutting it entirely \u2014 it's written so it's trivial to delete later if it still feels like too much.

## New system: `HapticsManager`

Add `scripts/core/HapticsManager.gd` as a static-method helper, matching the style already used by `SaveManager.gd` (static methods, no instancing):

```gdscript
class_name HapticsManager

static func low() -> void:
    _pulse(15)

static func mid() -> void:
    _pulse(40)

static func high() -> void:
    _pulse(75)

static func _pulse(duration_ms: int) -> void:
    if not SaveManager.get_haptics_enabled():
        return
    if not OS.has_feature("mobile"):
        return
    Input.vibrate_handheld(duration_ms)
```

Treat these millisecond values as a starting point \u2014 tune by feel on an actual device (Android and iOS haptics feel different), not a number to hit blindly.

## Settings: on/off toggle, mirroring the existing music/SFX pattern

In `scripts/core/SaveManager.gd`, add `get_haptics_enabled()` / `set_haptics_enabled(value: bool)`, persisted the same way `get_music_volume()`/`set_music_volume()` already are. Default `true`.

In `scripts/core/SettingsMenuController.gd`, add a `CheckButton` toggle (not a slider \u2014 haptics is binary) following the same `_init_*`/`_on_*_changed` wiring already used for the music and SFX sliders. Don't touch the existing sliders.

## The trimmed moment list

**High** \u2014 rare, dramatic, roughly once-per-run or once-per-biome-cycle:
- Death, any reason \u2014 add `HapticsManager.high()` inside `scripts/core/GameManager.gd`'s `finish_run(reason: String)`. One call here covers every death reason (`"out_of_fuel"`, `"caught_by_lava"`, etc.) without hunting down each individual death call site.
- Entering Hell \u2014 inside `FollowCamera.gd`'s `trigger_hell_portal_slam()`.
- The Heaven-exit sword strike / road break \u2014 inside `trigger_heaven_road_break_shake()`.
- The Hell landslide collapse \u2014 inside `trigger_hell_collapse_shake()`.

**Mid** \u2014 happens a handful of times per run:
- Hard landing \u2014 inside `trigger_landing_thud()`.
- Crossing the Return Portal into Normal land \u2014 inside `trigger_return_portal_settle()`.

**Low** \u2014 frequent, kept as light as possible:
- Nitro engage \u2014 inside `trigger_nitro_punch()`.
- Coin collection \u2014 wire where `Coin.gd`'s `collected` signal is already consumed (e.g. in `Game.gd`'s coin-count handling), not inside `Coin.gd` itself, so the pickup scene stays presentation-only.

If after testing this still feels like too much, `Low` is the one to cut first \u2014 just remove those two call sites, the rest of the system is unaffected.

## Explicitly cut \u2014 do not add haptics for these

- The Hell ambient-unrest state (`set_hell_ambient_unrest`) and the Heaven ambient-float state (`set_heaven_ambient_float`) \u2014 these are sustained states, not one-off impacts, and already have visual/audio cues. No haptic, not even a single pulse at entry.
- The lava-chase rumble (`trigger_lava_chase_rumble`) \u2014 same reasoning, already communicated visually (camera framing fix) and audibly.
- `trigger_heaven_launch_surge()`, `trigger_hell_fall_shake()`, `trigger_hell_melt_focus()`, `trigger_hell_melt_shake()` \u2014 all cut from this trimmed pass. If any of these turn out to feel like they need a buzz after playtesting the trimmed version, that's a deliberate follow-up decision, not something to add speculatively now.
- Any UI/menu button presses.

## Implementation guidance

- Add each haptic call directly inside the relevant existing `FollowCamera.gd` trigger function, alongside the camera-shake logic already there \u2014 one file to touch for everything except death and coins.
- Every call must go through `HapticsManager`, never `Input.vibrate_handheld()` directly from gameplay code, so the enabled-check and platform-check are never bypassed.

## Acceptance criteria

- Only the eight moments listed above produce a vibration; everything in "explicitly cut" produces none.
- Death, Hell entry, the Heaven road-break strike, and the landslide collapse all feel noticeably stronger than landing/portal-crossing, which in turn feel stronger than nitro/coins.
- Holding the car in Hell's ambient-unrest state or during the lava chase produces zero vibration throughout.
- The Settings toggle persists across app restarts and fully disables every pulse when off.
- No vibration calls on non-mobile platforms, no errors/warnings there either.
- No change to any camera-shake timing/values, the music/SFX sliders, or any gameplay system these hooks sit inside.
- No frame-rate regression.

## Report back

Confirm the exact commit hash, the final millisecond values per tier, and confirm you tested that the ambient states and lava chase stay completely silent (no vibration) through a full cycle of each.
