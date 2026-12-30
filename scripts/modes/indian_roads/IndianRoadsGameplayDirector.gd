class_name IndianRoadsGameplayDirector
extends Node

## Adds core risk-reward entertainment to Indian Roads V2 without altering Survival/Endless:
## - Chassis Integrity (0-100): bumper-terrain slams, obstacle hits, and harsh landings deal damage
##   with falling screws/bolts/car parts, sparks, on-car hit ring, and a clear HUD bumper-hit badge.
## - Start-of-route arrow guide: brief non-blocking arrows pointing at Brake, Gas, and the car bumper
##   so new players immediately learn controls and why they should slow down on ups and downs.
## - Combo Streak (x1..x5): smooth crossings, clean obstacle passes, stunts, and clean landings
##   multiply bonus coins while a 6.5s decay timer keeps momentum urgent.
## - Final Sprint escalation: final 25% of each route alerts the player and heightens fuel tension.

signal chassis_wrecked
signal vehicle_flipped
signal bonus_coins_awarded(amount: int, reason: String)

const MAX_INTEGRITY: float = 100.0
const MAX_STREAK: int = 5
const STREAK_DECAY_S: float = 6.5
const HIT_COOLDOWN_S: float = 1.80
const FX_COOLDOWN_S: float = 0.65
const BUMPER_MIN_PEN_PX: float = 5.0
const BUMPER_MIN_INTO_ROAD_VEL: float = 185.0
const BUMPER_MIN_REL_PITCH: float = 0.36
const FLIP_ANGLE_MIN_RAD: float = 1.72      # ~98.5 deg: tipped past vertical
const FLIP_STUCK_ANGLE_RAD: float = 1.92    # ~110 deg: clearly upside down
const FLIP_HOLD_S: float = 0.40             # brief grace so mid-air recovery isn't punished
const DRIVER_HEAD_LOCAL := Vector2(-4.0, -34.0)
const START_GUIDE_DURATION_S: float = 5.4
const START_GUIDE_FADE_S: float = 0.55
const START_GUIDE_DISMISS_M: float = 42.0
const BUMPER_GRACE_S: float = 0.65

# Visual golden bumper contact tips measured from Vehicle.tscn BodySprite (599x209 @ scale 0.25, pos (5,-6))
const FRONT_BUMPER_LOCAL := Vector2(74.0, 17.0)
const REAR_BUMPER_LOCAL := Vector2(-65.0, 17.0)
const BIKE_SCENE_TOKENS := [
	"RacingSuperbike",
	"StreetfighterBike",
	"DirtBike",
	"ChopperBeast",
	"TouringCruiser",
	"CommuterMoto",
]

const FONT_BOLD: Font = preload("res://assets/fonts/NotoSans-Bold.ttf")
const FONT_REG: Font = preload("res://assets/fonts/NotoSans-Regular.ttf")

static func is_bike_vehicle(vehicle: Node) -> bool:
	if not is_instance_valid(vehicle):
		return false
	var path := vehicle.scene_file_path
	for tok in BIKE_SCENE_TOKENS:
		if tok in path:
			return true
	return false

var integrity: float = MAX_INTEGRITY
var streak: int = 1
var max_streak_reached: int = 1
var streak_timer: float = 0.0
var is_final_sprint: bool = false

var _active: bool = false
var _wrecked: bool = false
var _is_bike: bool = false
var _route_time_s: float = 0.0
var _hit_cooldown: float = 0.0
var _fx_cooldown: float = 0.0
var _flip_loss_timer: float = 0.0
var _hitstop_timer: float = 0.0
var _state_id: String = ""
var _total_distance_m: float = 1200.0
var _terrain: Node2D = null
var _vehicle: VehicleController = null
var _hud: Node = null
var _camera: Node = null
var _potholes_checked: Dictionary = {}
var _potholes_bridged: Dictionary = {}
## Set by the controller; tells whether the car is on a bridge above the road's potholes.
var bridge_system: BridgeChallengeSystem = null

# Compact floating HUD elements (anchored beneath TopBar left, unobtrusive)
var _ui_root: Control = null
var _hp_panel: PanelContainer = null
var _hp_panel_sb: StyleBoxFlat = null
var _hp_bar: ProgressBar = null
var _hp_label: Label = null
var _hp_fill_sb: StyleBoxFlat = null
var _mini_car_icon: _MiniCarHealthIcon = null
var _streak_badge: Label = null
var _streak_bar: ProgressBar = null
var _callout_label: Label = null
var _callout_tween: Tween = null
var _hit_chip: _BumperHitChip = null
var _hit_chip_timer: float = 0.0
var _hp_flash_timer: float = 0.0
var _panel_shake_timer: float = 0.0
var _pulse_time: float = 0.0

# Start-of-route arrow guide
var _guide_overlay: _StartGuideOverlay = null
var _guide_timer: float = 0.0
var _guide_dismissed: bool = false

static func get_target_time_s(state_id: String, total_distance_m: float) -> float:
	match state_id:
		"telangana": return 96.0
		"gujarat": return 110.0
		"goa": return 114.0
		"rajasthan": return 112.0
		"tamil_nadu": return 116.0
		"kerala": return 172.0
		_: return maxf(60.0, total_distance_m * 0.095)

static func _get_bold_font() -> Font:
	return FONT_BOLD if FONT_BOLD != null else ThemeDB.fallback_font

static func _get_reg_font() -> Font:
	return FONT_REG if FONT_REG != null else ThemeDB.fallback_font

func reset_for_route(
	state_id: String,
	total_distance_m: float,
	terrain: Node2D,
	vehicle: VehicleController,
	hud: Node,
	camera: Node
) -> void:
	_state_id = state_id
	_total_distance_m = maxf(200.0, total_distance_m)
	_terrain = terrain
	_vehicle = vehicle
	_hud = hud
	_camera = camera

	integrity = MAX_INTEGRITY
	streak = 1
	max_streak_reached = 1
	streak_timer = 0.0
	is_final_sprint = false
	_active = true
	_wrecked = false
	_is_bike = is_bike_vehicle(vehicle)
	_route_time_s = 0.0
	_hit_cooldown = 0.0
	_fx_cooldown = 0.0
	_flip_loss_timer = 0.0
	_hitstop_timer = 0.0
	_hit_chip_timer = 0.0
	_hp_flash_timer = 0.0
	_panel_shake_timer = 0.0
	_guide_timer = START_GUIDE_DURATION_S
	_guide_dismissed = false
	_potholes_checked.clear()
	_potholes_bridged.clear()
	_restore_time_scale()

	_ensure_ui()
	_refresh_ui()
	_update_guide_overlay(0.0, 0.0)

func deactivate() -> void:
	_active = false
	_restore_time_scale()
	if is_instance_valid(_ui_root):
		_ui_root.visible = false
	if is_instance_valid(_guide_overlay):
		_guide_overlay.visible = false

func _exit_tree() -> void:
	_restore_time_scale()
	if is_instance_valid(_guide_overlay):
		_guide_overlay.queue_free()

func _restore_time_scale() -> void:
	_hitstop_timer = 0.0
	if absf(Engine.time_scale - 1.0) > 0.001:
		Engine.time_scale = 1.0

func get_fuel_tension_mult() -> float:
	return 1.48 if is_final_sprint else 1.28

func get_integrity_pct() -> int:
	return int(round(clampf(integrity, 0.0, MAX_INTEGRITY)))

