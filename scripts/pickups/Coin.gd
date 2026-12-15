class_name Coin
extends Area2D

## Coin: Collectible coin awarding currency and updating run score.
## Disables on collection, triggers sparkle particles, and cleanly resets during run restarts.

signal collected(value: int)

@export var coin_value: int = 5
@export var bob_height: float = 4.0
@export var bob_frequency: float = 4.0
## Coin spin speed in radians/sec. Spin is computed every rendered frame (smooth at 60+ fps)
## instead of stepping through the 6-image flipbook at 9 fps, which looked like frame drops.
@export var coin_spin_speed: float = 4.7
@export var biome_theme: String = "normal":
	set(value):
		if biome_theme != value:
			biome_theme = value
			apply_biome_theme(value)

@onready var visual: Node2D = $Visual
@onready var coin_animated_sprite: AnimatedSprite2D = get_node_or_null("Visual/CoinAnimatedSprite")
@onready var collision_shape: CollisionShape2D = $CollisionShape2D
@onready var popup_label: Label = $PopupLabel
@onready var sparkle_particles: CPUParticles2D = get_node_or_null("SparkleParticles")
@onready var glow_aura: Node2D = get_node_or_null("Visual/GlowAura")
@onready var audio_player: AudioStreamPlayer2D = get_node_or_null("AudioStreamPlayer2D")

var is_collected: bool = false
var _elapsed: float = 0.0
var _initial_visual_y: float = 0.0
var _base_sprite_scale: Vector2 = Vector2.ONE
var _spin_angle: float = 0.0

const COIN_DIR := "res://assets/survival/collectibles/coins/"
## Index of the edge-on image in the coin_rotate_ frames (coin_rotate_04.png).
const COIN_EDGE_FRAME := 3
## Below this |cos(angle)| the squashed face is thinner than the edge-on art, so show the edge image.
const COIN_EDGE_THRESHOLD := 0.145
static var _coin_frames_cache: SpriteFrames = null

static func _get_frames() -> SpriteFrames:
	if _coin_frames_cache != null:
		return _coin_frames_cache
	var sf := SpriteFrames.new()
	sf.remove_animation(&"default")
	sf.add_animation(&"default")
	sf.set_animation_speed(&"default", 9.0)
	sf.set_animation_loop(&"default", true)
	for i in range(1, 7):
		sf.add_frame(&"default", load("%scoin_rotate_%02d.png" % [COIN_DIR, i]))
	_coin_frames_cache = sf
	return sf

func _ready() -> void:
	collision_layer = 4
	collision_mask = 2 # Vehicle layer
	monitoring = true
	monitorable = true
	body_entered.connect(_on_body_entered)
	area_entered.connect(_on_area_entered)
	_elapsed = randf() * TAU
	_spin_angle = randf() * TAU
	if is_instance_valid(coin_animated_sprite):
		if coin_animated_sprite.sprite_frames == null:
			coin_animated_sprite.sprite_frames = _get_frames()
		_base_sprite_scale = coin_animated_sprite.scale
		# Procedural spin: hold the flipbook and drive smooth 60+ fps spin each frame.
		coin_animated_sprite.animation = &"default"
		coin_animated_sprite.stop()
		_apply_coin_spin()
	if is_instance_valid(visual):
		_initial_visual_y = visual.position.y
		# #5: bob animation runs in _process (every frame), so render it as-is rather than
		# physics-interpolated (which would lag it by a tick). No effect when interpolation is off.
		visual.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	if is_instance_valid(popup_label):
		popup_label.visible = false
	if is_instance_valid(sparkle_particles):
		sparkle_particles.emitting = false
	# PERF: disable _process when coin is not visible on screen (saves GDScript per-frame work
	# for all off-screen coins — typically 60-85% of coins at any given moment)
	set_process(false)
	var vsn := VisibleOnScreenNotifier2D.new()
	vsn.rect = Rect2(-16, -16, 32, 32)
	add_child(vsn)
	vsn.screen_entered.connect(func(): if not is_collected: set_process(true))
	vsn.screen_exited.connect(func(): set_process(false))

func _process(delta: float) -> void:
	if not is_collected and is_instance_valid(visual):
		_elapsed += delta
		visual.position.y = _initial_visual_y - (sin(_elapsed * bob_frequency) * 0.5 + 0.5) * bob_height
		if is_instance_valid(coin_animated_sprite):
			_spin_angle = fmod(_spin_angle + delta * coin_spin_speed, TAU)
			_apply_coin_spin()
		if is_instance_valid(glow_aura):
			var pulse := (sin(_elapsed * 5.0) * 0.15) + 0.85
			glow_aura.scale = Vector2(pulse, pulse)

