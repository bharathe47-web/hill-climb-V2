# HELL BIOME – VISUAL INVESTIGATION, BUG FIXES & ART-QUALITY UPGRADE PLAN

**Project:** Hill Climb V2  
**Local project directory for AGY:** `/home/daniel/hill-climb-V2`  
**GitHub repository:** https://github.com/bharathe47-web/hill-climb-V2  
**Branch to compare against:** `main`  
**Reference:** User-provided Hell gameplay screenshot (10 December 2026) and previously supplied `hell_exit_rising_lava.mp4` where relevant.  
**Task type:** Visual investigation and controlled visual upgrades only.

---

## 1. Objective

Improve the Hell biome so that the playable road and its supporting terrain visually match the quality of the detailed Hell environment artwork.

The screenshot already has a strong visual identity: a blood-red sky, large red moon, skull-shaped volcanic mountain, lava waterfalls, hanging cages, chains, torches and a dramatic bridge. Preserve this identity. The main improvement target is the **playable road and its visible underside**, which currently reads too much like a repeated racing-track / masonry construction rather than a natural volcanic route.

The intended result is a polished 2D illustrated volcanic environment with:

- A dark volcanic-rock road surface with believable molten channels and cracks.
- A restrained, integrated molten edge instead of a dominant repeated stripe.
- Natural-looking volcanic subsoil rather than obvious bridge masonry repeated as terrain.
- Better material separation between the playable road, its structural underside and the background architecture.
- Existing Hell background artwork retained as the visual identity of the biome.
- No changes to gameplay physics, collision, vehicle behaviour or biome progression.

This is **not** a request to rebuild Hell from scratch, make the game 3D, or replace every Hell asset.

## 2. Repository verification – current public `main`

The public repository was opened and the current default branch displayed as `main`. The repository page showed 122 commits at the time of inspection. The project configuration identifies Godot `4.7` and the `Mobile` renderer. The project main scene is `scenes/main/Main.tscn`, which delegates runtime setup to `scripts/core/Main.gd`.

The public repository can be inspected here:

- Repository: https://github.com/bharathe47-web/hill-climb-V2
- Project configuration: https://github.com/bharathe47-web/hill-climb-V2/blob/main/project.godot
- Main scene: https://github.com/bharathe47-web/hill-climb-V2/blob/main/scenes/main/Main.tscn

**Important limitation:** This inspection verifies the publicly visible `main` source, not the contents or Git status of the user's local working copy. AGY must verify the local directory, branch, commit and uncommitted changes before editing. Do not assume the local copy is identical to remote `main`.

### 2.1 Confirmed active terrain-profile wiring

`TerrainGenerator.gd` exports the Normal, Heaven and Hell profiles and preloads:

- `res://assets/terrain/profiles/normal_land_profile.tres`
- `res://assets/terrain/profiles/heaven_terrain_profile.tres`
- `res://assets/terrain/profiles/hell_terrain_profile.tres`

It also selects the profile for the world biome. This means the Hell profile resource is not merely an unrelated file: it is part of the current terrain-generator configuration.

Source: https://github.com/bharathe47-web/hill-climb-V2/blob/main/scripts/terrain/TerrainGenerator.gd#L54-L68

### 2.2 Confirmed Hell profile texture assignments

`assets/terrain/profiles/hell_terrain_profile.tres` currently assigns:

- `ground_texture` → `res://assets/environments/hell/architecture/stone_terrain/hell_volcanic_brick_surface.png`
- `subsoil_texture` → `res://assets/environments/hell/architecture/hell_bridge/stone_bridge_masonry.png`
- `surface_friction` → `0.95`

`BiomeTerrainProfile.gd` also contains `create_hell_profile()` with the same ground and subsoil asset paths and friction value.

Source files:

- https://github.com/bharathe47-web/hill-climb-V2/blob/main/assets/terrain/profiles/hell_terrain_profile.tres
- https://github.com/bharathe47-web/hill-climb-V2/blob/main/scripts/terrain/BiomeTerrainProfile.gd#L98-L124

**Implementation warning:** Check how the active runtime profile is created/assigned before changing both the `.tres` resource and factory method. Avoid editing only one source while the other path remains active or divergent.

