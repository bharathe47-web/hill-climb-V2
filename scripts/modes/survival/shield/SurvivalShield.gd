class_name SurvivalShield
extends Node2D

## SurvivalShield: Gemstone collection + manual 10-second Purple Gem Crystal Shield.
##
## Parented to the Survival vehicle so the crystal dome, outer glow, ground energy
## ring and floating particles follow its movement and slope rotation automatically.
## Owns gem progress (0/5), single stored charge, 10s timer, shield VFX and audio.
## Obstacles ask `is_protecting()` / `absorb_impact()` before applying damage.

signal gems_changed(current: int, required: int)
signal charge_ready_changed(ready: bool)
signal state_changed(ready: bool, active: bool, remaining: float)
signal activated(duration: float)
signal deactivated(expired: bool)

const GEMS_REQUIRED: int = 5
const DURATION: float = 10.0
const IMPACT_COOLDOWN: float = 0.24

# Collected Purple Gem Crystal Shield assets (reused from /111/effects)
const DOME_SHADER: Shader = preload("res://scripts/shaders/gem_crystal_dome.gdshader")
const SEMICIRCLE_GLOW_SHADER: Shader = preload("res://scripts/shaders/semicircle_glow.gdshader")
const SEMICIRCLE_GLASS_SHADER: Shader = preload("res://scripts/shaders/semicircle_glass.gdshader")
static var DOME_RIM_TEX: Texture2D:
	get: return ModeArt.tex("res://assets/effects/survival/gem_shield/shield_white_rim.webp")
static var DOME_GLASS_TEX: Texture2D:
	get: return ModeArt.tex("res://assets/effects/survival/gem_shield/bubble_shield.webp")
static var FACET_PATTERN_TEX: Texture2D:
	get: return ModeArt.tex("res://assets/effects/survival/gem_shield/crystal_facet_pattern.webp")
static var GROUND_AURA_SHEET: Texture2D:
	get: return ModeArt.tex("res://assets/effects/survival/gem_shield/ground_aura_sheet.webp")
static var ACTIVATION_BURST_SHEET: Texture2D:
	get: return ModeArt.tex("res://assets/effects/survival/gem_shield/activation_burst_sheet.webp")
static var GLOW_RING_TEX: Texture2D:
	get: return ModeArt.tex("res://assets/effects/survival/gem_shield/glow_ring.webp")
static var SOFT_GLOW_TEX: Texture2D:
	get: return ModeArt.tex("res://assets/effects/survival/gem_shield/soft_glow_dot.webp")
static var STAR_SPARKLE_TEX: Texture2D:
	get: return ModeArt.tex("res://assets/effects/survival/gem_shield/star_sparkle_4pt.webp")
static var STAR_FLARE_TEX: Texture2D:
	get: return ModeArt.tex("res://assets/effects/survival/gem_shield/star_sparkle_flare.webp")
static var CRYSTAL_SHARD_TEX: Texture2D:
	get: return ModeArt.tex("res://assets/effects/survival/gem_shield/crystal_cluster_purple.png")
static var PINK_SHARD_SHEET: Texture2D:
	get: return ModeArt.tex("res://assets/effects/survival/gem_shield/crystal_shard_pink_sheet.webp")
static var GEM_SHARD_VIOLET_TEX: Texture2D:
	get: return ModeArt.tex("res://assets/effects/survival/gem_shield/crystal_shard_violet.webp")

# Existing obstacle impact & deflection assets (preserved)
static var HIT_FLASH_TEX: Texture2D:
	get: return ModeArt.tex("res://assets/effects/survival/shield/shield_hit_flash.webp")
static var IMPACT_RING_TEX: Texture2D:
	get: return ModeArt.tex("res://assets/effects/survival/shield/shield_impact_ring.webp")
static var SPARK_TEX: Texture2D:
	get: return ModeArt.tex("res://assets/effects/survival/shield/shield_spark_particles.webp")
static var BOUNCE_TEX: Texture2D:
	get: return ModeArt.tex("res://assets/effects/survival/shield/obstacle_bounce_effect.webp")
static var DEFLECT_FLASH_TEX: Texture2D:
	get: return ModeArt.tex("res://assets/effects/survival/shield/obstacle_deflect_flash.webp")
static var DUST_TEX: Texture2D:
	get: return ModeArt.tex("res://assets/effects/survival/shield/obstacle_dust_effect.webp")
static var TRAIL_TEX: Texture2D:
	get: return ModeArt.tex("res://assets/effects/survival/shield/obstacle_deflect_trail.webp")

const SFX_ACTIVATE: AudioStream = preload("res://assets/audio/survival/sfx/shield/shield_activate.wav")
const SFX_IMPACT: AudioStream = preload("res://assets/audio/survival/sfx/shield/shield_impact.wav")
const SFX_DEACTIVATE: AudioStream = preload("res://assets/audio/survival/sfx/shield/shield_deactivate.wav")
const SFX_EXPIRE: AudioStream = preload("res://assets/audio/survival/sfx/shield/shield_expire.wav")

# Content bounding boxes inside source textures for pixel-accurate elliptical alignment.
const RIM_CONTENT_DIAMETER: float = 541.0
const GLASS_CONTENT_SIZE := Vector2(1216.0, 1190.0)
const GLASS_CONTENT_SHIFT := Vector2(8.5, -44.5)
const GLOW_RING_CONTENT_SIZE := Vector2(461.0, 475.0)
const GLOW_RING_CONTENT_DIAMETER: float = 468.0
const SOFT_GLOW_CONTENT_DIAMETER: float = 354.0
const AURA_CELL_SIZE := Vector2(128.0, 128.0)
const AURA_RING_WIDTH: float = 53.0
const AURA_BASE_OFFSET_Y: float = 53.0
const BURST_CELL_SIZE := Vector2(128.0, 128.0)
const MIN_SEMICIRCLE_RADIUS: float = 96.0
const DEFAULT_VEHICLE_BOUNDS := Rect2(-64.0, -44.0, 128.0, 84.0)

static var _ground_aura_frames: SpriteFrames
static var _activation_burst_frames: SpriteFrames
static var _violet_shard_atlas: AtlasTexture
static var _pink_shard_atlas: AtlasTexture
static var _additive_mat: CanvasItemMaterial
static var _semicircle_glow_mat: ShaderMaterial
static var _semicircle_soft_glow_mat: ShaderMaterial
static var _semicircle_glass_mat: ShaderMaterial

## Kept for inspector compatibility; actual dome size adapts automatically to the parent vehicle.
@export var bubble_scale: Vector2 = Vector2(1.0, 1.0)
@export var bubble_offset: Vector2 = Vector2.ZERO

