class_name VehicleDriverMotion
extends Node2D

## VehicleDriverMotion: Original Hill Climb Racing-inspired articulated secondary physics
## and runtime texture decomposition for car drivers and motorcycle riders.
##
## Visual-only: never adds physics bodies, collision shapes, raycasts, or forces to the vehicle.

const SUBSTEP_THRESHOLD := 0.018

## Per-texture runtime split cache keyed by texture RID/path -> {base, torso, head, torso_pivot, neck_pivot}
static var _runtime_split_cache: Dictionary = {}

var _vehicle: Node = null
var _base_sprite: Sprite2D = null
var _torso_sprite: Sprite2D = null
var _head_sprite: Sprite2D = null
var _torso_pivot: Node2D = null
var _head_pivot: Node2D = null

var _torso_rest_pos: Vector2 = Vector2.ZERO
var _torso_rest_rot_deg: float = 0.0
var _head_rest_pos: Vector2 = Vector2.ZERO
var _head_rest_rot_deg: float = 0.0

var _profile: Dictionary = {}
var _sprite_scale: float = 1.0

# Independent 2-DOF rotational + 2D neck compression spring state
var _torso_deg: float = 0.0
var _torso_vel: float = 0.0
var _head_deg: float = 0.0
var _head_vel: float = 0.0
var _neck_off: Vector2 = Vector2.ZERO
var _neck_vel: Vector2 = Vector2.ZERO

# Velocity history for physics-step acceleration & bump estimation
var _has_prev_sample: bool = false
var _prev_local_vel: Vector2 = Vector2.ZERO
var _prev_world_vel: Vector2 = Vector2.ZERO
var _prev_ang_vel: float = 0.0
var _filt_accel: Vector2 = Vector2.ZERO
var _filt_ang_vel: float = 0.0
var _filt_ang_accel: float = 0.0
var _was_grounded: bool = true

var _bump_cooldown: float = 0.0
var _landing_guard_timer: float = 0.0
var _enabled: bool = true
var _melt_suspended: bool = false
var _last_synced_char_mat: Material = null

## Separates a composite driver/rider Texture2D in memory into 3 aligned ImageTextures
## (`base`, `torso`, `head`) plus native pivot offsets relative to texture center.
static func get_runtime_parts(src_tex: Texture2D, is_bike: bool) -> Dictionary:
	var key := "%s|%s" % [src_tex.resource_path if src_tex.resource_path != "" else str(src_tex.get_rid()), "bike" if is_bike else "car"]
	if _runtime_split_cache.has(key):
		return _runtime_split_cache[key]

	var src_img: Image = src_tex.get_image()
	if src_img == null or src_img.is_empty():
		return {}
	if src_img.is_compressed():
		src_img.decompress()
	if src_img.get_format() != Image.FORMAT_RGBA8:
		src_img.convert(Image.FORMAT_RGBA8)

	var result: Dictionary = _split_moto_image(src_img) if is_bike else _split_cabin_image(src_img)
	_runtime_split_cache[key] = result
	return result

static func _make_tex(img: Image) -> ImageTexture:
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)

static func _cabin_head_seam(x: float) -> float:
	if x <= 54.0:
		return 188.0
	elif x <= 122.0:
		return 188.0 + ((x - 54.0) / 68.0) * 22.0
	return 212.0

static func _cabin_cuff_x(y: float) -> float:
	var t := clampf((y - 255.0) / 72.0, 0.0, 1.0)
	return 212.0 - t * 20.0

