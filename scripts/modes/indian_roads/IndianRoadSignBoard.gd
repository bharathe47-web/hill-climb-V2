class_name IndianRoadSignBoard
extends Node2D

## IndianRoadSignBoard: Reusable, professional Indian National Highway-inspired signage component
## shared across all 6 Indian Roads state maps.
## Supports 5 physical roadside sign types with steel posts/gantries rooted cleanly at ground_y (y = 0).

const SignBoardShadowHelper = preload("res://scripts/modes/indian_roads/GroundContactShadowHelper.gd")

enum SignType {
	DIRECTION,
	LOCATION,
	WARNING,
	TOURIST,
	INFO
}

enum WarningKind {
	SPEED_BREAKER,
	SHARP_CURVE,
	STEEP_SLOPE,
	ROAD_WORK,
	WILDLIFE,
	POTHOLE
}

@export var sign_type: SignType = SignType.DIRECTION
@export var warning_kind: WarningKind = WarningKind.SPEED_BREAKER
@export var title_text: String = ""
@export var subtitle_text: String = ""
@export var badge_text: String = ""
@export var distance_text: String = ""
@export var show_arrow: bool = true
@export var board_elevation_y: float = -105.0
@export var post_bottom_y: float = 0.0
@export var min_board_width: float = 170.0

var _board_w: float = 200.0
var _board_h: float = 54.0
var _title_lbl: Label = null
var _sub_lbl: Label = null
var _badge_lbl: Label = null
var _dist_lbl: Label = null

static var _ui_font: SystemFont = null

static func _get_font() -> Font:
	if _ui_font == null:
		_ui_font = SystemFont.new()
		_ui_font.font_names = PackedStringArray(["Noto Sans", "Roboto", "DejaVu Sans", "Liberation Sans", "sans-serif"])
		_ui_font.font_weight = 700
	return _ui_font

func configure(p_type: SignType, p_title: String, p_sub: String = "", p_badge: String = "", p_dist: String = "", p_warning: WarningKind = WarningKind.SPEED_BREAKER, p_show_arrow: bool = true, p_elev_y: float = -105.0, p_post_bottom_y: float = 0.0) -> void:
	sign_type = p_type
	title_text = p_title
	subtitle_text = p_sub
	badge_text = p_badge
	distance_text = p_dist
	warning_kind = p_warning
	show_arrow = p_show_arrow
	board_elevation_y = p_elev_y
	post_bottom_y = p_post_bottom_y
	if is_inside_tree():
		_rebuild()

func _ready() -> void:
	z_index = -2
	_rebuild()