### 2.3 Confirmed road rendering in `TerrainSegment.gd`

The current public `TerrainSegment.gd` contains these Hell-specific visual decisions:

- Hell is identified by `biome_type == 2` or a profile name beginning with `Hell`.
- The Hell ground and subsoil textures are loaded from the active `BiomeTerrainProfile`.
- Hell uses a `56.0` pixel visual surface-band depth.
- The collision polygon represents the full terrain body, while the visible textured road crust is drawn as a shallow surface band and the underground material is rendered separately by `SubsoilPolygon`.
- The code comments explain that an older full-depth textured road polygon caused a large slab to hide the underground layer. Preserve the current separation between collision geometry, the shallow visual crust and the visual subsoil.
- The Hell underground uses six gradient stops and world-position-based UV/modulation values.
- The road contour is drawn by `grass_line` as a textured `Line2D` with width `14.0`, using `TEX_HELL_MOLTEN_RIM` (`molten_lava_racing_track.png`) in tile mode.

Relevant source ranges:

- Hell texture constants: https://github.com/bharathe47-web/hill-climb-V2/blob/main/scripts/terrain/TerrainSegment.gd#L451-L455
- Hell profile detection and texture selection: https://github.com/bharathe47-web/hill-climb-V2/blob/main/scripts/terrain/TerrainSegment.gd#L581-L615
- Surface band sizing: https://github.com/bharathe47-web/hill-climb-V2/blob/main/scripts/terrain/TerrainSegment.gd#L652-L674
- Separate subsoil visual polygon and layered Hell rendering: https://github.com/bharathe47-web/hill-climb-V2/blob/main/scripts/terrain/TerrainSegment.gd#L850-L903
- Molten contour line: https://github.com/bharathe47-web/hill-climb-V2/blob/main/scripts/terrain/TerrainSegment.gd#L1120-L1141

### 2.4 Confirmed Hell bridge-facade generation

`TerrainSegment.gd` dynamically builds a bridge facade when the segment is Heaven or Hell. The current Hell facade includes:

- A continuous `ConnectingFascia` `Line2D` with a width of `16.0` pixels.
- Arch modules with a nominal spacing target of approximately `540.0` pixels.
- Hell arch sprite resource `TEX_HELL_BRIDGE_ARCH`, loaded from `hell_volcanic_bridge_arch.png`.
- Arch sprites scaled to the calculated span.
- Pier-cap `Line2D` elements with a width of `12.0` pixels and a molten-orange colour.
- Animated Hell torches placed at generated support positions.

Source:
https://github.com/bharathe47-web/hill-climb-V2/blob/main/scripts/terrain/TerrainSegment.gd#L1011-L1084

**Important:** The screenshot's repeated bright bands may be a combined visual result of the ground texture, the 14px molten contour, the 16px connecting fascia, the arch artwork and the pier-cap lines. Do not assume one texture is the sole cause. AGY must inspect the actual render order and identify which layer produces each visible stripe before changing it.

### 2.5 Lava-wave shader ownership – do not confuse it with the road

`molten_lava_flow.gdshader` is preloaded by `LavaRiverHazard.gd` and assigned to the lava hazard's deep/foreground lava surfaces. `HellExitLavaWave.gd` inherits from `LavaRiverHazard` and uses its lava material for the wave visual.

The current 14px Hell road contour in `TerrainSegment.gd` is a textured `Line2D`; the checked source does **not** show that it is already using `molten_lava_flow.gdshader`.

Sources:

- https://github.com/bharathe47-web/hill-climb-V2/blob/main/scripts/environment/hazards/LavaRiverHazard.gd#L7-L12
- https://github.com/bharathe47-web/hill-climb-V2/blob/main/scripts/environment/hazards/LavaRiverHazard.gd#L93-L128
- https://github.com/bharathe47-web/hill-climb-V2/blob/main/scripts/shaders/molten_lava_flow.gdshader

Do not tell AGY to simply attach this shader to the road without first checking the road's `Line2D`/`CanvasItem` material compatibility, texture coordinates, expected appearance and Mobile-renderer cost. Reuse may be appropriate, but it must be a deliberate, tested choice.

