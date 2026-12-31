class_name SurvivalGem
extends Area2D

## SurvivalGem: Floating, gently rotating purple crystal pickup for Survival Mode.
## Non-solid Area2D (never blocks the vehicle or interferes with shield collisions).
## Emits a single `collected` event, plays purple burst + crystal shard + sparkle VFX
## and pickup SFX, stops idle particles, and frees itself cleanly.

signal collected(gem: SurvivalGem)

static var GEM_TEXTURE: Texture2D:
	get: return ModeArt.tex("res://assets/survival/collectibles/gems/gem_purple_crystal.webp")
static var GLOW_TEXTURE: Texture2D:
	get: return ModeArt.tex("res://assets/survival/collectibles/gems/gem_purple_glow.webp")
static var SPARKLE_TEXTURE: Texture2D:
	get: return ModeArt.tex("res://assets/survival/collectibles/gems/gem_purple_sparkle.png")
static var BURST_SHEET: Texture2D:
	get: return ModeArt.tex("res://assets/survival/collectibles/gems/gem_purple_burst.webp")
static var SHARD_TEXTURE: Texture2D:
	get: return ModeArt.tex("res://assets/survival/collectibles/gems/gem_purple_shard.png")
const PICKUP_SOUND: AudioStream = preload("res://assets/audio/survival/sfx/gem/gem_pickup.wav")
const SPARKLE_SOUND: AudioStream = preload("res://assets/audio/survival/sfx/gem/gem_sparkle.ogg")

## PhysicalImpact01Purple 1.png is 960x192 (5 horizontal 192x192 frames).
const BURST_FRAME_SIZE := Vector2(192.0, 192.0)
const BURST_FRAME_COUNT := 5
const BURST_FPS := 20.0

static var _burst_frames: SpriteFrames

@export var bob_height: float = 7.0
@export var bob_speed: float = 2.6
@export var rotate_angle: float = 0.18
@export var rotate_speed: float = 1.9

var is_collected: bool = false
var is_shield_suppressed: bool = false

@onready var glow: Sprite2D = get_node_or_null("Glow")
@onready var sprite: Node2D = get_node_or_null("Sprite")

var _idle_sparkles: CPUParticles2D = null
var _sparkle_audio: AudioStreamPlayer2D = null
var _sparkle_timer: float = 0.0
var _time: float = 0.0
var _sprite_base_y: float = 0.0
var _glow_base_y: float = 0.0
var _glow_base_scale: Vector2 = Vector2.ONE

func _ready() -> void:
	# Pickup layer only; detects vehicle bodies (layer 2). Never collides physically.
	collision_layer = 4
	collision_mask = 2
	monitoring = true
	monitorable = false
	process_mode = Node.PROCESS_MODE_PAUSABLE
	_time = randf() * TAU
	_sparkle_timer = randf_range(0.8, 2.4)

	if is_instance_valid(sprite):
		_sprite_base_y = sprite.position.y
		if sprite is Sprite2D and (sprite as Sprite2D).texture == null:
			(sprite as Sprite2D).texture = GEM_TEXTURE

	if is_instance_valid(glow):
		_glow_base_y = glow.position.y
		_glow_base_scale = glow.scale
		if glow.texture == null:
			glow.texture = GLOW_TEXTURE

	_setup_idle_sparkles()
	_setup_sparkle_audio()

	if not body_entered.is_connected(_on_body_entered):
		body_entered.connect(_on_body_entered)

	if is_shield_suppressed:
		set_shield_suppressed(true)

## Temporarily hides and disables collection for this gem while Shield is active,
## or restores visibility and collection when Shield expires.
func set_shield_suppressed(suppressed: bool) -> void:
	if is_collected:
		return
	is_shield_suppressed = suppressed
	visible = not suppressed
	set_process(not suppressed)
	if is_instance_valid(_idle_sparkles):
		_idle_sparkles.emitting = not suppressed
	if suppressed and is_instance_valid(_sparkle_audio) and _sparkle_audio.playing:
		_sparkle_audio.stop()
	monitoring = not suppressed

