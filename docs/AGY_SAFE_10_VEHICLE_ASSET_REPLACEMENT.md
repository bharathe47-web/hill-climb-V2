# AGY IMPLEMENTATION BRIEF — SAFE REPLACEMENT OF 10 VEHICLE BODY + WHEEL ASSETS

**Project:** `bharathe47-web/hill-climb-V2`  
**Local project path:** `/home/daniel/hill-climb-V2`  
**New source folder:** `/home/daniel/Downloads/Quailty/`  
**Scope:** Replace the old vehicle body/wheel artwork for exactly 10 registered vehicles, after a mandatory source-asset and scene preflight.  
**Mode impact:** Shared vehicle scenes are used by the existing game modes, garage and showcase. This is a vehicle-artwork replacement, not a mode-specific change.  
**Implementation role:** AGY is the builder. Preserve all unrelated systems and local user work.

---

## 0. CRITICAL ORDER OF WORK

**Do not start by copying PNGs. Inspect every source vehicle and every target Godot scene first.**

Work in this exact order:

1. Inspect the local project state and source directory without modifying anything.
2. Audit all 20 source PNGs individually and create a source-to-vehicle manifest.
3. Inspect all 10 mapped `.tscn` files, their body/wheel texture references, visual transforms, wheel mounts, collision shapes, and preview usage.
4. Produce a preflight report with PASS / BLOCKED status for every vehicle.
5. Only proceed with replacement for a vehicle when its body and wheel both pass the preflight. Do not silently skip an issue or guess a mapping.
6. Back up the exact old target assets and scene files outside the project.
7. Stage cleaned copies outside the source folder and outside the project.
8. Replace the approved assets and make only the narrowly required visual texture-reference/scale adjustments.
9. Run import, scene, garage, gameplay and regression checks.
10. Report every changed file and every check performed.

If a vehicle has an ambiguous source asset, damaged transparency, an embedded watermark/sparkle that cannot be safely removed, a body/wheel mismatch, or cannot be aligned without touching physics, **do not replace that vehicle**. Report the blocker and leave its current game assets unchanged.

Do not wait for the user when all preflight checks pass. Implement the safe vehicles. Stop only for blocked vehicles or a decision that genuinely requires the user's input.

---

## 1. LOCAL STATE AND SAFETY CHECKS

Before edits:

- Confirm `/home/daniel/hill-climb-V2` is the intended project root and contains `project.godot`.
- Confirm `/home/daniel/Downloads/Quailty/` exists and has the expected ten source folders.
- Run `git status --short --branch` and inspect local diffs. Do not assume the working tree is clean.
- Record the current branch and commit if available.
- Do not reset, stash, checkout, clean, revert or overwrite any pre-existing user modifications.
- Inspect the current local files, not just the public GitHub branch. Local files are authoritative for implementation.
- Do not modify or rename anything inside `/home/daniel/Downloads/Quailty/`.
- Do not use the uploaded archive as a substitute for checking the actual local source folder. The user's local folder is the intended source of truth.
- If the local project or source folder is missing, stop and report the exact missing path. Do not create a replacement project or invent a source path.

Use a dated backup directory outside the project, for example:

`/home/daniel/backups/hill-climb-vehicle-art-before-replacement-YYYYMMDD-HHMMSS/`

The backup must contain the old versions of every target body texture, any old wheel files that will be redirected/replaced, each modified `.tscn`, and any preview image that will be regenerated. Preserve directory structure in the backup. Do not put backups inside the Godot project.

---

## 2. SOURCE FOLDER — EXACT INPUTS

The spelling `Quailty` is intentional. Use this exact path:

`/home/daniel/Downloads/Quailty/`

Expected source tree:

```text
Quailty/
├── car_02/
│   ├── body.png
│   └── Wheel.png
├── car_04/
│   ├── body.png
│   └── wheel.png
├── car_06/
│   ├── body.png
│   └── wheell.png
├── car_07/
│   ├── body.png
│   └── wheel.png
├── car_08/
│   ├── body.png
│   └── wheel.png
├── car_10/
│   ├── body.png
│   └── wheel.png
├── car_14/
│   ├── body.png
│   └── wheel.png
├── car_15/
│   ├── body.png
│   └── wheel.png
├── car_17/
│   ├── body.png
│   └── wheel.png
└── car_25/
    ├── body.png
    └── wheel.png
```

