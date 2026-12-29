class_name FollowCamera
extends Camera2D

const MobileSupport = preload("res://scripts/core/MobileSupport.gd")

## FollowCamera: Smoothly tracks the vehicle with velocity-based lookahead and vertical damping.

@export var target: Node2D
@export var follow_offset: Vector2 = Vector2(195.0, -50.0)
@export var lookahead_factor: float = 0.30
@export var max_lookahead: float = 360.0
@export var follow_smoothing_speed: float = 8.0

## Subtle speed-sensitive zoom: camera eases out slightly at high speed for a sense of velocity,
## and eases back in near a stop so close-quarters driving still reads clearly.
@export var base_zoom: float = 1.2
@export var max_zoom_out: float = 0.16
@export var zoom_speed_reference: float = 420.0
@export var zoom_smoothing_speed: float = 2.4

@export_group("Heaven Ascent Framing")
@export var heaven_ascent_zoom_delta: float = -0.34
@export var heaven_ascent_vertical_offset: float = -145.0
@export var heaven_ascent_tilt_rad: float = -0.060

@export_group("Hell Melt Focus")
@export var hell_melt_zoom_delta: float = 0.42
@export var hell_melt_horizontal_offset: float = 48.0
@export var hell_melt_vertical_offset: float = -12.0

@export_group("Lava Chase Framing")
@export var lava_chase_horizontal_offset: float = -150.0

@export_group("Phone Framing")
## Phones only: zoom in so a long, small screen shows about as much road as PC instead of more.
## A layer on top of the normal camera: `global_position` and get_gameplay_zoom() stay what they
## are on PC, so nothing that reads the camera (obstacle spawning, despawning) changes.
@export var phone_framing: bool = false
## Extra closeness on top of matching the PC view width, because a phone is a small screen.
@export var phone_closeness: float = 1.1
@export var phone_max_zoom_mult: float = 1.45

const PHONE_DRIFT_START := 0.32 ## Where the vehicle stands at rest, as a part of the screen width.
const PHONE_DRIFT_KEEP := 0.5

var _frame_zoom: float = 1.0
var _frame_zoom_target: float = 1.0

var trauma: float = 0.0
var _trauma_time: float = 0.0
var target_vertical_offset: float = -50.0
var scenic_vertical_offset: float = 0.0
var scenic_zoom_mult: float = 1.0
var current_realm_state: int = 0
var _heaven_ascent_active: bool = false
var _heaven_ascent_blend: float = 0.0
var _smoothed_vel: Vector2 = Vector2.ZERO

func _ready() -> void:
	ignore_rotation = false
	position_smoothing_enabled = false # Custom lerp in physics process gives more responsive vehicle feel
	_base_follow_offset_x = follow_offset.x
	if phone_framing and MobileSupport.is_mobile():
		get_viewport().size_changed.connect(_update_phone_framing)
		_update_phone_framing()
		_frame_zoom = _frame_zoom_target
	_set_gameplay_zoom(base_zoom)
	if is_instance_valid(target):
		snap_to_target()
	call_deferred("_auto_discover_progression")

func _pc_view_size() -> Vector2:
	return Vector2(ProjectSettings.get_setting("display/window/size/viewport_width", 1280),
			ProjectSettings.get_setting("display/window/size/viewport_height", 720))

## Depends only on the screen shape, so it stays constant while driving.
func _update_phone_framing() -> void:
	var wider := get_viewport_rect().size.x / _pc_view_size().x
	_frame_zoom_target = clampf(wider * phone_closeness, 1.0, phone_max_zoom_mult)

## The zoom without the phone framing: the same value as on PC.
func get_gameplay_zoom() -> float:
	return zoom.x / _frame_zoom

## How much closer the phone framing is than the PC camera (1.0 on PC).
func get_phone_zoom_mult() -> float:
	return _frame_zoom

func _set_gameplay_zoom(value: float) -> void:
	zoom = Vector2(value, value) * _frame_zoom

