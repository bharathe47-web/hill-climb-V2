# Automated Tests Directory

This directory contains automated integration and unit test scripts for **Hill Climb 2D**.

## Available Tests

- `test_game_loop.gd`:
  - Instantiates `Main.tscn`
  - Validates `GameScene` mounting and `GameManager` state transitions
  - Verifies vehicle spawn, camera target binding, and HUD listeners
  - Simulates 60 physics frames of acceleration input and checks forward displacement
  - Verifies `GameManager` distance metric updates
  - Simulates run restart and asserts physics state reset to spawn position

- `test_phase2_core_loop.gd`:
  - Standalone validation for Phase 2 Core Run Loop
  - Tests vehicle acceleration, fuel depletion, results screen, pause overlay, pickup collection, and restart cycle

- `test_pedal_press_animation.gd`:
  - Gas/Brake pedal press animation (`PedalPressAnimator`) in Endless, Survival and Indian Roads HUDs
  - Touch, two-finger, release-outside, rapid switching, mouse and keyboard; vehicle response to pedal touch
  - Touch checks need a window: `godot --path . -s tests/test_pedal_press_animation.gd`

## How to Run Headless Tests

Run directly using Godot's headless CLI:

```bash
# Full integration suite:
godot --headless -s tests/test_game_loop.gd
godot --headless -s tests/test_phase2_core_loop.gd

# Indian Roads performance & background regression checks:
godot --headless -s tests/test_road_chunk_seams.gd
godot --headless -s tests/test_zone_streaming_and_coins.gd
godot --headless -s tests/test_garage_new_vehicles.gd   # 16 vehicles ported from vehicle-assets
godot --headless -s tests/test_vehicle_characters.gd     # driver/rider seated in every vehicle
godot -s tests/test_camera_smoothness.gd          # needs a window
godot -s tests/test_background_road_anchor.gd     # needs a window
```
