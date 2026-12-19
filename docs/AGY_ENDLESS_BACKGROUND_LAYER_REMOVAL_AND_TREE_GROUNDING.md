# AGY Implementation Brief — Endless Background Layer Cleanup & Floating Tree Grounding

**Repository:** `https://github.com/bharathe47-web/hill-climb-V2`  
**Target branch:** `main` (confirm the checked-out branch before editing)  
**Expected local project:** `/home/daniel/hill-climb-V2` (verify this path; do not assume if the workspace differs)  
**Mode in scope:** Endless only  
**Reference:** The user's screenshot uploaded on 18 December 2026, showing a broad red outline around a distant forest/tree-silhouette band and a blue outline around one large foreground tree whose base appears to float above the terrain.

---

## 1. Role and objective

You are the implementation builder (AGY). The user is the project owner. ChatGPT is the technical guide/reviewer.

Make two narrowly scoped visual corrections in **Endless mode only**:

1. Remove the **specific distant forest/tree-silhouette background layer** enclosed by the large red outline in the supplied screenshot.
2. Correct the **ground contact of the single large foreground tree** enclosed by the blue outline so its trunk/root base sits naturally on the actual rolling terrain instead of appearing to float.

The user likes the existing realistic foreground scenery. This is not an environment redesign. The task is to remove one visually poor layer and fix one placement defect while preserving the rest of the scene.

## 2. Screenshot interpretation — treat these boundaries as authoritative

### Red outline: remove this layer

The red outline encloses the broad, muted/desaturated green distant forest band made up of repeated conifer/tree silhouettes. It sits in the visual depth between:

- the existing sky, clouds, sun and snowy mountain range behind it; and
- the brighter rolling green hills and detailed foreground vegetation in front of it.

Remove that **background band/layer** from the Endless presentation. Treat it as the targeted layer, not as permission to remove every tree or every forest asset in the project.

### Blue outline: keep this tree and fix its placement

The blue outline surrounds one large, detailed broad-canopy foreground tree on the green hillside. The visible trunk/root base does not convincingly meet the ground and therefore reads as floating.

Keep this tree. Correct its world-space vertical placement and ground integration so its base follows the actual terrain surface at the tree's horizontal position.

### Preserve all unmarked scene elements

The screenshot's unmarked assets are explicitly protected, including:

- sky, clouds and sun;
- snowy mountain range and mountain textures;
- the large detailed foreground trees and smaller vegetation not marked for removal;
- rolling green terrain, grass, terrain edge and soil cross-section;
- rocks, flowers, bushes and decorative details outside the marked layer;
- vehicle, driver, wheels, effects, HUD, controls and camera presentation.

Do not interpret the red outline as permission to remove the mountain range, foreground hills, all conifers, all trees, or all vegetation.

---

## 3. Mandatory repository inspection before editing

The public repository root identifies top-level `art/`, `assets/`, `scenes/`, `scripts/`, `tests/`, and other project folders. Do not infer the exact Endless layer or tree source path from folder names. Trace them in the **current local working tree**.

Before making changes:

1. Verify the project root and current Git branch.
2. Inspect `git status --short` and preserve every pre-existing user/AGY modification. Do not reset, stash, checkout, clean, or overwrite unrelated work.
3. Find the actual Endless mode entry scene and determine how its background, parallax/background layers, terrain and decorative tree instances are assembled.
4. Trace the red-marked forest band from its visible runtime instance back to its actual scene node, script, resource, texture and spawn/configuration source.
5. Determine whether that layer or resource is shared with Indian Roads, Survival, garage, home showcase, or another mode.
6. Trace the blue-marked tree instance to its placement logic and discover how the Endless terrain exposes its surface height at a world-space X coordinate.
7. Inspect texture dimensions, transparent margins, sprite origin/offset, scale, rotation and any parent transforms before calculating the tree's actual visible trunk-base location.
8. Identify the smallest possible set of files that must change. Do not guess filenames, node names, resource paths, terrain APIs or mode flags.

### Inspection report required

Before or alongside implementation, record:

- the exact scene/node/resource that renders the red-marked layer;
- whether it is shared and how Endless can control only its own instance;
- the exact scene/node/script that positions the blue-marked tree;
- the exact terrain-height/surface query used by that Endless terrain implementation;
- the minimal files that need modification.

Do not stop at a generic search result. Confirm the actual runtime scene path and node relationships.

---

## 4. Task A — remove only the red-marked distant forest band

### Required behaviour

- The red-marked distant forest/tree-silhouette band must no longer render in Endless mode.
- It must not reappear later due to parallax recycling, chunk regeneration, scene re-instantiation, biome changes, or Endless world-loop transitions.
- Removal must apply to the Endless instance/branch only.

### Safe implementation rules

