# AGY Implementation Brief — Driver Secondary Motion / Character Inertia

**Project:** Hill Climb V2  
**Repository:** `https://github.com/bharathe47-web/hill-climb-V2`  
**Expected local project:** `/home/daniel/hill-climb-V2`  
**Target branch:** `main` (verify the actual checked-out branch before editing)  
**Prepared:** 2026-12-18  
**Implementation owner:** AGY  
**Architecture / review direction:** ChatGPT

---

## 0. AGY — read this before changing code

Implement a reusable, polished **visual-only driver secondary-motion system** inspired by the character reactions visible in the original *Hill Climb Racing*.

The current project already has a physics-driven vehicle and a configured driver sprite. The missing piece is independent character motion: the driver artwork is composed under the vehicle body and currently inherits the vehicle's transform, but has no independent head/neck/torso inertia, bump response, or landing recoil.

The goal is to make the driver feel alive and physically connected to the vehicle without changing the vehicle's driving behaviour.

**Important role separation:** ChatGPT is guiding and reviewing the implementation. AGY is the builder and must inspect, edit, test, and report on the actual local repository. Do not treat this document as permission to redesign unrelated systems.

### Non-negotiable scope

- Make the driver react visually to acceleration, braking, rough terrain, airtime, flips/rotation, and landings.
- Use smooth, bounded spring-and-damper motion rather than random shaking.
- Preserve the existing driver artwork, vehicle-specific placement, window clipping, layering, and vehicle composition.
- Keep the new motion reusable across the existing car and motorcycle configurations.
- Keep the feature visual-only. It must not apply forces, impulses, torque, or collision changes to the vehicle or wheels.
- Do not change vehicle physics, gameplay rules, crash detection, scoring, fuel, nitro, controls, camera behaviour, or game-over logic.
- Do not add a gameplay head-collision system as part of this task.
- Do not rewrite the vehicle controller or replace the current driver-rig architecture without a demonstrated technical need.
- Do not claim success until the project has been run and the implementation has been visually checked.

If a requirement cannot be completed cleanly with the existing artwork, document the exact blocker and the safest partial result. Do not hide an asset limitation behind a fake animation.

---

## 1. Repository findings confirmed during the source review

The public `main` branch was reviewed on 2026-12-18. Recheck the local checkout before implementation because the branch may have changed since this review.

### 1.1 `scripts/vehicle/VehicleDriverRig.gd`

Current responsibilities and behaviour:

- `VehicleDriverRig` is a `RefCounted` helper, not a physics node.
- `VehicleDriverRig.apply(vehicle, vehicle_id)` is called to build the configured driver rig.
- It removes a legacy direct child named `DriverSprite` when present.
- It finds the vehicle's `BodySprite` and reads the matching `VehicleCharacterConfig` entry.
- It creates one `Sprite2D` named `Character`, assigns the configured texture, scale, position, and fixed `rotation_deg`, then places it in the configured render layer.
- The rig is parented under `BodySprite`.
- The `LAYER_WINDOW` path creates a clipping `Polygon2D`, puts the character inside it, and adds a glass sprite/shader after the character.
- The current source comments explicitly state that the driver has no physics bodies or scripts.
- `VehicleDriverRig.get_character(vehicle)` returns the `Sprite2D` named `Character` for existing callers.

**Implication:** the current driver follows the vehicle body, including the body transform and render-only suspension transform. It does not independently react to the vehicle's acceleration, angular motion, bumps, or landing events.

Do not break the `apply()` or `get_character()` contracts without updating every dependent call site and test.

### 1.2 `scripts/vehicle/VehicleCharacterConfig.gd`

This file is the single source of truth for driver/rider placement. It defines:

- `type`: `"car"` or `"bike"`.
- `layer`: `LAYER_BEHIND`, `LAYER_WINDOW`, or `LAYER_FRONT`.
- `center`, `height`, and optional `rotation_deg`.
- Optional window clipping points and glass settings for `LAYER_WINDOW` vehicles.
- `CAR_DRIVER_TEXTURE` pointing to `res://assets/vehicles/drivers/indian_driver_cabin.png`.
- `BIKE_RIDER_TEXTURE` pointing to `res://assets/vehicles/drivers/indian_rider_motorcycle.png`.