func _rebuild() -> void:
	for c in get_children():
		c.queue_free()
	_title_lbl = null
	_sub_lbl = null
	_badge_lbl = null
	_dist_lbl = null

	var fnt := _get_font()

	if sign_type == SignType.WARNING:
		_board_w = clampf(maxf(124.0, float(title_text.length()) * 7.8 + 26.0), 124.0, 210.0)
		_board_h = 26.0
		SignBoardShadowHelper.attach_shadow(self, Vector2(2.5, post_bottom_y + 1.5), 24.0, 7.5, 0.36, 0, true, true)
		_title_lbl = _make_label(title_text.to_upper(), fnt, 10, Color(0.08, 0.09, 0.11, 1.0), HORIZONTAL_ALIGNMENT_CENTER)
		_title_lbl.position = Vector2(-_board_w * 0.5 + 4.0, board_elevation_y + 18.0)
		_title_lbl.size = Vector2(_board_w - 8.0, 20.0)
		add_child(_title_lbl)
		queue_redraw()
		return

	# Compute responsive board dimensions for DIRECTION, LOCATION, TOURIST, INFO
	var max_chars := maxi(title_text.length(), subtitle_text.length())
	var extra_left := 44.0 if (badge_text != "" or sign_type == SignType.TOURIST) else 14.0
	var extra_right := 48.0 if (show_arrow or distance_text != "") else 14.0
	_board_w = clampf(maxf(min_board_width, float(max_chars) * 8.2 + extra_left + extra_right), 175.0, 340.0)
	_board_h = 56.0 if subtitle_text != "" else 42.0

	var post_offset := maxf(34.0, _board_w * 0.34)
	for sx: float in [-post_offset, post_offset]:
		SignBoardShadowHelper.attach_shadow(self, Vector2(sx + 2.5, post_bottom_y + 1.5), 24.0, 7.5, 0.36, 0, true, true)

	var left_x := -_board_w * 0.5 + extra_left
	var text_w := _board_w - extra_left - extra_right
	var top_y := board_elevation_y - _board_h * 0.5

	if badge_text != "":
		_badge_lbl = _make_label(badge_text, fnt, 9, Color(0.08, 0.1, 0.12, 1.0) if sign_type != SignType.INFO else Color(1, 1, 1, 1), HORIZONTAL_ALIGNMENT_CENTER)
		_badge_lbl.position = Vector2(-_board_w * 0.5 + 8.0, top_y + 9.0)
		_badge_lbl.size = Vector2(32.0, 20.0)
		add_child(_badge_lbl)

	var title_col := Color(1.0, 1.0, 1.0, 1.0)
	var sub_col := Color(0.86, 0.95, 0.90, 0.95)
	if sign_type == SignType.TOURIST:
		sub_col = Color(0.98, 0.88, 0.65, 0.96)
	elif sign_type == SignType.INFO or sign_type == SignType.LOCATION:
		sub_col = Color(0.80, 0.92, 1.0, 0.96)

	_title_lbl = _make_label(title_text.to_upper(), fnt, 12, title_col, HORIZONTAL_ALIGNMENT_LEFT if extra_left > 20.0 else HORIZONTAL_ALIGNMENT_CENTER)
	_title_lbl.position = Vector2(left_x, top_y + (7.0 if subtitle_text != "" else 11.0))
	_title_lbl.size = Vector2(text_w, 20.0)
	_title_lbl.clip_text = true
	add_child(_title_lbl)

	if subtitle_text != "":
		_sub_lbl = _make_label(subtitle_text, fnt, 10, sub_col, HORIZONTAL_ALIGNMENT_LEFT if extra_left > 20.0 else HORIZONTAL_ALIGNMENT_CENTER)
		_sub_lbl.position = Vector2(left_x, top_y + 28.0)
		_sub_lbl.size = Vector2(text_w, 18.0)
		_sub_lbl.clip_text = true
		add_child(_sub_lbl)

	if distance_text != "":
		_dist_lbl = _make_label(distance_text, fnt, 10, Color(1.0, 0.92, 0.35, 1.0), HORIZONTAL_ALIGNMENT_RIGHT)
		_dist_lbl.position = Vector2(_board_w * 0.5 - 56.0, top_y + 28.0)
		_dist_lbl.size = Vector2(46.0, 18.0)
		add_child(_dist_lbl)

	queue_redraw()

func _make_label(txt: String, fnt: Font, fsize: int, col: Color, align: HorizontalAlignment) -> Label:
	var l := Label.new()
	l.text = txt
	l.horizontal_alignment = align
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.add_theme_font_override("font", fnt)
	l.add_theme_font_size_override("font_size", fsize)
	l.add_theme_color_override("font_color", col)
	l.add_theme_color_override("font_shadow_color", Color(0.0, 0.0, 0.0, 0.7))
	l.add_theme_constant_override("shadow_offset_x", 1)
	l.add_theme_constant_override("shadow_offset_y", 1)
	return l

func _draw_cylindrical_post(sx: float, y_top: float, y_bot: float, post_w: float, base_col: Color, cast_shadow_h: float) -> void:
	var h := maxf(2.0, y_bot - y_top)
	var half_w := post_w * 0.5
	# Cylindrical tonal progression aligned to upper-left sun: dark-rim -> specular highlight -> mid -> shadow
	draw_rect(Rect2(sx - half_w, y_top, post_w, h), base_col)
	draw_rect(Rect2(sx - half_w, y_top, post_w * 0.18, h), base_col.darkened(0.24))
	draw_rect(Rect2(sx - half_w + post_w * 0.16, y_top, post_w * 0.24, h), base_col.lightened(0.32))
	draw_rect(Rect2(sx + post_w * 0.08, y_top, post_w * 0.42, h), base_col.darkened(0.34))
	draw_rect(Rect2(sx + half_w - post_w * 0.14, y_top, post_w * 0.14, h), base_col.darkened(0.50))
	# Faint cast shadow directly below overhanging sign plate
	if cast_shadow_h > 0.5 and h > 2.0:
		var sh_h := minf(cast_shadow_h, h)
		draw_rect(Rect2(sx - half_w, y_top, post_w, sh_h * 0.55), Color(0.03, 0.04, 0.06, 0.42))
		draw_rect(Rect2(sx - half_w, y_top + sh_h * 0.55, post_w, sh_h * 0.45), Color(0.03, 0.04, 0.06, 0.18))