var gems: int = 0
var has_charge: bool = false
var is_active: bool = false
var time_remaining: float = 0.0

# Visual hierarchy nodes
var _ground_root: Node2D
var _ground_aura_glow: Sprite2D
var _ground_energy_ring: Sprite2D
var _ground_aura_anim: AnimatedSprite2D

var _dome_root: Node2D
var _outer_neon_glow: Sprite2D
var _outer_rim_halo: Sprite2D
var _crystal_dome: Sprite2D
var _bubble_glass: Sprite2D
var _rim_pulse_ring: Sprite2D
var _dome_material: ShaderMaterial

var _particles_root: Node2D
var _shard_particles: CPUParticles2D
var _pink_shard_particles: CPUParticles2D
var _sparkle_particles: CPUParticles2D
var _glow_dot_particles: CPUParticles2D

var _activation_burst_fx: AnimatedSprite2D
var _activation_flash: Sprite2D

var _audio_activate: AudioStreamPlayer
var _audio_impact: AudioStreamPlayer
var _audio_deactivate: AudioStreamPlayer

var _time: float = 0.0
var _impact_cooldown: float = 0.0
var _last_display_second: int = -1
var _particles_fade_timer: float = 0.0
var _transition_tween: Tween
var _impact_flash_tween: Tween

# Computed vehicle-fitted 180-degree semicircle layout in SurvivalShield local space.
# _dome_center lies at the flat base center (cx, ground_y) of the semicircle.
var _dome_center: Vector2 = Vector2.ZERO
var _dome_radius: float = MIN_SEMICIRCLE_RADIUS
var _dome_half_size: Vector2 = Vector2(MIN_SEMICIRCLE_RADIUS, MIN_SEMICIRCLE_RADIUS)
var _ground_y: float = 40.0
var _dome_scale_vec: Vector2 = Vector2.ONE
var _glass_scale_vec: Vector2 = Vector2.ONE
var _glass_offset_vec: Vector2 = Vector2.ZERO
var _outer_glow_base_scale: Vector2 = Vector2.ONE
var _rim_halo_base_scale: Vector2 = Vector2.ONE
var _rim_pulse_base_scale: Vector2 = Vector2.ONE
var _ground_glow_base_scale: Vector2 = Vector2.ONE
var _ground_ring_base_scale: Vector2 = Vector2.ONE
var _ground_anim_base_scale: Vector2 = Vector2.ONE

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_PAUSABLE
	add_to_group("survival_shield")
	z_index = 0
	# Place early in vehicle child order so GroundEnergyRoot (z=0) renders behind wheels/body,
	# while DomeRoot/ParticlesRoot use explicit absolute z_index (10..14) above the vehicle.
	var parent_node := get_parent()
	if is_instance_valid(parent_node):
		parent_node.call_deferred("move_child", self, 0)

	_ensure_visuals()
	_build_audio()
	_refresh_vehicle_dome_layout()
	if is_active:
		_play_activation_sequence()
	else:
		_hide_all_visuals_immediately()
	_emit_state()

func _exit_tree() -> void:
	_kill_tweens()

func _process(delta: float) -> void:
	_impact_cooldown = maxf(0.0, _impact_cooldown - delta)
	_time += delta

	if is_active:
		time_remaining = maxf(0.0, time_remaining - delta)
		_animate_active()
		var display_second := int(ceilf(time_remaining))
		if display_second != _last_display_second:
			_last_display_second = display_second
			_emit_state()
		if time_remaining <= 0.0:
			_finish_active(true)
	elif _particles_fade_timer > 0.0:
		_particles_fade_timer = maxf(0.0, _particles_fade_timer - delta)
		if _particles_fade_timer <= 0.0 and is_instance_valid(_particles_root):
			_particles_root.visible = false

## Returns true while the crystal dome is actively protecting the vehicle.
func is_protecting() -> bool:
	return is_active and time_remaining > 0.0

## Adds one gem. At 5 gems a single charge becomes ready and gem progress resets.
## Extra gems collected while a charge is already ready are kept (capped at 5)
## instead of being silently consumed.
func collect_gem() -> bool:
	if gems >= GEMS_REQUIRED:
		return false

	gems += 1
	gems_changed.emit(gems, GEMS_REQUIRED)

	if gems >= GEMS_REQUIRED and not has_charge:
		has_charge = true
		gems = 0
		gems_changed.emit(gems, GEMS_REQUIRED)
		_play_unlock()
		charge_ready_changed.emit(true)
		_emit_state()
		return true

	_emit_state()
	return false

## Manually activates the stored charge. Never auto-activates.
func activate() -> bool:
	if not has_charge or is_active:
		return false

	has_charge = false
	is_active = true
	time_remaining = DURATION
	_last_display_second = -1
	_time = 0.0
	_particles_fade_timer = 0.0
	charge_ready_changed.emit(false)

	_refresh_vehicle_dome_layout()
	_play_activation_sequence()
	_play_activate()
	activated.emit(DURATION)
	_emit_state()
	return true

## Called by obstacles / the controller when something strikes the shield.
## Returns true when the impact was absorbed (obstacle must not deal damage).
func absorb_impact(world_position: Vector2) -> bool:
	if not is_protecting():
		return false
	if _impact_cooldown > 0.0:
		return true
	_impact_cooldown = IMPACT_COOLDOWN
	_play_impact()
	_spawn_impact_effects(world_position)
	_flash_dome()
	return true

## Fully clears shield state, timer, visuals and gem progress (run reset / game over).
func reset_run(play_sound: bool = false) -> void:
	if is_active and play_sound:
		_play_deactivate()
	is_active = false
	time_remaining = 0.0
	_last_display_second = -1
	gems = 0
	has_charge = false
	_impact_cooldown = 0.0
	_particles_fade_timer = 0.0
	_kill_tweens()
	_hide_all_visuals_immediately()
	_emit_state()
	gems_changed.emit(gems, GEMS_REQUIRED)
	charge_ready_changed.emit(false)

func _finish_active(expired: bool) -> void:
	if not is_active:
		return
	is_active = false
	time_remaining = 0.0
	_last_display_second = -1
	_play_deactivation_sequence()
	if expired:
		_play_expire()
	else:
		_play_deactivate()
	deactivated.emit(expired)
	_check_pending_charge()
	_emit_state()

## If gems were banked while a charge was already ready, they become the next
## charge once the current shield finishes. Still only one stored charge.
func _check_pending_charge() -> void:
	if not has_charge and gems >= GEMS_REQUIRED:
		has_charge = true
		gems = 0
		gems_changed.emit(gems, GEMS_REQUIRED)
		_play_unlock()
		charge_ready_changed.emit(true)

# =========================================================================
# VISUAL TREE CONSTRUCTION & VEHICLE-ADAPTIVE SCALING
# =========================================================================

