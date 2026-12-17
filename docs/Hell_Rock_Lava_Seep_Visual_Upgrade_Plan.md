# Hell Rock-Face Lava Seep – Visual Investigation & AGY Implementation Plan

**Project:** `hill-climb-V2`  
**Local project path to verify:** `/home/daniel/hill-climb-V2`  
**GitHub repository:** https://github.com/bharathe47-web/hill-climb-V2  
**Reference branch:** `main`  
**Reference date:** 16 December 2026  
**Reference screenshot:** User-provided Hell gameplay screenshot with a red mark on the exposed dark rock beneath the road.

---

## 1. Task summary

Add a new visual feature to the **exposed dark volcanic rock face beneath the Hell road**: multiple small and medium molten-lava leaks emerging from cracks inside the rock and running down the rock face.

The intended appearance is similar to **hot candle wax seeping out and dripping down a dark surface**, but the material must clearly read as molten lava:

- Dark red / near-black fissure edges.
- Orange and red molten channels.
- Small yellow-orange hot cores in selected parts.
- Uneven, rounded, tapering drips.
- A few longer streams and many shorter leaks.
- Subtle glow on nearby rock.
- Natural variation in shape, width, length and direction.

The lava should look as though it is **inside the rock and escaping through fractures**. It must not look like decorative orange lines painted on top of the rock.

This is a **visual-only addition**. Do not change the road, terrain shape, collision, vehicle handling, lava hazards, bridge architecture or biome progression.

---

## 2. Repository inspection and verified source map

The public repository was opened and the current raw `main` source files below were inspected directly. The repository's `main` branch page displayed 122 commits during inspection. GitHub's commit API did not expose a usable commit SHA through the available web view, so AGY must record the exact local and `origin/main` SHAs before editing.

### 2.1 Verified files and current responsibilities

| Repository path | Confirmed responsibility | Relevance to this task |
|---|---|---|
| `scripts/terrain/TerrainSegment.gd` | Generates terrain geometry, selects biome textures, draws surface/subsoil polygons, configures Hell edge and decorations | Main implementation point for a Hell-only visual overlay |
| `scenes/terrain/TerrainSegment.tscn` | Defines `SubsoilPolygon`, `BridgeFacade`, `GroundPolygon`, `CollisionPolygon2D`, `GrassLine`, `GrassHighlightLine` and `DecorationsRoot` | Scene hierarchy and draw-order reference |
| `assets/terrain/profiles/hell_terrain_profile.tres` | Active Hell `BiomeTerrainProfile` resource | Selects the Hell road and subsoil textures |
| `scripts/terrain/BiomeTerrainProfile.gd` | Defines profile fields including `ground_texture`, `subsoil_texture`, colours and friction | Data contract; do not break it |
| `scripts/shaders/molten_lava_flow.gdshader` | Existing animated molten-lava shader | Reference only; not automatically suitable for rock-face drips |
| `scripts/environment/hazards/LavaRiverHazard.gd` | Uses the molten-lava shader for the foreground lava basin and sink reaction | Must remain unaffected |

### 2.2 Current Hell texture assignments – important

The current public `main` file `assets/terrain/profiles/hell_terrain_profile.tres` assigns:

**Road surface**
`res://assets/environments/hell/architecture/stone_terrain/hell_volcanic_basalt_road_v2.png`

**Underground rock / subsoil**
`res://assets/environments/hell/architecture/hell_bridge/hell_volcanic_subsoil_v2.png`

These are the V2 profile assignments in the inspected `main` resource. Do not assume that the older brick/masonry assets are the active profile textures.

`TerrainSegment.gd` still contains legacy preloads:

- `TEX_HELL_DECK` → `hell_volcanic_brick_surface.png`
- `TEX_HELL_SUBSOIL` → `stone_bridge_masonry.png`

It also contains V2 fallback constants:

- `TEX_HELL_GROUND_DEFAULT` → `hell_volcanic_basalt_road_v2.png`
- `TEX_HELL_SUBSOIL_DEFAULT` → `hell_volcanic_subsoil_v2.png`