1. Prefer disabling/removing the specific Endless scene instance or its Endless-only spawn/configuration entry.
2. If the visual layer is created procedurally, stop creating that specific layer from the Endless presentation path.
3. If the same scene or texture is shared by another mode, do **not** delete the shared resource and do **not** globally hide it. Gate visibility/instantiation at the Endless-specific owner or use an Endless-specific override.
4. Do not delete source PNGs, SVGs, textures, materials, import files, scenes or folders merely because they are used by the unwanted layer.
5. Do not remove all conifer/tree assets from a shared vegetation catalogue. The requested removal is the **specific distant silhouette band**, not the entire asset category.
6. Do not remove or modify the snowy mountain range behind this layer.
7. Do not alter the midground rolling hills or detailed foreground vegetation.
8. Preserve the current parallax depth/order and camera framing for every remaining layer.

### What must not be added as a replacement

Do not fill the opened area with another dense forest, a row of repeated trees, extra large foreground trees, random bushes, decorative clutter, or newly downloaded stock assets.

The user's preferred direction is a cleaner, more realistic landscape. **Open atmospheric space is acceptable and preferred to clutter.** The already-existing sky and snowy mountain range should remain visible and provide most of the background detail.

### Optional restrained visual fill — only if removal exposes an actual visual hole

First test the scene with the red layer disabled. Do not add a replacement automatically.

If the removal exposes a harsh empty edge or an obvious gap that looks unfinished, use the least invasive option, in this order:

1. Reuse an existing background gradient, haze, or atmospheric fade already present in the Endless scene, if available.
2. If no suitable treatment exists, add only a very subtle, low-contrast atmospheric transition behind the existing green rolling hills. It must read as distant air/soft rolling land, not as another forest silhouette.
3. Keep the transition muted and subordinate to the snowy mountains and foreground hills. No hard outlines, repeated tree shapes, high-contrast bands, or new detailed assets.

Any fill treatment must be created/configured for Endless only. Do not change shared background materials or global environment settings used by other modes.

Do not add any replacement if the existing sky/mountain backdrop already looks balanced after removal. Report that the natural open space was intentionally retained.

---

## 5. Task B — anchor the blue-marked tree to the real terrain

### Required behaviour

Keep the existing large foreground tree and its current visual identity. Its visible trunk/root base must meet the terrain surface naturally at the tree's actual world-space horizontal coordinate.

The tree must remain grounded while the Endless terrain changes shape, scrolls, recycles, and transitions through its biome/world cycle.

### Correct placement method

1. Locate the actual tree instance and establish which point in its texture represents the visible trunk/root contact point. Do not blindly assume the Sprite2D origin is at the bottom centre.
2. Obtain the terrain surface height at the tree's **world-space X coordinate** using the terrain system's existing supported query or generated surface data.
3. Convert the result correctly between world/local coordinates, accounting for the tree's parent transform, scale, rotation and sprite offset.
4. Set the tree's world/local Y placement so the visible base/root contact point aligns with the actual terrain surface.
5. Account for texture transparent padding. Alignment must use the visible trunk/root base, not the full texture rectangle if it contains transparent pixels below or around the tree.
6. Add only a very small natural overlap of the root flare into the grass/soil edge when needed to remove a visible seam. Do not bury a large portion of the trunk.
7. Preserve the tree's existing scale, canopy, texture, visual style and horizontal placement unless inspection proves one of those is itself the cause of the floating appearance. Do not redesign the tree.
8. Keep the correct foreground/background draw order. The terrain/grass edge should naturally meet or slightly overlap the bottom roots where appropriate.
9. If the existing art already includes a shadow, preserve it. Add or adjust a subtle contact shadow only if the current renderer/style supports it and it can be done locally without changing shared materials or other scenery.
10. Recalculate or maintain the grounding when the terrain segment is generated/recycled or when this tree instance is repositioned. Do not calculate once using a stale terrain height if the terrain underneath can change.

### Do not use these incorrect fixes

- Do not move the tree down by an arbitrary fixed screen-space offset.
- Do not use a hard-coded Y coordinate that only works for the screenshot's current terrain shape.
- Do not anchor the tree to the vehicle, camera, screen coordinates or a different terrain sample point.
- Do not flatten or edit the terrain to accommodate the tree.
- Do not move the entire foreground hill or change terrain generation.
- Do not scale the tree larger to hide the gap.
- Do not add a separate rock, bush, grass clump or unrelated object to cover the floating base.
- Do not change the tree texture or canopy to compensate for a placement error.

### Placement edge cases to verify

- Tree placed on an uphill slope.
- Tree placed on a downhill slope.
- Tree placed near a crest.
- Tree placed in a valley/dip.
- Endless terrain chunk/segment recycling.
- Each Endless biome/cycle where this tree instance can appear.

The trunk base must remain attached to the local terrain surface in every case.

---

## 6. Strict mode isolation and change boundaries

This request is **Endless-only**.

- Indian Roads must look and behave exactly as before.
- Survival must look and behave exactly as before.
- Garage, vehicle selection, home showcase, menus and other previews must remain unchanged.
- Any shared layer/resource must remain available to other consumers.
- Use an Endless-specific visibility/instantiation/placement rule rather than a global asset deletion or global visual setting change.

Make only the minimum changes needed for these two visual corrections. Do not perform cleanup or refactoring outside this task.

### Explicitly out of scope

Do not change:

- vehicle or character physics;
- wheel, suspension, engine, braking, traction or fuel systems;
- terrain geometry, terrain generation rules or collision shapes;
- road/grass/soil textures or thickness;
- collectible, obstacle or pickup placement other than the targeted background layer;
- HUD, controls, camera behaviour or screen resolution;
- biome progression, distance progression or difficulty;
- audio, haptics, vibration or crash logic;
- unrelated vegetation, trees, rocks, flowers, bushes or other scenery;
- any other mode's scene, script, resource or asset.

Do not delete files or folders. Do not rename or move assets. Do not mass-edit resource references.

---

## 7. Implementation sequence

Follow this order. Keep the task narrow.

### Phase 1 — baseline and trace

- Verify repository root, branch and worktree status.
- Run or inspect the current Endless scene before modifications if the local project can be launched.
- Identify the exact red-layer runtime node/instance and blue-tree runtime instance.
- Trace whether either is shared with another mode.
- Record the minimal edit plan and exact target file paths.

### Phase 2 — remove the Endless-only background layer

- Disable/remove only the targeted distant forest band from the Endless instance.
- Preserve the snowy mountains and all foreground/midground scenery.
- Run the scene and inspect the exposed area.
- Only add the restrained atmospheric fill described in Section 4 if the scene genuinely needs it.

### Phase 3 — correct the tree contact point

- Use the actual terrain surface query and visible texture root-contact point.
- Apply transform-correct alignment.
- Ensure the update remains correct when terrain segments are generated or recycled.
- Preserve all other properties of the tree.

### Phase 4 — visual verification

- Capture a new Endless screenshot from a camera position comparable to the user's reference.
- Inspect the complete screen, not only the edited region.
- Confirm that the targeted distant band is absent, snowy mountains remain, foreground vegetation remains, and the blue-marked tree's base visibly contacts the hill.
- Test more than one terrain slope/shape to rule out a screenshot-specific placement fix.

### Phase 5 — regression verification

- Launch or inspect Indian Roads and confirm its background layer and tree placements are unchanged.
- Launch or inspect Survival and confirm its background layer and tree placements are unchanged.
- Confirm garage/home showcase and menus are unchanged if they consume the same background/tree scenes.
- Run the relevant existing scene/test checks available in the project.
- Review the final Git diff to confirm no unrelated files or assets changed.

---

## 8. Acceptance criteria — all must pass

### Red-layer removal

- [ ] The exact red-marked distant forest/tree-silhouette band is no longer visible in Endless.
- [ ] No equivalent instance respawns during Endless scrolling, regeneration or biome/world-cycle transitions.
- [ ] Snowy mountains remain intact and visible.
- [ ] Sky, clouds and sun remain unchanged.
- [ ] Foreground trees, shrubs, flowers, grass, rolling hills and terrain remain unchanged.
- [ ] The opened background area looks intentional and uncluttered; no unnecessary replacement forest was added.

### Blue-tree grounding

- [ ] The exact large tree remains present.
- [ ] Its visible root/trunk base meets the real terrain surface.
- [ ] It remains grounded on slopes, crests and dips.
- [ ] It remains grounded after terrain segment recycling/regeneration.
- [ ] Its canopy, texture, scale and identity remain unchanged.
- [ ] No terrain flattening or unrelated cover-up objects were introduced.

### Regression and scope

- [ ] Indian Roads is unchanged.
- [ ] Survival is unchanged.
- [ ] Garage/home showcase and menus are unchanged.
- [ ] No shared source asset was deleted or globally disabled.
- [ ] No unrelated scripts, scenes, assets, folders or project settings were modified.
- [ ] Existing relevant tests/checks pass, or any pre-existing failures are clearly reported.
- [ ] Final diff contains only the minimum necessary files for these two visual fixes.

---

## 9. Required final report from AGY

When finished, report:

1. **Red layer identified:** exact scene/node and resource path; explain how you confirmed it matched the screenshot.
2. **Removal method:** explain how the Endless-only gate works and why other modes remain unaffected.
3. **Tree identified:** exact scene/node/script and the visible trunk-base contact point used.
4. **Grounding method:** identify the actual terrain-height query and coordinate conversion used; explain how it remains correct during terrain recycling.
5. **Files changed:** exact paths and a one-line reason for each.
6. **Files/assets preserved:** explicitly confirm no shared source assets, unrelated scenery or folders were deleted.
7. **Verification:** describe Endless checks and Indian Roads/Survival regression checks; include screenshots if available.
8. **Tests:** list commands/checks run and their results.
9. **Diff summary:** confirm there are no unrelated edits.

If a requirement cannot be verified, state that honestly. Do not claim the other modes are unaffected without actually checking them.

---

## 10. Final instruction

The user likes the current detailed, realistic foreground scenery. The goal is **not** to make a new environment. It is specifically:

- remove only the broad, poor-looking distant forest silhouette layer inside the screenshot's red outline in Endless mode;
- preserve the snowy mountain background and every unmarked asset;
- keep the large tree inside the blue outline and correct its actual terrain contact so it no longer floats;
- keep Indian Roads, Survival and every other mode unchanged.

Inspect first, trace the real local implementation, make the smallest safe change, and verify visually. Do not guess paths, globally delete shared assets, or perform unrelated improvements.
