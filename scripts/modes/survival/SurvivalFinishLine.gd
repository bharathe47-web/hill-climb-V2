class_name SurvivalFinishLine
extends Node2D

## SurvivalFinishLine: the fixed destination gate at the end of a Survival run.
##
## World placement: the node's origin is the finish line on the road surface. SurvivalController
## puts it at a FIXED world x (start x + destination meters * 100 px). Its y comes from the terrain
## generator once the flat finish pad has been built ahead of the car. It never moves after
## that: the camera follows the car and the gate scrolls into view like any other world object.
##
## Detection: FinishTrigger (Area2D, vehicle layer 2) covers the gate opening above the road.
## The finish counts when a vehicle body is inside that strip AND the chassis centre has reached
## the line. A car flying over the gate does not count. If it then lands past the gate, the
## landing is counted, so the run can't soft-lock. `finish_crossed` fires once per run.
##
## Visuals: gate pieces from assets/environment/survival/finish_line/ at their positions in
## finish_reference.png (see scenes/modes/survival/finish/SurvivalFinishLine.tscn). The Backdrop
## CanvasLayer (sky/skyline/haze/buildings/tree/ground) fades in over the regular Survival
## parallax only on the final approach.

signal finish_crossed

## Reference composition size (finish_reference.png): the backdrop is laid out in these pixels.
const REF_SIZE := Vector2(1774.0, 887.0)
## Backdrop fade: starts this far before the gate (px) and is complete at BACKDROP_FADE_END.
const BACKDROP_FADE_START := 3600.0
const BACKDROP_FADE_END := 1400.0
## Extra backdrop scale so its slow parallax drift never reveals an edge.
const BACKDROP_OVERSCAN := 1.08
const BACKDROP_PARALLAX := 0.04
## Idle animation (flags, light glow) only runs while the camera is this close (px).
const ANIMATE_RANGE := 2600.0
## A car that cleared the gate in the air counts once it is on the ground this far past the line.
const LANDED_PAST_LINE := 220.0

@onready var backdrop: CanvasLayer = $Backdrop
@onready var backdrop_root: Node2D = $Backdrop/BackdropRoot
@onready var gate: Node2D = $Gate
@onready var flag_left_pivot: Node2D = $Gate/FlagLeftPivot
@onready var flag_right_pivot: Node2D = $Gate/FlagRightPivot
@onready var sunburst: Sprite2D = $Gate/Sunburst
@onready var glow_beacon: Sprite2D = $Gate/GlowBeacon
@onready var glow_lamp_left: Sprite2D = $Gate/GlowLampLeft
@onready var glow_lamp_right: Sprite2D = $Gate/GlowLampRight
@onready var dust_left: Sprite2D = $Effects/DustBurstLeft
@onready var dust_right: Sprite2D = $Effects/DustBurstRight
@onready var sparks: Sprite2D = $Effects/Sparks
@onready var trigger: Area2D = $FinishTrigger

var vehicle: Node2D = null
var camera: Camera2D = null
## True once the gate has been placed on the finish pad for the current run.
var is_placed: bool = false
## True once the finish has been crossed in the current run (fires `finish_crossed` once).
var is_triggered: bool = false

var _bodies_inside: int = 0
var _time: float = 0.0
var _celebrating: bool = false
var _celebration_tween: Tween = null
var _sunburst_base_scale: Vector2 = Vector2.ONE
var _glow_base_scale: Vector2 = Vector2.ONE

func _ready() -> void:
	_sunburst_base_scale = sunburst.scale
	_glow_base_scale = glow_beacon.scale
	trigger.body_entered.connect(_on_body_entered)
	trigger.body_exited.connect(_on_body_exited)
	reset_for_run(global_position.x)

func setup(target_vehicle: Node2D, follow_camera: Camera2D) -> void:
	vehicle = target_vehicle
	camera = follow_camera

## Clears the previous run (effects, trigger state) and parks the gate, hidden, at `world_x`
## until the terrain reports the finish pad's surface height via place_at().
func reset_for_run(world_x: float) -> void:
	if _celebration_tween:
		_celebration_tween.kill()
		_celebration_tween = null
	_celebrating = false
	is_triggered = false
	is_placed = false
	_bodies_inside = 0
	global_position = Vector2(world_x, global_position.y)
	visible = false
	backdrop.visible = false
	backdrop_root.modulate.a = 0.0
	trigger.set_deferred("monitoring", false)
	for fx in [dust_left, dust_right, sparks]:
		fx.visible = false
		fx.modulate.a = 1.0
		fx.scale = Vector2.ONE
	sunburst.scale = _sunburst_base_scale
	sunburst.modulate.a = 0.55
	sunburst.rotation = 0.0
	glow_beacon.scale = _glow_base_scale
	_set_glow(0.5, 0.4)

## Puts the gate on the road at the fixed finish position (called once per run).
func place_at(world_x: float, surface_y: float) -> void:
	global_position = Vector2(world_x, surface_y)
	is_placed = true
	visible = true
	trigger.set_deferred("monitoring", true)

