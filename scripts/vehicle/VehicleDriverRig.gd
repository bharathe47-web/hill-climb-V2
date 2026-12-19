class_name VehicleDriverRig
extends RefCounted

## VehicleDriverRig: puts the player character into a vehicle, using VehicleCharacterConfig.
##
## Called by VehicleRegistry.instantiate_vehicle() right after the scene is instantiated (before it
## enters the tree), so every place that shows a vehicle - gameplay, home showcase, garage - gets the
## identical composition.
##
## Builds a runtime-separated 3-part articulated character (`Character` anchored seat/hands base,
## `TorsoPivot/TorsoSprite` upper body, `HeadPivot/HeadSprite` neck-pivoted head) driven by
## `VehicleDriverMotion` under `BodySprite` inside all configured render layers.

const RIG_NAME := "DriverRig"
const GLASS_SHADER: Shader = preload("res://scripts/shaders/vehicle_glass_overlay.gdshader")
const DriverMotionScript := preload("res://scripts/vehicle/VehicleDriverMotion.gd")

## Builds (or rebuilds) the character for `vehicle_id` inside `vehicle`. Returns the rig root, or
## null when the vehicle has no BodySprite or no character config.
static func apply(vehicle: Node, vehicle_id: String) -> Node2D:
	if vehicle == null:
		return null
	# Old hand-placed driver sprites are replaced by the configured rig (never two drivers).
	var legacy := vehicle.get_node_or_null("DriverSprite")
	if legacy:
		vehicle.remove_child(legacy)
		legacy.free()
	var body := vehicle.get_node_or_null("BodySprite") as Sprite2D
	if body == null or body.texture == null:
		return null
	var old_rig := body.get_node_or_null(RIG_NAME)
	if old_rig:
		body.remove_child(old_rig)
		old_rig.free()
	var cfg: Dictionary = VehicleCharacterConfig.get_config(vehicle_id)
	if cfg.is_empty():
		return null

	# Body-texture pixels -> BodySprite local space.
	var origin := body.offset
	if body.centered:
		origin -= body.texture.get_size() * 0.5

	var src_tex: Texture2D = VehicleCharacterConfig.get_texture(cfg)
	var is_bike: bool = String(cfg.get("type", "car")) == "bike"
	var parts: Dictionary = DriverMotionScript.get_runtime_parts(src_tex, is_bike)
	var base_tex: Texture2D = parts.get("base", src_tex) as Texture2D
	var torso_tex: Texture2D = parts.get("torso", null) as Texture2D
	var head_tex: Texture2D = parts.get("head", null) as Texture2D

	var s: float = float(cfg.get("height", 150.0)) / float(src_tex.get_height())
	var torso_pivot_off: Vector2 = (parts.get("torso_pivot", Vector2.ZERO) as Vector2) * s
	var neck_pivot_off: Vector2 = (parts.get("neck_pivot", Vector2.ZERO) as Vector2) * s

	var motion_root := DriverMotionScript.new()
	motion_root.name = "DriverMotionRoot"
	motion_root.position = origin + (cfg.get("center", Vector2.ZERO) as Vector2)
	motion_root.rotation_degrees = float(cfg.get("rotation_deg", 0.0))

	# Anchored base layer (`Character` kept at center for seat/hands/wheel/bar contact & API compat)
	var character := Sprite2D.new()
	character.name = "Character"
	character.texture = base_tex
	character.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	character.scale = Vector2(s, s)
	motion_root.add_child(character)

	var torso_pivot := Node2D.new()
	torso_pivot.name = "TorsoPivot"
	torso_pivot.position = torso_pivot_off
	motion_root.add_child(torso_pivot)

	var torso_sprite: Sprite2D = null
	if is_instance_valid(torso_tex):
		torso_sprite = Sprite2D.new()
		torso_sprite.name = "TorsoSprite"
		torso_sprite.texture = torso_tex
		torso_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		torso_sprite.scale = Vector2(s, s)
		torso_sprite.position = -torso_pivot_off
		torso_pivot.add_child(torso_sprite)

	var head_pivot := Node2D.new()
	head_pivot.name = "HeadPivot"
	head_pivot.position = neck_pivot_off - torso_pivot_off
	torso_pivot.add_child(head_pivot)

	var head_sprite: Sprite2D = null
	if is_instance_valid(head_tex):
		head_sprite = Sprite2D.new()
		head_sprite.name = "HeadSprite"
		head_sprite.texture = head_tex
		head_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		head_sprite.scale = Vector2(s, s)
		head_sprite.position = -neck_pivot_off
		head_pivot.add_child(head_sprite)

	motion_root.setup(vehicle, cfg, character, torso_sprite, head_sprite, torso_pivot, head_pivot, s)

	var layer: String = cfg.get("layer", VehicleCharacterConfig.LAYER_BEHIND)
	var rig: Node2D
	match layer:
		VehicleCharacterConfig.LAYER_WINDOW:
			rig = _build_window_rig(body, cfg, origin, motion_root)
		VehicleCharacterConfig.LAYER_FRONT:
			rig = Node2D.new()
			rig.add_child(motion_root)
		_:
			rig = Node2D.new()
			rig.show_behind_parent = true
			rig.add_child(motion_root)
	rig.name = RIG_NAME
	rig.set_meta("vehicle_id", vehicle_id)
	rig.set_meta("layer", layer)
	body.add_child(rig)
	return rig