func _ensure_visuals() -> void:
	var add_mat := _get_additive_material()

	# 1. Ground Energy Root (behind car body & wheels, above terrain)
	_ground_root = _get_or_create_node2d(self, "GroundEnergyRoot")
	_ground_root.z_index = 0
	_ground_root.z_as_relative = false

	_ground_aura_glow = _get_or_create_sprite(_ground_root, "GroundAuraGlow")
	_ground_aura_glow.texture = SOFT_GLOW_TEX
	_ground_aura_glow.material = add_mat
	_ground_aura_glow.modulate = Color(0.72, 0.22, 1.0, 0.45)

	_ground_energy_ring = _get_or_create_sprite(_ground_root, "GroundEnergyRing")
	_ground_energy_ring.texture = GLOW_RING_TEX
	_ground_energy_ring.material = add_mat
	_ground_energy_ring.modulate = Color(0.95, 0.35, 1.0, 0.85)

	_ground_aura_anim = _get_or_create_anim_sprite(_ground_root, "GroundAuraAnimated")
	_ground_aura_anim.sprite_frames = _get_ground_aura_frames()
	_ground_aura_anim.material = add_mat
	_ground_aura_anim.modulate = Color(0.88, 0.34, 1.0, 0.42)

	# 2. Main Dome & Outer Glow Root (above car body, driver, and wheels)
	_dome_root = _get_or_create_node2d(self, "DomeRoot")
	_dome_root.z_index = 10
	_dome_root.z_as_relative = false

	_outer_neon_glow = _get_or_create_sprite(_dome_root, "OuterNeonGlow")
	_outer_neon_glow.texture = SOFT_GLOW_TEX
	_outer_neon_glow.material = _get_semicircle_soft_glow_material()
	_outer_neon_glow.z_index = 10
	_outer_neon_glow.z_as_relative = false
	_outer_neon_glow.modulate = Color(0.70, 0.16, 1.0, 0.24)

	_outer_rim_halo = _get_or_create_sprite(_dome_root, "OuterRimHalo")
	_outer_rim_halo.texture = GLOW_RING_TEX
	_outer_rim_halo.material = _get_semicircle_glow_material()
	_outer_rim_halo.z_index = 10
	_outer_rim_halo.z_as_relative = false
	_outer_rim_halo.modulate = Color(0.92, 0.32, 1.0, 0.56)

	_crystal_dome = _get_or_create_sprite(_dome_root, "CrystalDome")
	_crystal_dome.texture = DOME_RIM_TEX
	_crystal_dome.z_index = 11
	_crystal_dome.z_as_relative = false
	if _dome_material == null:
		_dome_material = ShaderMaterial.new()
		_dome_material.shader = DOME_SHADER
		_dome_material.set_shader_parameter("facet_tex", FACET_PATTERN_TEX)
		_dome_material.set_shader_parameter("center_transparency", 0.13)
	_crystal_dome.material = _dome_material

	_bubble_glass = _get_or_create_sprite(_dome_root, "BubbleGlass")
	_bubble_glass.texture = DOME_GLASS_TEX
	_bubble_glass.material = _get_semicircle_glass_material()
	_bubble_glass.z_index = 12
	_bubble_glass.z_as_relative = false
	_bubble_glass.modulate = Color(0.9, 0.62, 1.0, 0.14)

	_rim_pulse_ring = _get_or_create_sprite(_dome_root, "RimPulseRing")
	_rim_pulse_ring.texture = GLOW_RING_TEX
	_rim_pulse_ring.material = _get_semicircle_glow_material()
	_rim_pulse_ring.z_index = 12
	_rim_pulse_ring.z_as_relative = false
	_rim_pulse_ring.modulate = Color(0.94, 0.48, 1.0, 0.0)

	# 3. Floating Crystal Shards, 4-Point Star Sparkles & Glow Dots
	_particles_root = _get_or_create_node2d(self, "ParticlesRoot")
	_particles_root.z_index = 13
	_particles_root.z_as_relative = false

	_shard_particles = _configure_cpu_particles(
		_particles_root, "CrystalShardsParticles",
		_get_violet_shard_atlas(), null,
		7, 1.65, 0.28, 0.48,
		-16.0, 12.0, 26.0, 48.0,
		_make_violet_fade_gradient()
	)

	_pink_shard_particles = _configure_cpu_particles(
		_particles_root, "PinkCrystalShardsParticles",
		_get_pink_shard_atlas(), null,
		5, 1.45, 0.32, 0.54,
		-12.0, 10.0, 22.0, 40.0,
		_make_magenta_fade_gradient()
	)

	_sparkle_particles = _configure_cpu_particles(
		_particles_root, "StarSparklesParticles",
		STAR_SPARKLE_TEX, add_mat,
		9, 1.15, 0.032, 0.078,
		-6.0, 6.0, 20.0, 45.0,
		_make_sparkle_gradient()
	)

	_glow_dot_particles = _configure_cpu_particles(
		_particles_root, "GlowDotsParticles",
		SOFT_GLOW_TEX, add_mat,
		10, 1.35, 0.018, 0.044,
		-18.0, 10.0, 0.0, 0.0,
		_make_violet_fade_gradient()
	)

	# 4. Activation / Dissolution Burst & Flash
	_activation_burst_fx = _get_or_create_anim_sprite(self, "ActivationBurstFX")
	_activation_burst_fx.sprite_frames = _get_activation_burst_frames()
	_activation_burst_fx.material = add_mat
	_activation_burst_fx.z_index = 14
	_activation_burst_fx.z_as_relative = false
	_activation_burst_fx.visible = false
	if not _activation_burst_fx.animation_finished.is_connected(_on_activation_burst_finished):
		_activation_burst_fx.animation_finished.connect(_on_activation_burst_finished)

	_activation_flash = _get_or_create_sprite(self, "ActivationFlash")
	_activation_flash.texture = STAR_FLARE_TEX
	_activation_flash.material = add_mat
	_activation_flash.z_index = 14
	_activation_flash.z_as_relative = false
	_activation_flash.visible = false

