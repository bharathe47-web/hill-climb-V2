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
@export var min_board_width: float = 178.0

var _board_w: float = 210.0
var _board_h: float = 58.0
var _post_drop_left: float = 0.0
var _post_drop_right: float = 0.0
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

func set_post_ground_drops(left_drop: float, right_drop: float) -> void:
	_post_drop_left = maxf(0.0, left_drop)
	_post_drop_right = maxf(0.0, right_drop)
	if is_inside_tree():
		_rebuild()

func ground_posts_to_terrain(terrain: Node, world_x: float) -> void:
	if terrain == null or not terrain.has_method("get_height_at"):
		return
	var max_chars := maxi(title_text.length(), subtitle_text.length())
	var extra_left := 56.0 if (badge_text != "" or sign_type == SignType.TOURIST) else 16.0
	var extra_right := 50.0 if (show_arrow or distance_text != "") else 16.0
	var bw := clampf(maxf(min_board_width, float(max_chars) * 8.4 + extra_left + extra_right), 186.0, 366.0)
	var post_offset := maxf(36.0, bw * 0.34)
	var base_y := float(terrain.call("get_height_at", world_x))
	var yl := float(terrain.call("get_height_at", world_x - post_offset))
	var yr := float(terrain.call("get_height_at", world_x + post_offset))
	set_post_ground_drops(maxf(0.0, yl - base_y + 2.0), maxf(0.0, yr - base_y + 2.0))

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
	var extra_left := 56.0 if (badge_text != "" or sign_type == SignType.TOURIST) else 16.0
	var extra_right := 50.0 if (show_arrow or distance_text != "") else 16.0
	_board_w = clampf(maxf(min_board_width, float(max_chars) * 8.4 + extra_left + extra_right), 186.0, 366.0)
	_board_h = 60.0 if subtitle_text != "" else 46.0

	var post_offset := maxf(36.0, _board_w * 0.34)
	SignBoardShadowHelper.attach_shadow(self, Vector2(-post_offset + 2.5, post_bottom_y + _post_drop_left + 1.8), 28.0, 8.5, 0.38, 0, true, true)
	SignBoardShadowHelper.attach_shadow(self, Vector2(post_offset + 2.5, post_bottom_y + _post_drop_right + 1.8), 28.0, 8.5, 0.38, 0, true, true)

	var left_x := -_board_w * 0.5 + extra_left
	var text_w := _board_w - extra_left - extra_right
	var top_y := board_elevation_y - _board_h * 0.5

	if badge_text != "":
		_badge_lbl = _make_label(badge_text, fnt, 9, Color(0.06, 0.08, 0.11, 1.0) if sign_type != SignType.INFO else Color(1, 1, 1, 1), HORIZONTAL_ALIGNMENT_CENTER)
		_badge_lbl.position = Vector2(-_board_w * 0.5 + 8.0, top_y + 11.0)
		_badge_lbl.size = Vector2(38.0, 21.0)
		add_child(_badge_lbl)

	var title_col := Color(1.0, 1.0, 1.0, 1.0)
	var sub_col := Color(0.88, 0.97, 0.92, 0.97)
	if sign_type == SignType.TOURIST:
		sub_col = Color(0.99, 0.90, 0.66, 0.98)
	elif sign_type == SignType.INFO or sign_type == SignType.LOCATION:
		sub_col = Color(0.84, 0.94, 1.0, 0.98)

	_title_lbl = _make_label(title_text.to_upper(), fnt, 12, title_col, HORIZONTAL_ALIGNMENT_LEFT if extra_left > 20.0 else HORIZONTAL_ALIGNMENT_CENTER)
	_title_lbl.position = Vector2(left_x, top_y + (9.0 if subtitle_text != "" else 13.0))
	_title_lbl.size = Vector2(text_w, 20.0)
	_title_lbl.clip_text = true
	add_child(_title_lbl)

	if subtitle_text != "":
		_sub_lbl = _make_label(subtitle_text, fnt, 10, sub_col, HORIZONTAL_ALIGNMENT_LEFT if extra_left > 20.0 else HORIZONTAL_ALIGNMENT_CENTER)
		_sub_lbl.position = Vector2(left_x, top_y + 31.0)
		_sub_lbl.size = Vector2(text_w, 18.0)
		_sub_lbl.clip_text = true
		add_child(_sub_lbl)

	if distance_text != "":
		_dist_lbl = _make_label(distance_text, fnt, 10, Color(1.0, 0.92, 0.35, 1.0), HORIZONTAL_ALIGNMENT_RIGHT)
		_dist_lbl.position = Vector2(_board_w * 0.5 - 58.0, top_y + 31.0)
		_dist_lbl.size = Vector2(48.0, 18.0)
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
	# Chamfered concrete plinth + bolted steel flange plate rooted flush below soil line
	var plinth := PackedVector2Array([
		Vector2(sx - 8.5, y_bot + 3.5),
		Vector2(sx - 6.8, y_bot - 4.5),
		Vector2(sx + 6.8, y_bot - 4.5),
		Vector2(sx + 8.5, y_bot + 3.5),
	])
	draw_polygon(plinth, PackedColorArray([
		Color(0.50, 0.52, 0.56, 1.0),
		Color(0.64, 0.66, 0.70, 1.0),
		Color(0.38, 0.40, 0.44, 1.0),
		Color(0.28, 0.30, 0.34, 1.0),
	]))
	draw_rect(Rect2(sx - 5.5, y_bot - 6.8, 11.0, 2.5), Color(0.42, 0.46, 0.52, 1.0))
	draw_rect(Rect2(sx - 5.5, y_bot - 6.8, 5.5, 1.3), Color(0.74, 0.78, 0.84, 0.9))
	draw_polyline(PackedVector2Array([plinth[0], plinth[1], plinth[2], plinth[3], plinth[0]]), Color(0.12, 0.13, 0.16, 0.68), 1.1, true)