func update(delta: float, session_distance_m: float, is_playing: bool) -> void:
	if _hitstop_timer > 0.0:
		var real_dt := delta / maxf(Engine.time_scale, 0.05)
		_hitstop_timer = maxf(0.0, _hitstop_timer - real_dt)
		if _hitstop_timer <= 0.0:
			Engine.time_scale = 1.0

	if not _active or not is_playing or _wrecked:
		if is_instance_valid(_guide_overlay):
			_guide_overlay.visible = false
		return

	_pulse_time += delta
	_route_time_s += delta
	if _hit_cooldown > 0.0:
		_hit_cooldown = maxf(0.0, _hit_cooldown - delta)
	if _fx_cooldown > 0.0:
		_fx_cooldown = maxf(0.0, _fx_cooldown - delta)
	if _hit_chip_timer > 0.0:
		_hit_chip_timer = maxf(0.0, _hit_chip_timer - delta)
	if _hp_flash_timer > 0.0:
		_hp_flash_timer = maxf(0.0, _hp_flash_timer - delta)
	if _panel_shake_timer > 0.0:
		_panel_shake_timer = maxf(0.0, _panel_shake_timer - delta)

	if streak > 1:
		streak_timer = maxf(0.0, streak_timer - delta)
		if streak_timer <= 0.0:
			streak = 1

	# Final 25% sprint escalation
	var prog := clampf(session_distance_m / maxf(1.0, _total_distance_m), 0.0, 1.0)
	if not is_final_sprint and prog >= 0.75:
		is_final_sprint = true
		_show_callout("FINAL SPRINT!", Color(1.0, 0.74, 0.24, 1.0))
		if is_instance_valid(_hud) and _hud.has_method("show_announcement_toast"):
			_hud.show_announcement_toast("FINAL SPRINT!", "Last 25% — watch your fuel and car health!")

	_check_bumper_terrain_hits()
	if _check_vehicle_flipped_over(delta):
		return
	_check_pothole_risk_reward()
	_refresh_ui()
	_update_guide_overlay(delta, session_distance_m)

func _check_vehicle_flipped_over(delta: float) -> bool:
	if _route_time_s < BUMPER_GRACE_S or not is_instance_valid(_vehicle):
		_flip_loss_timer = 0.0
		return false

	var head_world := _vehicle.to_global(DRIVER_HEAD_LOCAL)
	var ground_y := head_world.y + 400.0
	if is_instance_valid(_terrain) and _terrain.has_method("get_height_at"):
		ground_y = float(_terrain.call("get_height_at", head_world.x))

	# Immediate loss if car fell far below the road/bridge into a gap or water
	if head_world.y > ground_y + 220.0:
		_trigger_flip_loss()
		return true

	var abs_rot := absf(wrapf(_vehicle.rotation, -PI, PI))
	if abs_rot < FLIP_ANGLE_MIN_RAD:
		_flip_loss_timer = 0.0
		return false

	# Ensure the car is actually down/resting on road or bridge (not spinning high in mid-air)
	var near_surface := head_world.y >= ground_y - 8.0
	if not near_surface and _vehicle.is_inside_tree():
		var space := _vehicle.get_world_2d().direct_space_state
		var q := PhysicsRayQueryParameters2D.create(head_world, head_world + Vector2(0.0, 32.0))
		q.collision_mask = 1
		var excl: Array[RID] = [_vehicle.get_rid()]
		var rw := _vehicle.get("rear_wheel") as CollisionObject2D
		var fw := _vehicle.get("front_wheel") as CollisionObject2D
		if is_instance_valid(rw):
			excl.append(rw.get_rid())
		if is_instance_valid(fw):
			excl.append(fw.get_rid())
		q.exclude = excl
		near_surface = not space.intersect_ray(q).is_empty()

	var stuck_upside_down := abs_rot >= FLIP_STUCK_ANGLE_RAD and absf(_vehicle.linear_velocity.y) < 170.0
	if near_surface or stuck_upside_down:
		_flip_loss_timer += delta
		if _flip_loss_timer >= FLIP_HOLD_S:
			_trigger_flip_loss()
			return true
	else:
		_flip_loss_timer = maxf(0.0, _flip_loss_timer - delta * 2.0)

	return false

func _trigger_flip_loss() -> void:
	_wrecked = true
	_active = false
	_flip_loss_timer = 0.0
	_restore_time_scale()
	if is_instance_valid(_guide_overlay):
		_guide_overlay.visible = false
	vehicle_flipped.emit()

func _sample_road_state() -> Dictionary:
	var vx := _vehicle.global_position.x
	var g_rear := float(_terrain.call("get_height_at", vx - 35.0))
	var g_front := float(_terrain.call("get_height_at", vx + 35.0))
	var slope := atan2(g_front - g_rear, 70.0)
	var up_normal := Vector2(sin(slope), -cos(slope))
	var rel_pitch := absf(wrapf(_vehicle.rotation - slope, -PI, PI))
	var into_road_vel := -_vehicle.linear_velocity.dot(up_normal)
	return {"slope": slope, "rel_pitch": rel_pitch, "into_road_vel": into_road_vel}

func _check_bumper_terrain_hits() -> void:
	if _is_bike or _route_time_s < BUMPER_GRACE_S:
		return
	if not is_instance_valid(_vehicle) or not is_instance_valid(_terrain):
		return
	if not _terrain.has_method("get_height_at"):
		return

	var vel := _vehicle.linear_velocity
	var speed_x := absf(vel.x)

	# Measure real penetration past the asphalt surface (no phantom buffer above the road)
	var front_world := _vehicle.to_global(FRONT_BUMPER_LOCAL)
	var rear_world := _vehicle.to_global(REAR_BUMPER_LOCAL)
	var front_ground := float(_terrain.call("get_height_at", front_world.x))
	var rear_ground := float(_terrain.call("get_height_at", rear_world.x))

	var front_pen := front_world.y - front_ground
	var rear_pen := rear_world.y - rear_ground
	var max_pen := maxf(front_pen, rear_pen)
	if max_pen < BUMPER_MIN_PEN_PX:
		return

	# Slope-aware check: ignore smooth uphill/downhill driving aligned with the road
	var rs := _sample_road_state()
	var rel_pitch: float = rs["rel_pitch"]
	var into_road_vel: float = rs["into_road_vel"]
	var is_real_slam := (into_road_vel > BUMPER_MIN_INTO_ROAD_VEL) or (rel_pitch > BUMPER_MIN_REL_PITCH and speed_x > 160.0)
	if not is_real_slam:
		return

	var is_front := front_pen >= rear_pen
	var contact_pos := Vector2(front_world.x, front_ground) if is_front else Vector2(rear_world.x, rear_ground)
	var ground_y := front_ground if is_front else rear_ground
	var side := "front" if is_front else "rear"

	var intensity := clampf(maxf((into_road_vel - 140.0) / 260.0, (rel_pitch - 0.25) / 0.55) + max_pen * 0.025, 0.25, 1.0)
	var dmg := lerpf(4.0, 8.0, intensity)
	var label := "FRONT BUMPER HIT!" if is_front else "REAR BUMPER HIT!"

	if _hit_cooldown <= 0.0:
		apply_damage(dmg, label, lerpf(0.24, 0.45, intensity), intensity >= 0.90, contact_pos, ground_y, side)
	elif _fx_cooldown <= 0.0:
		_fx_cooldown = FX_COOLDOWN_S
		_spawn_bumper_debris(contact_pos, ground_y, is_front, 0.40, false)

