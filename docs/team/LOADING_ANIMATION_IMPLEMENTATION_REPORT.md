# Loading Animation: Implementation Report

Date: 2026-12-23. Status: implemented, waiting for approval.

## Inspection (before any change)

| Item | Finding |
| --- | --- |
| Old screen | `scenes/loading/CarLoadingScreen.tscn` with `scripts/loading/CarLoadingScreenController.gd` (garage scene, parked car, engine start) |
| Where it appeared | Startup only. Endless, Survival and Indian Roads opened with no loading screen |
| Old progress | A fixed 8 second timer, held at 96 % if the menu was not loaded. `Main.gd` preloaded every scene before the screen appeared, so there was almost nothing left to load |
| Scene switching | `scripts/core/Main.gd`, driven by signals from the main menu |
| Video | H.264 High, 1280x720, 60 fps, 9.0 s, 540 frames, 1.7 MB, no audio |
| Video timeline | 0-8 s is exactly 0-100 %, then the wrecked car idles. Impacts: barrel about 21-35 %, tyre 46-61 %, metal sheet 74-88 % |

## Playback approach

Godot's built-in video player supports Ogg Theora, not MP4/H.264. A converted video would still run on
its own clock, with the percentage baked into the picture, so it could not show real progress.

The screen is therefore a native animation cut from the supplied video. Nothing was redrawn:

- Every second video frame (0-500) is cropped and packed into six texture sheets.
- The wooden bar, its fill and all 101 percentage images (0-100 %) are also taken from the video.
- `CarDestructionFrames.gd` is the generated table that says where each piece goes.

## Progress synchronization

- Progress comes from `ResourceLoader.load_threaded_get_status()`.
- The shown value never exceeds real progress and never goes backwards.
- It stops at 99 % until the destination scene is loaded, created and in the tree. Only then does it show 100 %.
- Car position, impacts, damage, fill and percentage all follow this value.
- If loading stalls, an impact in motion finishes and the car then keeps driving in place.
- `min_sweep_sec` (4 s) limits how fast the bar can run, so the impacts stay readable. On a fast device
  this makes loading longer than strictly needed. Lower it in `CarDestructionLoadingScreen.tscn` to shorten it.

## Integration

| Transition | Behaviour |
| --- | --- |
| Startup | Loading screen while menu, garage and settings load |
| Endless, Survival, Indian Roads | Loading screen while that mode loads. Survival difficulty is kept |
| Back to menu, garage, settings | Immediate, no loading screen (already loaded at startup) |
| Restart in a mode, choosing a state in Indian Roads | Unchanged, handled inside each mode |
| Load failure | Error is logged and the game returns to the menu |

Game modes are no longer all held in memory from startup. Each is loaded on entry and released on exit.

## Files

- Added: `scenes/loading/CarDestructionLoadingScreen.tscn`, `scripts/loading/CarDestructionLoadingScreen.gd`,
  `scripts/loading/CarDestructionFrames.gd`, `assets/ui/loading/` (8 images), `tests/test_loading_screen.gd`
- Modified: `scripts/core/Main.gd`
- Removed: `scenes/loading/CarLoadingScreen.tscn`, `scripts/loading/CarLoadingScreenController.gd` and its `.uid`
- Kept: the garage images used by the old screen, because they are shared garage assets

## Android

- The sheets import as ASTC, matching the project's ETC2/ASTC setting: about 24 MB in the package before
  APK compression, and about 25 MB of video memory, only while the screen is visible.
- The MP4 is not a Godot resource, so it is not exported.
- Not yet run on an Android device.
