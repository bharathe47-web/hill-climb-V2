class_name IndianRoadsHUD
extends CanvasLayer

const RouteRegistry = preload("res://scripts/modes/indian_roads/RouteRegistry.gd")
const RoadsideLandmarkRegistry = preload("res://scripts/modes/indian_roads/RoadsideLandmarkRegistry.gd")
const ObstacleWarningHUDScript = preload("res://scripts/modes/indian_roads/ObstacleWarningHUD.gd")
const MobileSupport = preload("res://scripts/core/MobileSupport.gd")
const MobileLayout = preload("res://scripts/ui/MobileLayout.gd")

## IndianRoadsHUD: Specialized HUD for Indian Roads mode.
## Displays route progress, upcoming checkpoints, landmark discovery toasts,
## milestone distance, coins, and mobile driving touch controls.

signal pause_pressed
signal map_pressed
signal restart_pressed
signal return_to_menu_pressed

@onready var route_title_label: Label = %RouteTitleLabel
@onready var distance_label: Label = %DistanceLabel
@onready var next_wp_label: Label = %NextWaypointLabel
@onready var section_badge_label: Label = get_node_or_null("%SectionBadgeLabel")
@onready var coins_label: Label = %CoinsLabel
@onready var fuel_label: Label = get_node_or_null("%FuelLabel")
@onready var fuel_bar: ProgressBar = get_node_or_null("%FuelBar")
@onready var nitro_label: Label = get_node_or_null("%NitroLabel")
@onready var nitro_bar: ProgressBar = get_node_or_null("%NitroBar")
@onready var toast_panel: PanelContainer = %ToastPanel
@onready var toast_label: Label = %ToastLabel
@onready var toast_sub_label: Label = %ToastSubLabel
@onready var map_button: Button = get_node_or_null("%MapButton")
@onready var pause_button: Button = %PauseButton
@onready var gas_button: TouchScreenButton = get_node_or_null("%GasButton")
@onready var brake_button: TouchScreenButton = get_node_or_null("%BrakeButton")
@onready var nitro_button: TouchScreenButton = get_node_or_null("%NitroButton")

const TOAST_HOLD_S: float = 1.5
const MAX_NOTICE_QUEUE: int = 3

var _toast_tween: Tween = null
var _toast_queue: Array[Dictionary] = []
var _last_dist_int: int = -1
var _last_total_int: int = -1
var obstacle_hud: ObstacleWarningHUDScript = null
var _wood_ornaments: Control = null
var _nav_progress_strip: Control = null
var _nav_progress_ratio: float = 0.0
var _eye_button: Button = null
var _eye_active_info: Dictionary = {}
var _eye_active_asset_path: String = ""
var _info_modal: Control = null
var _info_modal_img: TextureRect = null
var _info_modal_title: Label = null
var _info_modal_loc: Label = null
var _info_modal_desc: Label = null
var _info_modal_famous: Label = null
var _info_modal_fact: Label = null
var _info_prev_paused: bool = false
var _fuel_low_fill_style: StyleBox = null
var _fuel_normal_fill_style: StyleBox = null
var _nitro_fill_style: StyleBox = null
static var _wood_plank_tex: Texture2D = null
static var _rivet_tex: Texture2D = null
static var _mile_marker_tex: Texture2D = null
static var _gauge_housing_tex: Texture2D = null
static var _gauge_fill_textures: Dictionary = {}

static func _get_wood_plank_texture() -> Texture2D:
	if _wood_plank_tex != null:
		return _wood_plank_tex
	# Shared 512x88 tileable carved oak plank texture matching existing pedal & wood-board UI art
	var w := 512
	var h := 88
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	var c_top := Color(0.96, 0.58, 0.13, 1.0)
	var c_mid := Color(0.83, 0.42, 0.05, 1.0)
	var c_bot := Color(0.58, 0.24, 0.02, 1.0)
	# Deterministic soft elliptical wood-knot centers across the tile
	var knots: Array[Vector2] = [Vector2(108.0, 22.0), Vector2(316.0, 62.0), Vector2(442.0, 27.0)]
	for y in range(h):
		var ty := float(y) / float(h - 1)
		var base := c_top.lerp(c_mid, clampf(ty * 1.4, 0.0, 1.0))
		if ty > 0.56:
			base = c_mid.lerp(c_bot, (ty - 0.56) / 0.44)
		# Plank groove & sunlit lower bevel seam
		var seam_shade := 0.0
		if y >= 42 and y <= 44:
			seam_shade = -0.26
		elif y == 45:
			seam_shade = 0.16
		elif y == 41:
			seam_shade = -0.10
		# Upper-left directional specular crest along top bevel
		var top_glint := clampf(1.0 - float(y) / 8.5, 0.0, 1.0) * 0.25
		var bot_shade := -clampf((float(y) - float(h - 8)) / 8.0, 0.0, 1.0) * 0.18
		for x in range(w):
			var fx := float(x)
			var fy := float(y)
			# Periodic seamless multi-octave grain (periods divide 512 cleanly for invisible horizontal tiling)
			var warp := sin(fx * TAU / 512.0 + fy * 0.06) * 2.2 + sin(fx * TAU / 256.0 - fy * 0.04) * 1.1
			var knot_warp := 0.0
			var knot_dark := 0.0
			for kp in knots:
				var dx := (fx - kp.x) * 0.18
				var dy := (fy - kp.y) * 1.25
				var dist := sqrt(dx * dx + dy * dy)
				if dist < 14.0:
					var w_f := 1.0 - dist / 14.0
					knot_warp += w_f * 2.8 * signf(fy - kp.y)
					knot_dark -= smoothstep(4.5, 0.0, dist) * 0.14
			var g1 := sin((fy + warp + knot_warp) * 0.72) * 0.045
			var g2 := sin((fy * 2.1 + fx * TAU / 128.0 + warp * 0.6)) * 0.020
			var fine_fiber := sin(fy * 3.8 + sin(fx * TAU / 64.0) * 0.9) * 0.012
			var delta_v := g1 + g2 + fine_fiber + knot_dark + seam_shade + top_glint + bot_shade
			var col := Color(
				clampf(base.r + delta_v * 0.96, 0.0, 1.0),
				clampf(base.g + delta_v * 0.72, 0.0, 1.0),
				clampf(base.b + delta_v * 0.24, 0.0, 1.0),
				1.0
			)
			img.set_pixel(x, y, col)
	_wood_plank_tex = ImageTexture.create_from_image(img)
	return _wood_plank_tex

static func _get_rivet_texture() -> Texture2D:
	if _rivet_tex != null:
		return _rivet_tex
	# Shared 24x24 brushed pewter/steel slotted rivet matching survival_hud panels (upper-left light)
	var sz := 24
	var img := Image.create(sz, sz, false, Image.FORMAT_RGBA8)
	var center := Vector2(11.5, 11.5)
	for y in range(sz):
		for x in range(sz):
			var p := Vector2(float(x), float(y))
			var d := p.distance_to(center)
			var d_sh := (p - Vector2(0.8, 1.4)).distance_to(center)
			var col := Color(0, 0, 0, 0)
			if d <= 7.8:
				var rel := (p - center) / 7.8
				var lit := clampf((-rel.x * 0.55 - rel.y * 0.65 + 0.5) * 0.95, 0.0, 1.0)
				var base := Color(0.28, 0.31, 0.36, 1.0).lerp(Color(0.78, 0.83, 0.88, 1.0), lit)
				# Specular upper-left dot
				if p.distance_to(center + Vector2(-2.2, -2.4)) < 2.2:
					base = base.lerp(Color(0.98, 0.99, 1.0, 1.0), 0.7)
				# Slotted screw groove along diagonal
				var slot_dist := absf((rel.x + rel.y) * 0.707)
				if slot_dist < 0.16 and rel.length() < 0.76:
					base = Color(0.11, 0.12, 0.15, 1.0)
				elif d > 6.3:
					base = Color(0.12, 0.13, 0.16, 1.0)
				col = base
			elif d_sh <= 8.8:
				col = Color(0.08, 0.03, 0.01, (1.0 - clampf((d_sh - 7.0) / 1.8, 0.0, 1.0)) * 0.75)
			img.set_pixel(x, y, col)
	_rivet_tex = ImageTexture.create_from_image(img)
	return _rivet_tex

