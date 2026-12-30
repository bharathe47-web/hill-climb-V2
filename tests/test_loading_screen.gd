extends SceneTree

## Loading screen: shown once at startup with real progress; every menu entry point opens without it.
## godot --headless --path . -s tests/test_loading_screen.gd

const SaveManager = preload("res://scripts/core/SaveManager.gd")
const SCREEN_PATH := "res://scenes/loading/CarDestructionLoadingScreen.tscn"

var failures := 0
var main: Node

func _init() -> void:
	call_deferred("_run")

func _check(ok: bool, text: String) -> void:
	print("  %s %s" % ["✓" if ok else "✗ FAIL:", text])
	if not ok:
		failures += 1

func _run() -> void:
	SaveManager.custom_save_path = "user://test_loading_screen_save.json"
	SaveManager.reset_save()
	main = load("res://scenes/main/Main.tscn").instantiate()
	root.add_child(main)
	await _follow("Startup", 4.0, func(n): return n is MainMenuController)
	_check(main.default_game_scene == null and main.default_survival_scene == null and main.default_indian_roads_scene == null, "Startup does not pin the modes in memory")
	_check(not ResourceLoader.exists("res://scenes/loading/CarLoadingScreen.tscn"), "Old loading scene is gone")

	_check(not ResourceLoader.has_cached("res://assets/ui/loading/car_destruction_atlas_0.png"), "Loading textures are released")
	_check(not ResourceLoader.has_cached("res://assets/ui/loading/wildroute_banner.png"), "WildRoute banner texture is released")

	# Modes load in the background while the menu stays on screen.
	main.current_scene_node.start_game_requested.emit()
	await _opened("Endless", func(n): return n is GameScene)
	main.current_scene_node.start_indian_roads_requested.emit()
	await _opened("Indian Roads", func(n): return n is IndianRoadsControllerV2)
	for difficulty in 3:
		main.current_scene_node.start_survival_requested.emit(difficulty)
		await _opened("Survival %d" % difficulty, func(n): return n is SurvivalController and n.selected_difficulty == difficulty)
	main.current_scene_node.start_garage_requested.emit()
	await _opened("Garage", func(n): return not n is MainMenuController)

	var nodes: Array[int] = []
	for i in 4:
		main.current_scene_node.start_game_requested.emit()
		await _opened("Repeat %d" % i, func(n): return n is GameScene)
		nodes.append(int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)))
	_check(nodes[3] <= nodes[1], "No node leak over repeated loads %s" % [nodes])

	await _test_stall_and_failure()
	print("LOADING SCREEN TEST: %s (%d failures)" % ["PASSED" if failures == 0 else "FAILED", failures])
	quit(1 if failures > 0 else 0)

func _is_screen(node: Node) -> bool:
	return is_instance_valid(node) and node.scene_file_path == SCREEN_PATH

func _follow(label: String, sweep: float, arrived: Callable) -> void:
	var screen: Node = main.current_scene_node
	_check(_is_screen(screen), "%s: loading screen shown at once" % label)
	if not _is_screen(screen):
		return
	_check(screen.banner_texture != null, "%s: WildRoute banner texture assigned" % label)
	screen.min_sweep_sec = sweep
	var seen: Array[int] = [screen.displayed_percent()]
	var state := {"early_100": false, "ahead": false}
	screen.progress_changed.connect(func(p: int):
		seen.append(p)
		if p >= 100 and not arrived.call(main.current_scene_node):
			state.early_100 = true
		if p < 100 and float(p) > screen.real_progress * 100.0 + 0.01:
			state.ahead = true)
	var start := Time.get_ticks_msec()
	while is_instance_valid(screen) and Time.get_ticks_msec() - start < 30000:
		await process_frame
	var sorted := seen.duplicate()
	sorted.sort()
	_check(seen[0] == 0 and seen[-1] == 100 and sorted == seen, "%s: 0 to 100, never backwards (%d steps, %.1f s)" % [label, seen.size(), (Time.get_ticks_msec() - start) / 1000.0])
	_check(not state.ahead, "%s: never ahead of real progress" % label)
	_check(not state.early_100, "%s: destination in the tree before 100" % label)
	_check(not is_instance_valid(screen) and arrived.call(main.current_scene_node), "%s: correct destination, screen removed" % label)

## Waits for the async threaded load to finish, verifies no CarDestructionLoadingScreen appears, then returns to menu.
func _opened(label: String, arrived: Callable) -> void:
	var t0 := Time.get_ticks_msec()
	_check(main.current_scene_node is MainMenuController and not _loader_visible(), "%s: menu stays, no loading screen" % label)
	if label != "Garage":
		main.current_scene_node.start_garage_requested.emit() # A second click must not replace the first.
	while is_instance_valid(main) and not main._pending_load_path.is_empty() and Time.get_ticks_msec() - t0 < 20000:
		await process_frame
	var node: Node = main.current_scene_node
	_check(is_instance_valid(node) and not _is_screen(node) and arrived.call(node), "%s: opens, no heavy atlas" % label)
	_check(not _loader_visible(), "%s: no loading overlay left" % label)
	for i in 5:
		await process_frame
	_check(main.current_scene_node == node and not main.scene_container.get_children().any(_is_screen), "%s: no heavy loading screen afterwards" % label)
	await _back_to_menu()

func _loader_visible() -> bool:
	var layer := main.get_node_or_null("LightLoadingLayer")
	return layer != null and layer.visible

func _back_to_menu() -> void:
	main.current_scene_node.return_to_main_menu_requested.emit()
	_check(main.current_scene_node is MainMenuController, "Back to menu without a loading screen")
	for i in 5:
		await process_frame

func _test_stall_and_failure() -> void:
	var screen: Node = load(SCREEN_PATH).instantiate()
	screen.min_sweep_sec = 0.5
	root.add_child(screen)
	screen.real_progress = 0.23 # Barrel is falling at this point.
	for i in 400:
		screen._process(1.0 / 60.0)
	_check(screen.displayed_percent() == 23, "Stall: percentage holds at real progress")
	_check(screen._calm_window(screen._timeline) == 1, "Stall: impact plays out, then the car drives")
	var clock: float = screen._drive_clock
	screen._process(1.0 / 60.0)
	_check(screen._drive_clock > clock, "Stall: wheels keep turning")
	screen.free()

	var bad: Node = load(SCREEN_PATH).instantiate()
	root.add_child(bad)
	var failed := [""]
	bad.loading_failed.connect(func(p): failed[0] = p)
	bad.begin(PackedStringArray(["res://does_not_exist.tscn"]))
	await process_frame
	await process_frame
	_check(failed[0] != "" and bad.displayed_percent() < 100, "Missing scene reports failure (the error above is expected)")
	bad.free()
