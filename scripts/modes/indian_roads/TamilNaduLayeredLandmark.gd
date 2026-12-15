class_name TamilNaduLayeredLandmark
extends Node2D

const TNShadowHelper = preload("res://scripts/modes/indian_roads/GroundContactShadowHelper.gd")

## TamilNaduLayeredLandmark: Layered scenic landmark wrapper for Tamil Nadu heritage sites.
## Organizes each landmark into BackgroundFillLayer (distant silhouettes + subtle parallax),
## MainStructureLayer (ground-anchored main monument artwork + contact shadow), and
## ForegroundPropsLayer (grounded Tamil Nadu foliage, boulders, and courtyard structures).

@export var backdrop_primary_color: Color = Color(0.24, 0.34, 0.28, 0.52)
@export var backdrop_secondary_color: Color = Color(0.18, 0.28, 0.22, 0.72)
@export var backdrop_width_px: float = 420.0
@export var backdrop_height_px: float = 175.0
@export var shadow_half_width_px: float = 135.0
@export var parallax_depth_factor: float = 0.04
@export var enable_waterfall_mist: bool = false

@onready var background_fill_layer: Node2D = get_node_or_null("BackgroundFillLayer")
@onready var main_structure_layer: Node2D = get_node_or_null("MainStructureLayer")
@onready var monument_sprite: Sprite2D = get_node_or_null("MainStructureLayer/MonumentSprite")
@onready var ground_shadow_node: Node2D = get_node_or_null("MainStructureLayer/GroundShadow")
@onready var foreground_props_layer: Node2D = get_node_or_null("ForegroundPropsLayer")

func _ready() -> void:
	if is_instance_valid(background_fill_layer):
		background_fill_layer.z_index = -5
		if not background_fill_layer.draw.is_connected(_on_draw_background_fill):
			background_fill_layer.draw.connect(_on_draw_background_fill)
		background_fill_layer.queue_redraw()

	if is_instance_valid(ground_shadow_node):
		ground_shadow_node.z_index = -3
		if not ground_shadow_node.get_node_or_null("GroundContactShadow"):
			TNShadowHelper.attach_shadow(ground_shadow_node, Vector2(3.0, 2.5), shadow_half_width_px * 2.1, 24.0, 0.34, 0, true, false)

	if is_instance_valid(monument_sprite):
		monument_sprite.z_index = -2
		if monument_sprite.material == null:
			monument_sprite.material = TNShadowHelper.get_shared_prop_depth_material()

	if is_instance_valid(foreground_props_layer):
		foreground_props_layer.z_index = -1
		for child in foreground_props_layer.get_children():
			if child is Sprite2D:
				var spr := child as Sprite2D
				if spr.material == null:
					var tex_path: String = spr.texture.resource_path if spr.texture else ""
					var is_flora: bool = ("tree" in tex_path or "fern" in tex_path or "shrub" in tex_path or "palm" in tex_path)
					spr.material = TNShadowHelper.get_shared_foliage_wind_material() if is_flora else TNShadowHelper.get_shared_prop_depth_material()
		if enable_waterfall_mist and not foreground_props_layer.get_node_or_null("WaterfallBaseMist"):
			_spawn_waterfall_mist()

func _process(_delta: float) -> void:
	if not visible or not is_instance_valid(background_fill_layer) or not is_inside_tree():
		return
	var cam := get_viewport().get_camera_2d()
	if is_instance_valid(cam):
		var dx := global_position.x - cam.get_screen_center_position().x
		background_fill_layer.position.x = clampf(-dx * parallax_depth_factor, -26.0, 26.0)

func get_monument_sprite() -> Sprite2D:
	if is_instance_valid(monument_sprite):
		return monument_sprite
	return get_node_or_null("MainStructureLayer/MonumentSprite") as Sprite2D

func _on_draw_background_fill() -> void:
	# Background already provides painterly terrain ridges; omit flat semi-transparent polygon domes
	pass

func _on_draw_ground_shadow() -> void:
	var outer := PackedVector2Array()
	var inner := PackedVector2Array()
	var segs := 20
	for i in range(segs):
		var a := (TAU * float(i)) / float(segs)
		outer.append(Vector2(cos(a) * shadow_half_width_px, 2.0 + sin(a) * 11.0))
		inner.append(Vector2(cos(a) * shadow_half_width_px * 0.68, 2.0 + sin(a) * 6.5))
	ground_shadow_node.draw_colored_polygon(outer, Color(0.05, 0.05, 0.04, 0.20))
	ground_shadow_node.draw_colored_polygon(inner, Color(0.04, 0.04, 0.03, 0.30))

func _spawn_waterfall_mist() -> void:
	var mist := CPUParticles2D.new()
	mist.name = "WaterfallBaseMist"
	mist.position = Vector2(0.0, -14.0)
	mist.amount = 20
	mist.lifetime = 1.5
	mist.preprocess = 0.7
	mist.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	mist.emission_rect_extents = Vector2(85.0, 12.0)
	mist.direction = Vector2(0.05, -1.0)
	mist.spread = 42.0
	mist.gravity = Vector2(0.0, -10.0)
	mist.initial_velocity_min = 10.0
	mist.initial_velocity_max = 26.0
	mist.scale_amount_min = 5.0
	mist.scale_amount_max = 12.0
	mist.color = Color(0.90, 0.96, 1.0, 0.26)
	foreground_props_layer.add_child(mist)
