extends SceneTree

## Gas / Brake pedal press animation (PedalPressAnimator) across Endless, Survival and Indian Roads.
## Feeds real InputEventScreenTouch / InputEventMouseButton events through the engine and checks:
##   - press -> pedal animates to fully pressed quickly, stays pressed while held
##   - release (also when the finger slides off and lifts outside the pedal) -> input released,
##     pedal springs back upright
##   - both pedals held together with two fingers
##   - rapid switching between pedals: no stuck input, no visual jumps
##   - keyboard (A/D) drives the same animation
##   - the vehicle responds to pedal touch input through its existing physics
## GUI input is not delivered in --headless, so the touch checks need a window:
##   godot --path . -s tests/test_pedal_press_animation.gd
## Optional: SHOT_DIR=/some/dir saves screenshots of the pressed / released pedals.

var failures: int = 0
var _headless: bool = false
var _shot_dir: String = ""

func check(cond: bool, msg: String) -> void:
	if cond:
		print("  ✓ ", msg)
	else:
		failures += 1
		print("  ✗ FAIL: ", msg)

func _init() -> void:
	call_deferred("_run")

func _frames(n: int) -> void:
	for i in n:
		await process_frame

## Time-based wait (headless frames are far shorter than real ones, so frame counts aren't enough).
func _wait(seconds: float) -> void:
	await create_timer(seconds, true).timeout
	await process_frame

func _anim(pedal: CanvasItem) -> PedalPressAnimator:
	return pedal.get_node_or_null(PedalPressAnimator.NODE_NAME) as PedalPressAnimator if is_instance_valid(pedal) else null

## Pedal centre in window coordinates (what a real finger would hit).
func _screen_center(pedal: CanvasItem) -> Vector2:
	var local_center := Vector2.ZERO
	if pedal is Control:
		local_center = (pedal as Control).size * 0.5
	elif pedal is TouchScreenButton and (pedal as TouchScreenButton).texture_normal:
		local_center = (pedal as TouchScreenButton).texture_normal.get_size() * 0.5
	return root.get_final_transform() * (pedal.get_global_transform_with_canvas() * local_center)

func _touch(index: int, pos: Vector2, pressed: bool) -> void:
	var ev := InputEventScreenTouch.new()
	ev.index = index
	ev.position = pos
	ev.pressed = pressed
	Input.parse_input_event(ev)
	Input.flush_buffered_events()

func _drag(index: int, pos: Vector2) -> void:
	var ev := InputEventScreenDrag.new()
	ev.index = index
	ev.position = pos
	Input.parse_input_event(ev)
	Input.flush_buffered_events()

func _mouse(pos: Vector2, pressed: bool) -> void:
	var ev := InputEventMouseButton.new()
	ev.button_index = MOUSE_BUTTON_LEFT
	ev.pressed = pressed
	ev.position = pos
	ev.global_position = pos
	ev.button_mask = MOUSE_BUTTON_MASK_LEFT if pressed else 0
	Input.parse_input_event(ev)
	Input.flush_buffered_events()

func _shot(name: String) -> void:
	if _shot_dir == "" or _headless:
		return
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(_shot_dir.path_join(name + ".png"))

func _release_all() -> void:
	Input.action_release("accelerate")
	Input.action_release("brake_reverse")

