class_name IndianCheckpointV2
extends Node2D

## IndianCheckpointV2: High-definition National Highway toll plaza & regional checkpost gantry
## shared across all 6 Indian Roads state maps.
## Emits checkpoint_cleared signal when the player vehicle drives through.

const WaypointData = preload("res://resources/routes/WaypointData.gd")
const IndianRoadSignBoardScript = preload("res://scripts/modes/indian_roads/IndianRoadSignBoard.gd")

signal checkpoint_cleared(checkpoint_id: String, waypoint: WaypointData)

@export var waypoint: WaypointData = null
@export var checkpoint_name: String = "CHECKPOINT"
@export var is_cleared: bool = false
@export var is_toll_plaza: bool = false

@onready var trigger_area: Area2D = $TriggerArea
@onready var banner_sprite: Sprite2D = $BannerSprite
@onready var gate_sprite: Sprite2D = $GateSprite
@onready var title_label: Label = $TitleLabel
@onready var status_label: Label = $StatusLabel

var barrier_pivot: Node2D = null
var _gantry_node: Node2D = null
var _gantry_status_lbl: Label = null
var is_rajasthan_toll: bool = false
var _rj_signal_green: bool = false
var _rj_barrier_lifted: bool = false

func _ready() -> void:
	if waypoint != null:
		checkpoint_name = waypoint.title
		if waypoint.has_meta("is_toll_plaza"):
			is_toll_plaza = bool(waypoint.get_meta("is_toll_plaza"))
		elif "toll" in waypoint.title.to_lower() or "toll" in waypoint.subtitle.to_lower():
			is_toll_plaza = true
		if waypoint.has_meta("rajasthan_toll"):
			is_rajasthan_toll = bool(waypoint.get_meta("rajasthan_toll"))

	if is_instance_valid(title_label):
		if is_toll_plaza:
			title_label.text = checkpoint_name if "TOLL" in checkpoint_name.to_upper() else (checkpoint_name.to_upper() + " TOLL PLAZA")
		else:
			title_label.text = checkpoint_name.to_upper() + " CHECKPOINT"
		title_label.visible = false # Rendered cleanly on the physical gantry board

	if is_instance_valid(status_label):
		status_label.text = ("STOP & TOLL" if is_toll_plaza else "CHECKPOINT") if not is_cleared else "CLEARED"
		status_label.visible = false # Rendered cleanly inside gantry status pill

	if is_instance_valid(banner_sprite):
		banner_sprite.visible = false # Replaced by vector NH overhead gantry

	if not is_toll_plaza or is_rajasthan_toll:
		if is_instance_valid(gate_sprite):
			gate_sprite.visible = false
	if is_toll_plaza:
		if not is_rajasthan_toll and is_instance_valid(gate_sprite) and gate_sprite.texture:
			gate_sprite.visible = true
			var gh := float(gate_sprite.texture.get_height())
			if gh > 10.0:
				var s := 155.0 / gh
				gate_sprite.scale = Vector2(s, s)
				gate_sprite.position = Vector2(-110.0, -77.5)
				gate_sprite.z_index = -2
		_setup_boom_barrier()
		if is_rajasthan_toll:
			_setup_rajasthan_approach_sensor()

	_setup_overhead_gantry()

	if is_instance_valid(trigger_area):
		trigger_area.body_entered.connect(_on_body_entered)

