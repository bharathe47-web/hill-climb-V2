# Mobile Android Testing Checklist

Part A holds **actual results** (PC only). Part B holds **proposed phone tests: none have been run.**

## Part A. Actual results (2026-12-26, PC, Godot 4.7.2, temporary project copy)

| Test | Endless | Survival | Indian Roads |
|---|---|---|---|
| Gas + second finger on Brake | Pass | Pass | Pass |
| Gas + second finger on Nitro | Pass | Button responds; boost needs bought nitro | Pass |
| Nitro first, then Gas | Pass | Not run | Pass |
| Gas + second finger on Pause | Pass | Pass | Pass |
| Gas + second finger on Shield | n/a | Pass | n/a |
| Touch Pause, then Resume | Pass | Pass | Pass |
| Finger lifted while paused: Gas not stuck | Pass | Pass | Pass |
| Pedals tilt the car like PC keys | **Fail** (MOB-01) | **Fail**, tilt action not pressed | **Fail**, tilt action not pressed |
| Pauses on focus loss | **Fail** (MOB-04) | **Fail** | **Fail** |
| Controls release on focus loss | **Fail**, Nitro stuck (MOB-05) | Gas passes; Nitro not run | **Fail**, Gas and Nitro stuck |
| Gas works after nitro offer | n/a | **Fail** (MOB-11) | n/a |
| Frame time while driving, p50 / p99 | 16.7 / 17.7 ms | 16.7 / 18.1 ms | 16.7 / 17.9 ms, one 555 ms freeze |

Frame rates were capped at 60 and nothing was drawn, so these show script and physics cost only.

| Layout | 16:9 | 20:9 | 21:9 | 4:3 |
|---|---|---|---|---|
| HUD panels do not overlap | Pass | Pass | Pass | Pass |
| Buttons on screen | Route list scrolls (MOB-22) | Pass | Pass | Route list scrolls |
| Indian Roads scenery fills the screen | Pass | **Fail** (MOB-13) | **Fail** (MOB-13) | Pass |

| Other | Result |
|---|---|
| APK signature and contents | Pass |
| Texture memory after startup | 642 MB in the menu, 741 MB peak (MOB-03) |

## Part B. Proposed phone tests

Record for each device: model, Android version, RAM, screen size and shape, refresh rate, APK date, debug or release.

**Suggested devices:** small phone (under 5.8"), medium 20:9 phone with a punch-hole, large 21:9 or 120 Hz phone, 4:3 or 16:10 tablet, and one phone with 3 GB RAM or less.

### Install and start
- [ ] Installs and opens; loading reaches 100% without a crash
- [ ] Startup time recorded
- [ ] Landscape in both directions; rotating 180 degrees keeps the layout

### Screens (repeat per device)
- [ ] Nothing hidden by the notch, punch-hole or rounded corners
- [ ] No clipped or overlapping text; emoji on route selection display correctly
- [ ] Fuel, nitro, distance, coins, hearts, gems and speedometer readable at arm's length
- [ ] Main menu, garage, settings, survival difficulty, route selection, route map, pause and Game Over all usable by thumb

### Touch
- [ ] Gas, Brake, Nitro and Shield alone and in pairs
- [ ] Gas/Brake tilt in the air (after MOB-01)
- [ ] Sliding off a button releases it
- [ ] No accidental Back swipe while using the edge pedals
- [ ] Route list and volume sliders respond to dragging

### Menus and garage
- [ ] Previous/Next through all vehicles; Select shows as active and is used in a run
- [ ] Home, Settings, Close, Quit Yes/No work
- [ ] All six routes selectable; Drive Route starts the chosen one
- [ ] Back on every screen: main menu, settings, garage, route selection, driving, paused, Game Over

### Gameplay (each mode)
- [ ] Car movement, camera and terrain look the same as on PC
- [ ] Collisions, coins, fuel, gems, nitro and lives behave as on PC
- [ ] Pause, resume, retry, Game Over and return to menu
- [ ] Endless beyond 1,000 m, including Heaven and Hell; all six Indian Roads routes

### Lifecycle
- [ ] Home and return, screen lock, incoming call, notification shade, app switcher: during driving, while paused and in menus
- [ ] No stuck Gas, Brake or Nitro afterwards
- [ ] Coins and selected car survive force-closing the app

### Audio
- [ ] Music, engine, nitro and effects play and loop without clicks or gaps
- [ ] Sound stops in the background and returns once, not doubled
- [ ] Volume settings and Bluetooth/headphones work

### Performance (use a release build where possible)
- [ ] FPS in the menu and in each mode, average and worst; target 60
- [ ] Memory after startup, in each mode and after 10 mode changes (`adb shell dumpsys meminfo com.hillclimb.v2`)
- [ ] Freeze length when each mode and route starts
- [ ] 20 minutes of play: heat, battery drop, FPS at the end
- [ ] Smooth motion on 90/120 Hz screens in all modes

### Results log (fill in)

| Date | Device / Android / RAM | APK | Test | Pass / Fail | Notes |
|---|---|---|---|---|---|
| | | | | | |