### 2.6 Rising lava – code-confirmed, but not visible in the still screenshot

`HellExitLavaWave.gd` currently:

- Hides the inherited flat basin/deep/foreground strips for the chase-wave presentation.
- Builds a `WaveCrestWall` polygon from 24 crest steps.
- Adds seeded random crest variation plus a sine variation.
- Uses the foreground lava texture and inherited lava material on the wall.
- Adds a highlighted `WaveCrustRidge`, a leading glow sprite and cinder/ember particle effects.
- Sets a tall collision envelope in `_setup_wave_front_visuals()`.

Source:
https://github.com/bharathe47-web/hill-climb-V2/blob/main/scripts/environment/hazards/HellExitLavaWave.gd#L80-L185

The supplied still screenshot does not show the rising wave in action. Therefore, any wave-silhouette changes are a **separate secondary investigation**, to be checked against the previously supplied gameplay video or a fresh in-game recording. The wave's collision envelope, timing and chase behaviour must not be changed for a visual-only task.

### 2.7 Environment tinting – shared system

`ParallaxEnvironment.gd` contains the `set_biome_theme()` logic for Heaven, Hell and Normal. The Hell branch changes the tint of atmosphere haze, mountain layers, forest art and hill polygons. This is a shared biome system. Do not alter it casually while solving the playable road material problem.

Source:
https://github.com/bharathe47-web/hill-climb-V2/blob/main/scripts/environment/ParallaxEnvironment.gd#L59-L99

The supplied screenshot's large Hell illustration should be preserved. If AGY proposes changing the background or its tint, it must identify the active scene/resource that actually renders the pictured background in the current project and demonstrate the need with a before/after capture. Do not infer that `ParallaxEnvironment.tscn` is the source of every Hell backdrop element.

---

## 3. Visual investigation findings

This section distinguishes direct screenshot observations from source-confirmed implementation facts.

### 3.1 Main issue: playable road reads like a striped racing track

**Observed in screenshot – high priority.**

The road at the bottom has multiple repeated orange/red bands and a highly regular pattern. The bright parallel lines dominate the road silhouette, making the surface read more like a decorated racing track or layered bridge deck than a dangerous volcanic path.

**Source paths to inspect:**

- `scripts/terrain/TerrainSegment.gd`
- `assets/terrain/profiles/hell_terrain_profile.tres`
- `assets/environments/hell/architecture/stone_terrain/hell_volcanic_brick_surface.png`
- `assets/environments/hell/architecture/stone_terrain/molten_lava_racing_track.png`
- The generated bridge facade and its child nodes (`ConnectingFascia`, `ViaductArch_*`, `PierCap_*`).

**Required fix:** Build a clear material hierarchy. The driving surface should be visually readable first; molten channels should be secondary accents; structural underside details should sit below and not visually merge with the driving surface.

Do not merely darken the whole scene or add a brighter orange outline. That would preserve the underlying problem.

### 3.2 Ground surface material looks too much like regular masonry

**Observed in screenshot and source-confirmed – high priority.**

The current Hell ground profile uses `hell_volcanic_brick_surface.png`. The screenshot's repeated regular linework/brick-like appearance conflicts with the organic lava and volcanic background artwork.

**Required fix:** Replace or materially improve the Hell ground surface artwork so it reads as dark volcanic stone with irregular molten channels, not repeated brick paving.

Preferred visual ingredients:

- Dark charcoal basalt/obsidian base.
- Irregular, non-uniform cracks.
- Narrow molten seams with variation in width and brightness.
- Localized red, orange and occasional yellow-hot areas.
- Cooled dark crust separating the molten channels.
- Natural edge wear and subtle rock relief.
- Seamless tiling without obvious repeated motifs.

The road must not become a fully orange/yellow glowing strip. Keep enough dark surface visible for vehicle and coin readability.

### 3.3 The molten contour is too regular/prominent

**Source-confirmed rendering choice; screenshot appearance needs in-game verification – high priority.**

The current Hell `grass_line` uses a 14px tiled texture line along the generated terrain surface. This is a major candidate for the bright repeating rim in the screenshot.