func _run() -> void:
	_headless = DisplayServer.get_name() == "headless"
	_shot_dir = OS.get_environment("SHOT_DIR")
	if _headless:
		print("NOTE: headless run - touch/mouse checks are skipped (GUI input needs a window).")

	print("\n== Indian Roads HUD (TouchScreenButton pedals) ==")
	var ir_hud = load("res://scenes/modes/indian_roads/IndianRoadsHUD.tscn").instantiate()
	root.add_child(ir_hud)
	await _frames(3)
	await _test_hud("indian_roads", ir_hud.get_node("%GasButton"), ir_hud.get_node("%BrakeButton"), null)
	ir_hud.queue_free()
	await _frames(3)

	var main = load("res://scenes/main/Main.tscn").instantiate()
	root.add_child(main)
	await _frames(5)

	print("\n== Endless (HUD.tscn + HUDController, wooden skin) ==")
	main.load_game()
	while is_instance_valid(main) and not main._pending_load_path.is_empty():
		await process_frame
	await _frames(20)
	var game = main.current_scene_node
	await _test_hud("endless", game.hud.get_node("%GasPedal"), game.hud.get_node("%BrakePedal"), game.get("vehicle"))

	print("\n== Survival (game_hud.tscn + game_hud.gd, wooden skin) ==")
	main.load_survival(0)
	while is_instance_valid(main) and not main._pending_load_path.is_empty():
		await process_frame
	await _frames(20)
	var surv = main.current_scene_node
	await _test_hud("survival", surv.hud.get_node("%GasPedal"), surv.hud.get_node("%BrakePedal"), surv.vehicle)

	_release_all()
	print("\nPedal press animation: %s (%d failure(s))" % ["PASS" if failures == 0 else "FAIL", failures])
	quit(1 if failures > 0 else 0)

