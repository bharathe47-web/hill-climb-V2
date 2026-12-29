extends SceneTree

## Phone layout, run on a PC through the real Main scene: touch-area sizes, notch spacing, the
## route list, the Endless Main Menu button and phone wording. PART=pc checks PC gets none of it.

const MobileSupport = preload("res://scripts/core/MobileSupport.gd")
const MobileLayout = preload("res://scripts/ui/MobileLayout.gd")
const SaveManager = preload("res://scripts/core/SaveManager.gd")
const NOTCH := 60.0
var _failures := 0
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
		await process_frame

func _wait_mode_loaded(extra_frames: int = 5) -> void:
	var t0 := Time.get_ticks_msec()
	while is_instance_valid(_main) and not _main._pending_load_path.is_empty() and Time.get_ticks_msec() - t0 < 20000:
		await process_frame
	await _frames(extra_frames)

func _scene() -> Node: return _main.current_scene_node
func _n(node_name: String) -> Node: return root.find_child(node_name, true, false)

func _finger(pos: Vector2, down: bool) -> void:
	var ev := InputEventScreenTouch.new()
	ev.position = root.get_final_transform() * pos
	ev.pressed = down
	Input.parse_input_event(ev)
	Input.flush_buffered_events()

func _tap(pos: Vector2) -> void:
	_finger(pos, true)
	await _frames(2)
	_finger(pos, false)
	await _frames(6)

## Every visible button (except listed ones) must have a touch area of at least `least` units.
func _check_targets(screen: String, least: float, except: Array = []) -> void:
	var small: Array[String] = []
	for b: BaseButton in root.find_children("*", "BaseButton", true, false):
		if not b.is_visible_in_tree() or b.name == "TouchArea" or except.has(String(b.name)):
			continue
		var area := (b.get_node("TouchArea") as Control).size if b.has_node("TouchArea") else b.size
		if minf(area.x, area.y) < least:
			small.append("%s %s" % [b.name, area])
	_check(small.is_empty(), "%s: touch areas are at least %d units %s" % [screen, least, small])

func _check_no_overlap(screen: String, items: Array) -> void:
	var clash := ""
	for i in items.size():
		for j in range(i + 1, items.size()):
			if (items[i] as Control).get_global_rect().intersects((items[j] as Control).get_global_rect()):
				clash += "%s/%s " % [items[i].name, items[j].name]
	_check(clash == "", "%s: driving buttons do not cover each other %s" % [screen, clash])

func _run() -> void:
	SaveManager.custom_save_path = "user://test_mobile_layout.json"
	SaveManager.reset_save()
	var pc := OS.get_environment("PART") == "pc"
	MobileSupport.force_mobile_for_tests = not pc
	MobileLayout.cutout_for_tests = NOTCH
	_main = (load("res://scenes/main/Main.tscn") as PackedScene).instantiate()
	_main.show_loading_screen_on_start = false
	root.add_child(_main)
	await _frames(6)
	if pc:
		await _test_pc()
	else:
		await _test_menus()
		await _test_modes()
	print("RESULT: %s (%d failures)" % ["PASS" if _failures == 0 else "FAIL", _failures])
	quit(0 if _failures == 0 else 1)

func _test_pc() -> void:
	_main.load_garage()
	await _wait_mode_loaded(5)
	_check(_n("TouchArea") == null and _n("PrevButton").custom_minimum_size == Vector2(114.0, 42.0), "PC garage is unchanged")
	var stage := _scene().get_node("VehicleDisplay") as Node2D
	_check(stage.position == Vector2(640.0, 322.0) and stage.scale == Vector2.ONE, "PC garage vehicle keeps its place and size")
	_main.load_game()
	await _wait_mode_loaded(8)
	_check(_scene().hud.offset_left == 0.0 and _n("TouchArea") == null, "PC Endless HUD is unchanged")
	_scene().game_manager.finish_run("crashed")
	await _frames(5)
	_check(_scene().results_screen.find_child("MainMenuButton", true, false) == null, "PC Game Over is unchanged")
	_main.load_indian_roads()
	await _wait_mode_loaded(5)
	_scene().start_route(_scene().active_route)
	await _frames(8)
	_check(_n("GasHint").text.begins_with("[D"), "PC keeps its keyboard labels")
	var plains: Sprite2D = _scene().parallax_plains_sprite
	_check(plains.scale == Vector2.ONE and is_equal_approx((plains.get_parent() as ParallaxLayer).motion_mirroring.x, float(plains.texture.get_width())), "PC Indian Roads scenery keeps its size")

## The whole background picture stands above the road, not just its top part.
func _check_whole_scenery() -> void:
	var mode := _scene()
	var road: float = (mode.follow_camera.get_canvas_transform() * Vector2(0.0, mode._bg_horizon_world_y)).y
	var mid := mode.parallax_bg.get_node("MidgroundLayer/MidgroundSprite") as Sprite2D
	for art: Sprite2D in [mode.parallax_plains_sprite, mid]:
		var rect: Rect2 = art.get_global_transform_with_canvas() * art.get_rect()
		var above := (road - rect.position.y) / rect.size.y
		_check(rect.position.y >= 0.0 and rect.end.y >= road and above > 0.65, "Indian Roads: %s is shown whole (%d%% above the road)" % [art.texture.resource_path.get_file(), roundi(above * 100.0)])

