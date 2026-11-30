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

## How to Run Headless Tests

Run directly using Godot's headless CLI:

```bash
# Full integration suite:
godot --headless -s tests/test_game_loop.gd
godot --headless -s tests/test_phase2_core_loop.gd

# Indian Roads performance & background regression checks:
godot --headless -s tests/test_road_chunk_seams.gd
godot --headless -s tests/test_zone_streaming_and_coins.gd
godot -s tests/test_camera_smoothness.gd          # needs a window
godot -s tests/test_background_road_anchor.gd     # needs a window
```
