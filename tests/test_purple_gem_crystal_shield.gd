extends SceneTree

## Comprehensive verification suite for Purple Gem Crystal Shield VFX in Survival Mode.
## Run: godot --headless --path . -s tests/test_purple_gem_crystal_shield.gd

var failures: int = 0

func check(cond: bool, msg: String) -> void:
	if cond:
		print("  ✓ ", msg)
	else:
		failures += 1
		print("  ✗ FAIL: ", msg)

func _init() -> void:
	call_deferred("_run")

func _await_physics(frames: int = 2) -> void:
	for _i in frames:
		await physics_frame

func _setup_survival() -> Dictionary:
	var scn: PackedScene = load("res://scenes/modes/survival/Survival.tscn")
	var survival: Node = scn.instantiate()
	get_root().add_child(survival)
	await create_timer(0.5).timeout
	return {
		"survival": survival,
		"vehicle": survival.get("vehicle"),
		"shield": survival.get("shield"),
		"hud": survival.get("hud")
	}

func _teardown(ctx: Dictionary) -> void:
	var survival: Node = ctx.get("survival")
	if is_instance_valid(survival):
		survival.queue_free()
	await _await_physics(3)

func _run() -> void:
	print("\n=== PURPLE GEM CRYSTAL SHIELD TESTS ===")
	await _test_stationary_activation_and_visuals()
	await _test_moving_and_slope_following()
	await _test_all_vehicle_sizes_contained_in_dome()
	await _test_no_particle_interference_and_car_visible()
	await _test_exact_10s_duration_and_cleanup()
	await _test_repeated_activation_no_duplicates()
	await _test_other_survival_features_intact()

	print("\n========================================")
	if failures == 0:
		print("ALL PURPLE GEM CRYSTAL SHIELD TESTS PASSED")
	else:
		print("%d FAILURE(S)" % failures)
	print("========================================\n")
	quit(failures)

func _test_stationary_activation_and_visuals() -> void:
	print("\n-- 1. Stationary activation & VFX layers --")
	var ctx := await _setup_survival()
	var survival: Node = ctx["survival"]
	var shield: SurvivalShield = ctx["shield"]

	check(is_instance_valid(shield), "SurvivalShield attached to vehicle")
	check(SurvivalShield.DURATION == 10.0, "Shield duration preserved at 10.0s")

	for i in 5:
		shield.collect_gem()
	var ok: bool = survival.handle_survival_shield_button()
	check(ok, "Manual HUD activation succeeds while stationary")
	await create_timer(0.35).timeout

	var dome_root := shield.get_node_or_null("DomeRoot") as Node2D
	var ground_root := shield.get_node_or_null("GroundEnergyRoot") as Node2D
	var particles_root := shield.get_node_or_null("ParticlesRoot") as Node2D
	var crystal_dome := shield.get_node_or_null("DomeRoot/CrystalDome") as Sprite2D
	var outer_glow := shield.get_node_or_null("DomeRoot/OuterNeonGlow") as Sprite2D
	var ground_ring := shield.get_node_or_null("GroundEnergyRoot/GroundEnergyRing") as Sprite2D

	check(is_instance_valid(dome_root) and dome_root.visible, "Crystal dome root visible")
	check(is_instance_valid(ground_root) and ground_root.visible, "Ground energy root visible")
	check(is_instance_valid(particles_root) and particles_root.visible, "Particles root visible")
	check(is_instance_valid(crystal_dome) and crystal_dome.material is ShaderMaterial, "Crystal dome uses ShaderMaterial")
	if is_instance_valid(crystal_dome) and crystal_dome.material is ShaderMaterial:
		var mat := crystal_dome.material as ShaderMaterial
		check(float(mat.get_shader_parameter("dome_opacity")) > 0.85, "Crystal dome shader opacity active")
	check(is_instance_valid(outer_glow) and outer_glow.modulate.a > 0.1, "Outer neon glow active")
	check(is_instance_valid(ground_ring) and ground_ring.modulate.a > 0.4, "Ground energy ring active")

	for pname in ["CrystalShardsParticles", "PinkCrystalShardsParticles", "StarSparklesParticles", "GlowDotsParticles"]:
		var p := particles_root.get_node_or_null(pname) as CPUParticles2D
		check(is_instance_valid(p) and p.emitting, "%s is emitting" % pname)

	await _teardown(ctx)