The Hell profile itself points to the V2 textures. AGY must verify the local resource wiring before editing and must not accidentally switch the active Hell profile back to the legacy brick/masonry pair.

### 2.3 Current rendering architecture in `TerrainSegment.gd`

The inspected `TerrainSegment.gd` has the following relevant behaviour:

1. It identifies Hell using `biome_type == 2` or a terrain profile name beginning with `"Hell"`.
2. In the Hell branch, it selects the profile's `ground_texture` and `subsoil_texture` when those are assigned.
3. The visible Hell road crust uses `visual_surface_band_depth = 56.0`.
4. Hell surface contour styling uses orange colours.
5. `GrassLine` follows `generated_surface_points`; in Hell it uses `TEX_HELL_MOLTEN_RIM` with a width of `6.5`.
6. `TEX_HELL_MOLTEN_RIM` is `hell_molten_edge_v2.png`; this is the road's top contour treatment, not an underground seep system.
7. The underground rock is drawn by `SubsoilPolygon`.
8. Hell subsoil gets its own multi-row depth geometry, UVs and vertex-colour gradient using:
   - `HELL_SUBSOIL_ROW_DEPTHS`
   - `HELL_SUBSOIL_ROW_MAX_FRACS`
   - `HELL_SUBSOIL_GRADIENT_COLORS`
   - `HELL_SUBSOIL_STRATA_VAR`
9. The collision polygon is built separately from the visible material rendering. The source comments explicitly distinguish visual underground material from collision geometry.

**Implementation implication:** The new drips should be added as a dedicated visual layer over the exposed Hell `SubsoilPolygon` face. They must not be drawn onto the car's driving surface or added to physics/collision.

### 2.4 Current scene hierarchy

The inspected `scenes/terrain/TerrainSegment.tscn` includes:

- `TerrainSegment` (`StaticBody2D`)
  - `SubsoilPolygon` (`Polygon2D`)
  - `BridgeFacade` (`Node2D`)
  - `GroundPolygon` (`Polygon2D`)
  - `CollisionPolygon2D`
  - `GrassLine` (`Line2D`)
  - `GrassHighlightLine` (`Line2D`)
  - `DecorationsRoot` (`Node2D`)

`TerrainSegment.gd` caches references to `SubsoilPolygon`, `GroundPolygon`, `CollisionPolygon2D`, both contour lines and `DecorationsRoot`.

`DecorationsRoot` is cleared and rebuilt by `_build_decorations()`. The existing Hell decoration branch currently creates surface-positioned skull-cluster sprites. Do not put persistent rock-face seep nodes into a container that `_build_decorations()` clears unless the lifecycle is deliberately changed and tested.

**Preferred design direction:** create or manage a dedicated Hell-only visual overlay (for example, `HellLavaSeepOverlay`) separate from `DecorationsRoot`, with draw order intentionally placed above the subsoil texture and below foreground gameplay elements as appropriate. AGY must inspect actual runtime draw order before deciding the final node placement.

### 2.5 Existing lava shader and hazard – keep separate

`scripts/shaders/molten_lava_flow.gdshader` is a CanvasItem shader that scrolls/distorts a texture, applies a thermal pulse and includes a localized ripple response controlled by `ripple_center_uv_x` and `ripple_intensity`.

`scripts/environment/hazards/LavaRiverHazard.gd` preloads this shader and applies it to its foreground lava river visuals. The hazard also owns collision shapes and vehicle-entry behaviour.

Do not simply attach the existing shader to the full subsoil polygon. That would animate the entire rock surface and could alter the existing lava river's visual or interaction behaviour if shared resources/materials are modified incorrectly.

The rock-face seep effect may reuse selected ideas or a carefully isolated material from the existing shader, but it must have its own parameters/material instance and must not change `LavaRiverHazard`.

---

## 3. What is visible in the user screenshot

