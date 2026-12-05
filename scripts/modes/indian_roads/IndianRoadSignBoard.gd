class_name IndianRoadSignBoard
extends Node2D

## IndianRoadSignBoard: Reusable, professional Indian National Highway-inspired signage component
## shared across all 6 Indian Roads state maps.
## Supports 5 physical roadside sign types with steel posts/gantries rooted cleanly at ground_y (y = 0).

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

func _draw() -> void:
	if sign_type == SignType.WARNING:
		_draw_warning_sign()
		return

	var top_y := board_elevation_y - _board_h * 0.5
	var bot_y := board_elevation_y + _board_h * 0.5
	var left_x := -_board_w * 0.5
	var right_x := _board_w * 0.5

	# 1. Galvanized steel twin support posts rooted down to post_bottom_y
	var post_offset := maxf(34.0, _board_w * 0.34)
	var post_col := Color(0.56, 0.61, 0.67, 1.0)
	var post_shadow := Color(0.32, 0.36, 0.42, 1.0)
	for sx in [-post_offset, post_offset]:
		draw_rect(Rect2(sx - 3.5, bot_y - 2.0, 7.0, post_bottom_y - bot_y + 4.0), post_col)
		draw_rect(Rect2(sx + 1.5, bot_y - 2.0, 2.0, post_bottom_y - bot_y + 4.0), post_shadow)
		# Concrete collar footing at ground
		draw_rect(Rect2(sx - 6.0, post_bottom_y - 4.0, 12.0, 6.0), Color(0.38, 0.40, 0.44, 1.0))

	# 2. Drop shadow behind sign plate
	draw_rect(Rect2(left_x + 3.0, top_y + 3.0, _board_w, _board_h), Color(0.0, 0.0, 0.0, 0.28))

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
	draw_rect(plate_rect, bg_col)
	# Subtle upper reflective sheen
	draw_rect(Rect2(left_x, top_y, _board_w, _board_h * 0.45), bg_col.lightened(0.08))
	# Outer dark trim + inner reflective white/gold border
	draw_rect(plate_rect, Color(0.08, 0.10, 0.12, 0.9), false, 2.0)
	draw_rect(Rect2(left_x + 3.0, top_y + 3.0, _board_w - 6.0, _board_h - 6.0), rim_col, false, 1.6)

	# 4. Left badge / emblem
	if badge_text != "":
		var pill := Rect2(left_x + 8.0, top_y + 9.0, 32.0, 20.0)
		var pill_col := Color(0.97, 0.78, 0.15, 1.0) if sign_type != SignType.INFO else Color(0.10, 0.48, 0.82, 1.0)
		draw_rect(pill, pill_col)
		draw_rect(pill, Color(1, 1, 1, 0.9), false, 1.2)
	elif sign_type == SignType.TOURIST:
		# Heritage monument diamond emblem
		var cx := left_x + 23.0
		var cy := board_elevation_y
		var d := 11.0
		var pts := PackedVector2Array([Vector2(cx, cy - d), Vector2(cx + d, cy), Vector2(cx, cy + d), Vector2(cx - d, cy)])
		draw_colored_polygon(pts, Color(0.96, 0.78, 0.24, 1.0))
		draw_polyline(PackedVector2Array([pts[0], pts[1], pts[2], pts[3], pts[0]]), Color(1.0, 0.95, 0.78, 1.0), 1.4)
		# Inner temple/arch motif
		draw_rect(Rect2(cx - 4.0, cy - 3.0, 8.0, 7.0), Color(0.32, 0.16, 0.08, 1.0))

	# 5. Right directional arrow
	if show_arrow:
		var ax := right_x - 22.0
		var ay := top_y + 18.0
		var acol := Color(1.0, 1.0, 1.0, 0.96)
		draw_line(Vector2(ax - 10.0, ay), Vector2(ax + 6.0, ay), acol, 2.5, true)
		var head := PackedVector2Array([Vector2(ax + 10.0, ay), Vector2(ax + 2.0, ay - 6.0), Vector2(ax + 2.0, ay + 6.0)])
		draw_colored_polygon(head, acol)

func _draw_warning_sign() -> void:
	# Black & white striped highway warning post
	var post_top := board_elevation_y + 14.0
	var seg_h := 16.0
	var y := post_top
	var idx := 0
	while y < post_bottom_y:
		var h := minf(seg_h, post_bottom_y - y)
		var col := Color(0.95, 0.95, 0.95, 1.0) if (idx % 2 == 0) else Color(0.12, 0.14, 0.17, 1.0)
		draw_rect(Rect2(-3.0, y, 6.0, h), col)
		y += h
		idx += 1
	draw_rect(Rect2(-6.0, post_bottom_y - 4.0, 12.0, 5.0), Color(0.35, 0.37, 0.42, 1.0))

	# Indian IRC triangular warning plate (golden yellow + thick red/black border)
	var tri_cy := board_elevation_y - 12.0
	var tri_pts := PackedVector2Array([
		Vector2(0.0, tri_cy - 28.0),
		Vector2(28.0, tri_cy + 20.0),
		Vector2(-28.0, tri_cy + 20.0)
	])
	draw_colored_polygon(tri_pts, Color(0.96, 0.74, 0.12, 1.0))
	draw_polyline(PackedVector2Array([tri_pts[0], tri_pts[1], tri_pts[2], tri_pts[0]]), Color(0.84, 0.14, 0.14, 1.0), 4.5, true)

	# Hazard icon inside triangle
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

	# Rectangular yellow/black sub-plate below triangle
	var sub_rect := Rect2(-_board_w * 0.5, board_elevation_y + 16.0, _board_w, _board_h)
	draw_rect(sub_rect, Color(0.96, 0.74, 0.12, 1.0))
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

	if terrain.has_meta("indian_obstacle_layout"):
		return

	# Unified Warning Boards for Speed Breakers, Sharp Curves/Hazards, and Potholes
	var sb_list: Array = terrain.get("speed_breaker_x_positions") if terrain.get("speed_breaker_x_positions") != null else []
	for sb_x in sb_list:
		var wx: float = float(sb_x) - 420.0
		if is_clear.call(wx, 550.0):
			var wb := IndianRoadSignBoard.new()
			wb.configure(SignType.WARNING, "SPEED BREAKER", "", "", "", WarningKind.SPEED_BREAKER, false, -88.0, 0.0)
			wb.position = Vector2(wx, terrain.get_height_at(wx))
			props.add_child(wb)

	var hz_list: Array = terrain.get("hazard_zone_x_positions") if terrain.get("hazard_zone_x_positions") != null else []
	for hz_x in hz_list:
		var wx: float = float(hz_x) - 460.0
		if is_clear.call(wx, 550.0):
			var wb := IndianRoadSignBoard.new()
			wb.configure(SignType.WARNING, "SHARP CURVE" if state_id != "kerala" else "STEEP GHAT", "", "", "", WarningKind.SHARP_CURVE if state_id != "kerala" else WarningKind.STEEP_SLOPE, false, -88.0, 0.0)
			wb.position = Vector2(wx, terrain.get_height_at(wx))
			props.add_child(wb)

	var pt_list: Array = terrain.get("pothole_x_positions") if terrain.get("pothole_x_positions") != null else []
	for pt_x in pt_list:
		var wx: float = float(pt_x) - 380.0
		if is_clear.call(wx, 550.0):
			var wb := IndianRoadSignBoard.new()
			wb.configure(SignType.WARNING, "ROAD HAZARD", "", "", "", WarningKind.POTHOLE, false, -88.0, 0.0)
			wb.position = Vector2(wx, terrain.get_height_at(wx))
			props.add_child(wb)