func _check_pothole_risk_reward() -> void:
	if not is_instance_valid(_vehicle) or not is_instance_valid(_terrain):
		return
	var holes: Array = _terrain.get_meta("terrain_potholes", [])
	if holes.is_empty():
		return
	var vx := _vehicle.global_position.x
	var kmh := _vehicle.get_speed_kmh()
	for i in range(holes.size()):
		if _potholes_checked.has(i):
			continue
		var hd: Dictionary = holes[i]
		var x0 := float(hd.get("x_start", 0.0))
		var x1 := float(hd.get("x_end", x0 + 250.0))
		# Player entered pothole window -> track fastest speed through it once resolved
		if vx >= x0 and vx <= x1 and is_instance_valid(bridge_system) and bridge_system.is_above_bridge(_vehicle.global_position):
			_potholes_bridged[i] = true # The bridge carries the car over this part of the hole
		elif vx >= x0 and vx <= x1 and _vehicle.is_grounded:
			if kmh > 34.0:
				_potholes_checked[i] = true
				var pos := _get_bumper_contact(true)
				apply_damage(6.0, "OUCH! BRAKE AT BUMPS", 0.28, false, pos["hit"], pos["ground_y"], "front")
		elif vx > x1 + 40.0:
			_potholes_checked[i] = true
			if not _potholes_bridged.has(i):
				reward_skill_event(25, "SAFE & SMOOTH")

func _get_bumper_contact(prefer_front: bool) -> Dictionary:
	if not is_instance_valid(_vehicle):
		return {"hit": Vector2.INF, "ground_y": 0.0, "is_front": prefer_front}
	var local_pt := FRONT_BUMPER_LOCAL if prefer_front else REAR_BUMPER_LOCAL
	var wp := _vehicle.to_global(local_pt)
	var gy := wp.y + 8.0
	if is_instance_valid(_terrain) and _terrain.has_method("get_height_at"):
		gy = float(_terrain.call("get_height_at", wp.x))
	return {"hit": Vector2(wp.x, minf(wp.y, gy)), "ground_y": gy, "is_front": prefer_front}

func on_obstacle_clean_pass(base_coins: int, _title: String) -> int:
	if not _active or _wrecked:
		return base_coins
	_bump_streak()
	var bonus := base_coins * maxi(1, streak - 1)
	_show_callout("GREAT DODGE +%d (x%d)" % [base_coins + bonus, streak], Color(0.45, 0.96, 0.62, 1.0))
	return bonus

func on_hazard_impacted(_title: String) -> void:
	if not _active or _wrecked:
		return
	var pos := _get_bumper_contact(true)
	apply_damage(10.0, "OUCH! WATCH OUT", 0.40, true, pos["hit"], pos["ground_y"], "front")

func on_hard_landed(severity: float) -> void:
	if not _active or _wrecked or severity < 0.72:
		return
	var is_front := true
	if is_instance_valid(_vehicle) and is_instance_valid(_terrain) and _terrain.has_method("get_height_at"):
		var rs := _sample_road_state()
		var fw := _vehicle.to_global(FRONT_BUMPER_LOCAL)
		var rw := _vehicle.to_global(REAR_BUMPER_LOCAL)
		var fg := float(_terrain.call("get_height_at", fw.x))
		var rg := float(_terrain.call("get_height_at", rw.x))
		var front_pen := fw.y - fg
		var rear_pen := rw.y - rg
		var max_pen := maxf(front_pen, rear_pen)
		var rel_pitch: float = rs["rel_pitch"]
		var into_road_vel: float = rs["into_road_vel"]
		# Ignore normal downhill crest bounces aligned with the road slope
		if rel_pitch < 0.32 and max_pen < 4.0 and into_road_vel < 240.0:
			return
		is_front = front_pen >= rear_pen
	elif is_instance_valid(_vehicle):
		is_front = _vehicle.rotation >= -0.02
	var dmg := lerpf(4.0, 8.5, clampf((severity - 0.72) / 0.28, 0.0, 1.0))
	var do_hitstop := severity >= 0.92
	var pos := _get_bumper_contact(is_front)
	apply_damage(dmg, "BUMPY LANDING", severity * 0.34, do_hitstop, pos["hit"], pos["ground_y"], "front" if is_front else "rear")

func repair(amount: float = 10.0) -> void:
	if not _active or _wrecked or integrity >= MAX_INTEGRITY:
		return
	integrity = minf(MAX_INTEGRITY, integrity + amount)
	var label := "BIKE FIXED +%d%%" if _is_bike else "CAR FIXED +%d%%"
	_show_callout(label % int(round(amount)), Color(0.42, 0.96, 0.58, 1.0))
	_refresh_ui()

func revive(restore_amount: float = MAX_INTEGRITY, grace_s: float = 2.5) -> void:
	integrity = clampf(restore_amount, 25.0, MAX_INTEGRITY)
	_wrecked = false
	_active = true
	_hit_cooldown = maxf(grace_s, HIT_COOLDOWN_S)
	_fx_cooldown = 1.0
	_flip_loss_timer = 0.0
	_hit_chip_timer = 0.0
	_hp_flash_timer = 0.0
	_panel_shake_timer = 0.0
	_restore_time_scale()
	var label := "BIKE REVIVED!" if _is_bike else "CAR REVIVED!"
	_show_callout(label, Color(0.42, 0.96, 0.58, 1.0))
	_refresh_ui()

func on_clean_landed() -> void:
	if not _active or _wrecked:
		return
	reward_skill_event(20, "CLEAN LANDING")

func on_trick_performed(trick_name: String) -> void:
	if not _active or _wrecked:
		return
	reward_skill_event(35, trick_name.to_upper())

func refresh_streak_timer() -> void:
	if streak > 1:
		streak_timer = STREAK_DECAY_S

func reward_skill_event(base_coins: int, label: String) -> void:
	_bump_streak()
	var total := base_coins * streak
	bonus_coins_awarded.emit(total, label)
	_show_callout("%s +%d (x%d)" % [label, total, streak], Color(1.0, 0.86, 0.30, 1.0))

func _bump_streak() -> void:
	streak = mini(MAX_STREAK, streak + 1)
	max_streak_reached = maxi(max_streak_reached, streak)
	streak_timer = STREAK_DECAY_S

func apply_damage(
	amount: float,
	reason: String,
	trauma: float = 0.35,
	hitstop: bool = false,
	hit_world_pos: Vector2 = Vector2.INF,
	ground_y: float = 0.0,
	hit_side: String = "front"
) -> void:
	if not _active or _wrecked or _hit_cooldown > 0.0:
		return
	_hit_cooldown = HIT_COOLDOWN_S
	_fx_cooldown = FX_COOLDOWN_S
	var dmg := maxf(1.0, amount)
	integrity = maxf(0.0, integrity - dmg)

	var lost_streak := streak > 1
	streak = 1
	streak_timer = 0.0

	if is_instance_valid(_camera) and _camera.has_method("add_trauma"):
		_camera.add_trauma(trauma)
	if hitstop and is_inside_tree():
		_hitstop_timer = 0.048
		Engine.time_scale = 0.25

	var is_front := hit_side != "rear"
	if not _is_bike:
		var fx_pos := hit_world_pos
		var fx_gy := ground_y
		if fx_pos == Vector2.INF:
			var info := _get_bumper_contact(is_front)
			fx_pos = info["hit"]
			fx_gy = info["ground_y"]
		if fx_pos != Vector2.INF:
			var severity := clampf(dmg / 11.0, 0.45, 1.0)
			_spawn_bumper_debris(fx_pos, fx_gy, is_front, severity, true)

	# Trigger clear visual feedback right beside the CAR XX% bar (bumper chip & car icon are car-only)
	_hit_chip_timer = 2.45 if not _is_bike else 0.0
	_hp_flash_timer = 0.55
	_panel_shake_timer = 0.28
	# Immediately retire start guide on first real hit so screen focuses on the impact feedback
	if _guide_timer > 0.0:
		_guide_dismissed = true
		_guide_timer = 0.0
		if is_instance_valid(_guide_overlay):
			_guide_overlay.visible = false
	if not _is_bike and is_instance_valid(_hit_chip):
		var chip_title := "FRONT HIT -%d%%" % int(round(dmg)) if is_front else "REAR HIT -%d%%" % int(round(dmg))
		if "LANDING" in reason:
			chip_title = "BUMPY HIT -%d%%" % int(round(dmg))
		elif "WATCH OUT" in reason:
			chip_title = "CRASH HIT -%d%%" % int(round(dmg))
		_hit_chip.trigger(chip_title, "Slow down on hills!", is_front)
	if not _is_bike and is_instance_valid(_mini_car_icon):
		_mini_car_icon.flash_hit(is_front)

	if lost_streak:
		_show_callout("BONUS RESET!", Color(1.0, 0.58, 0.28, 1.0))
	elif _is_bike or _hit_chip == null:
		_show_callout("%s (-%d)" % [reason, int(round(dmg))], Color(1.0, 0.40, 0.30, 1.0))
	_refresh_ui()

	if integrity <= 0.0:
		_wrecked = true
		_active = false
		_restore_time_scale()
		chassis_wrecked.emit()

