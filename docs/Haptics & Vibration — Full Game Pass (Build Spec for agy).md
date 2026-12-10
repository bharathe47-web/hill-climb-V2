# Haptics & Vibration — Full Game Pass

*Build spec for agy — Hill Climb V2 (bharathe47-web/hill-climb-V2)*

Checked the whole project: **there is no haptics system anywhere today** (confirmed by searching every script for vibration-related calls — the one hit that came up is just a code comment about a visual showcase animation, unrelated). This is a new system, built once and wired to every moment that already matters in the game rather than guessed at from scratch — see below for how the "where" question is answered with high confidence.

## Where the moments come from — reuse the camera's own list, don't re-derive it

`scripts/core/FollowCamera.gd` already has a complete, curated list of every significant game-feel moment in the project, as named trigger functions already called from exactly the right places (`trigger_hell_rumble`, `trigger_heaven_road_break_shake`, `trigger_lava_chase_rumble`, `trigger_landing_thud`, `trigger_heaven_ascent_climb`, `trigger_hell_collapse_shake`, `trigger_hell_fall_shake`, `trigger_hell_melt_focus`, `trigger_hell_melt_shake`, `trigger_heaven_launch_surge`, `trigger_hell_portal_slam`, `trigger_return_portal_settle`, `trigger_nitro_punch`, plus the two ambient states `set_hell_ambient_unrest` / `set_heaven_ambient_float`). Whoever built the camera system already did the work of identifying which moments deserve emphasis — use that list as the haptics map instead of hunting through gameplay code separately for "important moments." A few moments outside this list (coin pickup, run-ending death) are covered separately below.

## New system: `HapticsManager`

Add `scripts/core/HapticsManager.gd` as a small static-method helper, matching the existing style of `SaveManager.gd` (static methods, no instancing needed) rather than inventing a different pattern:

```
class_name HapticsManager

static func light() -> void:
	_pulse(20)

static func medium() -> void:
	_pulse(45)

static func heavy() -> void:
	_pulse(80)

static func _pulse(duration_ms: int) -> void:
	if not SaveManager.get_haptics_enabled():
		return
	if not OS.has_feature("mobile"):
		return
	Input.vibrate_handheld(duration_ms)
```

Treat the exact millisecond values as a starting point to tune by feel on an actual device, not a number to hit blindly — Android and iOS haptics engines feel different, so test on both if possible. Keep the three-tier (`light`/`medium`/`heavy`) shape rather than one generic `pulse()` call everywhere, so the mapping below stays readable.

## Settings: add an on/off toggle, mirroring the existing music/SFX pattern exactly

In `scripts/core/SaveManager.gd`, add `get_haptics_enabled()` / `set_haptics_enabled(value: bool)`, persisted the same way `get_music_volume()`/`set_music_volume()` already are — default to `true`.

In `scripts/core/SettingsMenuController.gd`, add a simple on/off toggle (a `CheckButton`, not a slider — haptics is binary for most players, unlike volume) following the exact same `_init_*` / `_on_*_changed` wiring already used for the music and SFX sliders. Don't change the existing sliders' code or layout logic beyond adding the new control alongside them.

## Mapping moments to intensity

**Heavy** — big, one-off impacts:

- `trigger_hell_portal_slam()` (entering Hell)
- `trigger_hell_collapse_shake()` (landslide collapse)
- `trigger_heaven_road_break_shake()` (Heaven exit sword strike) — pair this with the hit-stop/flash already specced in the Ending Polish Pass doc, if that's landed, so the vibration lands on the same frame as the visual punch
- Run-ending death (see below)

**Medium** — notable but routine beats:

- `trigger_nitro_punch()` (nitro engage)
- `trigger_heaven_launch_surge()` (Heaven entry launch)
- `trigger_landing_thud()` (hard landing)
- `trigger_return_portal_settle()` (Hell→Normal portal crossing)
- `trigger_hell_fall_shake()` (start of the Hell fall)

**Light** — small positive feedback, used sparingly so it never feels buzzy:

- Coin collection (`Coin.gd`'s `collected` signal — wire a `HapticsManager.light()` call wherever that signal is already consumed, e.g. in `Game.gd`'s coin-count update, not inside `Coin.gd` itself, so the hazard/pickup scene stays presentation-only)
- Fuel/nitro pickup collection, if those have an equivalent "collected" signal — check their scripts for the same pattern as `Coin.gd` and wire the same way

**Do NOT make these continuous** — `set_hell_ambient_unrest()` and `set_heaven_ambient_float()` and the lava-chase rumble (`trigger_lava_chase_rumble()`) are *sustained* states, not one-off impacts. Calling `Input.vibrate_handheld()` continuously or on every frame while a sustained state is active will feel like an annoying buzz and drain battery — exactly the kind of thing the project has been careful to avoid elsewhere ("without irritating the player" has come up repeatedly in this project's other specs). Instead:

- On `set_hell_ambient_unrest(true)` and the lava chase starting: fire a single `HapticsManager.light()` only once, right when the state *begins* (not repeatedly while it's active), as an "entering danger" cue.
- Do not add any vibration tied to the ongoing ambient float/unrest itself, and do not add periodic pulses during the lava chase beyond that one entry pulse — keep it to that single moment so it reads as a signal, not a nag.

**Run-ending death**: in `scripts/core/GameManager.gd`'s `finish_run(reason: String)`, add a single `HapticsManager.heavy()` call (this function already receives the reason string, e.g. `"out_of_fuel"`, `"caught_by_lava"` from the rising-lava doc — one centralized call here covers every death reason without needing to find and wire each individual death call site separately).

## Implementation guidance

- Add the haptic call *inside* each existing `FollowCamera.gd` trigger function, right alongside the camera-shake logic already there, rather than hunting down and touching every external call site across `Game.gd`/`BiomeEnvironmentHost.gd`/`TerrainGenerator.gd`. This keeps the change to one file for the whole camera-triggered list and matches how these are already thought of as paired "impact feedback" (shake + buzz together). The coin/pickup and death cases are the only ones that need touching outside `FollowCamera.gd`, for the reasons noted above.
- Guard every call through `HapticsManager`'s own enabled-check and mobile-feature-check — never call `Input.vibrate_handheld()` directly from gameplay code.
- Don't add haptics to UI button presses (menu navigation, pause, etc.) in this pass — keep scope to actual gameplay moments; that can be a separate, smaller follow-up if wanted later.

## Acceptance criteria

- Every `FollowCamera` trigger function listed above fires a matching haptic pulse at the same moment as its camera shake, at the intensity specified.
- Coin collection and death both pulse correctly.
- No continuous/looping vibration anywhere — confirm by holding the car in Hell's ambient-unrest state and during the lava chase and verifying it only buzzes once at entry, not repeatedly.
- The haptics toggle in Settings persists across app restarts (same as music/SFX already do) and actually disables every pulse above when off.
- No haptics fire on non-mobile platforms (or at least no errors/warnings if `vibrate_handheld` is called where unsupported).
- No change to the actual camera-shake timing/values, the music/SFX sliders, or any of the gameplay systems these moments are drawn from.
- No frame-rate regression.

## Report back

Confirm the exact commit hash, the final millisecond values you landed on per tier, which pickups beyond coins got wired (if any), and confirm you tested the ambient states specifically to verify they only pulse once at entry, not continuously.