**Required fix:** Evaluate a thinner or less visually dominant molten contour, or replace the tiled strip with a more organic edge treatment. Preserve antialiasing and smooth line joins. The final edge should look like heat escaping through cracks in volcanic rock, not like a continuous track-marker stripe.

Do not decide the final width from a guess. Compare current and proposed renders at the same in-game camera position and normal gameplay zoom. The user has explicitly said not to spend effort on recording resolution/aspect-ratio changes; this task is about the in-game art only.

### 3.4 Underground / road underside needs a clearer volcanic material identity

**Observed in screenshot and source-confirmed – high priority.**

The area beneath the road is visually busy and reads as repeating masonry/bridge construction. The active Hell profile assigns `stone_bridge_masonry.png` as the subsoil texture, while `TerrainSegment.gd` also applies a Hell multi-stop vertical gradient and generated bridge-facade elements.

**Required fix:** Distinguish three visual systems instead of making them look like one pattern:

1. **Driving crust:** dark basalt/obsidian and molten channels.
2. **Natural volcanic subsoil:** irregular layered rock, fractured basalt and deep shadow.
3. **Architectural bridge elements:** only where the intended bridge design requires them; use recognisable arch/support structure, not a masonry texture repeated across every underground area.

Use natural rock strata, irregular fractures and depth shading. Avoid straight horizontal stripes, repeated rectangular blocks and a uniform stone-wall look.

Do not delete the bridge architecture. Only adjust the visual material roles and how those elements meet the terrain.

### 3.5 Bridge facade and repeated structural trim need integration

**Source-confirmed – medium/high priority.**

The terrain script procedurally adds a fascia, arch sprites, pier caps and torches for both Heaven and Hell. This is intentional architecture and must not be removed blindly.

**Required fix:** Inspect whether the Hell arch sprite, fascia and orange pier caps align visually with the Hell road texture. Reduce duplicated trim or repeated banding only where it causes the track-like appearance. Keep arch openings, supports and torches readable and correctly positioned.

The separate scenic bridge visible in the Hell screenshot is part of the environment composition and should be preserved unless inspection proves a specific defect.

### 3.6 Background atmosphere is strong; preserve it

**Observed in screenshot.**

The blood moon, skull mountain, lava waterfalls, cages, chains, distant bridge and red sky form a strong Hell identity. The horizon has strong orange haze, but the screenshot alone does not prove a bug.

**Required treatment:** Preserve the red/orange colour language and the existing background artwork. If the playable road gets lost against the background, improve local contrast around the road and foreground separation first. Only adjust shared biome tint values if the active source and a before/after test show a genuine readability problem.

Do not replace the skull mountain, moon, waterfall, cages, chains, torches or main scenic bridge as part of this task.

### 3.7 Rising lava wave should be a separate visual pass

The previous video showed the Hell exit/rising-lava context; the supplied still image does not show the wave. The code currently constructs a jagged 24-step polygon crest and multiple glow/particle layers.

After the road and ground fixes, inspect the wave against the prior video. If it still looks like a flat/jagged wall, improve only the visual silhouette and surface layering: natural uneven crest, less triangular spikes, layered magma body, dark cooled crust, controlled incandescent edge and restrained cinders. Preserve collision, timing and chase behaviour exactly.

---

## 4. Target art direction

The desired direction is **premium stylized 2D volcanic illustration**, matching the high-detail Hell backdrop. Do not switch to 3D or photorealistic rendering.

### Road surface

- Mostly dark charcoal/basalt foundation.
- Organic molten channels and cracks, not parallel racing stripes.
- Red-orange glow with restrained yellow-hot centres.
- Variation in crack size, spacing and branching.
- Subtle surface texture and cooled crust.
- Edge glow integrated with the surface material.

### Underground volcanic strata

- Darker near the surface, with depth fading toward near-black.
- Irregular layer boundaries that do not resemble brick courses.
- Distinct basalt/obsidian rock shapes and fractured strata.
- Selective magma seams, not a full orange wall.
- No repetitive bridge-masonry pattern across the whole subsoil.

### Bridge facade

