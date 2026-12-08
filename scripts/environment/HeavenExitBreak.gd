class_name HeavenExitBreak
extends Node2D

## HeavenExitBreak: Angel-with-sword encounter at each Heaven->Normal exit (600m + 1000*k).
## Handles the 3 visual beats:
## 1) Approach: angel materializes ahead above the break edge and raises a golden sword.
## 2) Strike: angel cleaves downward with a golden slash arc & spark burst.
## 3) Break: the marble road span fractures into tumbling debris slabs falling beside the car.

signal approach_entered(lip_world_pos: Vector2, cycle_idx: int)
signal break_triggered(lip_world_pos: Vector2, cycle_idx: int, drop_height: float)

const TEX_MARBLE_DECK: Texture2D = preload("res://assets/environments/heaven/architecture/heaven_marble_deck_inlaid.png")
const TEX_ANGEL: Texture2D = preload("res://assets/environments/heaven/decorations/heaven_angel_statue.png")
const TEX_GLOW: Texture2D = preload("res://assets/environments/portals/portal_glow_soft.png")
const TEX_SPARK: Texture2D = preload("res://assets/environments/heaven/vfx/particles/spark_01.png")

const FRAGMENT_COUNT: int = 5
const FRAGMENT_UV_SPAN_X: float = 180.0
const FRAGMENT_TEX_HEIGHT: float = 80.0
const DEBRIS_GRAVITY: float = 980.0
const HIT_STOP_DURATION_SEC: float = 0.065
const HIT_STOP_TIME_SCALE: float = 0.08

@export var cycle_index: int = 0
@export var break_gap_px: float = 300.0
@export var drop_height_px: float = 720.0

var has_approached: bool = false
var has_struck: bool = false

var _debris_active: bool = false
var _debris_elapsed: float = 0.0
var _hit_stop_active: bool = false
var _fragments: Array[Dictionary] = []

@onready var approach_trigger: Area2D = $ApproachTrigger
@onready var strike_trigger: Area2D = $StrikeTrigger
@onready var angel_rig: Node2D = $AngelRig
@onready var angel_halo: Sprite2D = $AngelRig/AngelHalo
@onready var sword_pivot: Node2D = $AngelRig/SwordPivot
@onready var slash_arc: Line2D = $SlashArc
@onready var impact_flash: Sprite2D = get_node_or_null("ImpactFlash")
@onready var impact_sparks: CPUParticles2D = $ImpactSparks
@onready var fragments_root: Node2D = $FragmentsRoot

func _ready() -> void:
	set_process(false)
	_build_fragments()
	if is_instance_valid(angel_rig):
		angel_rig.visible = false
		angel_rig.modulate.a = 0.0
	if is_instance_valid(slash_arc):
		slash_arc.visible = false
	if is_instance_valid(impact_flash):
		impact_flash.visible = false
	if is_instance_valid(approach_trigger) and not approach_trigger.body_entered.is_connected(_on_approach_body_entered):
		approach_trigger.body_entered.connect(_on_approach_body_entered)
	if is_instance_valid(strike_trigger) and not strike_trigger.body_entered.is_connected(_on_strike_body_entered):
		strike_trigger.body_entered.connect(_on_strike_body_entered)

func _exit_tree() -> void:
	if _hit_stop_active:
		_hit_stop_active = false
		Engine.time_scale = 1.0

