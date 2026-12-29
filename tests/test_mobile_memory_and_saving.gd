extends SceneTree

## Steps 5 and 6 of the mobile plan, run on a PC: the loading animation plays only at app start,
## every mode opens at once, saving survives an interruption, sliders save once.
## PART=pc | modes | save

const MobileSupport = preload("res://scripts/core/MobileSupport.gd")
const SaveManager = preload("res://scripts/core/SaveManager.gd")
const SAVE := "user://test_mobile_saving.json"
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

func _run() -> void:
	SaveManager.custom_save_path = SAVE
	SaveManager.reset_save()
	var part := OS.get_environment("PART")
	if part == "save":
		_test_save()
		await _test_sliders()
	else:
		MobileSupport.force_mobile_for_tests = part == "modes"
		_main = (load("res://scenes/main/Main.tscn") as PackedScene).instantiate()
		root.add_child(_main)
		await _wait_for(func(n): return n is MainMenuController, "start")
		if part == "modes":
			await _test_modes()
		else:
			_check(_main.default_game_scene == null and _main.default_survival_scene == null and _main.default_indian_roads_scene == null, "PC lazy-loads modes instead of pinning them at startup")
			_main.current_scene_node.start_game_requested.emit()
			await _wait_for(func(n): return n is GameScene, "PC async Endless")
	SaveManager.reset_save()
	print("RESULT: %s (%d failures)" % ["PASS" if _failures == 0 else "FAIL", _failures])
	quit(0 if _failures == 0 else 1)

func _wait_for(arrived: Callable, label: String) -> void:
	var start := Time.get_ticks_msec()
	while Time.get_ticks_msec() - start < 40000:
		await process_frame
		if is_instance_valid(_main.current_scene_node) and arrived.call(_main.current_scene_node) and _covers() == 0:
			break
	_check(is_instance_valid(_main.current_scene_node) and arrived.call(_main.current_scene_node) and _covers() == 0, "%s opens" % label)

func _covers() -> int:
	return _main.find_children("*", "CarDestructionLoadingScreen", true, false).size()

## The loading animation belongs to the app start only: every mode, route and the way back open at once.
func _test_modes() -> void:
	for spec: Array in [["Endless", func(m): m.start_game_requested.emit(), func(n): return n is GameScene],
			["Survival", func(m): m.start_survival_requested.emit(1), func(n): return n is SurvivalController],
			["garage", func(m): m.start_garage_requested.emit(), func(n): return not n is MainMenuController],
			["Indian Roads", func(m): m.start_indian_roads_requested.emit(), func(n): return n is IndianRoadsControllerV2]]:
		spec[1].call(_main.current_scene_node)
		await _wait_for(spec[2], spec[0])
		_check(spec[2].call(_main.current_scene_node) and _covers() == 0, "%s opens via light loader, no heavy atlas" % spec[0])
		await _frames(5)
		if spec[0] == "Indian Roads":
			var roads: Node = _main.current_scene_node
			roads.state_selection_view.route_selected.emit(roads.active_route)
			_check(is_instance_valid(roads.active_vehicle) and _covers() == 0, "route starts at once, no loading animation")
			await _frames(5)
		_check(_covers() == 0, "%s: no loading animation afterwards" % spec[0])
		_main.current_scene_node.return_to_main_menu_requested.emit()
		_check(_main.current_scene_node is MainMenuController and _covers() == 0, "back to menu, no loading animation")
		await _frames(5)

func _test_save() -> void:
	SaveManager.add_coins(500)
	SaveManager.add_coins(20)
	_check(SaveManager.get_total_coins() == 520 and not FileAccess.file_exists(SAVE + ".tmp"), "normal saving works")
	_write(SAVE + ".tmp", '{"total_co')
	_check(SaveManager.get_total_coins() == 520, "app killed while writing: progress is kept")
	_write(SAVE, '{"total_co')
	_check(SaveManager.get_total_coins() == 500, "damaged save: the backup is used")
	SaveManager.add_coins(5)
	_check(SaveManager.get_total_coins() == 505, "saving works again after a damaged file")
	DirAccess.remove_absolute(SAVE)
	_check(SaveManager.get_total_coins() == 500, "missing save: the backup is used")
	_write(SAVE, "x")
	_write(SAVE + ".bak", "x")
	_check(SaveManager.get_total_coins() == 0, "both damaged: defaults, no crash")
	SaveManager.reset_save()
	_check(SaveManager.get_total_coins() == 0 and not FileAccess.file_exists(SAVE + ".bak"), "reset clears the backup too")

func _write(path: String, text: String) -> void:
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_string(text)
	f.close()

func _test_sliders() -> void:
	var menu: Node = (load("res://scenes/main/SettingsMenu.tscn") as PackedScene).instantiate()
	root.add_child(menu)
	await _frames(3)
	menu.music_slider.drag_started.emit()
	menu.music_slider.value = 0.6
	menu.music_slider.value = 0.4
	_check(is_equal_approx(SaveManager.get_music_volume(), 1.0), "no saving while dragging")
	menu.music_slider.drag_ended.emit(true)
	_check(is_equal_approx(SaveManager.get_music_volume(), 0.4), "saved on release")
	menu.sfx_slider.value = 0.3
	_check(is_equal_approx(SaveManager.get_sound_volume(), 0.3), "keyboard changes still save at once")
	menu.sfx_slider.drag_started.emit()
	menu.sfx_slider.value = 0.7
	menu.free()
	_check(is_equal_approx(SaveManager.get_sound_volume(), 0.7), "closing mid-drag still saves")
