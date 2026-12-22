# SAMPLE GAME — Car Assembly Loading Pre-Implementation Audit

## 1. Project & Git Baseline
- **Project Root**: `/home/johnwick/cloneeeeee/hill-climb-V2`
- **Project Name**: `Hill Climb` (target display title for loading screen: `SAMPLE GAME`)
- **Godot Version**: `4.8.stable.arch_linux.6b1d9928d` (`project.godot` targets `4.7`, `Mobile` renderer, `canvas_items` stretch `1280×720`)
- **Git Branch**: `main`
- **Current HEAD Commit**: `f286e6c297e7021f4e16ff71da3a4bb58aaf1027`
- **Existing Uncommitted Work**: Survival Mode terrain/environment/collectibles/obstacle fixes and reports are present in the working tree and must be preserved untouched.

---

## 2. Startup, Main Menu, and Scene Transition Architecture
- **`run/main_scene`**: `res://scenes/main/Main.tscn` (`MainController` in `scripts/core/Main.gd`).
- **Startup Flow**:
  - `MainController._ready()` applies audio settings from `SaveManager` and, when `start_with_menu == true` (default), calls `load_menu()`, instantiating `res://scenes/main/MainMenu.tscn` inside `SceneContainer`.
  - `MainController` connects `MainMenu` signals (`start_game_requested`, `start_survival_requested`, `start_garage_requested`, `start_indian_roads_requested`, `settings_requested`, `open_garage_requested`).
  - No existing loading screen scene or controller exists (`scenes/loading/` and `scripts/loading/` do not exist).
- **Important File-Protection Note**:
  - Per Section 7, `scenes/main/Main.tscn`, `scripts/core/Main.gd`, and `project.godot` are **NOT modified** without explicit user approval. The new loading screen will be implemented as a self-contained, isolated scene (`scenes/loading/CarAssemblyLoadingScreen.tscn`) + controller (`scripts/loading/CarAssemblyLoadingController.gd`) that loads `res://scenes/main/MainMenu.tscn` (or a configurable `target_scene_path`) asynchronously via `ResourceLoader.load_threaded_request()` and transitions cleanly when ready. Integration into `MainController` / `project.godot` will be documented as a proposed approval-gated step.

---

## 3. Selected Vehicle & Garage Asset Inventory
- **Selected Vehicle Persistence**:
  - `SaveManager.get_selected_vehicle_id()` (`scripts/core/SaveManager.gd`) returns the active vehicle ID (defaulting to `"blue_flame_truck"`).
  - `VehicleRegistry.get_vehicle(id)` (`scripts/vehicle/VehicleRegistry.gd`) provides metadata (`display_name`, `scene_path`, `preview_path`) for all 19 vehicles; `VehicleRegistry.instantiate_vehicle(id)` instantiates the vehicle's `VehicleController` scene.
  - Every vehicle scene (`BlueFlameTruck.tscn`, `TrophyTruck.tscn`, `Vehicle.tscn`, etc.) contains `BodySprite` (`Sprite2D`), `RearWheel/TireSprite`, `FrontWheel/TireSprite`, `ExhaustPipe`, `RearShock`, `FrontShock`, and `ExhaustParticles` (`CPUParticles2D`). We can extract their textures, relative positions, and scales directly from a temporary non-tree-added (or cleanly freed) instance of the selected vehicle scene so the loading screen renders the **exact** selected garage vehicle without modifying any vehicle file!
- **Reusable Vintage Mechanical Garage Assets (`res://assets/garage/`)**:
  - Background & Floor: `01_background/dark_brick_wall_background.png`, `garage_floor_dark.png`, `pillar_left_brick.png`, `pillar_right_brick.png`, `shelf_upper_metal.png`, `shelf_lower_metal.png`
  - Mechanical Decorations: `02_decorations/gear_large_side.png`, `gear_small_side.png`, `industrial_machinery_details.png`, `pipes_vertical_metal.png`, `pipes_horizontal_brackets.png`, `tire_stack_left.png`, `tire_stack_right.png`
  - Lighting & VFX: `04_lighting_and_vfx/spotlight_beam_yellow.png`, `floor_glow_yellow_soft.png`, `ambient_vignette_overlay.png`, `car_shadow_soft_dark_oval.png`, `car_glossy_highlight.png`
  - Exhaust & Fonts: `res://assets/vehicles/effects/exhaust_smoke_particle_01.png`, `res://assets/fonts/Kenney_Future.ttf`, `res://assets/fonts/Kenney_Future_Narrow.ttf`
  - Audio (optional ambience): `06_audio/ambience/sfx_garage_ambience.ogg`
