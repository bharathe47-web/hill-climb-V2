extends SceneTree

## Distance-based Survival: fixed destination per difficulty with a physical finish gate.
## For Easy / Medium / Hard:
##   - destination comes from SurvivalDifficultyConfig (800 / 1300 / 2000 m)
##   - the gate sits at a FIXED world x (start + meters * 100 px), on the flat finish pad
##   - the gate is not placed/visible early, does not move while the car/camera move, and
##     scrolls into view from the right as the car approaches
##   - the distance counter reaching the target does NOT complete the level by itself
##   - driving through the gate (real physics + input) completes the level exactly once
##   - completion: state FINISHED, no more damage / game over, car brought to a stop, popup shows
##     the difficulty and destination
##   - restart resets everything and keeps the same difficulty's destination
## Plus: no obstacles spawn in the finish approach; Game Over still works before the destination.
## The car is placed ~60 m before the line instead of driving 800-2000 m in real time.
## Run: godot --headless --path . -s tests/test_survival_destination.gd
##      (windowed + SHOT_DIR=/dir also saves screenshots of the approach and the finish)

const SurvivalDifficultyConfig = preload("res://scripts/modes/survival/SurvivalDifficultyConfig.gd")

var failures: int = 0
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

func _physics(n: int) -> void:
	for i in n:
		await physics_frame

func _shot(name: String) -> void:
	if _shot_dir == "" or DisplayServer.get_name() == "headless":
		return
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(_shot_dir.path_join(name + ".png"))

func _count_video_players(n: Node) -> int:
	var c: int = 1 if n is VideoStreamPlayer else 0
	for ch in n.get_children():
		c += _count_video_players(ch)
	return c

func _confetti_active(surv: Node) -> bool:
	var vc = surv.victory_confetti
	return vc != null and (vc.visible or vc.is_playing())

func _count_finish_lines(n: Node) -> int:
	var c: int = 1 if n is SurvivalFinishLine else 0
	for ch in n.get_children():
		c += _count_finish_lines(ch)
	return c

## Moves the car (upright, at rest) to world x on the road.
func _place_car(surv: Node, x: float) -> void:
	var y: float = surv.get_terrain_surface_y(x)
	surv.vehicle.reset_vehicle(Vector2(x, y - 38.0))
	if surv.follow_camera.has_method("snap_to_target"):
		surv.follow_camera.snap_to_target()
	await _physics(20)

func _run() -> void:
	_shot_dir = OS.get_environment("SHOT_DIR")
	check(SurvivalDifficultyConfig.EASY_DISTANCE == 800.0 and SurvivalDifficultyConfig.MEDIUM_DISTANCE == 1300.0 \
		and SurvivalDifficultyConfig.HARD_DISTANCE == 2000.0, "centralised destinations: 800 / 1300 / 2000 m")

	var main = load("res://scenes/main/Main.tscn").instantiate()
	root.add_child(main)
	await _frames(5)

	for diff in [0, 1, 2]:
		await _test_difficulty(main, diff)

	await _test_game_over_before_destination(main)

	Input.action_release("accelerate")
	print("\nSurvival destination: %s (%d failure(s))" % ["PASS" if failures == 0 else "FAIL", failures])
	quit(1 if failures > 0 else 0)