func _setup_overhead_gantry() -> void:
	if is_instance_valid(_gantry_node):
		_gantry_node.queue_free()

	_gantry_node = Node2D.new()
	_gantry_node.name = "HighwayGantry"
	_gantry_node.z_index = -2
	_gantry_node.draw.connect(_draw_gantry)
	add_child(_gantry_node)

	var fnt := IndianRoadSignBoardScript._get_font()
	if is_rajasthan_toll:
		var rj_w := 372.0
		var rj_top := -256.0

		var rj_hdr := Label.new()
		rj_hdr.text = "THAR EXPRESSWAY TOLL PLAZA"
		rj_hdr.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		rj_hdr.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		rj_hdr.position = Vector2(-rj_w * 0.5 + 18.0, rj_top + 18.0)
		rj_hdr.size = Vector2(rj_w - 36.0, 22.0)
		rj_hdr.add_theme_font_override("font", fnt)
		rj_hdr.add_theme_font_size_override("font_size", 14)
		rj_hdr.add_theme_color_override("font_color", Color(1.0, 0.92, 0.42, 1.0))
		_gantry_node.add_child(rj_hdr)

		var rj_sub := Label.new()
		rj_sub.text = "RAJASTHAN HIGHWAY  •  FASTag & CASH  •  635m"
		rj_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		rj_sub.position = Vector2(-rj_w * 0.5 + 16.0, rj_top + 40.0)
		rj_sub.size = Vector2(rj_w - 32.0, 15.0)
		rj_sub.add_theme_font_override("font", fnt)
		rj_sub.add_theme_font_size_override("font_size", 9)
		rj_sub.add_theme_color_override("font_color", Color(0.98, 0.93, 0.82, 0.96))
		_gantry_node.add_child(rj_sub)

		var rj_lanes := [
			{"x": -115.0, "txt": "FASTag LANE ↓", "col": Color(1.0, 0.82, 0.24, 1.0)},
			{"x": 0.0, "txt": "REDUCE SPEED", "col": Color(0.94, 0.96, 1.0, 0.92)},
			{"x": 115.0, "txt": "CASH LANE ↓", "col": Color(0.74, 0.92, 1.0, 0.96)}
		]
		for ln in rj_lanes:
			var ll := Label.new()
			ll.text = ln["txt"]
			ll.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			ll.position = Vector2(float(ln["x"]) - 52.0, rj_top + 60.0)
			ll.size = Vector2(104.0, 16.0)
			ll.add_theme_font_override("font", fnt)
			ll.add_theme_font_size_override("font_size", 9)
			ll.add_theme_color_override("font_color", ln["col"])
			_gantry_node.add_child(ll)

		_gantry_status_lbl = Label.new()
		_gantry_status_lbl.text = "CLEARED ✓" if is_cleared else "FASTag ACTIVE"
		_gantry_status_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_gantry_status_lbl.position = Vector2(-84.0, rj_top + 82.0)
		_gantry_status_lbl.size = Vector2(168.0, 17.0)
		_gantry_status_lbl.add_theme_font_override("font", fnt)
		_gantry_status_lbl.add_theme_font_size_override("font_size", 10)
		_gantry_status_lbl.add_theme_color_override("font_color", Color(0.28, 0.96, 0.45, 1.0) if is_cleared else Color(0.98, 0.88, 0.48, 0.98))
		_gantry_node.add_child(_gantry_status_lbl)
		_gantry_node.queue_redraw()
		return

	var gantry_w := 330.0 if is_toll_plaza else 280.0
	var top_y := -228.0 if is_toll_plaza else -204.0

	# Header title
	var hdr := Label.new()
	var upper_cp := checkpoint_name.to_upper()
	var cp_title := upper_cp if (upper_cp.ends_with("CHECKPOST") or upper_cp.ends_with("GATE")) else (upper_cp + " CHECKPOST")
	hdr.text = "NATIONAL HIGHWAY TOLL PLAZA" if is_toll_plaza else cp_title
	hdr.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hdr.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	hdr.position = Vector2(-gantry_w * 0.5 + 10.0, top_y + 4.0)
	hdr.size = Vector2(gantry_w - 20.0, 22.0)
	hdr.clip_text = true
	var hdr_font_size := 12
	if fnt != null:
		while hdr_font_size > 9 and fnt.get_string_size(hdr.text, HORIZONTAL_ALIGNMENT_LEFT, -1, hdr_font_size).x > (gantry_w - 26.0):
			hdr_font_size -= 1
	hdr.add_theme_font_override("font", fnt)
	hdr.add_theme_font_size_override("font_size", hdr_font_size)
	hdr.add_theme_color_override("font_color", Color(1.0, 0.92, 0.35, 1.0) if is_toll_plaza else Color(1.0, 1.0, 1.0, 1.0))
	_gantry_node.add_child(hdr)

	if is_toll_plaza:
		# Sub-title: Plaza Name
		var sub := Label.new()
		sub.text = checkpoint_name.to_upper() + " • SLOW DOWN"
		sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		sub.position = Vector2(-gantry_w * 0.5 + 10.0, top_y + 24.0)
		sub.size = Vector2(gantry_w - 20.0, 16.0)
		sub.add_theme_font_override("font", fnt)
		sub.add_theme_font_size_override("font_size", 10)
		sub.add_theme_color_override("font_color", Color(0.85, 0.94, 1.0, 0.95))
		_gantry_node.add_child(sub)

		# Lane Indicator Labels: FASTag LANE | CASH LANE | LANE CLOSED
		var lanes := [
			{"x": -110.0, "txt": "FASTag LANE ↓", "col": Color(0.98, 0.78, 0.16, 1.0)},
			{"x": 0.0, "txt": "KEEP LANE CLEAR", "col": Color(0.95, 0.98, 1.0, 1.0)},
			{"x": 110.0, "txt": "CASH LANE ↓", "col": Color(0.75, 0.90, 1.0, 0.95)}
		]
		for ln in lanes:
			var ll := Label.new()
			ll.text = ln["txt"]
			ll.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			ll.position = Vector2(float(ln["x"]) - 50.0, top_y + 46.0)
			ll.size = Vector2(100.0, 16.0)
			ll.add_theme_font_override("font", fnt)
			ll.add_theme_font_size_override("font_size", 9)
			ll.add_theme_color_override("font_color", ln["col"])
			_gantry_node.add_child(ll)

	# Status badge pill
	_gantry_status_lbl = Label.new()
	_gantry_status_lbl.text = "CLEARED ✓" if is_cleared else ("FASTag ACTIVE" if is_toll_plaza else "HIGHWAY CHECKPOINT")
	_gantry_status_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_gantry_status_lbl.position = Vector2(-80.0, top_y + (66.0 if is_toll_plaza else 26.0))
	_gantry_status_lbl.size = Vector2(160.0, 18.0)
	_gantry_status_lbl.add_theme_font_override("font", fnt)
	_gantry_status_lbl.add_theme_font_size_override("font_size", 10)
	_gantry_status_lbl.add_theme_color_override("font_color", Color(0.25, 0.95, 0.45, 1.0) if is_cleared else Color(0.86, 0.94, 0.98, 0.95))
	_gantry_node.add_child(_gantry_status_lbl)
	_gantry_node.queue_redraw()

