# Garage Full Re-Theme: Vintage Showroom → Mechanic’s Workshop + Dead Code Cleanup

**Build spec for agy.** Two parts: (1) remove the unused duplicate garage screen, (2) fully re-theme the live garage (`VintageCarGarage.tscn`) from its current vintage brick-wall showroom look into an open mechanic’s-workshop look, matching the attached reference image, while keeping all existing UI logic, stats, navigation, and vehicle-selection behavior exactly as-is.

## Reference image (attached separately to agy)

A red-and-gold open-top dune buggy on a raised workshop lift, inside a well-lit mechanic’s garage: angled skylights letting in daylight, hanging pendant lights, brick walls, a pegboard wall of hand tools, a workbench with a drill press and a diagnostic monitor, a red rolling tool chest, a tire/wheel rack on the wall, coiled exhaust pipes, fuel cans, a shelved engine on a stand, a welding mask and clamp station, an open roller door showing daylight outside, and an air compressor. A mechanic/driver character sits visibly in the car’s cabin. UI chrome: trophy + crown icons top-left, a coin-count pill top-center, share + home icons top-right, vehicle name/description banner at the bottom with Power/Grip/Suspension/Fuel Tank stat bars, prev/next arrows either side of the car, and a “SELECT VEHICLE” button.

---

## PART 1 — Remove the dead duplicate garage screen

The repo currently has two separate garage implementations:

- **`scenes/modes/garage/VintageCarGarage.tscn`** + `VintageCarGarageController.gd` — the live one, reached from the main menu via `start_garage_requested` → `MainController.load_garage()`. This is the one being re-themed in Part 2 and must be kept.
- **`scenes/ui/GarageMenu.tscn`** + `GarageMenu.gd` — orphaned. Its trigger signal `open_garage_requested` (declared in `MainMenuController.gd`) is never actually emitted anywhere, so this screen is unreachable in the live game.

Remove the dead one cleanly:

- Delete `scenes/ui/GarageMenu.tscn` and `scripts/ui/GarageMenu.gd` (and its `.uid`).
- Remove the `open_garage_requested` signal declaration from `MainMenuController.gd` (confirm first that nothing else emits or connects to it besides the already-identified dead wiring in `Main.gd`).
- Remove `default_garage_menu_scene` and `load_garage_menu()` from `Main.gd`, and the `open_garage_requested` connection block that references it.
- Update or remove any tests that reference the dead scene/script (`tests/test_garage_new_vehicles.gd` and the `GarageMenu`-related assertions in `tests/test_core_architecture_and_navigation.gd`) — rewrite them to test `VintageCarGarageController` instead where the same coverage (vehicle listing, selection persistence, navigation in/out) is needed, rather than just deleting coverage.
- Confirm `tests/test_vintage_car_garage.gd` and `tests/test_restored_original_ui.gd` (which already test the live scene) still pass unchanged.
- Do not touch `VehicleRegistry.gd`, `SaveManager.gd`, or any vehicle scenes — this part is purely removing the unused parallel UI, not touching shared data/logic.

## PART 2 — Re-theme the live garage to the workshop look

### What stays exactly as-is (do not touch)

- All UI logic, signals, and behavior in `VintageCarGarageController.gd`: vehicle cycling (prev/next), select/unlock flow, coin balance display, stat bar wiring (Power/Grip/Suspension/Fuel from `stat_ratings`), trophy/crown/share/home button hookups, info dialog popups, SaveManager persistence.
- The on-screen positions/roles of: trophy + crown icons (top-left), coin banner (top-center), share + home icons (top-right), vehicle name/description, stat bars, prev/next arrows, and the “SELECT VEHICLE” button. Only their surrounding art direction changes, not their layout logic or anchors, unless a specific new background element requires a minor anchor adjustment to avoid overlap.
- The existing icon set (`icon_trophy.png`, `icon_crown.png`, `icon_gold_coin.png`, `icon_share.png`, `icon_home.png`) and wooden banner panels — these already read as gold-on-dark icons consistent with the reference image’s style, so keep them unless a close visual comparison once the new background is in shows they clash.
- The existing vehicle roster, vehicle body/wheel art, and `VehicleRegistry.gd` data (speed/torque/weight/stat\_ratings) — this spec changes the *environment* around the vehicle, not the vehicles themselves.

