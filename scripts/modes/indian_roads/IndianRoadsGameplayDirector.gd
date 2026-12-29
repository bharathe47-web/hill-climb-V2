class_name IndianRoadsGameplayDirector
extends Node

## Adds core risk-reward entertainment to Indian Roads V2 without altering Survival/Endless:
## - Chassis Integrity (0-100): high-speed pothole slams, obstacle hits, and harsh landings deal damage;
##   reaching 0 breaks down the vehicle.
## - Combo Streak (x1..x5): smooth pothole crossings, clean obstacle passes, stunts, and clean landings
##   multiply bonus coins while a 6.5s decay timer keeps momentum urgent.
## - Final Sprint escalation: final 25% of each route alerts the player and heightens fuel tension.

signal chassis_wrecked
signal bonus_coins_awarded(amount: int, reason: String)

const MAX_INTEGRITY: float = 100.0
const MAX_STREAK: int = 5
const STREAK_DECAY_S: float = 6.5
const HIT_COOLDOWN_S: float = 0.65

var integrity: float = MAX_INTEGRITY
var streak: int = 1
var max_streak_reached: int = 1
var streak_timer: float = 0.0
var is_final_sprint: bool = false

var _active: bool = false
var _wrecked: bool = false
var _hit_cooldown: float = 0.0
var _hitstop_timer: float = 0.0
var _state_id: String = ""
var _total_distance_m: float = 1200.0
var _terrain: Node2D = null
var _vehicle: VehicleController = null
var _hud: Node = null
var _camera: Node = null
var _potholes_checked: Dictionary = {}

# Compact floating HUD elements (anchored beneath TopBar left, unobtrusive)
var _ui_root: Control = null
var _hp_bar: ProgressBar = null
var _hp_label: Label = null
var _hp_fill_sb: StyleBoxFlat = null
var _streak_badge: Label = null
var _streak_bar: ProgressBar = null
var _callout_label: Label = null
var _callout_tween: Tween = null
var _pulse_time: float = 0.0

static func get_target_time_s(state_id: String, total_distance_m: float) -> float:
	match state_id:
		"telangana": return 96.0
		"gujarat": return 110.0
		"goa": return 114.0
		"rajasthan": return 112.0
		"tamil_nadu": return 116.0
		"kerala": return 172.0
		_: return maxf(60.0, total_distance_m * 0.095)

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
	_hit_cooldown = 0.0
	_hitstop_timer = 0.0
	_potholes_checked.clear()
	_restore_time_scale()

	_ensure_ui()
	_refresh_ui()

func deactivate() -> void:
	_active = false
	_restore_time_scale()
	if is_instance_valid(_ui_root):
		_ui_root.visible = false

func _exit_tree() -> void:
	_restore_time_scale()

func _restore_time_scale() -> void:
	if _hitstop_timer > 0.0:
		_hitstop_timer = 0.0
		Engine.time_scale = 1.0

func get_fuel_tension_mult() -> float:
	return 1.48 if is_final_sprint else 1.28

func get_integrity_pct() -> int:
	return int(round(clampf(integrity, 0.0, MAX_INTEGRITY)))

func update(delta: float, session_distance_m: float, is_playing: bool) -> void:
	if _hitstop_timer > 0.0:
		_hitstop_timer = maxf(0.0, _hitstop_timer - delta / maxf(Engine.time_scale, 0.05))
		if _hitstop_timer <= 0.0:
			Engine.time_scale = 1.0

	if not _active or not is_playing or _wrecked:
		return

	_pulse_time += delta
	if _hit_cooldown > 0.0:
		_hit_cooldown = maxf(0.0, _hit_cooldown - delta)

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

	_check_pothole_risk_reward()
	_refresh_ui()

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
		if vx >= x0 and vx <= x1 and _vehicle.is_grounded:
			if kmh > 34.0:
				_potholes_checked[i] = true
				apply_damage(6.0, "OUCH! BRAKE AT BUMPS", 0.28, false)
		elif vx > x1 + 40.0:
			_potholes_checked[i] = true
			reward_skill_event(25, "SAFE & SMOOTH")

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
	apply_damage(10.0, "OUCH! WATCH OUT", 0.40, true)

func on_hard_landed(severity: float) -> void:
	if not _active or _wrecked or severity < 0.60:
		return
	var dmg := lerpf(4.0, 12.0, clampf((severity - 0.60) / 0.40, 0.0, 1.0))
	var do_hitstop := severity >= 0.85
	apply_damage(dmg, "BUMPY LANDING", severity * 0.40, do_hitstop)