func _draw_post_footing(sx: float, y_bot: float) -> void:
	# Concrete collar footing with upper-left top/left bevel and shaded right side
	var footing := Rect2(sx - 6.5, y_bot - 4.5, 13.0, 6.0)
	draw_rect(footing, Color(0.42, 0.44, 0.48, 1.0))
	draw_rect(Rect2(sx - 6.5, y_bot - 4.5, 13.0, 1.6), Color(0.62, 0.64, 0.68, 0.95))
	draw_rect(Rect2(sx + 1.5, y_bot - 3.0, 5.0, 4.5), Color(0.24, 0.26, 0.30, 0.92))
	draw_rect(footing, Color(0.12, 0.13, 0.16, 0.65), false, 1.0)

func _draw() -> void:
	if sign_type == SignType.WARNING:
		_draw_warning_sign()
		return

	var top_y := board_elevation_y - _board_h * 0.5
	var bot_y := board_elevation_y + _board_h * 0.5
	var left_x := -_board_w * 0.5
	var right_x := _board_w * 0.5

	# 1. Cylindrical galvanized steel twin support posts rooted cleanly down to post_bottom_y
	var post_offset := maxf(34.0, _board_w * 0.34)
	var post_col := Color(0.58, 0.63, 0.69, 1.0)
	for sx: float in [-post_offset, post_offset]:
		_draw_cylindrical_post(sx, bot_y - 2.0, post_bottom_y + 2.0, 7.5, post_col, 14.0)
		_draw_post_footing(sx, post_bottom_y)

	# 2. Soft feathered drop shadow behind sign plate onto posts & background
	draw_rect(Rect2(left_x + 4.0, top_y + 4.5, _board_w + 1.0, _board_h + 1.0), Color(0.02, 0.03, 0.05, 0.14))
	draw_rect(Rect2(left_x + 2.8, top_y + 3.0, _board_w, _board_h), Color(0.02, 0.03, 0.05, 0.30))

	# 3. Reflective Indian highway palette
	var bg_col := Color(0.04, 0.42, 0.23, 1.0) # NH Green
	var rim_col := Color(0.95, 0.97, 0.96, 1.0)
	if sign_type == SignType.LOCATION:
		bg_col = Color(0.05, 0.38, 0.22, 1.0)
	elif sign_type == SignType.INFO:
		bg_col = Color(0.06, 0.32, 0.60, 1.0)
	elif sign_type == SignType.TOURIST:
		bg_col = Color(0.35, 0.20, 0.11, 1.0) # Indian Heritage Brown
		rim_col = Color(0.97, 0.85, 0.52, 1.0)

	var plate_rect := Rect2(left_x, top_y, _board_w, _board_h)
	draw_rect(plate_rect, bg_col.darkened(0.10))
	# Directional upper-left lit sheen & lower-right shade graduation
	draw_rect(Rect2(left_x, top_y, _board_w, _board_h * 0.50), bg_col.lightened(0.09))
	draw_polygon(
		PackedVector2Array([
			Vector2(left_x, top_y),
			Vector2(left_x + _board_w * 0.72, top_y),
			Vector2(left_x + _board_w * 0.24, bot_y),
			Vector2(left_x, bot_y),
		]),
		PackedColorArray([
			bg_col.lightened(0.16),
			bg_col.lightened(0.05),
			bg_col,
			bg_col.lightened(0.06),
		])
	)
	# Crisp metallic bevels: top & left sun-lit edge + bottom & right shaded edge
	draw_line(Vector2(left_x + 1.0, top_y + 1.0), Vector2(right_x - 1.0, top_y + 1.0), Color(1.0, 0.99, 0.93, 0.46), 1.8)
	draw_line(Vector2(left_x + 1.0, top_y + 1.0), Vector2(left_x + 1.0, bot_y - 1.0), Color(1.0, 0.99, 0.93, 0.28), 1.4)
	draw_line(Vector2(left_x + 1.0, bot_y - 1.0), Vector2(right_x - 1.0, bot_y - 1.0), Color(0.03, 0.04, 0.06, 0.42), 1.6)
	draw_line(Vector2(right_x - 1.0, top_y + 1.0), Vector2(right_x - 1.0, bot_y - 1.0), Color(0.03, 0.04, 0.06, 0.36), 1.5)
	# Outer dark trim + inner reflective white/gold border
	draw_rect(plate_rect, Color(0.08, 0.10, 0.12, 0.92), false, 2.0)
	draw_rect(Rect2(left_x + 3.0, top_y + 3.0, _board_w - 6.0, _board_h - 6.0), rim_col, false, 1.6)

	# 4. Left badge / emblem with subtle recessed drop shadow
	if badge_text != "":
		var pill := Rect2(left_x + 8.0, top_y + 9.0, 32.0, 20.0)
		draw_rect(Rect2(pill.position + Vector2(1.5, 1.5), pill.size), Color(0.02, 0.03, 0.05, 0.34))
		var pill_col := Color(0.97, 0.78, 0.15, 1.0) if sign_type != SignType.INFO else Color(0.10, 0.48, 0.82, 1.0)
		draw_rect(pill, pill_col)
		draw_line(pill.position, Vector2(pill.end.x, pill.position.y), Color(1.0, 1.0, 0.95, 0.55), 1.2)
		draw_rect(pill, Color(1, 1, 1, 0.9), false, 1.2)
	elif sign_type == SignType.TOURIST:
		# Heritage monument diamond emblem with drop shadow
		var cx := left_x + 23.0
		var cy := board_elevation_y
		var d := 11.0
		var pts := PackedVector2Array([Vector2(cx, cy - d), Vector2(cx + d, cy), Vector2(cx, cy + d), Vector2(cx - d, cy)])
		var sh_pts := PackedVector2Array([pts[0] + Vector2(1.5, 1.5), pts[1] + Vector2(1.5, 1.5), pts[2] + Vector2(1.5, 1.5), pts[3] + Vector2(1.5, 1.5)])
		draw_colored_polygon(sh_pts, Color(0.02, 0.02, 0.04, 0.35))
		draw_colored_polygon(pts, Color(0.96, 0.78, 0.24, 1.0))
		draw_polyline(PackedVector2Array([pts[0], pts[1], pts[2], pts[3], pts[0]]), Color(1.0, 0.95, 0.78, 1.0), 1.4)
		# Inner temple/arch motif
		draw_rect(Rect2(cx - 4.0, cy - 3.0, 8.0, 7.0), Color(0.32, 0.16, 0.08, 1.0))

	# 5. Right directional arrow with subtle cast relief
	if show_arrow:
		var ax := right_x - 22.0
		var ay := top_y + 18.0
		var sh_col := Color(0.02, 0.03, 0.05, 0.38)
		draw_line(Vector2(ax - 9.0, ay + 1.2), Vector2(ax + 7.0, ay + 1.2), sh_col, 2.5, true)
		var sh_head := PackedVector2Array([Vector2(ax + 11.0, ay + 1.2), Vector2(ax + 3.0, ay - 4.8), Vector2(ax + 3.0, ay + 7.2)])
		draw_colored_polygon(sh_head, sh_col)
		var acol := Color(1.0, 1.0, 1.0, 0.96)
		draw_line(Vector2(ax - 10.0, ay), Vector2(ax + 6.0, ay), acol, 2.5, true)
		var head := PackedVector2Array([Vector2(ax + 10.0, ay), Vector2(ax + 2.0, ay - 6.0), Vector2(ax + 2.0, ay + 6.0)])
		draw_colored_polygon(head, acol)