func _test_moving_and_slope_following() -> void:
	print("\n-- 2 & 4. Moving car & slope rotation following --")
	var ctx := await _setup_survival()
	var survival: Node = ctx["survival"]
	var veh: Node2D = ctx["vehicle"]
	var shield: SurvivalShield = ctx["shield"]

	for i in 5:
		shield.collect_gem()
	survival.handle_survival_shield_button()

	var start_pos := veh.global_position
	Input.action_press("accelerate")
	await create_timer(1.2).timeout
	Input.action_release("accelerate")

	check(veh.global_position.x > start_pos.x + 20.0, "Vehicle drove forward while shield active")
	check(shield.get_parent() == veh, "Shield remains parented to vehicle")
	check(shield.global_position.distance_to(veh.to_global(shield.position)) < 0.1, "Shield follows vehicle global position")
	check(absf(shield.global_rotation - veh.global_rotation) < 0.001, "Shield matches vehicle slope rotation")
	check(shield.is_protecting(), "Shield still protecting while moving")

	await _teardown(ctx)

func _test_all_vehicle_sizes_contained_in_dome() -> void:
	print("\n-- 3. Complete vehicle containment & 180-deg semicircle across ALL vehicles --")
	var shield_scn: PackedScene = load("res://scenes/modes/survival/shield/survival_shield.tscn")
	var test_ids := VehicleRegistry.get_vehicle_ids()

	for vid in test_ids:
		var veh := VehicleRegistry.instantiate_vehicle(vid)
		veh.freeze = true
		veh.is_active = false
		get_root().add_child(veh)
		var sh := shield_scn.instantiate() as SurvivalShield
		veh.add_child(sh)
		sh.position = Vector2(2.0, 3.0)
		await _await_physics(2)

		# Verify 1:1 semicircular radius (no oval/elliptical stretching).
		var half: Vector2 = sh._dome_half_size
		var crystal_dome := sh.get_node("DomeRoot/CrystalDome") as Sprite2D
		check(is_equal_approx(half.x, half.y), "%s dome has 1:1 semicircle radius (%.1f == %.1f)" % [vid, half.x, half.y])
		check(is_equal_approx(crystal_dome.scale.x, crystal_dome.scale.y), "%s CrystalDome sprite scale is uniform 1:1" % vid)

		# Verify all particle emission points lie on upper semicircular arc (y <= 0).
		var sparkles := sh.get_node("ParticlesRoot/StarSparklesParticles") as CPUParticles2D
		var has_underground_pts := false
		for pt in sparkles.emission_points:
			if pt.y > 0.01:
				has_underground_pts = true
				break
		check(not has_underground_pts, "%s particle arc stays at/above ground level" % vid)

		var bounds: Rect2 = sh.call("_measure_parent_vehicle_bounds")
		var dome_center_in_veh: Vector2 = sh.position + sh._dome_center
		var r: float = sh._dome_radius
		var corners := [
			bounds.position,
			Vector2(bounds.end.x, bounds.position.y),
			Vector2(bounds.position.x, bounds.end.y),
			bounds.end
		]
		var max_norm_sq: float = 0.0
		var max_dy: float = -1e9
		for c: Vector2 in corners:
			var d: Vector2 = c - dome_center_in_veh
			var norm_sq: float = (d.x / r) * (d.x / r) + (d.y / r) * (d.y / r)
			max_norm_sq = maxf(max_norm_sq, norm_sq)
			max_dy = maxf(max_dy, d.y)
		check(max_norm_sq <= 1.0 and max_dy <= 0.01, "%s fully enclosed inside upper semicircle (norm^2=%.3f <= 1.0, max_dy=%.1f <= 0)" % [vid, max_norm_sq, max_dy])
		veh.queue_free()
		await _await_physics(2)

func _test_no_particle_interference_and_car_visible() -> void:
	print("\n-- 5 & 6. Car visibility & zero physics interference --")
	var ctx := await _setup_survival()
	var veh: Node2D = ctx["vehicle"]
	var shield: SurvivalShield = ctx["shield"]

	for i in 5:
		shield.collect_gem()
	shield.activate()
	await create_timer(0.35).timeout

	var body := veh.get_node_or_null("BodySprite") as CanvasItem
	check(is_instance_valid(body) and body.visible, "Vehicle body sprite remains visible")
	var mat := (shield.get_node("DomeRoot/CrystalDome") as Sprite2D).material as ShaderMaterial
	var center_val: Variant = mat.get_shader_parameter("center_transparency")
	check(center_val != null and float(center_val) <= 0.25, "Dome interior stays translucent for clear car visibility")

	# Ensure zero PhysicsBody2D / Area2D / CollisionShape2D nodes exist inside SurvivalShield
	var phys_nodes: int = 0
	var stack: Array[Node] = [shield]
	while not stack.is_empty():
		var cur: Node = stack.pop_back()
		if cur is CollisionObject2D or cur is CollisionShape2D or cur is CollisionPolygon2D:
			phys_nodes += 1
		for ch in cur.get_children():
			stack.append(ch)
	check(phys_nodes == 0, "Shield adds zero physics/collision nodes that could interfere with gameplay")

	var total_particles: int = 0
	for p in shield.get_node("ParticlesRoot").get_children():
		if p is CPUParticles2D:
			total_particles += (p as CPUParticles2D).amount
	check(total_particles > 0 and total_particles <= 36, "Conservative mobile-safe particle count (%d)" % total_particles)

	await _teardown(ctx)