func _refresh_vehicle_dome_layout() -> void:
	var bounds := _measure_parent_vehicle_bounds()
	# Semicircle base center sits at the vehicle's horizontal center and ground/wheel bottom level.
	var base_in_parent := Vector2(bounds.get_center().x, bounds.end.y + 3.0)
	_dome_center = (base_in_parent - position) + bubble_offset
	_ground_y = _dome_center.y

	# True 180-degree semicircle radius R encloses every corner (dx, dy above base) with 12% clearance.
	var half_w := bounds.size.x * 0.5
	var full_h := maxf(base_in_parent.y - bounds.position.y, 1.0)
	var corner_dist := sqrt(half_w * half_w + full_h * full_h)
	var r := maxf(corner_dist * 1.12, MIN_SEMICIRCLE_RADIUS) * maxf(bubble_scale.x, bubble_scale.y)
	_dome_radius = r
	_dome_half_size = Vector2(r, r)

	var diameter := Vector2(r * 2.0, r * 2.0)
	_dome_scale_vec = diameter / RIM_CONTENT_DIAMETER
	_glass_scale_vec = diameter / GLASS_CONTENT_SIZE
	_glass_offset_vec = Vector2(
		GLASS_CONTENT_SHIFT.x * _glass_scale_vec.x,
		GLASS_CONTENT_SHIFT.y * _glass_scale_vec.y
	)
	var glow_diam := r * 2.48 / SOFT_GLOW_CONTENT_DIAMETER
	_outer_glow_base_scale = Vector2(glow_diam, glow_diam)
	var halo_diam := r * 2.12 / GLOW_RING_CONTENT_DIAMETER
	_rim_halo_base_scale = Vector2(halo_diam, halo_diam)
	var pulse_diam := r * 2.0 / GLOW_RING_CONTENT_DIAMETER
	_rim_pulse_base_scale = Vector2(pulse_diam, pulse_diam)

	# Keep the ground energy strip tight along the flat semicircle chord without bulging underground.
	var ground_width := r * 1.96
	var ground_height := clampf(r * 0.16, 16.0, 26.0)
	_ground_glow_base_scale = Vector2(ground_width * 1.10 / SOFT_GLOW_CONTENT_DIAMETER, ground_height * 1.25 / SOFT_GLOW_CONTENT_DIAMETER)
	_ground_ring_base_scale = Vector2(ground_width / GLOW_RING_CONTENT_SIZE.x, ground_height / GLOW_RING_CONTENT_SIZE.y)
	var anim_sx := ground_width * 0.90 / AURA_RING_WIDTH
	var anim_sy := clampf(anim_sx * 0.14, 0.18, 0.36)
	_ground_anim_base_scale = Vector2(anim_sx, anim_sy)

	if is_instance_valid(_dome_root):
		_dome_root.position = _dome_center
	if is_instance_valid(_crystal_dome):
		_crystal_dome.scale = _dome_scale_vec
	if is_instance_valid(_outer_rim_halo):
		_outer_rim_halo.scale = _rim_halo_base_scale
	if is_instance_valid(_outer_neon_glow):
		_outer_neon_glow.scale = _outer_glow_base_scale
	if is_instance_valid(_bubble_glass):
		_bubble_glass.scale = _glass_scale_vec
		_bubble_glass.position = _glass_offset_vec
	if is_instance_valid(_rim_pulse_ring):
		_rim_pulse_ring.scale = _rim_pulse_base_scale

	if is_instance_valid(_ground_root):
		_ground_root.position = Vector2(_dome_center.x, _ground_y)
	if is_instance_valid(_ground_aura_glow):
		_ground_aura_glow.scale = _ground_glow_base_scale
	if is_instance_valid(_ground_energy_ring):
		_ground_energy_ring.scale = _ground_ring_base_scale
	if is_instance_valid(_ground_aura_anim):
		_ground_aura_anim.scale = _ground_anim_base_scale
		_ground_aura_anim.position = Vector2(0.0, -AURA_BASE_OFFSET_Y * _ground_anim_base_scale.y * 0.72)

	if is_instance_valid(_particles_root):
		_particles_root.position = _dome_center
	_update_particle_emission_points()

	var burst_center := Vector2(_dome_center.x, _ground_y - r * 0.42)
	if is_instance_valid(_activation_burst_fx):
		_activation_burst_fx.position = burst_center
	if is_instance_valid(_activation_flash):
		_activation_flash.position = burst_center

func _measure_parent_vehicle_bounds() -> Rect2:
	var veh := get_parent() as Node2D
	if not is_instance_valid(veh):
		return DEFAULT_VEHICLE_BOUNDS

	var has_rect := false
	var combined := Rect2()

	# Include BodySprite and open-top DriverRig character (if not clipped inside BodySprite).
	var body := veh.get_node_or_null("BodySprite") as Sprite2D
	if is_instance_valid(body) and body.texture != null:
		combined = _sprite_rect_in_ancestor(body, veh)
		has_rect = true
		var rig := body.get_node_or_null("DriverRig")
		if is_instance_valid(rig) and rig is CanvasItem and (rig as CanvasItem).clip_children == CanvasItem.CLIP_CHILDREN_DISABLED:
			var char_sprite := rig.get_node_or_null("Character") as Sprite2D
			if is_instance_valid(char_sprite) and char_sprite.texture != null:
				combined = combined.merge(_sprite_rect_in_ancestor(char_sprite, veh))

	var exhaust := veh.get_node_or_null("ExhaustPipe") as Sprite2D
	if is_instance_valid(exhaust) and exhaust.visible and exhaust.texture != null:
		var er := _sprite_rect_in_ancestor(exhaust, veh)
		combined = er if not has_rect else combined.merge(er)
		has_rect = true

	# Include both wheels (visual sprites + collision circle radii).
	for w_name in ["RearWheel", "FrontWheel"]:
		var wheel := veh.get_node_or_null(w_name) as Node2D
		if not is_instance_valid(wheel):
			continue
		for child in wheel.get_children():
			if child is Sprite2D and (child as Sprite2D).visible and (child as Sprite2D).texture != null:
				var wr := _sprite_rect_in_ancestor(child as Sprite2D, veh)
				combined = wr if not has_rect else combined.merge(wr)
				has_rect = true
			elif child is CollisionShape2D and (child as CollisionShape2D).shape is CircleShape2D:
				var cs := child as CollisionShape2D
				var radius := (cs.shape as CircleShape2D).radius * maxf(absf(cs.scale.x), absf(cs.scale.y))
				var w_center := wheel.position + cs.position
				var cr := Rect2(w_center - Vector2(radius, radius), Vector2(radius * 2.0, radius * 2.0))
				combined = cr if not has_rect else combined.merge(cr)
				has_rect = true

	var chassis_cs := veh.get_node_or_null("ChassisCollision") as CollisionShape2D
	if is_instance_valid(chassis_cs) and chassis_cs.shape is RectangleShape2D:
		var sz := (chassis_cs.shape as RectangleShape2D).size * Vector2(absf(chassis_cs.scale.x), absf(chassis_cs.scale.y))
		var ch_rect := Rect2(chassis_cs.position - sz * 0.5, sz)
		combined = ch_rect if not has_rect else combined.merge(ch_rect)
		has_rect = true

	return combined if has_rect else DEFAULT_VEHICLE_BOUNDS

