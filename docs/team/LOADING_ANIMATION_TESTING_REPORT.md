# Loading Animation: Testing Report

Date: 2026-12-23. Tested on Linux with Godot **4.8** (the installed version; the project targets 4.7.2),
in an isolated overlay so project files and player saves were not touched.

## Results

| Check | Method | Result |
| --- | --- | --- |
| Startup reaches the menu | `tests/test_loading_screen.gd` | Pass |
| Endless, Indian Roads, Survival (all 3 difficulties) open correctly | same | Pass |
| Starts at 0, ends at 100, never backwards | same | Pass |
| Never ahead of real progress, 100 % only once the scene is in the tree | same | Pass |
| Back to menu and garage show no loading screen | same | Pass |
| 4 repeated loads: node count stays at 157, loading textures released | same | Pass |
| Stall: percentage holds, impact finishes, wheels keep turning | same | Pass |
| Missing scene reports a failure | same | Pass |
| Old loading scene is gone | same | Pass |
| Looks like the video | 18 rendered frames compared with the video | Pass, mean difference 0.11-0.35 out of 255 |
| All 101 percentage images | Viewed | Pass |
| 16:9, 20:9 and 4:3 layout | Rendered and viewed at 65 % | Pass |
| No black frames at startup and into each mode | Every rendered frame checked | Pass, 0 black frames |

## Performance (this PC, software rendering)

- Real load time: startup 0.8 s, Endless 2.1 s, Indian Roads 1.7 s, Survival 1.9 s.
- Loading screen ready 73 ms after launch of the main scene.
- Memory over 4 repeated Endless loads: flat (114.6 MB static, 373.7 MB video).
- The picture pauses while a mode is being built at 99 %. The longest frame was 8 s for Survival with
  software rendering; the same step took about 1-2 s in total without rendering. Needs checking on a phone.

## Not tested

- **Existing regression tests:** not run. Permission to run them was blocked in this session.
- **Tests likely to need updating:** some expect a mode a few frames after a menu button is pressed
  (`test_core_architecture_and_navigation`, `test_indian_roads_integration`,
  `test_gameplay_playability_check`, `test_main_menu_and_save`). They also expect the menu a few frames
  after launch, which the old 8 second screen should already have broken. Not confirmed by running them.
- Android device, the Mobile renderer, and Godot 4.7.2.

## Known issues

- On 4:3 tablets, falling objects appear at the edge of the 16:9 picture, slightly below the screen top.
- Godot prints an "ObjectDB instances were leaked at exit" warning when closing. It also appears without
  the loading screen (8 objects, about 190 with it). The count does not grow with repeated loads.
