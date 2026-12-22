# AGY IMPLEMENTATION PROMPT — SAFE REPLACEMENT OF THE NEXT 4 VEHICLE ART SETS

**Project:** Hill Climb V2  
**Repository:** `https://github.com/bharathe47-web/hill-climb-V2`  
**Local project path:** `/home/daniel/hill-climb-V2` (verify this is the active project before doing anything)  
**New asset source:** `~/Pictures/Car_Quality/`  
**Task type:** Vehicle-art replacement only; repository inspection and validation required before edits.

---

## 0. Role and working rules

You are the implementation builder. The user has collected four additional enhanced vehicle body/wheel pairs after the previous vehicle-art batch. Your job is to inspect the current local repository, verify the exact scene/resource mapping, prepare safe backups, and replace only the artwork belonging to these four vehicles.

**Do not begin by copying files. Inspect first.** The mapping in this document is the expected mapping based on the current repository review, but the local working tree is authoritative. Verify it against the current `VehicleRegistry.gd`, each vehicle scene, and the resources those scenes actually load.

The user asked for a careful replacement. Do not redesign vehicles, alter their physics, or make broad cleanup changes.

### Mandatory safety rules

1. Start with a read-only audit. Do not edit anything until the source images, destinations, current scene references, and existing working-tree changes have been recorded.
2. Preserve all current user work, including uncommitted changes. Never reset, checkout, stash, clean, or overwrite unrelated changes.
3. Do not delete or rename source files in `~/Pictures/Car_Quality/`.
4. Back up every existing destination texture and every scene/preview file that must be edited to a timestamped backup directory **outside** the game project.
5. Never replace an asset merely because its filename looks similar. Confirm it is loaded by the intended vehicle scene.
6. Do not modify any other vehicle, gameplay mode, shared vehicle script, registry, physics setting, or unrelated folder.
7. If a mapping, source image, alpha channel, scale, wheel fit, or preview dependency is uncertain, stop that vehicle's replacement and report the issue instead of guessing.
8. Make the smallest possible change. Prefer replacing the existing texture at its existing resource path so scene references remain stable.
9. Do not claim success unless Godot import/validation and the relevant visual checks actually pass.

---

## 1. Exact scope: only these four vehicles

The user-provided source tree is:

```text
~/Pictures/Car_Quality/
├── blue_flame_truck/
│   ├── body.png
│   └── wheel.png
├── car_24/
│   ├── body.png
│   └── wheel.png
├── orc_racer/
│   ├── body.png
│   └── wheel.png
└── Trophy_truck/
    ├── body.png
    └── wheel.png
```

Expected vehicle mapping, to be verified locally before editing:

| Source folder | Expected vehicle | Expected scene | Key caution |
|---|---|---|---|
| `blue_flame_truck` | Blue Flame Truck | `BlueFlameTruck.tscn` | Existing wheel visuals include a separate rim-related visual node/overlay. Inspect for duplicate rim artwork. |
| `car_24` | Touring Cruiser | `TouringCruiser.tscn` | This is a motorcycle, not a car. Preserve motorcycle-specific wheel placement and proportions. |
| `orc_racer` | Orc Racer | `OrcRacer.tscn` | Check separate front/rear wheel texture references and assign the new wheel to the correct visual sprites. |
| `Trophy_truck` | Trophy Truck | `TrophyTruck.tscn` | Source folder uses uppercase `T`; repository paths may use lowercase. Verify exact case. Its existing body/wheel scales differ from other vehicles. |

**Important:** `car_24` maps to Touring Cruiser according to the previous registry audit. Do not infer its identity from the folder name alone. Reconfirm through `VehicleRegistry.gd` and the scene.

### Explicitly protected vehicles

Do not alter the following vehicles or their assets in this task:

- Mini Compact
- SWAT Armored Van
- Ice Cream Van
- Emergency Ambulance
- Bigfoot 4x4 Monster
- Armored Humvee
- Racing Superbike
- Chopper Beast
- Streetfighter Bike
- Urban Commuter Moto
- Dune Buggy
- Red Hatchback
- Convertible Roadster
- HillClimb Monster
- Dirt Bike

The first ten above were part of the earlier asset collection/replacement plan. Their current local state may differ from the plan; inspect only as needed to ensure this task does not overwrite or disturb them. Do not rework them.

---

## 2. Phase A — read-only preflight audit (mandatory)