func _sprite_rect_in_ancestor(sprite: Sprite2D, ancestor: Node2D) -> Rect2:
	var local_rect := sprite.get_rect()
	var xf := Transform2D.IDENTITY
	var cur: Node = sprite
	while cur != null and cur != ancestor:
		if cur is Node2D:
			xf = (cur as Node2D).transform * xf
		cur = cur.get_parent()
	var p0 := xf * local_rect.position
	var p1 := xf * Vector2(local_rect.end.x, local_rect.position.y)
	var p2 := xf * Vector2(local_rect.position.x, local_rect.end.y)
	var p3 := xf * local_rect.end
	var min_p := Vector2(minf(minf(p0.x, p1.x), minf(p2.x, p3.x)), minf(minf(p0.y, p1.y), minf(p2.y, p3.y)))
	var max_p := Vector2(maxf(maxf(p0.x, p1.x), maxf(p2.x, p3.x)), maxf(maxf(p0.y, p1.y), maxf(p2.y, p3.y)))
	return Rect2(min_p, max_p - min_p)

func _update_particle_emission_points() -> void:
	var rim_pts := PackedVector2Array()
	var inner_pts := PackedVector2Array()
	const ARC_SAMPLES := 19
	# Emit particles along the upper 180-degree semicircular arc (PI..TAU, y <= 0) only.
	for i in ARC_SAMPLES:
		var t := float(i) / float(ARC_SAMPLES - 1)
		var angle := lerpf(PI, TAU, t)
		var dir := Vector2(cos(angle), sin(angle))
		rim_pts.append(dir * _dome_radius * 0.96)
		inner_pts.append(dir * _dome_radius * 0.80)

	for p in [_shard_particles, _pink_shard_particles]:
		if is_instance_valid(p):
			p.emission_shape = CPUParticles2D.EMISSION_SHAPE_POINTS
			p.emission_points = inner_pts
	for p in [_sparkle_particles, _glow_dot_particles]:
		if is_instance_valid(p):
			p.emission_shape = CPUParticles2D.EMISSION_SHAPE_POINTS
			p.emission_points = rim_pts

# =========================================================================
# ACTIVATION, ANIMATION & DEACTIVATION SEQUENCES
# =========================================================================

func _play_activation_sequence() -> void:
	_kill_tweens()

	# 1. Activation burst + bright purple flash
	if is_instance_valid(_activation_flash):
		_activation_flash.visible = true
		_activation_flash.scale = Vector2(0.18, 0.18)
		_activation_flash.modulate = Color(0.95, 0.55, 1.0, 0.95)
		_activation_flash.rotation = 0.0
	if is_instance_valid(_activation_burst_fx):
		_activation_burst_fx.visible = true
		var burst_scale := maxf(_dome_half_size.x, _dome_half_size.y) * 2.2 / BURST_CELL_SIZE.x
		_activation_burst_fx.scale = Vector2(burst_scale * 0.72, burst_scale * 0.72)
		_activation_burst_fx.modulate = Color(0.95, 0.48, 1.0, 0.92)
		_activation_burst_fx.frame = 0
		_activation_burst_fx.play(&"burst")

	# 2. Crystal Dome + Outer Glow
	if is_instance_valid(_dome_root):
		_dome_root.visible = true
		_dome_root.scale = Vector2(0.32, 0.32)
	if is_instance_valid(_dome_material):
		_dome_material.set_shader_parameter("dome_opacity", 0.0)
		_dome_material.set_shader_parameter("flash_boost", 1.35)
	if is_instance_valid(_bubble_glass):
		_bubble_glass.modulate = Color(0.9, 0.62, 1.0, 0.0)
	if is_instance_valid(_outer_neon_glow):
		_outer_neon_glow.modulate = Color(0.74, 0.2, 1.0, 0.0)
	if is_instance_valid(_outer_rim_halo):
		_outer_rim_halo.modulate = Color(0.92, 0.35, 1.0, 0.0)
	if is_instance_valid(_rim_pulse_ring):
		_rim_pulse_ring.modulate = Color(0.94, 0.48, 1.0, 0.0)

	# 3. Ground Energy Ring
	if is_instance_valid(_ground_root):
		_ground_root.visible = true
		_ground_root.scale = Vector2(0.35, 0.5)
		_ground_root.modulate = Color(1.0, 1.0, 1.0, 0.0)
	if is_instance_valid(_ground_aura_anim):
		_ground_aura_anim.play(&"aura")

	# 4. Floating Crystal Shards, Star Sparkles & Glow Dots
	if is_instance_valid(_particles_root):
		_particles_root.visible = true
	for p in [_shard_particles, _pink_shard_particles, _sparkle_particles, _glow_dot_particles]:
		if is_instance_valid(p):
			p.restart()
			p.emitting = true

	# Smooth magical transformation tween
	_transition_tween = create_tween()
	_transition_tween.set_parallel(true)

	if is_instance_valid(_dome_root):
		_transition_tween.tween_property(_dome_root, "scale", Vector2(1.06, 1.06), 0.19).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		_transition_tween.tween_property(_dome_root, "scale", Vector2.ONE, 0.14).set_delay(0.19).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)

	if is_instance_valid(_dome_material):
		_transition_tween.tween_method(_set_shader_opacity, 0.0, 1.0, 0.22).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		_transition_tween.tween_method(_set_shader_flash, 1.35, 0.0, 0.34).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)

	if is_instance_valid(_bubble_glass):
		_transition_tween.tween_property(_bubble_glass, "modulate:a", 0.14, 0.24)
	if is_instance_valid(_outer_neon_glow):
		_transition_tween.tween_property(_outer_neon_glow, "modulate:a", 0.24, 0.24)
	if is_instance_valid(_outer_rim_halo):
		_transition_tween.tween_property(_outer_rim_halo, "modulate:a", 0.54, 0.22)

	if is_instance_valid(_ground_root):
		_transition_tween.tween_property(_ground_root, "scale", Vector2.ONE, 0.24).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		_transition_tween.tween_property(_ground_root, "modulate:a", 1.0, 0.22)

	if is_instance_valid(_activation_flash):
		var flash_target := maxf(_dome_half_size.x, _dome_half_size.y) * 0.0052
		_transition_tween.tween_property(_activation_flash, "scale", Vector2(flash_target, flash_target), 0.24).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		_transition_tween.tween_property(_activation_flash, "rotation", 0.45, 0.26)
		_transition_tween.tween_property(_activation_flash, "modulate:a", 0.0, 0.26).set_delay(0.05)

	_transition_tween.chain().tween_callback(func():
		if is_instance_valid(_activation_flash):
			_activation_flash.visible = false
	)