func _spawn_bumper_debris(
	world_pos: Vector2,
	ground_y: float,
	is_front: bool,
	severity: float,
	show_label: bool
) -> void:
	if not is_instance_valid(_vehicle):
		return
	var host := _vehicle.get_parent()
	if not is_instance_valid(host):
		return
	var fx := _BumperDebrisFX.new()
	fx.z_index = 45
	var veh_vx := _vehicle.linear_velocity.x if is_instance_valid(_vehicle) else 0.0
	host.add_child(fx)
	fx.setup(world_pos, ground_y, is_front, severity, veh_vx, show_label)

func _ensure_ui() -> void:
	if not is_instance_valid(_hud):
		return
	if is_instance_valid(_ui_root) and _ui_root.get_parent() == _hud:
		_ui_root.visible = true
	else:
		if is_instance_valid(_ui_root):
			_ui_root.queue_free()

		var root_ctl := Control.new()
		root_ctl.name = "ChallengeStatusWidget"
		root_ctl.offset_left = 18.0
		root_ctl.offset_top = 92.0
		root_ctl.offset_right = 430.0
		root_ctl.offset_bottom = 190.0
		root_ctl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_hud.add_child(root_ctl)
		_ui_root = root_ctl

		var panel := PanelContainer.new()
		panel.position = Vector2.ZERO
		panel.size = Vector2(220.0, 62.0)
		panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_hp_panel_sb = StyleBoxFlat.new()
		_hp_panel_sb.bg_color = Color(0.06, 0.08, 0.12, 0.88)
		_hp_panel_sb.set_border_width_all(2)
		_hp_panel_sb.border_color = Color(0.95, 0.72, 0.28, 0.78)
		_hp_panel_sb.set_corner_radius_all(10)
		_hp_panel_sb.content_margin_left = 10
		_hp_panel_sb.content_margin_right = 10
		_hp_panel_sb.content_margin_top = 6
		_hp_panel_sb.content_margin_bottom = 6
		panel.add_theme_stylebox_override("panel", _hp_panel_sb)
		root_ctl.add_child(panel)
		_hp_panel = panel

		var vb := VBoxContainer.new()
		vb.add_theme_constant_override("separation", 5)
		vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
		panel.add_child(vb)

		var top := HBoxContainer.new()
		top.add_theme_constant_override("separation", 6)
		top.mouse_filter = Control.MOUSE_FILTER_IGNORE
		vb.add_child(top)

		var car_icon := _MiniCarHealthIcon.new()
		car_icon.custom_minimum_size = Vector2(30, 16)
		car_icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		car_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		top.add_child(car_icon)
		_mini_car_icon = car_icon

		var hp_lbl := Label.new()
		hp_lbl.text = "♥ CAR 100%"
		hp_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		hp_lbl.add_theme_font_override("font", _get_bold_font())
		hp_lbl.add_theme_font_size_override("font_size", 12)
		hp_lbl.add_theme_color_override("font_color", Color(0.98, 0.98, 0.98, 1.0))
		top.add_child(hp_lbl)
		_hp_label = hp_lbl

		var st_lbl := Label.new()
		st_lbl.text = "x1"
		st_lbl.add_theme_font_override("font", _get_bold_font())
		st_lbl.add_theme_font_size_override("font_size", 12)
		st_lbl.add_theme_color_override("font_color", Color(1.0, 0.86, 0.28, 1.0))
		top.add_child(st_lbl)
		_streak_badge = st_lbl

		var hp_bar := ProgressBar.new()
		hp_bar.custom_minimum_size = Vector2(0, 12)
		hp_bar.show_percentage = false
		hp_bar.max_value = MAX_INTEGRITY
		hp_bar.value = MAX_INTEGRITY
		var hp_bg := StyleBoxFlat.new()
		hp_bg.bg_color = Color(0.14, 0.16, 0.20, 0.95)
		hp_bg.set_corner_radius_all(6)
		_hp_fill_sb = StyleBoxFlat.new()
		_hp_fill_sb.bg_color = Color(0.28, 0.86, 0.46, 1.0)
		_hp_fill_sb.set_corner_radius_all(6)
		hp_bar.add_theme_stylebox_override("background", hp_bg)
		hp_bar.add_theme_stylebox_override("fill", _hp_fill_sb)
		vb.add_child(hp_bar)
		_hp_bar = hp_bar

		var s_bar := ProgressBar.new()
		s_bar.custom_minimum_size = Vector2(0, 5)
		s_bar.show_percentage = false
		s_bar.max_value = STREAK_DECAY_S
		s_bar.value = 0.0
		var s_bg := StyleBoxFlat.new()
		s_bg.bg_color = Color(0.10, 0.12, 0.16, 0.65)
		s_bg.set_corner_radius_all(3)
		var s_fill := StyleBoxFlat.new()
		s_fill.bg_color = Color(0.98, 0.78, 0.22, 1.0)
		s_fill.set_corner_radius_all(3)
		s_bar.add_theme_stylebox_override("background", s_bg)
		s_bar.add_theme_stylebox_override("fill", s_fill)
		vb.add_child(s_bar)
		_streak_bar = s_bar

		# Adjacent bumper-hit identifier chip right beside CAR XX% bar
		var chip := _BumperHitChip.new()
		chip.name = "BumperHitChip"
		chip.position = Vector2(228.0, 2.0)
		chip.size = Vector2(188.0, 58.0)
		chip.mouse_filter = Control.MOUSE_FILTER_IGNORE
		chip.visible = false
		root_ctl.add_child(chip)
		_hit_chip = chip

		var callout := Label.new()
		callout.position = Vector2(0, 68)
		callout.size = Vector2(300, 24)
		callout.visible = false
		callout.add_theme_font_override("font", _get_bold_font())
		callout.add_theme_font_size_override("font_size", 13)
		callout.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.94))
		callout.add_theme_constant_override("shadow_offset_y", 1)
		root_ctl.add_child(callout)
		_callout_label = callout

	if not is_instance_valid(_guide_overlay) or _guide_overlay.get_parent() != _hud:
		if is_instance_valid(_guide_overlay):
			_guide_overlay.queue_free()
		var ov := _StartGuideOverlay.new()
		ov.name = "StartDriveAndBumperGuide"
		ov.set_anchors_preset(Control.PRESET_FULL_RECT)
		ov.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_hud.add_child(ov)
		_guide_overlay = ov

func _show_callout(text: String, color: Color) -> void:
	if not is_instance_valid(_callout_label):
		return
	if is_instance_valid(_callout_tween):
		_callout_tween.kill()
	_callout_label.text = text
	_callout_label.add_theme_color_override("font_color", color)
	_callout_label.visible = true
	_callout_label.modulate.a = 1.0
	_callout_label.position.y = 76.0
	if is_inside_tree():
		_callout_tween = create_tween()
		_callout_tween.parallel().tween_property(_callout_label, "position:y", 66.0, 0.20).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		_callout_tween.tween_interval(0.75)
		_callout_tween.tween_property(_callout_label, "modulate:a", 0.0, 0.28)
		_callout_tween.tween_callback(func():
			if is_instance_valid(_callout_label):
				_callout_label.visible = false
		)