func _setup_idle_sparkles() -> void:
	_idle_sparkles = CPUParticles2D.new()
	_idle_sparkles.name = "IdleSparkles"
	_idle_sparkles.z_index = 1
	_idle_sparkles.texture = SPARKLE_TEXTURE
	_idle_sparkles.amount = 5
	_idle_sparkles.lifetime = 0.85
	_idle_sparkles.preprocess = 0.35
	_idle_sparkles.emitting = true
	_idle_sparkles.emission_shape = CPUParticles2D.EMISSION_SHAPE_SPHERE
	_idle_sparkles.emission_sphere_radius = 20.0
	_idle_sparkles.direction = Vector2(0.0, -1.0)
	_idle_sparkles.spread = 180.0
	_idle_sparkles.gravity = Vector2(0.0, -18.0)
	_idle_sparkles.initial_velocity_min = 6.0
	_idle_sparkles.initial_velocity_max = 18.0
	_idle_sparkles.scale_amount_min = 0.13
	_idle_sparkles.scale_amount_max = 0.24
	var grad := Gradient.new()
	grad.set_color(0, Color(1.0, 0.85, 1.0, 0.0))
	grad.add_point(0.25, Color(0.95, 0.68, 1.0, 0.9))
	grad.set_color(grad.get_point_count() - 1, Color(0.75, 0.45, 1.0, 0.0))
	_idle_sparkles.color_ramp = grad
	add_child(_idle_sparkles)

func _setup_sparkle_audio() -> void:
	_sparkle_audio = AudioStreamPlayer2D.new()
	_sparkle_audio.name = "SparkleAudio"
	_sparkle_audio.stream = SPARKLE_SOUND
	_sparkle_audio.bus = &"SFX"
	_sparkle_audio.volume_db = -18.0
	_sparkle_audio.max_distance = 480.0
	add_child(_sparkle_audio)

func _process(delta: float) -> void:
	if is_collected:
		return
	_time += delta
	var bob := sin(_time * bob_speed) * bob_height
	var tilt := sin(_time * rotate_speed) * rotate_angle
	if is_instance_valid(sprite):
		sprite.position.y = _sprite_base_y + bob
		sprite.rotation = tilt
	if is_instance_valid(glow):
		glow.position.y = _glow_base_y + bob
		glow.rotation = tilt
		var pulse := 1.0 + sin(_time * 4.2) * 0.1
		glow.scale = _glow_base_scale * pulse
		glow.modulate.a = 0.48 + (sin(_time * 4.2) * 0.5 + 0.5) * 0.28
	if is_instance_valid(_idle_sparkles):
		_idle_sparkles.position.y = _sprite_base_y + bob

	_sparkle_timer -= delta
	if _sparkle_timer <= 0.0:
		_sparkle_timer = randf_range(2.2, 3.8)
		if is_instance_valid(_sparkle_audio) and not _sparkle_audio.playing:
			_sparkle_audio.pitch_scale = randf_range(0.95, 1.12)
			_sparkle_audio.play()

func _on_body_entered(body: Node) -> void:
	if is_collected or is_shield_suppressed or not _is_vehicle(body):
		return
	is_collected = true
	set_deferred("monitoring", false)
	collected.emit(self)
	_play_pickup_feedback()

func _is_vehicle(body: Node) -> bool:
	var n: Node = body
	while n != null and n != get_tree().root:
		if n.is_in_group("vehicle"):
			return true
		n = n.get_parent()
	return false

