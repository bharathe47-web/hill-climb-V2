# AGY Implementation Specification — Death-Only Haptics Across All Game Modes

**Project:** Hill-Climb V2  
**Active project path:** `/home/daniel/hill-climb-V2`  
**Engine:** Godot (AGY must verify the exact project/engine version before editing)  
**Priority:** High  
**Implementation scope:** Handheld vibration / haptic feedback only  
**Status:** Ready for AGY to inspect, implement, test, and report

---

## 1. Objective

Implement one restrained, reliable handheld vibration when the player reaches a genuine fatal/death state, consistently across every playable game mode.

The player must **not** feel vibration during ordinary gameplay. Vibration is reserved for the moment the run ends because the player has died.

The project appears to already have a haptics implementation used by Endless mode. AGY must verify this in the source and reuse the existing `HapticsManager` and its established API. Do not create a second manager, duplicate vibration code, or introduce a new haptics framework.

### The required player experience

- During normal play: **no handheld vibration**.
- On a normal collision that does not kill the player: **no handheld vibration**.
- When a shield absorbs a hit: **no handheld vibration**.
- On obstacle contact, landing, suspension movement, wheel contact, pickup, coin collection, fuel pickup, nitro pickup, or other collectibles: **no handheld vibration**.
- On camera shake, screen shake, visual damage, particles, or impact sound alone: **no handheld vibration**.
- On a genuine fatal event that ends the run: **one short, restrained vibration**.
- When the game-over/results panel appears after that death: **no additional vibration**.
- On pause, resume, restart, scene load, menu navigation, or successful completion: **no handheld vibration**.

This is a deliberate death-only policy. Do not add vibration tiers for minor/medium/major collisions. Do not add continuous, repeating, or sustained vibration during a run.

---

## 2. Known project context — verify before changing code

The following are the known findings supplied during the project review. They are starting points, not permission to assume the source has not changed:

| Mode | Previously reported camera feedback | Previously reported haptics |
|---|---|---|
| Endless | Existing impact camera-trauma coverage | Existing haptics integration reported |
| Indian Roads | Crash camera trauma exists (`add_trauma(0.7)` was reported) | No haptics integration was reported |
| Survival | No camera-trauma calls were reported | No haptics integration was reported |

Survival has a separate `finish_run()` and `game_over_panel` flow, rather than using the same shared `GameManager` / `ResultsScreenController` path as some other modes. AGY must inspect the actual current implementation and locate the authoritative death/terminal transition in each mode.

A previous review also identified an exported `spawn_interval` value in `SurvivalController.gd` that appeared to be declared but unused, while actual timing used `base_spawn_interval` / `min_spawn_interval`. This is **not part of the haptics task**. Do not modify or delete it in this change unless an independent, directly relevant dependency is discovered. Report it separately instead.

---

## 3. Mandatory source audit before implementation

Before editing, inspect the active project at `/home/daniel/hill-climb-V2`. Do not use an older project path or make assumptions from old reports.

### 3.1 Identify every playable mode

Search the project for mode registration, mode-selection/menu logic, scene paths, mode controllers, and game-start transitions. Build a complete inventory of every playable mode—not just the three modes named above.

At minimum, verify these known modes if they still exist:

- Endless
- Indian Roads
- Survival

For every discovered mode, record:

1. Main scene and controller script.
2. How a run starts and how its state is reset.
3. The exact function/signal/condition that commits a fatal death.
4. Whether death uses a shared game manager or a mode-specific `finish_run()` / game-over path.
5. Whether a haptics call already exists and where it is invoked.
6. Whether the same death can be reported by more than one callback.
7. Whether a success/end-of-level path shares the same generic `finish_run()` function.

### 3.2 Audit all existing vibration entry points

Search the full project for, at minimum, the following names/terms and equivalent wrappers:

- `HapticsManager`
- `haptics`
- `vibrate_handheld`
- `vibrate`
- `handheld`
- `play_haptic`
- `play_vibration`
- any Android plugin/native bridge used for vibration

Inspect the manager's implementation, autoload registration, public method signatures, settings integration, and every caller.

Create an inventory of all current vibration call sites. Classify each as:

- genuine player death;
- non-fatal gameplay feedback;
- UI/menu feedback;
- duplicate/dead/unreachable call;
- unknown (must investigate).

Do not rely only on filenames or comments. Follow the call chain to the real event.

### 3.3 Verify engine and export configuration

Inspect `project.godot`, project configuration, Android export presets, and any platform-specific project settings. Determine the exact Godot version used by the project/build workflow.

Check whether Android's `VIBRATE` permission is already enabled. Do not remove, reset, or modify unrelated permissions. If it is missing, add only the required permission through the project's existing export-preset workflow and report the exact change.

Godot's handheld API is version-dependent. For relevant Godot 4 versions, `Input.vibrate_handheld()` is implemented on Android, iOS, and Web; Android requires the `VIBRATE` export permission. Some versions expose an amplitude argument and earlier versions may expose only duration. AGY must use the method signature supported by this project version. Since an existing manager reportedly exists, prefer its already-working implementation and do not replace it without a demonstrated reason.

Reference: https://docs.godotengine.org/en/stable/classes/class_input.html#class-input-method-vibrate-handheld

---

## 4. Required architecture

### 4.1 One authority for device vibration

`HapticsManager` must remain the single authority responsible for handheld vibration.

Mode controllers must never call `Input.vibrate_handheld()` or a native Android vibration API directly if the manager already provides a wrapper. There must be one consistent route:

```text
Authoritative fatal/death event in a mode controller
                    |
                    v
         Existing HapticsManager
                    |
                    v
       Check enabled/platform support
                    |
                    v
      Per-run duplicate/death guard
                    |
                    v
        One restrained short pulse
```

The actual method name must follow the existing manager's API. Do not invent a new parallel singleton or rename existing public APIs without a compelling compatibility reason.

### 4.2 One central death-only entry point

If the existing manager already provides a death/crash method, inspect and reuse it. If it does not, add one small, clearly named public method to the existing manager, for example `play_death_haptic()` or an equivalent project-consistent name.

That entry point must:

1. Return immediately when the player's haptics setting is disabled.
2. Return safely on platforms where handheld vibration is unsupported.
3. Prevent the same run from triggering more than once.
4. Trigger only the approved short death pulse.
5. Never start a loop, repeat timer, long vibration, or multi-second pattern.
6. Avoid errors if the manager is unavailable during a scene transition or shutdown.

If the current `HapticsManager` already has a safe enable/disable preference, use it. If no player-facing preference exists, add only a simple **Haptics: On/Off** setting in the existing settings UI and persist it using the project's established settings mechanism. Do not introduce an intensity slider or a new settings framework for this single fixed death pulse. Default behavior should follow the project's established settings convention; if no convention exists, default to enabled but make it easy to disable.

### 4.3 Exactly-once protection

A fatal collision can be detected by physics callbacks, health/death logic, `finish_run()`, and game-over UI logic close together. Only one of those points should be the vibration owner.

Use two complementary safeguards:

- **Authoritative state guard:** only call the manager after the mode has accepted the transition from active play to a terminal death state. If the mode is already dead/game-over/finished, do not call again.
- **Manager-level duplicate guard:** record that the death pulse has been issued for the current run/session and ignore repeated calls until a genuinely new run is initialized.

Reset the per-run guard only at the correct new-run/start-round initialization point. Do not reset it when the results panel opens, the scene redraws, or the player retries a UI animation.

Where modes have a run/session ID, use it if it fits the existing architecture. Otherwise use the manager's existing reset lifecycle. Keep the implementation simple and consistent with the current codebase.

### 4.4 Do not couple camera shake to vibration

Camera trauma and handheld vibration are separate systems.

- Preserve existing camera shake/trauma behavior unless the user separately requests a camera change.
- Do not create camera shake just to trigger vibration.
- Do not disable camera shake because handheld vibration is disabled.
- Do not use camera-trauma values as a proxy for deciding whether to vibrate.
- Do not add collision haptics merely because a mode already has collision camera shake.

The requested change is about handheld vibration timing and coverage, not redesigning the camera feedback system.

---

## 5. Exact event policy

Use this policy for every mode discovered in the source audit.