static func _split_cabin_image(src: Image) -> Dictionary:
	var w := src.get_width()
	var h := src.get_height()
	var base := Image.create(w, h, false, Image.FORMAT_RGBA8)
	var torso := Image.create(w, h, false, Image.FORMAT_RGBA8)
	var head := Image.create(w, h, false, Image.FORMAT_RGBA8)
	var skin_neck := Color(235.0 / 255.0, 135.0 / 255.0, 73.0 / 255.0, 1.0)
	var outline_ink := Color(28.0 / 255.0, 22.0 / 255.0, 18.0 / 255.0, 1.0)

	for y in h:
		var yf := float(y)
		var cx := _cabin_cuff_x(yf)
		for x in w:
			var c := src.get_pixel(x, y)
			if c.a <= 0.004:
				continue
			var xf := float(x)
			var hc := _cabin_head_seam(xf)
			var is_white_collar := (c.r > 0.76 and c.g > 0.70 and c.b > 0.60 and yf > hc - 8.0)

			# 1. Head layer (hair, face, neck above collar border)
			if xf <= 205.0 and yf <= hc + 1.0 and not is_white_collar:
				var fade := 1.0 if yf <= hc else clampf(1.0 - (yf - hc), 0.0, 1.0)
				head.set_pixel(x, y, Color(c.r, c.g, c.b, c.a * fade))

			# 2. Anchored Base (forearms + hands + steering wheel + lower lap edge + cuff tuck under-fill)
			var in_wheel_upper := xf >= 270.0
			var in_forearm := (yf >= 248.0 and xf >= cx + 2.0)
			var in_lap := (yf >= 340.0 and xf >= 115.0)
			if in_wheel_upper or in_forearm or in_lap:
				base.set_pixel(x, y, c)
			elif yf >= 264.0 and yf <= 318.0 and xf >= cx - 18.0 and xf < cx + 2.0 and c.a > 0.62:
				var sx := clampi(int(cx + 12.0), 0, w - 1)
				var arm_c := src.get_pixel(sx, y)
				if arm_c.a > 0.7:
					base.set_pixel(x, y, Color(arm_c.r, arm_c.g, arm_c.b, 1.0))

			# 3. Articulated Upper Torso (shirt, collar, shoulders, sleeve roll cuff)
			var tc := hc + 2.5
			if xf <= cx + 8.0 and yf >= tc:
				if not (xf > 205.0 and yf < 252.0):
					var fade_x := 1.0
					if xf > cx + 4.0:
						fade_x = clampf(1.0 - (xf - (cx + 4.0)) / 4.0, 0.0, 1.0)
					torso.set_pixel(x, y, Color(c.r, c.g, c.b, c.a * fade_x))

	# Hidden neck plug on torso behind head so large forward/back tilts and compression show zero gap
	for y in range(170, 220):
		var t_y := float(y - 170) / 50.0
		var half_w := 28.0 * (0.72 + 0.28 * sin(minf(1.0, t_y) * PI * 0.5))
		for x in range(int(94.0 - half_w - 3.0), int(94.0 + half_w + 4.0)):
			if x < 0 or x >= w:
				continue
			if src.get_pixel(x, y).a < 0.55:
				continue
			var tc := _cabin_head_seam(float(x)) + 2.5
			if float(y) >= tc and torso.get_pixel(x, y).a > 0.78:
				continue
			var dx := absf(float(x) - 94.0)
			if dx > half_w + 2.0:
				continue
			var cap_a := 1.0 if y >= 174 else clampf(float(y - 169) / 5.0, 0.0, 1.0)
			var col := outline_ink if dx > half_w - 2.2 else skin_neck
			if dx > half_w:
				cap_a *= clampf(1.0 - (dx - half_w) / 2.0, 0.0, 1.0)
			if torso.get_pixel(x, y).a < cap_a:
				torso.set_pixel(x, y, Color(col.r, col.g, col.b, cap_a))

	return {
		"base": _make_tex(base),
		"torso": _make_tex(torso),
		"head": _make_tex(head),
		"torso_pivot": Vector2(145.0, 295.0) - Vector2(float(w) * 0.5, float(h) * 0.5),
		"neck_pivot": Vector2(96.0, 198.0) - Vector2(float(w) * 0.5, float(h) * 0.5),
	}

static func _moto_head_seam(x: float) -> float:
	if x <= 74.0:
		return 118.0
	elif x <= 116.0:
		return 118.0 + ((x - 74.0) / 42.0) * 19.0
	return 137.0

static func _moto_waist_y(x: float) -> float:
	if x <= 40.0:
		return 260.0
	elif x <= 130.0:
		return 260.0 - ((x - 40.0) / 90.0) * 8.0
	return 252.0