The red mark is on the **dark exposed rock face beneath the Hell road**, not on the road's upper driving surface.

The desired feature is:

- Several different points across the rock face where molten lava appears to escape.
- Each leak begins in or beside an irregular dark crack.
- Lava comes out of the crack and descends along the rock face.
- Some streams are short and thin.
- Some streams are longer or thicker.
- Some end in a rounded drop / hanging bead.
- Some may fork or merge subtly.
- Lava brightness varies naturally.
- The surrounding rock remains predominantly dark.

This should enhance the existing rock material, not replace it.

### Visual target in one sentence

**Make the Hell rock face look like a dark volcanic mass with molten magma trapped inside it, slowly leaking through scattered fractures in irregular candle-wax-like drips.**

---

## 4. Required appearance and art direction

### 4.1 Crack source

Every seep must have a believable source:

- An irregular dark fracture in the basalt.
- A thin deep-red inner edge.
- A small, warm orange glow close to the opening.
- A connection between the crack and the molten stream.
- No detached orange line with no visible source.

The crack should appear to split the rock surface, not sit as a separate decal with an obvious rectangular boundary.

### 4.2 Molten stream shape

Use irregular, organic stream silhouettes:

- Slightly winding downward paths.
- Uneven width.
- Tapered sections.
- Rounded thick sections where lava gathers.
- Occasional small side branches.
- Rounded drop tips or small beads.
- Some streams that stop partway down.
- A few streams that extend farther down the visible rock face.

The streams should follow gravity, generally downward in world space. They may bend around rock shapes, but should not look like horizontal road stripes.

### 4.3 Lava colour treatment

Use a controlled molten palette:

- Deep crimson / dark red around the hottest fissure boundaries.
- Red-orange body.
- Orange main flow.
- Small yellow-orange hot cores or highlights in selected areas only.

Avoid turning every stream bright yellow or white. Keep most of the rock dark and let the lava be the accent.

### 4.4 Glow and rock response

- Add a restrained orange glow immediately around active fissures.
- Slightly warm the nearby rock, not the entire terrain.
- Keep the glow tight to the stream.
- Avoid a large bloom halo.
- Avoid washing out the rock texture.
- Do not reduce the contrast of the road or vehicle.

### 4.5 Animation

Animation is optional but desirable if it can be implemented cheaply:

- Very subtle slow internal flow or shimmer.
- Small local brightness pulses.
- Slight irregular movement in the molten core.
- Occasional slow drip/bead movement at a few ends.

Do not animate every stream identically or in sync.

Do not make lava streams flicker rapidly.

Do not add a full-screen heat-distortion effect.

Do not allow the animation to cause visible texture popping or jitter.

---

## 5. Placement and density requirements

The user wants leaks to appear in **many places**, but the effect must remain controlled.

AGY must inspect the actual terrain segment length, camera view and rock-face dimensions before choosing exact spacing and scale.

Suggested starting density for visual prototyping:

- Several separate seep sources across a typical visible Hell rock section.
- Use varied spacing instead of a fixed repeating interval.
- Include short, medium and occasional long drips.
- Keep some rock areas completely dry.
- Avoid one continuous horizontal lava line across the full rock face.
- Avoid filling every crack with bright lava.
- Keep the upper road outline separate from the underside seep details.

Use deterministic placement anchored to world/segment position so that:

- The pattern does not randomly change when a segment rebuilds.
- The same segment does not receive different drip locations every frame.
- Adjacent segments do not create obvious mirrored or repeated patterns.
- The feature is stable during scrolling and camera movement.

A seeded `RandomNumberGenerator` approach already exists in `TerrainSegment.gd` for deterministic decoration placement. Inspect and reuse the project's existing deterministic pattern where appropriate rather than introducing frame-based randomness.

### Do not place drips

