# Mobile Root Cause Analysis

No user screenshots were received. "Screenshot" names the audit's own render (size + screen), or "none" where the issue is not visual. Causes marked **unverified** need a device test.

## Critical

### MOB-01 Touch pedals cannot tilt the car
- **Section:** Endless, Survival, Indian Roads | **Screenshot:** none | **Severity:** Critical | **Affects:** Android (also mouse clicks on the pedals on PC)
- **Description:** On PC, D drives *and* tilts forward, A brakes *and* tilts back. On a phone, pedals only drive and brake. Players cannot correct a jump or do flips, so flip rewards are out of reach.
- **Root cause (verified):** `project.godot` binds the A/D and arrow keys to both the drive and the tilt actions. The pedals press only `accelerate` / `brake_reverse`. The car reads tilt separately.
- **Evidence:** 0.75 s in the air: D key +18.3 deg, A key -18.2 deg, touch Gas 0.0 deg, touch Brake 0.0 deg.
- **Files:** `scripts/ui/HUDController.gd:244-253`, `scripts/ui/game_hud.gd:1253-1263`, `scenes/modes/indian_roads/IndianRoadsHUD.tscn` (button `action`), `scripts/vehicle/VehicleController.gd:1063-1064`
- **Solution:** On mobile only, make each pedal also press its matching tilt action, exactly as the PC keys do. No physics change.