| Event | Handheld vibration allowed? | Required behavior |
|---|---:|---|
| Normal driving / movement | No | No device call |
| Acceleration / braking / touch controls | No | No device call |
| Jump / airborne state | No | No device call |
| Normal landing | No | No device call |
| Minor collision | No | No device call |
| Major but non-fatal collision | No | No device call |
| Vehicle takes damage but survives | No | No device call |
| Shield absorbs a hit | No | No device call |
| Obstacle hit without death | No | No device call |
| Pickup / coin / fuel / nitro / collectible | No | No device call |
| Near miss / warning / low fuel | No | No device call |
| Camera trauma / screen shake | No | No device call |
| Pause / resume | No | No device call |
| Restart / retry / new run | No | Reset the per-run guard; do not vibrate |
| Menu / mode selection / loading | No | No device call |
| Successful level or run completion | No | No device call |
| Results or game-over panel `_ready()` | No | Never vibrate from UI presentation |
| Genuine fatal player death | **Yes** | Exactly one short pulse |
| Repeated death callbacks for the same run | No additional pulse | Duplicate must be ignored |

### Important definition of death

“Death” means the mode has authoritatively entered its fatal, failed, run-ending state because the player is dead. Do not infer death from every generic `finish_run()` call if that function can also represent success, timeout, fuel depletion, abandonment, or another non-death outcome.

For each mode, inspect what its terminal reasons mean. If a generic run-ending function has separate success and failure reasons, trigger the pulse only for the fatal/death branch. If the game's design treats a particular failure condition as player death, follow that existing semantic and document it in the report. Do not invent new gameplay rules.

---

## 6. Vibration feel and intensity limits

The requested feedback is a single death notification, not an aggressive crash simulation.

### Recommended starting profile

- One pulse only.
- Target duration: approximately **90–120 ms**.
- If the project's Godot version and current manager support amplitude control, start conservatively around **0.45–0.55** (normalized amplitude), then verify on a real device.
- If amplitude control is unavailable, use the supported duration-only method and do not add an Android-specific plugin just to force amplitude control.
- Never use a sustained vibration, repeating loop, rapidly repeating pulses, or a long “buzz” pattern.
- Do not retrigger the death pulse when the game-over panel appears or during the death animation.

These values are initial tuning targets, not guaranteed physical intensities. Android devices have different vibration motors and firmware behavior. The exact physical strength cannot be made identical across all devices.

If the current Endless implementation already has a suitable, tested death pattern, prefer that established profile over introducing a new one. If its current pattern is long, repeated, or too strong, reduce it to the single restrained death pulse above.

---

## 7. Mode-by-mode implementation requirements

AGY must first confirm the actual scene/controller names. The names below are known from previous review notes but may have changed.

### 7.1 Endless mode

1. Locate the existing Endless haptics integration and the exact manager method it calls.
2. Identify every Endless vibration trigger, including any small/medium/large impact, shield, pickup, landing, or death triggers.
3. Apply the global death-only policy: only the authoritative fatal/death transition may invoke handheld vibration.
4. Remove or disable non-death vibration call sites while preserving their existing sound, visual effects, collision behavior, and camera shake.
5. Preserve the existing manager and any working settings/persistence. Do not build a new haptics implementation just for Endless.
6. Confirm that death triggers once and the game-over/results UI does not trigger again.
7. Confirm a new run resets the exactly-once state.

### 7.2 Indian Roads mode

1. Locate the Indian Roads mode controller and its true fatal/crash state transition.
2. Preserve the existing camera crash trauma call (previously reported as `add_trauma(0.7)`) unless source inspection demonstrates that the code has changed or is incorrect. Do not alter its value as part of this task.
3. Add one call to the existing central `HapticsManager` death entry point at the authoritative fatal/death transition.
4. Do not add vibration to ordinary traffic contact, obstacle contact, non-fatal collision, or visual impact events.
5. Guard against duplicate calls from both crash detection and results/game-over UI.

### 7.3 Survival mode

