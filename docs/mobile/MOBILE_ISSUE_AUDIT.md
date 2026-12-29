# Mobile Issue Audit

**Date:** 2026-12-26 | **Branch:** `feature/name-added` (with uncommitted audio/image work) | **Status:** inspection only, nothing fixed

## How this was checked

| Method | What it can prove |
|---|---|
| Reading scripts, scenes, `project.godot`, `export_presets.cfg` and the built APK's manifest | Exact causes in code and settings |
| Running a **temporary copy** in Godot 4.7.2 on a PC with simulated fingers | Touch logic, pause/resume, stuck inputs |
| Rendering 14 screens at 4 shapes: 1280x720 (16:9), 1600x720 (20:9), 1680x720 (21:9), 1280x960 (4:3) | Layout, clipping, button and text sizes |
| Timing frames and memory on the PC | Relative cost only, **not** phone FPS |

**Not done:** nothing was run on a real Android device. **The gameplay screenshots mentioned in the task were not received** and none were found in the project, so issues visible only in them may be missing here. "Screenshot reference" below names the audit's own render.

Status: **Verified** = proven in code and/or by a PC run. **Device test** = needs a phone to confirm.

## Issues

| ID | Section | Problem | Severity | Affects | Status |
|---|---|---|---|---|---|
| MOB-01 | All driving modes | Touch pedals cannot tilt the car in the air | Critical | Android | Verified |
| MOB-02 | All screens | Android Back closes the game, even mid-run | Critical | Android | Setting verified; device test |
| MOB-03 | Startup, all modes | About 640-750 MB of textures held in memory | High | Both, serious on Android | Verified on PC; device test |
| MOB-04 | All driving modes | Game does not pause when the app loses focus | High | Both | Verified; device test |
| MOB-05 | All driving modes | Held controls can stay stuck after losing focus | High | Android | Verified in simulation; device test |
| MOB-06 | Garage, Settings, Indian Roads, pause | Many buttons are below the 48dp touch size | High | Android | Verified |
| MOB-07 | Route selection, route map, garage, Indian Roads HUD | Text is very small on a phone | High | Android | Verified |
| MOB-08 | All HUDs and menus | No notch / rounded-corner safe area handling | Medium | Android | Code verified; device test |
| MOB-09 | HUD, pause, game over | Keyboard instructions shown to touch players | Medium | Android | Verified |
| MOB-10 | Settings, death | Vibration permission is missing | Medium | Android | Verified in APK; device test |
| MOB-11 | Survival | Gas stops responding after the nitro offer | Medium | Both | Verified |
| MOB-12 | Main menu | About 2,190 draw calls on a still screen | Medium | Both, heavier on Android | Verified |
| MOB-13 | Indian Roads | Scenery ends before the right edge on wide screens | Medium | Both, wide screens only | Verified |
| MOB-14 | Endless Game Over | No Main Menu button | Medium | Both | Verified |
| MOB-15 | Endless, Survival | Old terrain is kept for 400 m, so object count keeps growing | Medium | Both | Verified; device test |
| MOB-16 | Indian Roads, mode changes | Freeze when a mode or route starts | Medium | Both, longer on Android | Verified on PC; device test |
| MOB-17 | Save system | A kill during saving can reset all progress | Medium | Both, likelier on Android | Code verified |
| MOB-18 | Endless, Survival | Possible uneven motion on 90/120 Hz screens | Medium | Both | Device test |
| MOB-19 | Settings, quit dialog | `Boxy-Bold` text is hard to read | Low | Both | Verified |
| MOB-20 | Survival HUD | Shield badge says READY at 0/5 gems | Low | Both | Verified |
| MOB-21 | Settings | Volume sliders write the save file on every step | Low | Both | Verified |
| MOB-22 | Route selection | Sixth route (Telangana) is cut off at 16:9 | Low | Both | Verified; scrolling needs device test |
| MOB-23 | Export | Only a debug APK exists | Low | Android | Verified |

## Measured button sizes

The game always lays out on a 720-unit-high canvas. On a phone 360-411dp high, 1 unit is about 0.50-0.57dp, so the usual 48dp minimum is about **84-96 units**.

| Button | Size (units) | Approx. dp height | Verdict |
|---|---|---|---|
| Gas / Brake, Endless and Survival | 126x176 | 88-100 | Good |
| Gas / Brake, Indian Roads | 121x126 | 63-72 | Good |
| Nitro | 128x128 (Indian Roads 100x105) | 53-73 | Good |
| Shield | 114x120 | 60-68 | Good |
| Main menu signs | 293x111 | 56-63 | Good |
| Pause, Endless / Survival | 70x70 / 68x62 | 31-40 | Small |
| Pause menu buttons | 286x67 | 34-38 | Small height, wide enough |
| Nitro offer buttons | 174x58 | 29-33 | Small |
| Indian Roads Pause / Map | 50x61 / 44x61 | 31-35 | Small and side by side |
| Drive Route | 270x50 | 25-29 | Small |
| Settings Close, Quit Yes/No | 160x48, 150x48 | 24-27 | Small |
| Garage Prev / Next / Select | 114x42, 252x42 | 21-24 | Too small |
| Garage Home / Share / Trophy / Crown | about 46x44 | 22-26 | Too small |
| Volume sliders | 408x32 | 16-18 | Too small |
| Route Explore buttons (the whole card is also tappable) | 198x28 | 14-16 | Too small |
| Haptics switch | 77x26 | 13-15 | Too small |
| State pins on the India map | 40x26 | 13-15 | Too small, some almost touch |

## Measured text sizes

| Screen | Labels under 14 units | Smallest |
|---|---|---|
| Route map | 51 of 53 | 9 (about 5dp) |
| Route selection | 29 of 31 | 9 |
| Indian Roads HUD | 8 of 12 | 11 |
| Garage | 5 of 7 | 11 |
| Endless, Survival, pause, results, settings | 0 | 15-18 (about 8-10dp) |

## Checked and working (PC simulation)

- Gas + Nitro, Gas + Brake and Gas + Pause work together with two fingers, in either order for Gas and Nitro. Shield also responds to a second finger.
- Fingers that slide off Gas or Nitro release correctly.
- Pause and Resume work by touch in all three modes. Lifting a finger while paused does not leave Gas stuck.
- No HUD panels overlap at the four shapes. No buttons fall outside the screen except the scrollable route list (MOB-22).
- Orientation is landscape both ways. The APK has 32-bit and 64-bit ARM code, minimum Android 7.0 (SDK 24), target SDK 36.
- Frame times on the PC stayed near 16.7 ms while driving 280-350 m in each mode, apart from the start freeze in MOB-16.

## Not covered

- Car physics, collisions, collectibles, fuel use and restart were not individually re-tested for this audit. No Android-specific code was found in them apart from the input issue in MOB-01. They are on the device checklist.
- Only the Tamil Nadu route was run. Heaven, Hell and the other five routes were not rendered.
- `docs/ANDROID_BUILD_QA.md` says peak texture memory is 124.8 MB and the build is production ready. This audit's measurements do not support that.