func _animate_active() -> void:
	if not is_instance_valid(_dome_root):
		return
	var breathe := 1.0 + sin(_time * 3.2) * 0.018
	# Apply breathing after initial expansion finishes.
	if _time > 0.34:
		_dome_root.scale = Vector2(breathe, breathe)

	if is_instance_valid(_outer_neon_glow):
		_outer_neon_glow.scale = _outer_glow_base_scale * (1.0 + sin(_time * 2.8 + 0.6) * 0.035)
		if _time > 0.26:
			_outer_neon_glow.modulate.a = 0.20 + (sin(_time * 2.8) * 0.5 + 0.5) * 0.10

	if is_instance_valid(_outer_rim_halo):
		_outer_rim_halo.scale = _rim_halo_base_scale * (1.0 + sin(_time * 3.6) * 0.016)
		if _time > 0.26:
			_outer_rim_halo.modulate.a = 0.46 + (sin(_time * 3.6 + 0.4) * 0.5 + 0.5) * 0.18

	if is_instance_valid(_rim_pulse_ring):
		var progress := fmod(_time * 0.65, 1.0)
		_rim_pulse_ring.scale = _rim_pulse_base_scale * (0.98 + progress * 0.12)
		_rim_pulse_ring.modulate = Color(0.95, 0.46, 1.0, (1.0 - progress) * 0.26)

	if is_instance_valid(_ground_energy_ring):
		var ring_pulse := 1.0 + sin(_time * 3.8) * 0.03
		_ground_energy_ring.scale = _ground_ring_base_scale * ring_pulse
		_ground_energy_ring.modulate.a = 0.72 + (sin(_time * 3.8) * 0.5 + 0.5) * 0.22

	if is_instance_valid(_ground_aura_glow):
		_ground_aura_glow.modulate.a = 0.36 + (sin(_time * 2.9 + 0.5) * 0.5 + 0.5) * 0.16

func _play_deactivation_sequence() -> void:
	_kill_tweens()

	# Stop emitting new particles immediately; let existing particles finish fading smoothly.
	for p in [_shard_particles, _pink_shard_particles, _sparkle_particles, _glow_dot_particles]:
		if is_instance_valid(p):
			p.emitting = false
	_particles_fade_timer = 1.15

	if is_instance_valid(_activation_flash):
		_activation_flash.visible = false

	if is_instance_valid(_activation_burst_fx):
		_activation_burst_fx.visible = true
		var burst_scale := maxf(_dome_half_size.x, _dome_half_size.y) * 2.0 / BURST_CELL_SIZE.x
		_activation_burst_fx.scale = Vector2(burst_scale, burst_scale)
		_activation_burst_fx.modulate = Color(0.84, 0.36, 1.0, 0.55)
		_activation_burst_fx.frame = 0
		_activation_burst_fx.play(&"burst")

	var start_opacity := 1.0
	if is_instance_valid(_dome_material):
		start_opacity = float(_dome_material.get_shader_parameter("dome_opacity"))

	_transition_tween = create_tween()
	_transition_tween.set_parallel(true)

	if is_instance_valid(_dome_material):
		_transition_tween.tween_method(_set_shader_opacity, start_opacity, 0.0, 0.34).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	if is_instance_valid(_dome_root):
		_transition_tween.tween_property(_dome_root, "scale", Vector2(1.08, 1.08), 0.34).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	if is_instance_valid(_bubble_glass):
		_transition_tween.tween_property(_bubble_glass, "modulate:a", 0.0, 0.30)
	if is_instance_valid(_outer_neon_glow):
		_transition_tween.tween_property(_outer_neon_glow, "modulate:a", 0.0, 0.34)
	if is_instance_valid(_outer_rim_halo):
		_transition_tween.tween_property(_outer_rim_halo, "modulate:a", 0.0, 0.32)
	if is_instance_valid(_rim_pulse_ring):
		_transition_tween.tween_property(_rim_pulse_ring, "modulate:a", 0.0, 0.22)
	if is_instance_valid(_ground_root):
		_transition_tween.tween_property(_ground_root, "modulate:a", 0.0, 0.30)

	_transition_tween.chain().tween_callback(func():
		if is_active:
			return
		if is_instance_valid(_dome_root):
			_dome_root.visible = false
			_dome_root.scale = Vector2.ONE
		if is_instance_valid(_ground_root):
			_ground_root.visible = false
			_ground_root.scale = Vector2.ONE
		if is_instance_valid(_ground_aura_anim):
			_ground_aura_anim.stop()
	)

func _hide_all_visuals_immediately() -> void:
	if is_instance_valid(_dome_root):
		_dome_root.visible = false
		_dome_root.scale = Vector2.ONE
	if is_instance_valid(_dome_material):
		_dome_material.set_shader_parameter("dome_opacity", 0.0)
		_dome_material.set_shader_parameter("flash_boost", 0.0)
	if is_instance_valid(_bubble_glass):
		_bubble_glass.modulate.a = 0.0
	if is_instance_valid(_outer_neon_glow):
		_outer_neon_glow.modulate.a = 0.0
	if is_instance_valid(_outer_rim_halo):
		_outer_rim_halo.modulate.a = 0.0
	if is_instance_valid(_rim_pulse_ring):
		_rim_pulse_ring.modulate.a = 0.0
	if is_instance_valid(_ground_root):
		_ground_root.visible = false
		_ground_root.scale = Vector2.ONE
		_ground_root.modulate.a = 0.0
	if is_instance_valid(_ground_aura_anim):
		_ground_aura_anim.stop()
	if is_instance_valid(_particles_root):
		_particles_root.visible = false
	for p in [_shard_particles, _pink_shard_particles, _sparkle_particles, _glow_dot_particles]:
		if is_instance_valid(p):
			p.emitting = false
			p.restart()
	if is_instance_valid(_activation_burst_fx):
		_activation_burst_fx.stop()
		_activation_burst_fx.visible = false
	if is_instance_valid(_activation_flash):
		_activation_flash.visible = false

func _flash_dome() -> void:
	if not is_instance_valid(_dome_material):
		return
	if is_instance_valid(_impact_flash_tween) and _impact_flash_tween.is_valid():
		_impact_flash_tween.kill()
	_impact_flash_tween = create_tween()
	_impact_flash_tween.tween_method(_set_shader_flash, 0.0, 1.15, 0.05)
	_impact_flash_tween.tween_method(_set_shader_flash, 1.15, 0.0, 0.20)

func _set_shader_opacity(val: float) -> void:
	if is_instance_valid(_dome_material):
		_dome_material.set_shader_parameter("dome_opacity", val)

func _set_shader_flash(val: float) -> void:
	if is_instance_valid(_dome_material):
		_dome_material.set_shader_parameter("flash_boost", val)