- On the top driving surface.
- Across the vehicle collision path.
- Over the road's `GrassLine` / molten rim.
- Over the bridge arch in a way that makes the bridge look melted unless specifically intended.
- In front of the car wheels or vehicle body.
- Across HUD elements.
- On Normal or Heaven terrain.
- On the Hell-to-Normal seam after the scene has begun blending into Normal.

---

## 6. Recommended implementation approach

This is guidance, not permission to bypass source inspection.

### Phase A – Verify local project and current source

Before edits:

1. Confirm `/home/daniel/hill-climb-V2` exists and is the intended checkout.
2. Inspect `git status --short --branch`.
3. Record local HEAD SHA.
4. Fetch `origin` without changing the working tree.
5. Record `origin/main` SHA.
6. Compare local HEAD with `origin/main`.
7. Identify local modifications and untracked files.
8. Do not reset, clean, stash, overwrite or discard user work.
9. Verify the local versions of all paths listed in Section 2.
10. Confirm the active Hell profile is actually assigned to runtime Hell terrain segments.

If the stated path is missing, stop and report the available project path. Do not silently switch to a different project copy.

### Phase B – Trace the actual rock-face render path

Inspect:

- `scripts/terrain/TerrainSegment.gd`
- `scenes/terrain/TerrainSegment.tscn`
- `assets/terrain/profiles/hell_terrain_profile.tres`
- `scripts/terrain/BiomeTerrainProfile.gd`

Confirm:

- How `SubsoilPolygon` points are built.
- How its UVs and vertex colours are assigned.
- How the Hell gradient affects the visible rock.
- Which z-index / sibling order is used.
- How geometry rebuilds are triggered.
- How segment cleanup occurs.
- Whether the Hell exit seam modifies the visible subsoil.
- Whether the new visual nodes can be rebuilt and removed safely.

Do not infer the rendered rock-face location from the texture alone. Use the actual generated polygon and camera view.

### Phase C – Create a dedicated visual-only seep layer

Preferred approach:

- Add a dedicated Hell-only node or visual builder for the seep details.
- Keep it separate from `CollisionPolygon2D`.
- Keep it separate from the vehicle driving surface.
- Keep it separate from the existing `LavaRiverHazard`.
- Avoid putting it in `DecorationsRoot` if that root is cleared by the ordinary decoration rebuild.
- Rebuild/clear its children safely when `TerrainSegment` rebuilds.
- Make it hidden or empty for Normal and Heaven.
- Ensure it respects the Hell-to-Normal visual seam.
- Give it a clear and tested z-order over the rock texture.

Possible rendering techniques to evaluate:

1. Procedural `Polygon2D` shapes for irregular crack/stream bodies and rounded drip ends.
2. `Line2D` only for narrow internal highlights, not as the entire effect.
3. A small number of authored transparent 2D drip sprites, if their style matches the existing rock texture.
4. A dedicated lightweight CanvasItem shader or ShaderMaterial if it can be safely isolated and remains Mobile-renderer compatible.

Choose one coherent rendering approach. Do not stack many overlapping glows and sprites unnecessarily.

### Phase D – Shape generation

For each seep source, generate a small group of visual elements:

1. **Crack opening:** irregular, dark-red fracture shape embedded in the rock.
2. **Molten channel:** tapered organic path descending from the opening.
3. **Hot core:** narrow orange/yellow accent inside selected parts of the channel.
4. **Drip end:** rounded teardrop or bead at the lower end of some streams.
5. **Local glow:** small, low-opacity warm halo placed tightly behind the stream.

Use varied proportions and deterministic randomness.

Make the glow follow the stream shape and avoid a large circular glow that looks like a collectible.

If the generated shape could cross outside the subsoil rock polygon, constrain or clip it to the visible rock region. Do not allow a drip to float in open air or cross the road surface.

### Phase E – Flow animation

Start with subtle motion.

- Animate only the molten interior or brightness, not the whole rock texture.
- Use a shared material or carefully cached resources where possible.
- Avoid creating a new shader material every frame.
- Use per-seep offsets/phases to avoid synchronized pulsing.
- Keep CPU and GPU cost low.
- If animation produces instability, prefer polished static shapes over poor animation.