## Window rig: an invisible clip polygon (the window opening) holding the character motion root, then
## the body art drawn again through a glass shader so the window frame stays in front and the glass
## tints all articulated character layers while clipping anything outside the window frame.
static func _build_window_rig(body: Sprite2D, cfg: Dictionary, origin: Vector2, character_root: Node2D) -> Node2D:
	var clip := Polygon2D.new()
	var pts := PackedVector2Array()
	for p in (cfg.get("window", []) as Array):
		pts.append(origin + (p as Vector2))
	clip.polygon = pts
	clip.color = Color.WHITE
	clip.clip_children = CanvasItem.CLIP_CHILDREN_ONLY
	clip.add_child(character_root)

	var glass := Sprite2D.new()
	glass.name = "Glass"
	glass.texture = body.texture
	glass.centered = body.centered
	glass.offset = body.offset
	glass.region_enabled = body.region_enabled
	glass.region_rect = body.region_rect
	glass.flip_h = body.flip_h
	var mat := ShaderMaterial.new()
	mat.shader = GLASS_SHADER
	mat.set_shader_parameter("glass_alpha", float(cfg.get("glass_alpha", 0.3)))
	mat.set_shader_parameter("frame_lum", cfg.get("frame_lum", Vector2(0.2, 0.45)))
	glass.material = mat
	clip.add_child(glass)
	return clip

## Returns the anchored character base sprite of a rigged vehicle (API compatible).
static func get_character(vehicle: Node) -> Sprite2D:
	var body := vehicle.get_node_or_null("BodySprite") if vehicle else null
	if body == null:
		return null
	var rig := body.get_node_or_null(RIG_NAME)
	if rig == null:
		return null
	return rig.find_child("Character", true, false) as Sprite2D

## Returns all visible articulated driver Sprite2D parts inside DriverRig (excluding Glass).
static func get_visual_parts(vehicle: Node) -> Array[Sprite2D]:
	var parts: Array[Sprite2D] = []
	var body := vehicle.get_node_or_null("BodySprite") if vehicle else null
	if body == null:
		return parts
	var rig := body.get_node_or_null(RIG_NAME)
	if rig == null:
		return parts
	for part_name in ["Character", "TorsoSprite", "HeadSprite"]:
		var sp := rig.find_child(part_name, true, false) as Sprite2D
		if is_instance_valid(sp) and not parts.has(sp):
			parts.append(sp)
	return parts

## Returns the VehicleDriverMotion component for a rigged vehicle, or null.
static func get_motion(vehicle: Node) -> VehicleDriverMotion:
	var body := vehicle.get_node_or_null("BodySprite") if vehicle else null
	if body == null:
		return null
	var rig := body.get_node_or_null(RIG_NAME)
	if rig == null:
		return null
	return rig.find_child("DriverMotionRoot", true, false) as VehicleDriverMotion