The config contains separate entries for the currently registered car and motorcycle IDs. Preserve all current per-vehicle center, height, rotation, layer, window polygon, glass alpha, and frame-luminance values unless a visual bug is proven and separately reported.

### 1.3 The existing artwork is not already split into animated parts

The two configured source images were inspected:

- `assets/vehicles/drivers/indian_driver_cabin.png`
- `assets/vehicles/drivers/indian_rider_motorcycle.png`

They are composite raster illustrations. They are not a ready-made set of separate head, torso, arms, and hands sprites.

**This matters:** simply rotating the complete `Character` sprite will rotate the head, body, arms, and hands together. That will not produce the independent head/neck inertia requested and may make the driver look detached from the steering wheel or motorcycle.

Before implementing independent body-part motion, inspect the exact texture bounds, transparency, artwork overlaps, and per-vehicle framing. Choose a clean asset or rigging strategy that does not create duplicate faces, visible cut lines, transparent holes, ghosted edges, or broken hand-to-steering/handlebar contact.

### 1.4 `scripts/vehicle/VehicleRegistry.gd`

`VehicleRegistry.instantiate_vehicle(id)` currently:

1. Looks up the vehicle registry entry.
2. Loads and instantiates the configured vehicle scene.
3. Calls `VehicleDriverRig.apply(vehicle, id)`.
4. Returns the instantiated `VehicleController`.

The registry currently includes both cars and motorcycles. The same driver-rig creation path is used for gameplay and vehicle presentation contexts such as the home showcase and garage. Trace the actual callers and active/preview lifecycle before deciding when secondary motion should be enabled.

### 1.5 `scripts/vehicle/VehicleController.gd`

Relevant existing functionality:

- `VehicleController` extends `RigidBody2D`.
- It owns the existing chassis, wheel, suspension, input, and vehicle physics implementation.
- It already tracks `linear_velocity`, `angular_velocity`, grounded/airborne state, and air time.
- Its visual suspension code is explicitly render-only. `_update_wheel_visuals(delta)` adjusts visual node positions/rotations while leaving physical wheel bodies, joints, collision shapes, and chassis physics untouched.
- The visual-suspension node list includes `BodySprite`; because the driver rig is beneath `BodySprite`, it already follows the current visual body lift/tilt.
- `_check_ground_contact()` detects a transition from airborne to grounded. On sufficiently hard downward impacts it emits the existing `hard_landed(severity)` signal and spawns landing dust.
- The vehicle also has reset/recovery and lava-melt flows that must continue to work.

**Implication:** the new system should consume existing vehicle state/signals as visual inputs. It must not modify physical vehicle values or fight the existing render-only body transform.

### 1.6 Existing Hell lava-melt integration that must be preserved

`VehicleController.start_lava_melt_vfx()` calls `VehicleDriverRig.get_character(self)` and applies the lava-melt shader to that character sprite. It includes the character's bounds in the melt sequence. `clear_lava_melt_vfx()` restores materials and visual transforms.

If the driver is split into multiple visual parts, update this integration so every visible driver part participates in the same melt/char/submerge sequence and has its original material/transform restored correctly. Do not let an animated head remain visible after the torso has melted, or let a part retain the lava shader after reset.

Preserve the existing `get_character()` method for compatibility where possible. Add an explicit method such as `get_visual_parts()` / `get_driver_visual_parts()` if multiple sprites need to be enumerated. Update all call sites carefully so the base character is not processed twice.

---

## 2. Original-game reference: the behaviour to reproduce

Use the original *Hill Climb Racing* as a visual behaviour reference, not as a claim about its private source code or exact internal physics implementation.

The desired observable feel is:

- The driver does not look rigidly pasted to the vehicle.
- The head and upper body have a small amount of delayed movement when the vehicle accelerates or brakes.
- Bumps create a short, controlled head/body bounce.
- During airtime and vehicle rotation, the driver has subtle inertia relative to the vehicle instead of looking perfectly welded to it.
- Landing creates a short recoil/wobble followed by a smooth return to the seated/riding pose.
- Motion is readable but restrained. It should not look like uncontrolled shaking, rubber stretching, or a loose ragdoll.

