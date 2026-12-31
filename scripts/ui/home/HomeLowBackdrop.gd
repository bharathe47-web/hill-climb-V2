class_name HomeLowBackdrop
extends TextureRect

## LOW quality only: draws the home screen's still background layers once into a single picture
## and shows that instead. Weak phones are limited by how many pixels they fill, and these layers
## each cover the whole screen. The clouds stop drifting; everything else looks the same.
## On HIGH the original layers are shown untouched.

## Wait for the clouds' intro fade (0.55 s) before taking the picture.
const SETTLE_SEC := 0.8

var _layers: Array[CanvasItem] = []
var _viewport: SubViewport = null
var _request := 0

## layers: consecutive siblings-in-draw-order, back to front.
func setup(layers: Array[CanvasItem]) -> void:
	name = "LowBackdrop"
	_layers = layers
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	visible = false

func _ready() -> void:
	resized.connect(refresh)
	var qm := get_node_or_null("/root/QualityManager")
	if qm != null:
		qm.tier_changed.connect(func(_low: bool): refresh())
	refresh()

func refresh() -> void:
	_request += 1
	_show_layers(true)
	var qm := get_node_or_null("/root/QualityManager")
	if qm == null or not qm.is_low() or DisplayServer.get_name() == "headless":
		_free_viewport()
		return
	var request := _request
	await get_tree().create_timer(SETTLE_SEC).timeout
	if request != _request or not is_inside_tree():
		return
	_bake()
	# The picture is ready after the next drawn frame; only then swap, so nothing flickers.
	await RenderingServer.frame_post_draw
	await get_tree().process_frame
	if request != _request or not is_inside_tree():
		return
	texture = _viewport.get_texture()
	_show_layers(false)

func _bake() -> void:
	_free_viewport()
	var window := get_window()
	var screen_xform := window.get_final_transform()
	_viewport = SubViewport.new()
	_viewport.size = Vector2i((get_viewport_rect().size * screen_xform.get_scale()).round())
	_viewport.disable_3d = true
	_viewport.render_target_update_mode = SubViewport.UPDATE_ONCE
	for layer in _layers:
		# No scripts or signals: these copies are only drawn once.
		var copy := layer.duplicate(0) as CanvasItem
		var holder := Node2D.new()
		holder.transform = (layer.get_parent() as CanvasItem).get_global_transform()
		_viewport.add_child(holder)
		holder.add_child(copy)
		if copy is Control:
			# The sky is anchored to its parent and grows both ways; pin the copy to the same rectangle.
			var rect := (layer as Control).get_rect()
			(copy as Control).grow_horizontal = Control.GROW_DIRECTION_END
			(copy as Control).grow_vertical = Control.GROW_DIRECTION_END
			(copy as Control).set_anchors_preset(Control.PRESET_TOP_LEFT)
			(copy as Control).position = rect.position
			(copy as Control).set_deferred(&"size", rect.size)
			(copy as Control).size = rect.size
	add_child(_viewport)
	_viewport.canvas_transform = Transform2D.IDENTITY.scaled(screen_xform.get_scale())

func _show_layers(show_layers: bool) -> void:
	visible = not show_layers
	for layer in _layers:
		if is_instance_valid(layer):
			layer.visible = show_layers

func _free_viewport() -> void:
	texture = null
	if is_instance_valid(_viewport):
		_viewport.queue_free()
	_viewport = null