### Filename exceptions

- `car_02/Wheel.png` has an uppercase `W`.
- `car_06/wheell.png` has an extra `l`.
- All other wheel files are named `wheel.png`.

Handle these two filenames explicitly. Normalize only the staged copy to `wheel.png`; do not rename the user's source files.

If an additional nested `Archive.zip` exists in the source folder, do not treat it as a vehicle asset. In the uploaded archive examined for this task, `Quailty/Archive.zip` was a 10,240-byte all-zero invalid ZIP. Ignore it and report it; do not extract it or copy it into the game.

---

## 3. INSPECTED SOURCE-ASSET MANIFEST

The uploaded archive's 20 PNG files were inspected. All are RGBA PNGs with alpha channels. Their dimensions are not uniform, so never assume a common body size or wheel size.

| Folder | Body image dimensions | Wheel image dimensions | Exact source wheel filename |
|---|---:|---:|---|
| `car_02` | 2620 × 1536 | 1982 × 2032 | `Wheel.png` |
| `car_04` | 3008 × 1344 | 2048 × 2048 | `wheel.png` |
| `car_06` | 1856 × 2174 | 2040 × 1982 | `wheell.png` |
| `car_07` | 2960 × 1344 | 2048 × 2048 | `wheel.png` |
| `car_08` | 2646 × 1536 | 2048 × 2048 | `wheel.png` |
| `car_10` | 2842 × 1408 | 1994 × 1984 | `wheel.png` |
| `car_14` | 2752 × 1458 | 1990 × 1984 | `wheel.png` |
| `car_15` | 3140 × 1280 | 1984 × 1990 | `wheel.png` |
| `car_17` | 2804 × 1408 | 1984 × 1998 | `wheel.png` |
| `car_25` | 3092 × 1280 | 1992 × 1984 | `wheel.png` |

The 20 source PNGs total approximately **102.4 MiB (107,375,315 bytes)** uncompressed. Measure the actual local source files again; do not assume these archive measurements are identical to the local folder.

### Visual inspection findings

The images are separate body and wheel artwork, with transparent backgrounds. The bodies generally have empty wheel arches and the wheels are standalone circular tyre/rim images. Confirm this again per vehicle in the local folder before importing.

A small isolated white four-point sparkle/mark is visible near the lower-right transparent margin of many supplied images. It appears to be an image-generation artefact/signature rather than part of the vehicle. Do not ignore it:

- Inspect all 20 files at full resolution and on a checkerboard/neutral background.
- Confirm whether each mark is disconnected from the main vehicle/wheel alpha component.
- If it is clearly isolated outside the vehicle, remove only that isolated mark from a temporary staged copy, preserving the original source file.
- Do not crop the canvas or move the vehicle/wheel while cleaning the mark.
- Do not use a broad eraser, blur, or destructive crop that could damage tyre tread, spokes, body edges or antialiasing.
- If a mark overlaps the vehicle or cannot be safely removed, block that asset and report it for a clean re-export.

### Per-file artefact flags found in the uploaded archive

The uploaded archive's alpha-component check found a separate small component consistent with the sparkle mark in:

- `car_02/Wheel.png`
- `car_04/wheel.png` (smaller isolated component)
- `car_06/wheell.png`
- `car_07/body.png` and `car_07/wheel.png`
- `car_08/body.png` and `car_08/wheel.png`
- `car_10/body.png` and `car_10/wheel.png`
- `car_14/body.png` and `car_14/wheel.png`
- `car_15/body.png` and `car_15/wheel.png`
- `car_17/body.png` and `car_17/wheel.png`
- `car_25/wheel.png`

Recheck these flags against the actual local PNGs. This list is a warning, not permission to automatically delete pixels without visual confirmation.

### Visual quality and compatibility checks

