# AGY TASK: HEAVEN ENVIRONMENT – VISUAL BUG FIXES & PREMIUM CELESTIAL UPGRADE

**Project:** `/home/daniel/hill-climb-V2`

**GitHub repository:** https://github.com/bharathe47-web/hill-climb-V2

**Target branch:** `main`

**Reference:** User-provided Heaven gameplay screenshot from December 10, 2026.

## MAIN OBJECTIVE

Improve the existing Heaven environment to achieve a premium-quality, detailed 2D celestial kingdom appearance.

The screenshot reveals several presentation problems:

1. Excessive white lighting and overexposure.
2. Bridge underside alignment and architectural integration problems.
3. Flat-looking marble roadway.
4. Floating island and waterfall lacking visual depth.
5. Architectural composition and layering requiring improvement.
6. Some decorative objects have insufficient visibility against the bright background.

The objective is to improve the existing Heaven environment, not replace it with a different design.

Desired art direction: **Premium Celestial Kingdom – elegant white marble, champagne gold architecture, detailed floating islands, beautiful waterfalls, rich blue skies and soft heavenly lighting.**

This is strictly a visual improvement task.

---

# PHASE 0 – VERIFY THE CURRENT PROJECT BEFORE EDITING

**Working directory:** `/home/daniel/hill-climb-V2`

Before making any modifications:

1. Verify that the project directory exists.
2. Inspect the current Git branch.
3. Run `git status`.
4. Record the local HEAD commit.
5. Fetch and compare against `origin/main`.
6. Identify local changes and uncommitted work.
7. Inspect the actual local source files.
8. Compare the local Heaven implementation with the current public main.
9. Back up every file that will be modified.

Do not reset, clean, discard or overwrite existing modifications.

Do not automatically pull or merge changes if there is a risk of overwriting local work.

If the directory does not exist or the local project differs significantly from the expected repository, report the discrepancy rather than silently changing projects.

Confirm Godot version and Mobile renderer compatibility.

**Important:** Do not change resolution, aspect ratio, fullscreen settings or display configuration.

# PHASE 1 – REDUCE EXCESSIVE WHITE LIGHTING

**Primary files:**

- `scenes/environment/heaven/HeavenEnvironment.tscn`
- `scripts/environment/HeavenEnvironment.gd`
- `scripts/shaders/celestial_atmospheric_glow.gdshader`

## Problems observed

The screenshot shows an excessively bright white region behind the palace architecture.

- The stained-glass arch loses some of its detail.
- The columns blend into the bright background.
- Cloud details disappear in highly illuminated regions.
- The white glow dominates the environment.
- The overall scene lacks balanced contrast.

## Existing implementation to inspect

The Heaven scene currently includes:

- `CelestialSunGlow`
- `CelestialSunburstRays`
- `CelestialAtmosphericGlow` shader material
- Distant cloud layers
- Cloud-ocean layers
- Celestial cloud layers

The shader currently uses:

- `base_alpha = 0.20`
- `pulse_intensity = 0.04`
- Warm golden glow colour.
- Radial glow falloff.

Inspect the actual contribution of each effect before changing values.

## Required improvements

1. Reduce excessive white bloom.
2. Control the sun-glow intensity.
3. Refine sunburst opacity and brightness.
4. Preserve a soft golden celestial glow.
5. Make cloud details visible.
6. Improve the separation between architectural objects and the background.
7. Maintain the beautiful bright Heaven atmosphere.

Do not make Heaven dark.

Do not remove all glowing effects.

The goal is controlled, elegant illumination rather than excessive brightness.

Test each glow layer independently to identify the actual cause of overexposure.

# PHASE 2 – FIX THE HEAVEN BRIDGE AND ITS UNDERSIDE

**Primary files:**

- `scripts/terrain/TerrainSegment.gd`
- `scenes/terrain/TerrainSegment.tscn`

**Existing relevant implementation:**

`BridgeFacade`

`ConnectingFascia`

`ViaductArch_` modules

`PierCap_` modules

The current public main generates the bridge facade dynamically for Heaven and Hell.

Its implementation uses a continuous fascia line and modular arch sprites. The current arch calculation uses approximately 540px nominal modules and a 16px fascia line.

Verify the local implementation before relying on these dimensions.

## Problems observed