## Keeps the vehicle at the same relative place on the screen as on PC, also in jumps. At speed the
## PC camera lets it drift far left; that is softened here because the phone's buttons are there.
func _apply_phone_offset() -> void:
	if _frame_zoom_target == 1.0 and _frame_zoom == 1.0 or not is_instance_valid(target):
		return
	var lead := global_position - target.global_position
	var view := get_viewport_rect().size
	var place := Vector2(0.5, 0.5) - lead * get_gameplay_zoom() / _pc_view_size()
	if place.x < PHONE_DRIFT_START:
		place.x = PHONE_DRIFT_START - (PHONE_DRIFT_START - place.x) * PHONE_DRIFT_KEEP
	offset = (Vector2(0.5, 0.5) - place) * view / zoom.x - lead

func _auto_discover_progression() -> void:
	var tree_root := get_tree().root
	if tree_root:
		var pc = tree_root.find_child("BiomeProgressionController", true, false)
		if is_instance_valid(pc) and pc.has_signal("state_changed") and not pc.state_changed.is_connected(_on_progression_state_changed):
			pc.state_changed.connect(_on_progression_state_changed)

func _on_progression_state_changed(_old_st: int, new_st: int, _info: Dictionary) -> void:
	set_realm_state(new_st)

## Adjusts vertical framing and damping for celestial ascent vs subterranean descent (Phase 5)
func set_realm_state(new_state: int) -> void:
	current_realm_state = new_state
	match new_state:
		WorldCycleSchedule.WorldState.HEAVEN_ENTRY, WorldCycleSchedule.WorldState.HEAVEN_ACTIVE:
			# Slightly elevated lookahead for upper celestial flight terrace
			target_vertical_offset = -35.0
			set_heaven_ambient_float(true)
			set_hell_ambient_unrest(false)
		WorldCycleSchedule.WorldState.HELL_ENTRY, WorldCycleSchedule.WorldState.HELL_ACTIVE:
			# Lower lookahead for subterranean chasm and catch basin
			target_vertical_offset = -70.0
			set_heaven_ambient_float(false)
			set_hell_ambient_unrest(true)
		_:
			target_vertical_offset = -50.0
			set_heaven_ambient_float(false)
			set_hell_ambient_unrest(false)

## Atmospheric camera rumble during Hell descent
func trigger_hell_rumble() -> void:
	add_trauma(0.20)

## Sharp crystalline shatter tremor when the angel breaks the Heaven exit road (distinct from Hell collapse).
func trigger_heaven_road_break_shake() -> void:
	trauma = clampf(maxf(trauma, 0.48), 0.0, 1.0)

var _lava_chase_active: bool = false
var _lava_chase_time: float = 0.0
var _lava_chase_offset_blend: float = 0.0
var _last_portal_slam_msec: int = -1000

## Sustained surging rumble while the Hell exit lava wave rises and chases the vehicle.
func trigger_lava_chase_rumble() -> void:
	_lava_chase_active = true
	_lava_chase_time = 0.0
	_lava_chase_offset_blend = 0.0
	add_trauma(0.32)

## Ends the sustained Hell exit lava chase rumble once safely across the portal, caught, or reset.
func end_lava_chase_rumble() -> void:
	_lava_chase_active = false
	_lava_chase_time = 0.0
	_lava_chase_offset_blend = 0.0

## Crisp one-shot thud when the Hell exit lava wave slams to a halt at the Return Portal mouth.
func trigger_lava_portal_stop_slam() -> void:
	end_lava_chase_rumble()
	var now_ms: int = Time.get_ticks_msec()
	if now_ms - _last_portal_slam_msec < 180:
		return
	_last_portal_slam_msec = now_ms
	add_trauma(0.36)

## Tactile impact trauma on landing in catch basin or terrace (suppressed during controlled Hell fall/melt beat)
func trigger_landing_thud() -> void:
	if _hell_fall_active or _hell_melt_active:
		return
	add_trauma(0.25)