static func _moto_cuff_x(y: float) -> float:
	var t := clampf((y - 190.0) / 42.0, 0.0, 1.0)
	return 145.0 - t * 17.0

static func _split_moto_image(src: Image) -> Dictionary:
	var w := src.get_width()
	var h := src.get_height()
	var base := Image.create(w, h, false, Image.FORMAT_RGBA8)
	var torso := Image.create(w, h, false, Image.FORMAT_RGBA8)
	var head := Image.create(w, h, false, Image.FORMAT_RGBA8)
	var skin_neck := Color(253.0 / 255.0, 174.0 / 255.0, 99.0 / 255.0, 1.0)
	var outline_ink := Color(28.0 / 255.0, 22.0 / 255.0, 18.0 / 255.0, 1.0)

	for y in h:
		var yf := float(y)
		var cx := _moto_cuff_x(yf)
		for x in w:
			var c := src.get_pixel(x, y)
			if c.a <= 0.004:
				continue
			var xf := float(x)
			var hc := _moto_head_seam(xf)
			var wy := _moto_waist_y(xf)
			var is_white_collar := (c.r > 0.76 and c.g > 0.70 and c.b > 0.60 and yf > hc - 8.0)

			# 1. Head layer
			if xf <= 192.0 and yf <= hc + 1.0 and not is_white_collar:
				var fade := 1.0 if yf <= hc else clampf(1.0 - (yf - hc), 0.0, 1.0)
				head.set_pixel(x, y, Color(c.r, c.g, c.b, c.a * fade))

			# 2. Anchored Base (veshti + sandals + handlebar forearms/hands, excluding head height)
			var in_arm_grip := (yf >= 192.0 and yf <= 254.0 and xf >= cx + 2.0)
			var in_legs := (yf >= wy - 6.0)
			if in_legs or in_arm_grip:
				base.set_pixel(x, y, c)
			elif yf >= 196.0 and yf <= 228.0 and xf >= cx - 14.0 and xf < cx + 2.0 and c.a > 0.62:
				var sx := clampi(int(cx + 10.0), 0, w - 1)
				var arm_c := src.get_pixel(sx, y)
				if arm_c.a > 0.7:
					base.set_pixel(x, y, Color(arm_c.r, arm_c.g, arm_c.b, 1.0))

			# 3. Articulated Upper Torso (shirt, collar, shoulders, sleeve roll, waist overlap)
			var tc := hc + 2.0
			if yf >= tc and yf <= wy + 5.0 and xf <= cx + 6.0:
				var fade := 1.0
				if xf > cx + 2.0:
					fade = minf(fade, clampf(1.0 - (xf - (cx + 2.0)) / 4.0, 0.0, 1.0))
				if yf > wy + 1.0:
					fade = minf(fade, clampf(1.0 - (yf - (wy + 1.0)) / 4.0, 0.0, 1.0))
				torso.set_pixel(x, y, Color(c.r, c.g, c.b, c.a * fade))

	for y in range(104, 143):
		var t_y := float(y - 104) / 39.0
		var half_w := 23.0 * (0.72 + 0.28 * sin(minf(1.0, t_y) * PI * 0.5))
		for x in range(int(96.0 - half_w - 3.0), int(96.0 + half_w + 4.0)):
			if x < 0 or x >= w:
				continue
			if src.get_pixel(x, y).a < 0.55:
				continue
			var tc := _moto_head_seam(float(x)) + 2.0
			if float(y) >= tc and torso.get_pixel(x, y).a > 0.78:
				continue
			var dx := absf(float(x) - 96.0)
			if dx > half_w + 2.0:
				continue
			var cap_a := 1.0 if y >= 108 else clampf(float(y - 103) / 5.0, 0.0, 1.0)
			var col := outline_ink if dx > half_w - 2.2 else skin_neck
			if dx > half_w:
				cap_a *= clampf(1.0 - (dx - half_w) / 2.0, 0.0, 1.0)
			if torso.get_pixel(x, y).a < cap_a:
				torso.set_pixel(x, y, Color(col.r, col.g, col.b, cap_a))

	return {
		"base": _make_tex(base),
		"torso": _make_tex(torso),
		"head": _make_tex(head),
		"torso_pivot": Vector2(104.0, 232.0) - Vector2(float(w) * 0.5, float(h) * 0.5),
		"neck_pivot": Vector2(98.0, 128.0) - Vector2(float(w) * 0.5, float(h) * 0.5),
	}

