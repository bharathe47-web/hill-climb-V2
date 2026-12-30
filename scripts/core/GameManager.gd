class_name GameManager
extends Node

## GameManager: Central coordinator for run states, scoring, and high-level game events.
## Designed to keep vehicle physics and UI decoupled via clean signals.

const SaveManager = preload("res://scripts/core/SaveManager.gd")
const HapticsManager = preload("res://scripts/core/HapticsManager.gd")

enum RunState {
	READY,
	PLAYING,
	PAUSED,
	FINISHED
}

signal run_started
signal run_paused(is_paused: bool)
signal run_finished(final_distance: float, coins: int, reason: String)
signal run_restarted
signal distance_updated(new_distance: float)
signal live_position_updated(position_m: float)
signal fuel_updated(current: float, max_fuel: float)
signal coins_updated(count: int)

@export var fuel_drain_rate: float = 4.4
@export var idle_driving_fuel_drain_scale: float = 0.35

var current_state: RunState = RunState.READY
var current_distance: float = 0.0
var best_distance: float = 0.0
var current_fuel: float = 100.0
var max_fuel: float = 100.0
var coins_collected: int = 0
var run_time: float = 0.0
var run_id: String = ""
var _run_counter: int = 0
var finish_reason: String = ""
var is_new_record: bool = false
var vehicle_ref: Node = null
var game_ref: Node = null
var is_restart_in_progress: bool = false
# What this run has already written to the save file (the app can be closed mid-run)
var _saved_coins: int = 0
var _is_run_counted: bool = false
var _has_beaten_record: bool = false

func _ready() -> void:
	# PERF (#4): lets pickups find the manager via an O(1) group lookup instead of a full-tree find_child
	add_to_group(&"game_manager")
	process_mode = Node.PROCESS_MODE_ALWAYS
	_ensure_input_actions()
	best_distance = SaveManager.get_best_distance()

func bind_vehicle(veh: Node) -> void:
	vehicle_ref = veh
	if is_instance_valid(veh):
		if "current_fuel" in veh and "max_fuel" in veh:
			current_fuel = float(veh.current_fuel)
			max_fuel = float(veh.max_fuel)
		if veh.has_signal("fuel_changed") and not veh.fuel_changed.is_connected(_on_vehicle_fuel_changed):
			veh.fuel_changed.connect(_on_vehicle_fuel_changed)

func _on_vehicle_fuel_changed(curr: float, max_f: float) -> void:
	current_fuel = curr
	max_fuel = max_f
	fuel_updated.emit(current_fuel, max_fuel)

func _process(delta: float) -> void:
	if current_state == RunState.PLAYING:
		run_time += delta
		if is_instance_valid(vehicle_ref) and (vehicle_ref.get("is_active") == false or vehicle_ref.get("is_input_locked") == true):
			return # The player is not driving (Hell/Heaven sequence), so the pedals burn nothing
		if Input.is_action_pressed("accelerate"):
			consume_fuel(fuel_drain_rate * delta)
		elif is_instance_valid(vehicle_ref):
			if Input.is_action_pressed("brake_reverse") or (vehicle_ref is RigidBody2D and absf((vehicle_ref as RigidBody2D).linear_velocity.x) > 25.0):
				consume_fuel(fuel_drain_rate * idle_driving_fuel_drain_scale * delta)

func start_run() -> void:
	HapticsManager.reset_run_guard()
	current_state = RunState.PLAYING
	current_distance = 0.0
	coins_collected = 0
	run_time = 0.0
	_run_counter += 1
	run_id = "endless_%d_%d" % [int(Time.get_unix_time_from_system()), _run_counter]
	finish_reason = ""
	is_new_record = false
	_reset_saved_progress()
	var ad_svc := get_node_or_null("/root/AdMobService")
	if ad_svc != null:
		ad_svc.hide_banner()
		ad_svc.clear_reward_context("endless")
	
	if is_instance_valid(vehicle_ref):
		if "current_fuel" in vehicle_ref and "max_fuel" in vehicle_ref:
			current_fuel = float(vehicle_ref.current_fuel)
			max_fuel = float(vehicle_ref.max_fuel)
	else:
		current_fuel = max_fuel
	
	run_started.emit()
	fuel_updated.emit(current_fuel, max_fuel)
	distance_updated.emit(current_distance)
	coins_updated.emit(coins_collected)

func pause_run(is_paused: bool) -> void:
	if current_state != RunState.PLAYING and current_state != RunState.PAUSED:
		return
	
	current_state = RunState.PAUSED if is_paused else RunState.PLAYING
	get_tree().paused = is_paused
	run_paused.emit(is_paused)

