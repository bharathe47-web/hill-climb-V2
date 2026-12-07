class_name HeavenGuardian
extends StaticBody2D

## HeavenGuardian: Solid edge barrier & progressive reverse-taper zone at the back edge
## of each Heaven landing viaduct. Prevents reversing off the sky-launch gap while
## allowing forward flight launches overhead unobstructed.

const TAPER_DISTANCE_PX: float = 500.0
const BARRIER_STOP_OFFSET_X: float = 105.0

@export var cycle_index: int = 0

@onready var taper_zone: Area2D = $TaperZone

var _active_vehicle: VehicleController = null
var _overlapping_bodies: Dictionary = {}

func _ready() -> void:
	set_physics_process(false)
	if is_instance_valid(taper_zone):
		taper_zone.body_entered.connect(_on_taper_body_entered)
		taper_zone.body_exited.connect(_on_taper_body_exited)

func _exit_tree() -> void:
	if is_instance_valid(_active_vehicle):
		_active_vehicle.edge_guard_reverse_scale = 1.0
	_active_vehicle = null
	_overlapping_bodies.clear()

func _resolve_vehicle(body: Node) -> VehicleController:
	if body is VehicleController:
		return body as VehicleController
	if body and body.get_parent() is VehicleController:
		return body.get_parent() as VehicleController
	return null

func _on_taper_body_entered(body: Node) -> void:
	var veh := _resolve_vehicle(body)
	if not is_instance_valid(veh):
		return
	_overlapping_bodies[body] = true
	_active_vehicle = veh
	set_physics_process(true)

func _on_taper_body_exited(body: Node) -> void:
	if _overlapping_bodies.has(body):
		_overlapping_bodies.erase(body)
	if _overlapping_bodies.is_empty():
		if is_instance_valid(_active_vehicle):
			_active_vehicle.edge_guard_reverse_scale = 1.0
		_active_vehicle = null
		set_physics_process(false)

func _physics_process(delta: float) -> void:
	if not is_instance_valid(_active_vehicle):
		_overlapping_bodies.clear()
		set_physics_process(false)
		return

	var veh := _active_vehicle
	var is_trying_forward := Input.get_axis("brake_reverse", "accelerate") > 0.05
	var is_moving_backward := veh.linear_velocity.x < -4.0 or Input.get_action_strength("brake_reverse") > 0.05

	# Forward driving must stay 100% unthrottled at all times.
	if is_trying_forward or (not is_moving_backward and veh.linear_velocity.x > 8.0):
		veh.edge_guard_reverse_scale = 1.0
		return

	var stop_x := global_position.x + BARRIER_STOP_OFFSET_X
	var dist_to_barrier := maxf(0.0, veh.global_position.x - stop_x)
	var ratio := clampf(dist_to_barrier / TAPER_DISTANCE_PX, 0.0, 1.0)
	veh.edge_guard_reverse_scale = lerpf(veh.edge_guard_reverse_scale, ratio, clampf(delta * 10.0, 0.0, 1.0))

	# Gently bleed excess backward velocity only in the inner approach so the car glides all the
	# way to the monument and settles softly against it without rebounding or stalling early.
	if ratio < 0.55 and veh.linear_velocity.x < -10.0:
		var cushion := (1.0 - ratio / 0.55) * clampf(delta * 4.2, 0.0, 1.0)
		veh.linear_velocity.x = lerpf(veh.linear_velocity.x, 0.0, cushion)
		if is_instance_valid(veh.rear_wheel) and veh.rear_wheel.angular_velocity < 0.0:
			veh.rear_wheel.angular_velocity = lerpf(veh.rear_wheel.angular_velocity, 0.0, cushion)
		if is_instance_valid(veh.front_wheel) and veh.front_wheel.angular_velocity < 0.0:
			veh.front_wheel.angular_velocity = lerpf(veh.front_wheel.angular_velocity, 0.0, cushion)