func _build_chamfer_rect(r: Rect2, c: float) -> PackedVector2Array:
	var x0 := r.position.x
	var y0 := r.position.y
	var x1 := r.end.x
	var y1 := r.end.y
	return PackedVector2Array([
		Vector2(x0 + c, y0), Vector2(x1 - c, y0),
		Vector2(x1, y0 + c), Vector2(x1, y1 - c),
		Vector2(x1 - c, y1), Vector2(x0 + c, y1),
		Vector2(x0, y1 - c), Vector2(x0, y0 + c),
	])

func _draw() -> void:
	if sign_type == SignType.WARNING:
		_draw_warning_sign()
		return

	var top_y := board_elevation_y - _board_h * 0.5
	var bot_y := board_elevation_y + _board_h * 0.5
	var left_x := -_board_w * 0.5
	var right_x := _board_w * 0.5

	# 1. Twin 2.5D cylindrical posts (warm carved teak for heritage Tourist signs, galvanized steel for NH signs)
	var post_offset := maxf(36.0, _board_w * 0.34)
	var post_col := Color(0.46, 0.30, 0.19, 1.0) if sign_type == SignType.TOURIST else Color(0.58, 0.63, 0.69, 1.0)
	var post_drops := [[-post_offset, _post_drop_left], [post_offset, _post_drop_right]]
	for pd in post_drops:
		var sx := float(pd[0])
		var y_bot := post_bottom_y + float(pd[1])
		_draw_cylindrical_post(sx, bot_y - 2.0, y_bot + 3.0, 8.2, post_col, 15.0)
		# Bolted mounting clamp collar near plate underside
		draw_rect(Rect2(sx - 5.8, bot_y - 1.0, 11.6, 4.5), Color(0.32, 0.36, 0.42, 1.0))
		draw_rect(Rect2(sx - 5.8, bot_y - 1.0, 11.6, 1.5), Color(0.70, 0.74, 0.80, 0.85))
		_draw_post_footing(sx, y_bot)
	# Subtle rear horizontal stabilizer bar connecting twin posts behind plate bottom
	draw_rect(Rect2(-post_offset, bot_y + 1.0, post_offset * 2.0, 3.0), Color(0.24, 0.27, 0.31, 0.85))

	# 2. Soft layered drop shadow behind aluminum sign casing
	var plate_rect := Rect2(left_x, top_y, _board_w, _board_h)
	draw_colored_polygon(_build_chamfer_rect(Rect2(left_x + 4.5, top_y + 5.0, _board_w + 1.5, _board_h + 1.5), 6.0), Color(0.02, 0.03, 0.05, 0.16))
	draw_colored_polygon(_build_chamfer_rect(Rect2(left_x + 3.0, top_y + 3.2, _board_w, _board_h), 6.0), Color(0.02, 0.03, 0.05, 0.34))

	# 3. 3D Extruded metallic outer bevel frame around the sign casing
	var outer_shell := _build_chamfer_rect(Rect2(left_x - 2.5, top_y - 2.5, _board_w + 5.0, _board_h + 5.0), 7.0)
	draw_colored_polygon(outer_shell, Color(0.76, 0.80, 0.85, 1.0) if sign_type != SignType.TOURIST else Color(0.62, 0.44, 0.24, 1.0))
	draw_colored_polygon(_build_chamfer_rect(Rect2(left_x - 1.0, top_y - 1.0, _board_w + 2.0, _board_h + 2.0), 6.5), Color(0.14, 0.16, 0.19, 1.0))

	# 4. Reflective Indian National Highway & Heritage color plates
	var bg_col := Color(0.04, 0.44, 0.24, 1.0) # IRC NH Green
	var rim_col := Color(0.96, 0.98, 0.97, 1.0)
	if sign_type == SignType.LOCATION:
		bg_col = Color(0.05, 0.40, 0.23, 1.0)
	elif sign_type == SignType.INFO:
		bg_col = Color(0.06, 0.34, 0.64, 1.0)
	elif sign_type == SignType.TOURIST:
		bg_col = Color(0.38, 0.21, 0.11, 1.0) # ASI Heritage Maroon-Brown
		rim_col = Color(0.98, 0.86, 0.50, 1.0)

	var inner_poly := _build_chamfer_rect(plate_rect, 5.5)
	draw_colored_polygon(inner_poly, bg_col.darkened(0.08))
	# Directional upper-left lit sheen & diagonal enamel gloss band
	draw_polygon(
		PackedVector2Array([
			Vector2(left_x + 4.0, top_y + 1.0),
			Vector2(left_x + _board_w * 0.72, top_y + 1.0),
			Vector2(left_x + _board_w * 0.26, bot_y - 1.0),
			Vector2(left_x + 4.0, bot_y - 1.0),
		]),
		PackedColorArray([
			bg_col.lightened(0.18),
			bg_col.lightened(0.06),
			bg_col,
			bg_col.lightened(0.08),
		])
	)
	# Crisp metallic bevel highlight along top & left; shade along bottom & right
	draw_line(Vector2(left_x + 6.0, top_y + 1.0), Vector2(right_x - 6.0, top_y + 1.0), Color(1.0, 0.99, 0.94, 0.52), 1.8, true)
	draw_line(Vector2(left_x + 1.0, top_y + 6.0), Vector2(left_x + 1.0, bot_y - 6.0), Color(1.0, 0.99, 0.94, 0.32), 1.4, true)
	draw_line(Vector2(left_x + 6.0, bot_y - 1.0), Vector2(right_x - 6.0, bot_y - 1.0), Color(0.03, 0.04, 0.06, 0.45), 1.6, true)
	draw_polyline(_build_chamfer_rect(Rect2(left_x + 3.5, top_y + 3.5, _board_w - 7.0, _board_h - 7.0), 4.0), rim_col, 1.6, true)

	# Small corner rivet fasteners on metal plate
	for rpos in [Vector2(left_x + 6.5, top_y + 6.5), Vector2(right_x - 6.5, top_y + 6.5), Vector2(left_x + 6.5, bot_y - 6.5), Vector2(right_x - 6.5, bot_y - 6.5)]:
		draw_circle(rpos, 1.4, Color(0.86, 0.90, 0.94, 0.65))

	# 4. Left badge / emblem with subtle recessed drop shadow
	if badge_text != "":
		var pill := Rect2(left_x + 8.0, top_y + 11.0, 38.0, 21.0)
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

static func spawn_route_signage(_terrain: Node2D, _state_id: String, _route: Resource, _landmark_x_positions: Array[float]) -> void:
	# All highway direction, location, place and obstacle warning signboards removed across every map.
	return

