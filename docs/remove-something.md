# TASK: COUNTRYSIDE VISUAL OVERHAUL – REMOVE UNWANTED OBJECTS, REBUILD SOIL VISUALS & UPGRADE ART QUALITY

**Project directory:** `/home/daniel/hill-climb-V2`

**GitHub repository:** [https://github.com/bharathe47-web/hill-climb-V2](https://github.com/bharathe47-web/hill-climb-V2)

**Target branch:** `main`

**Reference:** User-provided countryside gameplay screenshot with two red-circled objects.

## MAIN OBJECTIVE

Improve the Normal/Countryside environment to achieve a polished, high-quality 2D game appearance.

There are three main requirements:

1. Completely remove the two unwanted distant objects marked in the screenshot.
2. Redesign the underground soil appearance because the current soil looks flat, repetitive and visually unattractive.
3. Upgrade the countryside environment assets from basic low-detail, flat-looking artwork to detailed, polished 2D illustrations.

This is a visual improvement task. Do not redesign the gameplay or change the game mechanics.

---

# PHASE 0 – VERIFY THE PROJECT BEFORE EDITING

The working directory is `/home/daniel/hill-climb-V2 (Copy)`.

Before making changes:

1. Confirm that this exact directory exists and is the intended project.
2. Inspect `git status`.
3. Check the current branch and local HEAD commit.
4. Fetch `origin/main` and compare the local branch with the latest remote main.
5. Identify uncommitted modifications and existing work.
6. Do not overwrite, reset, discard or clean existing user changes.
7. Inspect the actual current files before relying on this task's file references.
8. Back up files that require modification.

If the specified directory does not exist, report that rather than silently switching to another project directory.

Do not merge or pull changes automatically if that could overwrite local work.

**Important:** Do not change display resolution, aspect ratio, fullscreen configuration or screen scaling.

# PHASE 1 – REMOVE THE TWO CIRCLED OBJECTS

**Primary scene:**

`scenes/environment/ParallaxEnvironment.tscn`

The two unwanted objects identified in the screenshot are:

### Object 1: Distant Windmill

Node path:

`MidHillsLayer/DistantWindmill`

Associated asset:

`assets/environment/countryside/props/distant_windmill.png`

### Object 2: Distant Farmhouse

Node path:

`MidHillsLayer/DistantFarmhouse`

Associated asset:

`assets/environment/countryside/props/distant_farmhouse.png`

### Required actions

- Completely remove the DistantWindmill node from the countryside parallax scene.
- Completely remove the DistantFarmhouse node from the countryside parallax scene.
- Remove their associated ExternalResource declarations from the scene if they are no longer used there.
- Check whether either object is spawned again by another script or scene.
- Ensure both objects remain absent during normal gameplay and repeated countryside scene loading.

### Asset deletion protection

Do not globally delete the PNG files merely because their scene instances are removed.

Search the entire project for references first.

Only remove unused scene resource references when safe. Preserve source asset files unless their removal is independently justified and approved.

**Expected result:** Neither marked object should appear anywhere in the Normal/Countryside background after the changes.

Do not remove trees, bushes, mountains, clouds, flowers or other existing scenery as part of this task.

# PHASE 2 – COMPLETE SOIL CROSS-SECTION VISUAL IMPROVEMENT

**Primary files to investigate:**

- `scripts/terrain/TerrainSegment.gd`
- `scenes/terrain/TerrainSegment.tscn`
- `resources/routes/normal_land_profile.tres` or the actual Normal profile location identified in the current project
- `assets/terrain/surfaces/countryside_earth_strata.png`
- `assets/terrain/surfaces/countryside_grass_top.png`

Verify the actual active profile and texture assignments before changing anything.

The existing implementation separates the shallow visible surface crust from the deeper visual subsoil polygon.

Preserve that architecture.

### Problems visible in the screenshot

1. The underground area looks like one large flat tan surface.
2. The lower soil lacks realistic geological variation.
3. The transition between the brown upper soil and lighter lower soil looks abrupt.
4. The soil lacks natural depth and layered structure.
5. The small stones and surface details look sparse and repetitive.
6. The overall ground cross-section looks unfinished compared with the car and HUD artwork.

### Required new soil appearance

Build a polished, detailed 2D soil cross-section with multiple natural geological layers.

**Layer A – Upper fertile soil**

- Rich dark brown earth.
- Natural organic soil texture.
- Small roots and subtle stones.
- Slight natural colour variation.
- A convincing connection to the grass surface.

**Layer B – Middle compacted earth**

- Warm medium-brown clay and compacted soil.
- Subtle irregular geological patterns.
- Natural rock fragments and small inclusions.
- More texture variation than the current flat brown layer.

**Layer C – Lower subsoil**

- Natural lighter brown and sandy-earth tones.
- Subtle geological strata.
- Small stones and mineral variations.
- Greater visual depth.
- Avoid making the entire lower region one uniform beige colour.

### Layer integration requirements

- Use organic, slightly irregular boundaries between layers.
- Layer boundaries must follow the terrain's contours.
- Avoid perfectly straight horizontal stripes.
- Avoid giant rectangular texture blocks.
- Avoid obvious texture repetition.
- Avoid sharp, artificial colour transitions.
- Add subtle ambient darkening beneath the upper soil and around deeper rock inclusions.
- Keep the lower soil readable without overwhelming the upper road.

The layers should look like a natural geological cross-section rather than three flat coloured rectangles.

### Texture quality

The existing `countryside_earth_strata.png` must be inspected.

Determine whether it can be improved or needs replacement.

Prefer detailed, seamless, high-quality textures appropriate for a polished 2D game.

Avoid blurry, stretched, pixelated or visibly repeated textures.

Maintain consistent texture scale across terrain segments.

Use world-space UV mapping or an equivalent method that prevents visible texture resets at segment boundaries.

Do not introduce visible seams when terrain segments join.

### Critical terrain protection

The existing code separates visual terrain from collision terrain.

Preserve that separation.

Do not modify:

- CollisionPolygon2D geometry.
- Generated terrain point coordinates.
- Terrain surface height.
- Terrain slope.
- Terrain segment endpoints.
- Road collision.
- Vehicle grip or friction.
- Vehicle suspension.
- Terrain physics.
- Terrain generation rules.

Do not rebuild the terrain system from scratch.

Do not restore an old full-depth GroundPolygon that hides the underground rendering.

The changes must be visual-only.

# PHASE 3 – UPGRADE THE COUNTRYSIDE ART STYLE

**Primary scene:**

`scenes/environment/ParallaxEnvironment.tscn`

**Primary script:**

`scripts/environment/ParallaxEnvironment.gd`

The current countryside background contains several flat-looking components:

- Polygon-based distant mountains.
- Simple snow-cap shapes.
- Flat-colour hills.
- Repeated forest silhouette sprites.
- Basic tree silhouettes.
- Simplified background objects.

The current appearance does not match the level of detail in the car and HUD.

### Desired art direction

Create a polished, premium-quality 2D illustrated environment.

The desired style is:

- High-quality stylized 2D artwork.
- Detailed hand-painted/cartoon textures.
- Natural shading and lighting.
- Rich but controlled colours.
- Smooth shapes and professional outlines where appropriate.
- Detailed environmental objects.
- Consistent artwork across all scenery.

**Do not turn the game into photorealistic 3D.**

**Do not use primitive low-poly-looking artwork as the final visual style.**

Do not mix unrelated art styles.

The existing game identity must remain recognizably Hill Climb V2.

## A. Mountain improvements

Improve the distant mountain artwork.

- Add natural mountain surface variation.
- Improve light and shadow.
- Introduce subtle atmospheric depth.
- Improve snow-covered peaks.
- Avoid large flat grey polygon surfaces.
- Give the mountain range more natural visual detail.

Keep the existing mountain positioning and overall composition.

## B. Hill improvements

Improve distant and near hillside artwork.

- Add natural colour gradients.
- Give hills richer surface variation.
- Improve separation between foreground and background.
- Avoid flat green polygon surfaces.
- Add subtle illustrated texture and shading.

Do not disturb the terrain gameplay path.

## C. Tree improvements

Inspect the current oak, pine, birch and other countryside tree assets.

The existing flat-looking tree silhouettes should be upgraded with more detailed 2D illustrations.

Required improvements:

- More natural leaf shapes.
- Better foliage depth.
- Natural highlights and shadows.
- Detailed trunks and branches.
- More organic tree silhouettes.
- Controlled variation between tree types.

Use a suitable variety of tree illustrations to prevent the same obvious silhouette from repeating throughout the background.

Keep trees in their existing environmental layers unless there is a justified visual reason to adjust placement.

## D. Forest depth

Improve the distant and midground forests.

- Create better separation between individual trees.
- Avoid one dark, repeated forest wall.
- Improve foliage layering.
- Introduce natural atmospheric colour variation.
- Preserve background readability.

## E. Overall visual quality

All upgraded assets must work together.

The mountain, hills, trees, bushes, ground and other countryside elements should look like they belong to one professionally illustrated game.

Do not make some assets extremely detailed while leaving nearby scenery primitive and flat.

# PHASE 4 – PRESERVE PARALLAX AND ENVIRONMENT BEHAVIOUR

Inspect `ParallaxEnvironment.gd`.

The existing environment relies on named Polygon2D nodes and parallax layers.

Preserve:

- Existing parallax scrolling behaviour.
- Motion scale.
- Layer ordering.
- Mirroring behaviour.
- Cloud movement.
- Environment positioning.
- Existing biome theme functionality.

Important script references include:

- `SkyLayer/AtmosphereHaze`
- `DistantMountainsLayer/MountainRange`
- `MidHillsLayer/HillsBody`
- `NearHillsLayer/NearHillsBody`

Do not blindly replace these Polygon2D nodes with Sprite2D nodes.

If you introduce texture overlays or new artwork, preserve the existing node types and paths expected by the script, or update the script and test all affected references properly.

The Normal, Heaven and Hell biome theme functionality must continue working.

Do not accidentally alter the appearance of Heaven or Hell while upgrading Normal land.

# PHASE 5 – ASSET CREATION AND QUALITY CONTROL

Before adding new assets:

1. Audit the existing countryside asset library.
2. Identify assets that can be reused.
3. Identify assets that genuinely need replacement.
4. Check their actual usage throughout the project.

Create new assets only when existing artwork cannot achieve the required quality.

New assets should:

- Have sufficient resolution for their actual in-game size.
- Have clean edges and proper transparency.
- Avoid blurry scaling.
- Avoid unnecessary oversized texture files.
- Use consistent lighting and colour direction.
- Match the game's existing polished cartoon style.

Store new project assets in the appropriate project asset directories.

Do not modify or overwrite the original source asset library.

Do not introduce random external assets with inconsistent visual styles.

Do not use placeholder artwork as a final implementation.

# PHASE 6 – PERFORMANCE REQUIREMENTS

The project uses Godot 4.7 and the Mobile renderer.

All visual improvements must remain compatible with the existing rendering configuration.

Requirements:

- Use sensible texture resolutions.
- Avoid excessive transparent overdraw.
- Avoid expensive full-screen shaders.
- Avoid unnecessary dynamic lights.
- Avoid unnecessary particles.
- Avoid repeated per-frame resource creation.
- Reuse and cache resources appropriately.
- Maintain smooth parallax scrolling.
- Avoid texture popping and flickering.

Do not sacrifice smooth gameplay for decorative effects.

# PHASE 7 – STRICT GAMEPLAY PRESERVATION

Do not change or redesign:

- Car appearance or vehicle mechanics.
- Vehicle physics.
- Suspension.
- Wheel movement.
- Road geometry.
- Road collision.
- Terrain collision.
- Vehicle grip or friction.
- Camera behaviour.
- HUD.
- Fuel system.
- Nitro system.
- Collectibles.
- Touch controls.
- Game progression.
- Distance calculations.
- Gameplay speed.

Do not change the gameplay terrain shape just to improve the soil artwork.

Do not modify Heaven or Hell gameplay.

Do not change the screen resolution or aspect ratio.

# PHASE 8 – IMPLEMENTATION ORDER

Complete the changes in this order.

**Priority 1 – Removal**

1. Remove DistantWindmill.
2. Remove DistantFarmhouse.
3. Verify they do not appear through another scene or script.

**Priority 2 – Soil redesign**\
4\. Inspect the active Normal terrain profile.\
5\. Improve the upper soil texture.\
6\. Introduce richer middle and lower underground layers.\
7\. Improve geological depth and natural layer blending.\
8\. Verify seamless terrain segment joins.

**Priority 3 – Background art upgrade**\
9\. Improve mountain artwork.\
10\. Improve hills.\
11\. Upgrade tree illustrations.\
12\. Improve forest depth and visual variety.\
13\. Improve overall art-style consistency.

Do not begin optional decorative enhancements before the two unwanted objects are removed and the soil improvements are completed.

# PHASE 9 – TESTING

After implementation, run the project and inspect the actual gameplay.

Verify:

1. Both circled objects are completely absent.
2. Other countryside scenery remains present.
3. Soil has clear, natural geological depth.
4. Soil layers follow the terrain contours.
5. No abrupt horizontal texture seams.
6. No visible segment-to-segment texture breaks.
7. No floating or misplaced scenery.
8. Mountains and hills render correctly.
9. Trees do not have missing or broken textures.
10. Parallax movement remains correct.
11. Biome theme changes still work.
12. Car, road, collision and gameplay behave exactly as before.

Run relevant automated tests and Godot project parsing checks.

Capture before-and-after screenshots from comparable gameplay positions.

The final screenshot should clearly demonstrate the removed objects, new soil layers and upgraded countryside artwork.

# FINAL REPORT

After completion, provide:

1. Verified project directory.
2. Git branch and commit information.
3. Local versus remote main status.
4. Exact nodes removed.
5. Asset references removed or retained.
6. Soil rendering changes.
7. New or upgraded countryside assets.
8. Files modified.
9. Gameplay preservation checks.
10. Performance observations.
11. Test results.
12. Remaining visual issues.
13. Before-and-after screenshots.

Do not claim an issue is fixed unless it has been tested in the actual game.

# FINAL INSTRUCTION

The goal is to make the countryside environment look like a polished, premium-quality 2D game.

Remove the two unwanted objects, replace the flat and unattractive soil appearance with a detailed natural geological cross-section, and upgrade the mountains, hills, trees and scenery to richer, more professional 2D artwork.

Preserve all gameplay systems and existing terrain physics.

Inspect first. Make controlled changes. Test the actual game. Do not redesign unrelated systems.