func _test_menus() -> void:
	_scene()._on_quit_pressed()
	await _frames(4)
	_check_targets("main menu and quit question", 76.0)
	_scene()._close_quit_dialog()
	_main.open_settings()
	await _frames(4)
	_check_targets("settings", 70.0)
	_main.close_settings()
	_main.load_garage()
	await _wait_mode_loaded(5)
	_check_targets("garage", 80.0)
	for size: Vector2i in [Vector2i(1600, 720), Vector2i(1280, 960), root.size]:
		root.size = size
		await _frames(3)
		_check(is_equal_approx((_scene().get_node("VehicleDisplay") as Node2D).global_position.x, root.get_visible_rect().size.x * 0.5),
			"garage: the vehicle is in the middle of a %s screen" % size)
	var before: int = _scene()._current_index
	var next := _n("NextButton") as Button
	await _tap(next.get_global_rect().get_center())
	_check(_scene()._current_index != before, "garage: tapping Next changes the vehicle once")
	_check(absi(_scene()._current_index - before) == 1 or _scene()._current_index == 0, "garage: Next moves one vehicle, not two")
	var home := _n("HomeButton") as Control
	_check(home.get_global_rect().end.x <= root.get_visible_rect().size.x - NOTCH, "garage: Home stays clear of the notch")
	# Just outside the picture but inside the larger touch area.
	await _tap(Vector2(home.get_global_rect().get_center().x, home.get_global_rect().end.y + 6.0))
	_check(_scene() is MainMenuController, "garage: the larger Home touch area works")
	_main.load_indian_roads()
	await _wait_mode_loaded(10)
	var view: Control = _scene().state_selection_view
	var screen := root.get_visible_rect()
	_check_targets("routes", 80.0, view._pin_nodes.values().map(func(p: Node) -> String: return String(p.name)))
	_check(view.back_button.get_global_rect().position.x >= NOTCH and view.start_button.get_global_rect().end.x <= screen.size.x - NOTCH, "routes: Back and Drive stay clear of the notch")
	var cards: Array = view.route_cards_container.get_children()
	_check(cards.size() == 6 and cards.all(func(c: Control) -> bool: return screen.encloses(c.get_global_rect())), "routes: all six states are on the screen")
	_check(view.start_button.get_global_rect().end.y < cards[0].get_global_rect().position.y, "routes: Drive does not touch the state cards")
	await _tap((cards[2] as Control).get_global_rect().get_center())
	_check(view.selected_route.state_id == view.all_routes[2].state_id, "routes: tapping a card picks that state")

func _test_modes() -> void:
	_main.load_game()
	await _wait_mode_loaded(10)
	var width := root.get_visible_rect().size.x
	var hud: Control = _scene().hud
	_check(hud.gas_pedal.get_global_rect().end.x <= width - NOTCH and hud.brake_pedal.get_global_rect().position.x >= NOTCH, "Endless: pedals stay clear of the notch")
	_check_targets("Endless", 80.0)
	_check(hud.gas_pedal.size.y > 240.0 and hud.brake_pedal.size.y > 240.0 and hud.nitro_button.size.x > 175.0, "Endless: bigger driving buttons")
	_check_no_overlap("Endless", [hud.gas_pedal, hud.brake_pedal, hud.nitro_button, hud.get_node("SpeedometerGauge")])
	_scene().game_manager.pause_run(true)
	await _frames(25)
	_check_targets("pause", 80.0)
	_scene().pause_menu._on_resume_pressed()
	_scene().game_manager.finish_run("crashed")
	await _frames(30)
	var menu := _scene().results_screen.find_child("MainMenuButton", true, false) as Button
	await _tap(menu.get_global_rect().get_center())
	_check(_scene() is MainMenuController and not paused, "Endless Game Over: Main Menu button works")
	_main.load_survival(0)
	await _wait_mode_loaded(12)
	_check_targets("Survival", 80.0)
	var shud: Control = _scene().hud
	_check(shud.gas_pedal.size.y > 240.0 and shud.nitro_button.size.x > 175.0 and shud._survival_shield_button.size.x > 155.0, "Survival: bigger driving buttons")
	_check_no_overlap("Survival", [shud.gas_pedal, shud.brake_pedal, shud.nitro_button, shud._survival_shield_button, shud.get_node("SpeedometerGauge")])
	_check(_scene().hud._survival_shield_button.modulate.r < 0.9, "Survival: shield is dimmed until ready")
	_scene().collectible_spawner.coins_collected = 400
	_scene()._prompt_nitro_offer()
	await _frames(20)
	_check_targets("nitro offer", 80.0)
	_check(_scene().hud._survival_nitro_offer_modal.get_global_rect().size.x >= width, "nitro offer dims the whole screen")
	_scene().decline_survival_nitro_offer()
	_scene().finish_run("GAME OVER")
	await _frames(5)
	_check_targets("Survival Game Over", 80.0)
	_main.load_indian_roads()
	await _wait_mode_loaded(5)
	_scene().start_route(_scene().active_route)
	await _frames(12)
	_check(_n("GasHint").text == "GAS" and _n("BrakeHint").text == "BRAKE" and _n("NitroHint").text == "BOOST", "Indian Roads: no keyboard keys in the labels")
	var gas := _n("GasButton") as TouchScreenButton
	_check(gas.scale.x > 0.45, "Indian Roads: bigger driving buttons")
	_check(gas.get_global_transform_with_canvas().origin.x + gas.texture_normal.get_size().x * gas.scale.x <= width - NOTCH, "Indian Roads: Gas stays clear of the notch")
	_check_whole_scenery()
	_scene()._on_map_requested()
	await _frames(20)
	_check((_n("ResumeButton") as Control).get_node("TouchArea").size.y >= 84.0, "route map: Resume is thumb sized")