---

## 7. Exact repository guardrails

### 7.1 Hell profile must remain V2

The inspected current public `main` profile references:

- `hell_volcanic_basalt_road_v2.png`
- `hell_volcanic_subsoil_v2.png`

Do not change these assignments as part of the drip feature unless local inspection proves the actual local profile differs and a separate correction is explicitly approved.

Do not reintroduce the old brick/masonry assignments accidentally.

### 7.2 Do not change the current road contour

`TerrainSegment.gd` currently configures Hell `GrassLine` using `TEX_HELL_MOLTEN_RIM` (`hell_molten_edge_v2.png`) with a width of `6.5`.

The new seep details belong below the road, on the exposed rock face. Do not make the road rim thicker or redesign the road as part of this task.

### 7.3 Do not change the Hell subsoil collision or profile physics

The `BiomeTerrainProfile.gd` profile includes `surface_friction`. The Hell profile currently has `surface_friction = 0.95`.

Do not modify this value.

Do not change the existing terrain geometry, collision surface or the vehicle's interaction with it.

### 7.4 Preserve bridge architecture

`TerrainSegment.gd` builds a `BridgeFacade` for Heaven and Hell segments. It creates connecting fascia and modular arch/support elements.

Do not delete, replace or recolour the bridge architecture as part of the lava seep feature.

Ensure the new rock-face overlay does not appear over the wrong side of the bridge or obscure bridge details.

### 7.5 Preserve current Hell surface decorations

The current Hell decoration branch in `_build_decorations()` places the existing skull-cluster decoration using `TEX_HELL_ROCKS`.

Keep that decoration behaviour unless a separate issue is discovered. Do not replace skull clusters with lava leaks; they serve different visual roles.

### 7.6 Do not change the lava river hazard

Do not modify the existing behavior in:

- `scripts/environment/hazards/LavaRiverHazard.gd`
- `scripts/shaders/molten_lava_flow.gdshader`

unless a narrowly scoped reusable visual helper is proven safe. Do not alter:

- Hazard collision.
- Vehicle-entered-lava signal.
- Vehicle freeze / melt reaction.
- Splash particles.
- Black-screen reveal.
- River width/depth.
- Sink ripple response.
- Lava flow timing.

The requested feature is lava leaking from the static rock face, not a change to the foreground lava basin.

---

## 8. Performance and rendering requirements

The repository's existing shader identifies Godot 4.7 Mobile Vulkan compatibility. Verify the local project's actual renderer and Godot version before implementation.

Requirements:

- Keep the seep effect lightweight.
- Prefer a modest number of visual elements.
- Avoid expensive per-pixel raymarching.
- Avoid multiple full-screen effects.
- Avoid large transparent glow sprites.
- Avoid high particle counts.
- Avoid per-frame allocations.
- Cache textures, materials and generated resources.
- Reuse geometry/material resources where safe.
- Avoid unnecessary dynamic lights.
- Avoid shader features unsupported by the project's active renderer.
- Do not introduce visible frame spikes while segments spawn/rebuild.
- Avoid flicker, z-fighting, texture popping and segment seams.

The feature should improve the Hell environment without noticeably reducing frame rate.

---

## 9. Strict preservation rules

Do not modify:

- Vehicle physics.
- Suspension.
- Wheel movement.
- Vehicle handling.
- Terrain surface point generation.
- Road shape or height.
- Road thickness.
- Road friction / grip.
- CollisionPolygon2D geometry.
- Terrain segment boundaries.
- Bridge arch geometry.
- Camera behavior.
- Fuel or nitro systems.
- Collectibles.
- HUD.
- Touch controls.
- Biome progression.
- Hell entrance/exit logic.
- LavaRiverHazard gameplay.
- Existing hazard timing or collision.
- Normal land visuals.
- Heaven visuals.

Do not change the original source asset library.

Do not delete legacy assets as part of this task.