func _refresh_ui() -> void:
	if not is_instance_valid(_ui_root):
		return
	var pct := get_integrity_pct()
	if is_instance_valid(_hp_label):
		_hp_label.text = ("♥ BIKE %d%%" if _is_bike else "♥ CAR %d%%") % pct
		if pct <= 35:
			var blink := 0.65 + 0.35 * sin(_pulse_time * 12.0)
			_hp_label.modulate = Color(1.0, 0.38, 0.30, blink)
		else:
			_hp_label.modulate = Color.WHITE
	if is_instance_valid(_hp_bar):
		_hp_bar.value = integrity
	if _hp_fill_sb != null:
		if pct <= 35:
			_hp_fill_sb.bg_color = Color(0.95, 0.24, 0.22, 1.0)
		elif pct <= 65:
			_hp_fill_sb.bg_color = Color(0.98, 0.72, 0.18, 1.0)
		else:
			_hp_fill_sb.bg_color = Color(0.28, 0.86, 0.46, 1.0)
	if is_instance_valid(_mini_car_icon):
		_mini_car_icon.visible = not _is_bike
		if not _is_bike:
			_mini_car_icon.integrity_ratio = clampf(integrity / MAX_INTEGRITY, 0.0, 1.0)
			_mini_car_icon.queue_redraw()
	if _hp_panel_sb != null:
		if _hp_flash_timer > 0.0:
			var f := clampf(_hp_flash_timer / 0.55, 0.0, 1.0)
			_hp_panel_sb.border_color = Color(0.95, 0.72, 0.28, 0.78).lerp(Color(1.0, 0.22, 0.18, 1.0), f)
			_hp_panel_sb.bg_color = Color(0.06, 0.08, 0.12, 0.88).lerp(Color(0.28, 0.05, 0.05, 0.94), f * 0.8)
		else:
			_hp_panel_sb.border_color = Color(0.95, 0.72, 0.28, 0.78) if pct > 35 else Color(1.0, 0.30, 0.24, 0.90)
			_hp_panel_sb.bg_color = Color(0.06, 0.08, 0.12, 0.88)
	if is_instance_valid(_hp_panel):
		if _panel_shake_timer > 0.0:
			var amp := (_panel_shake_timer / 0.28) * 5.0
			_hp_panel.position.x = sin(_pulse_time * 58.0) * amp
		else:
			_hp_panel.position.x = 0.0
	if is_instance_valid(_hit_chip):
		_hit_chip.visible = _hit_chip_timer > 0.0
		if _hit_chip.visible:
			_hit_chip.modulate.a = clampf(_hit_chip_timer / 0.45, 0.0, 1.0)
			_hit_chip.queue_redraw()
	if is_instance_valid(_streak_badge):
		_streak_badge.text = "x%d" % streak
		_streak_badge.modulate = Color(1.0, 0.88, 0.32, 1.0) if streak > 1 else Color(0.70, 0.76, 0.82, 0.70)
	if is_instance_valid(_streak_bar):
		_streak_bar.value = streak_timer if streak > 1 else 0.0

func _update_guide_overlay(delta: float, session_distance_m: float) -> void:
	if not is_instance_valid(_guide_overlay):
		return
	if session_distance_m >= START_GUIDE_DISMISS_M and not _guide_dismissed:
		_guide_dismissed = true
		_guide_timer = minf(_guide_timer, START_GUIDE_FADE_S)

	if _guide_timer <= 0.0:
		_guide_overlay.visible = false
		return

	_guide_timer = maxf(0.0, _guide_timer - delta)
	var fade_in := clampf(_route_time_s / 0.30, 0.0, 1.0)
	var fade_out := clampf(_guide_timer / START_GUIDE_FADE_S, 0.0, 1.0)
	var alpha := minf(fade_in, fade_out)

	_guide_overlay.visible = alpha > 0.01
	_guide_overlay.guide_alpha = alpha
	_guide_overlay.anim_time = _pulse_time
	_guide_overlay.hud_ref = _hud
	_guide_overlay.vehicle_ref = _vehicle
	_guide_overlay.front_bumper_local = FRONT_BUMPER_LOCAL
	_guide_overlay.show_bumper_guide = not _is_bike
	_guide_overlay.queue_redraw()


## Lightweight inline mini car side-silhouette icon next to CAR XX% HP bar
class _MiniCarHealthIcon:
	extends Control

	var integrity_ratio: float = 1.0
	var _flash_t: float = 0.0
	var _flash_front: bool = true

	func flash_hit(is_front: bool) -> void:
		_flash_t = 0.9
		_flash_front = is_front
		queue_redraw()

	func _process(delta: float) -> void:
		if _flash_t > 0.0:
			_flash_t = maxf(0.0, _flash_t - delta)
			queue_redraw()

	func _draw() -> void:
		var body_col := Color(0.88, 0.22, 0.18, 1.0)
		var bumper_col := Color(0.96, 0.76, 0.20, 1.0)
		if integrity_ratio <= 0.35:
			body_col = Color(0.95, 0.28, 0.24, 1.0)
		# Tiny car body
		draw_rect(Rect2(4, 6, 21, 7), body_col, true)
		draw_colored_polygon(PackedVector2Array([
			Vector2(7, 6), Vector2(11, 2), Vector2(19, 2), Vector2(23, 6)
		]), body_col)
		draw_rect(Rect2(11, 3, 7, 3), Color(0.82, 0.92, 1.0, 0.85), true)
		# Wheels
		draw_circle(Vector2(9, 13.5), 2.8, Color(0.14, 0.16, 0.20, 1.0))
		draw_circle(Vector2(20, 13.5), 2.8, Color(0.14, 0.16, 0.20, 1.0))
		draw_circle(Vector2(9, 13.5), 1.2, Color(0.94, 0.78, 0.28, 1.0))
		draw_circle(Vector2(20, 13.5), 1.2, Color(0.94, 0.78, 0.28, 1.0))
		# Bumpers (flashing red when struck)
		var rear_col := Color(1.0, 0.20, 0.16, 1.0) if (_flash_t > 0.0 and not _flash_front) else bumper_col
		var front_col := Color(1.0, 0.20, 0.16, 1.0) if (_flash_t > 0.0 and _flash_front) else bumper_col
		draw_rect(Rect2(1, 9, 3.5, 4), rear_col, true)
		draw_rect(Rect2(24.5, 9, 3.5, 4), front_col, true)
		if _flash_t > 0.0:
			var bx := 26.5 if _flash_front else 2.5
			var pulse := 3.5 + (1.0 - fmod(_flash_t * 4.0, 1.0)) * 3.5
			draw_arc(Vector2(bx, 11.0), pulse, 0.0, TAU, 14, Color(1.0, 0.34, 0.20, clampf(_flash_t, 0.0, 1.0)), 1.6)