## Returns tuned HCR-style secondary-physics profile parameters per category & render layer.
static func _build_profile(cfg: Dictionary) -> Dictionary:
	var is_bike := String(cfg.get("type", "car")) == "bike"
	var is_window := String(cfg.get("layer", "behind")) == "window"
	if is_bike:
		return {
			"accel_deadzone": 55.0,
			"accel_head_sens": 0.036,
			"accel_torso_sens": 0.011,
			"accel_lag_x_sens": 0.0065,
			"gravity_head_deg": 7.5,
			"gravity_torso_deg": 2.4,
			"air_ang_lag_sens": 4.2,
			"ang_accel_lag_sens": 0.65,
			"vert_bounce_sens": 0.011,
			"bump_accel_threshold": 135.0,
			"bump_bounce_impulse": 135.0,
			"bump_head_impulse": 240.0,
			"bump_torso_impulse": 65.0,
			"landing_head_impulse": 430.0,
			"landing_torso_impulse": 115.0,
			"landing_bounce_impulse": 210.0,
			"head_stiffness": 102.0,
			"head_damping": 9.6,
			"torso_stiffness": 86.0,
			"torso_damping": 9.8,
			"neck_stiffness": 135.0,
			"neck_damping": 11.0,
			"max_head_deg": 28.0,
			"max_torso_deg": 7.0,
			"max_bounce_px": 12.0,
			"max_lag_x_px": 5.5,
		}
	var car_prof := {
		"accel_deadzone": 60.0,
		"accel_head_sens": 0.032,
		"accel_torso_sens": 0.0085,
		"accel_lag_x_sens": 0.0055,
		"gravity_head_deg": 6.5,
		"gravity_torso_deg": 1.8,
		"air_ang_lag_sens": 3.6,
		"ang_accel_lag_sens": 0.55,
		"vert_bounce_sens": 0.0095,
		"bump_accel_threshold": 145.0,
		"bump_bounce_impulse": 115.0,
		"bump_head_impulse": 210.0,
		"bump_torso_impulse": 48.0,
		"landing_head_impulse": 390.0,
		"landing_torso_impulse": 88.0,
		"landing_bounce_impulse": 180.0,
		"head_stiffness": 108.0,
		"head_damping": 10.0,
		"torso_stiffness": 92.0,
		"torso_damping": 10.2,
		"neck_stiffness": 145.0,
		"neck_damping": 11.8,
		"max_head_deg": 24.0,
		"max_torso_deg": 4.8,
		"max_bounce_px": 10.0,
		"max_lag_x_px": 4.5,
	}
	if is_window:
		car_prof["max_head_deg"] = 18.0
		car_prof["max_torso_deg"] = 3.5
		car_prof["max_bounce_px"] = 7.0
		car_prof["vert_bounce_sens"] = 0.0072
	return car_prof

## Binds this motion component to its vehicle, sprites, and articulated pivots.
func setup(
	vehicle: Node,
	cfg: Dictionary,
	base_sprite: Sprite2D,
	torso_sprite: Sprite2D,
	head_sprite: Sprite2D,
	torso_pivot: Node2D,
	head_pivot: Node2D,
	sprite_scale: float = 1.0
) -> void:
	_vehicle = vehicle
	_base_sprite = base_sprite
	_torso_sprite = torso_sprite
	_head_sprite = head_sprite
	_torso_pivot = torso_pivot
	_head_pivot = head_pivot
	_sprite_scale = maxf(0.05, sprite_scale)
	_profile = _build_profile(cfg)

	if is_instance_valid(_torso_pivot):
		_torso_rest_pos = _torso_pivot.position
		_torso_rest_rot_deg = _torso_pivot.rotation_degrees
	if is_instance_valid(_head_pivot):
		_head_rest_pos = _head_pivot.position
		_head_rest_rot_deg = _head_pivot.rotation_degrees

	_connect_vehicle_signals()
	reset_motion()

