extends SceneTree

## Verifies the player character is integrated into every registered vehicle:
## - every vehicle has a VehicleCharacterConfig entry and gets exactly one character (no leftovers
##   from the old hand-placed DriverSprite, no duplicates when rebuilt)
## - cars get the seated steering-wheel driver, motorcycles get the motorcycle rider
## - the character is a child of BodySprite (so it follows chassis rotation, visual suspension and
##   jumps) and sits within the vehicle's art
## - window-clipped vehicles have a clip polygon + glass overlay
## - the character keeps its exact offset from the body while driving and in the air
## - showcases (home, garage, difficulty panel) never use z_index > 0, so they cannot draw over UI
## Run: godot --headless --path . -s tests/test_vehicle_characters.gd

const BIKES: Array[String] = ["racing_superbike", "streetfighter_bike", "dirt_bike", "chopper_beast", "touring_cruiser", "commuter_moto"]

var failures: int = 0

func check(cond: bool, msg: String) -> void:
	if cond:
		print("  ✓ ", msg)
	else:
		failures += 1
		print("  ✗ FAIL: ", msg)

func _init() -> void:
	call_deferred("_run")

func _count_characters(node: Node) -> int:
	var n := 1 if String(node.name) == "Character" else 0
	for c in node.get_children():
		n += _count_characters(c)
	return n

func _max_z(node: Node) -> int:
	var z := (node as CanvasItem).z_index if node is CanvasItem else 0
	for c in node.get_children():
		z = maxi(z, _max_z(c))
	return z

func _run() -> void:
	var Registry = load("res://scripts/vehicle/VehicleRegistry.gd")
	var ids: Array = Registry.get_vehicle_ids()
	for id in ids:
		print("\n[", id, "]")
		check(VehicleCharacterConfig.has_config(id), "has a character config")
		var v = Registry.instantiate_vehicle(id)
		var body := v.get_node_or_null("BodySprite") as Sprite2D
		check(v.get_node_or_null("DriverSprite") == null, "no legacy DriverSprite")
		check(_count_characters(v) == 1, "exactly one character")
		var ch := VehicleDriverRig.get_character(v)
		check(ch != null and ch.get_parent() != null, "character built")
		if ch == null:
			v.free()
			continue
		var is_bike: bool = id in BIKES
		var want_tex: Texture2D = VehicleCharacterConfig.BIKE_RIDER_TORSO_TEXTURE if is_bike else VehicleCharacterConfig.CAR_DRIVER_TORSO_TEXTURE
		check(ch.texture == want_tex, "uses the %s pose" % ("motorcycle rider" if is_bike else "seated car driver"))
		var rig := body.get_node_or_null(VehicleDriverRig.RIG_NAME)
		check(rig != null and rig.get_parent() == body, "rig is a child of BodySprite")
		var layer: String = rig.get_meta("layer")
		if is_bike:
			check(layer == VehicleCharacterConfig.LAYER_FRONT, "rider drawn on the bike (front layer)")
		if layer == VehicleCharacterConfig.LAYER_WINDOW:
			check(rig is Polygon2D and (rig as Polygon2D).polygon.size() >= 3 and rig.clip_children == CanvasItem.CLIP_CHILDREN_ONLY, "window clip polygon")
			check(rig.get_node_or_null("Glass") is Sprite2D, "glass overlay over the character")
		if layer == VehicleCharacterConfig.LAYER_BEHIND:
			check(rig.show_behind_parent, "drawn behind the body art")
		# Character centre inside (or just above, for open tops) the body texture.
		var tex_rect := body.get_rect()
		var c := body.to_local(ch.global_position)
		check(c.x > tex_rect.position.x and c.x < tex_rect.end.x and c.y < tex_rect.end.y and c.y > tex_rect.position.y - tex_rect.size.y * 0.5,
				"character placed over the vehicle (centre %s in body rect %s)" % [c, tex_rect])
		var h: float = ch.texture.get_height() * ch.scale.y
		check(h > 0.12 * tex_rect.size.y and h < 2.0 * tex_rect.size.y, "character scale sensible (%.0f px tall in body space)" % h)
		# Rebuilding never duplicates.
		VehicleDriverRig.apply(v, id)
		check(_count_characters(v) == 1, "re-applying the rig keeps one character")
		v.free()

	print("\n[attached while driving and jumping]")
	for id in ["mini_compact", "swat_van", "dirt_bike", "blue_flame_truck"]:
		var world := Node2D.new()
		root.add_child(world)
		var ground := StaticBody2D.new()
		ground.collision_layer = 0xFFFF
		var shape := CollisionShape2D.new()
		var rect := RectangleShape2D.new()
		rect.size = Vector2(40000, 200)
		shape.shape = rect
		ground.add_child(shape)
		ground.position = Vector2(15000, 300)
		world.add_child(ground)
		var v = Registry.instantiate_vehicle(id)
		v.position = Vector2(0, 100)
		world.add_child(v)
		v.set_active(true)
		var ch := VehicleDriverRig.get_character(v)
		var motion_root := VehicleDriverRig.get_motion(v)
		var body := v.get_node("BodySprite") as Sprite2D
		var base: Transform2D = body.global_transform.affine_inverse() * motion_root.global_transform
		var max_root_err := 0.0
		var max_head_deg := 0.0
		Input.action_press("accelerate")
		for i in 120:
			await physics_frame
			if i == 60:
				for b in [v, v.rear_wheel, v.front_wheel]:
					b.linear_velocity += Vector2(0, -900)
				v.angular_velocity = -2.5
			var rel: Transform2D = body.global_transform.affine_inverse() * motion_root.global_transform
			max_root_err = maxf(max_root_err, rel.origin.distance_to(base.origin))
			if is_instance_valid(motion_root):
				max_head_deg = maxf(max_head_deg, absf(float(motion_root.get_motion_state()["head_deg"])))
		Input.action_release("accelerate")
		check(max_root_err < 0.01, "%s: driver root stays locked to the body through drive + jump (max drift %.4f)" % [id, max_root_err])
		check(max_head_deg > 0.5, "%s: head shows bounded secondary motion during drive + jump (peak %.2f deg)" % [id, max_head_deg])
		check(ch.is_visible_in_tree(), "%s: character still visible" % id)
		world.queue_free()
		await process_frame

	print("\n[showcase layering]")
	for id in ["racing_superbike", "ambulance"]:
		var s := HomeVehicleShowcase.new()
		root.add_child(s)
		s.show_vehicle(id)
		check(_max_z(s) <= 0, "%s showcase has no z_index above 0 (cannot cover UI)" % id)
		check(_count_characters(s) == 1, "%s showcase shows the character once" % id)
		s.fit_size = Vector2(300, 120)
		s.show_vehicle(id)
		check(_count_characters(s) == 1, "%s showcase rebuilt without duplicates" % id)
		s.queue_free()

	print("\nVehicle characters: %s (%d failure(s))" % ["PASS" if failures == 0 else "FAIL", failures])
	quit(1 if failures > 0 else 0)