func _build_fragments() -> void:
	if not is_instance_valid(fragments_root):
		return
	for ch in fragments_root.get_children():
		ch.queue_free()
	_fragments.clear()

	var piece_w: float = break_gap_px / float(FRAGMENT_COUNT)
	var piece_h: float = 68.0
	var rng := RandomNumberGenerator.new()
	rng.seed = 60013 + cycle_index * 97

	for i in range(FRAGMENT_COUNT):
		var frac := Node2D.new()
		frac.name = "MarbleFragment_%d" % i
		var cx: float = (float(i) + 0.5) * piece_w
		frac.position = Vector2(cx, piece_h * 0.5)

		# Irregular fractured stone shard silhouette + wide marble deck UV sampling
		# so inlay patterns and gold edging read clearly instead of flat colored slivers.
		var hw: float = piece_w * 0.54
		var hh: float = piece_h * 0.5
		var top_mid_x: float = rng.randf_range(-hw * 0.25, hw * 0.25)
		var top_mid_y: float = -hh + rng.randf_range(-2.5, 3.0)
		var tl := Vector2(-hw + rng.randf_range(-3.0, 4.0), -hh + rng.randf_range(-2.0, 2.5))
		var tr := Vector2(hw + rng.randf_range(-4.0, 3.0), -hh + rng.randf_range(-2.0, 2.5))
		var tm := Vector2(top_mid_x, top_mid_y)
		var r_mid := Vector2(hw + rng.randf_range(-11.0, 9.0), rng.randf_range(-hh * 0.25, hh * 0.35))
		var br := Vector2(hw * rng.randf_range(0.62, 0.94), hh + rng.randf_range(-10.0, 6.0))
		var b_mid := Vector2(rng.randf_range(-hw * 0.3, hw * 0.3), hh + rng.randf_range(-14.0, 7.0))
		var bl := Vector2(-hw * rng.randf_range(0.62, 0.94), hh + rng.randf_range(-10.0, 6.0))
		var l_mid := Vector2(-hw + rng.randf_range(-9.0, 11.0), rng.randf_range(-hh * 0.25, hh * 0.35))

		var shard_pts := PackedVector2Array([tl, tm, tr, r_mid, br, b_mid, bl, l_mid])
		var u_start: float = float(i) * 260.0
		var shard_uv := PackedVector2Array()
		for pt in shard_pts:
			var u_norm: float = clampf((pt.x + hw * 1.15) / maxf(1.0, hw * 2.3), 0.0, 1.0)
			var v_norm: float = clampf((pt.y + hh + 3.0) / maxf(1.0, piece_h + 12.0), 0.0, 1.0)
			shard_uv.append(Vector2(u_start + u_norm * FRAGMENT_UV_SPAN_X, v_norm * FRAGMENT_TEX_HEIGHT))

		var poly := Polygon2D.new()
		poly.polygon = shard_pts
		poly.uv = shard_uv
		poly.texture = TEX_MARBLE_DECK
		poly.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
		frac.add_child(poly)

		# Fractured gold inlay rim hugging the top marble edge of each shard
		var top_edge := PackedVector2Array([tl, tm, tr])
		var gold_rim := Line2D.new()
		gold_rim.points = top_edge
		gold_rim.width = 10.5
		gold_rim.default_color = Color(0.95, 0.85, 0.45, 0.92)
		gold_rim.begin_cap_mode = Line2D.LINE_CAP_ROUND
		gold_rim.end_cap_mode = Line2D.LINE_CAP_ROUND
		gold_rim.joint_mode = Line2D.LINE_JOINT_ROUND
		frac.add_child(gold_rim)

		var hl_edge := PackedVector2Array([tl + Vector2(0, -2.5), tm + Vector2(0, -2.5), tr + Vector2(0, -2.5)])
		var gold_hl := Line2D.new()
		gold_hl.points = hl_edge
		gold_hl.width = 3.5
		gold_hl.default_color = Color(1.0, 0.97, 0.72, 0.96)
		gold_hl.begin_cap_mode = Line2D.LINE_CAP_ROUND
		gold_hl.end_cap_mode = Line2D.LINE_CAP_ROUND
		gold_hl.joint_mode = Line2D.LINE_JOINT_ROUND
		frac.add_child(gold_hl)

		fragments_root.add_child(frac)
		# Scatter fragments forward/outward beside the falling vehicle so they frame the whole drop cleanly
		var spread_k: float = float(i) / float(maxi(1, FRAGMENT_COUNT - 1))
		_fragments.append({
			"node": frac,
			"base_pos": frac.position,
			"vel": Vector2(lerpf(190.0, 540.0, spread_k) + rng.randf_range(-35.0, 45.0), rng.randf_range(-85.0, 65.0)),
			"ang_vel": rng.randf_range(-4.5, 4.5),
			"delay": float(i) * 0.015,
		})

func _is_vehicle_body(body: Node) -> bool:
	if not is_instance_valid(body):
		return false
	if body is VehicleController:
		return true
	return body.get_parent() is VehicleController

func _on_approach_body_entered(body: Node) -> void:
	if has_approached or not _is_vehicle_body(body):
		return
	trigger_approach()

func _on_strike_body_entered(body: Node) -> void:
	if has_struck or not _is_vehicle_body(body):
		return
	trigger_strike()