## Pulls back zoom and pans/tilts up to dramatically frame the Normal->Heaven ramp ascent.
func trigger_heaven_ascent_climb() -> void:
	_heaven_ascent_active = true

## Smoothly restores normal close/flat framing during Phase E descent & landing.
func end_heaven_ascent_climb() -> void:
	_heaven_ascent_active = false

const HELL_IMPACT_TRAUMA: float = 0.38

var _hell_collapse_active: bool = false
var _hell_collapse_blend: float = 0.0
var _hell_fall_active: bool = false
var _hell_fall_elapsed: float = 0.0
var _hell_fall_duration: float = 1.30
var _hell_melt_active: bool = false
var _hell_melt_blend: float = 0.0
var _hell_melt_shimmer_active: bool = false
var _hell_melt_shimmer_time: float = 0.0
var _base_follow_offset_x: float = 180.0

## Engages urgent tighter follow + heavy landslide trauma shake for the Normal->Hell collapse.
func trigger_hell_collapse_shake() -> void:
	_hell_melt_active = false
	_hell_fall_active = false
	_hell_fall_elapsed = 0.0
	_hell_collapse_active = true
	add_trauma(0.55)

## Begins progressively escalating trauma when the collapsing vehicle becomes airborne toward the lava basin.
func trigger_hell_fall_shake(fall_duration_sec: float = 1.30) -> void:
	_hell_melt_active = false
	_hell_fall_active = true
	_hell_fall_elapsed = 0.0
	_hell_fall_duration = maxf(0.25, fall_duration_sec)
	trauma = maxf(trauma, 0.14)

## Layers final lava-contact slam onto accumulated fall trauma, then hands off into steady close melt focus.
func trigger_hell_melt_focus() -> void:
	_hell_collapse_active = false
	_hell_fall_active = false
	_hell_fall_elapsed = 0.0
	_hell_melt_active = true
	add_trauma(HELL_IMPACT_TRAUMA)

## Distinct low heat-shimmer tremor playing during active lava melt (lighter than landslide collapse).
func trigger_hell_melt_shake() -> void:
	_hell_melt_shimmer_active = true
	_hell_melt_shimmer_time = 0.0

## Ends melt camera focus explicitly (normally invoked inside the black-screen reveal).
func end_hell_melt_focus() -> void:
	_hell_melt_active = false
	_hell_melt_blend = 0.0
	_hell_melt_shimmer_active = false
	_hell_melt_shimmer_time = 0.0
	_lava_chase_active = false
	_lava_chase_time = 0.0
	_lava_chase_offset_blend = 0.0
	follow_offset.x = _base_follow_offset_x

## Clears urgent collapse & melt camera framing inside the 2.0s black-screen reveal
## and restores exact base_zoom so Hell reveals at identical vehicle-to-world proportions.
func end_hell_collapse_framing() -> void:
	_hell_collapse_active = false
	_hell_collapse_blend = 0.0
	_hell_fall_active = false
	_hell_fall_elapsed = 0.0
	end_hell_melt_focus()
	rotation = 0.0
	_set_gameplay_zoom(base_zoom)

## Updates realm framing explicitly on atomic biome swaps (called during Hell black hold).
func update_biome_framing(biome_type: int) -> void:
	match biome_type:
		WorldCycleSchedule.BiomeType.HEAVEN:
			set_realm_state(WorldCycleSchedule.WorldState.HEAVEN_ACTIVE)
		WorldCycleSchedule.BiomeType.HELL:
			set_realm_state(WorldCycleSchedule.WorldState.HELL_ACTIVE)
		_:
			set_realm_state(WorldCycleSchedule.WorldState.NORMAL_LAND)
	follow_offset.x = _base_follow_offset_x
	follow_offset.y = target_vertical_offset
	_set_gameplay_zoom(base_zoom)
	rotation = 0.0