## Alert chip directly beside the CAR XX% bar showing WHICH bumper hit & why HP dropped
class _BumperHitChip:
	extends Control

	var title_text: String = "FRONT HIT -8%"
	var sub_text: String = "Slow down on hills!"
	var is_front: bool = true
	var _pop_t: float = 0.0
	var _pulse: float = 0.0

	func trigger(t_text: String, s_text: String, front: bool) -> void:
		title_text = t_text
		sub_text = s_text
		is_front = front
		_pop_t = 0.26
		_pulse = 0.0
		visible = true
		pivot_offset = Vector2(0.0, size.y * 0.5)
		scale = Vector2(0.84, 0.84)
		if is_inside_tree():
			var tw := create_tween()
			tw.tween_property(self, "scale", Vector2.ONE, 0.24).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		else:
			scale = Vector2.ONE
		queue_redraw()

	func _process(delta: float) -> void:
		if visible:
			_pulse += delta
			if _pop_t > 0.0:
				_pop_t = maxf(0.0, _pop_t - delta)
			queue_redraw()

	func _draw() -> void:
		var w := size.x
		var h := size.y
		var rect := Rect2(0, 0, w, h)
		var bg := StyleBoxFlat.new()
		bg.bg_color = Color(0.16, 0.04, 0.05, 0.94)
		bg.set_border_width_all(2)
		bg.border_color = Color(1.0, 0.34, 0.22, 0.98)
		bg.set_corner_radius_all(10)
		bg.shadow_color = Color(0, 0, 0, 0.45)
		bg.shadow_size = 5
		bg.shadow_offset = Vector2(0, 2)
		draw_style_box(bg, rect)

		# Left icon well: mini car + flashing bumper burst + tiny falling bolt
		var cx := 29.0
		var cy := h * 0.5
		draw_circle(Vector2(cx, cy), 19.0, Color(0.28, 0.08, 0.08, 0.95))
		draw_arc(Vector2(cx, cy), 19.0, 0.0, TAU, 24, Color(1.0, 0.48, 0.24, 0.72), 1.4)

		# Mini car body centered in badge
		draw_rect(Rect2(cx - 12, cy - 2, 22, 7), Color(0.88, 0.20, 0.16, 1.0), true)
		draw_colored_polygon(PackedVector2Array([
			Vector2(cx - 9, cy - 2), Vector2(cx - 5, cy - 7),
			Vector2(cx + 4, cy - 7), Vector2(cx + 8, cy - 2)
		]), Color(0.88, 0.20, 0.16, 1.0))
		draw_rect(Rect2(cx - 4, cy - 6, 7, 3), Color(0.86, 0.95, 1.0, 0.85), true)
		draw_circle(Vector2(cx - 7, cy + 6), 3.0, Color(0.14, 0.15, 0.18, 1.0))
		draw_circle(Vector2(cx + 5, cy + 6), 3.0, Color(0.14, 0.15, 0.18, 1.0))
		# Bumpers
		draw_rect(Rect2(cx - 15, cy + 1, 3.8, 4.0), Color(0.95, 0.76, 0.20, 1.0) if is_front else Color(1.0, 0.22, 0.16, 1.0), true)
		draw_rect(Rect2(cx + 9.5, cy + 1, 3.8, 4.0), Color(1.0, 0.22, 0.16, 1.0) if is_front else Color(0.95, 0.76, 0.20, 1.0), true)

		# Flashing impact starburst + tiny bolt icon on hit bumper
		var hx := cx + 13.0 if is_front else cx - 14.5
		var hy := cy + 3.0
		var ring_r := 4.5 + 3.5 * absf(sin(_pulse * 9.0))
		draw_arc(Vector2(hx, hy), ring_r, 0.0, TAU, 16, Color(1.0, 0.78, 0.24, 0.95), 1.8)
		for a_i in range(4):
			var ang := float(a_i) * 1.57 + 0.78
			draw_line(
				Vector2(hx, hy) + Vector2.from_angle(ang) * 3.0,
				Vector2(hx, hy) + Vector2.from_angle(ang) * 7.5,
				Color(1.0, 0.88, 0.34, 1.0), 1.5
			)
		# Tiny falling screw/bolt dot
		var bolt_y := cy + 10.0 + fmod(_pulse * 14.0, 6.0)
		draw_line(Vector2(hx + (2.0 if is_front else -2.0), bolt_y), Vector2(hx + (4.5 if is_front else -4.5), bolt_y + 2.0), Color(0.84, 0.90, 0.96, 0.95), 2.0)

		var fb: Font = FONT_BOLD if FONT_BOLD != null else ThemeDB.fallback_font
		var fr: Font = FONT_REG if FONT_REG != null else ThemeDB.fallback_font
		draw_string(fb, Vector2(56, 25), title_text, HORIZONTAL_ALIGNMENT_LEFT, w - 62.0, 13, Color(1.0, 0.88, 0.34, 1.0))
		draw_string(fr, Vector2(56, 43), sub_text, HORIZONTAL_ALIGNMENT_LEFT, w - 62.0, 11, Color(1.0, 0.94, 0.90, 0.92))