func _test_hud(tag: String, gas: CanvasItem, brake: CanvasItem, vehicle: Node) -> void:
	_release_all()
	await _frames(15)
	var ga := _anim(gas)
	var ba := _anim(brake)
	check(ga != null and ba != null, "animator attached to both pedals")
	if ga == null or ba == null:
		return
	check(gas.material is ShaderMaterial and brake.material is ShaderMaterial, "pedals use the press shader")
	check(absf(ga.get_press_amount()) < 0.01 and absf(ba.get_press_amount()) < 0.01, "pedals start upright")

	# Keyboard drives the same animation (works headless too).
	Input.action_press("brake_reverse")
	await _wait(0.15)
	check(ba.get_press_amount() > 0.98 and absf(ga.get_press_amount()) < 0.01, "keyboard brake presses only the brake pedal")
	var hinge: Vector2 = (brake.material as ShaderMaterial).get_shader_parameter("hinge")
	var art_h: float = (brake.material as ShaderMaterial).get_shader_parameter("art_height")
	check(art_h > 10.0 and hinge.y > art_h * 0.9, "hinge sits at the bottom of the drawn pedal art (h=%.0f, y=%.0f)" % [art_h, hinge.y])
	Input.action_release("brake_reverse")
	await _wait(0.3)
	check(absf(ba.get_press_amount()) < 0.01, "keyboard release returns the brake pedal upright")

	if _headless:
		return

	var gp := _screen_center(gas)
	var bp := _screen_center(brake)

	# 1. Touch press & hold on gas.
	_touch(0, gp, true)
	await _frames(1)
	check(Input.is_action_pressed("accelerate"), "gas touch presses 'accelerate' immediately")
	await _wait(0.1)
	check(ga.get_press_amount() > 0.98, "gas pedal fully pressed within 0.1 s (%.2f)" % ga.get_press_amount())
	await _wait(0.5)
	check(ga.is_shown_pressed() and ga.get_press_amount() > 0.98 and Input.is_action_pressed("accelerate"), "gas pedal stays pressed while held")
	check(not Input.is_action_pressed("brake_reverse") and absf(ba.get_press_amount()) < 0.01, "brake untouched while gas held")
	await _shot("%s_gas_pressed" % tag)

	# 2. Slide the finger off the pedal and lift it outside: no stuck input.
	var outside := Vector2(root.get_visible_rect().size.x * 0.5, 120.0)
	_drag(0, outside)
	await _frames(2)
	_touch(0, outside, false)
	await _frames(2)
	check(not Input.is_action_pressed("accelerate"), "lifting the finger outside the pedal releases 'accelerate'")
	await _wait(0.3)
	check(absf(ga.get_press_amount()) < 0.01, "gas pedal springs back upright after release-outside")
	await _shot("%s_released" % tag)

	# 3. Both pedals held together (two fingers).
	_touch(0, gp, true)
	await _frames(2)
	_touch(1, bp, true)
	await _wait(0.15)
	check(Input.is_action_pressed("accelerate") and Input.is_action_pressed("brake_reverse"), "two fingers hold gas and brake together")
	check(ga.get_press_amount() > 0.98 and ba.get_press_amount() > 0.98, "both pedals shown pressed together")
	await _shot("%s_both_pressed" % tag)
	_touch(1, bp, false)
	await _frames(2)
	check(Input.is_action_pressed("accelerate") and not Input.is_action_pressed("brake_reverse"), "releasing brake keeps gas held")
	_touch(0, gp, false)
	await _wait(0.3)
	check(not Input.is_action_pressed("accelerate") and absf(ga.get_press_amount()) < 0.01 and absf(ba.get_press_amount()) < 0.01, "both released and upright")

	# 4. Rapid switching between the pedals. Flicker would show up as a held pedal's press value
	# moving backwards; it must only ever advance toward "pressed" while the finger is down.
	var reversals: int = 0
	var min_v: float = 1.0
	for i in 12:
		var held: PedalPressAnimator = ga if i % 2 == 0 else ba
		var pos := gp if i % 2 == 0 else bp
		_touch(0, pos, true)
		var prev := held.get_press_amount()
		for f in 3:
			await process_frame
			if held.get_press_amount() < prev - 0.0001:
				reversals += 1
			prev = held.get_press_amount()
			min_v = minf(min_v, minf(ga.get_press_amount(), ba.get_press_amount()))
		_touch(0, pos, false)
		await process_frame
		min_v = minf(min_v, minf(ga.get_press_amount(), ba.get_press_amount()))
	await _wait(0.35)
	check(not Input.is_action_pressed("accelerate") and not Input.is_action_pressed("brake_reverse"), "rapid switching leaves no stuck input")
	check(absf(ga.get_press_amount()) < 0.01 and absf(ba.get_press_amount()) < 0.01, "rapid switching leaves both pedals upright")
	check(reversals == 0, "no flicker while switching (held pedal never moved backwards; %d reversals)" % reversals)
	check(min_v > -0.2, "spring-back overshoot stays subtle (min %.2f)" % min_v)

	# 5. Mouse click on the brake pedal (desktop).
	_mouse(bp, true)
	await _wait(0.15)
	check(Input.is_action_pressed("brake_reverse") and ba.get_press_amount() > 0.98, "mouse press animates the brake pedal")
	_mouse(bp, false)
	await _wait(0.3)
	check(not Input.is_action_pressed("brake_reverse") and absf(ba.get_press_amount()) < 0.01, "mouse release returns the brake pedal")

	# 6. Vehicle response through the existing physics. Uses distance and peak speed rather than
	# one instantaneous sample, which is noisy on hilly procedural terrain.
	if vehicle is RigidBody2D:
		var v := vehicle as RigidBody2D
		var start_x := v.global_position.x
		var peak_vx: float = -INF
		_touch(0, gp, true)
		for i in 90:
			await physics_frame
			peak_vx = maxf(peak_vx, v.linear_velocity.x)
		var driven: float = v.global_position.x - start_x
		check(driven > 100.0 and peak_vx > 60.0, "holding the gas pedal drives the vehicle forward (%.0f px, peak vx %.0f)" % [driven, peak_vx])
		_touch(0, gp, false)
		_touch(0, bp, true)
		for i in 60:
			await physics_frame
		check(v.linear_velocity.x < peak_vx - 40.0, "holding the brake pedal slows the vehicle (peak vx %.0f -> %.0f)" % [peak_vx, v.linear_velocity.x])
		_touch(0, bp, false)
		await _frames(5)