## Euphoric surge the instant the player successfully nitro-launches into Heaven or physically
## crosses the Heaven portal: reuses the same forward "yank" as a regular Nitro punch (so the
## two feel like a family of effects) but with extra trauma layered on top, since clearing into
## another realm should read as a bigger beat than routine boosting.
func trigger_heaven_launch_surge() -> void:
	trigger_nitro_punch()
	add_trauma(0.12)

## Harder, heavier hit for crossing into Hell: more trauma than a hard landing, no zoom kick
## (this is a fall/slam, not a forward surge), so it reads distinctly from the Heaven launch.
func trigger_hell_portal_slam() -> void:
	add_trauma(HELL_IMPACT_TRAUMA)

## A gentler settle for crossing the Return portal back to Normal Land: a small bump rather
## than a slam or a surge, matching the calmer, "back to baseline" character of that moment.
func trigger_return_portal_settle() -> void:
	add_trauma(0.15)

## Sustained ambient unrest while actually driving through Hell (as opposed to the one-off
## entry rumble above): a small persistent shake floor that holds for as long as the player
## is in the biome, so the realm feels oppressive throughout rather than just at the gate.
var _hell_ambient_unrest: float = 0.0
func set_hell_ambient_unrest(active: bool) -> void:
	_hell_ambient_unrest = 0.045 if active else 0.0

## Sustained gentle float while driving through Heaven: a slow additional sway layered on top
## of normal following, giving the realm a serene, weightless character that contrasts with
## Hell's unrest rather than Heaven just looking different and otherwise feeling the same.
var _heaven_ambient_float: bool = false
var _heaven_float_time: float = 0.0
func set_heaven_ambient_float(active: bool) -> void:
	_heaven_ambient_float = active
	if active:
		_heaven_float_time = 0.0

## A quick forward "yank" when Nitro engages: a brief extra zoom-out kick on top of the
## regular speed zoom, plus a touch of trauma, so the boost has a tactile punch the instant
## it kicks in rather than only building gradually with speed.
var _nitro_punch_time: float = 0.0
var _nitro_punch_active: float = 0.0
var _last_nitro_punch_offset: float = 0.0
func trigger_nitro_punch() -> void:
	add_trauma(0.12)
	_nitro_punch_time = 0.0
	_nitro_punch_active = 1.0

## Instantly snaps camera to target position with follow offset (no lerp delay on start/reset)
func snap_to_target() -> void:
	_smoothed_vel = Vector2.ZERO
	if is_instance_valid(target):
		global_position = target.global_position + follow_offset
		_apply_phone_offset()
		reset_physics_interpolation()

## Resets camera trauma, shake, and snaps immediately to target
func reset_camera() -> void:
	trauma = 0.0
	_trauma_time = 0.0
	_heaven_ascent_active = false
	_heaven_ascent_blend = 0.0
	_hell_collapse_active = false
	_hell_collapse_blend = 0.0
	_hell_fall_active = false
	_hell_fall_elapsed = 0.0
	_hell_melt_active = false
	_hell_melt_blend = 0.0
	_hell_melt_shimmer_active = false
	_hell_melt_shimmer_time = 0.0
	_lava_chase_active = false
	_lava_chase_time = 0.0
	_lava_chase_offset_blend = 0.0
	follow_offset.x = _base_follow_offset_x
	rotation = 0.0
	_set_gameplay_zoom(base_zoom)
	snap_to_target()

## Adds subtle screen trauma shake (clamped to 1.0)
func add_trauma(amount: float) -> void:
	trauma = clampf(trauma + amount, 0.0, 1.0)