- Preserve arches and supports.
- Make the arch material appear like dark infernal stone.
- Ensure the fascia connects cleanly to the road underside.
- Use orange trim sparingly; avoid multiple parallel bands that compete with the lava road.
- Keep torches visually legible but not over-bright.

### Environmental depth

- Preserve current large Hell illustration.
- Maintain a clear foreground/midground/background hierarchy.
- Use controlled haze and glow.
- Keep vehicle, road, coins and hazards readable.

---

## 5. Detailed AGY implementation instructions

### Phase 0 – local repository safety check

Before changing files:

1. `cd /home/daniel/hill-climb-V2` and confirm `pwd` and `project.godot`.
2. Run `git status --short --branch`.
3. Record `git branch --show-current`, `git rev-parse HEAD` and `git remote -v`.
4. Fetch `origin` only after confirming the remote is the expected repository.
5. Record `git rev-parse origin/main` and compare local `HEAD` with `origin/main`.
6. Do not reset, clean, checkout over, merge, rebase or pull over uncommitted user work.
7. If local work is ahead/behind/diverged or dirty, report that and work only from the safe local state. Do not force the local tree to match remote `main`.
8. Inspect the current local files. If their paths or contents differ from the public references in this document, local code wins for implementation; update the diagnosis accordingly.
9. Back up only the files that will be changed. Do not modify the original source-asset archive/library.

### Phase 1 – establish a baseline before editing

1. Run the project in the current state and capture a Hell gameplay screenshot showing the same kind of road curve as the reference.
2. If possible, capture a second view with a flatter road section to isolate texture repetition from terrain curvature.
3. Identify the visible layers and their z-order: `GroundPolygon`, `SubsoilPolygon`, seam overlays, `grass_line`, bridge facade, arch sprites, pier caps, torches and any background objects.
4. Temporarily use debug colours or visibility toggles only in a local test branch/session if needed to identify which node produces each band. Do not leave debug changes in the final build.
5. Record the current values of the Hell visual properties and confirm the collision polygon data before making visual modifications.

### Phase 2 – correct the Hell road surface material

Primary files:

- `scripts/terrain/TerrainSegment.gd`
- `scripts/terrain/BiomeTerrainProfile.gd`
- `assets/terrain/profiles/hell_terrain_profile.tres`
- The current Hell ground texture under `assets/environments/hell/architecture/stone_terrain/`
- The current molten contour texture `molten_lava_racing_track.png`

Actions:

1. Inspect the actual source images and their import settings, dimensions, alpha, seams and intended use.
2. Confirm which profile assignment is used at runtime; update the runtime factory/resource consistently if both are active.
3. Design or select a better Hell road surface texture with dark volcanic crust and organic magma channels.
4. Ensure the texture tiles seamlessly horizontally and does not show obvious repeating symbols.
5. Check texture scale/UV mapping along curves and across adjacent generated terrain segments.
6. Re-evaluate the 14px `grass_line` texture. Reduce its visual dominance or replace its visual treatment if it creates the repeated stripe effect.
7. Keep the surface contour line following the generated terrain points. Do not change those points.
8. Keep the vehicle-readable driving surface dark enough for clear contrast.
9. Do not make the road excessively thick. Preserve the current 56px surface-band geometry unless a measured visual-only adjustment is justified and separately documented. Prefer fixing artwork and material treatment first.

### Phase 3 – redesign volcanic subsoil artwork

Primary files:

- `scripts/terrain/TerrainSegment.gd`
- `scripts/terrain/BiomeTerrainProfile.gd`
- `assets/terrain/profiles/hell_terrain_profile.tres`
- Current `stone_bridge_masonry.png` and any verified replacement/alternative assets.

Actions:

1. Inspect the actual rendered subsoil texture in the current game.
2. Determine how much of the visible masonry look comes from the texture versus vertex-gradient colours and generated facade nodes.
3. Replace the terrain-wide bridge-masonry treatment with a natural volcanic-rock material, or repurpose the current texture only if it can be made to read as geological rock rather than constructed masonry.
4. Retain the multi-stop depth-gradient concept, but adjust colour stops only after comparing against the screenshot. Keep the upper strata visibly connected to the road crust and let lower strata fade into deep cavern shadow.
5. Use irregular rock fractures, strata and sparse magma fissures. Do not add a dense pattern that competes with the road.
6. Preserve continuous world-space UVs so adjacent segments do not visibly restart the texture.
7. Prevent seams, stretching and sudden texture changes at segment boundaries and the Hell-to-Normal seam.
8. Preserve `SubsoilPolygon` as a visual-only layer. Do not alter the collision polygon to improve its appearance.

### Phase 4 – integrate the generated bridge facade

Primary file: `scripts/terrain/TerrainSegment.gd`.

Actions:

1. Inspect `ConnectingFascia`, `ViaductArch_*`, `PierCap_*` and `BridgeTorch_*` in the live scene.
2. Identify which exact generated elements create the repeated orange/brown lines visible in the screenshot.
3. Preserve the bridge's structural identity and arch openings.
4. Reduce duplicate or excessive trim only if it causes the striped appearance.
5. Keep arch scaling and positioning aligned to the terrain underside.
6. Ensure no visible gaps appear at segment joins or on slopes.
7. Ensure torches are not buried, floating, clipped or hidden behind the facade.
8. Do not remove the scenic background bridge or unrelated Hell architecture.

### Phase 5 – optional Hell atmosphere polish

First confirm the active scene/resource that renders the Hell backdrop. `ParallaxEnvironment.gd` is a shared biome-tinting script, so any modification can affect multiple modes/biomes.

Only make small targeted changes if there is a demonstrable readability issue:

- Preserve the blood-red sky and moon.
- Preserve the skull mountain and lava falls.
- Preserve hanging cages, chains and the scenic bridge.
- Improve foreground/background separation if the road is lost in the orange haze.
- Avoid excessive bloom, additive glow or particles.
- Do not globally recolour Normal or Heaven while fixing Hell.

### Phase 6 – optional rising lava-wave review

Primary files:

- `scripts/environment/hazards/HellExitLavaWave.gd`
- `scripts/environment/hazards/LavaRiverHazard.gd`
- `scripts/shaders/molten_lava_flow.gdshader`

Use the previous gameplay video or a new recording to assess the actual wave. The static screenshot cannot validate the moving wave's appearance.

If a visual fix is justified:

- Make the crest organic rather than dominated by large triangular spikes.
- Add layered dark molten body, bright inner magma and a restrained incandescent leading edge.
- Avoid a flat rectangular wall or overly uniform jagged skyline.
- Keep particle count and additive glow controlled.
- Keep the existing seeded/repeatable behaviour unless a deterministic replacement is required for a proven visual defect.

**Do not change:** collision envelope, collision layers/masks, trigger signals, chase start distance, movement speed, rise duration, portal stop location, wave width/depth, lethal behaviour or hazard progression.

### Phase 7 – visual performance and asset management

- Keep compatibility with Godot 4.7 Mobile renderer.
- Reuse cached textures/materials where appropriate.
- Avoid large full-screen shaders, excessive overdraw and excessive transparent assets.
- Avoid adding multiple expensive dynamic lights.
- Keep CPU particle counts under control.
- Avoid per-frame resource creation.
- Use sensible texture resolution for the displayed size.
- Do not overwrite or delete original source assets. Add working copies/new final assets under the project asset directories.
- Do not add placeholder textures as a final fix.

---

## 6. Strict preservation rules

Do not change:

- Generated terrain surface points or terrain shape.
- `CollisionPolygon2D` geometry or collision layers/masks.
- Vehicle physics, suspension, grip or handling.
- Vehicle appearance or animation.
- Camera behaviour.
- Road friction. Hell profile currently specifies `surface_friction = 0.95`; preserve it.
- Distance calculations or biome progression distances.
- Fuel, nitro, coin/pickup logic or HUD.
- Touch controls.
- Hell entry/exit timing and hazard gameplay.
- Return Portal trigger position or functionality.
- Heaven or Normal visual design.
- Project display resolution/aspect configuration.

Do not remove the Hell scenic bridge, moon, skull mountain, waterfalls, cages, chains or torches as part of this task.