func _draw_gantry() -> void:
	if is_rajasthan_toll:
		_draw_rajasthan_toll_plaza()
		return

	var half_span := 162.0 if is_toll_plaza else 138.0
	var top_y := -228.0 if is_toll_plaza else -204.0
	var board_h := 88.0 if is_toll_plaza else 50.0
	var steel := Color(0.56, 0.61, 0.67, 1.0)
	var steel_dark := Color(0.32, 0.36, 0.42, 1.0)

	# 1. Twin structural steel support columns rooted at y = 0 (roadside)
	for sx in [-half_span, half_span]:
		_gantry_node.draw_rect(Rect2(sx - 6.0, top_y + 18.0, 12.0, -top_y - 18.0), steel)
		_gantry_node.draw_rect(Rect2(sx + 2.0, top_y + 18.0, 4.0, -top_y - 18.0), steel_dark)
		# Concrete pedestal footing
		_gantry_node.draw_rect(Rect2(sx - 11.0, -14.0, 22.0, 16.0), Color(0.42, 0.44, 0.48, 1.0))
		# Diagonal gusset brace to overhead truss
		var dir := -1.0 if sx > 0 else 1.0
		_gantry_node.draw_line(Vector2(sx, top_y + board_h + 26.0), Vector2(sx + dir * 28.0, top_y + board_h), steel_dark, 4.0)

	# 2. Overhead steel truss beam
	_gantry_node.draw_rect(Rect2(-half_span - 8.0, top_y + 14.0, (half_span + 8.0) * 2.0, 8.0), steel_dark)

	# 3. Main Overhead Signboard Plate
	var board_w := half_span * 2.0
	var board_rect := Rect2(-half_span, top_y, board_w, board_h)
	var bg_col := Color(0.06, 0.22, 0.42, 0.98) if is_toll_plaza else Color(0.04, 0.42, 0.23, 0.98)
	_gantry_node.draw_rect(board_rect, bg_col)
	_gantry_node.draw_rect(board_rect, Color(0.08, 0.10, 0.14, 1.0), false, 2.5)
	_gantry_node.draw_rect(Rect2(-half_span + 4.0, top_y + 4.0, board_w - 8.0, board_h - 8.0), Color(0.96, 0.86, 0.35, 0.95) if is_toll_plaza else Color(0.95, 0.97, 0.96, 0.95), false, 1.6)

	if is_toll_plaza:
		# Reflective yellow/black hazard header & footer strips on toll gantry
		for hx in range(int(-half_span + 6.0), int(half_span - 12.0), 18):
			_gantry_node.draw_rect(Rect2(float(hx), top_y + board_h - 6.0, 9.0, 4.0), Color(0.96, 0.78, 0.14, 1.0))
		# Lane sub-panel dividers (FASTag amber accent on left, Cash blue on right)
		_gantry_node.draw_rect(Rect2(-half_span + 8.0, top_y + 44.0, 96.0, 20.0), Color(0.95, 0.65, 0.08, 0.28))
		_gantry_node.draw_rect(Rect2(half_span - 104.0, top_y + 44.0, 96.0, 20.0), Color(0.14, 0.52, 0.85, 0.28))
		# Road divider island & yellow/black bollard beside booth
		_gantry_node.draw_rect(Rect2(-62.0, -10.0, 28.0, 12.0), Color(0.92, 0.74, 0.12, 1.0))
		_gantry_node.draw_rect(Rect2(-56.0, -24.0, 10.0, 16.0), Color(0.88, 0.20, 0.16, 1.0))

