extends SceneTree

## Regression test for 3 Survival bugs, on EASY, MEDIUM and HARD:
##   1. Losing the last life (by ANY cause) must offer the "watch ad -> +1 life" revive.
##   2. A crash (roof detector) must not leave the car dead: life -1, car upright & drivable.
##   3. Overturning must cost exactly one life and set the car upright (not end the run).
##   godot --headless --path . --script tests/test_survival_lives_and_recovery.gd

const SurvivalScene = preload("res://scenes/modes/survival/Survival.tscn")
const NAMES := ["EASY", "MEDIUM", "HARD"]

var _failures := 0

func _check(cond: bool, msg: String) -> void:
	if not cond:
		_failures += 1
		printerr("  FAIL: " + msg)

func _init() -> void:
	call_deferred("_run")

func _frames(n: int) -> void:
	for i in n:
		await physics_frame

func _make(diff: int):
	var s = SurvivalScene.instantiate()
	s.selected_difficulty = diff
	s.enable_obstacle_spawning = false # deterministic: no random falling food during the checks
	root.add_child(s)
	await _frames(30)
	return s

func _free(s) -> void:
	Input.action_release("accelerate")
	s.queue_free()
	await _frames(3)

## One overturn event: keep the car upside down until the game reacts (a life is taken or the
## run pauses for the ad), then let go - like a real flip, not repeated flips.
func _hold_flipped(s, seconds: float) -> void:
	var lives0: int = s.current_lives
	var n := int(seconds * 60.0)
	for i in n:
		if s.current_state != s.RunState.PLAYING or s.current_lives < lives0:
			return
		s.vehicle.global_rotation = PI
		await physics_frame

## Car must be upright, switched on, unfrozen, and really drive forward.
func _assert_drivable(s, tag: String) -> void:
	var v = s.vehicle
	await _frames(3)
	_check(v.is_active, "%s: vehicle switched off" % tag)
	_check(not v.freeze, "%s: vehicle physics still frozen" % tag)
	_check(absf(wrapf(v.global_rotation, -PI, PI)) < 0.6, "%s: vehicle not upright (rot %.2f)" % [tag, v.global_rotation])
	var x0: float = v.global_position.x
	Input.action_press("accelerate")
	await _frames(90)
	Input.action_release("accelerate")
	_check(v.global_position.x > x0 + 40.0, "%s: vehicle does not drive (moved %.1fpx)" % [tag, v.global_position.x - x0])

func _run() -> void:
	for diff in [0, 1, 2]:
		var n: String = NAMES[diff]
		print("-> %s" % n)

		# Issue 3: overturn = one life, car upright, run continues
		var s = await _make(diff)
		await _hold_flipped(s, 2.0)
		_check(s.current_state == s.RunState.PLAYING, "%s flip: run ended (state %s)" % [n, s.RunState.keys()[s.current_state]])
		_check(s.current_lives == 2, "%s flip: expected 2 lives, got %d" % [n, s.current_lives])
		_check(not s.game_over_panel.visible, "%s flip: game over shown" % n)
		await _assert_drivable(s, n + " flip")
		await _free(s)

		# Issue 2: roof crash = one life, car switched back on
		s = await _make(diff)
		s.vehicle._on_crash_detector_body_entered(s.terrain_generator)
		_check(s.current_lives == 2, "%s crash: expected 2 lives, got %d" % [n, s.current_lives])
		await _assert_drivable(s, n + " crash")
		await _free(s)

		# Issue 2 (worse case): crash inside the hit-debounce window must still not kill the car
		s = await _make(diff)
		s.register_obstacle_hit("idli")
		s.vehicle._on_crash_detector_body_entered(s.terrain_generator)
		await _assert_drivable(s, n + " hit+crash")
		await _free(s)

		# Issue 1: losing the LAST life by overturning offers the ad; watching it revives drivable
		s = await _make(diff)
		s.current_lives = 1
		s.is_invulnerable = false
		await _hold_flipped(s, 2.0)
		await _frames(2)
		_check(s.ad_offer_panel.visible, "%s last life by flip: extra-life ad NOT offered" % n)
		_check(not s.game_over_panel.visible, "%s last life by flip: went straight to game over" % n)
		s.request_ad_extra_life()
		_check(s.current_state == s.RunState.PLAYING and s.current_lives == 1, "%s ad revive: expected PLAYING with 1 life" % n)
		_check(not s.ad_offer_panel.visible, "%s ad revive: offer still showing" % n)
		await _assert_drivable(s, n + " ad revive")
		# Second time lives run out: the ad was already used -> game over
		s.is_invulnerable = false
		s.register_obstacle_hit("idli")
		await _frames(2)
		_check(s.current_state == s.RunState.FINISHED and s.game_over_panel.visible, "%s after revive used: expected game over" % n)
		await _free(s)

		# Issue 1: losing all lives to food obstacles offers the ad too (unchanged behaviour)
		s = await _make(diff)
		for i in 3:
			s.is_invulnerable = false
			s.register_obstacle_hit("idli")
		await _frames(2)
		_check(s.ad_offer_panel.visible, "%s food hits: extra-life ad NOT offered" % n)
		await _free(s)

	if _failures == 0:
		print("✓ SURVIVAL LIVES, CRASH RECOVERY, OVERTURN & EXTRA-LIFE AD WORK ON EASY, MEDIUM AND HARD")
	else:
		printerr("✗ %d CHECK(S) FAILED" % _failures)
	quit(1 if _failures > 0 else 0)