Do not globally delete source textures simply because one profile stops using them. Search references before considering asset cleanup.

Do not commit or push unless the user explicitly asks.

---

## 7. Test and acceptance checklist

### Visual checks

- [ ] Road reads as volcanic rock with molten channels, not as a striped racing track.
- [ ] The molten contour is integrated and no longer dominates the road.
- [ ] The surface is not an uninterrupted bright orange/yellow strip.
- [ ] Ground texture has no obvious repeated brick/paver pattern.
- [ ] Subsoil reads as volcanic geology rather than a bridge wall.
- [ ] Road crust and subsoil join naturally.
- [ ] Bridge fascia and arches remain aligned with the terrain underside.
- [ ] No duplicate orange trim bands distract from the road.
- [ ] No visible segment-to-segment texture reset or seam.
- [ ] No texture stretching or UV swimming on curves.
- [ ] Main Hell background identity remains intact.
- [ ] Vehicle, coins and hazards remain readable against the environment.
- [ ] No clipping, z-order errors, flickering or missing artwork.

### Gameplay/regression checks

- [ ] Vehicle collision follows the same terrain points as before.
- [ ] Vehicle suspension and handling are unchanged.
- [ ] Hell road friction remains unchanged.
- [ ] Terrain segments still connect without collision gaps.
- [ ] Hell entry and exit transitions still work.
- [ ] Return Portal behaviour remains unchanged.
- [ ] Rising lava trigger and movement remain unchanged if wave visuals are touched.
- [ ] No Heaven or Normal visual regression.
- [ ] No script parse errors or missing resources.
- [ ] Relevant automated tests pass.

### Before/after evidence

Capture screenshots from the same gameplay position/camera framing before and after the changes. Include:

1. Curved Hell road section.
2. Flat or gently sloped Hell road section.
3. Close view of road crust and underground strata.
4. Bridge facade and arch alignment.
5. Rising lava wave only if that secondary pass was implemented.

Compare at the same in-game scale. Do not use display-resolution changes to make the result appear better.

---

## 8. Required AGY final report

When finished, report:

1. Verified working directory.
2. Local branch, local HEAD SHA, `origin/main` SHA and whether the working tree was dirty before changes.
3. Differences found between local code and public `main`.
4. Exact root cause of the racing-track appearance, identifying each contributing render layer.
5. Exact files and assets changed.
6. Old and new road material approach.
7. Old and new subsoil material approach.
8. Changes to contour line, fascia, arches or pier caps, with reasons.
9. Whether any shader was reused; explain exactly which nodes use it.
10. Confirmation that collision geometry, surface friction and gameplay values were preserved.
11. Godot parse/test results.
12. Performance observations on the Mobile renderer.
13. Before/after screenshots.
14. Remaining known issues and any work intentionally deferred.

Do not claim a visual fix is complete based only on source edits. Verify it in the running game.

---

## 9. Recommended implementation order

**P0 – First fix**

1. Identify every visible stripe source in the Hell road rendering stack.
2. Improve the road surface material.
3. Reduce or redesign the tiled 14px molten contour treatment.

**P1 – Second fix**

4. Replace or improve the masonry-like subsoil treatment.
5. Improve the visual integration between the surface crust and volcanic subsoil.
6. Correct any over-emphasized fascia/pier-cap linework while retaining the bridge structure.

**P2 – Polish**

7. Refine Hell atmospheric contrast only where needed.
8. Review the rising-lava crest against the gameplay video as a separate visual task.
9. Optimize and run regression tests.

Do not begin with optional particles, new lighting or a complete backdrop redesign. Fix the main road/subsoil visual hierarchy first.

---

## Final direction

Make Hell feel like a dangerous volcanic route built from dark basalt and flowing magma, surrounded by the existing cinematic infernal world.

The road must look like a playable volcanic surface, not a racing track. The underside must look like natural volcanic geology, not repeated bridge masonry. The existing Hell background and architectural identity must remain recognisable.

**Inspect the local project first. Identify the actual visual layers. Make the smallest correct visual changes. Preserve gameplay. Test the running game and provide before/after evidence.**
