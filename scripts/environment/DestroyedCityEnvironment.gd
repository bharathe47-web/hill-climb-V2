class_name DestroyedCityEnvironment
extends ParallaxBackground

## DestroyedCityEnvironment: Layered parallax background for Survival Mode's sunny
## abandoned-city environment. Purely visual; never touches vehicle physics,
## collectibles, HUD, or terrain collision.

@export var cloud_drift_speed: float = 10.0
@export var enable_dust_drift: bool = true

@onready var cloud_layer: ParallaxLayer = get_node_or_null("CloudLayer")
@onready var skyline_layer: ParallaxLayer = get_node_or_null("DistantSkylineLayer")
@onready var midground_layer: ParallaxLayer = get_node_or_null("MidgroundLayer")
@onready var foreground_props_layer: ParallaxLayer = get_node_or_null("ForegroundPropsLayer")

## Full-screen layers that weak phones cannot afford. SkyBackdropColor is fully covered by the sky
## picture; the others are faint see-through haze.
const LOW_HIDDEN_LAYERS: Array[NodePath] = [
	^"SkyLayer/SkyBackdropColor",
	^"DistantSkylineLayer/AtmosphericHaze",
	^"MidgroundLayer/MidHorizonHaze",
	^"AtmosphereOverlayLayer/SunbeamsOverlay",
	^"AtmosphereOverlayLayer/DustFogOverlay",
]

var _last_vp_h: float = -1.0

func _ready() -> void:
	# Prevent camera zoom initialization / speed-zoom from shifting ParallaxLayers.
	scroll_ignore_camera_zoom = true
	_sync_viewport_layout()
	var qm := get_node_or_null("/root/QualityManager")
	if qm != null:
		qm.tier_changed.connect(_apply_quality)
		_apply_quality(qm.is_low())

func _apply_quality(low: bool) -> void:
	for path in LOW_HIDDEN_LAYERS:
		(get_node(path) as CanvasItem).visible = not low

## Resets layout state cleanly on race start / restart.
func reset_for_race_start() -> void:
	_last_vp_h = -1.0
	_sync_viewport_layout()

func _process(delta: float) -> void:
	if not is_inside_tree() or get_tree().paused:
		return
	if is_instance_valid(cloud_layer):
		cloud_layer.motion_offset.x += cloud_drift_speed * delta
	_sync_viewport_layout()

func _sync_viewport_layout() -> void:
	if not is_inside_tree():
		return
	var vp := get_viewport()
	var vp_h: float = vp.get_visible_rect().size.y if vp else 720.0
	if is_equal_approx(vp_h, _last_vp_h):
		return
	_last_vp_h = vp_h
	# Keep horizon layers anchored nicely behind the road at both 1280x720 and taller expanded aspects
	var extra_y: float = maxf(0.0, (vp_h - 720.0) * 0.5)
	if is_instance_valid(skyline_layer):
		skyline_layer.motion_offset.y = extra_y
	if is_instance_valid(midground_layer):
		midground_layer.motion_offset.y = extra_y
	if is_instance_valid(foreground_props_layer):
		foreground_props_layer.motion_offset.y = extra_y