1. Inspect `SurvivalController.gd`, its separate `finish_run()` implementation, death/health logic, and `game_over_panel` flow.
2. Identify the precise point at which Survival accepts a genuine fatal death and changes from active play to terminal game-over state.
3. Add one call to the existing central `HapticsManager` death entry point at that point only.
4. Do not place the vibration call in `game_over_panel._ready()`, panel animation code, repeated physics processing, obstacle overlap callbacks that can fire multiple times, or generic UI code.
5. If the shield absorbs an obstacle hit and Survival continues, do not vibrate.
6. If the player receives non-fatal damage and continues, do not vibrate.
7. If the player dies, produce exactly one short pulse.
8. Ensure restarting Survival resets the once-per-run guard without vibrating during restart.

### 7.4 Every other discovered mode

For every additional playable mode found during the audit:

1. Locate its authoritative fatal/death transition.
2. Reuse the same `HapticsManager` entry point.
3. Trigger exactly once on true death only.
4. Keep non-fatal events vibration-free.
5. Do not duplicate the manager or its low-level device call.
6. Add the mode to the final audit and test report.

Do not claim all modes are covered until each discovered playable mode is accounted for.

---

## 8. Platform and settings safety

### Android

- Verify the Android export preset includes the `VIBRATE` permission.
- Add it only if missing and through the existing Godot export configuration.
- Do not change package identifiers, signing, target SDK, minimum SDK, orientation, or unrelated Android permissions.
- Build/install the debug APK and test on a physical Android device where possible.

### iOS / Web / Desktop

- Use the project's existing platform-compatible Godot API.
- Unsupported platforms must safely do nothing; they must not produce script errors.
- Web support varies by browser. Do not claim the effect is guaranteed on all mobile browsers.
- Desktop should not attempt handheld vibration.

### Player preference

- Respect the existing haptics/vibration setting if present.
- If no setting exists, add only a basic On/Off toggle using the existing settings architecture.
- When Off, death still ends the run normally; only the device vibration is skipped.
- Camera shake, audio, death animation, and game-over UI must continue working when vibration is Off.
- Do not use system vibration as a required gameplay signal; the game must remain fully playable with vibration disabled or unsupported.

Godot documentation notes that handheld vibration may be suppressed by device-level vibration settings or Do Not Disturb settings. Treat this as a normal platform limitation, not a game crash or test failure.

---

## 9. Performance and implementation constraints

- No `_process()` or `_physics_process()` polling for haptics.
- No timers or loops that repeatedly vibrate.
- No per-frame allocations or scene nodes for vibration.
- No new Android plugin/native bridge if the existing Godot API and manager already work.
- No duplicate `HapticsManager` autoloads.
- No new camera shake implementation.
- No gameplay physics, damage, shield, spawn, collision, scoring, fuel, nitro, or progression changes.
- No redesign of death/game-over UI.
- No broad refactor of mode controllers.
- Keep changes small, targeted, and compatible with existing project conventions.
- Do not change unrelated assets, scenes, project settings, input controls, or rendering.

---

## 10. Testing requirements

Run the project's existing test and validation workflow. Discover the real commands from project files/CI; do not guess command names. At minimum, perform the following checks.

### 10.1 Static/source verification

- Search the repository again for all handheld vibration calls after implementation.
- Verify all low-level handheld vibration calls are inside the central manager only (unless the audit proves an existing platform adapter is required and documents it).
- Verify every call to the manager's death method originates only from an authoritative death branch.
- Verify no vibration call remains in collision, shield, pickup, landing, continuous gameplay, game-over UI, pause, restart, or menu code.
- Verify all modes found in the inventory are listed and accounted for.
- Check that the new-run reset clears the once-per-run guard exactly once.
- Check that successful run completion does not produce a death pulse.

### 10.2 Functional scenario matrix

| Test scenario | Expected vibration |
|---|---|
| Start a new run | None |
| Drive/accelerate for an extended period | None |
| Jump and land repeatedly | None |
| Hit several non-fatal obstacles | None |
| Shield absorbs a hit | None |
| Collect coins/fuel/nitro | None |
| Receive non-fatal damage | None |
| Trigger one fatal death | One short pulse |
| Cause multiple death callbacks in the same frame/run | Still one pulse total |
| Game-over panel opens | No extra pulse |
| Death animation continues | No extra pulse |
| Restart after death | None during restart; next run can trigger once on its own death |
| Complete a mode successfully | None |
| Pause and resume | None |
| Haptics setting Off, then die | None |
| Haptics setting On, then die | One short pulse |
| Run on unsupported desktop target | No error and no handheld vibration |