func _kill_tweens() -> void:
	if is_instance_valid(_transition_tween) and _transition_tween.is_valid():
		_transition_tween.kill()
	if is_instance_valid(_impact_flash_tween) and _impact_flash_tween.is_valid():
		_impact_flash_tween.kill()

func _on_activation_burst_finished() -> void:
	if is_instance_valid(_activation_burst_fx):
		_activation_burst_fx.visible = false

# =========================================================================
# IMPACT DEFLECTION & AUDIO (PRESERVED)
# =========================================================================

func _spawn_impact_effects(world_position: Vector2) -> void:
	var local_pos := to_local(world_position)
	_spawn_burst(HIT_FLASH_TEX, local_pos, 0.55, 0.95, 0.24, 0.0, false, Color(0.95, 0.55, 1.0, 1.0))
	_spawn_burst(IMPACT_RING_TEX, local_pos, 0.22, 0.72, 0.30, 0.0, false, Color(0.88, 0.45, 1.0, 1.0))
	_spawn_burst(SPARK_TEX, local_pos, 0.32, 0.62, 0.28, randf_range(-0.4, 0.4), false, Color(1.0, 0.72, 1.0, 1.0))
	_spawn_burst(BOUNCE_TEX, world_position, 0.25, 0.62, 0.34, randf_range(-0.6, 0.6), true, Color.WHITE)
	_spawn_burst(DEFLECT_FLASH_TEX, world_position, 0.28, 0.75, 0.26, randf_range(-0.3, 0.3), true, Color(0.95, 0.65, 1.0, 1.0))
	_spawn_burst(DUST_TEX, world_position + Vector2(0.0, 10.0), 0.22, 0.45, 0.42, randf_range(-0.3, 0.3), true, Color.WHITE)
	_spawn_burst(TRAIL_TEX, world_position, 0.28, 0.70, 0.30, randf_range(-0.5, 0.5), true, Color(0.92, 0.58, 1.0, 1.0))

func _spawn_burst(tex: Texture2D, pos: Vector2, start_scale: float, end_scale: float, duration: float, rot: float, world_space: bool, tint: Color) -> void:
	var fx := Sprite2D.new()
	fx.texture = tex
	fx.rotation = rot
	fx.scale = Vector2(start_scale, start_scale)
	fx.modulate = tint
	fx.z_index = 14
	fx.z_as_relative = false
	if world_space:
		var root := _world_root()
		if is_instance_valid(root):
			root.add_child(fx)
			fx.global_position = pos
		else:
			add_child(fx)
			fx.position = to_local(pos)
	else:
		add_child(fx)
		fx.position = pos
	var tw := fx.create_tween()
	tw.set_parallel(true)
	tw.tween_property(fx, "scale", Vector2(end_scale, end_scale), duration).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(fx, "modulate:a", 0.0, duration).set_delay(duration * 0.25)
	tw.chain().tween_callback(fx.queue_free)

func _world_root() -> Node:
	if is_inside_tree():
		return get_tree().current_scene
	return get_parent()

func _build_audio() -> void:
	_audio_activate = _make_audio("ShieldActivateAudio")
	_audio_impact = _make_audio("ShieldImpactAudio")
	_audio_deactivate = _make_audio("ShieldDeactivateAudio")

func _make_audio(node_name: String) -> AudioStreamPlayer:
	var existing := get_node_or_null(node_name) as AudioStreamPlayer
	if is_instance_valid(existing):
		return existing
	var p := AudioStreamPlayer.new()
	p.name = node_name
	p.bus = &"SFX"
	add_child(p)
	return p

func _play_unlock() -> void:
	if is_instance_valid(_audio_activate):
		_audio_activate.stream = SFX_ACTIVATE
		_audio_activate.volume_db = -2.0
		_audio_activate.pitch_scale = 1.3
		_audio_activate.play()

func _play_activate() -> void:
	if is_instance_valid(_audio_activate):
		_audio_activate.stream = SFX_ACTIVATE
		_audio_activate.volume_db = -1.0
		_audio_activate.pitch_scale = 1.0
		_audio_activate.play()

func _play_impact() -> void:
	if is_instance_valid(_audio_impact):
		_audio_impact.stream = SFX_IMPACT
		_audio_impact.volume_db = -3.0
		_audio_impact.pitch_scale = randf_range(0.94, 1.06)
		_audio_impact.play()

func _play_deactivate() -> void:
	if is_instance_valid(_audio_deactivate):
		_audio_deactivate.stream = SFX_DEACTIVATE
		_audio_deactivate.volume_db = -4.0
		_audio_deactivate.pitch_scale = 1.0
		_audio_deactivate.play()

func _play_expire() -> void:
	if is_instance_valid(_audio_deactivate):
		_audio_deactivate.stream = SFX_EXPIRE
		_audio_deactivate.volume_db = -3.0
		_audio_deactivate.pitch_scale = 1.0
		_audio_deactivate.play()

func _emit_state() -> void:
	state_changed.emit(has_charge, is_active, time_remaining)

# =========================================================================
# HELPERS & CACHED SPRITE FRAMES / GRADIENTS
# =========================================================================

func _get_or_create_node2d(parent: Node, node_name: String) -> Node2D:
	var n := parent.get_node_or_null(node_name) as Node2D
	if is_instance_valid(n):
		return n
	n = Node2D.new()
	n.name = node_name
	parent.add_child(n)
	return n

func _get_or_create_sprite(parent: Node, node_name: String) -> Sprite2D:
	var s := parent.get_node_or_null(node_name) as Sprite2D
	if is_instance_valid(s):
		return s
	s = Sprite2D.new()
	s.name = node_name
	parent.add_child(s)
	return s

func _get_or_create_anim_sprite(parent: Node, node_name: String) -> AnimatedSprite2D:
	var s := parent.get_node_or_null(node_name) as AnimatedSprite2D
	if is_instance_valid(s):
		return s
	s = AnimatedSprite2D.new()
	s.name = node_name
	parent.add_child(s)
	return s

func _configure_cpu_particles(
	parent: Node,
	node_name: String,
	tex: Texture2D,
	mat: Material,
	amount: int,
	lifetime: float,
	scale_min: float,
	scale_max: float,
	gravity_y: float,
	vel_min: float,
	vel_max: float,
	ang_vel_abs: float,
	color_ramp: Gradient
) -> CPUParticles2D:
	var p := parent.get_node_or_null(node_name) as CPUParticles2D
	if not is_instance_valid(p):
		p = CPUParticles2D.new()
		p.name = node_name
		parent.add_child(p)
	p.texture = tex
	p.material = mat
	p.amount = amount
	p.lifetime = lifetime
	p.preprocess = 0.0
	p.emitting = false
	p.local_coords = true
	p.direction = Vector2(0.0, -1.0)
	p.spread = 180.0
	p.gravity = Vector2(0.0, gravity_y)
	p.initial_velocity_min = vel_min
	p.initial_velocity_max = vel_max
	p.angular_velocity_min = -ang_vel_abs
	p.angular_velocity_max = ang_vel_abs
	p.scale_amount_min = scale_min
	p.scale_amount_max = scale_max
	p.color_ramp = color_ramp
	return p