Before copying or editing anything:

### A1. Confirm active project and working-tree state

- Confirm `/home/daniel/hill-climb-V2` exists and is the active project.
- Read `project.godot` to confirm this is the intended Godot project.
- Inspect `git status --short` if Git is available. Do not assume Git is clean.
- Record all pre-existing modified/untracked files. Do not change or remove them.
- Confirm the source folder exists at the exact path `~/Pictures/Car_Quality/` (expand `~` for the current user).
- List the four source folders and their files. Do not assume the user-entered tree is complete until checked on disk.

### A2. Verify registry and scene mapping

Inspect the current versions of:

- `scripts/vehicle/VehicleRegistry.gd`
- The four expected scenes:
  - `BlueFlameTruck.tscn`
  - `TouringCruiser.tscn`
  - `OrcRacer.tscn`
  - `TrophyTruck.tscn`

Find the exact scenes through the registry rather than guessing their directory. Record:

- Vehicle registry key/ID and display name.
- Exact scene path.
- Body `Sprite2D` node path and its current texture resource path.
- Rear wheel physics node and its wheel `Sprite2D` node path/resource path.
- Front wheel physics node and its wheel `Sprite2D` node path/resource path.
- Whether a separate rim, tire, hub, overlay, or other visual component is drawn above/below the wheel sprite.
- Existing Sprite2D scale, offset, position, rotation, centered setting, and texture filtering settings where relevant.
- Existing wheel collision shape dimensions/radii and wheel mount positions. These are read-only reference values.
- Garage/selection preview source path, if it is a separate composite image.

Do not rely on scene filenames alone. Follow every `ExtResource`/`SubResource` and relevant inherited scene reference to establish which source file is actually rendered.

### A3. Inspect all eight source PNGs

For all four `body.png` and four `wheel.png` files, inspect and record:

- File exists and can be decoded.
- Pixel dimensions and file size.
- Image mode and whether it has a real alpha channel.
- Alpha bounding box / visible-content bounding box.
- Transparent padding on each edge.
- Whether any artwork is cropped by the image boundary.
- Whether body and wheel are in the expected side-view orientation.
- Whether the body includes any wheel pixels, or whether its wheel arches are empty.
- Whether the wheel image contains a complete tyre and rim, only a tyre, or only a rim.
- Whether a generated watermark/sparkle, stray mark, unwanted detached object, background pixel, or other artefact is present.
- Whether the four-point sparkle/shine artefacts observed in earlier generated assets are present in these new images. If present, do not silently erase uncertain details; identify the artefact and request/perform only a clearly isolated, reversible cleanup on a staging copy.

Create a compact audit report before edits. Include each source file's dimensions, alpha status, visible bounding box, and identified issues.

### A4. Check visual fit before replacement

For each vehicle, compare the source body and wheel proportions with the current scene's rendered vehicle dimensions and existing wheel mounts.

Calculate proposed visual scale using the **visible content bounds**, not only the full transparent canvas dimensions. Account for transparent padding.

Do not assume all vehicles share a common scale. In particular:

- Blue Flame Truck: inspect the separate rim-related visual node. The uploaded `wheel.png` is intended to be a complete wheel asset. If it includes a rim and the legacy rim overlay would visibly duplicate it, adjust only that visual overlay (hide/retexture it or otherwise prevent duplicate artwork). Do not delete physics nodes or change wheel physics. Preserve a backup of any scene edited.
- Touring Cruiser: treat it as a motorcycle. Check front and rear wheel diameter, fork/frame clearance, body-to-wheel proportions, and wheel centre alignment. Do not use car assumptions.
- Orc Racer: check front and rear wheel resources independently. The new wheel can be reused for both visual wheel sprites only if the art/design and scale are appropriate for both existing wheel positions.
- Trophy Truck: its current wheel sprite scaling may be different from its body scaling. Calculate its body and wheel scales separately. Do not blindly copy another vehicle's values.

If the source wheel's diameter, rim design, or proportions are visibly incompatible with one axle, stop that vehicle and report the mismatch. Do not stretch a circle into an ellipse to force a fit.

---

## 3. Phase B — replacement plan and backup

After the audit, produce a per-vehicle replacement table with:

- Vehicle name and registry ID.
- Source `body.png` and `wheel.png`.
- Exact existing destination resource paths.
- Number of visual wheel sprites that will use the new wheel.
- Whether a separate old rim overlay must be adjusted.
- Whether any garage preview is known to use a separate old composite image.
- Proposed body and wheel display scales/offsets, calculated individually.
- Files that will be modified.

Then create a timestamped backup directory outside the project, for example:

```text
/home/daniel/vehicle_asset_backups/<timestamp>_four_vehicle_replacement/
```

Back up, preserving relative paths:

- Every original destination body/wheel texture that will be replaced.
- Every `.tscn` file that needs a visual-only Sprite2D scale/offset or overlay adjustment.
- Every vehicle preview image that must genuinely be updated.
- A manifest recording original paths, sizes, hashes, and corresponding backup paths.

Do not back up by modifying the original source directory. Do not place a backup directory inside the Godot project, because it could be imported as game assets.

If backup creation fails or any destination is not safely backed up, stop before making changes.

---

## 4. Phase C — replace only the intended visual assets

### General replacement rules

- Prefer copying the enhanced artwork into the exact existing texture resource path used by the corresponding vehicle scene. This keeps scene references stable.
- If current resource paths do not match the expected directory layout, use the exact paths discovered during Phase A; do not create a parallel asset tree unnecessarily.
- Keep the source folder `~/Pictures/Car_Quality/` unchanged.
- Preserve the original source image files and the backup.
- Do not modify `VehicleRegistry.gd`, common vehicle scripts, shared configuration, project settings, or physics resources.
- Do not rename nodes, move nodes, change the scene hierarchy, or replace the vehicle scene wholesale.
- Do not change body or wheel collision geometry, mass, torque, braking, friction, joints, suspension, centre of mass, wheel mount positions, or vehicle handling.

### Body replacement

- Replace only the target vehicle's body visual texture.
- Keep the existing `BodySprite` node and hierarchy.
- Adjust only the body `Sprite2D` visual scale/offset if required to fit the original body envelope and wheel arches.
- Keep the vehicle's original in-game overall length/height and wheel-arch locations as close as possible to the original.
- Do not scale the root vehicle, chassis, or physics body to compensate for a sprite mismatch.

### Wheel replacement

- The new `wheel.png` is the standalone tyre + rim artwork supplied for that vehicle.
- Use it for the existing front and rear wheel visual sprites where the scene design calls for the same wheel style.
- Retain both separate wheel physics bodies and their independent rotation.
- Adjust only the wheel visual Sprite2D scale/offset as necessary to match the original visible tyre diameter and centre at each axle.
- Do not alter wheel collision shape radius, wheel body scale, joints, axle position, suspension anchors, or physics properties.
- If separate front/rear wheels genuinely need different visual sizing, set per-sprite visual scale only and document the measured difference.
- Do not duplicate a huge wheel image file in two locations unless the scene/resource architecture requires two separate resource paths. Reuse the same wheel resource where possible.

### Blue Flame Truck — special rim overlay handling

- Inspect the complete current visual stack around `TireSprite` and `RimSprite` before editing.
- Determine whether the new wheel image already contains the rim.
- If it does, prevent the legacy overlay from drawing a second rim. Prefer adjusting/hiding only the redundant visual sprite while leaving the node available for rollback and preserving all physics.
- If the new wheel image does not include the needed rim, retain the existing overlay only if it visually matches and does not conflict.
- Document the final wheel visual stack and back up the scene before any overlay adjustment.

### Garage previews

- First determine whether each garage preview is generated from the scene or loaded from a separate static image.
- If the preview is scene-rendered, do not create a new preview asset.
- If a separate composite preview is used and becomes visibly inconsistent with the upgraded vehicle, update only that vehicle's preview image, using an approved render/export of the assembled new body and wheel artwork.
- Never modify the garage UI/layout or other vehicle previews.
- Do not fabricate a new preview from unverified scaling or mismatched wheel placement.

---

## 5. Phase D — validation after each vehicle

Do not replace all four and only then discover a common alignment error. Complete and validate one vehicle at a time.

Suggested order:

1. **Trophy Truck** — validate basic body + wheel texture replacement and per-sprite scale.
2. **Orc Racer** — validate separate front/rear visual wheel references.
3. **Blue Flame Truck** — validate its separate rim overlay and complete-wheel artwork.
4. **Touring Cruiser** — validate motorcycle-specific proportions and wheel placement.