- The underside bridge architecture appears visually fragmented.
- Some arch sections look like independent components.
- The transition between the horizontal road deck and arch structures needs better integration.
- Some supporting structures have inconsistent visual depth.
- The overall bridge underside does not look like one continuous architectural structure.

## Required improvements

### A. Continuous bridge fascia

- Make the underside fascia visually continuous.
- Eliminate visible gaps between adjacent terrain segments.
- Ensure that the fascia follows the road contour.
- Improve shading and depth.
- Avoid excessively thick decorative outlines.

### B. Arch integration

- Inspect the existing `heaven_viaduct_arch_cutout.png`.
- Ensure every arch connects naturally to the bridge underside.
- Correct alignment and scale at module boundaries.
- Avoid stretching or distorting the arch texture.
- Avoid visible gaps and overlapping edges.
- Maintain a consistent architectural style.

### C. Supporting architecture

- Improve the appearance of decorative support caps.
- Ensure support details align with the bridge deck.
- Maintain consistent gold detailing.
- Make the bridge look structurally continuous.

### Critical requirements

Do not change:

- Terrain surface coordinates.
- Collision polygons.
- Road geometry.
- Platform thickness.
- Vehicle physics.
- Suspension.
- Existing gameplay movement.

This is a rendering and architectural presentation task only.

Do not remove the dynamic bridge generation system or replace it with a completely unrelated bridge design.

# PHASE 3 – UPGRADE THE MARBLE ROAD SURFACE

**Primary implementation:** `scripts/terrain/TerrainSegment.gd`

**Existing asset:**

`assets/environments/heaven/architecture/heaven_marble_deck_inlaid.png`

Inspect the existing Heaven deck texture and how it is applied to the terrain surface.

## Problems observed

- The road surface looks too flat and plain.
- The white surface lacks visible marble material depth.
- Gold diamond decorations repeat too regularly.
- The roadway could look more like a premium architectural marble bridge.

## Required appearance

Create a refined ivory marble road with:

- Subtle natural marble veining.
- Soft cream and ivory colour variation.
- Elegant champagne-gold inlays.
- Natural surface highlights.
- Subtle edge shading.
- Clean and consistent decorative detailing.

The road should feel premium, elegant and solid.

### Important design rules

- Preserve the current general roadway design.
- Do not make the road excessively reflective.
- Do not add distracting patterns.
- Avoid excessive gold decorations.
- Do not create a bright white surface that loses all detail.
- Do not make the road slippery-looking through unrealistic visual effects.

The road must remain clear and readable while driving.

# PHASE 4 – IMPROVE THE FLOATING ISLANDS AND WATERFALLS

**Primary scene:**

`scenes/environment/heaven/HeavenEnvironment.tscn`

**Existing assets:**

- `assets/environments/heaven/architecture/heaven_floating_island_left.png`
- `assets/environments/heaven/architecture/heaven_floating_island_right.png`

Inspect both island textures and their placement within `FloatingIslandsLayer`.

## Problems observed

- The floating island appears somewhat hazy.
- The island edges blend into the clouds.
- The waterfall lacks enough visual separation.
- The distant island details appear weak.

## Required improvements

### Floating islands

- Improve visual edge definition.
- Introduce stronger separation from surrounding clouds.
- Improve rock and vegetation detail where necessary.
- Preserve the existing floating-island identity.
- Improve the visual depth of the island.

### Waterfalls

- Improve the water's shape and visual continuity.
- Add natural light-blue and white highlights.
- Make the water visually distinct from surrounding clouds.
- Preserve an elegant, flowing waterfall appearance.
- Avoid excessive glow or overly bright white water.

### Important

Do not replace both floating island assets automatically.

Inspect their existing quality first. Reuse suitable artwork and improve only what needs improvement.

Keep the islands in their existing environmental layer unless code inspection demonstrates a genuine layering problem.

# PHASE 5 – IMPROVE HEAVEN ARCHITECTURE

**Primary scene:**

`scenes/environment/heaven/HeavenEnvironment.tscn`

**Existing assets:**

- `assets/environments/heaven/architecture/heaven_column_corinthian_gold.png`
- `assets/environments/heaven/architecture/heaven_golden_archway.png`
- `assets/environments/heaven/architecture/heaven_arch_stained_glass.png`
- `assets/environments/heaven/architecture/heaven_grand_palace_detailed.png`
- `assets/environments/heaven/architecture/heaven_palace_entablature.png`