func _connect_vehicle_signals() -> void:
	if not is_instance_valid(_vehicle):
		return
	if _vehicle.has_signal("hard_landed"):
		var cb := Callable(self, "_on_vehicle_hard_landed")
		if not _vehicle.is_connected("hard_landed", cb):
			_vehicle.connect("hard_landed", cb)

func set_motion_enabled(active: bool) -> void:
	_enabled = active
	if not _enabled:
		reset_motion()

func set_melt_suspended(suspended: bool) -> void:
	_melt_suspended = suspended

## Resets all secondary angles, neck offsets, spring velocities, and velocity history cleanly.
func reset_motion() -> void:
	_torso_deg = 0.0
	_torso_vel = 0.0
	_head_deg = 0.0
	_head_vel = 0.0
	_neck_off = Vector2.ZERO
	_neck_vel = Vector2.ZERO
	_has_prev_sample = false
	_prev_local_vel = Vector2.ZERO
	_prev_world_vel = Vector2.ZERO
	_prev_ang_vel = 0.0
	_filt_accel = Vector2.ZERO
	_filt_ang_vel = 0.0
	_filt_ang_accel = 0.0
	_was_grounded = true
	_bump_cooldown = 0.0
	_landing_guard_timer = 0.0
	_apply_transforms()

func _process(_delta: float) -> void:
	_sync_lava_melt_presentation()

func _sync_lava_melt_presentation() -> void:
	if not is_instance_valid(_base_sprite):
		return
	var mat := _base_sprite.material
	if mat != _last_synced_char_mat:
		_last_synced_char_mat = mat
		if is_instance_valid(_torso_sprite) and _torso_sprite.material != mat:
			_torso_sprite.material = mat
		if is_instance_valid(_head_sprite) and _head_sprite.material != mat:
			_head_sprite.material = mat