func _draw_warning_sign() -> void:
	# Cylindrical black & white striped highway warning post
	var post_top := board_elevation_y + 14.0
	var seg_h := 16.0
	var y := post_top
	var idx := 0
	while y < post_bottom_y:
		var h := minf(seg_h, post_bottom_y - y)
		var base_c := Color(0.90, 0.91, 0.92, 1.0) if (idx % 2 == 0) else Color(0.16, 0.18, 0.22, 1.0)
		var sh_h := maxf(0.0, (post_top + 12.0) - y)
		_draw_cylindrical_post(0.0, y, y + h, 6.5, base_c, sh_h)
		y += h
		idx += 1
	_draw_post_footing(0.0, post_bottom_y)

	# Indian IRC triangular warning plate with soft rear cast shadow
	var tri_cy := board_elevation_y - 12.0
	var tri_pts := PackedVector2Array([
		Vector2(0.0, tri_cy - 28.0),
		Vector2(28.0, tri_cy + 20.0),
		Vector2(-28.0, tri_cy + 20.0)
	])
	var tri_sh := PackedVector2Array([
		tri_pts[0] + Vector2(3.5, 4.0),
		tri_pts[1] + Vector2(3.5, 4.0),
		tri_pts[2] + Vector2(3.5, 4.0),
	])
	draw_colored_polygon(tri_sh, Color(0.02, 0.03, 0.05, 0.26))
	draw_polygon(tri_pts, PackedColorArray([
		Color(1.0, 0.84, 0.26, 1.0),
		Color(0.86, 0.62, 0.08, 1.0),
		Color(0.95, 0.73, 0.14, 1.0),
	]))
	draw_polyline(PackedVector2Array([tri_pts[0], tri_pts[1], tri_pts[2], tri_pts[0]]), Color(0.84, 0.14, 0.14, 1.0), 4.5, true)
	# Crisp sun-lit highlight along top-left triangle edge & shaded bottom edge
	draw_line(tri_pts[2] + Vector2(2.0, -1.5), tri_pts[0] + Vector2(0.0, 2.5), Color(1.0, 0.92, 0.85, 0.45), 1.6, true)
	draw_line(tri_pts[2] + Vector2(1.0, 0.5), tri_pts[1] + Vector2(-1.0, 0.5), Color(0.25, 0.04, 0.04, 0.35), 1.5, true)

	# Hazard icon inside triangle with subtle inset shadow
	var ic := Color(0.08, 0.09, 0.11, 1.0)
	match warning_kind:
		WarningKind.SPEED_BREAKER:
			draw_line(Vector2(-13.0, tri_cy + 11.0), Vector2(13.0, tri_cy + 11.0), ic, 2.2)
			draw_arc(Vector2(0.0, tri_cy + 11.0), 7.5, PI, TAU, 10, ic, 3.0)
		WarningKind.SHARP_CURVE:
			draw_polyline(PackedVector2Array([Vector2(-6.0, tri_cy + 12.0), Vector2(-6.0, tri_cy + 1.0), Vector2(7.0, tri_cy - 6.0)]), ic, 3.0, true)
			draw_colored_polygon(PackedVector2Array([Vector2(10.0, tri_cy - 8.0), Vector2(3.0, tri_cy - 10.0), Vector2(6.0, tri_cy - 2.0)]), ic)
		WarningKind.STEEP_SLOPE:
			draw_colored_polygon(PackedVector2Array([Vector2(-12.0, tri_cy + 11.0), Vector2(12.0, tri_cy + 11.0), Vector2(12.0, tri_cy - 2.0)]), ic)
		WarningKind.POTHOLE:
			draw_line(Vector2(-13.0, tri_cy + 8.0), Vector2(-5.0, tri_cy + 8.0), ic, 2.4)
			draw_arc(Vector2(0.0, tri_cy + 8.0), 5.0, 0.0, PI, 8, ic, 2.4)
			draw_line(Vector2(5.0, tri_cy + 8.0), Vector2(13.0, tri_cy + 8.0), ic, 2.4)
		_:
			draw_rect(Rect2(-2.0, tri_cy - 9.0, 4.0, 12.0), ic)
			draw_circle(Vector2(0.0, tri_cy + 9.0), 2.5, ic)

	# Rectangular yellow/black sub-plate below triangle with cast shadow + upper-left highlight
	var sub_rect := Rect2(-_board_w * 0.5, board_elevation_y + 16.0, _board_w, _board_h)
	draw_rect(Rect2(sub_rect.position + Vector2(3.0, 3.5), sub_rect.size), Color(0.02, 0.03, 0.05, 0.28))
	draw_rect(sub_rect, Color(0.94, 0.72, 0.11, 1.0))
	draw_rect(Rect2(sub_rect.position, Vector2(_board_w, _board_h * 0.45)), Color(1.0, 0.82, 0.24, 0.55))
	draw_line(sub_rect.position + Vector2(1.0, 1.0), Vector2(sub_rect.end.x - 1.0, sub_rect.position.y + 1.0), Color(1.0, 0.99, 0.88, 0.55), 1.5)
	draw_line(sub_rect.position + Vector2(1.0, 1.0), Vector2(sub_rect.position.x + 1.0, sub_rect.end.y - 1.0), Color(1.0, 0.99, 0.88, 0.32), 1.2)
	draw_rect(sub_rect, Color(0.08, 0.09, 0.11, 1.0), false, 2.0)