These are high-resolution, glossy/detailed illustrations. They may read more rendered/realistic than some existing outlined 2D vehicle art. Before replacing, compare each source at the actual in-game size against its existing body/wheels and check that the complete vehicle still looks coherent. Do not redraw the environment or change unrelated art to make the new vehicle fit.

Check for:

- Genuine alpha transparency (not a fake checkerboard or black background baked into the image).
- No visible sparkle, watermark, signature, stray pixel islands or unwanted shadow outside the subject.
- Full vehicle body/wheel visible with no accidental cropping.
- Body contains no baked-in wheels, tyre circles or background.
- Wheel contains one complete tyre and rim only.
- Correct left/right orientation for the current vehicle facing direction.
- Wheel is approximately circular and its visible tyre boundary is centered appropriately for rotation.
- Artwork is visually compatible with the matching vehicle and does not look like a different vehicle.

If an asset fails, do not replace its vehicle. Report the filename and reason.

---

## 4. CONFIRMED MAPPING: SOURCE FOLDER → GAME VEHICLE

The mapping below was checked against the public `main` branch `scripts/vehicle/VehicleRegistry.gd`. Verify it against the user's local `VehicleRegistry.gd` before edits.

| Source folder | Vehicle registry ID | Display name | Scene file | Existing asset folder |
|---|---|---|---|---|
| `car_02` | `mini_compact` | Mini Compact | `scenes/vehicle/MiniCompact.tscn` | `assets/vehicles/garage/car_02/` |
| `car_04` | `swat_van` | SWAT Armored Van | `scenes/vehicle/SwatVan.tscn` | `assets/vehicles/garage/car_04/` |
| `car_06` | `ice_cream_van` | Ice Cream Van | `scenes/vehicle/IceCreamVan.tscn` | `assets/vehicles/garage/car_06/` |
| `car_07` | `ambulance` | Emergency Ambulance | `scenes/vehicle/Ambulance.tscn` | `assets/vehicles/garage/car_07/` |
| `car_08` | `bigfoot_monster` | Bigfoot 4x4 Monster | `scenes/vehicle/BigfootMonster.tscn` | `assets/vehicles/garage/car_08/` |
| `car_10` | `armored_humvee` | Armored Humvee | `scenes/vehicle/ArmoredHumvee.tscn` | `assets/vehicles/garage/car_10/` |
| `car_14` | `racing_superbike` | Racing Superbike | `scenes/vehicle/RacingSuperbike.tscn` | `assets/vehicles/garage/car_14/` |
| `car_15` | `chopper_beast` | Chopper Beast | `scenes/vehicle/ChopperBeast.tscn` | `assets/vehicles/garage/car_15/` |
| `car_17` | `streetfighter_bike` | Streetfighter Bike | `scenes/vehicle/StreetfighterBike.tscn` | `assets/vehicles/garage/car_17/` |
| `car_25` | `commuter_moto` | Urban Commuter Moto | `scenes/vehicle/CommuterMoto.tscn` | `assets/vehicles/garage/car_25/` |

Do not infer mapping from names alone. Verify the local registry ID, scene path and scene texture paths match this table. If a local mapping differs, follow the local authoritative registry and report the discrepancy before replacing.

---

## 5. TARGET RESOURCE REFERENCES AND GARAGE PREVIEWS

The inspected public scenes use separate body, rear-wheel and front-wheel texture resources. Representative current references:

- Mini Compact: `car_02/body.png`, `car_02/wheel_rear.png`, `car_02/wheel_front.png`.
- SWAT Van: `car_04/body.png`, `car_04/wheel_rear.png`, `car_04/wheel_front.png`.
- Ice Cream Van: `car_06/body.png`, `car_06/wheel_rear.png`, `car_06/wheel_front.png`.
- Ambulance: `car_07/body.png`, `car_07/wheel_rear.png`, `car_07/wheel_front.png`.
- Bigfoot: `car_08/body.png`, `car_08/wheel_rear.png`, `car_08/wheel_front.png`.
- Armored Humvee: `car_10/body.png`, `car_10/wheel_rear.png`, `car_10/wheel_front.png`.
- Racing Superbike: `car_14/body.png`, `car_14/wheel_rear.png`, `car_14/wheel_front.png`.
- Chopper Beast: `car_15/body.png`, `car_15/wheel_rear.png`, `car_15/wheel_front.png`.
- Streetfighter Bike: `car_17/body.png`, `car_17/wheel_rear.png`, `car_17/wheel_front.png`.
- Commuter Moto: `car_25/body.png`, `car_25/wheel_rear.png`, `car_25/wheel_front.png`.