The order may change only if the local audit identifies a safer pilot. Explain the reason before changing it.

For each vehicle, verify:

- Body and wheel are both visible and correctly layered.
- Wheel centres match the original axle centres.
- Tyres do not float, sink into, or clip through the body incorrectly.
- Body wheel arches align with both tyres.
- Front and rear wheel sprites rotate independently with their original physics wheel bodies.
- No duplicate rim, duplicate tyre, stray sparkle, watermark, background, or detached artefact is visible.
- No body or wheel is cropped at gameplay scale.
- Driver artwork remains visible and unchanged.
- Original vehicle silhouette, in-game scale, and screen placement remain consistent.
- Garage vehicle selection and gameplay spawn both display the correct replacement.

### Automated/project validation

Use the project's existing Godot version and validation workflow. At minimum:

- Run headless editor import/validation appropriate to this project.
- Check Godot output for missing resources, parse errors, invalid ext_resources, or failed texture imports.
- Open or run each affected vehicle scene and its garage selection path if the project supports it.
- Confirm the vehicle can be instantiated and its wheel/body references still resolve.
- Run existing relevant tests without modifying the test files.
- Compare the before/after visual result at actual gameplay scale, not only at full PNG resolution.

Do not claim a gameplay test passed if only a headless import was run. Clearly separate automated import validation from visual runtime validation.

---

## 6. Strictly forbidden changes

Do not modify:

- Any vehicle other than Blue Flame Truck, Touring Cruiser, Orc Racer, and Trophy Truck.
- The ten vehicles in the earlier enhancement batch.
- Dune Buggy, Red Hatchback, Convertible Roadster, HillClimb Monster, or Dirt Bike.
- `VehicleRegistry.gd` or any vehicle registration/unlock/economy logic.
- Shared vehicle scripts or shared driver/character systems.
- Chassis mass, wheel mass, torque, engine, braking, friction, gravity, damping, suspension, joints, collision shapes, wheel radius, axle mounts, or centre of mass.
- Terrain, soil, road, background, props, biome, or environment assets.
- Garage layout, UI, buttons, stats, navigation, or selection logic.
- Indian Roads, Survival, Endless, or other mode logic.
- Project settings, import defaults, renderer settings, or global texture settings.
- Any unrelated file or folder.

Do not perform broad formatting, refactoring, cleanup, asset compression, or file renaming as part of this task.

---

## 7. Rollback requirements

- Keep the backup outside the project until the user has accepted the result.
- Record exactly which assets and scene files changed.
- If a vehicle fails validation, restore only that vehicle's affected files from the backup. Do not revert unrelated local changes.
- Never use `git reset --hard`, `git clean`, blanket checkout, or mass revert commands.
- Do not delete the backup after a successful test; the user decides when it can be removed.

---

## 8. Final report required from AGY

At completion, provide a concise report containing:

1. Confirmed project root and active branch/commit, if available.
2. Initial working-tree status and pre-existing user changes preserved.
3. Source inspection results for all eight PNGs: dimensions, alpha, visible bounds, file sizes, and artefacts.
4. Verified mapping for all four vehicles and exact destination paths.
5. Backup directory path.
6. Exact list of modified files, grouped by vehicle.
7. Per-vehicle body and wheel visual scales/offsets used and why.
8. Blue Flame Truck rim-overlay decision.
9. Whether each garage preview was static or scene-generated, and whether it was updated.
10. Godot import/validation results and any runtime/visual tests actually performed.
11. Any issues that remain unresolved.
12. Explicit confirmation that all protected vehicles, other modes, physics, and unrelated assets were untouched.

If a requirement cannot be verified, mark it **NOT VERIFIED**. Do not invent results.

---

## 9. Definition of done

This task is complete only when:

- All four source pairs have been inspected and matched to the correct vehicles.
- The old body/wheel artwork for only these four vehicles has been safely backed up and replaced.
- Front and rear wheel sprites remain independently connected to their original physics bodies.
- Blue Flame Truck has no duplicate rim rendering.
- Motorcycle and truck proportions are visually correct at actual game scale.
- Garage previews, if separately stored, are consistent with the new vehicle artwork.
- Godot reports no missing or broken resources.
- The user receives an exact change report and backup location.
- No forbidden files or systems were changed.

**Primary objective: upgrade only the visual quality of these four vehicles while preserving the existing game architecture, vehicle identity, physics, and all other project content.**
