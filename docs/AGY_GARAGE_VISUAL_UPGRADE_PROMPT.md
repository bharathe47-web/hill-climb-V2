# AGY Implementation Brief — Garage Visual Upgrade

**Project:** `bharathe47-web/hill-climb-V2`  
**Branch to inspect:** `main` (confirm the local checkout before editing)  
**Primary target:** Garage screen only  
**Role split:** ChatGPT = visual investigator / technical guide; AGY = repository investigator and implementation builder.

---

## 1. Mission

Upgrade the existing garage into a polished **premium offroad workshop / vehicle showroom** while preserving the game's established industrial identity, vehicle-selection workflow, and all existing garage functionality.

Use the garage screenshot supplied in this conversation as the before-state reference. It shows a dark brick/industrial workshop, a central side-view vehicle display, a warm yellow spotlight, top navigation/currency panels, vehicle statistics, and Previous / Selected / Next controls.

The result should look cleaner, more deliberate, and more premium—not like a completely different game. Keep the dark industrial setting and warm amber/gold accent identity, but reduce clutter and improve hierarchy.

This is a **visual presentation task**, not a gameplay, vehicle, economy, or garage-system rewrite.

## 2. Non-negotiable scope and protection rules

### Allowed scope

1. The garage screen's own scene, its garage-specific UI scripts, garage-specific styles/resources, and garage-only visual assets, but only after tracing the actual local dependencies.
2. Garage-only layout, lighting, decoration, typography, panel styling, button styling, stat-bar styling, and visual transitions.
3. Garage-only presentation effects such as a subtle display spotlight, floor contact shadow, restrained floor reflection, and background treatment—provided these do not alter the vehicle source artwork or gameplay rendering.

### Protected scope — do not modify

- Vehicle source artwork, body sprites, wheel sprites, rim sprites, driver/rider artwork, or vehicle preview source images.
- Vehicle physics, `VehicleController`, wheel/suspension configuration, collision shapes, mass, torque, braking, traction, or handling.
- Vehicle registry data, unlock rules, prices, currency, purchase logic, upgrade values, or selection state logic.
- Endless, Indian Roads, Survival, level selection, results, gameplay HUD, menus outside the garage, or other mode scenes.
- Shared world/environment art, terrain, roads, soil, mountains, vegetation, and biome assets.
- Global project settings, autoloads, shared themes, shared UI systems, input maps, rendering settings, or unrelated tests/docs.

**Do not perform a broad cleanup. Do not rename, move, delete, or reformat unrelated files.** Do not change a shared resource just because the garage uses it; create a garage-local override/resource when a safe local solution is possible.

### Before editing

