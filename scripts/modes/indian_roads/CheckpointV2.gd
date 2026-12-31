class_name IndianCheckpointV2
extends Node2D

## IndianCheckpointV2: Realistic 2D National Highway toll plaza & regional checkpost
## shared across all 6 Indian Roads state maps.
## Uses crisp straight-on 2D artwork with dynamic blank-board labels and a single
## articulated boom barrier arm on toll plazas.
## Emits checkpoint_cleared signal when the player vehicle drives through.

const WaypointData = preload("res://resources/routes/WaypointData.gd")
const IndianRoadSignBoardScript = preload("res://scripts/modes/indian_roads/IndianRoadSignBoard.gd")

static var TEX_CHECKPOST_2D: Texture2D:
	get: return ModeArt.tex("res://assets/modes/indian_roadways/common/roads/indian_checkpoint_gate.png")
static var TEX_TOLL_NHAI_2D: Texture2D:
	get: return ModeArt.tex("res://assets/modes/indian_roadways/common/roads/indian_checkpoint_toll_booth.png")
static var TEX_TOLL_RAJASTHAN_2D: Texture2D:
	get: return ModeArt.tex("res://assets/modes/indian_roadways/common/roads/visual_upgrade_v2/indian_checkpoint_rajasthan_toll_2d.png")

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
		title_label.visible = false # Rendered cleanly on the 2D overhead signboard

	if is_instance_valid(status_label):
		status_label.text = ("STOP & TOLL" if is_toll_plaza else "CHECKPOINT") if not is_cleared else "CLEARED"
		status_label.visible = false # Rendered cleanly inside the 2D signboard

	if is_instance_valid(banner_sprite):
		banner_sprite.visible = false # Old banner replaced by 2D checkpost/toll artwork

	_setup_overhead_gantry()
	_setup_2d_structure()

	if is_toll_plaza:
		_setup_boom_barrier()
		if is_rajasthan_toll:
			_setup_rajasthan_approach_sensor()

	if is_instance_valid(trigger_area):
		trigger_area.body_entered.connect(_on_body_entered)

func _setup_2d_structure() -> void:
	if is_toll_plaza:
		if not is_instance_valid(gate_sprite):
			return
		var tex: Texture2D = TEX_TOLL_RAJASTHAN_2D if is_rajasthan_toll else TEX_TOLL_NHAI_2D
		var target_h := 264.0
		if tex == null:
			gate_sprite.visible = false
			return
		gate_sprite.texture = tex
		gate_sprite.visible = true
		gate_sprite.centered = true
		gate_sprite.z_index = -2
		var th := float(tex.get_height())
		var s := target_h / maxf(1.0, th)
		gate_sprite.scale = Vector2(s, s)
		gate_sprite.position = Vector2(0.0, -target_h * 0.5 + 2.0)
	else:
		if is_instance_valid(gate_sprite):
			gate_sprite.visible = false # Keep toll-booth GateSprite hidden on non-toll checkposts
		if is_instance_valid(_gantry_node) and TEX_CHECKPOST_2D != null:
			var cp_spr := Sprite2D.new()
			cp_spr.name = "Checkpost2DSprite"
			cp_spr.texture = TEX_CHECKPOST_2D
			cp_spr.centered = true
			cp_spr.z_index = -2
			var target_h_cp := 248.0
			var sc := target_h_cp / maxf(1.0, float(TEX_CHECKPOST_2D.get_height()))
			cp_spr.scale = Vector2(sc, sc)
			cp_spr.position = Vector2(0.0, -target_h_cp * 0.5 + 2.0)
			_gantry_node.add_child(cp_spr)
			_gantry_node.move_child(cp_spr, 0)

