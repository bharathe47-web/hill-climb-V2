# SAMPLE GAME — Loading Screen Bug Analysis

## 1. Project & Git Baseline
- **Project Root**: `/home/johnwick/cloneeeeee/hill-climb-V2`
- **Git Branch / HEAD**: `main` at `f286e6c297e7021f4e16ff71da3a4bb58aaf1027`
- **Inspected Files**:
  - `scenes/loading/CarLoadingScreen.tscn`
  - `scripts/loading/CarLoadingScreenController.gd`
  - `scripts/core/Main.gd`
  - `scripts/vehicle/VehicleRegistry.gd`
  - `scripts/vehicle/VehicleDriverRig.gd`
  - `scenes/vehicle/MiniCompact.tscn`
  - `scenes/vehicle/BlueFlameTruck.tscn`

---

## 2. Root Causes Identified from Code & Video (`Rec_2026-12-21_18-45-50.mp4`)

1. **Missing Wheels on Selected Vehicle (e.g., `MiniCompact`)**:
   - `CarLoadingScreenController._copy_2d_sprites()` looked specifically for `RearWheel/TireSprite` and `FrontWheel/TireSprite`.
   - While `BlueFlameTruck.tscn` names its wheel sprite `TireSprite`, `MiniCompact.tscn` (and other garage vehicles) names its wheel sprite `WheelSprite`. As a result, `rear_wheel_sprite.texture` and `front_wheel_sprite.texture` remained `null`, leaving the car suspended with empty wheel wells.
2. **Missing Driver Character**:
   - `CarLoadingScreenController._load_selected_vehicle_2d()` called `packed.instantiate()` directly instead of `VehicleRegistry.instantiate_vehicle(veh_id)` (which calls `VehicleDriverRig.apply(vehicle, veh_id)`), and `_copy_2d_sprites()` did not copy the `DriverRig` child of `BodySprite`.
3. **Loading Animation Too Fast (~2.2–2.4 seconds instead of ~8 seconds)**:
   - `CarLoadingScreenController.gd` had `@export var min_duration_sec: float = 2.4`, giving `rate = 100.0 / 2.4 = 41.7%/s`. Since `MainMenu.tscn` finishes threaded loading almost immediately, `_progress` raced from `1%` to `100%` in ~2.4 seconds (matching the video's `00:05` `10%` → `00:06` `52%` → `00:07` `94%`).
4. **Visual Composition Gap vs. Reference (`Garage Race Loading Screen.png`)**:
   - The current scene lacked the wooden `SAMPLE GAME` signboard with checkered racing flags, top-right settings icon, hanging industrial lights, red toolbox on the left, oil cans/shelf details on the right, hazard-striped floor platform, and the `LOADING...` + striped progress bar + `72%` box + `PREPARING YOUR RIDE...` layout.