1. Confirm the actual local repository root and current branch.
2. Inspect `git status --short` (or the project's equivalent version-control status) and preserve all pre-existing user/AGY changes. Never reset, stash, checkout over, or overwrite user work.
3. Trace the real garage entry scene, its instantiated child scenes, scripts, theme/style resources, and referenced textures. Do not guess paths or assume that filenames from older reports still exist.
4. Record the precise files that are in scope and explain why each needs editing.
5. If the garage depends on a shared script/resource, inspect the dependency. Prefer a garage-local wrapper, override, or scene-level property over changing shared code. If a shared change is genuinely unavoidable, stop and report the dependency rather than silently modifying it.
6. Establish a before screenshot at the game's actual target resolution and aspect ratio, if the project can be run.

## 3. Visual diagnosis from the supplied garage screenshot

Treat these as the requested visual changes:

### A. Remove the two large decorative side gears

- Remove the oversized mechanical gear decorations at the lower-left and lower-right edges of the garage display.
- They are ornamental only in the screenshot and compete with the vehicle. Confirm they are not functional controls before removing them.
- Do not remove any other gear/mechanical elements that are part of a working control or upgrade feature.
- Remove only the garage instances. Do not delete a shared source texture if another screen uses it.

### B. Simplify the brick/industrial background

- Preserve the industrial workshop concept and dark atmosphere.
- Reduce the sense of repetitive, visually heavy brick detail. Use restrained dark steel/concrete panels or subtle wall variation only if achievable with garage-local resources.
- Do not replace the entire garage with an unrelated luxury showroom or bright environment.
- Keep sufficient contrast behind the selected vehicle so its silhouette remains easy to read.

### C. Refine the yellow lighting

- Keep one clear overhead/key spotlight focused around the vehicle.
- Reduce strong, broad horizontal yellow streaks and duplicated-looking light bands.
- Use soft falloff and restrained warm rim illumination; avoid overexposed yellow patches, hard rectangular glow bands, or lighting that obscures vehicle details.
- Add a subtle ground contact shadow under the tyres if it can be done without changing vehicle assets or world rendering.
- Any floor reflection must be faint and local to the garage; do not add expensive real-time effects that hurt performance.

### D. Give the vehicle display more visual priority

- Keep the selected vehicle as the hero object and preserve its current side-view identity, visible driver, proportions, and vehicle-specific scale rules.
- Improve surrounding negative space and visual balance so decorations/UI do not compete with the vehicle.
- Use consistent framing across all selectable vehicles. Do not distort, crop, stretch, or arbitrarily resize individual vehicles.
- Vehicle movement/idle animation must remain exactly as currently implemented. Do not add vehicle physics or animation changes as part of this garage task.

### E. Clean up the lower information and control area

- Preserve the vehicle name, description, and existing statistics: Power, Grip, Suspension, and Fuel Tank (or the exact current labels/data if they differ locally).
- Improve alignment, spacing, typography, contrast, and label readability.
- Use consistent stat bars with clear tracks, fills, and legible values where values already exist.
- Do not invent, rebalance, recalculate, or hardcode vehicle stats. Continue displaying the existing source values.
- Make the vehicle description easier to read and prevent awkward line wrapping or collisions with buttons.
- Ensure the stats panel and navigation controls do not overlap at supported resolutions/aspect ratios.

## 4. Button and navigation redesign

Create a coherent visual language for the garage controls. The current screenshot has orange top panels, blue Previous/Next buttons, and a green Selected button. Keep the meaning of each state clear, but unify shape, typography, spacing, outlines, and interaction feedback.

### Top controls

Preserve the existing actions and their exact behaviour:

- Trophy / achievements.
- Crown / premium or reward feature (use the actual existing action; do not guess).
- Currency display.
- Share.
- Home.

Refine icon sizing, panel padding, alignment, and button hit areas. Do not change currency values, reward behaviour, navigation destinations, or share behaviour.

### Bottom controls

- Previous: retain existing previous-vehicle action.
- Selected / Selected (Active): preserve the existing selection state and action semantics. Use a clear active treatment; do not imply that an already-selected vehicle needs to be purchased.
- Next: retain existing next-vehicle action.

Button requirements:

- Consistent corner radius, border treatment, icon/text alignment, font family/weight, and spacing.
- Clear normal, hover/focus, pressed, disabled, locked, and active states where those states already exist in the code.
- Ensure readable contrast against the dark garage background.
- Use sufficiently large touch targets for mobile controls.
- Keep keyboard/controller focus and existing input actions working.
- Do not wire new or decorative buttons to fake actions.

### Optional actions — only if they already exist

If the game already has working Upgrade, Customize, Unlock, or Select flows, improve their garage presentation consistently. Do not introduce a new button or feature just to fill empty space. Never create non-functional controls or placeholder navigation.

## 5. Design system direction

Use a restrained **Premium Offroad Garage** style:

- Base: charcoal, deep graphite, dark steel.
- Accent: warm amber / muted gold, retaining the game's recognizable orange-gold identity.
- Active state: restrained green only where it communicates a real selected/confirmed state.
- Secondary navigation: neutral steel/blue-gray only if it remains consistent with the overall palette; avoid the current disconnected colour treatment.
- Text: clear hierarchy—vehicle name first, short description second, stats third, navigation labels last.
- Lighting: one focused warm key light, subtle cool/dark fill, soft grounding shadow.
- Decoration: minimal and purposeful. The vehicle should receive most of the viewer's attention.

Do not introduce excessive glow, bloom, particles, lens flares, animated gears, complex reflections, or multiple competing light sources. Avoid a generic mobile-game UI kit appearance; keep the garage's own identity.

## 6. Layout and responsive behaviour

- Match the project's actual viewport configuration; inspect `project.godot` and the garage's existing layout rules before changing anything.
- Preserve the current intended orientation and aspect ratio.
- Check the native development resolution and at least one narrower/wider supported aspect ratio if the project supports them.
- Prevent text clipping, button overlap, UI outside the safe area, and vehicle cropping.
- Preserve existing anchors, containers, scaling rules, and input hitboxes unless a garage-local visual correction is required.
- Verify the complete garage at the actual gameplay display size, not only in an enlarged editor view.

## 7. Functional preservation checklist

The following must behave exactly as before:

1. Previous and Next vehicle navigation.
2. Selected vehicle state and confirmation.
3. Locked/unlocked vehicle presentation and any existing purchase/unlock path.
4. Currency display and updates.
5. Trophy/achievement button action.
6. Crown/reward button action.
7. Share action.
8. Home navigation.
9. Vehicle name, description, and stat data binding.
10. Garage entry/exit and return to the correct previous screen.
11. Existing audio, input, focus, and mobile touch interactions.

Do not replace real signals/callbacks with mock behaviour. Do not duplicate signal connections or introduce state desynchronization.

## 8. Performance requirements

- Keep the garage responsive and smooth at the project's existing performance target.
- Prefer static or low-cost lighting and shadows over expensive per-frame effects.
- Avoid unnecessary shader complexity, high-frequency animations, and excessive transparent layers.
- Do not increase texture sizes or add large assets without a demonstrated visual need.
- Avoid per-frame node creation or expensive layout recalculation.
- Check for rendering warnings, missing textures, invalid resources, and script errors.

## 9. Implementation sequence

Work in small reviewable steps:

### Phase 1 — Audit and map

- Identify the garage root scene and all direct/indirect garage dependencies.
- Identify the two side gear instances and confirm they are decorative.
- Identify the background, lighting/glow elements, top control panels, stats panel, and Previous/Selected/Next controls.
- Trace every button to its existing signal/callback/action.
- Record protected shared resources and the exact proposed file list.

### Phase 2 — Remove only the unwanted decoration

- Remove/disable the two large side gear instances in the garage scene only.
- Check that no required controls or shared scenes are affected.

### Phase 3 — Background and lighting refinement

- Simplify the wall treatment locally.
- Refine the key spotlight and reduce excessive yellow bands.
- Add restrained vehicle grounding only if safe and visually justified.

### Phase 4 — UI hierarchy and controls

- Improve the vehicle title/description/stat area.
- Unify top controls and lower navigation buttons.
- Preserve every existing action and state.

### Phase 5 — Validation and visual review

- Run the project and inspect the garage in-game.
- Navigate through every vehicle category and confirm no vehicle is clipped or inconsistently scaled.
- Test all visible garage buttons.
- Check locked and unlocked states, selected state, and currency updates if available.
- Capture an after screenshot at the same resolution as the before screenshot.
- Inspect the diff and confirm only approved garage-specific files changed.

## 10. Acceptance criteria

The work is complete only when all conditions below pass:

- [ ] The two large decorative side gears are gone from the garage only.
- [ ] No shared gear texture/resource has been deleted if it is used elsewhere.
- [ ] The industrial garage identity remains recognizable.
- [ ] Background brick/metal detail is calmer and does not compete with the vehicle.
- [ ] Yellow horizontal light streaks are reduced; vehicle lighting is focused and controlled.
- [ ] The displayed vehicle remains correctly framed, proportioned, and readable.
- [ ] The name and description are legible and do not collide with controls.
- [ ] Power, Grip, Suspension, and Fuel Tank values still come from the existing data source.
- [ ] Top actions and Previous/Selected/Next actions all work exactly as before.
- [ ] Selected, locked, disabled, and focus states remain clear and correct.
- [ ] No garage UI overlap/clipping at supported resolutions.
- [ ] No changes to vehicle artwork, vehicle physics, drivers, game modes, world assets, or unrelated systems.
- [ ] No new Godot errors, missing resources, or warnings caused by the changes.
- [ ] The final changed-file list contains only approved garage-specific files/resources.

## 11. Mandatory change-control rules

Before each edit, confirm the target belongs exclusively to the garage. If a resource is shared with another screen or mode, do not alter it globally. Prefer a garage-local instance override or duplicate garage-specific resource where appropriate.

Do not modify any file merely because it is nearby or convenient. Do not perform opportunistic refactoring. Do not alter vehicle scenes or source vehicle art as part of this task. Do not edit global fonts/themes/project settings unless a garage-local alternative is impossible; in that case, stop and report the blocker instead of broadening scope without approval.

If a required improvement cannot be completed within the approved scope, leave that part unchanged and report the limitation.

## 12. Final report required from AGY

After implementation, report:

1. Exact garage root scene identified.
2. Exact files changed, with one-line reasons.
3. Which decorative instances were removed.
4. What background, lighting, typography, buttons, and stat-panel improvements were made.
5. Confirmation that all existing button actions and data bindings remain intact.
6. Validation performed, including resolution and vehicle-navigation checks.
7. Before/after screenshots, if the environment can be run.
8. Test/runtime results and any remaining issue.
9. Confirmation that no protected files, folders, vehicle assets, physics, or other modes were modified.

**Final instruction:** Improve the garage's visual quality only. Preserve the entire game outside the garage. Make the smallest safe set of garage-specific changes that produces a clear, premium improvement.