Do not commit or push changes unless explicitly requested.

---

## 10. Acceptance criteria

The feature is complete only when all these are true:

### Visual

- [ ] Multiple lava leaks appear at different positions along the exposed Hell rock face.
- [ ] Each leak clearly begins at a rock crack/fissure.
- [ ] Lava appears to emerge from inside the rock.
- [ ] Streams flow generally downward like molten candle wax.
- [ ] Stream widths and lengths vary.
- [ ] Some streams end in natural rounded drops/beads.
- [ ] Several rock areas remain dark and dry.
- [ ] The underlying V2 volcanic rock texture remains visible.
- [ ] Lava colours are red/orange with restrained yellow hot accents.
- [ ] Local glow is subtle and does not wash out rock detail.
- [ ] No repeated identical pattern is obvious.
- [ ] No leak looks like a straight decorative stripe.
- [ ] No leak floats outside the rock face.
- [ ] No leak covers the driving surface or vehicle.
- [ ] The effect does not obscure bridge details.
- [ ] The feature appears only in Hell.

### Stability

- [ ] Seep positions are deterministic for a given segment.
- [ ] Scrolling does not cause the drips to jitter.
- [ ] Rebuilding a segment does not duplicate overlays.
- [ ] Removed segments clean up their seep nodes/resources correctly.
- [ ] The Hell-to-Normal seam does not leave lava leaks floating into Normal terrain.
- [ ] No new physics or collision nodes are introduced for the visual effect.

### Gameplay preservation

- [ ] Vehicle handling remains unchanged.
- [ ] Road collision remains unchanged.
- [ ] Terrain collision remains unchanged.
- [ ] Bridge behavior remains unchanged.
- [ ] LavaRiverHazard remains unchanged.
- [ ] Normal and Heaven visuals remain unchanged.
- [ ] Existing Hell decorations remain present.

---

## 11. Testing procedure

1. Run the project and enter Hell.
2. Capture a baseline screenshot of the current rock face.
3. Implement the seep visuals on a small test section first.
4. Inspect the effect at normal gameplay camera distance.
5. Check a curved hill, a valley and a steep slope.
6. Check at least two consecutive terrain segments.
7. Scroll through the area at low and high vehicle speed.
8. Allow segments to spawn and unload; verify the pattern remains stable.
9. Test the Hell-to-Normal transition.
10. Confirm the overlay disappears/fades appropriately at the transition.
11. Confirm no leak appears on Normal or Heaven segments.
12. Run relevant automated tests and Godot project parsing/import checks.
13. Compare before-and-after screenshots from the same camera position.

Do not claim success based only on the editor preview. Verify it in running gameplay.

---

## 12. Required AGY final report

After implementation, report:

1. Verified local project directory.
2. Current branch and local HEAD SHA.
3. `origin/main` SHA and local-vs-remote status.
4. Local changes found before editing.
5. Exact files inspected.
6. Actual local Hell profile texture assignments.
7. How the new seep overlay is attached and layered.
8. How placement is seeded and varied.
9. Whether the feature is static, animated or both.
10. Exact files changed and assets created.
11. Confirmation that no collision/physics files or values were changed.
12. Confirmation that `LavaRiverHazard` gameplay was not altered.
13. Godot parse/test results.
14. Runtime visual test results.
15. Performance observations.
16. Before-and-after screenshots.
17. Remaining issues.

Clearly separate verified results from assumptions or incomplete testing.

---

## 13. Final AGY instruction

Implement **only the Hell rock-face lava seep feature** described in this document.

The dark rock beneath the road must remain the main material. Add multiple natural molten leaks that emerge through cracks and drip down the rock like hot candle wax.

Do not turn the entire rock face into a lava waterfall. Do not cover the road with lava. Do not redesign Hell. Do not change collision or gameplay.

**Inspect the local repository first. Confirm the actual active Hell profile and rendering path. Build a small visual prototype, verify it in gameplay, and then apply the controlled effect across Hell terrain segments.**