Inspect these existing architecture assets.

The scene currently has:

- `DistantPalaceLayer`
- `MidPalaceArchitectureLayer`
- `Entablature1`
- `Entablature2`
- `StainedGlassArch1`
- `StainedGlassArch2`
- `Column0`
- `Column1`
- `Column2`
- `Column3`

## Problems observed

- The palace dome on the left is partially outside the visible composition.
- Large columns dominate certain portions of the view.
- Some structures appear to intersect or overlap in an awkward manner.
- Gold and ivory architecture could have better depth and consistent shading.

## Required improvements

- Improve architectural composition.
- Check whether columns overlap the roadway or other environmental objects.
- Ensure capitals and shafts align naturally.
- Improve the depth between columns, stained-glass arches and palace background.
- Refine gold and marble colour consistency.
- Avoid objects appearing accidentally cropped at their texture edges.
- Keep the existing architecture recognizable.

Do not blindly move all architecture.

The parallax positioning must remain correct.

Only correct placement or scaling when the actual rendered scene demonstrates a visual problem.

# PHASE 6 – CLOUDS AND ATMOSPHERE

**Primary scene:**

`scenes/environment/heaven/HeavenEnvironment.tscn`

**Primary script:**

`scripts/environment/HeavenEnvironment.gd`

Existing layers:

- `DistantCloudsLayer`
- `CloudOceanLayer`
- `CelestialCloudsLayer`

The Heaven environment already has cloud-drift animation.

Preserve the existing motion behaviour.

## Required improvements

- Improve depth separation between cloud layers.
- Prevent cloud highlights from disappearing into the sun glow.
- Improve cloud edge definition.
- Reduce unnecessary opacity overlap.
- Maintain soft atmospheric gradients.
- Make clouds feel naturally distributed.
- Preserve the bright blue heavenly sky.

Do not fill the entire screen with white cloud effects.

Do not add unnecessary fog that obscures the architecture or gameplay.

# PHASE 7 – DECORATIVE DETAILS AND READABILITY

Inspect the existing:

- `NearFloraLayer`
- Flower sprites.
- `CelestialSparkles`
- `DoveFlockLayer`
- `CelestialCloudsLayer`

Improve the overall presentation through carefully controlled decorative detail.

### Suggestions

- Better placement of flowers.
- Natural variation in the celestial garden.
- Refined sparkle appearance.
- Improved contrast for small decorative objects.
- Better visual separation between the palace and the floating island.

Inspect the trophy-like decorative object visible on the right side of the reference screenshot.

Determine which scene or system owns it before making any changes.

If it is only background decoration, improve its visibility.

If it is an actual gameplay collectible, preserve its functionality, collision, collection behavior and existing visual identity.

Do not change collectible logic or pickup detection.

# PHASE 8 – ANIMATION AND PARALLAX PROTECTION

**Primary script:**

`scripts/environment/HeavenEnvironment.gd`

Preserve existing behaviour:

- Cloud drift.
- Distant cloud movement.
- Dove flock movement.
- Gentle dove bobbing.
- Visibility culling.
- Animated sprite playback.
- Environment activation and deactivation.
- Parallax layer motion.

The existing scene uses `ParallaxBackground` and multiple `ParallaxLayer` nodes.

Do not replace this system with a static background image.

Do not break the existing environmental animation functionality.

Verify that environment activation and reactivation do not leave particles or animations stuck.

# PHASE 9 – ASSET QUALITY CONTROL

Before creating or replacing assets:

1. Inspect the existing Heaven asset directory.
2. Identify reusable assets.
3. Identify genuinely low-quality artwork.
4. Identify assets causing specific visual problems.
5. Verify their references throughout the project.

Existing source asset directory:

`assets/environments/heaven/`

Potential asset categories:

- `architecture/`
- `decorations/`
- `decorations/flowers/`
- `vfx/clouds/`
- `vfx/particles/`
- `vfx/light_masks/`
- `wildlife/`

### New asset quality

All upgraded assets must match a premium stylized 2D art direction.

Use:

- Detailed illustrated textures.
- Clean transparency.
- Natural highlights and shadows.
- Consistent lighting direction.
- Detailed marble and gold materials.
- Smooth and well-defined edges.