func _physics_process(delta: float) -> void:
	_sync_lava_melt_presentation()
	if not _is_gameplay_motion_active():
		return
	var dt: float = clampf(delta, 0.001, 0.05)
	if _bump_cooldown > 0.0:
		_bump_cooldown = maxf(0.0, _bump_cooldown - dt)
	if _landing_guard_timer > 0.0:
		_landing_guard_timer = maxf(0.0, _landing_guard_timer - dt)

	var v := _vehicle as RigidBody2D
	if v == null:
		return

	var world_vel: Vector2 = v.linear_velocity
	var local_vel: Vector2 = v.global_transform.basis_xform_inv(world_vel)
	var ang_vel: float = v.angular_velocity
	var grounded: bool = bool(v.get("is_grounded")) if "is_grounded" in v else true

	if not _has_prev_sample:
		_has_prev_sample = true
		_prev_local_vel = local_vel
		_prev_world_vel = world_vel
		_prev_ang_vel = ang_vel
		_was_grounded = grounded
		return

	# Guard against single-frame teleports or resets inflating dv/dt
	var dv := local_vel - _prev_local_vel
	var raw_accel := Vector2(
		clampf(dv.x / dt, -2800.0, 2800.0),
		clampf(dv.y / dt, -3400.0, 3400.0)
	)
	var raw_ang_accel: float = clampf((ang_vel - _prev_ang_vel) / dt, -55.0, 55.0)

	var smooth_lin: float = clampf(dt * 12.0, 0.0, 1.0)
	_filt_accel = _filt_accel.lerp(raw_accel, smooth_lin)
	_filt_ang_vel = lerpf(_filt_ang_vel, ang_vel, clampf(dt * 13.0, 0.0, 1.0))
	_filt_ang_accel = lerpf(_filt_ang_accel, raw_ang_accel, clampf(dt * 14.0, 0.0, 1.0))

	# 1. Grounded bump excitation (crest/valley jolts & uneven road bumps)
	var bump_thresh: float = float(_profile["bump_accel_threshold"])
	if grounded and _bump_cooldown <= 0.0 and absf(raw_accel.y) > bump_thresh:
		var excess: float = clampf((absf(raw_accel.y) - bump_thresh) / 1100.0, 0.0, 1.0)
		var dir_y: float = -1.0 if raw_accel.y < 0.0 else 1.0
		_neck_vel.y += -dir_y * excess * float(_profile["bump_bounce_impulse"])
		_head_vel += -dir_y * excess * float(_profile["bump_head_impulse"])
		_torso_vel += -dir_y * excess * float(_profile["bump_torso_impulse"])
		_bump_cooldown = 0.075

	# 2. Soft touchdown impulse when falling slightly below hard_landed threshold
	if not _was_grounded and grounded and _landing_guard_timer <= 0.0:
		var impact_vy: float = maxf(0.0, _prev_world_vel.y)
		if impact_vy > 40.0 and impact_vy <= 145.0:
			var soft_sev: float = clampf((impact_vy - 40.0) / 105.0, 0.12, 0.45)
			_apply_landing_impulse(soft_sev * 0.65)
			_landing_guard_timer = 0.14

	# 3. Continuous acceleration/braking/gravity/rotation spring targets
	var dz: float = float(_profile["accel_deadzone"])
	var eff_ax: float = 0.0
	if absf(_filt_accel.x) > dz:
		eff_ax = _filt_accel.x - signf(_filt_accel.x) * dz

	# Hill gravity component in chassis-local X (+right = downhill nose-down -> forward lean; -left = uphill -> back lean)
	var local_down: Vector2 = v.global_transform.basis_xform_inv(Vector2.DOWN)
	var upright_blend: float = clampf(local_down.y, 0.0, 1.0)
	var grav_head: float = local_down.x * upright_blend * float(_profile["gravity_head_deg"])
	var grav_torso: float = local_down.x * upright_blend * float(_profile["gravity_torso_deg"])

	# Positive accel -> negative head/torso angle (backward lag); braking -> positive angle (forward pitch)
	var rot_mult: float = 1.0 if not grounded else 0.72
	var ang_lag: float = (-_filt_ang_vel * float(_profile["air_ang_lag_sens"]) - _filt_ang_accel * float(_profile["ang_accel_lag_sens"])) * rot_mult

	var max_head: float = float(_profile["max_head_deg"])
	var max_torso: float = float(_profile["max_torso_deg"])
	var max_bounce: float = float(_profile["max_bounce_px"])
	var max_lag_x: float = float(_profile["max_lag_x_px"])

	var target_head_deg: float = clampf(
		-eff_ax * float(_profile["accel_head_sens"]) + grav_head + ang_lag,
		-max_head,
		max_head
	)
	var target_torso_deg: float = clampf(
		-eff_ax * float(_profile["accel_torso_sens"]) + grav_torso + ang_lag * 0.24,
		-max_torso,
		max_torso
	)

	var target_bounce_y: float = -_filt_accel.y * float(_profile["vert_bounce_sens"])
	if not grounded:
		target_bounce_y -= clampf(absf(world_vel.y) * 0.005, 0.0, 3.2)
	var target_lag_x: float = clampf(-eff_ax * float(_profile["accel_lag_x_sens"]), -max_lag_x, max_lag_x)
	target_bounce_y = clampf(target_bounce_y, -max_bounce, max_bounce)

	_step_springs(
		dt,
		target_head_deg,
		target_torso_deg,
		Vector2(target_lag_x, target_bounce_y),
		max_head,
		max_torso,
		max_lag_x,
		max_bounce
	)
	_apply_transforms()

	_prev_local_vel = local_vel
	_prev_world_vel = world_vel
	_prev_ang_vel = ang_vel
	_was_grounded = grounded

func _on_vehicle_hard_landed(severity: float) -> void:
	if not _is_gameplay_motion_active():
		return
	var clamped_sev: float = clampf(severity, 0.18, 1.0)
	_landing_guard_timer = 0.18
	_apply_landing_impulse(clamped_sev)

func _apply_landing_impulse(strength: float) -> void:
	_head_vel = clampf(_head_vel + float(_profile["landing_head_impulse"]) * strength, -650.0, 650.0)
	_torso_vel = clampf(_torso_vel + float(_profile["landing_torso_impulse"]) * strength, -180.0, 180.0)
	_neck_vel.y = clampf(_neck_vel.y + float(_profile["landing_bounce_impulse"]) * strength, -320.0, 320.0)

