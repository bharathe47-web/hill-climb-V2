# AGY Implementation Prompt — Rebuild the Driver Physics to Match Original Hill Climb Racing

**Project:** `bharathe47-web/hill-climb-V2`  
**Local project path to verify:** `/home/daniel/hill-climb-V2`  
**Task type:** Focused driver-character physics rebuild  
**Priority:** High  
**Implementation owner:** AGY  
**Technical direction/review:** ChatGPT  

---

## 0. Mission — read this first

The previous character-motion attempt is not accepted. The driver still looks almost static and does not have the distinctive independent movement seen in the original **Hill Climb Racing (2012)**.

Do not make another small tweak to the existing static sprite. Do not add a little bob, a constant sway, or a single rotation offset and call it character physics.

**Rebuild the driver as an articulated, secondary-physics character rig.** The target is the *observable in-game movement* of Newton Bill in the original Hill Climb Racing: the torso remains connected to the seat/vehicle, while the head and upper body have their own inertia, lag, spring response, and impact reaction. The character must visibly react to what the vehicle is doing instead of behaving as one rigid image attached to the chassis.

The owner specifically wants the original game's distinctive character feel, not a generic cartoon idle animation.

### Important accuracy note

Fingersoft's private source code, exact joint configuration, solver settings, and original parameter values are not publicly verified. Do not claim to have recovered or copied their internal implementation. Use the original game as a visual/behavioural reference and reproduce its observable character response as closely as possible with a robust implementation in this Godot project.

---

## 1. Hard file/folder protection rule — absolutely mandatory

**Do not touch any file or folder outside this exact allowlist.**

### Only permitted project paths

1. `scripts/vehicle/VehicleDriverRig.gd` — may be modified, preserving all existing public behaviour and unrelated local changes.
2. `scripts/vehicle/VehicleDriverMotion.gd` — may be modified if it already exists; create it only at this exact path if it does not exist. Do not create a new directory.

These are the only permitted project changes. If the implementation cannot be completed within these two paths, stop and report the blocker. Do not expand the allowlist yourself.

### Explicitly forbidden paths and actions

Do not edit, create, rename, move, delete, reformat, regenerate, or overwrite anything else, including but not limited to:

- `scripts/vehicle/VehicleCharacterConfig.gd`
- `scripts/vehicle/VehicleRegistry.gd`
- `scripts/vehicle/VehicleController.gd`
- any other script under `scripts/`
- any scene under `scenes/`
- any driver image, vehicle image, texture, import file, or other asset under `assets/`
- any shader under `scripts/shaders/`
- any test file under `tests/`
- `project.godot`, `.godot/`, `.import` files, project settings, input maps, audio, UI, HUD, camera, game-mode, or gameplay files
- any other folder or file in the repository

Do not create helper scripts, test scripts, documentation, screenshots, logs, generated textures, or temporary files inside the repository. No folder creation. No cleanup of files. No dependency installation.

Do not run `git reset`, `git checkout`, `git restore`, `git clean`, or `git pull`. Do not stage, commit, or push anything.

### Preserve in-progress work

Before doing anything, verify the actual working directory and inspect `git status --short` and the current contents of the two allowed files. The user says character physics work is already in progress and the result is unsatisfactory. There may be local, unpushed changes that are not visible on GitHub.

- Treat the local working tree as the source of truth.
- Do not overwrite an existing `VehicleDriverMotion.gd` without first understanding its implementation and preserving useful work.
- Preserve unrelated changes already present in `VehicleDriverRig.gd`.
- Do not assume the public `main` branch contains the user's latest local implementation.
- If the local project path differs, locate the already-existing project checkout; do not clone another copy or create a new project folder.

Use a temporary working copy outside the repository for any validation that would otherwise generate `.godot/`, import cache, test output, or other files inside the project. Keep all temporary material outside the repository and clean up only the temporary material you created.

At the end, inspect `git status --short` again. The only allowed changed/untracked paths are the two paths listed above. If anything else was changed, revert only the accidental changes created by this task, without disturbing pre-existing user changes, and report exactly what happened.

---

## 2. Repository facts already verified — use these exact names

The current public repository version shows this architecture. Reconfirm it in the local checkout before implementation because the local checkout may contain newer work.

### `scripts/vehicle/VehicleDriverRig.gd`

Current public implementation:

- `class_name VehicleDriverRig`
- extends `RefCounted`
- `static func apply(vehicle: Node, vehicle_id: String) -> Node2D`
- removes a legacy node named `DriverSprite` if present
- gets `BodySprite`
- reads the per-vehicle configuration from `VehicleCharacterConfig.get_config(vehicle_id)`
- creates one `Sprite2D` named exactly `Character`
- assigns the configured texture, scale, position, and optional rotation
- places the rig according to `LAYER_BEHIND`, `LAYER_WINDOW`, or `LAYER_FRONT`
- current public version adds no independent character physics or motion script
- `static func get_character(vehicle: Node) -> Sprite2D` returns the `Character` sprite

The current public code's single-sprite construction is the core limitation: the driver is one composite image, so the head cannot move independently from the torso.

### `scripts/vehicle/VehicleCharacterConfig.gd` — inspect only; do not edit

Current public configuration includes:

- `CAR_DRIVER_TEXTURE` → `res://assets/vehicles/drivers/indian_driver_cabin.png`
- `BIKE_RIDER_TEXTURE` → `res://assets/vehicles/drivers/indian_rider_motorcycle.png`
- per-vehicle `type`, `layer`, `center`, `height`, and optional `rotation_deg` / `window` / glass settings

The car driver and motorcycle rider images are currently consumed as composite character textures. Do not assume that ready-made separate head, neck, torso, arm, or leg textures exist. Inspect the actual local PNGs visually before choosing crop boundaries.

### `scripts/vehicle/VehicleRegistry.gd` — inspect only; do not edit

The current public implementation of `VehicleRegistry.instantiate_vehicle(id)` instantiates the vehicle and calls:

`VehicleDriverRig.apply(vehicle, id)`

This happens before the vehicle enters the scene tree. Keep the existing integration point; do not edit `VehicleRegistry.gd`.

### `scripts/vehicle/VehicleController.gd` — inspect only; do not edit

The current public implementation:

- extends `RigidBody2D`
- exposes `signal hard_landed(severity: float)`
- contains the existing vehicle physics and the vehicle visual suspension system
- uses `VehicleDriverRig.get_character(self)` in the Hell lava-melt visual effect

The existing `hard_landed(severity)` signal may be consumed from the new driver component if appropriate. Do not modify `VehicleController.gd`, vehicle physics, collision handling, the lava effect, or its signal definitions.

---

## 3. Original Hill Climb Racing reference behaviour

Use the following original-game references. Watch the actual gameplay, not just still images.

- Original Hill Climb Racing — Jeep gameplay:  
  https://www.youtube.com/watch?v=fg9smFUXJBA
- Original Hill Climb Racing — Motocross Bike gameplay:  
  https://www.youtube.com/watch?v=UzYVwoAXCuM
- Original Newton Bill / vehicle gameplay screenshot:  
  https://media.senscritique.com/media/000007646739/0/hill_climb_racing.png