func _is_vehicle_body(body: Node) -> bool:
	return is_instance_valid(vehicle) and (body == vehicle or vehicle.is_ancestor_of(body))

func _on_body_entered(body: Node) -> void:
	if _is_vehicle_body(body):
		_bodies_inside += 1

func _on_body_exited(body: Node) -> void:
	if _is_vehicle_body(body):
		_bodies_inside = maxi(0, _bodies_inside - 1)

func _physics_process(_delta: float) -> void:
	if not is_placed or is_triggered or not is_instance_valid(vehicle):
		return
	var vx: float = vehicle.global_position.x
	if vx < global_position.x - 400.0:
		return
	if _bodies_inside > 0 and vx >= global_position.x:
		_fire()
	elif vx > global_position.x + LANDED_PAST_LINE and bool(vehicle.get("is_grounded")):
		# Cleared the gate in the air and landed on the finish pad beyond it.
		_fire()

func _fire() -> void:
	is_triggered = true
	trigger.set_deferred("monitoring", false)
	finish_crossed.emit()

func _process(delta: float) -> void:
	if not is_placed:
		return
	var cam_x: float = camera.global_position.x if is_instance_valid(camera) else global_position.x
	var dist: float = global_position.x - cam_x
	_update_backdrop(dist)
	if absf(dist) > ANIMATE_RANGE and not _celebrating:
		return
	_time += delta
	# Gentle flag flutter around the pole base.
	flag_left_pivot.rotation = sin(_time * 2.3) * 0.025
	flag_right_pivot.rotation = sin(_time * 2.3 + 1.4) * 0.025
	if _celebrating:
		var pulse: float = 0.5 + 0.5 * sin(_time * 9.0)
		_set_glow(0.75 + 0.25 * pulse, 0.65 + 0.35 * pulse)
		glow_beacon.scale = _glow_base_scale * (1.15 + 0.15 * pulse)
		sunburst.rotation += delta * 0.35
	else:
		var idle: float = 0.5 + 0.5 * sin(_time * 3.2)
		_set_glow(0.42 + 0.16 * idle, 0.32 + 0.14 * idle)

func _set_glow(beacon_a: float, lamp_a: float) -> void:
	glow_beacon.modulate.a = beacon_a
	glow_lamp_left.modulate.a = lamp_a
	glow_lamp_right.modulate.a = lamp_a

## Screen-space finish environment: covers the viewport (reference composition, bottom aligned)
## and cross-fades in during the final approach only.
func _update_backdrop(dist_to_gate: float) -> void:
	var alpha: float = 1.0 - smoothstep(BACKDROP_FADE_END, BACKDROP_FADE_START, dist_to_gate)
	if alpha <= 0.001:
		if backdrop.visible:
			backdrop.visible = false
		return
	backdrop.visible = true
	backdrop_root.modulate.a = alpha
	var vp: Vector2 = get_viewport().get_visible_rect().size
	var s: float = maxf(vp.x / REF_SIZE.x, vp.y / REF_SIZE.y) * BACKDROP_OVERSCAN
	var size: Vector2 = REF_SIZE * s
	var max_shift: float = maxf(0.0, (size.x - vp.x) * 0.5)
	var drift: float = clampf(dist_to_gate * BACKDROP_PARALLAX, -max_shift, max_shift)
	backdrop_root.scale = Vector2(s, s)
	backdrop_root.position = Vector2((vp.x - size.x) * 0.5 + drift, vp.y - size.y)

## One-shot completion sequence: lights flare, sparks burst from the beacon, dust kicks up at
## both footings. Sprite tweens only (no particle systems), so it stays light on mobile.
func play_celebration() -> void:
	if _celebrating:
		return
	_celebrating = true
	if _celebration_tween:
		_celebration_tween.kill()
	var tw := create_tween().set_parallel(true)
	_celebration_tween = tw
	tw.tween_property(sunburst, "modulate:a", 1.0, 0.35)
	tw.tween_property(sunburst, "scale", _sunburst_base_scale * 1.45, 0.6).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

	sparks.visible = true
	sparks.modulate.a = 1.0
	var sparks_scale := sparks.scale
	sparks.scale = sparks_scale * 0.3
	tw.tween_property(sparks, "scale", sparks_scale * 1.15, 0.45).set_trans(Tween.TRANS_QUART).set_ease(Tween.EASE_OUT)
	tw.tween_property(sparks, "modulate:a", 0.0, 0.5).set_delay(0.45)
	tw.tween_callback(func():
		sparks.visible = false
		sparks.scale = sparks_scale
	).set_delay(0.96)

	for dust in [dust_left, dust_right]:
		var d: Sprite2D = dust
		if d.texture == null:
			continue
		var base := d.scale
		d.visible = true
		d.modulate.a = 0.95
		d.scale = base * 0.25
		tw.tween_property(d, "scale", base * 0.8, 0.7).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT).set_delay(0.1)
		tw.tween_property(d, "modulate:a", 0.0, 0.6).set_delay(0.55)
		tw.tween_callback(func():
			d.visible = false
			d.scale = base
		).set_delay(1.2)