func _draw_rajasthan_toll_plaza() -> void:
	var half_span := 186.0
	var top_y := -256.0
	var canopy_h := 104.0
	var sand_light := Color(0.87, 0.72, 0.46, 1.0)
	var sand_mid := Color(0.75, 0.56, 0.34, 1.0)
	var sand_dark := Color(0.55, 0.36, 0.20, 1.0)
	var terracotta := Color(0.68, 0.33, 0.20, 1.0)
	var board_navy := Color(0.11, 0.19, 0.31, 0.98)

	# 1. Grounded highway lane divider islands & concrete footings flush on the roadbed (y = +14 down to -10)
	_gantry_node.draw_rect(Rect2(-194.0, -6.0, 62.0, 20.0), sand_dark)
	_gantry_node.draw_rect(Rect2(-98.0, -4.0, 74.0, 16.0), sand_dark)
	_gantry_node.draw_rect(Rect2(132.0, -6.0, 62.0, 20.0), sand_dark)
	# Yellow/black hazard reflector curb stripes on approach & divider islands
	for hx in [-190.0, -172.0, -154.0, -94.0, -76.0, -58.0, -40.0, 136.0, 154.0, 172.0]:
		_gantry_node.draw_rect(Rect2(hx, -4.0, 10.0, 6.0), Color(0.96, 0.78, 0.14, 1.0))
		_gantry_node.draw_rect(Rect2(hx + 8.0, -4.0, 6.0, 6.0), Color(0.12, 0.12, 0.14, 1.0))
	# Red/yellow safety bollards flanking both outer toll islands
	for bx in [-144.0, -34.0, 138.0]:
		_gantry_node.draw_rect(Rect2(bx - 4.0, -24.0, 8.0, 22.0), Color(0.86, 0.22, 0.16, 1.0))
		_gantry_node.draw_rect(Rect2(bx - 4.0, -19.0, 8.0, 5.0), Color(0.98, 0.85, 0.20, 1.0))

	# 2. Left & Right Sandstone Canopy Support Columns rooted at y = +12
	for sx in [-172.0, 172.0]:
		_gantry_node.draw_rect(Rect2(sx - 15.0, -16.0, 30.0, 28.0), sand_dark)
		_gantry_node.draw_rect(Rect2(sx - 12.0, top_y + canopy_h - 6.0, 24.0, -top_y - canopy_h + 6.0), sand_mid)
		_gantry_node.draw_rect(Rect2(sx - 12.0, top_y + canopy_h - 6.0, 7.0, -top_y - canopy_h + 6.0), sand_light)
		_gantry_node.draw_rect(Rect2(sx + 5.0, top_y + canopy_h - 6.0, 7.0, -top_y - canopy_h + 6.0), sand_dark)
		# Carved sandstone column bands + capital bracket
		for band_y in [-48.0, -96.0, -142.0]:
			_gantry_node.draw_rect(Rect2(sx - 14.0, band_y, 28.0, 5.0), terracotta)
		_gantry_node.draw_rect(Rect2(sx - 17.0, top_y + canopy_h - 8.0, 34.0, 10.0), terracotta)

	# 3. Left Sandstone Toll Booth (FASTag Booth on island x = -94..-38, grounded to y = +6)
	_gantry_node.draw_rect(Rect2(-92.0, -86.0, 52.0, 92.0), sand_mid)
	_gantry_node.draw_rect(Rect2(-92.0, -86.0, 10.0, 92.0), sand_light)
	_gantry_node.draw_rect(Rect2(-46.0, -86.0, 6.0, 92.0), sand_dark)
	# Overhanging chhajja roof eaves with terracotta trim
	_gantry_node.draw_rect(Rect2(-99.0, -95.0, 66.0, 11.0), terracotta)
	_gantry_node.draw_rect(Rect2(-95.0, -99.0, 58.0, 5.0), sand_light)
	# Tinted toll booth window + interior desk monitor glow
	_gantry_node.draw_rect(Rect2(-84.0, -72.0, 34.0, 28.0), Color(0.14, 0.24, 0.34, 0.95))
	_gantry_node.draw_rect(Rect2(-80.0, -68.0, 14.0, 18.0), Color(0.32, 0.62, 0.78, 0.65))
	_gantry_node.draw_rect(Rect2(-84.0, -72.0, 34.0, 28.0), sand_dark, false, 2.0)
	# Booth FASTag yellow/blue band
	_gantry_node.draw_rect(Rect2(-92.0, -39.0, 52.0, 9.0), Color(0.96, 0.72, 0.14, 1.0))

	# 4. Traffic Signal Lantern & Overhead FASTag RFID Scanners
	var sig_x := -38.0
	_gantry_node.draw_rect(Rect2(sig_x - 6.0, -124.0, 12.0, 34.0), Color(0.14, 0.16, 0.19, 1.0))
	var red_col := Color(0.35, 0.12, 0.12, 1.0) if (_rj_signal_green or is_cleared) else Color(0.98, 0.24, 0.18, 1.0)
	var grn_col := Color(0.22, 0.98, 0.42, 1.0) if (_rj_signal_green or is_cleared) else Color(0.12, 0.32, 0.16, 1.0)
	_gantry_node.draw_circle(Vector2(sig_x, -115.0), 4.0, red_col)
	_gantry_node.draw_circle(Vector2(sig_x, -101.0), 4.0, grn_col)
	# Boom barrier housing pedestal seated on lane island
	_gantry_node.draw_rect(Rect2(-46.0, -42.0, 16.0, 44.0), Color(0.88, 0.42, 0.14, 1.0))
	_gantry_node.draw_rect(Rect2(-48.0, -8.0, 20.0, 10.0), Color(0.26, 0.28, 0.32, 1.0))

	# Auxiliary right sandstone toll kiosk (Cash Lane side x = +136..+178)
	_gantry_node.draw_rect(Rect2(138.0, -82.0, 40.0, 88.0), sand_mid)
	_gantry_node.draw_rect(Rect2(132.0, -90.0, 52.0, 10.0), terracotta)
	_gantry_node.draw_rect(Rect2(144.0, -68.0, 28.0, 24.0), Color(0.14, 0.24, 0.34, 0.95))
	_gantry_node.draw_rect(Rect2(138.0, -37.0, 40.0, 8.0), Color(0.18, 0.56, 0.86, 1.0))

	# 5. Grand Rajasthan Sandstone Overhead Toll Canopy & Heritage Parapet
	var canopy_rect := Rect2(-half_span, top_y + 12.0, half_span * 2.0, canopy_h - 12.0)
	_gantry_node.draw_rect(canopy_rect, sand_mid)
	_gantry_node.draw_rect(Rect2(-half_span, top_y + 12.0, half_span * 2.0, 9.0), terracotta)
	_gantry_node.draw_rect(Rect2(-half_span, top_y + canopy_h - 8.0, half_span * 2.0, 8.0), sand_dark)
	# Kangoora sandstone battlements across roof crest
	for kx in range(int(-half_span + 6.0), int(half_span - 14.0), 22):
		var kf := float(kx)
		_gantry_node.draw_colored_polygon(PackedVector2Array([
			Vector2(kf, top_y + 12.0),
			Vector2(kf + 3.0, top_y + 2.0),
			Vector2(kf + 9.0, top_y - 3.0),
			Vector2(kf + 15.0, top_y + 2.0),
			Vector2(kf + 18.0, top_y + 12.0)
		]), sand_light)
	# Central dark highway board inset framed in golden sandstone
	var board_rect := Rect2(-half_span + 12.0, top_y + 18.0, half_span * 2.0 - 24.0, canopy_h - 24.0)
	_gantry_node.draw_rect(board_rect, board_navy)
	_gantry_node.draw_rect(board_rect, sand_light, false, 2.2)
	# FASTag & Cash lane accent strips + overhead RFID scanner pods
	_gantry_node.draw_rect(Rect2(-half_span + 18.0, top_y + 54.0, 108.0, 18.0), Color(0.98, 0.68, 0.12, 0.25))
	_gantry_node.draw_rect(Rect2(half_span - 126.0, top_y + 54.0, 108.0, 18.0), Color(0.18, 0.58, 0.88, 0.25))
	for rx in [-105.0, 0.0, 105.0]:
		_gantry_node.draw_rect(Rect2(rx - 12.0, top_y + canopy_h - 2.0, 24.0, 9.0), Color(0.20, 0.22, 0.26, 1.0))
		_gantry_node.draw_circle(Vector2(rx, top_y + canopy_h + 4.0), 3.0, Color(0.28, 0.96, 0.45, 1.0) if (_rj_signal_green or is_cleared) else Color(0.98, 0.72, 0.18, 1.0))