func _setup_overhead_gantry() -> void:
	if is_instance_valid(_gantry_node):
		_gantry_node.queue_free()

	_gantry_node = Node2D.new()
	_gantry_node.name = "HighwayGantry"
	_gantry_node.z_index = -1
	_gantry_node.draw.connect(_draw_signal_lamps)
	add_child(_gantry_node)

	var fnt := IndianRoadSignBoardScript._get_font()
	var upper_cp := checkpoint_name.to_upper()

	if is_rajasthan_toll:
		var bx := -13.0
		var by := -222.0
		var bw := 262.0
		var hdr_rj := _make_label("THAR EXPRESSWAY TOLL PLAZA", fnt, 11, Color(1.0, 0.92, 0.42, 1.0), Vector2(bx - bw * 0.5, by - 12.0), Vector2(bw, 13.0))
		_gantry_node.add_child(hdr_rj)
		_gantry_status_lbl = _make_label("CLEARED ✓" if is_cleared else "FASTag & CASH  •  SLOW DOWN", fnt, 8, Color(0.28, 0.96, 0.45, 1.0) if is_cleared else Color(0.95, 0.93, 0.84, 0.96), Vector2(bx - bw * 0.5, by + 1.0), Vector2(bw, 11.0))
		_gantry_node.add_child(_gantry_status_lbl)
	elif is_toll_plaza:
		var bx := -1.0
		var by := -227.5
		var bw := 290.0
		var hdr_t := _make_label("NATIONAL HIGHWAY TOLL PLAZA", fnt, 11, Color(1.0, 0.92, 0.36, 1.0), Vector2(bx - bw * 0.5, by - 14.0), Vector2(bw, 14.0))
		_gantry_node.add_child(hdr_t)
		var sub_t := _make_label(upper_cp + "  •  FASTag LANE", fnt, 8, Color(0.86, 0.94, 1.0, 0.95), Vector2(bx - bw * 0.5, by - 1.0), Vector2(bw, 10.0))
		_gantry_node.add_child(sub_t)
		_gantry_status_lbl = _make_label("CLEARED ✓" if is_cleared else "SLOW DOWN", fnt, 8, Color(0.28, 0.96, 0.45, 1.0) if is_cleared else Color(1.0, 0.84, 0.30, 0.96), Vector2(bx - bw * 0.5, by + 8.0), Vector2(bw, 10.0))
		_gantry_node.add_child(_gantry_status_lbl)
	else:
		var bx := 22.0
		var by := -199.0
		var bw := 226.0
		var cp_title := upper_cp if (upper_cp.ends_with("CHECKPOST") or upper_cp.ends_with("GATE")) else (upper_cp + " CHECKPOST")
		var hdr_size := 11
		if fnt != null:
			while hdr_size > 8 and fnt.get_string_size(cp_title, HORIZONTAL_ALIGNMENT_LEFT, -1, hdr_size).x > (bw - 10.0):
				hdr_size -= 1
		var hdr_c := _make_label(cp_title, fnt, hdr_size, Color(1.0, 1.0, 1.0, 1.0), Vector2(bx - bw * 0.5, by - 14.0), Vector2(bw, 16.0))
		_gantry_node.add_child(hdr_c)
		_gantry_status_lbl = _make_label("CLEARED ✓" if is_cleared else "HIGHWAY CHECKPOST", fnt, 8, Color(0.32, 0.98, 0.48, 1.0) if is_cleared else Color(0.88, 0.96, 0.90, 0.94), Vector2(bx - bw * 0.5, by + 3.0), Vector2(bw, 13.0))
		_gantry_node.add_child(_gantry_status_lbl)

	_gantry_node.queue_redraw()

func _make_label(txt: String, fnt: Font, sz: int, col: Color, pos: Vector2, dims: Vector2) -> Label:
	var l := Label.new()
	l.text = txt
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.position = pos
	l.size = dims
	l.clip_text = true
	if fnt != null:
		l.add_theme_font_override("font", fnt)
	l.add_theme_font_size_override("font_size", sz)
	l.add_theme_color_override("font_color", col)
	l.add_theme_color_override("font_shadow_color", Color(0.0, 0.0, 0.0, 0.72))
	l.add_theme_constant_override("shadow_offset_x", 1)
	l.add_theme_constant_override("shadow_offset_y", 1)
	return l