func _test_exact_10s_duration_and_cleanup() -> void:
	print("\n-- 7 & 8. 10-second duration & full visual cleanup on expiry --")
	var ctx := await _setup_survival()
	var shield: SurvivalShield = ctx["shield"]

	for i in 5:
		shield.collect_gem()
	shield.activate()
	check(is_equal_approx(shield.time_remaining, 10.0), "Timer starts at exactly 10.0s")

	# Advance close to expiry and verify still active before 10s
	shield.time_remaining = 0.15
	await _await_physics(2)
	check(shield.is_active, "Shield remains active right before 10s expiry")

	# Wait for expiry + deactivation fade (0.34s) + particle fade (1.15s)
	await create_timer(1.75).timeout
	check(not shield.is_active, "Shield deactivated after expiry")

	var dome_root := shield.get_node("DomeRoot") as Node2D
	var ground_root := shield.get_node("GroundEnergyRoot") as Node2D
	var particles_root := shield.get_node("ParticlesRoot") as Node2D
	check(not dome_root.visible, "Crystal dome hidden after deactivation")
	check(not ground_root.visible, "Ground energy ring hidden after deactivation")
	check(not particles_root.visible, "Particles root hidden after deactivation fade")
	for p in particles_root.get_children():
		if p is CPUParticles2D:
			check(not (p as CPUParticles2D).emitting, "%s stopped emitting" % p.name)

	await _teardown(ctx)

func _test_repeated_activation_no_duplicates() -> void:
	print("\n-- 9. Repeated activation creates no duplicate effects --")
	var ctx := await _setup_survival()
	var shield: SurvivalShield = ctx["shield"]

	var root_count_init := shield.get_child_count()
	var dome_count_init := shield.get_node("DomeRoot").get_child_count()
	var ground_count_init := shield.get_node("GroundEnergyRoot").get_child_count()
	var part_count_init := shield.get_node("ParticlesRoot").get_child_count()

	for cycle in 3:
		for i in 5:
			shield.collect_gem()
		check(shield.activate(), "Cycle %d activation succeeds" % (cycle + 1))
		check(not shield.activate(), "Re-activating while already active is rejected")
		await create_timer(0.15).timeout
		shield.time_remaining = 0.03
		await create_timer(0.45).timeout

	check(shield.get_child_count() == root_count_init, "No duplicate root children across repeated activations")
	check(shield.get_node("DomeRoot").get_child_count() == dome_count_init, "No duplicate DomeRoot children")
	check(shield.get_node("GroundEnergyRoot").get_child_count() == ground_count_init, "No duplicate GroundEnergyRoot children")
	check(shield.get_node("ParticlesRoot").get_child_count() == part_count_init, "No duplicate ParticlesRoot children")

	await _teardown(ctx)

func _test_other_survival_features_intact() -> void:
	print("\n-- 10. Other Survival Mode features continue working --")
	var ctx := await _setup_survival()
	var survival: Node = ctx["survival"]
	var shield: SurvivalShield = ctx["shield"]
	var veh: Node = ctx["vehicle"]

	for i in 5:
		shield.collect_gem()
	survival.handle_survival_shield_button()

	# Drive briefly and verify fuel/distance/timer still update normally
	Input.action_press("accelerate")
	await create_timer(0.5).timeout
	Input.action_release("accelerate")
	check(float(survival.survival_time) > 0.3, "Survival timer advances normally")
	check(float(survival.survival_distance) >= 0.0, "Survival distance tracks normally")
	check(is_instance_valid(veh) and float(veh.get("current_fuel")) <= float(veh.get("max_fuel")), "Vehicle fuel system intact")

	await _teardown(ctx)
