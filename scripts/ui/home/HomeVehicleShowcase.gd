class_name HomeVehicleShowcase
extends Node2D

## HomeVehicleShowcase: Displays the player's selected Garage vehicle as a static,
## physics-free showcase on the home screen. It reuses the real vehicle scene from
## VehicleRegistry (so every vehicle and the Garage selection stay the single source of
## truth), strips gameplay nodes (physics, joints, audio, scripts), then adds a subtle
## engine-idle vibration and a lightweight exhaust smoke emitter at the rear pipe.
##
## This node's origin is the ground contact point under the vehicle's centre.

const VehicleRegistry = preload("res://scripts/vehicle/VehicleRegistry.gd")
const SMOKE_TEXTURE: Texture2D = preload("res://assets/vehicles/effects/exhaust_smoke_particle_01.png")

@export var vehicle_scale: float = 3.4
## When set, vehicle_scale is computed per vehicle so the whole vehicle (body, wheels, character)
## fits inside this box (used by the Garage, where vehicles of very different sizes share one stage).
@export var fit_size: Vector2 = Vector2.ZERO
## Engine idle vibration (in vehicle-local units, before scaling).
@export var vibration_amplitude: float = 0.08
@export var vibration_frequency: float = 20.0
## Slow suspension bob (in vehicle-local units, before scaling).
@export var suspension_amplitude: float = 0.16
@export var suspension_frequency: float = 1.6
## Toggle exhaust smoke particles (disabled in the Garage showroom, active on MainMenu).
@export var show_exhaust_smoke: bool = true:
	set(value):
		show_exhaust_smoke = value
		if not show_exhaust_smoke and is_instance_valid(_exhaust):
			_exhaust.emitting = false
			_exhaust.visible = false

var vehicle_id: String = ""

var _visual: Node2D = null
var _exhaust: CPUParticles2D = null
var _body_nodes: Array[Node2D] = []
var _body_base_y: Array[float] = []
var _time: float = 0.0

func _process(delta: float) -> void:
	if _body_nodes.is_empty() or not is_visible_in_tree():
		return
	_time += minf(delta, 0.1)
	var offset := sin(_time * vibration_frequency) * vibration_amplitude
	offset += sin(_time * TAU * suspension_frequency * 0.5) * suspension_amplitude
	for i in range(_body_nodes.size()):
		if is_instance_valid(_body_nodes[i]):
			_body_nodes[i].position.y = _body_base_y[i] + offset

## Rebuilds the showcase for the given vehicle id. Unknown ids fall back to the default.
func show_vehicle(id: String) -> bool:
	_clear()
	var target_id := id if VehicleRegistry.has_vehicle(id) else "blue_flame_truck"
	var inst: Node = VehicleRegistry.instantiate_vehicle(target_id)
	if inst == null:
		return false
	vehicle_id = target_id
	var root := inst as Node2D

	# Measure from the real vehicle data before stripping anything.
	var wheel_bottom := _measure_wheel_bottom(root)
	var wheel_center_x := _measure_wheel_center_x(root)
	var exhaust_pos := _measure_exhaust_position(root)
	if fit_size.x > 0.0 and fit_size.y > 0.0:
		var bounds := _measure_visual_bounds(root)
		if bounds.size.x > 0.0 and bounds.size.y > 0.0:
			vehicle_scale = minf(fit_size.x / bounds.size.x, fit_size.y / bounds.size.y)

	_strip_gameplay(root)

	_visual = Node2D.new()
	_visual.name = "VehicleVisual"
	_visual.scale = Vector2(vehicle_scale, vehicle_scale)
	_visual.position = Vector2(-wheel_center_x * vehicle_scale, -wheel_bottom * vehicle_scale)
	add_child(_visual)
	root.process_mode = Node.PROCESS_MODE_DISABLED
	_visual.add_child(root)

	# Chassis-side nodes vibrate; wheels (and strut lines) stay planted on the ground.
	for child in root.get_children():
		if child is Node2D and not _is_planted(child):
			_body_nodes.append(child)
			_body_base_y.append(child.position.y)

	if show_exhaust_smoke:
		_create_exhaust((exhaust_pos - Vector2(wheel_center_x, 0.0)) * vehicle_scale
				+ Vector2(0.0, -wheel_bottom * vehicle_scale))
	return true

func _clear() -> void:
	_body_nodes.clear()
	_body_base_y.clear()
	_time = 0.0
	if is_instance_valid(_visual):
		remove_child(_visual)
		_visual.queue_free()
	_visual = null
	if is_instance_valid(_exhaust):
		remove_child(_exhaust)
		_exhaust.queue_free()
	_exhaust = null

func _is_planted(node: Node) -> bool:
	var n := String(node.name)
	return n.ends_with("Wheel") or n.contains("Strut") or n.contains("Shock")

func _measure_wheel_bottom(root: Node2D) -> float:
	var bottom := -INF
	for wheel_name in ["RearWheel", "FrontWheel"]:
		var wheel := root.get_node_or_null(wheel_name) as Node2D
		if wheel == null:
			continue
		var radius := 16.0
		for c in wheel.get_children():
			if c is CollisionShape2D and c.shape is CircleShape2D:
				radius = (c.shape as CircleShape2D).radius
		bottom = maxf(bottom, wheel.position.y + radius)
	return bottom if bottom > -INF else 40.0