func _draw_signal_lamps() -> void:
	if not is_toll_plaza:
		return
	var green_on := _rj_signal_green or is_cleared
	var red_col := Color(0.32, 0.10, 0.10, 0.9) if green_on else Color(1.0, 0.24, 0.18, 1.0)
	var grn_col := Color(0.22, 0.98, 0.44, 1.0) if green_on else Color(0.10, 0.30, 0.14, 0.9)
	if is_rajasthan_toll:
		# Mounted signal post + LED indicator box resting solidly on the left sandstone booth eave
		_gantry_node.draw_rect(Rect2(-75.5, -118.0, 3.0, 14.0), Color(0.20, 0.21, 0.24, 0.96))
		_gantry_node.draw_rect(Rect2(-80.0, -138.0, 12.0, 22.0), Color(0.14, 0.15, 0.18, 0.96))
		_gantry_node.draw_circle(Vector2(-74.0, -132.0), 3.2, red_col)
		_gantry_node.draw_circle(Vector2(-74.0, -122.0), 3.2, grn_col)
	else:
		# Glowing signal lamps positioned inside the NHAI booth's dark traffic-light housing
		_gantry_node.draw_circle(Vector2(-59.5, -112.0), 3.0, red_col)
		_gantry_node.draw_circle(Vector2(-59.5, -104.0), 3.0, grn_col)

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
			_gantry_status_lbl.text = "FASTag SCANNED  •  GO"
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

	# Single mechanical red-and-white boom barrier mounted directly onto the 2D motor pedestal box
	barrier_pivot = Node2D.new()
	barrier_pivot.name = "BarrierPivot"
	barrier_pivot.position = Vector2(-74.0, -39.5) if is_rajasthan_toll else Vector2(-36.5, -47.0)
	barrier_pivot.z_index = 0
	add_child(barrier_pivot)

	# Weighted counterweight tail
	var cw := Line2D.new()
	cw.points = PackedVector2Array([Vector2(-12.0, 0), Vector2(0, 0)])
	cw.width = 5.5
	cw.default_color = Color(0.24, 0.26, 0.30, 1.0)
	barrier_pivot.add_child(cw)

	# Pivot cap
	var pivot_base := ColorRect.new()
	pivot_base.size = Vector2(8.0, 10.0)
	pivot_base.position = Vector2(-4.0, -5.0)
	pivot_base.color = Color(0.20, 0.22, 0.26, 1.0)
	barrier_pivot.add_child(pivot_base)

	# Main barrier arm spanning across open roadway lane
	var arm_len := 215.0 if is_rajasthan_toll else 198.0
	var arm := Line2D.new()
	arm.name = "ArmLine"
	arm.points = PackedVector2Array([Vector2(0, 0), Vector2(arm_len, 0)])
	arm.width = 5.5
	arm.default_color = Color(0.97, 0.97, 0.97, 1.0)
	barrier_pivot.add_child(arm)

	# Alternating reflective red stripes
	var stripe_count := int(arm_len / 24.0)
	for i in range(1, stripe_count + 1):
		var stripe := Line2D.new()
		var sx: float = minf(arm_len, float(i * 24))
		stripe.points = PackedVector2Array([Vector2(sx - 11.0, 0), Vector2(sx, 0)])
		stripe.width = 5.5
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

	_lift_boom_barrier()

	var cp_id := waypoint.id if waypoint != null else "checkpoint"
	checkpoint_cleared.emit(cp_id, waypoint)

## Art that ModeArt loads in the background before the mode opens.
static func mode_art() -> Array:
	return [TEX_CHECKPOST_2D, TEX_TOLL_NHAI_2D, TEX_TOLL_RAJASTHAN_2D]