static func _get_additive_material() -> CanvasItemMaterial:
	if _additive_mat == null:
		_additive_mat = CanvasItemMaterial.new()
		_additive_mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	return _additive_mat

static func _get_semicircle_glow_material() -> ShaderMaterial:
	if _semicircle_glow_mat == null:
		_semicircle_glow_mat = ShaderMaterial.new()
		_semicircle_glow_mat.shader = SEMICIRCLE_GLOW_SHADER
		_semicircle_glow_mat.set_shader_parameter("bottom_softness", 0.03)
		_semicircle_glow_mat.set_shader_parameter("cutoff_v", 0.5)
	return _semicircle_glow_mat

static func _get_semicircle_soft_glow_material() -> ShaderMaterial:
	if _semicircle_soft_glow_mat == null:
		_semicircle_soft_glow_mat = ShaderMaterial.new()
		_semicircle_soft_glow_mat.shader = SEMICIRCLE_GLOW_SHADER
		_semicircle_soft_glow_mat.set_shader_parameter("bottom_softness", 0.08)
		_semicircle_soft_glow_mat.set_shader_parameter("cutoff_v", 0.5)
	return _semicircle_soft_glow_mat

static func _get_semicircle_glass_material() -> ShaderMaterial:
	if _semicircle_glass_mat == null:
		_semicircle_glass_mat = ShaderMaterial.new()
		_semicircle_glass_mat.shader = SEMICIRCLE_GLASS_SHADER
		_semicircle_glass_mat.set_shader_parameter("bottom_softness", 0.018)
		_semicircle_glass_mat.set_shader_parameter("cutoff_v", 0.535)
	return _semicircle_glass_mat

static func _get_violet_shard_atlas() -> AtlasTexture:
	if _violet_shard_atlas == null:
		_violet_shard_atlas = AtlasTexture.new()
		_violet_shard_atlas.atlas = CRYSTAL_SHARD_TEX
		_violet_shard_atlas.region = Rect2(128.0, 66.0, 32.0, 62.0)
	return _violet_shard_atlas

static func _get_pink_shard_atlas() -> AtlasTexture:
	if _pink_shard_atlas == null:
		_pink_shard_atlas = AtlasTexture.new()
		_pink_shard_atlas.atlas = PINK_SHARD_SHEET
		_pink_shard_atlas.region = Rect2(0.0, 0.0, 32.0, 32.0)
	return _pink_shard_atlas

static func _get_ground_aura_frames() -> SpriteFrames:
	if _ground_aura_frames != null:
		return _ground_aura_frames
	var sf := SpriteFrames.new()
	sf.remove_animation(&"default")
	sf.add_animation(&"aura")
	sf.set_animation_speed(&"aura", 22.0)
	sf.set_animation_loop(&"aura", true)
	for row in 4:
		for col in 8:
			var atlas := AtlasTexture.new()
			atlas.atlas = GROUND_AURA_SHEET
			atlas.region = Rect2(Vector2(col * AURA_CELL_SIZE.x, row * AURA_CELL_SIZE.y), AURA_CELL_SIZE)
			sf.add_frame(&"aura", atlas)
	_ground_aura_frames = sf
	return _ground_aura_frames

static func _get_activation_burst_frames() -> SpriteFrames:
	if _activation_burst_frames != null:
		return _activation_burst_frames
	var sf := SpriteFrames.new()
	sf.remove_animation(&"default")
	sf.add_animation(&"burst")
	sf.set_animation_speed(&"burst", 32.0)
	sf.set_animation_loop(&"burst", false)
	for row in 4:
		for col in 4:
			if row == 0 and col == 0:
				continue # Frame 0 is blank in Effect51.png
			var atlas := AtlasTexture.new()
			atlas.atlas = ACTIVATION_BURST_SHEET
			atlas.region = Rect2(Vector2(col * BURST_CELL_SIZE.x, row * BURST_CELL_SIZE.y), BURST_CELL_SIZE)
			sf.add_frame(&"burst", atlas)
	_activation_burst_frames = sf
	return _activation_burst_frames

static func _make_violet_fade_gradient() -> Gradient:
	var grad := Gradient.new()
	grad.set_color(0, Color(0.85, 0.55, 1.0, 0.0))
	grad.add_point(0.22, Color(0.88, 0.52, 1.0, 0.9))
	grad.add_point(0.75, Color(0.78, 0.34, 1.0, 0.72))
	grad.set_color(grad.get_point_count() - 1, Color(0.62, 0.2, 0.95, 0.0))
	return grad

static func _make_magenta_fade_gradient() -> Gradient:
	var grad := Gradient.new()
	grad.set_color(0, Color(1.0, 0.65, 1.0, 0.0))
	grad.add_point(0.22, Color(1.0, 0.6, 0.98, 0.92))
	grad.add_point(0.75, Color(0.9, 0.35, 0.96, 0.7))
	grad.set_color(grad.get_point_count() - 1, Color(0.75, 0.2, 0.9, 0.0))
	return grad

static func _make_sparkle_gradient() -> Gradient:
	var grad := Gradient.new()
	grad.set_color(0, Color(1.0, 0.85, 1.0, 0.0))
	grad.add_point(0.25, Color(1.0, 0.78, 1.0, 0.98))
	grad.add_point(0.55, Color(0.88, 0.45, 1.0, 0.88))
	grad.set_color(grad.get_point_count() - 1, Color(0.7, 0.25, 1.0, 0.0))
	return grad

## Art that ModeArt loads in the background before the mode opens.
static func mode_art() -> Array:
	return [DOME_RIM_TEX, DOME_GLASS_TEX, FACET_PATTERN_TEX, GROUND_AURA_SHEET, ACTIVATION_BURST_SHEET,
		GLOW_RING_TEX, SOFT_GLOW_TEX, STAR_SPARKLE_TEX, STAR_FLARE_TEX, CRYSTAL_SHARD_TEX, PINK_SHARD_SHEET,
		GEM_SHARD_VIOLET_TEX, HIT_FLASH_TEX, IMPACT_RING_TEX, SPARK_TEX, BOUNCE_TEX, DEFLECT_FLASH_TEX,
		DUST_TEX, TRAIL_TEX]