Verify every local `.tscn` resource line before updating.

### One wheel image per vehicle

The source set supplies one wheel image per vehicle, while each vehicle scene has separate `RearWheel/WheelSprite` and `FrontWheel/WheelSprite` nodes.

Preferred implementation:

- Create one normalized `wheel.png` per affected vehicle in its existing game asset folder.
- Reference that same `wheel.png` texture resource from both existing wheel `Sprite2D` nodes in that vehicle's `.tscn`.
- Keep both wheel nodes independent so their separate RigidBody2D rotation continues normally.
- Keep the rear and front Sprite2D visual scales independent if the original scene requires different apparent wheel sizes (especially motorcycles). Both can use the same image resource while retaining their own scale.
- Do not duplicate the same large wheel PNG into both `wheel_rear.png` and `wheel_front.png` unless the local scene architecture makes a single shared texture resource impossible. If duplication is unavoidable, report the storage cost first.
- Leave old `wheel_rear.png` and `wheel_front.png` files untouched as rollback copies until the new setup passes all tests. Do not delete old files in this task.
- Update the scene's `load_steps` and ExtResource declarations correctly if one duplicate ExtResource is removed.

### Preview images

The inspected public registry also defines separate preview paths for these vehicles:

```text
assets/vehicles/garage/car_02/car_02.png
assets/vehicles/garage/car_04/car_04.png
assets/vehicles/garage/car_06/car_06.png
assets/vehicles/garage/car_07/car_07.png
assets/vehicles/garage/car_08/car_08.png
assets/vehicles/garage/car_10/car_10.png
assets/vehicles/garage/car_14/car_14.png
assets/vehicles/garage/car_15/car_15.png
assets/vehicles/garage/car_17/car_17.png
assets/vehicles/garage/car_25/car_25.png
```

Before deciding to update them, trace the local `preview_path` consumer in the garage UI:

- If these static previews are visible in the garage or vehicle selection UI, regenerate only the ten affected previews from the updated Godot vehicle scenes (or another faithful in-project capture method) so they show the new body and wheels assembled correctly.
- Do not use the body-only source as a complete vehicle preview.
- Do not add a new UI design or modify layout/behavior.
- Do not modify `VehicleRegistry.gd` unless the local code proves a specific path correction is necessary. Prefer keeping existing preview paths.
- If the previews are unused or derived dynamically, leave them unchanged and document that finding.

---

## 6. VISUAL SCALE / ALIGNMENT — THE MOST IMPORTANT TECHNICAL STEP

The new source dimensions vary substantially (body widths roughly 1,856–3,140 px, wheel images roughly 1,982–2,048 px). Existing sprite scales were tuned for smaller, older textures. **Never blindly keep the old Sprite2D scales.**

For every vehicle, measure the old texture's visible alpha bounds and the new staged texture's visible alpha bounds. Compare the old rendered body/wheel bounds in Godot units with the new rendered bounds.

### BodySprite

- Preserve the existing vehicle body identity and overall in-game dimensions as the starting target.
- Calculate a uniform scale from the visible body alpha bounds, not simply the full PNG canvas dimensions.
- Preserve aspect ratio; do not stretch X and Y independently to force a fit.
- Account for transparent padding when aligning the visible subject to the old body's chassis/wheel mounts.
- Adjust only the BodySprite visual `scale` and, only when necessary, its visual `offset`/position by a measured amount.
- The visible wheel arches must line up with the existing front/rear wheel centres.
- Keep the driver visible and correctly seated. Do not change driver artwork, rig, seat configuration or character code.

### WheelSprite