func _setup_rajasthan_approach_sensor() -> void:
	var sensor := Area2D.new()
	sensor.name = "RajasthanTollApproach"
	sensor.position = Vector2(-58.0, -105.0)
	sensor.collision_layer = 0
	sensor.collision_mask = 7
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(220.0, 260.0)
	shape.shape = rect
	sensor.add_child(shape)
	sensor.body_entered.connect(_on_rajasthan_approach_entered)
	add_child(sensor)


func _on_rajasthan_approach_entered(body: Node) -> void:
	if body is VehicleController or body.is_in_group("vehicle") or body.name == "Vehicle" or body.get_parent() is VehicleController:
		_rj_signal_green = true
		if is_instance_valid(_gantry_node):
			_gantry_node.queue_redraw()
		if is_instance_valid(_gantry_status_lbl) and not is_cleared:
			_gantry_status_lbl.text = "FASTag SCANNED • GO"
			_gantry_status_lbl.add_theme_color_override("font_color", Color(0.32, 0.98, 0.48, 1.0))
		_lift_boom_barrier()


func _lift_boom_barrier() -> void:
	if _rj_barrier_lifted:
		return
	_rj_barrier_lifted = true
	if is_toll_plaza and is_instance_valid(barrier_pivot):
		var tw_arm := create_tween()
		if is_instance_valid(tw_arm):
			tw_arm.tween_property(barrier_pivot, "rotation_degrees", -78.0, 0.42).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)