static func spawn_route_signage(terrain: Node2D, state_id: String, route: Resource, landmark_x_positions: Array[float]) -> void:
	var props: Node2D = terrain.get("props_container")
	if not is_instance_valid(props):
		return
	var total_px: float = float(terrain.get("total_length_px"))

	var state_configs := {
		"tamil_nadu": {"nh": "NH 44", "route_info": "KANYAKUMARI - CHENNAI CORRIDOR", "dirs": [
			{"x": 1400.0, "type": SignType.INFO, "title": "NH 44 • KANYAKUMARI – CHENNAI", "sub": "GLASS BRIDGE AHEAD • KEEP LEFT", "badge": "NH 44", "dist": "1200M"},
			{"x": 11500.0, "type": SignType.DIRECTION, "title": "TIRUNELVELI  85 KM", "sub": "MADURAI 235 KM • TRICHY 365 KM", "badge": "NH 44", "dist": ""},
			{"x": 43000.0, "type": SignType.DIRECTION, "title": "MADURAI  70 KM", "sub": "MEENAKSHI HERITAGE ZONE", "badge": "NH 44", "dist": ""},
			{"x": 63500.0, "type": SignType.LOCATION, "title": "TIRUCHIRAPPALLI", "sub": "NEXT: ROCKFORT & CAUVERY", "badge": "NH 38", "dist": ""},
			{"x": 93500.0, "type": SignType.DIRECTION, "title": "CHENNAI  265 KM", "sub": "CHENGALPATTU TOLL • MARINA", "badge": "NH 45", "dist": ""},
		]},
		"goa": {"nh": "NH 66", "route_info": "NORTH GOA - SOUTH GOA HIGHWAY", "dirs": [
			{"x": 1400.0, "type": SignType.INFO, "title": "NH 66 • GOA COASTAL HIGHWAY", "sub": "NORTH GOA TO SOUTH GOA", "badge": "NH 66", "dist": "1200M"},
			{"x": 29500.0, "type": SignType.DIRECTION, "title": "PANAJI  35 KM", "sub": "OLD GOA • FONTAINHAS", "badge": "NH 66", "dist": ""},
			{"x": 65000.0, "type": SignType.DIRECTION, "title": "DUDHSAGAR  190 KM", "sub": "WESTERN GHATS • MOLLEM BRIDGE", "badge": "NH 748", "dist": ""},
			{"x": 93500.0, "type": SignType.LOCATION, "title": "SOUTH GOA COAST", "sub": "NEXT: CABO DE RAMA & PALOLEM", "badge": "NH 66", "dist": ""},
		]},
		"kerala": {"nh": "NH 85", "route_info": "KOCHI - MUNNAR HIGH RANGE", "dirs": [
			{"x": 1400.0, "type": SignType.INFO, "title": "NH 85 • KOCHI – MUNNAR", "sub": "HIGH RANGE GHAT HIGHWAY", "badge": "NH 85", "dist": "1800M"},
			{"x": 32500.0, "type": SignType.DIRECTION, "title": "NERIAMANGALAM  29 KM", "sub": "PERIYAR BRIDGE • FOREST CHECKPOST", "badge": "NH 85", "dist": ""},
			{"x": 79000.0, "type": SignType.DIRECTION, "title": "VALARA FALLS  10 KM", "sub": "CHEEYAPPARA • MUNNAR 52 KM", "badge": "NH 85", "dist": ""},
			{"x": 148000.0, "type": SignType.LOCATION, "title": "MUNNAR TEA HILLS", "sub": "HIGH RANGE HILL STATION", "badge": "NH 85", "dist": ""},
		]},
		"rajasthan": {"nh": "NH 11", "route_info": "JAIPUR - JAISALMER DESERT ROUTE", "dirs": [
			{"x": 1400.0, "type": SignType.INFO, "title": "NH 11 • ROYAL DESERT HIGHWAY", "sub": "JAIPUR TO JAISALMER", "badge": "NH 11", "dist": "1200M"},
			{"x": 27000.0, "type": SignType.DIRECTION, "title": "JODHPUR  280 KM", "sub": "ARAVALLI PASS • PUSHKAR", "badge": "NH 62", "dist": ""},
			{"x": 67000.0, "type": SignType.DIRECTION, "title": "JAISALMER  285 KM", "sub": "MEHRANGARH • THAR EXPRESSWAY", "badge": "NH 11", "dist": ""},
			{"x": 93000.0, "type": SignType.LOCATION, "title": "JAISALMER GOLDEN CITY", "sub": "NEXT: SAM SAND DUNES & FORT", "badge": "NH 11", "dist": ""},
		]},
		"gujarat": {"nh": "NH 48", "route_info": "AHMEDABAD - WHITE RANN", "dirs": [
			{"x": 1400.0, "type": SignType.INFO, "title": "NH 48 • GUJARAT HERITAGE", "sub": "AHMEDABAD TO RANN OF KUTCH", "badge": "NH 48", "dist": "1150M"},
			{"x": 34000.0, "type": SignType.DIRECTION, "title": "SAURASHTRA  110 KM", "sub": "MODHERA • SOMNATH CORRIDOR", "badge": "NH 27", "dist": ""},
			{"x": 64000.0, "type": SignType.DIRECTION, "title": "KUTCH BORDER  120 KM", "sub": "FLAMINGO SANCTUARY • WHITE RANN", "badge": "NH 27", "dist": ""},
			{"x": 93000.0, "type": SignType.LOCATION, "title": "WHITE RANN OF KUTCH", "sub": "SALT DESERT HORIZON AHEAD", "badge": "GJ", "dist": ""},
		]},
		"telangana": {"nh": "NH 163", "route_info": "HYDERABAD HERITAGE CORRIDOR", "dirs": [
			{"x": 1000.0, "type": SignType.INFO, "title": "HYD • HERITAGE CORRIDOR", "sub": "CHARMINAR TO GOLCONDA FORT", "badge": "NH 163", "dist": "1000M"},
			{"x": 29500.0, "type": SignType.DIRECTION, "title": "HUSSAIN SAGAR  20 KM", "sub": "NECKLACE ROAD • BIRLA MANDIR", "badge": "HYD", "dist": ""},
			{"x": 68200.0, "type": SignType.LOCATION, "title": "GOLCONDA FORT  30 KM", "sub": "QUTB SHAHI HERITAGE ZONE", "badge": "NH 163", "dist": ""},
		]},
	}

	var is_clear := func(check_x: float, min_gap: float = 950.0) -> bool:
		if check_x < 500.0 or check_x > total_px - 500.0:
			return false
		if state_id == "tamil_nadu" and check_x >= 2300.0 and check_x <= 8700.0:
			return false
		if state_id == "goa" and check_x >= 74600.0 and check_x <= 78400.0:
			return false
		if state_id == "kerala" and check_x >= 66300.0 and check_x <= 74700.0:
			return false
		for lx in landmark_x_positions:
			if absf(check_x - lx) < min_gap:
				return false
		return true

	var cfg: Dictionary = state_configs.get(state_id, {})
	for d in cfg.get("dirs", []):
		var sx: float = float(d["x"])
		# Nudge slightly if near a landmark
		if not is_clear.call(sx, 850.0):
			if is_clear.call(sx + 1100.0, 850.0):
				sx += 1100.0
			elif is_clear.call(sx - 1100.0, 850.0):
				sx -= 1100.0
			else:
				continue
		var sb := IndianRoadSignBoard.new()
		sb.configure(d["type"], d["title"], d["sub"], d["badge"], d["dist"], WarningKind.SPEED_BREAKER, d["type"] == SignType.DIRECTION, -112.0, 0.0)
		sb.position = Vector2(sx, terrain.get_height_at(sx))
		props.add_child(sb)

	# Upcoming obstacle warning boards removed per gameplay update; DIRECTION/LOCATION/TOURIST/INFO signs remain intact.
	return

