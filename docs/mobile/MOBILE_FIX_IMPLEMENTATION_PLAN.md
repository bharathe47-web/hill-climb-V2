# Mobile Fix Implementation Plan

**Status: waiting for approval. Nothing here has been implemented.**

## Ground rules for every fix
- Mobile-only behaviour is switched by a platform check, so the PC game keeps its current layout and controls.
- No change to physics values, terrain generation, assets, audio or theme. No new dependencies.
- One phase at a time, with the existing tests run before and after, then a phone check.

## Phases

| Phase | Fixes | Main files | PC impact | Risk |
|---|---|---|---|---|
| 1. Gameplay blockers | MOB-01 tilt with pedals; MOB-02 Back button | HUD scripts, `project.godot`, menu/garage/settings/mode controllers | None (tilt gated to mobile; PC has no Back button) | Low to medium. Tilt changes how the car feels on a phone: it will match PC |
| 2. Touch and lifecycle | MOB-04 auto-pause; MOB-05 stuck controls; MOB-11 gas after nitro offer | Pedal, HUD and mode controllers | MOB-11 also fixes PC clicks | Low |
| 3. HUD and scaling | MOB-08 safe area; MOB-07 text; MOB-09 keyboard wording; MOB-13 wide backgrounds | HUD scripts, Indian Roads controller | MOB-13 also improves ultra-wide PC screens | Medium. Larger text needs overflow checks |
| 4. Menus and garage | MOB-06 touch sizes; MOB-22 route list; MOB-14, MOB-19, MOB-20 if approved | Garage, settings, route selection, pause, results | MOB-14/19/20 are visible on PC | Low to medium |
| 5. Performance | MOB-03 memory; MOB-12 menu drawing; MOB-16 start freeze; MOB-15, MOB-18 only if phone tests show a problem | `Main.gd`, `HomeSignChains.gd`, Indian Roads controller | Loading between modes if MOB-03 applies to PC | Medium to high for MOB-03 |
| 6. Android and data safety | MOB-10 vibration; MOB-17 safe saving; MOB-21 slider saving; MOB-23 release build | `export_presets.cfg`, `SaveManager.gd`, settings | Saving is safer on PC too | Low, but back up saves when testing |

If memory crashes show up on a real phone, move MOB-03 to phase 1.

## Done when

| Phase | Check |
|---|---|
| 1 | Holding Gas or Brake in the air rotates the car as D/A do on PC; Back never closes the app during a run |
| 2 | After Home and return, the pause menu is showing and no control is stuck |
| 3 | Nothing sits under the cutout; no text is clipped; backgrounds fill 20:9 and 21:9 |
| 4 | Every button's touch area is at least 48dp, or the exception is listed |
| 5 | Memory and FPS recorded on a low-memory phone before and after |
| 6 | Vibration works and can be turned off; an interrupted save keeps the previous progress |

PC check for every phase: the same screens at 1280x720 look identical to before, except for changes approved below.

## Decisions needed

| # | Question | Recommendation |
|---|---|---|
| 1 | Should Gas/Brake also tilt on phones, as A/D do on PC? The alternative is separate tilt buttons. | Yes, use the pedals: it matches PC and adds no buttons |
| 2 | May modes load on demand, with a short loading screen between them (MOB-03)? | Yes on Android; keep PC as it is |
| 3 | The pause panel image contains keyboard text (MOB-09). Cover it on mobile, or leave it? | Cover it on mobile with a plain panel-coloured strip |
| 4 | Fix the shared UI items on PC too: Main Menu on Endless Game Over, readable font, shield badge (MOB-14, 19, 20)? | Yes, but they do change the PC screens slightly |
| 5 | Keep the six loading sheets lossy, or restore GPU compression? Restoring uses less memory but adds about 24 MB to the APK. | Decide after a low-memory phone test |

## Would help before starting
- The mobile gameplay screenshots, which did not arrive.
- Phone model, Android version and RAM for the device where problems were seen.