func _setup_boom_barrier() -> void:
	if is_instance_valid(barrier_pivot):
		return

	# Dedicated mechanical boom barrier arm mounted on the toll booth support
	barrier_pivot = Node2D.new()
	barrier_pivot.name = "BarrierPivot"
	barrier_pivot.position = Vector2(-38.0, -34.0) if is_rajasthan_toll else Vector2(-44.0, -32.0)
	barrier_pivot.z_index = 0 # Aligns at road surface level without blocking HUD
	add_child(barrier_pivot)

	# Weighted counterweight tail on the Rajasthan barrier arm
	if is_rajasthan_toll:
		var cw := Line2D.new()
		cw.points = PackedVector2Array([Vector2(-16.0, 0), Vector2(0, 0)])
		cw.width = 6.0
		cw.default_color = Color(0.28, 0.30, 0.34, 1.0)
		barrier_pivot.add_child(cw)

	# Pivot housing bracket
	var pivot_base := ColorRect.new()
	pivot_base.size = Vector2(10.0, 16.0)
	pivot_base.position = Vector2(-5.0, -8.0)
	pivot_base.color = Color(0.22, 0.25, 0.30, 1.0)
	barrier_pivot.add_child(pivot_base)

	# Main barrier arm
	var arm_len := 104.0 if is_rajasthan_toll else 88.0
	var arm := Line2D.new()
	arm.name = "ArmLine"
	arm.points = PackedVector2Array([Vector2(0, 0), Vector2(arm_len, 0)])
	arm.width = 5.5 if is_rajasthan_toll else 5.0
	arm.default_color = Color(0.97, 0.97, 0.97, 1.0)
	barrier_pivot.add_child(arm)

	# Alternating red reflective safety stripes
	var stripe_count := 6 if is_rajasthan_toll else 5
	for i in range(1, stripe_count):
		var stripe := Line2D.new()
		var sx: float = float(i * 18)
		stripe.points = PackedVector2Array([Vector2(sx - 8.0, 0), Vector2(sx, 0)])
		stripe.width = 5.5 if is_rajasthan_toll else 5.0
		stripe.default_color = Color(0.90, 0.18, 0.15, 1.0)
		barrier_pivot.add_child(stripe)

func _on_body_entered(body: Node) -> void:
	if is_cleared:
		return

	if body is VehicleController or body.is_in_group("vehicle") or body.name == "Vehicle" or body.get_parent() is VehicleController:
		trigger_clear()

func trigger_clear() -> void:
	if is_cleared:
		return
	is_cleared = true
	_rj_signal_green = true
	if is_instance_valid(_gantry_node):
		_gantry_node.queue_redraw()

	if is_instance_valid(status_label):
		status_label.text = "CLEARED ✓"
		status_label.add_theme_color_override("font_color", Color(0.2, 0.95, 0.4, 1.0))

	if is_instance_valid(_gantry_status_lbl):
		_gantry_status_lbl.text = "CLEARED ✓"
		_gantry_status_lbl.add_theme_color_override("font_color", Color(0.25, 0.98, 0.45, 1.0))

	# Smoothly lift the boom barrier arm when toll plaza is active
	_lift_boom_barrier()

	var cp_id := waypoint.id if waypoint != null else "checkpoint"
	checkpoint_cleared.emit(cp_id, waypoint)
