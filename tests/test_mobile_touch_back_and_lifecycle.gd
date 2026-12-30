extends SceneTree

## Phone behaviour, run on a PC through the real Main scene with simulated fingers, Back presses and
## focus loss: pedal tilt, Android Back, auto-pause, stuck controls and the Survival nitro offer.
## Each part also checks that PC behaviour is unchanged where the phone behaviour is switched off.
## Optional: PART=pc|endless|survival|roads|menus runs one part.

const MobileSupport = preload("res://scripts/core/MobileSupport.gd")
const SaveManager = preload("res://scripts/core/SaveManager.gd")
const ACTIONS: Array[String] = ["accelerate", "brake_reverse", "tilt_left", "tilt_right", "nitro"]

var _failures: int = 0
var _main: Node = null

func _init() -> void:
	call_deferred("_run")

func _check(cond: bool, msg: String) -> void:
	if cond:
		print("  ✓ ", msg)
	else:
		_failures += 1
		printerr("  ✗ FAIL: ", msg)

func _frames(n: int) -> void:
	for i in n:
		await physics_frame
	await process_frame

func _center(node: Node) -> Vector2:
	if node is TouchScreenButton:
		return node.get_global_transform_with_canvas() * (node.texture_normal.get_size() * 0.5)
	return node.get_global_transform_with_canvas() * (node.size * 0.5)

func _touch(pos: Vector2, index: int, down: bool) -> void:
	var ev := InputEventScreenTouch.new()
	ev.index = index
	ev.position = root.get_final_transform() * pos
	ev.pressed = down
	Input.parse_input_event(ev)
	Input.flush_buffered_events()

func _tap(node: Node) -> void:
	_touch(_center(node), 0, true)
	await _frames(1)
	_touch(_center(node), 0, false)
	await _frames(12)

## Same walk as the engine's window notification: nodes added during the walk are visited too.
func _walk(node: Node, what: int) -> void:
	node.notification(what)
	var i := 0
	while i < node.get_child_count():
		if not node.get_child(i) is Window:
			_walk(node.get_child(i), what)
		i += 1

func _back(settle: int = 6) -> void:
	_walk(root, Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	await _frames(settle)

func _background() -> void:
	root.propagate_notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)

func _find(names: Array) -> Node:
	for n: String in names:
		var found := _scene().find_child(n, true, false)
		if found:
			return found
	return null

func _gas() -> Node: return _find(["GasPedal", "GasButton"])
func _brake() -> Node: return _find(["BrakePedal", "BrakeButton"])
func _nitro() -> Node: return _find(["NitroButton"])
func _scene() -> Node: return _main.current_scene_node
func _is_menu() -> bool: return _scene() is MainMenuController

func _held() -> Array:
	return ACTIONS.filter(func(a: String) -> bool: return Input.is_action_pressed(a))

func _lift_all() -> void:
	for i in 3:
		_touch(Vector2(640.0, 300.0), i, false)
	for a in ACTIONS:
		Input.action_release(a)
	paused = false
	await _frames(2)

## Modes load in the background; wait until the requested one is on screen.
func _loaded() -> void:
	var t0 := Time.get_ticks_msec()
	while not _main._pending_load_path.is_empty() and Time.get_ticks_msec() - t0 < 20000:
		await process_frame

func _open(mode: String) -> void:
	await _lift_all()
	match mode:
		"endless": _main.load_game()
		"survival": _main.load_survival(0)
		"roads":
			_main.load_indian_roads()
			await _loaded()
			await _frames(6)
			_scene().start_route(_scene().active_route)
	await _loaded()
	await _frames(15)

func _car() -> RigidBody2D:
	return _scene().active_vehicle if "active_vehicle" in _scene() else _scene().vehicle

func _key(code: Key, down: bool) -> void:
	var ev := InputEventKey.new()
	ev.keycode = code
	ev.physical_keycode = code
	ev.pressed = down
	Input.parse_input_event(ev)
	Input.flush_buffered_events()

## Degrees an airborne car turns in 0.6 s while a pedal is touched, or a PC key is held.
## Uses a fresh car each time.
func _air_rotation(mode: String, use_gas: bool, key: Key = KEY_NONE) -> float:
	await _open(mode)
	var car := _car()
	car.global_position += Vector2(0.0, -2600.0)
	car.linear_velocity = Vector2(0.0, -300.0)
	car.angular_velocity = 0.0
	car.rotation = 0.0
	await _frames(2)
	var start := car.rotation
	var pos := _center(_gas() if use_gas else _brake())
	if key == KEY_NONE:
		_touch(pos, 0, true)
	else:
		_key(key, true)
	await _frames(36)
	var turned := rad_to_deg(car.rotation - start)
	if key == KEY_NONE:
		_touch(pos, 0, false)
	else:
		_key(key, false)
	await _frames(2)
	return turned

