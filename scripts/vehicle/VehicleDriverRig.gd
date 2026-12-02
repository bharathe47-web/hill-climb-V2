class_name VehicleDriverRig
extends RefCounted

## VehicleDriverRig: puts the player character into a vehicle, using VehicleCharacterConfig.
##
## Called by VehicleRegistry.instantiate_vehicle() right after the scene is instantiated (before it
## enters the tree), so every place that shows a vehicle - gameplay, home showcase, garage - gets the
## identical composition.
##
## The character is built as a child of the vehicle's BodySprite. That keeps it locked to the body:
## it inherits the chassis rotation, the render-only suspension lift/tilt in VehicleController and the
## showcase idle bob, so it never drifts, jitters or detaches. It adds no physics bodies or scripts.

const RIG_NAME := "DriverRig"
const GLASS_SHADER: Shader = preload("res://scripts/shaders/vehicle_glass_overlay.gdshader")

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

	var tex: Texture2D = VehicleCharacterConfig.get_texture(cfg)
	var character := Sprite2D.new()
	character.name = "Character"
	character.texture = tex
	character.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	var s: float = float(cfg.get("height", 150.0)) / float(tex.get_height())
	character.scale = Vector2(s, s)
	character.position = origin + (cfg.get("center", Vector2.ZERO) as Vector2)
	character.rotation_degrees = float(cfg.get("rotation_deg", 0.0))

	var layer: String = cfg.get("layer", VehicleCharacterConfig.LAYER_BEHIND)
	var rig: Node2D
	match layer:
		VehicleCharacterConfig.LAYER_WINDOW:
			rig = _build_window_rig(body, cfg, origin, character)
		VehicleCharacterConfig.LAYER_FRONT:
			rig = Node2D.new()
			rig.add_child(character)
		_:
			rig = Node2D.new()
			rig.show_behind_parent = true
			rig.add_child(character)
	rig.name = RIG_NAME
	rig.set_meta("vehicle_id", vehicle_id)
	rig.set_meta("layer", layer)
	body.add_child(rig)
	return rig

## Window rig: an invisible clip polygon (the window opening) holding the character, then the body
## art drawn again through a glass shader so the window frame stays in front and the glass tints the
## character. Everything outside the window is clipped, so nothing pokes through roof or doors.
static func _build_window_rig(body: Sprite2D, cfg: Dictionary, origin: Vector2, character: Sprite2D) -> Node2D:
	var clip := Polygon2D.new()
	var pts := PackedVector2Array()
	for p in (cfg.get("window", []) as Array):
		pts.append(origin + (p as Vector2))
	clip.polygon = pts
	clip.color = Color.WHITE
	clip.clip_children = CanvasItem.CLIP_CHILDREN_ONLY
	clip.add_child(character)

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

## Returns the character sprite of a rigged vehicle (tests / tools).
static func get_character(vehicle: Node) -> Sprite2D:
	var body := vehicle.get_node_or_null("BodySprite") if vehicle else null
	if body == null:
		return null
	var rig := body.get_node_or_null(RIG_NAME)
	if rig == null:
		return null
	return rig.find_child("Character", true, false) as Sprite2D