func _step_springs(
	dt: float,
	target_head: float,
	target_torso: float,
	target_neck: Vector2,
	max_head: float,
	max_torso: float,
	max_lag_x: float,
	max_bounce: float
) -> void:
	var steps: int = 2 if dt > SUBSTEP_THRESHOLD else 1
	var h: float = dt / float(steps)

	var h_stiff: float = float(_profile["head_stiffness"])
	var h_damp: float = float(_profile["head_damping"])
	var t_stiff: float = float(_profile["torso_stiffness"])
	var t_damp: float = float(_profile["torso_damping"])
	var n_stiff: float = float(_profile["neck_stiffness"])
	var n_damp: float = float(_profile["neck_damping"])

	for _s in steps:
		var h_acc: float = (target_head - _head_deg) * h_stiff - _head_vel * h_damp
		_head_vel += h_acc * h
		_head_deg += _head_vel * h
		if _head_deg > max_head:
			_head_deg = max_head
			_head_vel = minf(_head_vel, 0.0)
		elif _head_deg < -max_head:
			_head_deg = -max_head
			_head_vel = maxf(_head_vel, 0.0)

		var t_acc: float = (target_torso - _torso_deg) * t_stiff - _torso_vel * t_damp
		_torso_vel += t_acc * h
		_torso_deg += _torso_vel * h
		if _torso_deg > max_torso:
			_torso_deg = max_torso
			_torso_vel = minf(_torso_vel, 0.0)
		elif _torso_deg < -max_torso:
			_torso_deg = -max_torso
			_torso_vel = maxf(_torso_vel, 0.0)

		var n_acc: Vector2 = (target_neck - _neck_off) * n_stiff - _neck_vel * n_damp
		_neck_vel += n_acc * h
		_neck_off += _neck_vel * h
		if _neck_off.x > max_lag_x:
			_neck_off.x = max_lag_x
			_neck_vel.x = minf(_neck_vel.x, 0.0)
		elif _neck_off.x < -max_lag_x:
			_neck_off.x = -max_lag_x
			_neck_vel.x = maxf(_neck_vel.x, 0.0)
		if _neck_off.y > max_bounce:
			_neck_off.y = max_bounce
			_neck_vel.y = minf(_neck_vel.y, 0.0)
		elif _neck_off.y < -max_bounce:
			_neck_off.y = -max_bounce
			_neck_vel.y = maxf(_neck_vel.y, 0.0)

func _apply_transforms() -> void:
	if is_instance_valid(_torso_pivot):
		_torso_pivot.position = _torso_rest_pos + Vector2(_neck_off.x * 0.35, _neck_off.y * 0.40) * _sprite_scale
		_torso_pivot.rotation_degrees = _torso_rest_rot_deg + _torso_deg
	if is_instance_valid(_head_pivot):
		_head_pivot.position = _head_rest_pos + Vector2(_neck_off.x * 0.65, _neck_off.y * 0.60) * _sprite_scale
		_head_pivot.rotation_degrees = _head_rest_rot_deg + _head_deg

func _is_gameplay_motion_active() -> bool:
	if not _enabled or _melt_suspended:
		return false
	if not is_instance_valid(_vehicle) or not _vehicle.is_inside_tree():
		return false
	if _vehicle.process_mode == Node.PROCESS_MODE_DISABLED:
		return false
	if "freeze" in _vehicle and bool(_vehicle.get("freeze")):
		return false
	if "is_active" in _vehicle and not bool(_vehicle.get("is_active")):
		return false
	if "is_melting_in_lava" in _vehicle and bool(_vehicle.get("is_melting_in_lava")):
		return false
	return true

## Returns current simulation telemetry for verification harnesses.
func get_motion_state() -> Dictionary:
	return {
		"head_deg": _head_deg,
		"head_vel": _head_vel,
		"torso_deg": _torso_deg,
		"torso_vel": _torso_vel,
		"bounce_y": _neck_off.y,
		"bounce_vel": _neck_vel.y,
		"lag_x": _neck_off.x,
		"active": _is_gameplay_motion_active(),
	}
