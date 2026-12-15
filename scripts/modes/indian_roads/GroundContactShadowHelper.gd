class_name GroundContactShadowHelper
extends RefCounted

## Shared ground contact shadow & directional depth material cache for Indian Roads V2.
## Reuses soft_blob_shadow.gdshader + a single 4x4 white ImageTexture across every small asset
## across all 6 states so shadows stay practically free on mobile GPUs.

const SOFT_BLOB_SHADER = preload("res://scripts/shaders/soft_blob_shadow.gdshader")
const PROP_DEPTH_SHADER = preload("res://scripts/shaders/prop_directional_depth.gdshader")
const FOLIAGE_WIND_SHADER = preload("res://scripts/shaders/foliage_wind_depth.gdshader")

static var _shared_white_tex: ImageTexture = null
static var _shared_shadow_mat: ShaderMaterial = null
static var _shared_prop_depth_mat: ShaderMaterial = null
static var _shared_foliage_wind_mat: ShaderMaterial = null


static func get_shared_shadow_texture() -> ImageTexture:
	if _shared_white_tex == null:
		var img := Image.create(4, 4, false, Image.FORMAT_RGBA8)
		img.fill(Color.WHITE)
		_shared_white_tex = ImageTexture.create_from_image(img)
	return _shared_white_tex


static func get_shared_shadow_material() -> ShaderMaterial:
	if _shared_shadow_mat == null:
		_shared_shadow_mat = ShaderMaterial.new()
		_shared_shadow_mat.shader = SOFT_BLOB_SHADER
		_shared_shadow_mat.set_shader_parameter("inner_radius", 0.25)
		_shared_shadow_mat.set_shader_parameter("outer_radius", 1.0)
	return _shared_shadow_mat


static func get_shared_prop_depth_material() -> ShaderMaterial:
	if _shared_prop_depth_mat == null:
		_shared_prop_depth_mat = ShaderMaterial.new()
		_shared_prop_depth_mat.shader = PROP_DEPTH_SHADER
	return _shared_prop_depth_mat


static func get_shared_foliage_wind_material() -> ShaderMaterial:
	if _shared_foliage_wind_mat == null:
		_shared_foliage_wind_mat = ShaderMaterial.new()
		_shared_foliage_wind_mat.shader = FOLIAGE_WIND_SHADER
	return _shared_foliage_wind_mat


## Attaches a soft ground-contact ellipse Sprite2D using the single shared white texture & soft_blob_shadow shader.
## local_pos should be anchored at road surface (usually y = 0 or +1.5..+2.0 in ground-anchored nodes, slight +x offset for upper-left sun).
static func attach_shadow(
	host: Node2D,
	local_pos: Vector2,
	width_px: float,
	height_px: float,
	alpha: float = 0.34,
	z_idx: int = 0,
	place_first: bool = true,
	behind_parent: bool = false
) -> Sprite2D:
	if not is_instance_valid(host):
		return null
	var shadow := Sprite2D.new()
	shadow.name = "GroundContactShadow"
	shadow.texture = get_shared_shadow_texture()
	shadow.material = get_shared_shadow_material()
	shadow.modulate = Color(0.03, 0.03, 0.04, clampf(alpha, 0.05, 0.75))
	shadow.position = local_pos
	# 4x4 texture -> scale by 0.25 * pixels for exact world ellipse dimensions
	shadow.scale = Vector2(maxf(4.0, width_px) * 0.25, maxf(2.0, height_px) * 0.25)
	shadow.z_index = z_idx
	shadow.show_behind_parent = behind_parent
	host.add_child(shadow)
	if place_first:
		host.move_child(shadow, 0)
	return shadow
