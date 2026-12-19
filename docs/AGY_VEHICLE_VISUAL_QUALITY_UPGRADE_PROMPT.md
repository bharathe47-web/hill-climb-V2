# AGY Implementation Brief — Vehicle Visual Quality Upgrade

**Project:** `bharathe47-web/hill-climb-V2`  
**Engine:** Godot  
**Task type:** Vehicle-art enhancement only  
**Reference:** The user-attached image showing a detailed, polished red side-view car driving through a ruined environment. Use it as a **visual quality reference**, not as a vehicle design to copy.

---

## 1. Role and objective

You are the implementation builder (AGY). The user is the project owner; ChatGPT is the technical guide/reviewer.

Upgrade the visual quality of the game's existing vehicle assets from their current simpler/low-detail presentation toward a polished, premium **2D illustrated side-view game-art style** comparable in finish to the attached reference.

The user is asking for a **vehicle visual upgrade only**. This is not an environment redesign, a gameplay feature, a physics pass, or a change to the game's overall art direction.

The target is:

- Clean, well-defined vehicle silhouettes.
- More convincing body volume through controlled highlights, shadows, and panel shading.
- Richer but readable mechanical details.
- Higher-quality wheels, tyres, rims, windows, lights, bumpers, trim, and suspension details where appropriate.
- Consistent visual finish across the fleet while preserving the unique identity of every vehicle.
- Crisp rendering at the actual gameplay camera scale, not just attractive artwork when zoomed in.

Do not make every vehicle look like the reference red compact car. The reference communicates the **level of finish, shading, clarity, and detail** only. Preserve each existing vehicle's design, category, colour identity, proportions, and personality.

## 2. First inspect the real local project — do not guess paths

The public repository is:

`https://github.com/bharathe47-web/hill-climb-V2`

The repository root contains vehicle-related work under the existing `art/`, `assets/`, and `scenes/` areas, with game logic under `scripts/`. Previous repository review identified a `VehicleRegistry.gd` and individual vehicle scenes with separate body and wheel textures. Examples previously inspected include `RedHatchback.tscn` and `BlueFlameTruck.tscn`.

Before editing, inspect the **actual local working tree** and establish:

1. The current branch and working-tree status.
2. All vehicle entries registered by `VehicleRegistry.gd` (or the current authoritative registry if renamed).
3. Every vehicle scene used by the registry.
4. The exact body, front-wheel, rear-wheel, rim, trim, and other vehicle-specific texture paths referenced by those scenes.
5. Any vehicle-specific garage/shop preview images or thumbnails and the system that loads them.
6. Whether any vehicle artwork is shared by more than one vehicle or by a non-vehicle system.
7. The current sprite dimensions, transparent padding, pivots, offsets, scales, filtering, and import settings.
8. The actual player/driver sprite layering so upgraded body artwork does not cover or misalign the existing driver.

Do not assume every vehicle uses the same scene or texture layout. Follow actual scene references and registry data. Do not infer file names from display names.

### Expected fleet audit

Previous review found 19 registered vehicle entries. The following names are a checklist to reconcile with the local authoritative registry; the registry wins if names or counts have changed:

- Blue Flame Truck
- Trophy Truck
- Red Hatchback
- Mini Compact
- Convertible Roadster
- Orc Racer
- Electric Dune Buggy
- Ambulance
- Ice Cream Van
- SWAT Van
- Armored Humvee
- Bigfoot Monster
- HillClimb Monster
- Racing Superbike
- Streetfighter Bike
- Dirt Bike
- Chopper Beast
- Touring Cruiser
- Commuter Moto

Do not omit a registered vehicle. Do not create duplicate vehicles. If the local registry differs from this checklist, report the discrepancy and use the local registry as the source of truth.

## 3. Strict scope — vehicle visuals only

### Allowed changes

Only make changes directly required to improve existing vehicle artwork and correctly display it:

- Existing vehicle-specific body artwork.
- Existing vehicle-specific wheel and rim artwork.
- Existing vehicle-specific detail layers that are already part of the vehicle art pipeline.
- Existing vehicle-only garage/shop preview images, if they need to match the upgraded in-game artwork.
- A vehicle scene's texture resource reference or visual-only sprite offset, but only if required to display the upgraded artwork correctly and only after verifying the current scene structure.
- Import metadata generated automatically by Godot for a new or replaced vehicle texture, when unavoidable.