### What changes — new workshop asset pack needed

The current look (`assets/garage/01_background/*`, `02_decorations/*`, plus the spotlight/floor-glow/vignette VFX) is a vintage industrial brick-wall showroom. Replace it with a new, same-structure asset pack themed as an open mechanic’s workshop, matching the reference image:

- **Background:** garage interior with angled skylights showing daylight, exposed roof beams/trusses, brick or concrete walls, hanging pendant lights, an open roller door at one side showing a glimpse of daylight/exterior.
- **Left-side decorations:** a pegboard wall of hand tools (wrenches, pliers, screwdrivers), a workbench with a drill press and a small diagnostic monitor/screen, a red rolling tool chest with drawers.
- **Right-side decorations:** a wall-mounted tire/wheel rack, coiled exhaust pipes/hoses hanging on hooks, red and yellow fuel cans, a shelved engine on a stand, a welding mask + clamp/vice station, an air compressor unit.
- **Floor/lift:** the car sits on a raised hydraulic-lift platform with black/yellow hazard-stripe edge markings (replacing the current flat spotlight floor), with the existing car shadow/glow VFX re-anchored under it.
- **Driver/mechanic character:** add a small character (head and shoulders) sitting in the cabin of whichever vehicle is on display, visible above the vehicle body — build this as its own layered sprite (not baked into each vehicle body), with its seat position/scale tunable per vehicle the same way the existing `_SHADOW_PROFILES` dictionary tunes the shadow per vehicle, since cockpit height/position differs across the vehicle roster.
- Keep the existing lighting approach (a soft overhead glow + gentle vignette) but adapt its warmth/color to a bright daylight-through-skylight feel rather than the current moody yellow spotlight-in-the-dark look.

Follow the same folder structure and manifest-documentation approach already used for the current pack (`assets/garage/README.md`’s `01_background/ 02_decorations/ 03_vehicle/ 04_lighting_and_vfx/ 05_ui/ 06_audio/` layout and checklist table) for this new set, so it’s self-documented the same way. Source or generate this new art (agy should use whatever asset-sourcing/generation workflow produced the existing vintage pack) using the attached reference image as the target style; if that workflow needs the reference image committed into the repo for its own use (e.g. under `docs/team/` or a reference-assets folder), that’s fine — just don’t wire gameplay code to read it directly as a runtime texture.

### Non-goals / constraints

- No change to gameplay, vehicle stats, unlock costs, or save data — purely visual re-theme of the garage environment plus the cleanup in Part 1.
- No change to Indian Roads, Survival, or Endless mode scenes/assets.
- Keep audio as-is for now (existing garage ambience track) unless the new workshop art pack naturally wants a different ambience — flag that as a separate follow-up rather than bundling it in here.

## Testing checklist for agy to confirm before reporting done

- [ ] `scenes/ui/GarageMenu.tscn` and `scripts/ui/GarageMenu.gd` are deleted; project compiles with no dangling references to them.
- [ ] `open_garage_requested` signal and its dead wiring in `Main.gd`/`MainMenuController.gd` are removed; `start_garage_requested` → live garage path is untouched and still works.
- [ ] Tests that referenced the dead scene are rewritten against `VintageCarGarageController` (not just deleted) and pass; `test_vintage_car_garage.gd` and `test_restored_original_ui.gd` still pass unchanged.
- [ ] Garage background now reads as an open mechanic’s workshop (skylights, pegboard/tools, workbench, tool chest, tire rack, hoses, fuel cans, engine stand, welding station, air compressor, roller door) instead of the vintage brick showroom.
- [ ] Car sits on a hazard-striped raised lift platform.
- [ ] A driver/mechanic character is visible sitting in the car for every vehicle in the roster, correctly seated (no floating/clipping) per vehicle via a tunable per-vehicle offset.
- [ ] Trophy/crown (top-left), coin banner (top-center), share/home (top-right), vehicle name/description, Power/Grip/Suspension/Fuel stat bars, prev/next arrows, and “SELECT VEHICLE” button all still present, correctly positioned, and fully functional exactly as before.
- [ ] Switching vehicles with prev/next still updates stats, name, description, unlock/select state, and now also the driver figure, correctly for every vehicle.
- [ ] No frame-rate or load-time regression from the new background/decoration assets.