func toggle_pause() -> void:
	if current_state == RunState.PLAYING:
		pause_run(true)
	elif current_state == RunState.PAUSED:
		pause_run(false)

func finish_run(reason: String = "") -> void:
	if current_state == RunState.FINISHED:
		return
	
	current_state = RunState.FINISHED
	finish_reason = reason
	if _is_fatal_death_reason(reason):
		HapticsManager.play_death_haptic()
	
	if is_instance_valid(vehicle_ref) and vehicle_ref.has_method("set_active"):
		vehicle_ref.set_active(false)
	
	_save_new_progress()
	is_new_record = _has_beaten_record
	
	# Normal, Heaven, and Hell are one Endless run; count a single completed session here.
	var ad_svc := get_node_or_null("/root/AdMobService")
	if ad_svc != null:
		ad_svc.record_completed_session("endless")
	
	run_finished.emit(current_distance, coins_collected, finish_reason)

## Saves coins and best distance of a run the player leaves early (restart or main menu).
## Finished runs were already saved by finish_run().
func save_abandoned_run() -> void:
	if current_state != RunState.PLAYING and current_state != RunState.PAUSED:
		return
	save_run_progress()
	# Cleared so the same run can never be paid twice
	coins_collected = 0
	current_distance = 0.0
	_reset_saved_progress()

## Saves what an unfinished run has earned so far and lets it continue. Used when the app goes to
## the background or its window closes, because the game may never get another chance to save.
func save_run_progress() -> void:
	if current_state != RunState.PLAYING and current_state != RunState.PAUSED:
		return
	if coins_collected <= _saved_coins and (current_distance < 1.0 or (_is_run_counted and current_distance <= best_distance)):
		return
	_save_new_progress()

func _save_new_progress() -> void:
	var save_result := SaveManager.record_run(current_distance, coins_collected - _saved_coins, not _is_run_counted)
	_saved_coins = maxi(_saved_coins, coins_collected)
	_is_run_counted = true
	best_distance = float(save_result["best_distance"])
	_has_beaten_record = _has_beaten_record or bool(save_result["is_new_record"])

func _reset_saved_progress() -> void:
	_saved_coins = 0
	_is_run_counted = false
	_has_beaten_record = false

func restart_run() -> void:
	get_tree().paused = false
	if is_instance_valid(game_ref) and game_ref.has_method("execute_restart_transaction"):
		game_ref.execute_restart_transaction()
		return
	save_abandoned_run()
	current_state = RunState.READY
	run_restarted.emit()
	start_run()

func update_distance(dist: float) -> void:
	if current_state != RunState.PLAYING:
		return
	var valid_dist: float = maxf(0.0, dist)
	# Ignore background frame polls from an un-moved vehicle at spawn (0.0m) if distance was already progressed
	if valid_dist == 0.0 and current_distance >= 10.0:
		return
	live_position_updated.emit(valid_dist)
	if valid_dist > current_distance:
		current_distance = valid_dist
		distance_updated.emit(current_distance)

func consume_fuel(amount: float) -> void:
	if current_state != RunState.PLAYING:
		return
	if is_instance_valid(vehicle_ref) and vehicle_ref.has_method("consume_fuel"):
		vehicle_ref.consume_fuel(amount)
	else:
		if current_fuel <= 0.0:
			return
		current_fuel = maxf(0.0, current_fuel - amount)
		fuel_updated.emit(current_fuel, max_fuel)

func add_fuel(amount: float) -> void:
	if is_instance_valid(vehicle_ref) and vehicle_ref.has_method("refuel"):
		vehicle_ref.refuel(amount)
	else:
		current_fuel = minf(max_fuel, current_fuel + amount)
		fuel_updated.emit(current_fuel, max_fuel)

func _is_fatal_death_reason(reason: String) -> bool:
	var r: String = reason.strip_edges().to_lower()
	return r in ["crashed", "caught_by_lava", "vehicle_crashed", "death", "died"]

func add_coins(amount: int) -> void:
	coins_collected += amount
	coins_updated.emit(coins_collected)

## Programmatically verifies and sets up required input actions if not present in InputMap
func _ensure_input_actions() -> void:
	var bindings: Dictionary = {
		"accelerate": [KEY_D, KEY_RIGHT],
		"brake_reverse": [KEY_A, KEY_LEFT],
		"tilt_left": [KEY_A, KEY_LEFT],
		"tilt_right": [KEY_D, KEY_RIGHT],
		"restart": [KEY_R],
		"pause": [KEY_ESCAPE, KEY_P]
	}
	
	for action: String in bindings.keys():
		if not InputMap.has_action(action):
			InputMap.add_action(action)
			for key_code in bindings[action]:
				var event := InputEventKey.new()
				event.physical_keycode = key_code
				InputMap.action_add_event(action, event)