static func _get_mile_marker_tex() -> Texture2D:
	if _mile_marker_tex != null:
		return _mile_marker_tex
	# Shared 24x24 inset highway mile-marker icon inside a brass/dark badge
	var sz := 24
	var img := Image.create(sz, sz, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	for y in range(sz):
		for x in range(sz):
			var p := Vector2(float(x), float(y))
			var col := Color(0, 0, 0, 0)
			# Dark circular dial well with brass top rim highlight
			var d := p.distance_to(Vector2(11.5, 11.5))
			if d <= 11.0:
				col = Color(0.11, 0.05, 0.02, 0.95)
				if d >= 9.6:
					col = Color(0.76, 0.56, 0.22, 1.0) if y < 12 else Color(0.26, 0.15, 0.06, 1.0)
			# Inner milestone pillar shape (rounded top + golden NH header + crisp white body)
			if x >= 6 and x <= 17 and y >= 4 and y <= 19:
				var top_arch_ok := (y >= 8) or (Vector2(float(x), float(y)).distance_to(Vector2(11.5, 8.5)) <= 5.8)
				if top_arch_ok:
					if x == 6 or x == 17 or y == 19 or (y < 8 and Vector2(float(x), float(y)).distance_to(Vector2(11.5, 8.5)) >= 4.7):
						col = Color(0.15, 0.07, 0.02, 1.0)
					elif y <= 9:
						col = Color(0.99, 0.78, 0.14, 1.0) if x < 13 else Color(0.86, 0.60, 0.08, 1.0)
					else:
						col = Color(0.97, 0.96, 0.92, 1.0) if x < 13 else Color(0.83, 0.82, 0.78, 1.0)
						if (y == 13 or y == 15) and x >= 9 and x <= 14:
							col = Color(0.28, 0.22, 0.18, 0.9)
			img.set_pixel(x, y, col)
	_mile_marker_tex = ImageTexture.create_from_image(img)
	return _mile_marker_tex

static func _get_gauge_housing_texture() -> Texture2D:
	if _gauge_housing_tex != null:
		return _gauge_housing_tex
	# Shared 64x18 recessed metal/glass housing trough texture
	var w := 64
	var h := 18
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	for y in range(h):
		var ty := float(y) / float(h - 1)
		for x in range(w):
			var col := Color(0.08, 0.09, 0.11, 1.0)
			if y == 0:
				col = Color(0.05, 0.05, 0.07, 1.0)
			elif y == 1:
				col = Color(0.38, 0.42, 0.48, 1.0) # Upper metallic rim catchlight
			elif y == h - 1:
				col = Color(0.22, 0.24, 0.28, 1.0) # Bottom lip rim
			elif y == h - 2:
				col = Color(0.04, 0.05, 0.06, 1.0)
			else:
				# Deep concave inner trough darker near top shadow
				var depth := clampf((ty - 0.12) / 0.76, 0.0, 1.0)
				col = Color(0.04, 0.05, 0.07, 1.0).lerp(Color(0.12, 0.14, 0.18, 1.0), depth)
			if x <= 1 or x >= w - 2:
				col = Color(0.18, 0.20, 0.24, 1.0)
			img.set_pixel(x, y, col)
	_gauge_housing_tex = ImageTexture.create_from_image(img)
	return _gauge_housing_tex

static func _get_gauge_fill_texture(kind: String) -> Texture2D:
	if _gauge_fill_textures.has(kind):
		return _gauge_fill_textures[kind] as Texture2D
	var w := 128
	var h := 18
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	var edge_c := Color(0.75, 0.28, 0.02, 1.0)
	var mid_c := Color(0.99, 0.64, 0.09, 1.0)
	var core_c := Color(1.0, 0.92, 0.48, 1.0)
	if kind == "fuel_low":
		edge_c = Color(0.58, 0.07, 0.05, 1.0)
		mid_c = Color(0.96, 0.22, 0.12, 1.0)
		core_c = Color(1.0, 0.68, 0.44, 1.0)
	elif kind == "nitro":
		edge_c = Color(0.04, 0.34, 0.68, 1.0)
		mid_c = Color(0.10, 0.78, 0.98, 1.0)
		core_c = Color(0.74, 0.98, 1.0, 1.0)
	for y in range(h):
		var ty := float(y) / float(h - 1)
		# Vertical convex liquid tube shading: bright upper specular core -> saturated mid -> rich shaded underside
		var center_v := clampf(1.0 - absf(ty - 0.36) * 2.15, 0.0, 1.0)
		var base := edge_c.lerp(mid_c, clampf(1.0 - absf(ty - 0.48) * 1.4, 0.0, 1.0))
		base = base.lerp(core_c, center_v * 0.72)
		if y >= 2 and y <= 4:
			base = base.lerp(Color(1.0, 1.0, 0.96, 1.0), 0.34)
		for x in range(w):
			var tx := float(x) / float(w - 1)
			# Subtle brightness buildup toward full end + diagonal micro-shimmer
			var h_boost := (tx - 0.45) * 0.12
			var col := Color(
				clampf(base.r + h_boost, 0.0, 1.0),
				clampf(base.g + h_boost * 0.85, 0.0, 1.0),
				clampf(base.b + h_boost * 0.65, 0.0, 1.0),
				1.0
			)
			img.set_pixel(x, y, col)
	var tex := ImageTexture.create_from_image(img)
	_gauge_fill_textures[kind] = tex
	return tex

static func _draw_carved_recess(canvas: Control, r: Rect2) -> void:
	# Recessed walnut cavity carved INTO the main oak beam (upper-left overhang cast shadow + bottom catchlight)
	canvas.draw_rect(r, Color(0.14, 0.06, 0.02, 0.90), true)
	canvas.draw_rect(Rect2(r.position, Vector2(r.size.x, minf(6.0, r.size.y * 0.25))), Color(0.05, 0.02, 0.01, 0.45), true)
	canvas.draw_rect(r, Color(0.08, 0.03, 0.01, 0.98), false, 2.0)
	canvas.draw_line(Vector2(r.position.x + 2.0, r.position.y + 2.0), Vector2(r.end.x - 2.0, r.position.y + 2.0), Color(0.03, 0.01, 0.0, 0.72), 1.5)
	canvas.draw_line(Vector2(r.position.x + 2.0, r.position.y + 2.0), Vector2(r.position.x + 2.0, r.end.y - 2.0), Color(0.03, 0.01, 0.0, 0.52), 1.5)
	canvas.draw_line(Vector2(r.position.x + 2.0, r.end.y - 1.0), Vector2(r.end.x - 2.0, r.end.y - 1.0), Color(0.98, 0.70, 0.28, 0.34), 1.2)

static func _draw_metal_divider(canvas: Control, x_mid: float, top_y: float, bot_y: float, rivet_tex: Texture2D) -> void:
	var strap_w := 6.0
	var r := Rect2(x_mid - strap_w * 0.5, top_y, strap_w, bot_y - top_y)
	canvas.draw_rect(r, Color(0.24, 0.27, 0.32, 0.96), true)
	canvas.draw_line(Vector2(r.position.x + 1.0, r.position.y), Vector2(r.position.x + 1.0, r.end.y), Color(0.68, 0.74, 0.80, 0.65), 1.2)
	canvas.draw_line(Vector2(r.end.x - 0.5, r.position.y), Vector2(r.end.x - 0.5, r.end.y), Color(0.08, 0.09, 0.11, 0.88), 1.2)
	if rivet_tex:
		canvas.draw_texture_rect(rivet_tex, Rect2(x_mid - 6.0, top_y - 2.0, 12.0, 12.0), false)
		canvas.draw_texture_rect(rivet_tex, Rect2(x_mid - 6.0, bot_y - 10.0, 12.0, 12.0), false)

static func _draw_corner_bracket(canvas: Control, corner: Vector2, sx: float, sy: float, rivet_tex: Texture2D) -> void:
	# L-shaped hammered iron bracket flush to wood corner
	var arm_len := 18.0
	var arm_t := 6.0
	var pts := PackedVector2Array([
		corner,
		corner + Vector2(sx * arm_len, 0.0),
		corner + Vector2(sx * arm_len, sy * arm_t),
		corner + Vector2(sx * arm_t, sy * arm_t),
		corner + Vector2(sx * arm_t, sy * arm_len),
		corner + Vector2(0.0, sy * arm_len),
	])
	canvas.draw_colored_polygon(pts, Color(0.22, 0.25, 0.30, 0.96))
	canvas.draw_polyline(pts, Color(0.07, 0.08, 0.10, 0.95), 1.2, true)
	if sy > 0.0:
		canvas.draw_line(corner + Vector2(sx * 2.0, sy * 1.5), corner + Vector2(sx * (arm_len - 2.0), sy * 1.5), Color(0.66, 0.72, 0.78, 0.65), 1.2)
	if rivet_tex:
		var rp := corner + Vector2(sx * 9.0, sy * 9.0)
		canvas.draw_texture_rect(rivet_tex, Rect2(rp - Vector2(6.5, 6.5), Vector2(13.0, 13.0)), false)

func _attach_gauge_housing_overlay(bar: ProgressBar) -> void:
	if not is_instance_valid(bar):
		return
	var bg_sb := StyleBoxTexture.new()
	bg_sb.texture = _get_gauge_housing_texture()
	bg_sb.texture_margin_left = 4.0
	bg_sb.texture_margin_right = 4.0
	bg_sb.texture_margin_top = 4.0
	bg_sb.texture_margin_bottom = 4.0
	bar.add_theme_stylebox_override("background", bg_sb)

	if bar.get_node_or_null("GaugeTickOverlay") != null:
		return
	var overlay := Control.new()
	overlay.name = "GaugeTickOverlay"
	overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	overlay.draw.connect(func():
		if not is_instance_valid(overlay) or not is_instance_valid(bar):
			return
		var sz := overlay.size
		if sz.x < 16.0 or sz.y < 6.0:
			return
		# Specular upper glass reflection strip across gauge lens
		overlay.draw_line(Vector2(4.0, 3.0), Vector2(sz.x - 4.0, 3.0), Color(1.0, 1.0, 1.0, 0.28), 1.2)
		# Crisp etched 25%, 50%, 75% calibration tick marks along gauge length
		for frac in [0.25, 0.50, 0.75]:
			var tx := sz.x * float(frac)
			var is_mid := absf(float(frac) - 0.50) < 0.05
			var tick_h := sz.y * (0.46 if is_mid else 0.34)
			overlay.draw_line(Vector2(tx, 2.0), Vector2(tx, 2.0 + tick_h), Color(0.06, 0.07, 0.09, 0.62), 1.6)
			overlay.draw_line(Vector2(tx + 1.0, 2.0), Vector2(tx + 1.0, 2.0 + tick_h * 0.85), Color(0.95, 0.98, 1.0, 0.36), 1.0)
		# Metallic bezel frame rim (upper-left lit rim, dark lower-right lip)
		overlay.draw_rect(Rect2(0.5, 0.5, sz.x - 1.0, sz.y - 1.0), Color(0.10, 0.11, 0.14, 0.95), false, 1.5)
		overlay.draw_line(Vector2(2.0, 1.0), Vector2(sz.x - 2.0, 1.0), Color(0.58, 0.64, 0.70, 0.55), 1.0)
		overlay.draw_line(Vector2(2.0, sz.y - 1.0), Vector2(sz.x - 2.0, sz.y - 1.0), Color(0.32, 0.36, 0.42, 0.55), 1.0)
	)
	bar.add_child(overlay)

func _apply_wooden_hud_theme() -> void:
	var top_bar := get_node_or_null("TopBar") as PanelContainer
	if is_instance_valid(top_bar):
		var tex := _get_wood_plank_texture()
		var sb := StyleBoxTexture.new()
		sb.texture = tex
		sb.texture_margin_left = 12.0
		sb.texture_margin_right = 12.0
		sb.texture_margin_top = 8.0
		sb.texture_margin_bottom = 8.0
		sb.axis_stretch_horizontal = StyleBoxTexture.AXIS_STRETCH_MODE_TILE
		sb.axis_stretch_vertical = StyleBoxTexture.AXIS_STRETCH_MODE_STRETCH
		top_bar.add_theme_stylebox_override("panel", sb)

		# Ensure crisp inset mile-marker icon & integrated carved-brass nav strip inside RouteInfoVBox
		var route_vbox := top_bar.get_node_or_null("Margin/HBox/RouteInfoVBox") as VBoxContainer
		if is_instance_valid(route_vbox) and route_vbox.get_node_or_null("NavProgressStrip") == null:
			var strip := Control.new()
			strip.name = "NavProgressStrip"
			strip.custom_minimum_size = Vector2(80.0, 9.0)
			strip.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			strip.mouse_filter = Control.MOUSE_FILTER_IGNORE
			strip.draw.connect(func():
				if not is_instance_valid(strip):
					return
				var ssz := strip.size
				if ssz.x < 12.0:
					return
				# Recessed brass groove track integrated into the carved RouteInfo recess
				var track := Rect2(0.0, 1.0, ssz.x, ssz.y - 2.0)
				strip.draw_rect(track, Color(0.08, 0.03, 0.01, 0.94), true)
				strip.draw_rect(track, Color(0.82, 0.62, 0.24, 0.72), false, 1.0)
				var fill_w := clampf((ssz.x - 2.0) * _nav_progress_ratio, 0.0, ssz.x - 2.0)
				if fill_w > 1.5:
					strip.draw_rect(Rect2(1.0, 2.0, fill_w, maxf(1.0, track.size.y - 2.0)), Color(0.28, 0.88, 0.46, 0.98), true)
					strip.draw_line(Vector2(1.0, 2.0), Vector2(1.0 + fill_w, 2.0), Color(0.80, 1.0, 0.74, 0.86), 1.0)
				# Milestone quarter ticks along the brass rail
				for frac in [0.25, 0.50, 0.75]:
					var tx := ssz.x * float(frac)
					strip.draw_line(Vector2(tx, 1.0), Vector2(tx, ssz.y - 1.0), Color(0.95, 0.84, 0.52, 0.44), 1.0)
				# Start & Finish tiny brass end-caps
				strip.draw_rect(Rect2(0.0, 0.5, 2.5, ssz.y - 1.0), Color(0.92, 0.74, 0.34, 0.90), true)
				strip.draw_rect(Rect2(ssz.x - 2.5, 0.5, 2.5, ssz.y - 1.0), Color(1.0, 0.84, 0.34, 0.95), true)
				# Glowing travel marker dot at current route position
				var marker_x := clampf(1.0 + fill_w, 4.0, ssz.x - 4.0)
				strip.draw_circle(Vector2(marker_x, ssz.y * 0.5), 4.2, Color(1.0, 0.92, 0.36, 1.0))
				strip.draw_circle(Vector2(marker_x, ssz.y * 0.5), 2.0, Color(1.0, 0.99, 0.94, 1.0))
			)
			route_vbox.add_child(strip)
			route_vbox.move_child(strip, 1)
			_nav_progress_strip = strip

		var metrics_hbox := top_bar.get_node_or_null("Margin/HBox/RouteInfoVBox/MetricsHBox") as HBoxContainer
		if is_instance_valid(metrics_hbox) and metrics_hbox.get_node_or_null("MileMarkerIcon") == null:
			metrics_hbox.add_theme_constant_override("separation", 10)
			var mile_icon := TextureRect.new()
			mile_icon.name = "MileMarkerIcon"
			mile_icon.texture = _get_mile_marker_tex()
			mile_icon.custom_minimum_size = Vector2(20, 20)
			mile_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			mile_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			mile_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
			metrics_hbox.add_child(mile_icon)
			metrics_hbox.move_child(mile_icon, 0)

		if _wood_ornaments == null:
			var hbox_ctrl_sig := top_bar.get_node_or_null("Margin/HBox") as Container
			if is_instance_valid(hbox_ctrl_sig):
				hbox_ctrl_sig.sort_children.connect(func(): if is_instance_valid(top_bar): top_bar.queue_redraw())
			top_bar.draw.connect(func():
				if not is_instance_valid(top_bar):
					return
				var sz := top_bar.size
				if sz.x < 40.0 or sz.y < 20.0:
					return
				# Carved wood outer frame bevel (upper-left sun highlight, deep dark bottom shadow)
				top_bar.draw_rect(Rect2(1.5, 1.5, sz.x - 3.0, sz.y - 3.0), Color(0.14, 0.05, 0.01, 1.0), false, 3.0)
				top_bar.draw_line(Vector2(4.0, 4.0), Vector2(sz.x - 4.0, 4.0), Color(1.0, 0.92, 0.58, 0.62), 2.0)
				top_bar.draw_line(Vector2(4.0, 4.0), Vector2(4.0, sz.y - 4.0), Color(1.0, 0.88, 0.48, 0.36), 1.5)
				top_bar.draw_line(Vector2(4.0, sz.y - 4.0), Vector2(sz.x - 4.0, sz.y - 4.0), Color(0.10, 0.03, 0.01, 0.78), 2.2)

				var margin_ctrl := top_bar.get_node_or_null("Margin") as Control
				var hbox_ctrl := top_bar.get_node_or_null("Margin/HBox") as Control
				var base_off := (margin_ctrl.position if is_instance_valid(margin_ctrl) else Vector2.ZERO) + (hbox_ctrl.position if is_instance_valid(hbox_ctrl) else Vector2.ZERO)

				# 1. Carved walnut recess behind Route Info & Distance compartment
				var route_node := top_bar.get_node_or_null("Margin/HBox/RouteInfoVBox") as Control
				var r_rect := Rect2()
				if is_instance_valid(route_node) and route_node.size.x > 60.0:
					r_rect = Rect2(base_off + route_node.position - Vector2(10.0, 3.0), route_node.size + Vector2(18.0, 6.0))
					_draw_carved_recess(top_bar, r_rect)

				# 2. Carved walnut recess behind Coins counter
				var coins_node := top_bar.get_node_or_null("Margin/HBox/CoinsHBox") as Control
				var c_rect := Rect2()
				if is_instance_valid(coins_node) and coins_node.size.x > 12.0 and coins_node.position.x > 80.0:
					c_rect = Rect2(base_off + coins_node.position - Vector2(10.0, 3.0), coins_node.size + Vector2(20.0, 6.0))
					_draw_carved_recess(top_bar, c_rect)

				# 3. Carved walnut recess behind Fuel/Nitro gauges
				var gauges_node := top_bar.get_node_or_null("Margin/HBox/GaugesVBox") as Control
				var g_rect := Rect2()
				if is_instance_valid(gauges_node) and gauges_node.size.x > 40.0 and gauges_node.position.x > 120.0:
					g_rect = Rect2(base_off + gauges_node.position - Vector2(10.0, 3.0), gauges_node.size + Vector2(20.0, 6.0))
					_draw_carved_recess(top_bar, g_rect)

				# 4. Carved recess dock framing MapButton & PauseButton without touching button hitboxes
				var map_btn := top_bar.get_node_or_null("Margin/HBox/MapButton") as Control
				var pause_btn := top_bar.get_node_or_null("Margin/HBox/PauseButton") as Control
				var ctrl_rect := Rect2()
				if is_instance_valid(map_btn) and is_instance_valid(pause_btn) and pause_btn.position.x > 120.0:
					var p0 := base_off + map_btn.position - Vector2(7.0, 3.0)
					var p1 := base_off + pause_btn.position + pause_btn.size + Vector2(7.0, 3.0)
					ctrl_rect = Rect2(p0, p1 - p0)
					_draw_carved_recess(top_bar, ctrl_rect)

				# Metal riveted section divider straps & corner iron brackets
				var riv := _get_rivet_texture()
				if r_rect.size.x > 0.0 and c_rect.size.x > 0.0:
					_draw_metal_divider(top_bar, (r_rect.end.x + c_rect.position.x) * 0.5, 6.0, sz.y - 6.0, riv)
				if c_rect.size.x > 0.0 and g_rect.size.x > 0.0:
					_draw_metal_divider(top_bar, (c_rect.end.x + g_rect.position.x) * 0.5, 6.0, sz.y - 6.0, riv)
				if g_rect.size.x > 0.0 and ctrl_rect.size.x > 0.0:
					_draw_metal_divider(top_bar, (g_rect.end.x + ctrl_rect.position.x) * 0.5, 6.0, sz.y - 6.0, riv)

				_draw_corner_bracket(top_bar, Vector2(2.0, 2.0), 1.0, 1.0, riv)
				_draw_corner_bracket(top_bar, Vector2(sz.x - 2.0, 2.0), -1.0, 1.0, riv)
				_draw_corner_bracket(top_bar, Vector2(2.0, sz.y - 2.0), 1.0, -1.0, riv)
				_draw_corner_bracket(top_bar, Vector2(sz.x - 2.0, sz.y - 2.0), -1.0, -1.0, riv)
			)
			top_bar.resized.connect(func():
				if is_instance_valid(top_bar):
					_adapt_topbar_for_viewport(top_bar)
					top_bar.queue_redraw()
			)
			top_bar.call_deferred("queue_redraw")
			_wood_ornaments = top_bar

	# High-contrast readable dashboard typography (bold SystemFont inside dark carved walnut recesses)
	var hud_font := SystemFont.new()
	hud_font.font_names = PackedStringArray(["Noto Sans", "Roboto", "DejaVu Sans", "Liberation Sans", "sans-serif"])
	hud_font.font_weight = 700
	var outline_col := Color(0.08, 0.03, 0.01, 0.98)
	for lbl_info in [
		{"n": route_title_label, "col": Color(1.0, 0.93, 0.62, 1.0), "out": 4, "sz": 15, "fnt": hud_font},
		{"n": distance_label, "col": Color(1.0, 0.98, 0.90, 1.0), "out": 3, "sz": 13, "fnt": hud_font},
		{"n": next_wp_label, "col": Color(0.56, 0.94, 1.0, 1.0), "out": 3, "sz": 13, "fnt": hud_font},
		{"n": section_badge_label, "col": Color(0.68, 1.0, 0.56, 1.0), "out": 3, "sz": 12, "fnt": hud_font},
		{"n": coins_label, "col": Color(1.0, 0.92, 0.34, 1.0), "out": 4, "sz": 16, "fnt": hud_font},
		{"n": fuel_label, "col": Color(1.0, 0.88, 0.42, 1.0), "out": 3, "sz": 12, "fnt": hud_font},
		{"n": nitro_label, "col": Color(0.56, 0.94, 1.0, 1.0), "out": 3, "sz": 12, "fnt": hud_font},
	]:
		var lbl := lbl_info["n"] as Label
		if is_instance_valid(lbl):
			lbl.add_theme_font_override("font", lbl_info["fnt"] as Font)
			lbl.add_theme_color_override("font_color", lbl_info["col"])
			lbl.add_theme_color_override("font_outline_color", outline_col)
			lbl.add_theme_constant_override("outline_size", int(lbl_info["out"]))
			lbl.add_theme_font_size_override("font_size", int(lbl_info["sz"]))

	# Shared recessed gauge housing + rich center-bright gradient fills for Fuel & Nitro
	_fuel_normal_fill_style = StyleBoxTexture.new()
	_fuel_normal_fill_style.texture = _get_gauge_fill_texture("fuel_normal")
	_fuel_normal_fill_style.texture_margin_left = 4.0
	_fuel_normal_fill_style.texture_margin_right = 4.0
	_fuel_normal_fill_style.texture_margin_top = 3.0
	_fuel_normal_fill_style.texture_margin_bottom = 3.0

	_fuel_low_fill_style = StyleBoxTexture.new()
	_fuel_low_fill_style.texture = _get_gauge_fill_texture("fuel_low")
	_fuel_low_fill_style.texture_margin_left = 4.0
	_fuel_low_fill_style.texture_margin_right = 4.0
	_fuel_low_fill_style.texture_margin_top = 3.0
	_fuel_low_fill_style.texture_margin_bottom = 3.0

	_nitro_fill_style = StyleBoxTexture.new()
	_nitro_fill_style.texture = _get_gauge_fill_texture("nitro")
	_nitro_fill_style.texture_margin_left = 4.0
	_nitro_fill_style.texture_margin_right = 4.0
	_nitro_fill_style.texture_margin_top = 3.0
	_nitro_fill_style.texture_margin_bottom = 3.0

	if is_instance_valid(fuel_bar):
		_attach_gauge_housing_overlay(fuel_bar)
		fuel_bar.add_theme_stylebox_override("fill", _fuel_normal_fill_style)
	if is_instance_valid(nitro_bar):
		_attach_gauge_housing_overlay(nitro_bar)
		nitro_bar.add_theme_stylebox_override("fill", _nitro_fill_style)
	if is_instance_valid(top_bar):
		_adapt_topbar_for_viewport(top_bar)

func _ready() -> void:
	_apply_wooden_hud_theme()
	# Visual press/release animation; the TouchScreenButtons keep driving their input actions.
	PedalPressAnimator.attach(gas_button, &"accelerate", -1.0)
	PedalPressAnimator.attach(brake_button, &"brake_reverse", 1.0)
	_connect_pedal_tilt(gas_button, &"tilt_right")
	_connect_pedal_tilt(brake_button, &"tilt_left")
	var touch_controls := get_node_or_null("TouchControls") as Control
	if touch_controls:
		touch_controls.resized.connect(_layout_touch_controls)
		_layout_touch_controls()
	if is_instance_valid(toast_panel):
		toast_panel.visible = false
	if is_instance_valid(pause_button):
		pause_button.pressed.connect(func(): pause_pressed.emit())
	if is_instance_valid(map_button):
		map_button.pressed.connect(func(): map_pressed.emit())
	if not is_instance_valid(obstacle_hud):
		obstacle_hud = ObstacleWarningHUDScript.new()
		obstacle_hud.name = "ObstacleWarningHUD"
		add_child(obstacle_hud)
	obstacle_hud.set_enabled_for_route(false)
	_build_landmark_eye_ui()
	if MobileSupport.is_mobile():
		_apply_mobile_layout()

## A TouchScreenButton can only press one action, so the pedal's tilt follows its signals (phones only).
func _connect_pedal_tilt(pedal: TouchScreenButton, tilt_action: StringName) -> void:
	if not is_instance_valid(pedal) or not MobileSupport.is_mobile():
		return
	pedal.pressed.connect(MobileSupport.set_pedal_tilt.bind(tilt_action, true))
	pedal.released.connect(MobileSupport.set_pedal_tilt.bind(tilt_action, false))
	# `released` is not emitted when the button leaves the tree while held.
	pedal.tree_exiting.connect(MobileSupport.set_pedal_tilt.bind(tilt_action, false))

func _notification(what: int) -> void:
	if MobileSupport.is_going_to_background(what):
		_release_touch_buttons()

## Hiding a held TouchScreenButton makes the engine release it and its action.
func _release_touch_buttons() -> void:
	for button: TouchScreenButton in [gas_button, brake_button, nitro_button]:
		if is_instance_valid(button) and button.is_pressed():
			button.hide()
			button.show()

func set_obstacle_hud_enabled(_enabled: bool) -> void:
	# Old obstacle alert UI removed globally across all maps
	if is_instance_valid(obstacle_hud):
		obstacle_hud.set_enabled_for_route(false)

func setup_route_info(state_name: String, start_city: String, dest_city: String) -> void:
	_last_dist_int = -1
	_last_total_int = -1
	_toast_queue.clear()
	set_active_landmark_eye({}, "")
	close_landmark_info_modal()
	if is_instance_valid(_toast_tween):
		_toast_tween.kill()
	if is_instance_valid(toast_panel):
		toast_panel.visible = false
		toast_panel.modulate.a = 0.0
	if is_instance_valid(route_title_label):
		route_title_label.text = "%s: %s → %s" % [state_name.to_upper(), start_city.to_upper(), dest_city.to_upper()]
	if is_instance_valid(section_badge_label):
		section_badge_label.visible = (section_badge_label.text.strip_edges() != "")

func set_section_badge(section_text: String) -> void:
	if not is_instance_valid(section_badge_label):
		section_badge_label = get_node_or_null("%SectionBadgeLabel")
	if is_instance_valid(section_badge_label):
		if section_text == "":
			section_badge_label.text = ""
			section_badge_label.visible = false
		else:
			section_badge_label.text = "• " + section_text.to_upper()
			section_badge_label.visible = true

func _adapt_topbar_for_viewport(top_bar: PanelContainer) -> void:
	var w := top_bar.size.x
	if w < 10.0:
		var vp := get_viewport()
		w = vp.get_visible_rect().size.x if vp else 1280.0
	var compact := w < 980.0
	var wide := w > 1520.0
	var margin_node := top_bar.get_node_or_null("Margin") as MarginContainer
	var hbox := top_bar.get_node_or_null("Margin/HBox") as HBoxContainer
	var m_side := 12 if compact else (28 if wide else 20)
	if is_instance_valid(margin_node):
		margin_node.add_theme_constant_override("margin_left", m_side)
		margin_node.add_theme_constant_override("margin_right", m_side)
	if is_instance_valid(hbox):
		hbox.add_theme_constant_override("separation", 8 if compact else (18 if wide else 14))
	var bar_w := 84.0 if compact else (152.0 if wide else 126.0)
	if is_instance_valid(fuel_bar):
		fuel_bar.custom_minimum_size.x = bar_w
	if is_instance_valid(nitro_bar):
		nitro_bar.custom_minimum_size.x = bar_w
	var lbl_min := 62.0 if compact else (84.0 if wide else 78.0)
	if is_instance_valid(fuel_label):
		fuel_label.custom_minimum_size.x = lbl_min
	if is_instance_valid(nitro_label):
		nitro_label.custom_minimum_size.x = lbl_min
	if is_instance_valid(route_title_label):
		route_title_label.add_theme_font_size_override("font_size", 13 if compact else (17 if wide else 15))
		route_title_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	if is_instance_valid(distance_label):
		distance_label.add_theme_font_size_override("font_size", 11 if compact else (14 if wide else 13))
	if is_instance_valid(next_wp_label):
		next_wp_label.add_theme_font_size_override("font_size", 11 if compact else (14 if wide else 13))
		next_wp_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	if is_instance_valid(section_badge_label):
		section_badge_label.add_theme_font_size_override("font_size", 10 if compact else (13 if wide else 12))
	if MobileSupport.is_mobile():
		_adapt_topbar_for_mobile(margin_node, m_side)
	if is_instance_valid(_nav_progress_strip):
		_nav_progress_strip.queue_redraw()

## Phones: readable dashboard text, thumb-sized Map/Pause buttons and room for a notch.
func _adapt_topbar_for_mobile(margin_node: MarginContainer, m_side: int) -> void:
	var inset := maxi(m_side, int(MobileLayout.side_inset(self)))
	if is_instance_valid(margin_node):
		margin_node.add_theme_constant_override("margin_left", inset)
		margin_node.add_theme_constant_override("margin_right", inset)
	for spec: Array in [[route_title_label, 19], [distance_label, 17], [next_wp_label, 17],
			[section_badge_label, 16], [coins_label, 20], [fuel_label, 15], [nitro_label, 15]]:
		if is_instance_valid(spec[0]):
			(spec[0] as Label).add_theme_font_size_override("font_size", int(spec[1]))
	for lbl: Label in [fuel_label, nitro_label]:
		if is_instance_valid(lbl):
			lbl.custom_minimum_size.x = 100.0
	for btn: Button in [map_button, pause_button]:
		if is_instance_valid(btn):
			btn.custom_minimum_size = Vector2(MobileLayout.TOUCH_MIN, 70.0)
	var touch_controls := get_node_or_null("TouchControls") as Control
	MobileLayout.inset_sides(touch_controls, MobileLayout.side_inset(self))
	if is_instance_valid(_eye_button):
		_eye_button.offset_left = -74.0 - inset
		_eye_button.offset_right = -18.0 - inset

## Phones: plain labels instead of keyboard keys, larger popups and a bigger info button.
func _apply_mobile_layout() -> void:
	for spec: Array in [["NitroHint", "BOOST"], ["BrakeHint", "BRAKE"], ["GasHint", "GAS"]]:
		var hint := get_node_or_null("TouchControls/" + str(spec[0])) as Label
		if hint:
			hint.text = str(spec[1])
	MobileLayout.raise_text($TouchControls)
	MobileLayout.raise_text(toast_panel, 15)
	toast_panel.custom_minimum_size = Vector2(480.0, 56.0)
	MobileLayout.raise_text(_info_modal, 17)
	MobileLayout.extend_touch(_eye_button)
	var close_btn := _info_modal.find_child("CloseLandmarkInfoButton", true, false) as Button
	if close_btn:
		close_btn.custom_minimum_size = Vector2(190.0, MobileLayout.TOUCH_MIN)
	_adapt_topbar_for_viewport($TopBar)

func update_progress(current_m: float, total_m: float, coins: int) -> void:
	var new_ratio := clampf(current_m / maxf(1.0, total_m), 0.0, 1.0)
	if absf(new_ratio - _nav_progress_ratio) > 0.002:
		_nav_progress_ratio = new_ratio
		if is_instance_valid(_nav_progress_strip):
			_nav_progress_strip.queue_redraw()
	if is_instance_valid(distance_label):
		var dist_int: int = maxi(0, int(current_m))
		var total_int: int = maxi(0, int(total_m))
		# Check both current distance and total distance so initial state totals update immediately.
		if distance_label.text == "" or dist_int != _last_dist_int or total_int != _last_total_int:
			_last_dist_int = dist_int
			_last_total_int = total_int
			distance_label.text = "DIST: %dm / %dm" % [dist_int, total_int]

	if is_instance_valid(coins_label):
		var coins_str: String = str(coins)
		if coins_label.text != coins_str:
			coins_label.text = coins_str

func update_fuel(current: float, max_val: float) -> void:
	if is_instance_valid(fuel_bar) and max_val > 0.0:
		if fuel_bar.max_value != max_val:
			fuel_bar.max_value = max_val
		fuel_bar.value = clampf(current, 0.0, max_val)
		var pct := int((current / max_val) * 100.0)
		if is_instance_valid(fuel_label):
			# PERF: skip text + color override when integer percent hasn't changed
			var fuel_text: String = "FUEL: %d%%" % pct
			if fuel_label.text != fuel_text:
				fuel_label.text = fuel_text
				if pct <= 20:
					fuel_label.add_theme_color_override("font_color", Color(1.0, 0.34, 0.24, 1.0))
					if _fuel_low_fill_style != null:
						fuel_bar.add_theme_stylebox_override("fill", _fuel_low_fill_style)
				else:
					fuel_label.add_theme_color_override("font_color", Color(1.0, 0.88, 0.42, 1.0))
					if _fuel_normal_fill_style != null:
						fuel_bar.add_theme_stylebox_override("fill", _fuel_normal_fill_style)

func update_nitro(current: float, max_val: float) -> void:
	if is_instance_valid(nitro_bar) and max_val > 0.0:
		if nitro_bar.max_value != max_val:
			nitro_bar.max_value = max_val
		nitro_bar.value = clampf(current, 0.0, max_val)
		var pct := int((current / max_val) * 100.0)
		if is_instance_valid(nitro_label):
			# PERF: skip text + color override when integer percent hasn't changed
			var nitro_text: String = "NITRO: %d%%" % pct
			if nitro_label.text != nitro_text:
				nitro_label.text = nitro_text
				if pct <= 15:
					nitro_label.add_theme_color_override("font_color", Color(0.6, 0.7, 0.8, 0.6))
				else:
					nitro_label.add_theme_color_override("font_color", Color(0.2, 0.9, 1.0, 1.0))
	if is_instance_valid(nitro_button):
		var should_dim: bool = current <= 0.05
		var target_mod: Color = Color(0.5, 0.5, 0.5, 0.5) if should_dim else Color(1.0, 1.0, 1.0, 1.0)
		if nitro_button.modulate != target_mod:
			nitro_button.modulate = target_mod

func _unhandled_input(event: InputEvent) -> void:
	# Hidden behind the route selection screen: leave Esc/P to that screen.
	if not visible:
		return
	if is_instance_valid(_info_modal) and _info_modal.visible:
		if event.is_action_pressed("pause") or event.is_action_pressed("ui_cancel") or (event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE):
			get_viewport().set_input_as_handled()
			close_landmark_info_modal()
		return
	if event.is_action_pressed("pause") or (event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE):
		get_viewport().set_input_as_handled()
		pause_pressed.emit()
	elif event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		pause_pressed.emit()
	elif event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_M:
		get_viewport().set_input_as_handled()
		map_pressed.emit()

func set_next_waypoint_info(wp_title: String, dist_remaining_m: float) -> void:
	if not is_instance_valid(next_wp_label):
		next_wp_label = get_node_or_null("%NextWaypointLabel")
	if is_instance_valid(next_wp_label):
		if dist_remaining_m > 0.0:
			var new_text: String = "NEXT: %s (%dm)" % [wp_title.to_upper(), int(dist_remaining_m)]
			# PERF: skip string formatting when displayed integer distance hasn't changed
			if next_wp_label.text != new_text:
				next_wp_label.text = new_text
		else:
			var arrived_text: String = "ARRIVED: %s" % wp_title.to_upper()
			if next_wp_label.text != arrived_text:
				next_wp_label.text = arrived_text

func _is_urgent_toast(main_text: String) -> bool:
	var upper := main_text.to_upper()
	return upper.begins_with("SWEPT AWAY") \
		or upper.begins_with("CRASHED") \
		or upper.begins_with("OUT OF PETROL") \
		or upper.begins_with("STORM APPROACHING") \
		or upper.begins_with("STORM CLEARING")

func _is_notice_active() -> bool:
	return is_instance_valid(toast_panel) and toast_panel.visible

func _drain_notice_queue() -> void:
	if _is_notice_active():
		return
	if not _toast_queue.is_empty():
		var next_toast: Dictionary = _toast_queue.pop_front()
		_display_toast_now(str(next_toast.get("main", "")), str(next_toast.get("sub", "")))

func show_announcement_toast(main_text: String, sub_text: String = "") -> void:
	if not is_instance_valid(toast_panel):
		return
	if _is_urgent_toast(main_text):
		_display_toast_now(main_text, sub_text)
		return
	if _is_notice_active():
		if _toast_queue.size() < MAX_NOTICE_QUEUE:
			if _toast_queue.is_empty() or str(_toast_queue[-1].get("main", "")) != main_text:
				_toast_queue.append({"main": main_text, "sub": sub_text})
		return
	_display_toast_now(main_text, sub_text)

func _display_toast_now(main_text: String, sub_text: String = "") -> void:
	if not is_instance_valid(toast_panel):
		return
	if is_instance_valid(_toast_tween):
		_toast_tween.kill()

	if is_instance_valid(toast_label):
		toast_label.text = main_text
	if is_instance_valid(toast_sub_label):
		toast_sub_label.text = sub_text
		toast_sub_label.visible = (sub_text != "")

	toast_panel.visible = true
	toast_panel.modulate.a = 0.0
	toast_panel.position.y = -48.0

	_toast_tween = create_tween()
	_toast_tween.parallel().tween_property(toast_panel, "position:y", 4.0, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_toast_tween.parallel().tween_property(toast_panel, "modulate:a", 1.0, 0.18)
	_toast_tween.tween_interval(TOAST_HOLD_S)
	_toast_tween.tween_property(toast_panel, "modulate:a", 0.0, 0.25)
	_toast_tween.tween_callback(func():
		if is_instance_valid(toast_panel):
			toast_panel.visible = false
		_drain_notice_queue()
	)

func show_landmark_info(_info: Dictionary) -> void:
	# Automatic bottom place-information bar stays removed globally.
	# Players tap the interactive Eye icon (_eye_button) instead.
	pass

func dismiss_landmark_info() -> void:
	close_landmark_info_modal()

func _build_landmark_eye_ui() -> void:
	if is_instance_valid(_eye_button):
		return
	# 1. Interactive Eye Icon Button (single non-obstructive mobile-friendly tap target below TopBar right)
	_eye_button = Button.new()
	_eye_button.name = "LandmarkEyeButton"
	_eye_button.anchor_left = 1.0
	_eye_button.anchor_right = 1.0
	_eye_button.offset_left = -74.0
	_eye_button.offset_right = -18.0
	_eye_button.offset_top = 98.0
	_eye_button.offset_bottom = 154.0
	_eye_button.custom_minimum_size = Vector2(56, 56)
	_eye_button.flat = true
	_eye_button.focus_mode = Control.FOCUS_NONE
	_eye_button.tooltip_text = "View Landmark Info"
	_eye_button.visible = false
	_eye_button.draw.connect(func():
		if not is_instance_valid(_eye_button):
			return
		var c := _eye_button.size * 0.5
		var r := 24.0
		# Soft drop shadow + carved dark walnut medallion with glowing brass rim
		_eye_button.draw_circle(c + Vector2(0, 2.5), r + 1.5, Color(0.04, 0.02, 0.01, 0.55))
		_eye_button.draw_circle(c, r, Color(0.22, 0.11, 0.04, 0.96))
		_eye_button.draw_arc(c, r - 1.0, 0.0, TAU, 36, Color(0.95, 0.74, 0.28, 1.0), 2.5, true)
		_eye_button.draw_arc(c, r - 4.0, PI * 1.05, PI * 1.95, 24, Color(1.0, 0.94, 0.68, 0.65), 1.4, true)
		# Crisp glowing eye silhouette (almond outline + cyan iris + dark pupil + specular spark)
		var eye_pts := PackedVector2Array()
		for i in range(17):
			var t := float(i) / 16.0
			var ex := lerpf(-13.5, 13.5, t)
			var ey := -sin(t * PI) * 8.2
			eye_pts.append(c + Vector2(ex, ey))
		for i in range(16, -1, -1):
			var t := float(i) / 16.0
			var ex := lerpf(-13.5, 13.5, t)
			var ey := sin(t * PI) * 8.2
			eye_pts.append(c + Vector2(ex, ey))
		_eye_button.draw_colored_polygon(eye_pts, Color(0.98, 0.97, 0.92, 0.98))
		_eye_button.draw_polyline(eye_pts, Color(0.14, 0.07, 0.02, 0.95), 1.6, true)
		_eye_button.draw_circle(c, 5.2, Color(0.14, 0.68, 0.88, 1.0))
		_eye_button.draw_circle(c, 2.5, Color(0.06, 0.08, 0.12, 1.0))
		_eye_button.draw_circle(c + Vector2(-1.6, -1.7), 1.2, Color(1.0, 1.0, 1.0, 0.95))
	)
	var badge_lbl := Label.new()
	badge_lbl.text = "INFO"
	badge_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	badge_lbl.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	badge_lbl.offset_top = -10.0
	badge_lbl.offset_bottom = 8.0
	badge_lbl.add_theme_font_size_override("font_size", 10)
	badge_lbl.add_theme_color_override("font_color", Color(1.0, 0.93, 0.60, 1.0))
	badge_lbl.add_theme_color_override("font_outline_color", Color(0.08, 0.03, 0.01, 0.98))
	badge_lbl.add_theme_constant_override("outline_size", 3)
	badge_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_eye_button.add_child(badge_lbl)
	_eye_button.pressed.connect(open_landmark_info_modal)
	add_child(_eye_button)

	# 2. Compact Mobile-Responsive Landmark Info Modal (pauses gameplay cleanly while open)
	_info_modal = Control.new()
	_info_modal.name = "LandmarkInfoModal"
	_info_modal.set_anchors_preset(Control.PRESET_FULL_RECT)
	_info_modal.visible = false
	_info_modal.process_mode = Node.PROCESS_MODE_ALWAYS

	var dimmer := ColorRect.new()
	dimmer.set_anchors_preset(Control.PRESET_FULL_RECT)
	dimmer.color = Color(0.02, 0.02, 0.04, 0.58)
	dimmer.gui_input.connect(func(ev: InputEvent):
		if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
			close_landmark_info_modal()
		elif ev is InputEventScreenTouch and ev.pressed:
			close_landmark_info_modal()
	)
	_info_modal.add_child(dimmer)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_info_modal.add_child(center)

	var card := PanelContainer.new()
	card.name = "InfoCard"
	card.custom_minimum_size = Vector2(320, 0)
	var card_sb := StyleBoxFlat.new()
	card_sb.bg_color = Color(0.16, 0.09, 0.04, 0.98)
	card_sb.border_width_left = 3
	card_sb.border_width_top = 3
	card_sb.border_width_right = 3
	card_sb.border_width_bottom = 4
	card_sb.border_color = Color(0.92, 0.68, 0.24, 1.0)
	card_sb.corner_radius_top_left = 14
	card_sb.corner_radius_top_right = 14
	card_sb.corner_radius_bottom_left = 14
	card_sb.corner_radius_bottom_right = 14
	card_sb.shadow_color = Color(0, 0, 0, 0.6)
	card_sb.shadow_size = 14
	card.add_theme_stylebox_override("panel", card_sb)
	center.add_child(card)

	var pad := MarginContainer.new()
	pad.add_theme_constant_override("margin_left", 16)
	pad.add_theme_constant_override("margin_right", 16)
	pad.add_theme_constant_override("margin_top", 14)
	pad.add_theme_constant_override("margin_bottom", 14)
	card.add_child(pad)

	var outer_vbox := VBoxContainer.new()
	outer_vbox.add_theme_constant_override("separation", 10)
	pad.add_child(outer_vbox)

	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 12)
	outer_vbox.add_child(header)

	_info_modal_img = TextureRect.new()
	_info_modal_img.custom_minimum_size = Vector2(96, 84)
	_info_modal_img.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_info_modal_img.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	header.add_child(_info_modal_img)

	var title_vbox := VBoxContainer.new()
	title_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	title_vbox.add_theme_constant_override("separation", 3)
	header.add_child(title_vbox)

	_info_modal_title = Label.new()
	_info_modal_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_info_modal_title.custom_minimum_size = Vector2(210, 0)
	_info_modal_title.add_theme_font_size_override("font_size", 18)
	_info_modal_title.add_theme_color_override("font_color", Color(1.0, 0.90, 0.42, 1.0))
	title_vbox.add_child(_info_modal_title)

	_info_modal_loc = Label.new()
	_info_modal_loc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_info_modal_loc.add_theme_font_size_override("font_size", 13)
	_info_modal_loc.add_theme_color_override("font_color", Color(0.54, 0.92, 1.0, 1.0))
	title_vbox.add_child(_info_modal_loc)

	var body_font_col := Color(0.96, 0.94, 0.88, 0.98)
	_info_modal_desc = Label.new()
	_info_modal_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_info_modal_desc.custom_minimum_size = Vector2(280, 0)
	_info_modal_desc.add_theme_font_size_override("font_size", 14)
	_info_modal_desc.add_theme_color_override("font_color", body_font_col)
	outer_vbox.add_child(_info_modal_desc)

	_info_modal_famous = Label.new()
	_info_modal_famous.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_info_modal_famous.add_theme_font_size_override("font_size", 13)
	_info_modal_famous.add_theme_color_override("font_color", Color(1.0, 0.86, 0.56, 0.96))
	outer_vbox.add_child(_info_modal_famous)

	_info_modal_fact = Label.new()
	_info_modal_fact.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_info_modal_fact.add_theme_font_size_override("font_size", 13)
	_info_modal_fact.add_theme_color_override("font_color", Color(0.68, 0.98, 0.72, 0.96))
	outer_vbox.add_child(_info_modal_fact)

	var close_btn := Button.new()
	close_btn.name = "CloseLandmarkInfoButton"
	close_btn.text = "CLOSE"
	close_btn.custom_minimum_size = Vector2(120, 40)
	close_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var cbtn_sb := StyleBoxFlat.new()
	cbtn_sb.bg_color = Color(0.84, 0.43, 0.06, 1.0)
	cbtn_sb.border_width_left = 2
	cbtn_sb.border_width_top = 2
	cbtn_sb.border_width_right = 2
	cbtn_sb.border_width_bottom = 3
	cbtn_sb.border_color = Color(1.0, 0.88, 0.52, 0.95)
	cbtn_sb.corner_radius_top_left = 8
	cbtn_sb.corner_radius_top_right = 8
	cbtn_sb.corner_radius_bottom_left = 8
	cbtn_sb.corner_radius_bottom_right = 8
	close_btn.add_theme_stylebox_override("normal", cbtn_sb)
	close_btn.add_theme_font_size_override("font_size", 14)
	close_btn.add_theme_color_override("font_color", Color(1.0, 0.98, 0.90, 1.0))
	close_btn.pressed.connect(close_landmark_info_modal)
	outer_vbox.add_child(close_btn)

	add_child(_info_modal)

func set_active_landmark_eye(landmark_info: Dictionary, asset_path: String = "") -> void:
	_eye_active_info = landmark_info
	_eye_active_asset_path = asset_path
	if not is_instance_valid(_eye_button):
		return
	var show := not landmark_info.is_empty() and str(landmark_info.get("name", "")) != ""
	_eye_button.visible = show
	if show:
		_eye_button.queue_redraw()

func open_landmark_info_modal() -> void:
	if _eye_active_info.is_empty() or not is_instance_valid(_info_modal):
		return
	if _info_modal.visible:
		return
	_info_modal_title.text = str(_eye_active_info.get("name", ""))
	var loc_txt := str(_eye_active_info.get("location", "")).strip_edges()
	var st_txt := str(_eye_active_info.get("state", "")).strip_edges()
	if loc_txt != "" and st_txt != "" and not loc_txt.to_lower().ends_with(st_txt.to_lower()) and loc_txt.to_lower().find(st_txt.to_lower()) == -1:
		_info_modal_loc.text = "%s • %s" % [loc_txt, st_txt]
	else:
		_info_modal_loc.text = loc_txt if loc_txt != "" else st_txt
	_info_modal_loc.visible = (_info_modal_loc.text != "")
	var desc_txt := str(_eye_active_info.get("description", ""))
	_info_modal_desc.text = desc_txt
	_info_modal_desc.visible = (desc_txt != "")
	var fam_txt := str(_eye_active_info.get("why_famous", ""))
	_info_modal_famous.text = ("Highlights: " + fam_txt) if fam_txt != "" else ""
	_info_modal_famous.visible = (fam_txt != "")
	var fact_txt := str(_eye_active_info.get("fact", ""))
	_info_modal_fact.text = ("Heritage Fact: " + fact_txt) if fact_txt != "" else ""
	_info_modal_fact.visible = (fact_txt != "")
	if _eye_active_asset_path != "" and ResourceLoader.exists(_eye_active_asset_path):
		_info_modal_img.texture = load(_eye_active_asset_path) as Texture2D
		_info_modal_img.visible = (_info_modal_img.texture != null)
	else:
		_info_modal_img.visible = false
	var vp := get_viewport()
	var vw := vp.get_visible_rect().size.x if vp else 1280.0
	var card := _info_modal.get_node_or_null("CenterContainer/InfoCard") as Control
	if is_instance_valid(card):
		var target_w := clampf(vw - 36.0, 300.0, 520.0)
		card.custom_minimum_size.x = target_w
		if is_instance_valid(_info_modal_desc):
			_info_modal_desc.custom_minimum_size.x = target_w - 40.0
	_info_prev_paused = get_tree().paused
	get_tree().paused = true
	_info_modal.visible = true

func is_landmark_info_open() -> bool:
	return is_instance_valid(_info_modal) and _info_modal.visible

func close_landmark_info_modal() -> void:
	if not is_instance_valid(_info_modal) or not _info_modal.visible:
		return
	_info_modal.visible = false
	get_tree().paused = _info_prev_paused

func _layout_touch_controls() -> void:
	var touch_controls := get_node_or_null("TouchControls") as Control
	if touch_controls == null:
		return
	var sz := touch_controls.size
	if sz.x <= 0.0 or sz.y <= 0.0:
		return
	var bottom_y := sz.y
	if is_instance_valid(brake_button):
		brake_button.position = Vector2(30.0, bottom_y - 148.0)
	var brake_hint := touch_controls.get_node_or_null("BrakeHint") as Control
	if brake_hint:
		brake_hint.position = Vector2(30.0, bottom_y - 170.0)
	if is_instance_valid(nitro_button):
		nitro_button.position = Vector2(170.0, bottom_y - 132.0)
	var nitro_hint := touch_controls.get_node_or_null("NitroHint") as Control
	if nitro_hint:
		nitro_hint.position = Vector2(160.0, bottom_y - 154.0)
	if is_instance_valid(gas_button):
		gas_button.position = Vector2(sz.x - 151.0, bottom_y - 148.0)
	var gas_hint := touch_controls.get_node_or_null("GasHint") as Control
	if gas_hint:
		gas_hint.position = Vector2(sz.x - 151.0, bottom_y - 170.0)
	if MobileSupport.is_mobile():
		_enlarge_driving_buttons(sz)

## Phones: the same corners as on PC, but bigger. The gaps to the screen edges are unchanged.
func _enlarge_driving_buttons(area: Vector2) -> void:
	const PC_SCALE := {"BrakeButton": 0.325, "GasButton": 0.325, "NitroButton": 0.27}
	var left := {"BrakeButton": 30.0, "NitroButton": 30.0 + 121.0 * MobileLayout.DRIVE_SCALE + 20.0}
	for button: TouchScreenButton in [brake_button, nitro_button, gas_button]:
		if not is_instance_valid(button) or button.texture_normal == null:
			continue
		var id := String(button.name)
		button.scale = Vector2.ONE * float(PC_SCALE[id]) * MobileLayout.DRIVE_SCALE
		var shown := button.texture_normal.get_size() * button.scale
		var x: float = left[id] if left.has(id) else area.x - 30.0 - shown.x
		button.position = Vector2(x, area.y - 27.0 - shown.y)
		var hint := get_node_or_null("TouchControls/" + id.replace("Button", "Hint")) as Label
		if hint:
			hint.size.x = shown.x
			hint.position = Vector2(x, button.position.y - 24.0)