Do not try to reproduce undocumented proprietary code. Build an original implementation using the project's current Godot architecture and the observable motion style.

---

## 3. Target behaviour matrix

Use this as the visual acceptance target. Tune the final response using actual gameplay footage/screenshots rather than treating any one numeric value as sacred.

| Vehicle situation | Desired driver response |
|---|---|
| Idle / stopped | Stable resting pose. At most a very subtle settle; no constant visible jitter. |
| Acceleration | Slight upper-body/head lag backward, then smooth settle. |
| Braking / deceleration | Slight forward lag, then smooth settle. |
| Small terrain bumps | Small quick vertical/head response; damp out naturally. |
| Large bumps | More noticeable but bounded bounce. |
| Airborne | The driver follows the vehicle while the head/upper body shows a small delayed inertial response. |
| Frontflip / backflip | The driver remains attached to the seat/vehicle with a little local rotational lag. Do not keep the head artificially upright against the whole vehicle rotation. |
| Soft landing | Small compression/rebound response. |
| Hard landing | Stronger short recoil driven by the existing landing severity, then damped recovery. |
| Vehicle reset / recovery | Return all local offsets and spring velocities to neutral; no accumulated drift. |
| Garage / home showcase | No gameplay-style acceleration, bump, airtime, or landing reactions while the preview is stationary. Preserve current showcase behaviour. |
| Hell lava melt | All driver visual layers melt together and restore cleanly on cancellation/reset. |

### Car and motorcycle differences

- **Car driver:** preserve seat position and hand-to-steering-wheel contact. Use a small neck/head response and, only if the art supports it, subtle upper-body movement around a plausible seated pivot.
- **Motorcycle rider:** preserve the rider's relationship to the seat, tank, handlebar, and bike. Use a motorcycle-specific profile and pivot. Do not apply the exact car lean values blindly.
- Use config/profile data to tune per vehicle category or individual vehicle where necessary. Do not hardcode a single pivot that is wrong for every vehicle.

---

## 4. Required implementation architecture

### 4.1 Reusable visual component

Implement a reusable component with a clear name such as:

`res://scripts/vehicle/VehicleDriverMotion.gd`

The exact implementation may differ if AGY finds a better fit, but it must remain modular and easy to test. Prefer a `Node2D`-based visual component attached inside the existing driver rig. It must not extend `RigidBody2D`, create a physics body, or participate in collision/force calculations.

The motion component must receive or safely resolve an explicit reference to its owning `VehicleController`. Avoid brittle hardcoded deep-parent paths when the vehicle reference can be passed during rig construction.

### 4.2 Preserve the existing rig and render-layer behaviour

Continue to build the driver beneath the vehicle's `BodySprite` so the whole driver still inherits:

- Chassis movement and rotation.
- Existing render-only suspension lift/tilt.
- Existing vehicle body movement.

Keep all three existing render paths working:

1. `LAYER_BEHIND`: driver remains behind the body art where configured.
2. `LAYER_WINDOW`: driver parts remain clipped to the existing window polygon and remain underneath the glass/frame overlay in the correct draw order.
3. `LAYER_FRONT`: rider remains in front of the vehicle for motorcycle configurations.

The new local animation pivots must operate *inside* the configured render layer. Do not move the entire rig outside `BodySprite` to obtain motion.

### 4.3 Keep useful node/API compatibility

- Preserve the `DriverRig` node name and `vehicle_id` / `layer` metadata unless there is a strong, documented reason to change them.
- Preserve the `Character` node/API in a compatible way where feasible.
- Preserve `VehicleDriverRig.apply(vehicle, vehicle_id)` usage by `VehicleRegistry` unless a minimal, justified signature change is required.
- Preserve `VehicleDriverRig.get_character(vehicle)` for existing callers, or update every caller and test in the same change.
- If the driver uses multiple sprites, provide a reliable way to enumerate all visual parts for effects such as lava melt.
- Do not add duplicate driver nodes when a vehicle is rebuilt or instantiated again.

### 4.4 Suggested logical layer structure

The exact node hierarchy is for AGY to decide after checking the project, but aim for this logical structure:

```text
VehicleController
└── BodySprite
    └── DriverRig                 # keeps current name and configured render layer
        └── DriverMotionRoot      # local visual motion only
            ├── Torso / base art  # stable seat/arm/hand contact
            └── HeadPivot         # independent, bounded head/neck response
                └── Head artwork
```

For `LAYER_WINDOW`, the same internal driver-part structure must live inside the existing clipping polygon, with the glass overlay still drawn over the character.

This is a logical target, not permission to break the current scene/render ordering. Adapt it to the current `Polygon2D` window implementation.

---

## 5. Artwork separation and animation quality — critical

The existing driver/rider textures are composite raster art. A real independent head response requires a reliable way to separate the head/neck from the remaining artwork.

### Required workflow

1. Inspect both existing PNGs at native resolution and inspect their alpha channels.
2. Identify the head/neck boundary, torso, arms, hands, steering wheel/handlebar, and any bike parts baked into the rider image.
3. Decide whether clean layered assets can be produced from the existing artwork, or whether a 2D skeleton/mesh deformation is safer.
4. Preserve the current original PNGs as source assets. Do not destructively overwrite them.
5. Produce new transparent layers or a bone-based rig without changing the driver's face, clothing, colours, style, or identity.
6. Check the result at actual in-game scale, including all vehicle placements and window clipping.

### Preferred result for cars

- Stable base layer keeps torso, arms, hands, and steering-wheel contact visually correct.
- Separate head/neck layer has a pivot near the neck, with enough overlap to hide seams throughout the allowed rotation range.
- If upper-body movement is supported by the art, use a separate torso pivot near the seat/hip region; keep arms and hands from visibly sliding off the steering wheel.

### Preferred result for motorcycles

- Use the rider's own source artwork and a separately tuned profile.
- Keep the rider's hands connected to the handlebars and the seated/riding pose anchored to the motorcycle.
- Do not crop out or accidentally animate motorcycle/tank/handlebar pixels if those are baked into the composite image.

### Explicit anti-shortcut rules

- Do not rotate the complete composite sprite and call it independent head physics.
- Do not put a cropped head over the original visible head; that creates a duplicate/ghost face.
- Do not use crude rectangular crops that expose hard edges or transparent holes.
- Do not stretch the face or hair unnaturally to fake a neck pivot.
- Do not regenerate a different-looking driver or alter the character's face/art style as part of this task.
- Do not move arms/hands away from steering wheel or handlebars.

If clean decomposition is not possible for a particular texture, use a tested Skeleton2D / Polygon2D / mesh-bone solution only if it preserves the original artwork without obvious distortion. If neither method can deliver a clean result, stop at a very subtle safe motion that does not expose seams and report the remaining limitation instead of shipping a visibly broken driver.

---

## 6. Motion model — visual spring and damping only

Use a deterministic spring-damper approach for local visual offsets. The exact implementation and parameter values must be selected and tuned by AGY after testing.

### 6.1 Input signals to consume

Use existing vehicle data wherever possible:

- Vehicle local longitudinal acceleration, derived from changes in `linear_velocity` and filtered to avoid noise.
- Vehicle local vertical acceleration / velocity changes for bumps.
- `angular_velocity` and, if useful, its change over time for rotational inertia.
- Existing grounded/airborne state and airtime tracking.
- Existing `hard_landed(severity)` signal for strong landing recoil.

Do not read player input and invent a response that occurs when the vehicle is not actually accelerating. The visual should react to the vehicle's movement, not merely to a button press.

Before connecting to any signal, check `is_connected()` or use an equivalent safe one-time connection strategy. Avoid duplicate event connections after rig recreation.

### 6.2 Acceleration and braking response

- Calculate longitudinal acceleration in vehicle-local space from velocity samples.
- Filter the signal and apply a small dead zone so normal numerical noise does not shake the driver.
- Map positive acceleration to a slight backward lag and deceleration/braking to a slight forward lag.
- Clamp the target angle and translation to small, visually plausible limits.
- Smoothly return to the neutral pose when acceleration settles.

### 6.3 Bump response