func _measure_wheel_center_x(root: Node2D) -> float:
	var rear := root.get_node_or_null("RearWheel") as Node2D
	var front := root.get_node_or_null("FrontWheel") as Node2D
	if rear and front:
		return (rear.position.x + front.position.x) * 0.5
	return 0.0

## Approximate drawn extent of the vehicle (body art, character, wheels) in vehicle-local units.
func _measure_visual_bounds(root: Node2D) -> Rect2:
	var r := Rect2()
	var has := false
	var body := root.get_node_or_null("BodySprite") as Sprite2D
	if body and body.texture:
		var br := _sprite_rect(body, body.transform)
		r = br
		has = true
		var rig := body.get_node_or_null("DriverRig")
		if rig:
			var ch := rig.find_child("Character", true, false) as Sprite2D
			if ch and ch.texture:
				var xf: Transform2D = body.transform * (rig as Node2D).transform
				if ch.get_parent() != rig:
					xf = xf * (ch.get_parent() as Node2D).transform
				r = r.merge(_sprite_rect(ch, xf * ch.transform))
	for wheel_name in ["RearWheel", "FrontWheel"]:
		var wheel := root.get_node_or_null(wheel_name) as Node2D
		if wheel == null:
			continue
		var radius := 16.0
		for c in wheel.get_children():
			if c is CollisionShape2D and c.shape is CircleShape2D:
				radius = (c.shape as CircleShape2D).radius
		var wr := Rect2(wheel.position - Vector2(radius, radius), Vector2(radius, radius) * 2.0)
		r = r.merge(wr) if has else wr
		has = true
	return r

func _sprite_rect(sprite: Sprite2D, xf: Transform2D) -> Rect2:
	var local := sprite.get_rect()
	var pts := [xf * local.position, xf * Vector2(local.end.x, local.position.y),
			xf * local.end, xf * Vector2(local.position.x, local.end.y)]
	var out := Rect2(pts[0], Vector2.ZERO)
	for p in pts:
		out = out.expand(p)
	return out

func _measure_exhaust_position(root: Node2D) -> Vector2:
	var particles := root.get_node_or_null("ExhaustParticles") as Node2D
	if particles:
		return particles.position
	var pipe := root.get_node_or_null("ExhaustPipe") as Node2D
	if pipe:
		return pipe.position + Vector2(-8.0, 0.0)
	return Vector2(-58.0, 6.0)

## Removes everything that would make the vehicle behave like a gameplay object.
func _strip_gameplay(root: Node) -> void:
	root.set_script(null)
	var doomed: Array[Node] = []
	_collect_gameplay_nodes(root, doomed)
	for n in doomed:
		if is_instance_valid(n):
			n.get_parent().remove_child(n)
			n.free()
	_freeze_bodies(root)
	_flatten_z(root)

## Vehicle scenes use z_index (e.g. motorcycle bodies are z 1 so they draw over their wheels). A z
## above 0 would lift the showcase over UI drawn later in the same canvas (menus, dialogs), so the
## draw order is converted to plain tree order: children are stably sorted by z, then z is reset.
func _flatten_z(node: Node) -> void:
	var items: Array = []
	var i := 0
	for child in node.get_children():
		var z := (child as CanvasItem).z_index if child is CanvasItem else 0
		items.append([z, i, child])
		i += 1
	items.sort_custom(func(a, b): return a[0] < b[0] or (a[0] == b[0] and a[1] < b[1]))
	for k in items.size():
		var child: Node = items[k][2]
		node.move_child(child, k)
		if child is CanvasItem:
			(child as CanvasItem).z_index = 0
			(child as CanvasItem).z_as_relative = true
		_flatten_z(child)

func _collect_gameplay_nodes(node: Node, out: Array[Node]) -> void:
	for child in node.get_children():
		if child is AudioStreamPlayer2D or child is CPUParticles2D or child is GPUParticles2D \
				or child is Area2D or child is Joint2D or child is CollisionShape2D:
			out.append(child)
		else:
			_collect_gameplay_nodes(child, out)

func _freeze_bodies(node: Node) -> void:
	if node is RigidBody2D:
		node.freeze = true
		node.freeze_mode = RigidBody2D.FREEZE_MODE_STATIC
	for child in node.get_children():
		_freeze_bodies(child)

func _create_exhaust(pos: Vector2) -> void:
	_exhaust = CPUParticles2D.new()
	_exhaust.name = "ExhaustSmoke"
	_exhaust.position = pos
	_exhaust.texture = SMOKE_TEXTURE
	_exhaust.amount = 14
	_exhaust.lifetime = 1.1
	_exhaust.local_coords = true
	_exhaust.emitting = true
	_exhaust.direction = Vector2(-1.0, -0.22)
	_exhaust.spread = 10.0
	_exhaust.initial_velocity_min = 22.0
	_exhaust.initial_velocity_max = 44.0
	_exhaust.gravity = Vector2(0.0, -18.0)
	_exhaust.damping_min = 8.0
	_exhaust.damping_max = 16.0
	_exhaust.scale_amount_min = 0.08
	_exhaust.scale_amount_max = 0.14
	var scale_curve := Curve.new()
	scale_curve.add_point(Vector2(0.0, 0.5))
	scale_curve.add_point(Vector2(1.0, 1.5))
	_exhaust.scale_amount_curve = scale_curve
	var ramp := Gradient.new()
	ramp.set_color(0, Color(0.95, 0.95, 0.92, 0.75))
	ramp.set_color(1, Color(0.92, 0.92, 0.9, 0.0))
	_exhaust.color_ramp = ramp
	add_child(_exhaust)