func _play_pickup_feedback() -> void:
	if is_instance_valid(sprite):
		sprite.hide()
	if is_instance_valid(glow):
		glow.hide()
	if is_instance_valid(_idle_sparkles):
		_idle_sparkles.emitting = false
	if is_instance_valid(_sparkle_audio) and _sparkle_audio.playing:
		_sparkle_audio.stop()

	var audio := AudioStreamPlayer2D.new()
	audio.stream = PICKUP_SOUND
	audio.bus = &"SFX"
	audio.volume_db = -3.0
	audio.max_distance = 1400.0
	add_child(audio)
	audio.play()
	audio.finished.connect(audio.queue_free)

	_spawn_burst_animation()
	_spawn_shard_particles()
	_spawn_collect_sparkles()

	if is_inside_tree() and get_tree():
		get_tree().create_timer(0.8).timeout.connect(func():
			if is_instance_valid(self):
				queue_free()
		)

func _spawn_burst_animation() -> void:
	var burst := AnimatedSprite2D.new()
	burst.name = "CollectBurst"
	burst.z_index = 2
	burst.sprite_frames = _get_burst_frames()
	burst.scale = Vector2(0.55, 0.55)
	burst.rotation = randf_range(-0.4, 0.4)
	add_child(burst)
	burst.play(&"burst")
	burst.animation_finished.connect(burst.queue_free)

func _spawn_shard_particles() -> void:
	var shards := CPUParticles2D.new()
	shards.name = "CrystalShards"
	shards.z_index = 2
	shards.texture = SHARD_TEXTURE
	shards.one_shot = true
	shards.explosiveness = 1.0
	shards.amount = 7
	shards.lifetime = 0.55
	shards.direction = Vector2(0.0, -1.0)
	shards.spread = 180.0
	shards.gravity = Vector2(0.0, 320.0)
	shards.initial_velocity_min = 95.0
	shards.initial_velocity_max = 185.0
	shards.angular_velocity_min = -260.0
	shards.angular_velocity_max = 260.0
	shards.scale_amount_min = 0.34
	shards.scale_amount_max = 0.56
	var grad := Gradient.new()
	grad.set_color(0, Color(1.0, 0.92, 1.0, 1.0))
	grad.set_color(1, Color(0.75, 0.35, 1.0, 0.0))
	shards.color_ramp = grad
	add_child(shards)
	shards.emitting = true

func _spawn_collect_sparkles() -> void:
	var sparks := CPUParticles2D.new()
	sparks.name = "CollectSparkles"
	sparks.z_index = 3
	sparks.texture = SPARKLE_TEXTURE
	sparks.one_shot = true
	sparks.explosiveness = 1.0
	sparks.amount = 8
	sparks.lifetime = 0.45
	sparks.direction = Vector2(0.0, -1.0)
	sparks.spread = 180.0
	sparks.gravity = Vector2(0.0, 40.0)
	sparks.initial_velocity_min = 60.0
	sparks.initial_velocity_max = 145.0
	sparks.scale_amount_min = 0.22
	sparks.scale_amount_max = 0.38
	var grad := Gradient.new()
	grad.set_color(0, Color(1.0, 0.9, 1.0, 1.0))
	grad.set_color(1, Color(0.8, 0.45, 1.0, 0.0))
	sparks.color_ramp = grad
	add_child(sparks)
	sparks.emitting = true

static func _get_burst_frames() -> SpriteFrames:
	if _burst_frames != null:
		return _burst_frames
	var sf := SpriteFrames.new()
	sf.remove_animation(&"default")
	sf.add_animation(&"burst")
	sf.set_animation_speed(&"burst", BURST_FPS)
	sf.set_animation_loop(&"burst", false)
	for col in BURST_FRAME_COUNT:
		var atlas := AtlasTexture.new()
		atlas.atlas = BURST_SHEET
		atlas.region = Rect2(Vector2(col * BURST_FRAME_SIZE.x, 0.0), BURST_FRAME_SIZE)
		sf.add_frame(&"burst", atlas)
	_burst_frames = sf
	return sf

## Art that ModeArt loads in the background before the mode opens.
static func mode_art() -> Array:
	return [GEM_TEXTURE, GLOW_TEXTURE, SPARKLE_TEXTURE, BURST_SHEET, SHARD_TEXTURE]