### Forbidden changes

Do **not** modify, redesign, replace, regenerate, recolour, or otherwise touch:

- Terrain, road, soil, grass, hills, rocks, trees, bushes, mountains, sky, clouds, or any environment art.
- Endless, Heaven, Hell, Indian Roads, Survival, or other world/biome assets.
- HUD, menus, buttons, icons, fonts, effects, particles, or UI layouts.
- Driver/character artwork, character physics, head/neck motion, or driver rig.
- Vehicle physics, engine, torque, braking, mass, gravity, suspension physics, wheel joints, friction, traction, handling, fuel, nitro, or crash behaviour.
- Collision shapes, collision layers/masks, rigid-body properties, wheel positions, wheel radii, joint anchors, or physical vehicle geometry.
- Camera, input, controls, game modes, terrain generation, progression, collectibles, audio, save data, or economy.
- Shared non-vehicle assets or resources.
- Unrelated scripts, scenes, folders, project configuration, tests, documentation, or build settings.

Do not refactor or clean up unrelated code while doing this task.

### No broad replacement

Never replace a shared texture merely because its name appears vehicle-related. Trace all references first. If a texture is shared with a non-vehicle object or mode, do not overwrite it. Instead create/use a vehicle-specific asset and update only the verified vehicle reference, subject to the scope above.

Do not delete original vehicle artwork. Keep a reversible backup **outside the repository** before replacing any existing file. Do not add backup folders, temporary renders, reference images, or unused exports inside the project.

## 4. Visual target and art direction

Use the supplied reference image as the target for:

- Rich but controlled hand-painted/illustrated shading.
- Readable silhouette and clean contour work.
- Natural highlights on curved metal and painted panels.
- Subtle ambient occlusion around panel joins, wheel arches, bumpers, and underbody areas.
- More dimensional tyres and rims.
- Clean glass reflections that do not hide the driver.
- Small, deliberate mechanical details that remain readable at gameplay size.
- A coherent light direction across the entire vehicle.

The game's visual style should remain recognisably 2D side-scrolling game art. Do not turn vehicles into photorealistic photographs, 3D renders, low-poly models, pixel art, or a different cartoon style.

Avoid:

- Excessively thick or inconsistent outlines.
- Plastic-looking over-glossy surfaces.
- Random scratches, rust, dirt, decals, flames, or accessories that were not part of the vehicle's identity.
- Tiny high-frequency details that become visual noise at normal gameplay scale.
- Over-dark shadows that merge wheels and chassis into one shape.
- Inconsistent highlights or shadows between body parts.
- A different camera angle or perspective from the existing side view.
- Any art that changes the vehicle's apparent size or mechanical layout.

## 5. Per-vehicle artwork requirements

Treat each vehicle as its own design. Keep its recognisable body shape, category, colour scheme, accessories, and signature parts. Do not simply apply one generic car template or recolour a single design for the full fleet.

### 5.1 Body and chassis artwork

Where appropriate to that vehicle:

- Add controlled value variation to show body volume.
- Improve panel edges, doors, bonnet/hood, roof, fenders, cabin, and rear body separation.
- Add subtle panel seams and door handles only where they fit the design.
- Improve bumpers, grille, mirrors, exhaust, steps, roof racks, roll cages, and protective bars where already present.
- Make the underbody readable without changing its physical outline.
- Keep glass areas transparent/clear enough for the existing driver to remain visible.
- Preserve the existing vehicle colour identity. Improve colour richness without changing the established palette.

### 5.2 Wheels and tyres

Wheel artwork is critical because it rotates during gameplay.

- Preserve the current wheel centre/pivot exactly unless the existing scene has a verified visual-only pivot correction approved within scope.
- Keep wheel circularity and radial symmetry clean.
- Add readable tyre tread/sidewall detail at gameplay scale.
- Improve rim depth, spokes/bolts, hub, and brake details where appropriate.
- Keep front and rear wheel variants distinct when the original vehicle uses different wheels.
- Keep tyre and rim artwork aligned so rotation does not wobble visually.
- Do not change wheel radius, wheel position, wheel collision, or physical suspension.
- Avoid directional highlights or tread marks that look broken when the wheel spins.

