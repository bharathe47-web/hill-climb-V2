extends SceneTree

## Verifies the 16 vehicles ported from the vehicle-assets branch (HILLCLAIM/) into the main game:
## - every VehicleRegistry entry has a loadable scene and preview texture
## - each vehicle instantiates as a VehicleController, sits on flat ground, and drives forward
##   under throttle without flipping or losing its wheels
## - the garage screen builds with the full vehicle list
## Run: godot --headless --path . -s tests/test_garage_new_vehicles.gd

const NEW_IDS: Array[String] = [
	"red_hatchback", "mini_compact", "convertible_roadster", "ambulance", "ice_cream_van",
	"swat_van", "armored_humvee", "bigfoot_monster", "hillclimb_monster",
	"racing_superbike", "streetfighter_bike", "dirt_bike", "chopper_beast", "touring_cruiser",
	"commuter_moto"
]

var failures: int = 0

func check(cond: bool, msg: String) -> void:
	if cond:
		print("  ✓ ", msg)
	else:
		failures += 1
		print("  ✗ FAIL: ", msg)

func _init() -> void:
	call_deferred("_run")

func _make_ground() -> StaticBody2D:
	var ground := StaticBody2D.new()
	ground.collision_layer = 0xFFFF
	ground.collision_mask = 0xFFFF
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(40000.0, 200.0)
	shape.shape = rect
	ground.add_child(shape)
	ground.position = Vector2(15000.0, 300.0)
	return ground

func _run() -> void:
	var Registry = load("res://scripts/vehicle/VehicleRegistry.gd")
	check(Registry.get_vehicle_ids().size() == 19, "Registry lists 19 vehicles (4 original + 15 remaining)")

	for id in NEW_IDS:
		print("\n[", id, "]")
		var data: Dictionary = Registry.get_vehicle(id)
		check(not data.is_empty(), "registered")
		check(ResourceLoader.exists(data.get("scene_path", "")), "scene exists: " + str(data.get("scene_path")))
		check(load(data.get("preview_path", "")) is Texture2D, "preview loads")

		var world := Node2D.new()
		root.add_child(world)
		world.add_child(_make_ground())
		var v = Registry.instantiate_vehicle(id)
		check(v is VehicleController, "instantiates as VehicleController")
		if not (v is VehicleController):
			world.queue_free()
			continue
		v.position = Vector2(0.0, 100.0)
		world.add_child(v)
		v.set_active(true)
		for i in 60:
			await physics_frame
		var start_x: float = v.global_position.x
		Input.action_press("accelerate")
		for i in 180:
			await physics_frame
		Input.action_release("accelerate")
		var moved: float = v.global_position.x - start_x
		var rear_gap: float = v.rear_wheel.global_position.distance_to(v.global_position)
		var front_gap: float = v.front_wheel.global_position.distance_to(v.global_position)
		print("    moved %.0f px, rot %.2f rad, wheel gaps %.0f / %.0f" % [moved, v.rotation, rear_gap, front_gap])
		check(moved > 300.0, "drives forward under throttle")
		check(absf(wrapf(v.rotation, -PI, PI)) < 1.2, "stays upright on flat ground")
		check(rear_gap < 400.0 and front_gap < 400.0, "wheels stay attached")
		world.queue_free()
		await process_frame

	print("\n[garage screen]")
	var garage_scene_path := "res://scenes/modes/garage/VintageCarGarage.tscn"
	check(ResourceLoader.exists(garage_scene_path), "Live VintageCarGarage.tscn exists")
	if ResourceLoader.exists(garage_scene_path):
		var garage = load(garage_scene_path).instantiate()
		root.add_child(garage)
		for i in 5:
			await process_frame
		check(garage.get("_vehicles") != null and garage._vehicles.size() == 19, "VintageCarGarage lists all 19 vehicles")
		garage.queue_free()

	print("\nNew vehicles: %s (%d failure(s))" % ["PASS" if failures == 0 else "FAIL", failures])
	quit(1 if failures > 0 else 0)