func _physics_process(delta: float) -> void:
	if not is_instance_valid(target):
		return
	
	# Smoothly ease vertical follow offset and ascent / collapse / melt framing blends
	# (scenic_vertical_offset is the Indian Roads per-state framing; 0.0 elsewhere)
	var ascent_rate: float = 3.0 if _heaven_ascent_active else 2.2
	_heaven_ascent_blend = lerpf(_heaven_ascent_blend, 1.0 if _heaven_ascent_active else 0.0, clampf(delta * ascent_rate, 0.0, 1.0))
	_hell_collapse_blend = lerpf(_hell_collapse_blend, 1.0 if _hell_collapse_active else 0.0, clampf(delta * 4.2, 0.0, 1.0))
	_hell_melt_blend = lerpf(_hell_melt_blend, 1.0 if _hell_melt_active else 0.0, clampf(delta * 3.8, 0.0, 1.0))
	_lava_chase_offset_blend = lerpf(_lava_chase_offset_blend, 1.0 if _lava_chase_active else 0.0, clampf(delta * 3.8, 0.0, 1.0))

	follow_offset.x = lerpf(_base_follow_offset_x, hell_melt_horizontal_offset, _hell_melt_blend)
	follow_offset.x = lerpf(follow_offset.x, lava_chase_horizontal_offset, _lava_chase_offset_blend)
	var desired_vertical_offset: float = lerpf(target_vertical_offset + scenic_vertical_offset, heaven_ascent_vertical_offset, _heaven_ascent_blend)
	desired_vertical_offset = lerpf(desired_vertical_offset, 28.0, _hell_collapse_blend)
	desired_vertical_offset = lerpf(desired_vertical_offset, hell_melt_vertical_offset, _hell_melt_blend)
	var offset_alpha: float = 1.0 - exp(-3.8 * delta)
	follow_offset.y = lerpf(follow_offset.y, desired_vertical_offset, offset_alpha)
	var desired_tilt: float = heaven_ascent_tilt_rad * _heaven_ascent_blend + 0.055 * _hell_collapse_blend
	desired_tilt = lerpf(desired_tilt, 0.0, _hell_melt_blend)
	rotation = lerpf(rotation, desired_tilt, offset_alpha)
	
	var target_pos: Vector2 = target.global_position + follow_offset
	
	# Smooth velocity input before computing lookahead & speed zoom so tiny bump jitter
	# never flickers camera lead or lens scale.
	var current_speed: float = 0.0
	if target is RigidBody2D:
		var vel: Vector2 = (target as RigidBody2D).linear_velocity
		_smoothed_vel = _smoothed_vel.lerp(vel, 1.0 - exp(-6.8 * delta))
		var min_vy_look: float = lerpf(-52.0, -145.0, _heaven_ascent_blend)
		var vy_gain: float = lerpf(0.06, 0.14, _heaven_ascent_blend)
		var lookahead: Vector2 = Vector2(clampf(_smoothed_vel.x * lookahead_factor, -80.0, max_lookahead), clampf(_smoothed_vel.y * vy_gain, min_vy_look, 52.0))
		target_pos += lookahead * (1.0 - _hell_melt_blend)
		current_speed = _smoothed_vel.length()

	# Ease the lens out at speed (capped, smoothed) so acceleration reads as a sense of velocity
	# rather than a jarring zoom snap; eases back in again when the vehicle slows or stops.
	var speed_ratio: float = clampf(current_speed / zoom_speed_reference, 0.0, 1.0)
	# Speed zoom eases OUT (smaller zoom) at speed, floored at 0.85; transition offsets layer on top.
	var speed_zoom_scalar: float = maxf(0.85, (base_zoom - speed_ratio * max_zoom_out) * scenic_zoom_mult)
	var target_zoom_scalar: float = speed_zoom_scalar + heaven_ascent_zoom_delta * _heaven_ascent_blend + 0.06 * _hell_collapse_blend + hell_melt_zoom_delta * _hell_melt_blend
	var eff_zoom_speed: float = lerpf(zoom_smoothing_speed, 4.6, maxf(maxf(_heaven_ascent_blend, _hell_collapse_blend), _hell_melt_blend))
	var smoothed_zoom_scalar: float = lerpf(get_gameplay_zoom() - _last_nitro_punch_offset, target_zoom_scalar, 1.0 - exp(-eff_zoom_speed * delta))

	# Nitro punch: a short-lived decaying kick layered directly on top of the smoothed speed
	# zoom (bypassing its slow lerp) so the boost reads as an instant tactile yank, fading
	# back out over roughly a third of a second.
	var punch_offset: float = 0.0
	if _nitro_punch_active > 0.0:
		_nitro_punch_time += delta * 9.0
		_nitro_punch_active = maxf(0.0, _nitro_punch_active - delta * 3.2)
		punch_offset = -sin(clampf(_nitro_punch_time, 0.0, PI)) * 0.045 * _nitro_punch_active
	_last_nitro_punch_offset = punch_offset

	var new_zoom_scalar: float = smoothed_zoom_scalar + punch_offset
	_frame_zoom = lerpf(_frame_zoom, _frame_zoom_target, 1.0 - exp(-zoom_smoothing_speed * delta))
	_set_gameplay_zoom(new_zoom_scalar)
	
	# Smoothly track horizontal motion with exponential damping while calming vertical terrain bobbing
	var eff_follow_speed: float = lerpf(follow_smoothing_speed, follow_smoothing_speed * 1.45, maxf(_hell_collapse_blend, _hell_melt_blend))
	global_position.x = lerpf(global_position.x, target_pos.x, 1.0 - exp(-(eff_follow_speed * 1.08) * delta))
	global_position.y = lerpf(global_position.y, target_pos.y, 1.0 - exp(-(eff_follow_speed * 0.62) * delta))

	# Heaven's sustained gentle float: a slow sway layered on top of normal following, separate
	# from the trauma shake system below (this is a serene drift, not an impact response).
	if _heaven_ambient_float:
		_heaven_float_time += delta
		global_position.y += sin(_heaven_float_time * 0.7) * 3.0
		global_position.x += cos(_heaven_float_time * 0.5) * 2.0

	# Apply subtle trauma screen shake on hard landing / crash. Hell's ambient unrest sets a
	# floor under the *shake magnitude* (not the decaying trauma value itself), so a landing or
	# portal slam while in Hell still spikes and decays naturally, just settling back down to
	# a persistent low shake instead of all the way to stillness.
	# Progressive fall shake: escalates steadily as the airborne car drops closer to the lava basin,
	# then transitions seamlessly into a sharp lava-contact pulse that settles within the first third of melt.
	if _hell_fall_active:
		_hell_fall_elapsed += delta
		var fall_t: float = clampf(_hell_fall_elapsed / _hell_fall_duration, 0.0, 1.0)
		var fall_floor: float = lerpf(0.14, 0.52, pow(fall_t, 1.85))
		trauma = clampf(maxf(trauma, fall_floor), 0.0, 0.55)

	if _hell_melt_shimmer_active:
		_hell_melt_shimmer_time += delta
		var fade_w: float = clampf(1.0 - maxf(0.0, _hell_melt_shimmer_time - 2.4) / 0.6, 0.0, 1.0)
		var shim_mag: float = 1.65 * fade_w
		global_position += Vector2(sin(_hell_melt_shimmer_time * 28.0) * shim_mag, cos(_hell_melt_shimmer_time * 34.0) * shim_mag * 0.8)

	var chase_floor: float = 0.0
	if _lava_chase_active:
		_lava_chase_time += delta
		chase_floor = 0.22 + 0.08 * sin(_lava_chase_time * 7.5)

	var effective_trauma: float = maxf(trauma, maxf(_hell_ambient_unrest, chase_floor))
	if effective_trauma > 0.0:
		_trauma_time += delta * 25.0
		var shake_mag: float = effective_trauma * effective_trauma * 7.0 # Max 7 px subtle shake
		var shake_offset := Vector2(sin(_trauma_time * 1.7) * shake_mag, cos(_trauma_time * 2.3) * shake_mag)
		global_position += shake_offset
		# During melt focus, ring out the contact impact over ~0.68s so the camera holds completely steady afterward.
		var decay_rate: float = lerpf(1.05, 2.35, trauma) if _hell_melt_active else lerpf(1.1, 3.6, trauma)
		trauma = maxf(0.0, trauma - delta * decay_rate)

	_apply_phone_offset()