## World-space falling screws, bolts, nuts, bumper/trim shards, sparks, ring & mini-callout
class _BumperDebrisFX:
	extends Node2D

	const GRAVITY: float = 780.0
	const MAX_LIFE: float = 1.45

	var _elapsed: float = 0.0
	var _ground_y: float = 0.0
	var _origin: Vector2 = Vector2.ZERO
	var _show_label: bool = true
	var _label_text: String = "BUMPER HIT!"
	var _parts: Array[Dictionary] = []
	var _sparks: Array[Dictionary] = []
	var _rng := RandomNumberGenerator.new()

	func setup(world_pos: Vector2, ground_y: float, is_front: bool, severity: float, veh_vx: float, show_label: bool) -> void:
		_origin = world_pos
		_ground_y = ground_y
		_show_label = show_label
		_label_text = "FRONT BUMPER!" if is_front else "REAR BUMPER!"
		_rng.randomize()

		var dir_x := 1.0 if is_front else -1.0
		var base_vx := clampf(veh_vx * 0.16, -60.0, 90.0)

		# Screws, bolts, hex nuts & small red/gold bumper parts fanning outward clearly
		var part_count := int(round(lerpf(6.0, 10.0, severity)))
		for i in range(part_count):
			var kind := "screw"
			if i == 0:
				kind = "gold_chip"
			elif i == 1 and severity >= 0.55:
				kind = "red_shard"
			elif i % 3 == 0:
				kind = "nut"
			var fan := lerpf(-0.65, 1.25, float(i) / maxf(1.0, float(part_count - 1)))
			var launch_vx := base_vx + (dir_x * fan * _rng.randf_range(95.0, 185.0))
			var launch_vy := -_rng.randf_range(210.0, 385.0) * lerpf(0.80, 1.15, severity)
			_parts.append({
				"kind": kind,
				"pos": world_pos + Vector2(_rng.randf_range(-6.0, 6.0), _rng.randf_range(-5.0, 0.0)),
				"vel": Vector2(launch_vx, launch_vy),
				"rot": _rng.randf_range(0.0, TAU),
				"ang_vel": _rng.randf_range(-13.0, 13.0),
				"scale": _rng.randf_range(1.18, 1.55),
				"life": _rng.randf_range(1.05, MAX_LIFE),
				"bounced": false,
			})

		# Bright orange-yellow metallic impact sparks
		var spark_count := int(round(lerpf(9.0, 16.0, severity)))
		for _s in range(spark_count):
			var ang := _rng.randf_range(-PI * 0.92, -PI * 0.08)
			var spd := _rng.randf_range(150.0, 360.0) * lerpf(0.75, 1.15, severity)
			_sparks.append({
				"pos": world_pos + Vector2(_rng.randf_range(-4.0, 4.0), -1.0),
				"vel": Vector2(cos(ang) * spd + base_vx * 0.45 + dir_x * 35.0, sin(ang) * spd),
				"life": _rng.randf_range(0.24, 0.52),
				"max_life": 0.52,
			})
		queue_redraw()

	func _process(delta: float) -> void:
		_elapsed += delta
		if _elapsed >= MAX_LIFE:
			queue_free()
			return

		for p in _parts:
			var vel: Vector2 = p["vel"]
			vel.y += GRAVITY * delta
			var pos: Vector2 = p["pos"] + vel * delta
			if pos.y > _ground_y - 2.0 and vel.y > 0.0:
				pos.y = _ground_y - 2.0
				if not bool(p["bounced"]):
					vel.y = -vel.y * 0.36
					vel.x *= 0.62
					p["ang_vel"] = float(p["ang_vel"]) * 0.55
					p["bounced"] = true
				else:
					vel.y = 0.0
					vel.x *= 0.80
					p["ang_vel"] = float(p["ang_vel"]) * 0.72
			p["pos"] = pos
			p["vel"] = vel
			p["rot"] = float(p["rot"]) + float(p["ang_vel"]) * delta

		for sp in _sparks:
			var svel: Vector2 = sp["vel"]
			svel.y += GRAVITY * 0.48 * delta
			sp["pos"] = Vector2(sp["pos"]) + svel * delta
			sp["vel"] = svel

		queue_redraw()

	func _draw() -> void:
		# 1. Expanding red-gold impact shockwave ring + starburst at contact point
		if _elapsed < 0.32:
			var t := _elapsed / 0.32
			var rad := lerpf(6.0, 38.0, 1.0 - pow(1.0 - t, 3.0))
			var ring_a := 1.0 - t
			draw_arc(_origin, rad, 0.0, TAU, 24, Color(1.0, 0.36, 0.16, ring_a * 0.92), lerpf(4.0, 1.2, t))
			draw_circle(_origin, lerpf(11.0, 2.0, t), Color(1.0, 0.92, 0.48, ring_a * 0.80))
			for k in range(6):
				var ang := float(k) * (TAU / 6.0) + 0.3
				draw_line(
					_origin + Vector2.from_angle(ang) * (rad * 0.35),
					_origin + Vector2.from_angle(ang) * (rad * 1.15),
					Color(1.0, 0.85, 0.28, ring_a), 2.2
				)

		# 2. Bright metallic spark streaks
		for sp in _sparks:
			var slife: float = sp["life"]
			if _elapsed > slife:
				continue
			var a := clampf(1.0 - (_elapsed / slife), 0.0, 1.0)
			var pos: Vector2 = sp["pos"]
			var vel: Vector2 = sp["vel"]
			var tail := pos - vel.normalized() * clampf(vel.length() * 0.048, 5.0, 18.0)
			draw_line(tail, pos, Color(1.0, 0.62, 0.12, a * 0.9), 2.6)
			draw_line(tail.lerp(pos, 0.45), pos, Color(1.0, 0.96, 0.68, a), 1.4)

		# 3. Falling screws, bolts, hex nuts & car bumper parts
		for p in _parts:
			var plife: float = p["life"]
			if _elapsed > plife:
				continue
			var a := clampf((plife - _elapsed) / 0.38, 0.0, 1.0)
			var pos: Vector2 = p["pos"]
			var rot: float = p["rot"]
			var sc: float = p["scale"]
			var kind: String = p["kind"]

			draw_set_transform(pos, rot, Vector2(sc, sc))
			match kind:
				"screw":
					# Threaded silver screw/bolt with dark outline and slotted head
					draw_rect(Rect2(-6.0, -2.1, 10.5, 4.2), Color(0.14, 0.16, 0.20, a), true)
					draw_rect(Rect2(-5.2, -1.5, 9.2, 3.0), Color(0.84, 0.88, 0.94, a), true)
					# Thread grooves
					for tx in [-3.5, -1.3, 0.9, 2.8]:
						draw_line(Vector2(tx, -1.6), Vector2(tx, 1.6), Color(0.32, 0.36, 0.44, a), 1.0)
					# Bolt/screw head
					draw_rect(Rect2(3.6, -4.0, 3.8, 8.0), Color(0.14, 0.16, 0.20, a), true)
					draw_rect(Rect2(4.2, -3.2, 2.6, 6.4), Color(0.95, 0.97, 1.0, a), true)
					draw_line(Vector2(5.2, -2.4), Vector2(5.2, 2.4), Color(0.20, 0.24, 0.30, a), 1.0)
				"nut":
					# Hex brass/steel nut with hole
					var hex := PackedVector2Array([
						Vector2(-4.5, 0), Vector2(-2.2, -4.0), Vector2(2.2, -4.0),
						Vector2(4.5, 0), Vector2(2.2, 4.0), Vector2(-2.2, 4.0)
					])
					draw_colored_polygon(hex, Color(0.76, 0.82, 0.90, a))
					draw_polyline(PackedVector2Array([hex[0], hex[1], hex[2], hex[3], hex[4], hex[5], hex[0]]), Color(0.16, 0.18, 0.22, a), 1.2)
					draw_circle(Vector2.ZERO, 1.7, Color(0.14, 0.16, 0.20, a))
				"gold_chip":
					# Curved golden chrome bumper chunk
					var chip := PackedVector2Array([
						Vector2(-7.5, -3.0), Vector2(6.5, -4.0), Vector2(8.0, 1.5),
						Vector2(2.5, 4.2), Vector2(-6.8, 2.5)
					])
					draw_colored_polygon(chip, Color(0.96, 0.72, 0.16, a))
					draw_polyline(PackedVector2Array([chip[0], chip[1], chip[2], chip[3], chip[4], chip[0]]), Color(0.24, 0.14, 0.04, a), 1.2)
					draw_line(Vector2(-4.5, -1.6), Vector2(4.5, -2.2), Color(1.0, 0.96, 0.68, a), 1.3)
				"red_shard":
					# Painted red car body trim shard
					var shard := PackedVector2Array([
						Vector2(-8.0, -3.5), Vector2(7.0, -2.0), Vector2(5.0, 4.0), Vector2(-6.0, 3.0)
					])
					draw_colored_polygon(shard, Color(0.84, 0.16, 0.14, a))
					draw_polyline(PackedVector2Array([shard[0], shard[1], shard[2], shard[3], shard[0]]), Color(0.20, 0.04, 0.04, a), 1.2)
					draw_line(Vector2(-5.5, -1.6), Vector2(4.5, -0.8), Color(1.0, 0.56, 0.48, a), 1.1)
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

		# 4. Crisp rising floating world callout pill clearly above the bumper impact
		if _show_label and _elapsed < 1.05:
			var lt := _elapsed / 1.05
			var la := clampf(1.0 - maxf(0.0, (lt - 0.58) / 0.42), 0.0, 1.0)
			var ly := _origin.y - 76.0 - lt * 38.0
			var fb: Font = FONT_BOLD if FONT_BOLD != null else ThemeDB.fallback_font
			var pill := Rect2(_origin.x - 62.0, ly - 15.0, 124.0, 22.0)
			var sb := StyleBoxFlat.new()
			sb.bg_color = Color(0.18, 0.04, 0.04, la * 0.90)
			sb.set_border_width_all(1)
			sb.border_color = Color(1.0, 0.42, 0.22, la * 0.95)
			sb.set_corner_radius_all(6)
			draw_style_box(sb, pill)
			draw_string(fb, Vector2(pill.position.x, ly + 1.0), _label_text, HORIZONTAL_ALIGNMENT_CENTER, pill.size.x, 12, Color(1.0, 0.88, 0.30, la))