Avoid:

- Primitive low-poly-looking artwork.
- Blurry textures.
- Unrelated art styles.
- Overly realistic assets mixed with cartoon assets.
- Excessively bright textures.
- Placeholder artwork.

Do not modify the original source asset library.

Keep generated or imported project assets inside the project's appropriate asset directories.

Do not overwrite original assets without checking their references and preserving backups.

# PHASE 10 – PERFORMANCE PROTECTION

The project uses Godot 4.7 and the Mobile renderer.

All visual changes must remain compatible with the existing rendering configuration.

Requirements:

- Avoid expensive screen-space effects.
- Avoid excessive transparent overdraw.
- Avoid unnecessary dynamic lighting.
- Keep sparkle particle counts controlled.
- Avoid large overlapping glow textures.
- Avoid unnecessary per-frame object creation.
- Reuse and cache textures and materials.
- Keep shaders lightweight.
- Maintain smooth parallax and animation.

Do not sacrifice gameplay smoothness for decorative effects.

# PHASE 11 – STRICT GAMEPLAY PRESERVATION

Do not modify:

- Car physics.
- Vehicle handling.
- Suspension.
- Wheel movement.
- Road collision.
- Terrain collision.
- Terrain surface positions.
- Terrain slope.
- Fuel.
- Nitro.
- Collectibles.
- HUD.
- Touch controls.
- Camera behavior.
- Gameplay speed.
- Biome progression.
- Heaven entry and exit mechanics.

Do not redesign Normal land or Hell.

Do not replace the Heaven gameplay route.

Do not change the existing bridge collision or road dimensions.

Do not change resolution or aspect ratio.

# PHASE 12 – IMPLEMENTATION ORDER

Work in this order.

## Priority 1 – Critical corrections

1. Reduce excessive white lighting.
2. Improve bridge underside alignment.
3. Fix bridge arch and fascia integration.
4. Improve marble roadway appearance.

## Priority 2 – Environment improvement

5. Improve floating island definition.
6. Improve waterfall visibility.
7. Improve architectural composition.
8. Improve cloud depth and atmospheric contrast.

## Priority 3 – Final polish

9. Refine decorative flowers.
10. Improve sparkles and small visual details.
11. Optimize the complete Heaven scene.

Do not start with optional decoration before completing the critical visual corrections.

# PHASE 13 – TESTING AND VISUAL VERIFICATION

Run the actual game and inspect Heaven gameplay.

Test:

1. Entering Heaven from Normal land.
2. Driving across the Heaven bridge.
3. Driving on curved and sloped bridge sections.
4. Passing beneath the visible bridge arch sections.
5. Observing the floating islands.
6. Observing the palace and columns.
7. Cloud animation.
8. Dove animation when enabled.
9. Heaven environment deactivation and reactivation.
10. Exiting Heaven into the next biome.

Check for:

- Excessive white exposure.
- Visible architectural gaps.
- Misaligned columns.
- Stretched arches.
- Broken bridge joints.
- Floating or disconnected architecture.
- Incorrect z-order.
- Blurry or missing textures.
- Flickering.
- Excessive glow.
- Cloud overlap.
- Rendering performance drops.

Run Godot parsing checks and relevant automated tests.

Capture before-and-after screenshots of identical gameplay areas.

# FINAL REPORT

After implementation, provide:

1. Confirmed local project directory.
2. Git branch and commit comparison.
3. Root causes identified.
4. Files modified.
5. Assets replaced or created.
6. Lighting corrections.
7. Bridge corrections.
8. Architecture upgrades.
9. Floating island and waterfall upgrades.
10. Performance observations.
11. Automated test results.
12. Remaining visual problems.
13. Before-and-after screenshots.

Clearly distinguish completed work from incomplete work.

Do not claim a visual problem is fixed without checking the actual rendered game.

# FINAL INSTRUCTION

Do not redesign Heaven from scratch.

Preserve its existing celestial identity.

The goal is to transform the existing Heaven environment into a premium-quality 2D celestial kingdom through better lighting, detailed white marble architecture, elegant golden bridge design, beautiful floating islands, waterfalls and properly layered clouds.

Inspect the current project first, identify the actual causes, make controlled visual improvements and verify everything in gameplay.

**Preserve all existing gameplay functionality and physics.**