Repeat the relevant scenarios for every playable mode, not just Endless.

### 10.3 Physical-device comfort check

On a physical Android device:

1. Confirm one fatal event produces one noticeable but brief pulse.
2. Confirm the pulse is not harsh, prolonged, or repeated.
3. Confirm ordinary gameplay produces no vibration at all.
4. Confirm the Off setting suppresses it.
5. Confirm the game remains stable if the operating system suppresses vibration.

Do not use only the editor/desktop as proof that Android vibration works.

---

## 11. Acceptance criteria — implementation is complete only when all pass

- [ ] AGY identifies every playable mode from the current project.
- [ ] Existing `HapticsManager` has been reused; no duplicate manager/system exists.
- [ ] Only a genuine fatal/death event may cause handheld vibration.
- [ ] Endless follows the death-only policy; no non-fatal vibration remains.
- [ ] Indian Roads triggers one pulse on fatal death and none during non-fatal gameplay.
- [ ] Survival triggers one pulse on fatal death despite its separate `finish_run()` / game-over flow.
- [ ] Every other discovered mode follows the same policy.
- [ ] The death pulse can trigger at most once per run.
- [ ] Opening the game-over/results UI never triggers a second pulse.
- [ ] A new run resets the guard correctly.
- [ ] Successful completion, pause, restart, menus, pickups, shields, collisions, and landings do not vibrate.
- [ ] Existing camera shake and other non-haptic feedback remain unchanged.
- [ ] Existing haptics enable/disable setting is respected, or a minimal On/Off toggle has been integrated into the current settings system.
- [ ] Android `VIBRATE` permission is verified and added only if missing.
- [ ] Existing automated tests and project validation pass.
- [ ] A final source search confirms there are no accidental non-death vibration call sites.
- [ ] Physical Android testing is completed, or explicitly marked as not performed with the reason.

---

## 12. Required AGY workflow

Follow this sequence and do not skip the audit:

### Phase A — Inspect and report

1. Confirm the active working directory is `/home/daniel/hill-climb-V2`.
2. Inspect project structure, engine version, autoloads, export presets, mode registry, settings, and tests.
3. Inventory all playable modes and all vibration call sites.
4. Trace the real fatal/death transition in every mode.
5. Report the proposed exact files and methods that will change.

If the repository path is unavailable, stop before editing and report the actual path/access issue. Do not silently switch to an older project directory.

### Phase B — Implement

1. Reuse the existing `HapticsManager`.
2. Centralize one restrained death-only pulse and duplicate protection.
3. Ensure the player preference is respected.
4. Wire each mode at its authoritative fatal/death transition.
5. Remove or disable non-death haptic triggers while preserving visual, audio, and camera effects.
6. Verify Android permission without touching unrelated export settings.

### Phase C — Validate

1. Run the project's actual formatter/linter/static checks/tests/build workflow as applicable.
2. Run a final whole-project search for vibration/haptic calls.
3. Validate the scenario matrix for all modes where automation or runtime testing permits.
4. Test a physical Android device if available; otherwise clearly state that device vibration remains unverified.

### Phase D — Final report

Return a concise but complete report containing:

- Every playable mode found.
- The death trigger function/signal used for each mode.
- Every file changed and why.
- The exact `HapticsManager` method used.
- The chosen pulse duration/amplitude and why it is safe for this project version.
- Whether an On/Off setting already existed or was added.
- Android `VIBRATE` permission status.
- Automated checks/tests/build results.
- Physical-device test status.
- Any remaining risks or unverified behavior.
- Confirmation that no mid-game/non-fatal vibration remains.

Do not claim success for tests or physical-device behavior that were not actually performed.

---

## 13. Non-negotiable final rule

**The device vibrates once only when the player truly dies and the current run transitions into its fatal end state. It must remain completely silent during all other gameplay events.**

Reuse the existing Endless haptics infrastructure. Extend its coverage to every mode, preserve independent camera feedback, prevent duplicates, and keep the effect short and comfortable.