## Non-blocking start-of-route arrow guide pointing at Brake, Gas, and the car's bumper
class _StartGuideOverlay:
	extends Control

	var guide_alpha: float = 1.0
	var anim_time: float = 0.0
	var hud_ref: Node = null
	var vehicle_ref: Node2D = null
	var front_bumper_local := Vector2(74.0, 17.0)
	var show_bumper_guide: bool = true

	func _draw() -> void:
		if guide_alpha <= 0.01:
			return
		var vp_size := get_viewport_rect().size
		if vp_size.x < 100.0 or vp_size.y < 100.0:
			return

		var a := guide_alpha
		var bob := sin(anim_time * 5.2) * 5.5
		var fb: Font = FONT_BOLD if FONT_BOLD != null else ThemeDB.fallback_font

		# 1. BRAKE pedal arrow pointer (resolved live from BrakeButton)
		var brake_tip := Vector2(90.0, vp_size.y - 168.0)
		if is_instance_valid(hud_ref) and hud_ref.get("brake_button") != null:
			var bb: Node2D = hud_ref.get("brake_button")
			if is_instance_valid(bb):
				brake_tip = Vector2(bb.position.x + 60.0, bb.position.y - 24.0)
		var brake_pill := Rect2(maxf(14.0, brake_tip.x - 68.0), brake_tip.y - 64.0 + bob, 138.0, 32.0)
		_draw_pill(brake_pill, Color(0.08, 0.11, 0.16, 0.90 * a), Color(1.0, 0.56, 0.24, 0.95 * a))
		draw_string(fb, Vector2(brake_pill.position.x, brake_pill.position.y + 21.0), "BRAKE · GO SLOW", HORIZONTAL_ALIGNMENT_CENTER, brake_pill.size.x, 12, Color(1.0, 0.92, 0.78, a))
		_draw_arrow(Vector2(brake_tip.x, brake_pill.end.y + 2.0), Vector2(brake_tip.x, brake_tip.y + bob * 0.45), Color(1.0, 0.56, 0.24, a), 3.6)

		# 2. GAS pedal arrow pointer (resolved live from GasButton)
		var gas_tip := Vector2(vp_size.x - 91.0, vp_size.y - 168.0)
		if is_instance_valid(hud_ref) and hud_ref.get("gas_button") != null:
			var gb: Node2D = hud_ref.get("gas_button")
			if is_instance_valid(gb):
				gas_tip = Vector2(gb.position.x + 60.0, gb.position.y - 24.0)
		var gas_pill := Rect2(minf(vp_size.x - 144.0, gas_tip.x - 65.0), gas_tip.y - 64.0 + bob, 130.0, 32.0)
		_draw_pill(gas_pill, Color(0.08, 0.11, 0.16, 0.90 * a), Color(0.32, 0.92, 0.52, 0.95 * a))
		draw_string(fb, Vector2(gas_pill.position.x, gas_pill.position.y + 21.0), "GAS · DRIVE", HORIZONTAL_ALIGNMENT_CENTER, gas_pill.size.x, 12, Color(0.86, 1.0, 0.90, a))
		_draw_arrow(Vector2(gas_tip.x, gas_pill.end.y + 2.0), Vector2(gas_tip.x, gas_tip.y + bob * 0.45), Color(0.32, 0.92, 0.52, a), 3.6)

		# 3. Live CAR BUMPER warning ring & arrow pointer (cars only — bikes have no bumper)
		if show_bumper_guide and is_instance_valid(vehicle_ref):
			var vp := get_viewport()
			var bumper_world := vehicle_ref.to_global(front_bumper_local)
			var bumper_scr := vp.get_canvas_transform() * bumper_world
			# Keep strictly inside visible safe viewport area
			if bumper_scr.x > 60.0 and bumper_scr.x < vp_size.x - 60.0 and bumper_scr.y > 110.0 and bumper_scr.y < vp_size.y - 90.0:
				# Pulsing target ring directly around the golden front bumper
				var ring_r := 17.0 + sin(anim_time * 7.5) * 3.5
				draw_circle(bumper_scr, ring_r + 3.0, Color(1.0, 0.24, 0.16, 0.16 * a))
				draw_arc(bumper_scr, ring_r, 0.0, TAU, 24, Color(1.0, 0.34, 0.20, 0.96 * a), 2.8)
				draw_arc(bumper_scr, ring_r + 5.0, anim_time * 2.4, anim_time * 2.4 + PI * 0.65, 14, Color(1.0, 0.86, 0.28, 0.88 * a), 2.0)

				# Warning callout pill clear of TopBar & ChallengeStatusWidget
				var pill_w := 248.0
				var pill_h := 46.0
				var px := clampf(bumper_scr.x + 28.0, 260.0, vp_size.x - pill_w - 22.0)
				var py := clampf(bumper_scr.y - 118.0 + bob, 162.0, vp_size.y - 250.0)
				var b_pill := Rect2(px, py, pill_w, pill_h)
				_draw_pill(b_pill, Color(0.18, 0.05, 0.05, 0.93 * a), Color(1.0, 0.36, 0.22, 0.98 * a))

				# Tiny warning triangle badge inside pill
				var tx := px + 22.0
				var ty := py + 23.0
				draw_colored_polygon(PackedVector2Array([
					Vector2(tx, ty - 11.0), Vector2(tx + 12.0, ty + 10.0), Vector2(tx - 12.0, ty + 10.0)
				]), Color(1.0, 0.78, 0.16, a))
				draw_string(fb, Vector2(tx - 6.0, ty + 7.5), "!", HORIZONTAL_ALIGNMENT_CENTER, 12.0, 14, Color(0.16, 0.05, 0.02, a))

				var fr: Font = FONT_REG if FONT_REG != null else ThemeDB.fallback_font
				draw_string(fb, Vector2(px + 40.0, py + 20.0), "PROTECT BUMPER!", HORIZONTAL_ALIGNMENT_LEFT, pill_w - 48.0, 13, Color(1.0, 0.88, 0.32, a))
				draw_string(fr, Vector2(px + 40.0, py + 37.0), "Go slow on ups & downs!", HORIZONTAL_ALIGNMENT_LEFT, pill_w - 48.0, 11, Color(1.0, 0.94, 0.90, 0.95 * a))

				# Bold arrow from pill corner straight toward the bumper ring
				var arrow_start := Vector2(px + 26.0, py + pill_h + 2.0)
				var dir := (bumper_scr - arrow_start).normalized()
				var arrow_end := bumper_scr - dir * (ring_r + 6.0)
				_draw_arrow(arrow_start, arrow_end, Color(1.0, 0.34, 0.20, a), 4.0)

	func _draw_pill(rect: Rect2, bg_col: Color, border_col: Color) -> void:
		var sb := StyleBoxFlat.new()
		sb.bg_color = bg_col
		sb.set_border_width_all(2)
		sb.border_color = border_col
		sb.set_corner_radius_all(10)
		sb.shadow_color = Color(0, 0, 0, bg_col.a * 0.50)
		sb.shadow_size = 5
		sb.shadow_offset = Vector2(0, 2)
		draw_style_box(sb, rect)

	func _draw_arrow(from_pt: Vector2, to_pt: Vector2, col: Color, width: float) -> void:
		if from_pt.distance_to(to_pt) < 8.0:
			return
		var dir := (to_pt - from_pt).normalized()
		var perp := Vector2(-dir.y, dir.x)
		var head_len := 12.0
		var head_w := 8.5
		var shaft_end := to_pt - dir * (head_len * 0.65)
		# Dark outline for high readability against bright skies & dark roads
		var outline := Color(0.05, 0.04, 0.04, col.a * 0.85)
		draw_line(from_pt, shaft_end, outline, width + 3.0)
		draw_colored_polygon(PackedVector2Array([
			to_pt + dir * 2.0,
			to_pt - dir * (head_len + 1.0) + perp * (head_w + 2.0),
			to_pt - dir * (head_len + 1.0) - perp * (head_w + 2.0),
		]), outline)
		# Main arrow body
		draw_line(from_pt, shaft_end, col, width)
		draw_colored_polygon(PackedVector2Array([
			to_pt,
			to_pt - dir * head_len + perp * head_w,
			to_pt - dir * head_len - perp * head_w,
		]), col)