- Detect meaningful vertical acceleration/velocity changes while grounded, or another reliable render/physics signal already available in the controller.
- Convert the event into a short visual spring impulse, not a physics impulse.
- Scale the response by impact intensity and clamp it.
- Avoid repeated triggering from tiny terrain noise.
- Do not add raycasts, collision bodies, or new gameplay hazard logic just to animate the driver.

### 6.4 Airborne and rotation response

- Use the existing airborne state and chassis angular velocity.
- Add a small relative head/neck lag that follows vehicle rotation with a delay.
- Do not counter-rotate the driver's head to remain level with the horizon through a full flip.
- Keep the driver visually attached to the vehicle at all times.
- Reset or damp the accumulated lag smoothly when the vehicle settles.

### 6.5 Landing response

- Reuse `VehicleController.hard_landed(severity)` for the strong landing response.
- For softer touchdown, use the existing grounded transition and velocity data only if needed; ensure one landing does not trigger both the soft and hard response twice.
- Stronger severity may produce a larger initial visual offset/rotation, but all values must be bounded.
- The response should peak quickly and settle smoothly. Do not create a long uncontrolled wobble.

### 6.6 Spring/damper behaviour

Use a stable damped system for the animated local offset(s), conceptually:

```text
acceleration = (target - current) * stiffness - velocity * damping
velocity += acceleration * delta
current += velocity * delta
```

Use appropriate delta handling, clamping, and smoothing. If a different stable spring formulation is used, document it. No random shake, frame-rate-dependent drift, unbounded rotations, or non-deterministic noise.

### 6.7 Suggested tunable profile values

Expose a compact per-profile configuration for:

- Longitudinal lean sensitivity and maximum angle.
- Head/neck angular limit.
- Vertical bounce sensitivity and maximum offset.
- Airborne angular-lag sensitivity.
- Landing impulse scale.
- Spring stiffness and damping.
- Per-vehicle/category pivot locations and scale multipliers.

Start conservatively. Tune by observing the driver at the normal gameplay camera scale. Do not select large values simply to make motion obvious.

---

## 7. Runtime context and lifecycle

### 7.1 Gameplay vs preview

Because `VehicleRegistry.instantiate_vehicle()` applies the same driver rig for gameplay, home showcase, and garage contexts, the motion component must distinguish live gameplay from a static preview.

- Trace the real instantiation and activation paths in the local repository.
- Confirm how `VehicleController.is_active`, locking/freezing, and preview setup are used before relying on them as a gate.
- If `is_active` does not reliably distinguish contexts, use an explicit enable/disable call or context flag from the existing caller rather than guessing.
- In a stationary garage/home preview, do not replay acceleration, bump, airtime, or landing reactions.
- Preserve any existing showcase bob. Do not layer a second competing idle animation over it.

### 7.2 Reset and recovery

When the vehicle is reset or recovered:

- Set all driver local offsets/rotations to their neutral rest values.
- Clear spring velocities and stored acceleration samples so a teleport/reset does not create a large fake impulse.
- Ensure no previous run's landing or airborne state is carried into the next run.
- Avoid changing the existing vehicle reset/recovery physics.

### 7.3 Freeze, input-lock, and special sequences

- Ensure the motion component behaves sensibly when the vehicle is frozen or input-locked.
- Do not inject acceleration reactions while a garage preview is locked.
- Preserve the existing Heaven exit and Hell landslide/lava sequence visuals; do not introduce animation offsets that break the controlled transition.
- During lava melt, let the existing melt VFX control the relevant visuals and avoid motion updates fighting the melt tween.

### 7.4 Performance

- Keep the component lightweight; no per-frame node searches, image processing, or allocations in hot loops.
- Cache references during setup.
- Use a small number of scalar/vector calculations per frame.
- Do not add physics bodies, collision shapes, extra raycasts, or expensive animation systems unless there is a demonstrated need.
- Target the project's existing 60 FPS presentation goal and check for jitter at both stable and variable frame times.

---

## 8. Existing systems that must remain unchanged

This task is a driver presentation upgrade only. Do not modify the following systems unless a tiny integration change is strictly required for the driver visual component and is justified in the final report:

- Vehicle chassis mass, gravity, damping, and rigid-body settings.
- Wheel `RigidBody2D` settings, masses, friction, collision layers/masks, contact monitoring, and transforms.
- Pin joints, suspension softness, wheel mounts, and suspension forces/damping.
- Engine torque, reverse torque, braking torque, wheel speed, traction, and upgrades.
- Nitro force, nitro state, fuel use, and related VFX/audio logic.
- Player input mappings, touch controls, tilt controls, and input locks.
- Crash detector shapes, crash callbacks, crash timing, and game-over decisions.
- Stunt detection, airtime rewards, coins, distance, fuel, or scoring.
- Camera follow, camera shake, HUD, collectibles, road, terrain, or level generation.
- Endless, Indian Roads, Survival, Normal, Heaven, and Hell gameplay rules.

**No new head-collision gameplay, damage state, crash trigger, or hitbox is in scope.**

---

## 9. Tests and visual verification required

First inspect the existing `tests/` structure and current CI/test commands. Extend the existing test conventions; do not invent a parallel test framework.

### 9.1 Structural / automated checks

At minimum verify:

- Every currently configured vehicle can still be instantiated.
- A configured vehicle still receives exactly one `DriverRig` (no duplicate driver after rebuild/instantiate).
- `VehicleDriverRig.get_character()` behaves as expected for existing callers.
- If new multiple visual parts are added, the new visual-parts accessor returns valid unique nodes and the lava-melt integration processes them once.
- `LAYER_BEHIND`, `LAYER_WINDOW`, and `LAYER_FRONT` continue to render correctly.
- Window clipping and glass shader ordering remain correct.
- Car and bike configurations use the correct texture/profile and their configured position/scale/rotation remain respected.
- Motion values remain finite and within configured limits over long update sequences.
- Reset/recovery returns all driver offsets and spring velocities to neutral.
- No new physics body, collision shape, or force application is introduced by the driver motion component.

### 9.2 Runtime visual test matrix

Test at least one representative vehicle from each relevant category and render layer; preferably run a sweep across all registered vehicles.

| Test | What to inspect |
|---|---|
| Stationary gameplay spawn | Driver starts aligned, no startup snap or jitter. |
| Acceleration then release | Slight backward response and smooth settle. |
| Braking/deceleration | Slight forward response, no excessive nod. |
| Normal uneven terrain | Small responsive bounce, no high-frequency jitter. |
| Strong bump | Larger but controlled recoil. |
| Jump / airtime | Subtle independent lag, driver remains attached. |
| Frontflip and backflip | No detachment, no wrong-way snap, no exaggerated head spin. |
| Soft landing | Small compression and settle. |
| Hard landing | Clear but brief severity-scaled recoil. |
| Reset / recover / restart | No residual angle, offset, or spring velocity. |
| Garage and home showcase | No fake acceleration or landing motion while stationary. |
| Windowed car | No head/body pixels escaping the window mask; glass remains above driver. |
| Open-top / front-layer vehicles | No incorrect occlusion or clipping. |
| Motorcycle | Hands remain on bars; rider pivot and response look natural. |
| Hell lava melt | All driver layers melt together; no part remains behind; restore/cancel works. |

### 9.3 Before/after visual evidence

Capture comparable before/after gameplay footage or screenshots using the same vehicle, camera framing, and terrain conditions. Show at least:

1. Acceleration and braking response.
2. A bump or landing response.
3. One car and one motorcycle.
4. A window-clipped vehicle if the driver uses `LAYER_WINDOW`.

Do not claim the movement matches the original game solely because the code compiles. The final visual result must be inspected at actual in-game scale.

---

## 10. AGY implementation workflow

Follow this sequence:

1. **Check repository state.** Confirm `/home/daniel/hill-climb-V2`, current branch, latest commit, and `git status`. Do not overwrite unrelated user changes or discard uncommitted work.
2. **Re-read the local files.** Confirm the current contents of `VehicleDriverRig.gd`, `VehicleCharacterConfig.gd`, `VehicleRegistry.gd`, `VehicleController.gd`, relevant vehicle scenes, driver PNGs, and existing tests. Local code takes priority over this brief if the repository has changed; explain any difference before editing.
3. **Trace lifecycle.** Find all `VehicleRegistry.instantiate_vehicle()` call sites and determine which are gameplay vs garage/home preview. Confirm how vehicles are activated, locked, reset, and recovered.
4. **Audit visual assets.** Inspect both source PNGs at native scale. Decide and document the cleanest separation/rig method before creating animated parts.
5. **Implement the smallest modular change.** Add the reusable driver-motion component and only the necessary rig/config/effect integration. Do not rewrite `VehicleController` wholesale.
6. **Preserve lava melt.** Update the driver visual-parts handling only as required, and test both melt and cleanup/restore.
7. **Run automated tests and Godot validation.** Use the project's existing commands/CI conventions. Fix parse errors, missing resources, invalid node paths, and warnings caused by the change.
8. **Run runtime visual tests.** Test the scenarios in Section 9. Do not mark visual acceptance complete without inspecting the actual output.
9. **Review the diff.** Confirm unrelated scenes, assets, physics parameters, controls, modes, and UI were not changed.
10. **Report honestly.** List files changed, behaviour implemented, tests/commands run, runtime scenarios actually observed, known limitations, and any remaining asset work.

Do not ask the user to repeat repository details already written here. If an essential blocker is found, make safe progress on the portions that do not depend on it and report the exact blocker.

---

## 11. Definition of done

The task is complete only when all of the following are true:

- The driver is no longer visually rigid during actual driving.
- Head/neck motion is independent of the vehicle body to the extent supported by clean artwork/rigging.
- Acceleration, braking, bumps, airtime/rotation, and landing each produce the intended restrained response.
- The response feels springy and inertial, not random or continuously shaky.
- Car and motorcycle poses both remain visually correct.
- Existing placement, scale, rotation, layer order, window clipping, and glass overlay are preserved.
- Garage/home previews do not show false gameplay reactions.
- Hell lava-melt and its cleanup/restore work for every driver visual part.
- All existing vehicle physics and gameplay systems remain unchanged.
- Automated tests and the relevant Godot runtime checks pass.
- Before/after visual evidence has been inspected and the final report accurately states what was tested.

---

## 12. Expected AGY completion report

Return a concise implementation report with these headings:

1. **Root cause confirmed** — the exact reason the previous driver looked static.
2. **Implementation** — how the new component works and how the head/torso artwork was handled.
3. **Files changed** — exact project-relative paths and purpose.
4. **Vehicle coverage** — cars, motorcycles, and render layers tested.
5. **Physics safety** — confirm no vehicle/wheel physics values, forces, collision shapes, or gameplay rules were changed.
6. **Compatibility** — confirm `VehicleDriverRig.get_character()`, window clipping, preview contexts, and Hell lava-melt behaviour.
7. **Tests executed** — exact commands and results; distinguish automated tests from manual visual checks.
8. **Visual evidence** — what before/after footage or screenshots were inspected.
9. **Remaining issues** — be explicit about any texture separation, visual seam, or vehicle-specific tuning still needed.

**Final instruction:** deliver natural driver motion that supports the existing vehicle physics. Do not make the vehicle behave differently to make the character animation easier.

---

## Source files referenced during preparation

- `scripts/vehicle/VehicleDriverRig.gd` — https://github.com/bharathe47-web/hill-climb-V2/blob/main/scripts/vehicle/VehicleDriverRig.gd
- `scripts/vehicle/VehicleCharacterConfig.gd` — https://github.com/bharathe47-web/hill-climb-V2/blob/main/scripts/vehicle/VehicleCharacterConfig.gd
- `scripts/vehicle/VehicleRegistry.gd` — https://github.com/bharathe47-web/hill-climb-V2/blob/main/scripts/vehicle/VehicleRegistry.gd
- `scripts/vehicle/VehicleController.gd` — https://github.com/bharathe47-web/hill-climb-V2/blob/main/scripts/vehicle/VehicleController.gd
- `assets/vehicles/drivers/indian_driver_cabin.png` — https://github.com/bharathe47-web/hill-climb-V2/blob/main/assets/vehicles/drivers/indian_driver_cabin.png
- `assets/vehicles/drivers/indian_rider_motorcycle.png` — https://github.com/bharathe47-web/hill-climb-V2/blob/main/assets/vehicles/drivers/indian_rider_motorcycle.png