func _run() -> void:
	SaveManager.custom_save_path = "user://test_mobile_touch_back.json"
	SaveManager.reset_save()
	_main = (load("res://scenes/main/Main.tscn") as PackedScene).instantiate()
	_main.show_loading_screen_on_start = false
	root.add_child(_main)
	await _frames(6)
	var only := OS.get_environment("PART")
	if only in ["", "pc"]: await _test_pc_unchanged()
	MobileSupport.force_mobile_for_tests = true
	if only in ["", "menus"]: await _test_menus()
	for mode: String in ["endless", "survival", "roads"]:
		if only in ["", mode]: await _test_mode(mode)
	if only in ["", "survival"]: await _test_survival_offers()
	if only in ["", "roads"]: await _test_roads_overlays()
	MobileSupport.force_mobile_for_tests = false
	await _lift_all()
	SaveManager.reset_save()
	print("RESULT: %s (%d failures)" % ["PASS" if _failures == 0 else "FAIL", _failures])
	quit(0 if _failures == 0 else 1)

func _test_pc_unchanged() -> void:
	print("-> PC: phone behaviour stays off")
	_check(not MobileSupport.is_mobile(), "this machine is not treated as a phone")
	for mode: String in ["endless", "survival", "roads"]:
		await _open(mode)
		_touch(_center(_gas()), 0, true)
		await _frames(2)
		_check(_held() == ["accelerate"], "%s: clicking Gas only accelerates %s" % [mode, _held()])
		_background()
		await _frames(3)
		_check(not paused, "%s: losing window focus does not pause" % mode)
		await _lift_all()

func _test_menus() -> void:
	print("-> Back in menus")
	_check(not quit_on_go_back, "Back no longer closes the app by itself")
	_main.load_menu()
	await _frames(6)
	await _back()
	_check(_scene().quit_dialog.visible, "main menu: Back asks before quitting")
	await _back()
	_check(not _scene().quit_dialog.visible, "main menu: Back closes the question")
	_main.open_settings()
	await _frames(4)
	await _back()
	_check(not is_instance_valid(_main._settings_instance), "settings: Back closes Settings")
	_check(_is_menu() and not _scene().quit_dialog.visible, "settings: no quit question opens underneath")
	_main.load_garage()
	await _loaded()
	await _frames(6)
	_scene()._on_crown_pressed()
	await _back()
	_check(not _is_menu() and not _scene().info_dialog.visible, "garage: Back closes the info dialog first")
	await _back()
	_check(_is_menu() and not _scene().quit_dialog.visible, "garage: Back returns to the main menu only")
	_main.load_indian_roads()
	await _loaded()
	await _frames(8)
	await _back()
	_check(_is_menu() and not _scene().quit_dialog.visible, "route selection: Back returns to the main menu only")