func repair(amount: float = 10.0) -> void:
	if not _active or _wrecked or integrity >= MAX_INTEGRITY:
		return
	integrity = minf(MAX_INTEGRITY, integrity + amount)
	_show_callout("CAR FIXED +%d%%" % int(round(amount)), Color(0.42, 0.96, 0.58, 1.0))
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

func apply_damage(amount: float, reason: String, trauma: float = 0.35, hitstop: bool = false) -> void:
	if not _active or _wrecked or _hit_cooldown > 0.0:
		return
	_hit_cooldown = HIT_COOLDOWN_S
	var dmg := maxf(1.0, amount)
	integrity = maxf(0.0, integrity - dmg)

	var lost_streak := streak > 1
	streak = 1
	streak_timer = 0.0

	if is_instance_valid(_camera) and _camera.has_method("add_trauma"):
		_camera.add_trauma(trauma)
	if hitstop and is_inside_tree():
		_hitstop_timer = 0.045
		Engine.time_scale = 0.25

	var msg := "%s (-%d)" % [reason, int(round(dmg))]
	if lost_streak:
		msg += " · BONUS RESET"
	_show_callout(msg, Color(1.0, 0.38, 0.30, 1.0))
	_refresh_ui()

	if integrity <= 0.0:
		_wrecked = true
		_active = false
		_restore_time_scale()
		chassis_wrecked.emit()

func _ensure_ui() -> void:
	if not is_instance_valid(_hud):
		return
	if is_instance_valid(_ui_root) and _ui_root.get_parent() == _hud:
		_ui_root.visible = true
		return
	if is_instance_valid(_ui_root):
		_ui_root.queue_free()

	var root_ctl := Control.new()
	root_ctl.name = "ChallengeStatusWidget"
	root_ctl.offset_left = 18.0
	root_ctl.offset_top = 92.0
	root_ctl.offset_right = 232.0
	root_ctl.offset_bottom = 190.0
	root_ctl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hud.add_child(root_ctl)
	_ui_root = root_ctl

	var panel := PanelContainer.new()
	panel.set_anchors_preset(Control.PRESET_TOP_WIDE)
	panel.offset_bottom = 60.0
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var psb := StyleBoxFlat.new()
	psb.bg_color = Color(0.06, 0.08, 0.12, 0.86)
	psb.set_border_width_all(2)
	psb.border_color = Color(0.95, 0.72, 0.28, 0.75)
	psb.set_corner_radius_all(10)
	psb.content_margin_left = 10
	psb.content_margin_right = 10
	psb.content_margin_top = 6
	psb.content_margin_bottom = 6
	panel.add_theme_stylebox_override("panel", psb)
	root_ctl.add_child(panel)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 5)
	vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(vb)

	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 6)
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vb.add_child(top)

	var hp_lbl := Label.new()
	hp_lbl.text = "♥ CAR 100%"
	hp_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hp_lbl.add_theme_font_size_override("font_size", 13)
	hp_lbl.add_theme_color_override("font_color", Color(0.98, 0.98, 0.98, 1.0))
	top.add_child(hp_lbl)
	_hp_label = hp_lbl

	var st_lbl := Label.new()
	st_lbl.text = "x1"
	st_lbl.add_theme_font_size_override("font_size", 13)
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

	var callout := Label.new()
	callout.position = Vector2(0, 66)
	callout.size = Vector2(280, 24)
	callout.visible = false
	callout.add_theme_font_size_override("font_size", 13)
	callout.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.94))
	callout.add_theme_constant_override("shadow_offset_y", 1)
	root_ctl.add_child(callout)
	_callout_label = callout

func _show_callout(text: String, color: Color) -> void:
	if not is_instance_valid(_callout_label):
		return
	if is_instance_valid(_callout_tween):
		_callout_tween.kill()
	_callout_label.text = text
	_callout_label.add_theme_color_override("font_color", color)
	_callout_label.visible = true
	_callout_label.modulate.a = 1.0
	_callout_label.position.y = 74.0
	if is_inside_tree():
		_callout_tween = create_tween()
		_callout_tween.parallel().tween_property(_callout_label, "position:y", 64.0, 0.20).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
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
		_hp_label.text = "♥ CAR %d%%" % pct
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
	if is_instance_valid(_streak_badge):
		_streak_badge.text = "x%d" % streak
		_streak_badge.modulate = Color(1.0, 0.88, 0.32, 1.0) if streak > 1 else Color(0.70, 0.76, 0.82, 0.70)
	if is_instance_valid(_streak_bar):
		_streak_bar.value = streak_timer if streak > 1 else 0.0