- Official Hill Climb Racing App Store description (mentions Bill's neck):  
  https://apps.apple.com/us/app/hill-climb-racing/id564540143
- Review describing the game's neck-flip behaviour:  
  https://www.androidauthority.com/hill-climb-racing-app-review-123348/

### The movement to reproduce

Observe the driver's movement relative to the vehicle, not merely the overall movement of the complete car-and-driver image.

1. **A connected body with an independently reacting head:** the driver remains seated/on the bike, but the head is not visually welded to the torso. The head has visible relative rotation and delayed movement around the neck.
2. **Acceleration response:** when the vehicle accelerates forward, the head/upper body initially lags backward relative to the torso, then settles naturally.
3. **Braking response:** when the vehicle decelerates, the upper body/head continues with inertia and moves forward relative to the torso before recovering.
4. **Hill and bump response:** rapid chassis pitch changes and rough terrain transmit motion into the character. The head reacts with its own inertia; it must not simply copy the body angle frame by frame.
5. **Jump and airtime response:** while the vehicle rotates in the air, the head has independent angular momentum and visibly lags/counter-rotates relative to the torso. It should not remain perfectly aligned with the chassis.
6. **Landing response:** a landing creates a clear secondary jolt. The torso compresses/recoils subtly, the head swings with inertia, and the movement damps back to a stable seated pose.
7. **Flip response:** during frontflips/backflips, the head continues to react through the rotation with a believable neck constraint. It must remain attached and must not snap to a fixed angle.
8. **Neck/head vulnerability as a reference characteristic:** the original game explicitly warns about Bill's neck and hitting his head. This task must at minimum reproduce the visual physical articulation. Do not invent a new death rule or connect a new game-over condition unless the existing project already supports it entirely within the two-file allowlist. If gameplay collision integration would require another file, report it as a separate blocked follow-up; do not edit that file.
9. **Natural settling:** after an impact or sudden movement, the head should overshoot and settle with controlled damping. It must not stop instantly, vibrate forever, or bounce like a spring toy.

The defining quality is **relative motion between the head, neck, upper body, and vehicle**, driven by actual vehicle motion and impact—not a decorative idle animation.

---

## 4. Required rig structure and artwork handling

### Do not animate the whole composite character as one sprite

A whole-sprite rotation, scale pulse, sinusoidal bob, random shake, or fixed offset is not an acceptable solution. Those approaches make the entire person move as one rigid sticker and reproduce the exact problem the user reported.

### Create actual articulated visual parts at runtime

Because the current configuration supplies composite PNGs, first inspect the actual image dimensions, transparency, silhouette, head/neck boundaries, and overlap with the arms/steering wheel. Do not guess crop rectangles from memory.

Within the two allowed scripts only:

- Build separate runtime visual pieces from the existing texture data (for example, a stable torso/body sprite plus a head sprite with a neck pivot).
- If required, create runtime `Image`/`ImageTexture` crops or masked copies in memory. Do not save or generate replacement asset files.
- Remove the original head pixels from the base/body copy before drawing the independently moving head. The original head must not remain visible underneath as a static ghost.
- Use overlapping cut boundaries or an appropriate joint/neck patch so no transparent hole appears when the head rotates.
- Keep the torso/hips anchored to the configured seat or motorcycle position.
- Keep hands/arms visually connected to the steering wheel or handlebars; do not make the driver's hands float away.
- Use a real pivot located at the neck, not the geometric centre of the full character image.
- Keep head scale and proportions unchanged. No cartoon stretching, squash-and-stretch, or large scale pulses.
- Use per-texture/per-character crop definitions inside `VehicleDriverMotion.gd` if needed. Do not edit `VehicleCharacterConfig.gd` to add new data.

If the composite art cannot be separated cleanly enough to produce a convincing head/torso joint using runtime-only processing, do not fake it by shaking the entire sprite. Stop and report the exact asset limitation and the smallest additional asset permission that would be required. Do not violate the file allowlist.

### Preserve existing vehicle layering

All three existing render modes must continue to work:

- `LAYER_BEHIND`
- `LAYER_WINDOW` — all articulated pieces must remain clipped to the existing window polygon; the head must not draw through the roof/window frame.
- `LAYER_FRONT` — motorcycle rider remains correctly in front of the bike.

Do not alter any vehicle's configured `center`, `height`, or `rotation_deg` values. Use the current configuration as the source of truth for placement.

### Cars and motorcycles need different articulation profiles

Do not apply car seating movement unchanged to a motorcycle rider.

- **Car driver:** hips/seat stay anchored; torso has restrained upper-body response; head/neck provide the clearly visible secondary movement. Preserve hands on the steering wheel.
- **Motorcycle rider:** maintain the rider's contact with the seat/tank/footpegs and handlebar pose; allow a suitable torso lean and head lag, but do not make the rider detach or float above the bike. Tune this profile separately inside the permitted motion script.

---

## 5. Physics model — must be genuine secondary physics

Implement a deterministic, frame-rate-independent spring/damper simulation in `VehicleDriverMotion.gd` (or improve the existing implementation in that file). Use the actual instantiated vehicle's motion as the input.

### Inputs to observe

Use available vehicle state without changing it:

- vehicle `linear_velocity`
- vehicle `angular_velocity`
- changes in linear velocity over physics time (linear acceleration)
- changes in angular velocity over physics time (angular acceleration)
- the vehicle's local longitudinal/lateral axes
- the existing `hard_landed(severity)` signal, if the connection can be made from the permitted driver component

The acceleration calculation must use physics-step timing and local vehicle axes so forward acceleration, braking, vertical impacts, and chassis rotation produce different responses.

### Required simulation state

Maintain independent state for at least:

- head relative angle
- head angular velocity
- head angular acceleration / applied spring response
- head positional lag if needed for a natural neck pivot
- restrained torso lean/offset state
- previous vehicle velocity and angular velocity for acceleration estimation

### Required behaviour

- A stable spring target responds to actual longitudinal acceleration/deceleration and chassis pitch/rotation.
- Angular inertia makes the head lag behind sudden body movement.
- Spring stiffness restores the head toward a natural relative pose.
- Damping removes energy gradually after bumps and landings.
- Landing severity produces a controlled impulse or temporary target change, not a hard snap.
- The head stays within a believable neck range; clamp or constrain extreme motion without a visible discontinuity.
- During continuous flips, preserve angular continuity. Do not reset the head to zero every time the car crosses an angle boundary.
- Keep motion stable at the project's 60 FPS target and independent of render frame rate.
- Use `_physics_process(delta)` for physics-state integration, not arbitrary render-time sinusoidal animation.
- Use a stable integrator (for example, semi-implicit Euler with a clamped physics delta, or another demonstrably stable damped-spring method).
- Reset previous-velocity samples safely on first setup, vehicle replacement, pause/resume, and scene restart to avoid one-frame acceleration spikes.

### Physics must not affect the vehicle

This is a secondary character simulation, not a vehicle physics redesign.

- Do not apply forces, impulses, torque, mass, or damping changes to the vehicle.
- Do not change chassis, wheel, joint, suspension, tire, traction, engine, braking, gravity, or collision settings.
- Do not let a new character physics body push, pull, rotate, or destabilize the vehicle.
- Prefer a visual articulated spring simulation. If any collision/physics node is considered, it must be isolated so it cannot alter the vehicle's physics. Do not add a new gameplay collider or death behaviour in this scoped task.

---

## 6. Exact things that are NOT acceptable

Reject an implementation that does any of the following:

- rotates the entire `Character` sprite as the only movement
- applies a constant head bob or sinusoidal idle animation as a substitute for physics
- uses random shake to imitate bumps
- only lerps the sprite toward a target angle without maintaining inertial state
- makes the driver's head move in exactly the same direction and at exactly the same time as the chassis
- adds a generic animation that plays regardless of vehicle movement
- creates an exaggerated wobble that never settles
- makes the head detach, stretch, disappear, clip through the roof, or leave the neck gap visible
- makes arms/hands slide off the steering wheel/handlebars
- uses one identical set of parameters for every car and motorcycle
- changes car physics to make the character look more animated
- adds new game-over, neck-break, health, or collision rules outside the existing supported implementation

A screenshot of a tilted vehicle with the driver still rigidly attached is not proof of success. The head must visibly move relative to the torso in a gameplay recording.

---

## 7. Preserve existing project contracts

These are mandatory because other systems rely on the current rig.

### `VehicleDriverRig.get_character(vehicle)` compatibility

Keep this method available with the same signature and return type (`Sprite2D`). Keep a `Sprite2D` named exactly `Character` discoverable under the rig so existing callers continue to work.

The current Hell lava-melt sequence in `VehicleController.gd` calls `VehicleDriverRig.get_character(self)` and applies a material/effect to that sprite. The new articulated head must not silently remain unaffected, pop out of the melt, or break the effect.

Within the two permitted files, ensure the additional visual parts follow the existing character material/visibility/melt state where technically possible. Do not edit `VehicleController.gd` or the lava shader. If the existing lava-melt behaviour cannot be preserved within the allowlist, stop and report the exact conflict instead of breaking it.

### Rig creation and cleanup

- `VehicleDriverRig.apply(vehicle, vehicle_id)` must remain safe when called before the vehicle enters the scene tree.
- Do not create duplicate motion nodes or duplicate character parts if `apply()` is called more than once.
- Preserve the existing legacy `DriverSprite` removal behaviour.
- Preserve the `DriverRig` name and metadata used by existing code.
- Ensure the motion node is freed with the vehicle and has no orphaned signal connections.
- Do not change the `VehicleRegistry.instantiate_vehicle()` call site.

### Garage/home preview behaviour

`VehicleRegistry.instantiate_vehicle()` is used for gameplay and vehicle previews. Do not make a stationary garage/home showcase vehicle shake, bob, or react as if it is driving.

When the vehicle is stationary, the character must settle into a clean neutral pose. If the showcase provides no real movement, do not synthesize driving movement.

---

## 8. Visual tuning target

The final character should have these qualities:

- The head is visibly articulated around the neck.
- Acceleration and braking reactions are immediately readable but not exaggerated.
- The torso remains convincingly seated/attached.
- The head has momentum and overshoot, not instant tracking.
- Rough ground produces small-to-large reactions according to the actual chassis movement.
- Airborne rotation shows clear head lag.
- Landing produces one clear recoil followed by smooth settling.
- Neutral pose is stable when the vehicle is stationary.
- No flicker, jitter, tearing, doubled head, transparent seams, or clipping into body/window artwork.
- The movement feels weighty and responsive, like the original game's stylized physics, not like a floating ragdoll or a looping cartoon animation.

Tune by repeatedly comparing the same manoeuvres against the original gameplay references. Do not select arbitrary numbers and declare the work complete without visual comparison.

---

## 9. Verification matrix — all must be checked

Do not modify or create test files. Use temporary test material outside the repository if needed.

| Test | Required result |
|---|---|
| Stationary vehicle | Driver settles; no continuous bob or jitter |
| Gentle acceleration | Head lags backward relative to torso, then settles |
| Hard acceleration | Stronger but controlled backward inertia |
| Release throttle | Head carries momentum and returns naturally |
| Braking/reverse input | Forward inertial reaction; no instant snap |
| Small bumps | Small independent head response |
| Large bump | Clear head/torso secondary reaction and damping |
| Crest and valley transition | Head lags behind chassis pitch rather than copying it |
| Airborne | Independent angular momentum is visible |
| Frontflip/backflip | Head remains attached and rotates continuously with a believable neck constraint |
| Landing | Impact response is visible, followed by one smooth settling motion |
| Repeated landings | No accumulating offset, permanent wobble, or instability |
| All configured cars | Correct head pivot, seat placement, and steering-wheel connection |
| All configured motorcycles | Correct rider lean, head response, and handlebar connection |
| Window-layer vehicles | Head and torso remain clipped inside the existing window polygon |
| Front/behind-layer vehicles | Correct ordering and no visual overlap defects |
| Garage/home preview | No synthetic driving animation while stationary |
| Hell lava-melt sequence | Existing character melt effect remains intact for all articulated parts |
| Vehicle restart/re-instantiation | One rig only; no stale state or duplicate signal connections |
| Performance | No meaningful frame-time regression; target remains smooth at 60 FPS |

### Required evidence

Provide a short gameplay recording or a clear sequence of screenshots showing at least:

1. acceleration response,
2. braking response,
3. airborne/flip response,
4. landing response,
5. stationary neutral pose.

At least one car and one motorcycle must be demonstrated. The reference should make relative head-to-torso movement obvious; a vehicle-only rotation is not sufficient evidence.

If AGY cannot produce a recording in the environment, state that clearly and provide the exact manual verification steps. Do not claim a visual test passed without observing it.

---

## 10. Required implementation workflow

1. Verify the actual local project path and inspect the working tree.
2. Read the current local `VehicleDriverRig.gd` and `VehicleDriverMotion.gd` (if present). Preserve all existing in-progress work.
3. Read, but do not edit, `VehicleCharacterConfig.gd`, `VehicleRegistry.gd`, and the relevant portions of `VehicleController.gd` to reconfirm the contracts listed above.
4. Inspect the existing car-driver and motorcycle-rider artwork visually. Establish actual head/neck/torso crop boundaries from the source textures; do not guess.
5. Watch the original gameplay references and document the observable head/body response before tuning.
6. Implement the articulated runtime parts and spring/damper secondary physics only in the two allowed paths.
7. Preserve the `Character` Sprite2D API, all three layer modes, preview stability, and Hell lava-melt compatibility.
8. Validate using a temporary copy or temporary cache outside the project so no other repository paths are written.
9. Run the relevant existing checks without modifying test files or any other project paths.
10. Inspect `git diff --` for each allowlisted file and inspect `git status --short` for the entire project.
11. Stop if any required change falls outside the allowlist. Do not silently expand scope.

---

## 11. Completion report required from AGY

When finished, report:

- The exact two allowed paths changed (or state that only one was changed).
- Whether `VehicleDriverMotion.gd` already existed or was created at the permitted path.
- How the composite source texture was separated at runtime without editing asset files.
- How the head pivot and torso anchor are positioned for car drivers and motorcycle riders.
- Which vehicle signals/state drive the secondary physics.
- How acceleration, braking, pitch, flips, and `hard_landed(severity)` affect the character.
- How the current `Character` Sprite2D lookup and Hell lava-melt effect were preserved.
- Which verification cases were actually run and their results.
- Any visual cases that still need manual testing.
- The final `git status --short` summary proving there are no modifications outside the allowlist.

Do not say “done”, “fixed”, or “matches the original” unless the relative head/body movement has been visibly verified in gameplay.

---

## Final instruction

**Build the original Hill Climb Racing-style articulated driver response, not another static sprite with a cosmetic shake.** The head must have its own inertia around the neck, the torso must remain properly anchored, and acceleration, braking, chassis rotation, airtime, and landing must produce visible, physically coherent secondary movement.

**The file/folder restriction is absolute: edit only `scripts/vehicle/VehicleDriverRig.gd` and `scripts/vehicle/VehicleDriverMotion.gd`. Do not touch anything else in the repository. If the task cannot be completed safely within those two files, stop and report the blocker.**