- Calculate scale from the visible circular tyre bounds, not the entire image canvas if there is transparent padding.
- Keep the wheel's visual centre aligned with the corresponding RigidBody2D origin/pivot.
- Preserve the current visual diameter relative to its wheel collision circle as the initial target. Do not arbitrarily enlarge wheels because the source PNG is high resolution.
- Keep front and rear wheel scales independently configurable where the vehicle's existing design requires it.
- Ensure the same single wheel texture still looks correct on both front and rear positions for that vehicle.
- Do not move the physical wheel bodies to compensate for transparent padding; use Sprite2D visual offset/alignment only.

### Visual layering

- Preserve existing z-index and draw order unless a new sprite visibly requires a purely visual correction.
- Wheels must remain behind/in front of the body exactly as the original design intends.
- Preserve suspension artwork, driver drawing order, exhaust particles and all other visual nodes.
- Do not alter collision or physics to make the artwork appear aligned.

Create a per-vehicle scale/alignment table in the report with old and new BodySprite scale, old and new rear/front WheelSprite scale, and any visual offset change. Values must come from local inspection and actual rendered tests, not guessed constants.

---

## 7. ALLOWED FILE CHANGES — STRICT ALLOWLIST

Only these categories are allowed:

1. The ten affected `body.png` target textures, one per vehicle.
2. One normalized `wheel.png` target texture per vehicle.
3. The ten corresponding vehicle scene files, but only for wheel texture resource references and visual-only BodySprite/WheelSprite scale/offset adjustments required by the new artwork.
4. The ten corresponding preview images, only when the local garage code confirms they are used as static previews and they must be refreshed.
5. Godot-generated import cache/metadata required for the new PNGs, without hand-editing unrelated import settings.
6. Backup and audit artifacts outside the project.

Do not modify any other file or folder.

### Explicitly forbidden changes

Do NOT modify:

- `VehicleRegistry.gd` vehicle IDs, order, costs, stats, scene paths or preview paths (unless a proven broken reference requires a separately reported correction).
- `VehicleController.gd` or any shared vehicle controller/script.
- Engine torque, braking torque, gravity, mass, wheel mass, friction, bounce or physics materials.
- Wheel `CircleShape2D` radii or any collision resource.
- Chassis collision shape or crash detection.
- RearWheel / FrontWheel RigidBody2D position, mass, physics material, collision layer or collision mask.
- RearWheelMount / FrontWheelMount Marker2D positions.
- PinJoint2D or suspension properties.
- Suspension springs, shock absorbers or suspension visual geometry.
- Driver rig, driver artwork, character physics or seat layout.
- Controls, gameplay logic, camera, fuel, nitro or audio.
- Garage layout, buttons, navigation or economy logic.
- Terrain, roads, soil, mountains, vegetation, background, HUD or other environments.
- Any of the other nine vehicles not in the mapping table.
- Any global project setting, render setting or input map.

No broad search-and-replace across the repository. No mass edit of every vehicle scene. No file deletion or folder cleanup.

---

## 8. IMPORT AND STORAGE CHECKS

The source images total approximately 102.4 MiB before import. They are high resolution and can materially increase project/export size.

- Report the total exact source bytes from the local folder.
- Avoid duplicating the same wheel file for rear and front sprites; use one shared wheel texture resource when possible.
- Keep source PNGs lossless. Do not recompress the originals destructively.
- Do not downscale or apply lossy compression without explicit user approval.
- Inspect current Godot texture import settings for comparable existing vehicle sprites and preserve compatible filtering/mipmap/compression behavior.
- Do not change global texture import defaults.
- If platform texture compression can reduce runtime memory without visible quality loss, report the option but do not change project-wide import policy during this task.
- Report expected project storage impact and, if an Android export can be made safely, compare export size before/after. Do not claim an APK size result without actually building it.

---

## 9. VALIDATION REQUIREMENTS

### Asset-level validation

For each of the 20 source files:

- Confirm file exists and can be opened.
- Confirm PNG dimensions and RGBA mode.
- Confirm true alpha transparency.
- Record visible alpha bounds and subject-centre offset.
- Confirm no fake checkerboard, black matte or unwanted background.
- Confirm no visible sparkle/artefact remains in staged output.
- Confirm complete subject is not cropped.
- Confirm body and wheel are separate and correctly assigned.
- Save before/after hashes and file sizes.