### MOB-02 Android Back closes the game
- **Section:** All | **Screenshot:** none | **Severity:** Critical | **Affects:** Android
- **Description:** Pressing or swiping Back during a run closes the app. Distance and coins from that run are lost, because runs are saved only when they finish. The menu's "Quit game?" dialog cannot protect against this.
- **Root cause (verified setting, device test for the visible result):** `quit_on_go_back` is on (Godot's default; confirmed `true` at runtime) and the project never turns it off. Only the main menu and route selection listen for Back; Endless, Survival, Indian Roads driving, Garage and Settings do not. With Settings open over the menu, Back would also open the quit dialog underneath it.
- **Files:** `project.godot`, `scripts/core/MainMenuController.gd:151-159`, `scripts/modes/indian_roads/StateSelectionController.gd:617-620`
- **Solution:** Turn the setting off and give every screen a Back action: driving = pause, paused = resume, garage/settings/dialogs = close.

## High

### MOB-03 High texture memory
- **Section:** Startup and all modes | **Screenshot:** none | **Severity:** High | **Affects:** Both; can get the app closed on phones with little memory
- **Root cause (verified):** `scripts/core/Main.gd:43-69` loads the menu, garage, settings, Endless, Survival and Indian Roads at startup and keeps them all. Textures are unpacked in memory, so small files do not mean low memory use.
- **Evidence (PC, OpenGL renderer):** peak 741 MB while loading, 642 MB in the menu, 655-753 MB after switching modes. Loaded alone, Endless used about 266 MB, Survival 368 MB and Indian Roads 349 MB.
- **Related earlier change:** the image task changed the six loading sheets from GPU-compressed to lossy. That saved APK size but adds roughly 50-70 MB while the loading screen shows.
- **Unverified:** actual memory and crash behaviour on phones.
- **Solution:** Load each mode when it is chosen and release it on exit. Trade-off: a short loading screen between modes.

### MOB-04 No automatic pause
- **Section:** All driving modes | **Screenshot:** none | **Severity:** High | **Affects:** Both
- **Description:** After a call, notification or app switch, driving carries on without the player ready.
- **Root cause (verified):** No script pauses on focus loss or app pause. `scripts/ui/MultiTouchPedal.gd` only releases its pedal. Sending those notifications left the game unpaused in all three modes. How long Android itself suspends the game is a device test.
- **Files:** `scripts/core/GameManager.gd`, `scripts/modes/survival/SurvivalController.gd`, `scripts/modes/indian_roads/IndianRoadsController.gd`
- **Solution:** Open the existing pause menu on app pause / focus loss, on mobile only.

### MOB-05 Controls stuck after focus loss
- **Section:** All driving modes | **Screenshot:** none | **Severity:** High | **Affects:** Android
- **Root cause (verified in simulation):** Endless/Survival Gas and Brake release on focus loss; the Nitro button has no such handling. Indian Roads uses `TouchScreenButton` for all three and none release.
- **Evidence:** After simulated focus loss, Endless: Gas released, Nitro still on. Indian Roads: Gas and Nitro both still on.
- **Unverified:** Android may send touch-cancel events that hide this on some phones.
- **Files:** `scripts/ui/HUDController.gd`, `scripts/ui/game_hud.gd`, `scripts/modes/indian_roads/IndianRoadsHUD.gd`
- **Solution:** Release all driving actions when focus is lost. Fix together with MOB-04.

### MOB-06 Small touch targets
- **Section:** Garage, Settings, Indian Roads, pause, dialogs | **Screenshot:** 1600x720 garage, settings, route selection | **Severity:** High | **Affects:** Android
- **Root cause (verified):** Fixed sizes chosen for mouse use; the canvas is always 720 units high, so they shrink on a phone. Sizes are in the audit report.
- **Files:** `scenes/modes/garage/VintageCarGarage.tscn`, `scenes/main/SettingsMenu.tscn`, `scenes/main/MainMenu.tscn`, `scenes/modes/indian_roads/StateSelection.tscn`, `scripts/modes/indian_roads/StateSelectionController.gd`, `scenes/modes/indian_roads/IndianRoadsHUD.tscn`, `scenes/ui/PauseMenu.tscn`
- **Solution:** On mobile only, enlarge the touch area first and the visible button only where there is room.

### MOB-07 Small text
- **Section:** Route map, route selection, garage, Indian Roads HUD | **Screenshot:** 1600x720 route selection, route map | **Severity:** High | **Affects:** Android
- **Root cause (verified):** Fixed font sizes of 9-13 units, about 5-7dp on a phone.
- **Files:** the garage and Indian Roads files above, plus `scripts/modes/indian_roads/RouteMapOverlay.gd` and `IndianRoadsHUD.gd`
- **Solution:** Mobile-only larger font sizes, checked for overflow on each screen.

## Medium

### MOB-08 No safe area handling
- **Section:** All HUDs and menus | **Screenshot:** 1600x720 Endless | **Affects:** Android
- **Root cause (verified in code):** No script reads the display safe area. Panels start 8-10 units from the edge and pedals 28 units. **Unverified:** whether a given phone's cutout really covers them. Already noted as KI-06 in `docs/FINAL_KNOWN_ISSUES.md`.
- **Files:** `scripts/ui/HUDController.gd` (`_wood_place`), `scripts/ui/game_hud.gd` (`_skin_place`), `IndianRoadsHUD.gd:1017`
- **Solution:** Add side margins from the device's reported safe area; zero on PC.

### MOB-09 Keyboard instructions
- **Section:** HUD, pause, Endless ramps | **Screenshot:** 1600x720 Indian Roads, Endless pause | **Affects:** Android
- **Root cause (verified):** Fixed texts: `[SPACE] BOOST`, `[A / <-] BRAKE`, `[D / ->] GAS` (`IndianRoadsHUD.tscn:320,343,366`), `PRESS NITRO / SHIFT NOW!` and `Press BOOST / SHIFT now!` (`HUDController.gd:807,864`), `Press [R] to Retry` (`HUDController.gd:517,542`, `game_hud.gd:1728,1753`). "Escape to resume | R to retry" is painted into the pause panel image.
- **Solution:** Mobile-specific wording. The painted text cannot change without replacing or covering an asset, so it needs a decision.

### MOB-10 No vibration
- **Section:** Settings, death | **Screenshot:** none | **Affects:** Android
- **Root cause (verified):** `scripts/core/HapticsManager.gd` vibrates on death, but the export preset does not enable the vibration permission and the APK requests no permissions. Godot needs it, so the Haptics setting should have no effect. The effect itself is a device test.
- **Files:** `export_presets.cfg`
- **Solution:** Enable the vibrate permission.

### MOB-11 Gas dead after the nitro offer
- **Section:** Survival | **Screenshot:** 1600x720 nitro offer | **Affects:** Both
- **Root cause (verified):** `SurvivalController.gd:1330-1345` releases Gas when the offer opens, but the pedal still believes the finger is down. After closing the offer, Gas does nothing until the finger is lifted and pressed again.
- **Solution:** Reset the pedal's state with the actions, or re-apply the press if the finger is still down.

### MOB-12 Main menu draw calls
- **Section:** Main menu | **Screenshot:** 1600x720 menu | **Affects:** Both
- **Root cause (verified):** `scripts/ui/home/HomeSignChains.gd` draws every chain link from many smooth lines. It costs 2,144 of the 2,192 draw calls; Endless uses about 110. **Unverified:** effect on phone FPS and heat.
- **Solution:** Draw the chains once into a cached image, looking the same.

### MOB-13 Scenery ends early on wide screens
- **Section:** Indian Roads | **Screenshot:** 1600x720 and 1680x720 Indian Roads | **Affects:** Both, wide screens only
- **Root cause (verified):** Cloud, horizon and midground layers repeat every 1280 units, but the engine draws too few copies to fill a wider view. Clouds stop at the right edge at 20:9; at 21:9 the horizon does too. It comes and goes as the layers scroll.
- **Files:** `scripts/modes/indian_roads/IndianRoadsControllerV2.gd:430-482`
- **Solution:** Draw extra copies of these layers on wide screens. No new art.
- **Separate, smaller point:** a vertical seam is visible in the Endless mountain image at every shape. It is in how the art tiles, not a mobile problem.

### MOB-14 Endless Game Over has no exit
- **Section:** Endless Game Over | **Screenshot:** 1600x720 Endless results | **Affects:** Both
- **Root cause (verified):** `scenes/ui/ResultsScreen.tscn` has only Retry, and `Game.gd` ignores pause once a run is finished. The player must retry, pause, then choose Main Menu. Survival does have a Main Menu button.
- **Solution:** Add a Main Menu button in the same style. This adds to the shared UI, so it needs a decision.

### MOB-15 Growing object count
- **Section:** Endless, Survival | **Screenshot:** none | **Affects:** Both
- **Root cause (verified):** `scripts/terrain/TerrainGenerator.gd:35-36` keeps terrain for 40,000 px (400 m) behind the car, and portals for 60,000 px.
- **Evidence:** Endless 709 to 1,951 objects over 299 m; Survival 736 to 3,423 over 349 m. Clean-up starts after 400 m, so this should level off; that was not run. The PC showed no slowdown.
- **Solution:** Measure on a phone first. A shorter distance on mobile may conflict with reversing and terrain rules, so only change it if needed.

### MOB-16 Freeze at mode or route start
- **Section:** Mode changes, Indian Roads | **Screenshot:** none | **Affects:** Both
- **Root cause (partly verified):** The mode is built in one step on the main thread. Indian Roads creates about 2,900 objects at route start and generates some HUD textures pixel by pixel in script (`IndianRoadsHUD.gd:62`). PC: 1,221 ms to enter the route, then one 555 ms frame. The share of each part was not measured.
- **Solution:** Profile, then spread the work over several frames behind a loading screen.

### MOB-17 Save file can be lost
- **Section:** Save system | **Screenshot:** none | **Affects:** Both
- **Root cause (verified in code):** `scripts/core/SaveManager.gd` (`save_game`) overwrites the only save directly, and `load_save` returns defaults if the file is damaged. If Android closes the app mid-write, progress could reset. Not reproduced.
- **Solution:** Write a temporary file, then swap it in, and keep one backup.

### MOB-18 Motion on 90/120 Hz screens
- **Section:** Endless, Survival | **Screenshot:** none | **Affects:** Both
- **Root cause (unverified):** Physics runs at 60 steps per second. Only Indian Roads turns on motion interpolation (`IndianRoadsControllerV2.gd:56-60`). Uneven motion in the other two modes is possible on faster screens. **Requires runtime testing.**

## Low

| ID | Section / screenshot | Root cause | Files | Solution | Affects |
|---|---|---|---|---|---|
| MOB-19 | Settings, quit dialog / 1600x720 | Verified: the `Boxy-Bold` font's blocky outline style is hard to read at 16 units | `SettingsMenu.tscn`, `MainMenu.tscn` | Use the game's other font for these labels | Both |
| MOB-20 | Survival HUD / 1600x720 | Verified: the same "READY" image is used in every state and it is no longer dimmed when not ready | `game_hud.gd:1184-1203` | Dim it until ready | Both |
| MOB-21 | Settings / none | Verified: each slider step saves to disk | `SettingsMenuController.gd:46-54` | Save when the slider is released | Both |
| MOB-22 | Route selection / 1280x720 | Verified: six cards are wider than a 16:9 screen; the list scrolls. Swiping over the cards needs a device test | `StateSelection.tscn` | Test first; make scrolling clearer if needed | Both |
| MOB-23 | Export / none | Verified: the APK is a debug build, which runs scripts slower than a release build. The preset name is "Hill Climb" while the task calls the game Wildroute | `export_presets.cfg` | Release build for performance tests; confirm the name | Android |
