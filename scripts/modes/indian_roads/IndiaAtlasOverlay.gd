class_name IndiaAtlasOverlay
extends Control

## Draws animated glowing highway corridor arcs and pulsing radar beacons
## over the transparent floating relief map of India.

var pin_uvs: Dictionary = {}
var pin_labels: Dictionary = {}
var pin_label_offsets: Dictionary = {}
var active_state_id: String = "tamil_nadu"
var state_order: Array[String] = [
	"rajasthan", "gujarat", "goa", "kerala", "tamil_nadu", "telangana"
]
var unlocked_map: Dictionary = {}
var accent_color: Color = Color(0.95, 0.66, 0.23, 1.0)
var label_font: Font = null

var _time: float = 0.0

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func _process(delta: float) -> void:
	if not visible:
		return
	_time += delta
	queue_redraw()

func set_state(state_id: String, accent: Color, unlocked_dict: Dictionary) -> void:
	active_state_id = state_id
	accent_color = accent
	unlocked_map = unlocked_dict
	queue_redraw()

func _draw() -> void:
	var sz := size
	if sz.x < 40.0 or sz.y < 40.0 or pin_uvs.is_empty():
		return

	# 1. Curved dashed highway network arcs connecting India's iconic corridors
	var links := [
		["rajasthan", "gujarat"],
		["gujarat", "goa"],
		["goa", "kerala"],
		["kerala", "tamil_nadu"],
		["tamil_nadu", "telangana"],
		["telangana", "goa"],
		["telangana", "rajasthan"],
	]
	for pair in links:
		var a_id: String = pair[0]
		var b_id: String = pair[1]
		if not pin_uvs.has(a_id) or not pin_uvs.has(b_id):
			continue
		var p0: Vector2 = (pin_uvs[a_id] as Vector2) * sz
		var p2: Vector2 = (pin_uvs[b_id] as Vector2) * sz
		var mid := (p0 + p2) * 0.5
		var dir := (p2 - p0).normalized()
		var nrm := Vector2(-dir.y, dir.x)
		var p1 := mid + nrm * (p0.distance_to(p2) * 0.14)
		var is_lit := (a_id == active_state_id or b_id == active_state_id)
		var line_col := Color(accent_color.r, accent_color.g, accent_color.b, 0.72 if is_lit else 0.24)
		var line_w := 2.2 if is_lit else 1.1
		var pts := PackedVector2Array()
		var steps := 20
		for i in range(steps + 1):
			var t := float(i) / float(steps)
			var u := 1.0 - t
			pts.append(u * u * p0 + 2.0 * u * t * p1 + t * t * p2)
		draw_polyline(pts, line_col, line_w, true)

		# Traveling soft spark along active corridors
		if is_lit:
			var pt_t := fmod(_time * 0.55, 1.0)
			var u := 1.0 - pt_t
			var spark := u * u * p0 + 2.0 * u * pt_t * p1 + pt_t * pt_t * p2
			draw_circle(spark, 3.0, Color(1.0, 0.92, 0.68, 0.90))
			draw_circle(spark, 6.5, Color(accent_color.r, accent_color.g, accent_color.b, 0.28))

	# 2. Glowing radar beacons & crisp offset state name callouts
	for sid in state_order:
		if not pin_uvs.has(sid):
			continue
		var pos: Vector2 = (pin_uvs[sid] as Vector2) * sz
		var is_active := (sid == active_state_id)
		var is_open: bool = bool(unlocked_map.get(sid, true))

		if is_active:
			# Two expanding sonar rings
			for k in range(2):
				var phase := fmod(_time * 0.85 + float(k) * 0.5, 1.0)
				var radius := 8.0 + phase * 26.0
				var alpha := (1.0 - phase) * 0.78
				draw_arc(pos, radius, 0.0, TAU, 36, Color(accent_color.r, accent_color.g, accent_color.b, alpha), 1.8, true)
			draw_circle(pos, 11.5, Color(accent_color.r, accent_color.g, accent_color.b, 0.26))
			draw_circle(pos, 6.8, Color(0.04, 0.06, 0.10, 0.95))
			draw_circle(pos, 5.2, accent_color)
			draw_circle(pos, 2.2, Color(1.0, 0.98, 0.90, 1.0))
		else:
			var dot_col := Color(0.92, 0.95, 0.98, 0.92) if is_open else Color(0.55, 0.58, 0.62, 0.65)
			draw_circle(pos, 6.8, Color(0.04, 0.06, 0.10, 0.75))
			draw_circle(pos, 4.0, dot_col)
			draw_arc(pos, 6.8, 0.0, TAU, 24, Color(dot_col.r, dot_col.g, dot_col.b, 0.45), 1.1, true)

		# Clean leader line & offset text label so zero labels ever collide
		if label_font != null and pin_labels.has(sid):
			var text: String = str(pin_labels[sid])
			var off: Vector2 = pin_label_offsets.get(sid, Vector2(14, 4))
			var fsz := 14 if is_active else 12
			var text_pos := pos + off
			var align_right := off.x < 0.0
			var tw := label_font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fsz).x
			var draw_x := (text_pos.x - tw) if align_right else text_pos.x
			# Subtle leader tick from beacon edge toward label
			var anchor_pt := pos + off.normalized() * (10.0 if is_active else 8.0)
			var end_pt := Vector2(text_pos.x + (4.0 if align_right else -4.0), text_pos.y - fsz * 0.32)
			draw_line(anchor_pt, end_pt, Color(accent_color.r, accent_color.g, accent_color.b, 0.65 if is_active else 0.30), 1.2 if is_active else 1.0, true)
			# High-contrast shadow + crisp label text
			draw_string(label_font, Vector2(draw_x + 1.0, text_pos.y + 1.5), text, HORIZONTAL_ALIGNMENT_LEFT, -1, fsz, Color(0.02, 0.04, 0.07, 0.92))
			var txt_col := Color(1.0, 0.97, 0.88, 1.0) if is_active else Color(0.84, 0.89, 0.94, 0.88)
			draw_string(label_font, Vector2(draw_x, text_pos.y), text, HORIZONTAL_ALIGNMENT_LEFT, -1, fsz, txt_col)