func _test_mode(mode: String) -> void:
	print("-> ", mode)
	await _open(mode)
	_touch(_center(_gas()), 0, true)
	await _frames(2)
	_check(_held() == ["accelerate", "tilt_right"], "Gas drives and tilts %s" % [_held()])
	_touch(_center(_brake()), 1, true)
	await _frames(2)
	_check(_held().size() == 4, "Gas and Brake work together")
	_touch(_center(_gas()), 0, false)
	await _frames(2)
	_check(_held() == ["brake_reverse", "tilt_left"], "lifting Gas leaves Brake alone %s" % [_held()])
	_touch(_center(_brake()), 1, false)
	await _frames(2)
	_check(_held().is_empty(), "lifting both releases everything %s" % [_held()])
	var gas: float = await _air_rotation(mode, true)
	var key_d: float = await _air_rotation(mode, true, KEY_D)
	var brake: float = await _air_rotation(mode, false)
	var key_a: float = await _air_rotation(mode, false, KEY_A)
	# Indian Roads physics lifts the nose with Gas and drops it with Brake; the other modes do the opposite.
	var way := -1.0 if mode == "roads" else 1.0
	_check(gas * way > 5.0 and absf(gas - key_d) < 2.0, "in the air Gas turns the car like the D key: %.1f / %.1f degrees" % [gas, key_d])
	_check(brake * way < -5.0 and absf(brake - key_a) < 2.0, "in the air Brake turns the car like the A key: %.1f / %.1f degrees" % [brake, key_a])

	await _open(mode)
	if mode == "survival":
		_scene().survival_nitro_charges = 1
		_scene().has_survival_nitro = true
		_scene()._configure_vehicle_for_survival(_car(), true)
	_touch(_center(_gas()), 0, true)
	await _frames(1)
	_touch(_center(_nitro()), 1, true)
	await _frames(2)
	_check(_held() == ["accelerate", "tilt_right", "nitro"], "Gas and Nitro held together %s" % [_held()])
	_background()
	_check(paused, "going to the background pauses at once")
	_check(_held().is_empty(), "no control stays pressed %s" % [_held()])
	await _frames(4)
	var resume := _find(["ResumeButton"])
	_check(resume != null and resume.is_visible_in_tree(), "the pause menu is showing")
	_touch(_center(_gas()), 0, false)
	_touch(_center(_nitro()), 1, false)
	await _frames(12)
	await _tap(resume)
	_check(not paused and _held().is_empty(), "Resume continues with nothing pressed")
	if mode == "endless":
		_check(not _scene().biome_environment_host._active_music_player.stream_paused, "music continues after Resume")
	elif mode == "roads":
		_check(not _scene().music_player.stream_paused, "music continues after Resume")
	_touch(_center(_nitro()), 0, true)
	await _frames(2)
	_check(_held() == ["nitro"], "Nitro works again after the interruption %s" % [_held()])
	_touch(_center(_nitro()), 0, false)
	await _frames(2)
	_check(_held().is_empty(), "Nitro releases again")

	await _back()
	_check(paused and not _is_menu(), "Back while driving pauses")
	_background()
	await _frames(2)
	_check(paused and resume.is_visible_in_tree(), "background while paused keeps the pause menu")
	await _back()
	_check(not paused and not resume.is_visible_in_tree(), "Back while paused resumes")

	if mode == "endless":
		_scene().game_manager.finish_run("crashed")
		await _frames(6)
		await _back()
		_check(_is_menu() and not paused and not _scene().quit_dialog.visible, "Back on Game Over opens the main menu")
	elif mode == "survival":
		_scene().finish_run("GAME OVER")
		await _frames(6)
		await _back()
		_check(_is_menu() and not paused and not _scene().quit_dialog.visible, "Back on Game Over opens the main menu")

func _test_survival_offers() -> void:
	print("-> Survival offers")
	await _open("survival")
	_scene().collectible_spawner.coins_collected = 200
	_touch(_center(_gas()), 0, true)
	await _frames(2)
	_scene()._prompt_nitro_offer()
	await _frames(20)
	_check(paused and _held().is_empty(), "nitro offer pauses and releases Gas")
	_background()
	await _frames(2)
	_check(_scene()._is_nitro_offer_open, "background keeps the nitro offer open")
	await _open("survival")
	_scene().collectible_spawner.coins_collected = 200
	_touch(_center(_gas()), 0, true)
	await _frames(2)
	_scene()._prompt_nitro_offer()
	await _frames(20)
	await _back()
	_check(not paused and not _scene()._is_nitro_offer_open, "Back declines the nitro offer")
	_check(SaveManager.get_total_coins() >= 200, "declined coins are kept in the wallet")
	_check(_held() == ["accelerate", "tilt_right"], "Gas works again without lifting the finger %s" % [_held()])
	_scene().collectible_spawner.coins_collected = 500
	_scene()._prompt_nitro_offer()
	await _frames(12)
	_touch(_center(_gas()), 0, false)
	await _frames(2)
	_scene().decline_survival_nitro_offer()
	await _frames(3)
	_check(_held().is_empty(), "Gas stays off if the finger was lifted during the offer")
	_scene().current_lives = 0
	_scene()._handle_lives_depleted()
	await _frames(4)
	_check(_scene().ad_offer_panel.visible, "extra-life offer opens")
	await _back()
	_check(not _is_menu() and _scene().game_over_panel.visible, "Back declines the extra life and shows Game Over")

func _test_roads_overlays() -> void:
	print("-> Indian Roads overlays")
	await _open("roads")
	_scene()._on_map_requested()
	await _frames(20)
	await _back(20)
	_check(not _scene().route_map_overlay.visible and not paused, "Back closes the route map and resumes")
	_scene().hud._eye_active_info = {"name": "Test", "location": "Test", "description": "Test"}
	_scene().hud.open_landmark_info_modal()
	await _frames(3)
	_check(_scene().hud.is_landmark_info_open() and paused, "landmark info opens")
	_background()
	await _frames(2)
	_check(_scene().current_state == 1, "background leaves the landmark info as it is")
	await _back()
	_check(not _scene().hud.is_landmark_info_open() and not paused, "Back closes the landmark info and resumes")
	_scene().current_state = 3
	_scene()._show_victory_screen("")
	await _frames(4)
	await _back()
	_check(not _is_menu() and _scene().state_selection_view.visible, "Back on the results opens route selection")
	_check(not _scene().victory_screen.visible, "results are closed")
	_background()
	await _frames(2)
	_check(not paused and not _scene().music_player.stream_paused, "background does not mute route selection")
