extends SceneTree

## Two-pedal (Hill Climb style) control verification, driven by real InputEventScreenTouch events
## pushed through the viewport, exactly like fingers on a phone.
##   RIGHT pedal = accelerate only, LEFT pedal = brake / reverse only, each independent,
##   multi-finger safe, no duplicate or stuck input. Physics values are only read, never changed.

const SaveManager = preload("res://scripts/core/SaveManager.gd")

var _failures: int = 0

func _check(cond: bool, msg: String) -> void:
	if cond:
		print("  ✓ ", msg)
	else:
		_failures += 1
		printerr("  ✗ FAIL: ", msg)

func _init() -> void:
	call_deferred("_run")

func _touch(pedal: Control, index: int, pressed: bool, offset := Vector2.ZERO) -> void:
	var ev := InputEventScreenTouch.new()
	ev.index = index
	ev.pressed = pressed
	ev.position = pedal.get_global_transform_with_canvas() * (pedal.size * 0.5) + offset
	root.push_input(ev, true)

func _touch_at(pos: Vector2, index: int, pressed: bool) -> void:
	var ev := InputEventScreenTouch.new()
	ev.index = index
	ev.pressed = pressed
	ev.position = pos
	root.push_input(ev, true)

func _frames(n: int) -> void:
	for i in range(n):
		await physics_frame

func _run() -> void:
	SaveManager.custom_save_path = "user://test_two_pedal_save.json"
	SaveManager.reset_save()
	var game: GameScene = (load("res://scenes/game/Game.tscn") as PackedScene).instantiate()
	root.add_child(game)
	for i in range(20):
		await process_frame
		await physics_frame

	var hud: HUDController = game.hud
	var vehicle: VehicleController = game.vehicle
	var gas: TextureButton = hud.get_node("%GasPedal")
	var brake: TextureButton = hud.get_node("%BrakePedal")
	vehicle.is_reverse_blocked = false  # Endless blocks reverse in the first 10 m; test the pedal itself.

	var phys_before := [vehicle.motor_torque, vehicle.brake_torque, vehicle.reverse_torque,
		vehicle.max_wheel_speed, vehicle.mass, vehicle.gravity_scale]

	print("-> [1] Right pedal only = accelerate only")
	_touch(gas, 0, true)
	await _frames(2)
	_check(Input.is_action_pressed("accelerate"), "gas touch presses accelerate")
	_check(not Input.is_action_pressed("brake_reverse"), "gas touch does NOT press brake_reverse")
	_check(gas.is_pressed(), "gas shows pressed texture")
	var x0 := vehicle.global_position.x
	await _frames(90)
	_check(vehicle.global_position.x - x0 > 50.0, "car moves forward while gas held (%.0f px)" % (vehicle.global_position.x - x0))
	_touch(gas, 0, false)
	await _frames(1)
	_check(not Input.is_action_pressed("accelerate"), "releasing gas releases accelerate")
	_check(not gas.is_pressed(), "gas returns to normal texture")

	print("-> [2] Left pedal while moving forward = brake")
	var v_moving := vehicle.linear_velocity.x
	_touch(brake, 3, true)
	await _frames(1)
	_check(Input.is_action_pressed("brake_reverse") and not Input.is_action_pressed("accelerate"), "brake touch presses only brake_reverse")
	await _frames(20)
	_check(vehicle.linear_velocity.x < v_moving, "car slows while braking (%.0f -> %.0f)" % [v_moving, vehicle.linear_velocity.x])

	print("-> [3] Keep holding left pedal = reverse")
	await _frames(180)
	_check(vehicle.linear_velocity.x < -5.0, "car drives backward when held (vx=%.0f)" % vehicle.linear_velocity.x)
	_touch(brake, 3, false)
	await _frames(1)
	_check(not Input.is_action_pressed("brake_reverse"), "releasing brake releases brake_reverse")
	await _frames(60)

	print("-> [4] Simultaneous fingers on both pedals are independent")
	_touch(gas, 1, true)
	_touch(brake, 2, true)
	await _frames(1)
	_check(Input.is_action_pressed("accelerate") and Input.is_action_pressed("brake_reverse"), "both pedals held by two fingers")
	_touch(brake, 2, false)
	await _frames(1)
	_check(Input.is_action_pressed("accelerate") and not Input.is_action_pressed("brake_reverse"), "lifting brake finger keeps gas held")
	_touch(brake, 2, true)
	_touch(gas, 1, false)
	await _frames(1)
	_check(Input.is_action_pressed("brake_reverse") and not Input.is_action_pressed("accelerate"), "lifting gas finger keeps brake held")
	_touch(brake, 2, false)
	await _frames(1)

	print("-> [5] No duplicate / stuck input")
	var downs := [0]
	var cb := func() -> void: downs[0] += 1
	gas.button_down.connect(cb)
	_touch(gas, 4, true)
	_touch(gas, 5, true, Vector2(10, 10))  # second finger on the same pedal
	await _frames(1)
	_check(downs[0] == 1, "two fingers on gas fire button_down once (got %d)" % downs[0])
	_touch(gas, 4, false)
	await _frames(1)
	_check(Input.is_action_pressed("accelerate"), "gas stays held while one finger remains")
	_touch_at(Vector2(640, 200), 5, false)  # finger slid off the pedal, lifted mid-screen
	await _frames(1)
	_check(not Input.is_action_pressed("accelerate"), "finger lifted off-pedal still releases gas")
	gas.button_down.disconnect(cb)
	_touch(brake, 6, true)
	await _frames(1)
	hud.get_node("TouchControls").visible = false
	await _frames(1)
	_check(not Input.is_action_pressed("brake_reverse"), "hiding the controls releases a held pedal")
	hud.get_node("TouchControls").visible = true
	_touch(brake, 6, false)

	var phys_after := [vehicle.motor_torque, vehicle.brake_torque, vehicle.reverse_torque,
		vehicle.max_wheel_speed, vehicle.mass, vehicle.gravity_scale]
	_check(phys_before == phys_after, "vehicle physics parameters unchanged %s" % [phys_after])

	print("\nRESULT: %s (%d failures)" % ["PASS" if _failures == 0 else "FAIL", _failures])
	quit(0 if _failures == 0 else 1)