## Visual Stage 1: Angel materializes above the road ahead and raises the golden sword high.
func trigger_approach() -> void:
	if has_approached:
		return
	has_approached = true
	approach_entered.emit(global_position, cycle_index)

	if is_instance_valid(angel_rig):
		angel_rig.visible = true
		angel_rig.position = Vector2(20.0, -235.0)
		angel_rig.modulate.a = 0.0
		var tw := create_tween()
		tw.set_parallel(true)
		tw.tween_property(angel_rig, "modulate:a", 1.0, 0.18).set_trans(Tween.TRANS_SINE)
		tw.tween_property(angel_rig, "position", Vector2(10.0, -175.0), 0.32).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	if is_instance_valid(sword_pivot):
		sword_pivot.rotation = 0.35
		var tw_sw := create_tween()
		tw_sw.tween_property(sword_pivot, "rotation", -0.25, 0.32).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	if is_instance_valid(angel_halo):
		var tw_h := create_tween()
		tw_h.tween_property(angel_halo, "scale", Vector2(1.05, 1.05), 0.32).from(Vector2(0.55, 0.55))

## Visual Stage 2 & 3: Angel swings down, road shatters, and fragments fall alongside the vehicle.
func trigger_strike() -> void:
	if has_struck:
		return
	if not has_approached:
		trigger_approach()
	has_struck = true
	break_triggered.emit(global_position, cycle_index, drop_height_px)

	if is_instance_valid(sword_pivot):
		var tw_cut := create_tween()
		tw_cut.tween_property(sword_pivot, "rotation", -2.55, 0.13).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_IN)

	# Fire brightness flash + brief hit-stop at exact blade-contact beat (~0.06s into cleave)
	if is_inside_tree():
		get_tree().create_timer(0.055, true, false, true).timeout.connect(_trigger_strike_impact_beat, CONNECT_ONE_SHOT)

	if is_instance_valid(slash_arc):
		slash_arc.visible = true
		slash_arc.modulate.a = 0.95
		var tw_arc := create_tween()
		tw_arc.tween_property(slash_arc, "scale", Vector2(1.25, 1.25), 0.24).from(Vector2(0.75, 0.75))
		tw_arc.parallel().tween_property(slash_arc, "modulate:a", 0.0, 0.28).set_trans(Tween.TRANS_QUAD)
		tw_arc.tween_callback(func():
			if is_instance_valid(slash_arc):
				slash_arc.visible = false
		)

	if is_instance_valid(impact_sparks):
		impact_sparks.restart()
		impact_sparks.emitting = true

	if is_instance_valid(angel_rig):
		var tw_fade := create_tween()
		tw_fade.tween_interval(0.55)
		tw_fade.tween_property(angel_rig, "position:y", -225.0, 0.45).set_trans(Tween.TRANS_SINE)
		tw_fade.parallel().tween_property(angel_rig, "modulate:a", 0.0, 0.45)

	_debris_active = true
	_debris_elapsed = 0.0
	set_process(true)

func _trigger_strike_impact_beat() -> void:
	if not is_inside_tree() or is_queued_for_deletion():
		return
	if is_instance_valid(impact_flash):
		impact_flash.visible = true
		impact_flash.scale = Vector2(0.45, 0.35)
		impact_flash.modulate = Color(1.0, 0.98, 0.86, 0.96)
		var tw_flash := create_tween()
		tw_flash.set_ignore_time_scale(true)
		tw_flash.set_parallel(true)
		tw_flash.tween_property(impact_flash, "scale", Vector2(1.75, 1.25), 0.11).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
		tw_flash.tween_property(impact_flash, "modulate:a", 0.0, 0.13).set_trans(Tween.TRANS_QUAD)
		tw_flash.chain().tween_callback(func():
			if is_instance_valid(impact_flash):
				impact_flash.visible = false
		)
	_hit_stop_active = true
	Engine.time_scale = HIT_STOP_TIME_SCALE
	get_tree().create_timer(HIT_STOP_DURATION_SEC, true, false, true).timeout.connect(func():
		if _hit_stop_active:
			_hit_stop_active = false
			Engine.time_scale = 1.0
	, CONNECT_ONE_SHOT)

func _process(delta: float) -> void:
	if not _debris_active:
		set_process(false)
		return
	_debris_elapsed += delta
	for f in _fragments:
		var node: Node2D = f["node"] as Node2D
		if not is_instance_valid(node):
			continue
		var d_delay: float = float(f["delay"])
		if _debris_elapsed < d_delay:
			continue
		var vel: Vector2 = f["vel"]
		vel.y += DEBRIS_GRAVITY * delta
		f["vel"] = vel
		node.position += vel * delta
		node.rotation += float(f["ang_vel"]) * delta
		if _debris_elapsed > 1.35:
			node.modulate.a = clampf(1.0 - (_debris_elapsed - 1.35) / 0.45, 0.0, 1.0)

	if _debris_elapsed >= 1.85:
		_debris_active = false
		set_process(false)
		if is_instance_valid(fragments_root):
			fragments_root.visible = false