### 5.3 Vehicle category adaptation

- **Compact cars and roadsters:** body panel definition, window glass, headlights, grille, bumpers, door details, and appropriately sized wheels.
- **Off-road buggies and trucks:** tyres, suspension visuals, roll cage, protective bars, skid plates, chassis depth, and rugged body panels.
- **Monster trucks:** massive tyre volume, deep tread, rim depth, raised chassis and readable suspension components; preserve the existing physical wheel dimensions.
- **Utility/emergency vans:** preserve each vehicle's recognisable utility body and existing markings; refine lights, windows, bumpers, panel seams, and trim without inventing new branding.
- **Motorcycles:** preserve the existing rider visibility and bike silhouette; refine tank, fairings, engine, exhaust, forks, rims, tyres, seat, lights, and frame. Do not apply car-like details to bikes.

## 6. Technical asset requirements

Before exporting or replacing art, measure the original asset and record its dimensions and visible bounds.

For each upgraded texture:

1. Keep a transparent background wherever the current pipeline expects transparency.
2. Preserve the current canvas dimensions and transparent padding where possible.
3. If a larger canvas or higher source resolution is necessary, preserve the same visible bounds, centre, baseline, and pivot alignment in the scene.
4. Maintain the existing side-view orientation and visual scale.
5. Avoid baked-in backgrounds, ground shadows that conflict with the environment, or scenery attached to the vehicle.
6. Keep separate rotating components separate. Do not flatten body and wheels into a single sprite if the current scene rotates wheels independently.
7. Keep body and wheel layers compatible with the existing driver layering.
8. Use lossless image formats already supported by the project (normally PNG for transparent sprites); do not introduce an unsupported format or a new dependency.
9. Ensure the new art has enough resolution for the highest supported display scale, but is optimized for the actual 720p/60 FPS target and normal gameplay camera scale.
10. Avoid huge, wasteful textures. Use sensible dimensions and compression settings consistent with the project.

Do not use nearest-neighbour/pixel-art filtering for this illustrated art unless the current asset already explicitly requires it. Do not change project-wide texture filtering. Use only per-asset settings when necessary and already supported by the existing pipeline.

### Preserve geometry and alignment

The artwork must fit the existing scene's visual layout. Do not move physical parts to fit the new drawing. Validate:

- BodySprite origin, position, rotation, and scale.
- Front and rear wheel texture alignment and pivots.
- Driver position and visibility through the cabin/window.
- Vehicle body-to-wheel gaps and wheel arches.
- Existing exhaust/nitro/particle attachment points, if visible.
- Garage preview framing and cropping.

If the art cannot fit without changing physics or scene geometry, stop and report the conflict instead of changing collision or physics values.

## 7. Implementation workflow — staged, not reckless

### Phase 0 — Safety and baseline

1. Confirm the repository root and active branch.
2. Inspect `git status --short` (or equivalent local change report).
3. Do not reset, stash, discard, checkout over, or overwrite any existing user/AGY changes.
4. Make a backup of only the vehicle art files that will be replaced, outside the repository.
5. Build an inventory table of every registered vehicle, its scene, body texture, wheel textures, and preview image.
6. Record the original dimensions, pivots/offsets, and a baseline screenshot of representative vehicles in gameplay and garage.
7. Report the exact planned file list before modifying anything. If a file is shared or outside the allowed scope, exclude it and explain why.

### Phase 1 — One benchmark vehicle

Start with the **Red Hatchback** as the benchmark only if the local registry and scene confirm that it is the correct vehicle name and scene. Otherwise choose the simplest registered compact car and report the substitution.

Upgrade its body, wheel, and rim artwork to the target finish while preserving its existing design and geometry. Run it in the actual game at normal gameplay scale. Check:

- Is the silhouette still recognisable?
- Does it look more detailed without appearing visually noisy?
- Are wheel rotations visually stable?
- Is the driver still visible and correctly layered?
- Does it match the game's world style without changing the environment?
- Does it render clearly at the standard gameplay resolution?