func _test_difficulty(main: Node, diff: int) -> void:
	var dname: String = SurvivalDifficultyConfig.get_difficulty_name(diff)
	var expected_m: float = SurvivalDifficultyConfig.get_destination_distance(diff)
	print("\n== %s (destination %dm) ==" % [dname, int(expected_m)])
	main.load_survival(diff)
	await _frames(10)
	var surv = main.current_scene_node
	surv.enable_obstacle_spawning = false
	var fl: SurvivalFinishLine = surv.finish_line
	var completions: Array = []
	surv.level_completed.connect(func(d, dest, dist, t): completions.append([d, dest, dist, t]))

	check(surv.selected_difficulty == diff and is_equal_approx(surv.destination_distance_m, expected_m), "%s destination is %dm" % [dname, int(expected_m)])
	check(is_equal_approx(surv.finish_world_x, surv._start_x + expected_m * 100.0), "finish line at start + %dm * 100 px (x=%.0f)" % [int(expected_m), surv.finish_world_x])
	check(_count_finish_lines(surv) == 1, "exactly one finish gate in the scene")
	check(fl != null and not fl.is_placed and not fl.visible, "gate not placed/visible at the start of the run")
	check(surv.survival_distance < 1.0, "distance counter starts at 0m")
	check(surv.victory_confetti != null and not _confetti_active(surv) and not surv.has_played_victory_effect, "no confetti at game start")

	# Reaching the target distance on the counter alone must not complete the level.
	surv.survival_distance = expected_m + 25.0
	await _physics(10)
	check(not surv.is_level_completed and completions.is_empty(), "distance counter >= destination alone does not complete")
	check(not _confetti_active(surv), "no confetti when only the distance counter reaches the destination")
	surv.survival_distance = 0.0

	# Obstacles are kept out of the final approach.
	surv.enable_obstacle_spawning = true
	var near_obs = surv._spawn_obstacle_at(surv.finish_world_x - 600.0)
	var on_gate = surv._spawn_obstacle_at(surv.finish_world_x)
	var far_obs = surv._spawn_obstacle_at(surv.finish_world_x - 4000.0)
	check(near_obs == null and on_gate == null, "no obstacle spawns in front of / on the gate")
	check(far_obs != null, "obstacles still spawn away from the finish")
	surv.enable_obstacle_spawning = false
	surv._clear_active_obstacles()

	# Move the car ~60 m before the line; the generator builds the flat finish pad ahead of it.
	await _place_car(surv, surv.finish_world_x - 6000.0)
	var tg = surv.terrain_generator
	var t_build := 0.0
	while not tg.is_finish_area_built() and t_build < 3.0:
		await physics_frame
		t_build += 1.0 / Engine.physics_ticks_per_second
		surv.vehicle.global_position.x += 40.0  # nudge the generation target forward
	await _physics(5)
	check(tg.is_finish_area_built(), "finish pad generated as the car approaches")
	check(fl.is_placed and fl.visible, "gate placed once the finish pad is generated ahead of the car")
	check(is_equal_approx(fl.global_position.x, surv.finish_world_x), "gate world x = destination x")
	var gate_pos: Vector2 = fl.global_position
	var pad_y: float = surv.get_terrain_surface_y(surv.finish_world_x)
	check(absf(gate_pos.y - pad_y) < 1.0, "gate sits on the road surface (y=%.1f)" % gate_pos.y)
	var flat := true
	for off in [-1800.0, -900.0, 0.0, 900.0, 2500.0]:
		if absf(surv.get_terrain_surface_y(surv.finish_world_x + off) - pad_y) > 1.0:
			flat = false
	check(flat, "road is flat and level from 18m before the gate through the runout")
	# The easing segment is the one that ends where the flat approach begins.
	var approach_x: float = surv.finish_world_x - tg.finish_approach_length
	var ease_start: float = approach_x
	for seg in tg.active_segments:
		if seg.global_position.x < approach_x - 1.0 and seg.global_position.x + seg.segment_length >= approach_x - 1.0:
			ease_start = seg.global_position.x
	var max_grade: float = 0.0
	var prev_y: float = surv.get_terrain_surface_y(ease_start)
	var xx: float = ease_start + 25.0
	while xx <= surv.finish_world_x:
		var yy: float = surv.get_terrain_surface_y(xx)
		max_grade = maxf(max_grade, absf(yy - prev_y) / 25.0)
		prev_y = yy
		xx += 25.0
	var join_in: float = surv.get_terrain_surface_y(ease_start) - surv.get_terrain_surface_y(ease_start - 25.0)
	var join_out: float = surv.get_terrain_surface_y(ease_start + 25.0) - surv.get_terrain_surface_y(ease_start)
	check(ease_start < approach_x - 500.0 and max_grade < 0.3, "terrain eases into the finish pad (ease from %.0fm before the line, max grade %.2f)" % [(surv.finish_world_x - ease_start) / 100.0, max_grade])
	check(absf(join_in - join_out) < 6.0, "no kink or gap where the finish terrain joins the procedural road")
	await _place_car(surv, ease_start + 60.0)
	await _shot("%s_approach_far" % dname.to_lower())

	# Drive through the gate with real physics + input; the gate must not move.
	var cam: Camera2D = surv.follow_camera
	var moved := false
	var first_seen_dist: float = -1.0
	var view_half: float = 0.5 * float(ProjectSettings.get_setting("display/window/size/viewport_width", 1280)) / cam.zoom.x
	var shot_near := false
	var confetti_early := false
	Input.action_press("accelerate")
	var t := 0.0
	while not surv.is_level_completed and t < 40.0:
		await physics_frame
		t += 1.0 / Engine.physics_ticks_per_second
		if not surv.is_level_completed and _confetti_active(surv):
			confetti_early = true
		if fl.global_position.distance_to(gate_pos) > 0.01:
			moved = true
		if first_seen_dist < 0.0 and fl.global_position.x - 230.0 < cam.global_position.x + view_half:
			first_seen_dist = fl.global_position.x - surv.vehicle.global_position.x
		if not shot_near and fl.global_position.x - surv.vehicle.global_position.x < 450.0:
			shot_near = true
			await _shot("%s_at_gate" % dname.to_lower())
	Input.action_release("accelerate")
	check(not confetti_early, "no confetti during gameplay or the approach to the gate")
	check(surv.has_played_victory_effect and surv.victory_confetti.is_playing() and surv.victory_confetti.visible, "confetti starts as soon as the finish line is crossed")
	await _wait(0.3)
	await _shot("%s_celebration" % dname.to_lower())
	var vp: VideoStreamPlayer = surv.victory_confetti.get_node("ConfettiVideo")
	var pos_before: float = vp.stream_position
	surv._play_victory_effect()
	surv.victory_confetti.play_once()
	await _frames(3)
	check(vp.stream_position >= pos_before, "repeat triggers do not restart the confetti (%.2fs -> %.2fs)" % [pos_before, vp.stream_position])
	check(_count_video_players(surv) == 1, "a single confetti video player exists")
	check(not moved, "gate stayed fixed in world space while the car and camera moved")
	check(first_seen_dist > 300.0, "gate enters the view ahead of the car (%.0f px ahead when first visible)" % first_seen_dist)
	check(surv.is_level_completed, "driving through the gate completes %s" % dname)
	check(completions.size() == 1, "completion fired exactly once")
	check(surv.completed_distance_m >= expected_m - 0.5, "completed at the destination (%.1fm)" % surv.completed_distance_m)
	check(surv.current_state == surv.RunState.FINISHED, "run state FINISHED after the finish")

	# Post-finish: no repeat completion, no damage, no game over, car stops, popup appears.
	fl.finish_crossed.emit()
	surv._on_finish_line_crossed()
	var lives_before: int = surv.current_lives
	check(not surv.register_obstacle_hit("test"), "no damage after completion")
	surv.finish_run("TEST GAME OVER")
	await _wait(2.2)
	check(completions.size() == 1, "repeat crossing/completion calls are ignored")
	check(surv.current_lives == lives_before and not surv.game_over_panel.visible, "Game Over cannot overlap a completed level")
	var panel: SurvivalLevelCompletePanel = surv.level_complete_panel
	check(panel != null and panel.visible, "level completed popup is shown")
	if panel:
		check(panel.mode_label.text == "%s MODE COMPLETED" % dname, "popup: '%s'" % panel.mode_label.text)
		check(panel.destination_label.text == "DESTINATION REACHED: %dM" % int(expected_m), "popup: '%s'" % panel.destination_label.text)
		check(panel.stats_label.text.begins_with("DISTANCE: %dM" % int(surv.completed_distance_m)), "popup: '%s'" % panel.stats_label.text)
	check(surv.vehicle.freeze or (surv.vehicle as RigidBody2D).linear_velocity.length() < 15.0, "car brought to a stop after the finish")
	check(surv.victory_confetti.is_playing(), "confetti keeps playing while the car is stopped and the popup is up")
	await _shot("%s_completed" % dname.to_lower())
	if diff == 0:
		# Let the 10 s clip finish naturally: it hides and releases its stream; the popup stays.
		var waited := 0.0
		while surv.victory_confetti.is_playing() and waited < 12.0:
			await _wait(0.5)
			waited += 0.5
		check(not surv.victory_confetti.is_playing() and not surv.victory_confetti.visible and vp.stream == null, "confetti plays once to the end (~%.0fs) then hides and releases the video" % (waited + 2.2))
		check(surv.level_complete_panel.visible and surv.has_played_victory_effect, "completion popup stays after the confetti ends; it does not replay")

	# Restart from the popup: same difficulty, everything reset.
	panel.restart_button.pressed.emit()
	await _physics(10)
	check(not surv.is_level_completed and surv.current_state == surv.RunState.PLAYING, "restart: completion state cleared, playing again")
	check(not panel.visible and not surv.game_over_panel.visible, "restart: popups hidden")
	check(is_equal_approx(surv.destination_distance_m, expected_m) and surv.selected_difficulty == diff, "restart keeps %s destination (%dm)" % [dname, int(expected_m)])
	check(not fl.is_placed and not fl.visible and not fl.is_triggered, "restart: gate re-armed and hidden until its pad is regenerated")
	check(surv.survival_distance < 1.0 and surv.current_lives == surv.max_lives, "restart: distance and lives reset")
	check(absf(surv.vehicle.global_position.x - surv._start_x) < 60.0 and not surv.vehicle.freeze, "restart: car back at the start and drivable")
	check(_count_finish_lines(surv) == 1, "restart: still exactly one finish gate")
	check(not fl.get_node("Effects/Sparks").visible and not fl.get_node("Effects/DustBurstLeft").visible, "restart: old finish effects cleared")
	check(not _confetti_active(surv) and not surv.has_played_victory_effect and vp.stream == null, "restart: confetti stopped and victory flag reset")

func _wait(seconds: float) -> void:
	await create_timer(seconds, true).timeout

func _test_game_over_before_destination(main: Node) -> void:
	print("\n== Game Over before the destination ==")
	main.load_survival(0)
	await _frames(10)
	var surv = main.current_scene_node
	surv.enable_obstacle_spawning = false
	for i in 3:
		surv.is_invulnerable = false
		surv.register_obstacle_hit("test")
	check(surv.current_lives == 0, "three hits use up the lives")
	surv.finish_run("NO LIVES REMAINING")
	await _frames(3)
	check(surv.game_over_panel.visible and not surv.is_level_completed, "Game Over shown, level not completed")
	surv.finish_line.finish_crossed.emit()
	await _frames(3)
	check(not surv.is_level_completed and not surv.level_complete_panel.visible, "a finish crossing after Game Over does not complete the level")
	surv._play_victory_effect()
	await _frames(3)
	check(not _confetti_active(surv) and not surv.has_played_victory_effect, "no confetti on Game Over")