func _apply_coin_spin() -> void:
	if not is_instance_valid(coin_animated_sprite):
		return
	var c := cos(_spin_angle)
	var face := absf(c)
	if face < COIN_EDGE_THRESHOLD:
		# Edge-on: the edge art already has the right thickness.
		coin_animated_sprite.frame = COIN_EDGE_FRAME
		coin_animated_sprite.scale = _base_sprite_scale
	else:
		coin_animated_sprite.frame = 0
		coin_animated_sprite.scale = Vector2(_base_sprite_scale.x * face, _base_sprite_scale.y)
	# Slightly darker while the back side faces the camera, for a subtle 3D cue.
	var shade := 1.0 if c >= 0.0 else 0.88
	coin_animated_sprite.modulate = Color(shade, shade, shade, 1.0)

func _is_vehicle(node: Node) -> bool:
	var curr: Node = node
	while curr != null and curr != get_tree().root:
		if curr.is_in_group("vehicle") or curr.has_method("consume_fuel") or curr.has_method("refuel") or curr.name == "Vehicle":
			return true
		curr = curr.get_parent()
	return false

func _on_body_entered(body: Node2D) -> void:
	if is_collected or not _is_vehicle(body):
		return
	_collect()

func _on_area_entered(area: Area2D) -> void:
	if is_collected or not _is_vehicle(area):
		return
	_collect()

func _collect() -> void:
	if is_collected:
		return
	is_collected = true
	collected.emit(coin_value)
	
	# Inform GameManager if in tree
	# PERF (#4): group lookup instead of get_tree().root.find_child("GameManager", true, false),
	# which walked every node in the scene (thousands in Indian Roads) on every single coin.
	var gm = get_tree().get_first_node_in_group(&"game_manager")
	if is_instance_valid(gm) and gm.has_method("add_coins"):
		gm.add_coins(coin_value)
	
	# Visual & Audio collection feedback
	if is_instance_valid(collision_shape):
		collision_shape.set_deferred("disabled", true)
	if is_instance_valid(audio_player):
		audio_player.play()
	if is_instance_valid(visual):
		visual.visible = false
		
	if is_instance_valid(sparkle_particles):
		sparkle_particles.restart()
		sparkle_particles.emitting = true
	
	_show_popup("+%d" % coin_value, Color(1.0, 0.88, 0.25))

func _show_popup(text_val: String, color_val: Color) -> void:
	if not is_instance_valid(popup_label):
		return
	popup_label.text = text_val
	popup_label.modulate = color_val
	popup_label.visible = true
	popup_label.position = Vector2(-20, -18)
	
	var tween := create_tween()
	tween.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_property(popup_label, "position:y", -48.0, 0.55)
	tween.parallel().tween_property(popup_label, "modulate:a", 0.0, 0.55)
	tween.tween_callback(func(): popup_label.visible = false)

func reset_pickup() -> void:
	is_collected = false
	_elapsed = randf() * TAU
	_spin_angle = randf() * TAU
	if is_instance_valid(collision_shape):
		collision_shape.set_deferred("disabled", false)
	if is_instance_valid(visual):
		visual.visible = true
		visual.position.y = _initial_visual_y
		visual.scale = Vector2.ONE
	if is_instance_valid(coin_animated_sprite):
		coin_animated_sprite.animation = &"default"
		coin_animated_sprite.stop()
		coin_animated_sprite.scale = _base_sprite_scale
		coin_animated_sprite.modulate = Color.WHITE
		_apply_coin_spin()
	if is_instance_valid(popup_label):
		popup_label.visible = false
	if is_instance_valid(sparkle_particles):
		sparkle_particles.emitting = false
	apply_biome_theme(biome_theme)

func _set_glow_color(col: Color) -> void:
	if not is_instance_valid(glow_aura):
		return
	if glow_aura is Polygon2D:
		(glow_aura as Polygon2D).color = col
	else:
		glow_aura.modulate = Color(col.r, col.g, col.b, clampf(col.a * 2.0, 0.25, 0.90))

## Applies optional thematic visual styling per biome without changing collision or reward logic
func apply_biome_theme(theme_name: String) -> void:
	if biome_theme != theme_name:
		biome_theme = theme_name
	match theme_name.to_lower():
		"heaven":
			_set_glow_color(Color(1.0, 0.96, 0.8, 0.38))
			if is_instance_valid(sparkle_particles):
				sparkle_particles.color = Color(1.0, 0.98, 0.85, 1.0)
			if is_instance_valid(visual):
				visual.modulate = Color(1.05, 1.05, 0.95, 1.0)
		"hell":
			_set_glow_color(Color(1.0, 0.35, 0.1, 0.42))
			if is_instance_valid(sparkle_particles):
				sparkle_particles.color = Color(1.0, 0.5, 0.12, 1.0)
			if is_instance_valid(visual):
				visual.modulate = Color(1.0, 0.85, 0.75, 1.0)
		_:
			_set_glow_color(Color(1.0, 0.88, 0.25, 0.22))
			if is_instance_valid(sparkle_particles):
				sparkle_particles.color = Color(1.0, 0.88, 0.2, 1.0)
			if is_instance_valid(visual):
				visual.modulate = Color(1.0, 1.0, 1.0, 1.0)