Do not use a high-zoom art preview as the only quality check. Native gameplay size is the main judge.

If the benchmark has obvious mismatch, fix the artwork pipeline before applying it to the rest of the fleet.

### Phase 2 — Full registered fleet

Apply the approved art standard to every vehicle in the current local registry. Work category by category, but preserve individual vehicle designs. Do not skip rare vehicles or motorcycles.

Keep a progress matrix with one row per registered vehicle and columns for:

- Body artwork upgraded.
- Front/rear wheel artwork upgraded (where applicable).
- Other vehicle-specific detail layers upgraded.
- Preview image updated (where applicable).
- In-game alignment checked.
- Garage appearance checked.

A vehicle is not complete merely because a new PNG was exported. It must be correctly referenced and visually verified in the game.

### Phase 3 — Consistency and regression review

Compare all vehicles side-by-side at the same displayed size. Make the visual finish consistent, but do not make their designs identical.

Check all vehicle types in the garage and at least one gameplay scene. Confirm each texture loads without missing-resource errors and that imported assets do not cause unexpected memory or performance issues.

## 8. Validation and acceptance criteria

The task is complete only when all applicable checks pass:

### Visual quality

- Every registered vehicle has an improved, individually appropriate visual finish.
- No vehicle has been replaced by a generic recolour of another vehicle.
- Body shading, highlights, windows, wheels, and details are coherent.
- Vehicle silhouettes, proportions, colours, and identities are preserved.
- No jagged edges, unwanted halos, white boxes, black backgrounds, or visible transparent-padding artefacts.
- No body/wheel gaps, wheel wobble, incorrect wheel centres, or clipped details.
- Driver artwork remains visible and unchanged.
- The reference quality is approached without copying the reference vehicle design.

### Gameplay and technical safety

- Every registered vehicle loads in gameplay.
- Every registered vehicle loads in the garage/shop preview.
- Wheels rotate around the correct centres.
- Vehicle scale and positioning remain unchanged.
- Driver layering remains correct.
- Vehicle physics, handling, suspension, collision, controls, fuel, nitro, and crash behaviour are unchanged.
- No unrelated assets or modes have changed.
- No new missing-resource, import, script, or scene errors are introduced.
- Performance remains smooth at the existing 60 FPS target on the project's supported hardware.

### Required comparison

Capture before/after screenshots of:

1. Red Hatchback benchmark.
2. One off-road truck/buggy.
3. One utility/emergency vehicle.
4. One motorcycle.
5. The garage vehicle selection view.

Use the same camera scale and similar display conditions for fair comparison.

## 9. Stop conditions

Stop and report instead of guessing if:

- The local registry or vehicle list cannot be established.
- A texture is shared with a protected non-vehicle object.
- The only way to fit the art is to move a wheel, alter a collision shape, or change physics.
- The driver would become hidden or require driver-rig changes.
- A vehicle's original artwork or source layers are missing.
- Local uncommitted changes conflict with the proposed work.
- The required image-art tool or pipeline is unavailable.

Do not silently substitute unrelated downloaded artwork. Do not remove a vehicle to avoid upgrading it. Report any blocked vehicle explicitly.

## 10. Final report required from AGY

At completion, provide:

1. The exact local branch and baseline working-tree status.
2. The number of vehicles found in the authoritative registry.
3. A vehicle-by-vehicle completion table.
4. Every changed, created, and deleted file (deletions should normally be zero).
5. Confirmation that no environment, UI, driver, gameplay, physics, or unrelated assets were changed.
6. Import/build/runtime test results and any errors.
7. Before/after screenshots at gameplay scale.
8. Any vehicles not completed and the precise reason.

Do not claim the upgrade is complete if any registered vehicle is still using the old artwork or has not been checked in-game.

---

## Final non-negotiable rule

**Upgrade only the existing vehicle visuals. Preserve the game, the world, and the way every vehicle behaves.**

The user wants their own fleet to look like a coherent, high-quality 2D illustrated racing game collection—not a different game, not a 3D conversion, and not a terrain redesign.