### Scene-level validation

For all ten modified scenes:

- Scene parses and loads.
- All ExtResource paths resolve.
- Both wheel Sprite2D nodes reference the correct vehicle's shared new `wheel.png`.
- BodySprite references the correct vehicle's new `body.png`.
- Rear and front wheels remain independently rotating bodies.
- Vehicle art aligns at rest, on slopes and during flips.
- Driver remains visible and correctly positioned.
- No visible seam, clipping, detached tyre, wheel arch mismatch or oversized body.

### Garage and gameplay validation

Test all ten affected vehicles in:

1. Garage vehicle preview/selection.
2. Gameplay at normal camera zoom.
3. Gameplay at slopes and suspension compression.
4. Jump, rotation and landing.
5. Vehicle selection switching between affected and unaffected vehicles.

Also inspect the other nine unaffected vehicles to ensure there are no regressions. Do not alter them.

### Automated validation

- Use the installed Godot executable detected on the machine (`godot`, `godot4`, or the project's configured executable); do not assume a binary name.
- Run a headless editor import/parse check appropriate to the installed Godot version.
- Run existing relevant vehicle/SceneTree tests if they can be run without changing unrelated files.
- Check the output for missing resources, invalid ExtResource IDs, parse errors and import failures.
- If an automated screenshot/capture tool is already part of the project, use it. Do not add a new testing framework or modify unrelated test files.

A successful import alone is not proof of correct visual alignment. Inspect actual garage/gameplay renders.

---

## 10. ROLLBACK AND FAILURE HANDLING

- Keep the backup outside the project until the user accepts the visual result.
- If one vehicle fails, restore only that vehicle's modified scene and assets from its backup; do not roll back unrelated completed vehicles.
- Never use `git reset --hard`, `git clean`, broad checkout/revert commands or destructive cleanup.
- Do not delete the old `wheel_rear.png` / `wheel_front.png` files during this task.
- If Godot import fails, fix only the targeted import/reference issue. Do not change global project settings to suppress errors.
- If a source art problem cannot be solved safely, leave that vehicle's original game assets in place and report the blocker.

---

## 11. REQUIRED FINAL REPORT

At completion, provide:

1. Preflight status for all ten source body/wheel pairs.
2. Exact source filenames and dimensions inspected.
3. Any sparkle/artefact cleanup performed and confirmation original source files were not changed.
4. Exact vehicle-to-scene mappings confirmed locally.
5. Exact list of all changed project files.
6. Per-vehicle old/new visible bounds and Sprite2D scale/offset values.
7. Whether garage preview images were used and updated, with the evidence/path.
8. Godot import/parse/test results.
9. Garage and gameplay visual test results for each of the ten vehicles.
10. Confirmation that collision shapes, wheel mounts, joints, rigid-body physics, controls, driver systems and unrelated game modes/files were not changed.
11. Source size and estimated project/export size impact, with measurements clearly distinguished from estimates.
12. Any blocked vehicles and the reason they were not replaced.

Do not claim a test passed unless it was actually run.

---

## 12. FINAL ACCEPTANCE CRITERIA

The task is complete only when:

- Exactly the ten mapped vehicles use their corresponding enhanced body artwork.
- Each affected vehicle uses its corresponding enhanced wheel artwork on both existing wheel sprites.
- Front and rear wheels still rotate independently.
- Visual size, wheel alignment and driver visibility are correct.
- No sparkle/signature marks, checkerboard backgrounds, black mattes or stray artefacts are visible.
- Garage previews show the updated assembled vehicles wherever static previews are used.
- The nine other vehicles remain unchanged.
- Vehicle physics, collision shapes, wheel mounts, suspension, controls and gameplay behavior remain unchanged.
- No unrelated file or folder has been modified.
- The final report lists every change and every validation result.

**Core rule: upgrade only the visual body and wheel artwork for the ten confirmed vehicles. Preserve the original Godot vehicle physics and every unrelated part of the project.**
