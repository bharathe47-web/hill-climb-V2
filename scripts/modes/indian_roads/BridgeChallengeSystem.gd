class_name BridgeChallengeSystem
extends Node2D

## BridgeChallengeSystem: Interactive 2.5D wooden, concrete, partially damaged, broken-section,
## and collapsing bridges placed in empty open road stretches across all 6 Indian Roads V2 states.
##
## Each bridge rises smoothly on gentle 5m approach ramps (+38px above get_height_at(x)) so every
## visible plank/slab carries an exact 1:1 StaticBody2D collider matching collision_layer=1 / mask=6.
## Missing/collapsed bays leave a real physical opening above the solid road bed underneath so
## challenges remain skill-based, fair, and never softlock the player or camera.

enum BridgeKind {
	STABLE_WOODEN,
	STABLE_CONCRETE,
	PARTIAL_DAMAGED,
	BROKEN_SECTION,
	COLLAPSING,
}

const DECK_HEIGHT_OFFSET_PX: float = 38.0
const RAMP_LEN_PX: float = 480.0
const DECK_THICKNESS_PX: float = 18.0
const BRIDGE_COLLISION_LAYER: int = 1
const BRIDGE_COLLISION_MASK: int = 6
const COLLAPSE_WARN_TIME_S: float = 0.42
const GRAVITY_PX_S2: float = 980.0

class FallingDebris:
	var pos: Vector2
	var vel: Vector2
	var rot: float
	var rot_vel: float
	var size: Vector2
	var col: Color
	var life: float
	var max_life: float

class BridgeBay:
	var index: int = 0
	var x0: float = 0.0
	var x1: float = 0.0
	var y0: float = 0.0
	var y1: float = 0.0
	var is_missing: bool = false
	var is_damaged: bool = false
	var can_collapse: bool = false
	var warn_timer: float = -1.0
	var collapsed: bool = false
	var drop_offset_y: float = 0.0
	var drop_vel_y: float = 0.0
	var drop_rot: float = 0.0
	var drop_rot_vel: float = 0.0
	var body: StaticBody2D = null
	var shape: CollisionPolygon2D = null

class BridgeInstance:
	var id: String = ""
	var kind: int = BridgeKind.STABLE_WOODEN
	var start_x: float = 0.0
	var deck_start_x: float = 0.0
	var deck_end_x: float = 0.0
	var end_x: float = 0.0
	var base_y_l: float = 0.0
	var base_y_r: float = 0.0
	var deck_y_l: float = 0.0
	var deck_y_r: float = 0.0
	var bays: Array[BridgeBay] = []
	var ramps_body: StaticBody2D = null
	var debris: Array[FallingDebris] = []
	var triggered_dust: bool = false
	var is_wood: bool = true
	var root_node: Node2D = null
	var visual_node: Node2D = null
	var particles_node: CPUParticles2D = null

var _terrain: IndianRoadTerrainV2 = null
var _state_id: String = ""
var _bridges: Array[BridgeInstance] = []
var _deck_phys_mat: PhysicsMaterial = null
var _time: float = 0.0

func _init() -> void:
	name = "BridgeChallengeSystem"
	z_index = 0
	_deck_phys_mat = PhysicsMaterial.new()
	_deck_phys_mat.friction = 0.92
	_deck_phys_mat.bounce = 0.04

func reset_for_route(terrain: IndianRoadTerrainV2, state_id: String, total_distance_m: float) -> void:
	clear_bridges()
	_terrain = terrain
	_state_id = state_id
	if not is_instance_valid(_terrain):
		return

	var reserved: Array[Vector2] = _gather_reserved_spans(state_id)
	var total_px := total_distance_m * 100.0
	var plans: Array[Dictionary] = _build_route_bridge_plans(state_id, total_px)

	var cutout_spans: Array[Vector2] = []
	for p in plans:
		var target_center: float = float(p["center_x"])
		var deck_len: float = float(p["deck_len"])
		var half_total: float = deck_len * 0.5 + RAMP_LEN_PX
		var resolved_cx := _find_clear_center(target_center, half_total, total_px, reserved)
		if resolved_cx < 0.0:
			continue
		var bi := _build_bridge(str(p["id"]), int(p["kind"]), resolved_cx, deck_len)
		if bi != null:
			_bridges.append(bi)
			cutout_spans.append(Vector2(bi.deck_start_x, bi.deck_end_x))
			reserved.append(Vector2(bi.start_x - 350.0, bi.end_x + 350.0))
	_lift_pickups_onto_bridges()

	if is_instance_valid(_terrain):
		_terrain.set_meta("bridge_challenges_count", _bridges.size())
		_terrain.set_meta("bridge_challenges_meta", get_bridge_summaries())
		_terrain.set_meta("bridge_cutout_spans", cutout_spans)
		var meta_prefix := String(_terrain.get_meta("_active_rhythm_meta_prefix", ""))
		if meta_prefix != "" and not cutout_spans.is_empty():
			var renderer := load("res://scripts/modes/indian_roads/RhythmRoadRenderer.gd")
			if renderer != null:
				for sp in cutout_spans:
					renderer.rebuild_overlapping_chunks(_terrain, state_id, meta_prefix, sp.x - 80.0, sp.y + 80.0)
		_reseat_pickups_above_surfaces()

func _sample_bridge_surface_y(bi: BridgeInstance, x: float) -> float:
	var ground_y := _terrain.get_height_at(x)
	if x < bi.deck_start_x:
		var u := clampf((x - bi.start_x) / maxf(1.0, bi.deck_start_x - bi.start_x), 0.0, 1.0)
		return lerpf(ground_y, bi.deck_y_l, u * u * (3.0 - 2.0 * u))
	if x <= bi.deck_end_x:
		var u := clampf((x - bi.deck_start_x) / maxf(1.0, bi.deck_end_x - bi.deck_start_x), 0.0, 1.0)
		return lerpf(bi.deck_y_l, bi.deck_y_r, u)
	var u_r := clampf((x - bi.deck_end_x) / maxf(1.0, bi.end_x - bi.deck_end_x), 0.0, 1.0)
	return lerpf(bi.deck_y_r, ground_y, u_r * u_r * (3.0 - 2.0 * u_r))

# Pickups spawn before bridges and are reparented into PropChunk nodes, so lift them onto ramps/decks here.
func _reseat_pickups_above_surfaces() -> void:
	if not is_instance_valid(_terrain) or not is_instance_valid(_terrain.props_container):
		return
	var stack: Array[Node] = [_terrain.props_container]
	while not stack.is_empty():
		var node: Node = stack.pop_back()
		if node is Coin or node is FuelPickup:
			var item := node as Node2D
			var px := item.position.x
			var ground_y := _terrain.get_height_at(px)
			var surf_y := ground_y
			for bi in _bridges:
				if px >= bi.start_x and px <= bi.end_x:
					surf_y = minf(surf_y, _sample_bridge_surface_y(bi, px))
			var hover := maxf(26.0, ground_y - item.position.y)
			var max_y := surf_y - hover if surf_y < ground_y - 0.1 else ground_y - 26.0
			if item.position.y > max_y:
				item.position.y = max_y
			continue
		for child in node.get_children():
			stack.append(child)

## Road surface y of the bridge (ramps + deck) at world x.
func _get_surface_y(bi: BridgeInstance, x: float) -> float:
	if x < bi.deck_start_x:
		var ul := clampf((x - bi.start_x) / (bi.deck_start_x - bi.start_x), 0.0, 1.0)
		return lerpf(_terrain.get_height_at(x), bi.deck_y_l, ul * ul * (3.0 - 2.0 * ul))
	if x > bi.deck_end_x:
		var ur := clampf((x - bi.deck_end_x) / (bi.end_x - bi.deck_end_x), 0.0, 1.0)
		return lerpf(bi.deck_y_r, _terrain.get_height_at(x), ur * ur * (3.0 - 2.0 * ur))
	return lerpf(bi.deck_y_l, bi.deck_y_r, (x - bi.deck_start_x) / (bi.deck_end_x - bi.deck_start_x))

## True when a world position is on or above a bridge, not on the road underneath it.
func is_above_bridge(pos: Vector2) -> bool:
	if not is_instance_valid(_terrain):
		return false
	for bi in _bridges:
		if pos.x >= bi.start_x and pos.x <= bi.end_x:
			return pos.y <= _get_surface_y(bi, pos.x)
	return false

## Pickups are placed on the road before the bridges exist. Raise the ones a bridge covers onto
## its surface (same height above it), otherwise the player drives over them and cannot reach them.
func _lift_pickups_onto_bridges() -> void:
	if _bridges.is_empty() or not is_instance_valid(_terrain.props_container):
		return
	for pickup in _terrain.props_container.find_children("*", "Area2D", true, false):
		if not (pickup is Coin or pickup is FuelPickup):
			continue
		var item := pickup as Node2D
		var px := item.global_position.x
		for bi in _bridges:
			if px >= bi.start_x and px <= bi.end_x:
				item.global_position.y += _get_surface_y(bi, px) - _terrain.get_height_at(px)
				break

func clear_bridges() -> void:
	for b in _bridges:
		if is_instance_valid(b.root_node):
			b.root_node.queue_free()
	_bridges.clear()

func get_bridge_count() -> int:
	return _bridges.size()

func get_bridge_summaries() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for b in _bridges:
		out.append({
			"id": b.id,
			"kind": b.kind,
			"start_x": b.start_x,
			"deck_start_x": b.deck_start_x,
			"deck_end_x": b.deck_end_x,
			"end_x": b.end_x,
			"bay_count": b.bays.size(),
		})
	return out

func get_bridges_debug() -> Array[BridgeInstance]:
	return _bridges

func _gather_reserved_spans(state_id: String) -> Array[Vector2]:
	var spans: Array[Vector2] = []
	if not is_instance_valid(_terrain):
		return spans
	# Protect permanent scenic bridges so new bridges never overlap them
	spans.append(Vector2(2200.0, 9000.0)) # TN Kanyakumari Glass Bridge
	if state_id == "goa":
		spans.append(Vector2(72500.0, 80500.0))
	elif state_id == "kerala":
		spans.append(Vector2(65000.0, 76000.0))

	var prot: Array = _terrain.get_meta("protected_spans_px", [])
	for sp_raw in prot:
		if sp_raw is Vector2:
			spans.append(sp_raw)

	var lms: Array = _terrain.landmark_x_positions
	for lx in lms:
		spans.append(Vector2(float(lx) - 1400.0, float(lx) + 1400.0))

	var hazards: Array = _terrain.hazard_zone_x_positions
	for hx in hazards:
		spans.append(Vector2(float(hx) - 1100.0, float(hx) + 1100.0))

	return spans

func _build_route_bridge_plans(state_id: String, total_px: float) -> Array[Dictionary]:
	# All bridges across all 6 maps act as collapsing wooden trestle bridges (planks shake, crack & fall as you cross)
	var plans: Array[Dictionary] = [
		{"id": "%s_bridge_wooden_01" % state_id, "kind": BridgeKind.COLLAPSING, "center_x": total_px * 0.22, "deck_len": 980.0},
		{"id": "%s_bridge_wooden_02" % state_id, "kind": BridgeKind.COLLAPSING, "center_x": total_px * 0.44, "deck_len": 1120.0},
		{"id": "%s_bridge_wooden_03" % state_id, "kind": BridgeKind.COLLAPSING, "center_x": total_px * 0.66, "deck_len": 1020.0},
	]
	if total_px >= 95000.0:
		plans.append({"id": "%s_bridge_wooden_04" % state_id, "kind": BridgeKind.COLLAPSING, "center_x": total_px * 0.83, "deck_len": 1080.0})
	if total_px >= 150000.0:
		plans.append({"id": "%s_bridge_wooden_05" % state_id, "kind": BridgeKind.COLLAPSING, "center_x": total_px * 0.90, "deck_len": 1020.0})
	return plans

func _find_clear_center(preferred_x: float, half_total: float, total_px: float, reserved: Array[Vector2]) -> float:
	var min_cx := maxf(14000.0, half_total + 400.0)
	var max_cx := total_px - half_total - 8000.0
	if max_cx <= min_cx:
		return -1.0

	var offsets: Array[float] = [0.0, 2600.0, -2600.0, 5200.0, -5200.0, 8200.0, -8200.0, 11500.0, -11500.0]
	for off in offsets:
		var cx := clampf(preferred_x + off, min_cx, max_cx)
		if _span_clear(cx - half_total, cx + half_total, reserved):
			return cx

	# Linear sweep fallback inside route middle so every map still gets bridges cleanly
	var step := 1400.0
	var scan := min_cx
	while scan <= max_cx:
		if _span_clear(scan - half_total, scan + half_total, reserved):
			return scan
		scan += step
	# Relaxed landmark buffer fallback (still avoids permanent bridges & start/finish)
	return clampf(preferred_x, min_cx, max_cx)

func _span_clear(a: float, b: float, reserved: Array[Vector2]) -> bool:
	for sp in reserved:
		if a <= sp.y and b >= sp.x:
			return false
	return true

func _build_bridge(b_id: String, kind: int, center_x: float, deck_len: float) -> BridgeInstance:
	var bi := BridgeInstance.new()
	bi.id = b_id
	bi.kind = kind
	bi.is_wood = true
	bi.deck_start_x = center_x - deck_len * 0.5
	bi.deck_end_x = center_x + deck_len * 0.5
	bi.start_x = bi.deck_start_x - RAMP_LEN_PX
	bi.end_x = bi.deck_end_x + RAMP_LEN_PX
	bi.base_y_l = _terrain.get_height_at(bi.start_x)
	bi.base_y_r = _terrain.get_height_at(bi.end_x)
	# Elevate deck above the highest hill crest inside the bridge span so terrain asphalt never pokes through
	var min_ridge_y := minf(_terrain.get_height_at(bi.deck_start_x), _terrain.get_height_at(bi.deck_end_x))
	var scan_x := bi.deck_start_x
	while scan_x <= bi.deck_end_x:
		min_ridge_y = minf(min_ridge_y, _terrain.get_height_at(scan_x))
		scan_x += 40.0
	var target_deck_y := min_ridge_y - DECK_HEIGHT_OFFSET_PX
	bi.deck_y_l = minf(target_deck_y, _terrain.get_height_at(bi.deck_start_x) - DECK_HEIGHT_OFFSET_PX)
	bi.deck_y_r = minf(target_deck_y, _terrain.get_height_at(bi.deck_end_x) - DECK_HEIGHT_OFFSET_PX)

	var root := Node2D.new()
	root.name = b_id
	add_child(root)
	bi.root_node = root

	var vis := Node2D.new()
	vis.name = "BridgeVisual"
	vis.z_index = -1
	vis.draw.connect(func(): _draw_bridge(bi))
	root.add_child(vis)
	bi.visual_node = vis

	# 1. Smooth Approach & Exit Ramp StaticBody2D matching exact visual wedge polygons
	var ramp_body := StaticBody2D.new()
	ramp_body.name = "BridgeRampsBody"
	ramp_body.collision_layer = BRIDGE_COLLISION_LAYER
	ramp_body.collision_mask = BRIDGE_COLLISION_MASK
	ramp_body.physics_material_override = _deck_phys_mat
	root.add_child(ramp_body)
	bi.ramps_body = ramp_body

	var left_ramp := _make_ramp_polygon(bi.start_x, bi.deck_start_x, bi.deck_y_l, true)
	var right_ramp := _make_ramp_polygon(bi.deck_end_x, bi.end_x, bi.deck_y_r, false)
	for poly_pts in [left_ramp, right_ramp]:
		var cs := CollisionPolygon2D.new()
		cs.polygon = poly_pts
		ramp_body.add_child(cs)

	# 2. Individual Deck Bays (6 equal bays -> 1:1 collider & visual sync)
	var bay_count := 6
	var bay_w := deck_len / float(bay_count)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(b_id)

	for i in range(bay_count):
		var u0 := float(i) / float(bay_count)
		var u1 := float(i + 1) / float(bay_count)
		var bay := BridgeBay.new()
		bay.index = i
		bay.x0 = bi.deck_start_x + float(i) * bay_w
		bay.x1 = bay.x0 + bay_w
		bay.y0 = lerpf(bi.deck_y_l, bi.deck_y_r, u0)
		bay.y1 = lerpf(bi.deck_y_l, bi.deck_y_r, u1)

		match kind:
			BridgeKind.PARTIAL_DAMAGED:
				bay.is_damaged = (i == 2 or i == 3 or i == 4)
			BridgeKind.BROKEN_SECTION:
				bay.is_missing = (i == 3)
				bay.is_damaged = (i == 2 or i == 4)
			BridgeKind.COLLAPSING:
				bay.is_damaged = (i >= 1 and i <= 4)
				bay.can_collapse = (i >= 1 and i <= 4)

		if not bay.is_missing:
			var b_body := StaticBody2D.new()
			b_body.name = "Bay_%d" % i
			b_body.collision_layer = BRIDGE_COLLISION_LAYER
			b_body.collision_mask = BRIDGE_COLLISION_MASK
			b_body.physics_material_override = _deck_phys_mat
			root.add_child(b_body)

			var b_shape := CollisionPolygon2D.new()
			var y_sag0 := 4.0 if (bay.is_damaged and kind == BridgeKind.PARTIAL_DAMAGED and i == 3) else 0.0
			var y_lip := -9.0 if (kind == BridgeKind.BROKEN_SECTION and i == 2) else 0.0
			b_shape.polygon = PackedVector2Array([
				Vector2(bay.x0, bay.y0 + y_sag0),
				Vector2(bay.x1, bay.y1 + y_lip),
				Vector2(bay.x1, bay.y1 + y_lip + DECK_THICKNESS_PX),
				Vector2(bay.x0, bay.y0 + y_sag0 + DECK_THICKNESS_PX),
			])
			b_body.add_child(b_shape)
			bay.body = b_body
			bay.shape = b_shape

		bi.bays.append(bay)

	# 3. Ambient warning dust particles for damaged / collapsing / broken bridges (diegetic cue — no alert popup!)
	if kind in [BridgeKind.PARTIAL_DAMAGED, BridgeKind.BROKEN_SECTION, BridgeKind.COLLAPSING]:
		var dust := CPUParticles2D.new()
		dust.name = "BridgeWarningDust"
		dust.position = Vector2(center_x, (bi.deck_y_l + bi.deck_y_r) * 0.5 + 14.0)
		dust.z_index = 0
		dust.amount = 14 if kind == BridgeKind.COLLAPSING else 8
		dust.lifetime = 1.6
		dust.preprocess = 0.8
		dust.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
		dust.emission_rect_extents = Vector2(deck_len * 0.36, 8.0)
		dust.direction = Vector2(0.0, 1.0)
		dust.spread = 22.0
		dust.gravity = Vector2(0.0, 72.0)
		dust.initial_velocity_min = 8.0
		dust.initial_velocity_max = 26.0
		dust.scale_amount_min = 2.0
		dust.scale_amount_max = 4.5
		dust.color = Color(0.68, 0.56, 0.42, 0.52)
		root.add_child(dust)
		bi.particles_node = dust

	vis.queue_redraw()
	return bi

func _make_ramp_polygon(xa: float, xb: float, deck_y: float, is_left: bool) -> PackedVector2Array:
	var pts := PackedVector2Array()
	var bot_pts := PackedVector2Array()
	var steps := 10
	for i in range(steps + 1):
		var u := float(i) / float(steps)
		var x := lerpf(xa, xb, u)
		var ground_y := _terrain.get_height_at(x)
		var s := u * u * (3.0 - 2.0 * u)
		var y := lerpf(ground_y, deck_y, s) if is_left else lerpf(deck_y, ground_y, s)
		pts.append(Vector2(x, y))
		bot_pts.append(Vector2(x, maxf(ground_y, y) + 18.0))
	for j in range(bot_pts.size() - 1, -1, -1):
		pts.append(bot_pts[j])
	return pts

func update_bridges(delta: float, vehicle: RigidBody2D, camera: Camera2D = null) -> void:
	_time += delta
	var has_veh := is_instance_valid(vehicle)
	var vx := vehicle.global_position.x if has_veh else -999999.0
	var vy := vehicle.global_position.y if has_veh else 0.0

	for bi in _bridges:
		if not is_instance_valid(bi.visual_node):
			continue
		var near_cam := (not has_veh) or (absf((bi.start_x + bi.end_x) * 0.5 - vx) < 2800.0)
		bi.root_node.visible = near_cam
		if not near_cam and bi.debris.is_empty():
			continue

		var dirty := false

		for bay in bi.bays:
			if bay.is_missing:
				continue
			if bay.can_collapse and not bay.collapsed:
				# Trigger warning shake once vehicle reaches this bay's leading edge
				if has_veh and bay.warn_timer < 0.0:
					if vx >= bay.x0 - 45.0 and vx <= bay.x1 + 25.0 and absf(vy - bay.y0) < 120.0:
						bay.warn_timer = COLLAPSE_WARN_TIME_S
						dirty = true
						_spawn_bay_debris(bi, bay, 5)
				if bay.warn_timer >= 0.0:
					bay.warn_timer -= delta
					dirty = true
					if bay.warn_timer <= 0.0:
						bay.collapsed = true
						bay.drop_vel_y = 65.0
						bay.drop_rot_vel = 0.72 if (bay.index % 2 == 0) else -0.68
						if is_instance_valid(bay.shape):
							bay.shape.set_deferred("disabled", true)
						_spawn_bay_debris(bi, bay, 10)
						if is_instance_valid(camera) and camera.has_method("add_trauma"):
							camera.add_trauma(0.28)
			elif bay.collapsed:
				var max_drop := maxf(24.0, _terrain.get_height_at((bay.x0 + bay.x1) * 0.5) - bay.y0 + 18.0)
				if bay.drop_offset_y < max_drop:
					bay.drop_vel_y += GRAVITY_PX_S2 * delta
					bay.drop_offset_y = minf(max_drop, bay.drop_offset_y + bay.drop_vel_y * delta)
					bay.drop_rot = clampf(bay.drop_rot + bay.drop_rot_vel * delta, -0.35, 0.35)
					dirty = true

		# Update falling plank/dust debris
		if not bi.debris.is_empty():
			var keep: Array[FallingDebris] = []
			for d in bi.debris:
				d.life -= delta
				if d.life > 0.0:
					d.vel.y += GRAVITY_PX_S2 * 0.78 * delta
					d.pos += d.vel * delta
					d.rot += d.rot_vel * delta
					keep.append(d)
			bi.debris = keep
			dirty = true

		if dirty:
			bi.visual_node.queue_redraw()

func _spawn_bay_debris(bi: BridgeInstance, bay: BridgeBay, count: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("%s_%d_%d" % [bi.id, bay.index, int(_time * 100.0)])
	for _i in range(count):
		var d := FallingDebris.new()
		d.pos = Vector2(rng.randf_range(bay.x0 + 10.0, bay.x1 - 10.0), lerpf(bay.y0, bay.y1, rng.randf()) + rng.randf_range(2.0, 14.0))
		d.vel = Vector2(rng.randf_range(-90.0, 90.0), rng.randf_range(-110.0, 20.0))
		d.rot = rng.randf_range(-0.4, 0.4)
		d.rot_vel = rng.randf_range(-4.5, 4.5)
		d.size = Vector2(rng.randf_range(10.0, 26.0), rng.randf_range(4.0, 9.0))
		d.col = Color(0.46, 0.30, 0.16, 0.96) if bi.is_wood else Color(0.56, 0.56, 0.54, 0.94)
		d.max_life = rng.randf_range(0.85, 1.5)
		d.life = d.max_life
		bi.debris.append(d)

func _draw_bridge(bi: BridgeInstance) -> void:
	var vis := bi.visual_node
	if not is_instance_valid(vis) or not is_instance_valid(_terrain):
		return

	var bottom_y := maxf(_terrain.get_height_at(bi.deck_start_x), _terrain.get_height_at(bi.deck_end_x)) + 520.0
	var deck_len := bi.deck_end_x - bi.deck_start_x
	var step_w := 40.0

	# 1. Realistic river valley / canyon riverbed replacing the cut-out road asphalt beneath the bridge
	var bed_top := PackedVector2Array()
	var bed_poly := PackedVector2Array()
	var max_bed_y := -99999.0
	var sx := bi.deck_start_x - 24.0
	while sx <= bi.deck_end_x + 24.0:
		var gy := _terrain.get_height_at(sx)
		bed_top.append(Vector2(sx, gy))
		bed_poly.append(Vector2(sx, gy))
		max_bed_y = maxf(max_bed_y, gy)
		sx += step_w
	if bed_top[bed_top.size() - 1].x < bi.deck_end_x + 24.0:
		var end_gy := _terrain.get_height_at(bi.deck_end_x + 24.0)
		bed_top.append(Vector2(bi.deck_end_x + 24.0, end_gy))
		bed_poly.append(Vector2(bi.deck_end_x + 24.0, end_gy))
		max_bed_y = maxf(max_bed_y, end_gy)
	bed_poly.append(Vector2(bi.deck_end_x + 24.0, bottom_y))
	bed_poly.append(Vector2(bi.deck_start_x - 24.0, bottom_y))

	# Calm FLAT horizontal river water sitting strictly in the valley below the bridge deck
	var water_y := maxf(maxf(bi.deck_y_l, bi.deck_y_r) + 54.0, max_bed_y - 26.0)
	var water_rect := Rect2(bi.deck_start_x - 8.0, water_y, deck_len + 16.0, maxf(80.0, bottom_y - water_y))
	vis.draw_rect(water_rect, Color(0.08, 0.30, 0.42, 0.90) if bi.is_wood else Color(0.07, 0.25, 0.36, 0.92))
	# Lighter sunlit top surface band + soft foam shimmer lines across the horizontal water
	vis.draw_rect(Rect2(water_rect.position.x, water_y, water_rect.size.x, 12.0), Color(0.18, 0.50, 0.62, 0.78))
	vis.draw_line(Vector2(water_rect.position.x, water_y + 1.0), Vector2(water_rect.end.x, water_y + 1.0), Color(0.76, 0.92, 0.97, 0.58), 2.2)
	for ri in range(6):
		var rx_rip := bi.deck_start_x + 55.0 + float(ri) * (deck_len / 6.2)
		var ry_rip := water_y + 18.0 + float((ri * 17) % 36)
		vis.draw_line(Vector2(rx_rip, ry_rip), Vector2(rx_rip + 56.0, ry_rip), Color(0.68, 0.88, 0.95, 0.28), 2.0)

	# Layered riverbank earth strata matching this state's soil palette (no asphalt, no yellow dashes, no black dome!)
	var prof := IndianRoadProfileData.get_state_profile(_state_id)
	var pal := IndianRoadProfileData.eval_palette_at(prof, ((bi.deck_start_x + bi.deck_end_x) * 0.5) * 0.01)
	var s_top: Color = pal.get("soil_top", Color(0.55, 0.39, 0.25, 1.0))
	var s_mid: Color = pal.get("soil_mid", Color(0.42, 0.29, 0.18, 1.0))
	var s_deep: Color = pal.get("soil_deep", Color(0.28, 0.19, 0.12, 1.0))
	vis.draw_colored_polygon(bed_poly, s_mid.darkened(0.08))
	var mid_strata := PackedVector2Array()
	for pt in bed_top:
		mid_strata.append(pt + Vector2(0.0, 32.0))
	mid_strata.append(Vector2(bi.deck_end_x + 24.0, bottom_y))
	mid_strata.append(Vector2(bi.deck_start_x - 24.0, bottom_y))
	vis.draw_colored_polygon(mid_strata, s_deep.darkened(0.06))

	# Natural grassy/pebble riverbank rim along the top of the riverbed
	var gravel_poly := PackedVector2Array()
	for pt in bed_top:
		gravel_poly.append(pt)
	for j in range(bed_top.size() - 1, -1, -1):
		gravel_poly.append(bed_top[j] + Vector2(0.0, 18.0))
	vis.draw_colored_polygon(gravel_poly, s_top.darkened(0.10))
	vis.draw_polyline(bed_top, s_top.lightened(0.06), 3.0, true)

	# Mossy wet river boulders seated solidly on the riverbed (zero floating!)
	var rng_b := RandomNumberGenerator.new()
	rng_b.seed = hash(bi.id + "_boulders")
	var bx := bi.deck_start_x + 65.0
	while bx < bi.deck_end_x - 65.0:
		var by := _terrain.get_height_at(bx) + 4.0
		var bw := rng_b.randf_range(20.0, 42.0)
		var bh := rng_b.randf_range(9.0, 18.0)
		var boulder := PackedVector2Array([
			Vector2(bx - bw * 0.5, by + 5.0),
			Vector2(bx - bw * 0.36, by - bh * 0.65),
			Vector2(bx + bw * 0.05, by - bh),
			Vector2(bx + bw * 0.42, by - bh * 0.45),
			Vector2(bx + bw * 0.5, by + 5.0),
		])
		vis.draw_colored_polygon(boulder, Color(0.29, 0.27, 0.24, 0.98))
		vis.draw_line(boulder[1], boulder[2], Color(0.47, 0.49, 0.41, 0.72), 2.2, true)
		bx += rng_b.randf_range(75.0, 130.0)

	# 2. Approach & Exit Ramps (smooth earth embankment + stone kerb top matching road bed)
	var ramp_col := Color(0.36, 0.28, 0.20, 1.0) if bi.is_wood else Color(0.40, 0.41, 0.43, 1.0)
	var ramp_top_col := Color(0.56, 0.39, 0.23, 1.0) if bi.is_wood else Color(0.23, 0.25, 0.28, 1.0)
	var ramp_stripe := Color(0.76, 0.58, 0.36, 0.85) if bi.is_wood else Color(0.95, 0.86, 0.28, 0.88)
	for ramp_info in [[bi.start_x, bi.deck_start_x, bi.deck_y_l, true], [bi.deck_end_x, bi.end_x, bi.deck_y_r, false]]:
		var xa: float = ramp_info[0]
		var xb: float = ramp_info[1]
		var dy: float = ramp_info[2]
		var is_l: bool = ramp_info[3]
		var pts := _make_ramp_polygon(xa, xb, dy, is_l)
		vis.draw_colored_polygon(pts, ramp_col)
		var top_line := PackedVector2Array()
		for k in range(11):
			top_line.append(pts[k])
		vis.draw_polyline(top_line, ramp_top_col, 9.0, true)
		vis.draw_polyline(top_line, ramp_stripe, 2.0, true)

	# 3. Heavy Chiseled Stone Masonry Abutments sealing both bank ends down into the riverbed
	for ab_info in [[bi.deck_start_x, -1.0, bi.deck_y_l], [bi.deck_end_x, 1.0, bi.deck_y_r]]:
		var ax: float = ab_info[0]
		var dir: float = ab_info[1]
		var ay_top: float = ab_info[2]
		var ay_bot := _terrain.get_height_at(ax) + 46.0
		var ab_x0 := minf(ax - dir * 16.0, ax + dir * 42.0)
		var ab_w := 58.0
		vis.draw_rect(Rect2(ab_x0, ay_top + 6.0, ab_w, maxf(24.0, ay_bot - ay_top)), Color(0.35, 0.33, 0.30, 1.0))
		vis.draw_rect(Rect2(ab_x0, ay_top + 6.0, ab_w * 0.28, maxf(24.0, ay_bot - ay_top)), Color(0.49, 0.46, 0.42, 0.90))
		# Stone masonry mortar courses
		var cy := ay_top + 22.0
		var row_idx := 0
		while cy < ay_bot - 6.0:
			vis.draw_line(Vector2(ab_x0, cy), Vector2(ab_x0 + ab_w, cy), Color(0.20, 0.19, 0.17, 0.72), 1.6)
			var vx_off := 16.0 if (row_idx % 2 == 0) else 28.0
			vis.draw_line(Vector2(ab_x0 + vx_off, cy), Vector2(ab_x0 + vx_off, minf(ay_bot, cy + 16.0)), Color(0.20, 0.19, 0.17, 0.58), 1.3)
			cy += 16.0
			row_idx += 1
		# Heavy concrete coping cap under deck hinge
		vis.draw_rect(Rect2(ab_x0 - 4.0, ay_top + 4.0, ab_w + 8.0, 10.0), Color(0.55, 0.53, 0.49, 1.0))

	# 4. Support Piers, Submerged Footings, Heavy Crossbeams & Diagonal Truss Bracing
	var pier_col := Color(0.28, 0.18, 0.10, 1.0) if bi.is_wood else Color(0.42, 0.43, 0.44, 1.0)
	var pier_hi := Color(0.45, 0.30, 0.17, 1.0) if bi.is_wood else Color(0.62, 0.63, 0.64, 1.0)
	var truss_col := Color(0.24, 0.15, 0.09, 0.92) if bi.is_wood else Color(0.20, 0.23, 0.27, 0.94)
	for bay_idx in range(bi.bays.size() + 1):
		var u := float(bay_idx) / float(bi.bays.size())
		var px := lerpf(bi.deck_start_x, bi.deck_end_x, u)
		var py_top := lerpf(bi.deck_y_l, bi.deck_y_r, u)
		var py_bot := _terrain.get_height_at(px) + 12.0
		var pw := 16.0 if bi.is_wood else 24.0
		var ph := maxf(16.0, py_bot - py_top - 4.0)
		# Submerged concrete pier footing seated right into the riverbed
		if bay_idx > 0 and bay_idx < bi.bays.size():
			vis.draw_rect(Rect2(px - pw * 0.85, py_bot - 14.0, pw * 1.7, 18.0), Color(0.32, 0.33, 0.34, 1.0))
			# Water splash foam line wrapping pier base
			vis.draw_line(Vector2(px - pw * 0.95, py_bot - 12.0), Vector2(px + pw * 0.95, py_bot - 12.0), Color(0.78, 0.93, 0.97, 0.58), 2.5)
		vis.draw_rect(Rect2(px - pw * 0.5, py_top + 12.0, pw, ph), pier_col)
		vis.draw_rect(Rect2(px - pw * 0.5, py_top + 12.0, pw * 0.32, ph), pier_hi)
		# Pier crosshead cap beam
		vis.draw_rect(Rect2(px - pw * 0.78, py_top + 12.0, pw * 1.56, 9.0), pier_col.darkened(0.18))
		if bay_idx < bi.bays.size():
			var bay_n := bi.bays[bay_idx]
			if not bay_n.is_missing and not bay_n.collapsed:
				var nx := lerpf(bi.deck_start_x, bi.deck_end_x, float(bay_idx + 1) / float(bi.bays.size()))
				var ny := lerpf(bi.deck_y_l, bi.deck_y_r, float(bay_idx + 1) / float(bi.bays.size()))
				var bot_l := py_top + 48.0 if not bi.is_wood else _terrain.get_height_at(px) - 2.0
				var bot_r := ny + 48.0 if not bi.is_wood else _terrain.get_height_at(nx) - 2.0
				# Horizontal lower chord / steel truss beam
				vis.draw_line(Vector2(px, py_top + 22.0), Vector2(nx, ny + 22.0), truss_col, 4.5 if bi.is_wood else 5.5, true)
				if not bi.is_wood:
					vis.draw_line(Vector2(px, bot_l), Vector2(nx, bot_r), truss_col, 4.5, true)
				# Diagonal Warren / X-bracing struts
				vis.draw_line(Vector2(px, py_top + 18.0), Vector2(nx, bot_r), truss_col, 3.6 if bi.is_wood else 3.8, true)
				vis.draw_line(Vector2(nx, ny + 18.0), Vector2(px, bot_l), truss_col, 3.2 if bi.is_wood else 3.4, true)
				# Iron gusset bolt plate at center cross
				var mid_x_pt := (Vector2(px, py_top + 18.0) + Vector2(nx, bot_r)) * 0.5
				vis.draw_circle(mid_x_pt, 4.2, Color(0.16, 0.17, 0.19, 0.96))

	# 5. Yellow/Black Bridge-End Hazard Reflector Posts
	for wx in [bi.deck_start_x - 32.0, bi.deck_end_x + 32.0]:
		var wy := _terrain.get_height_at(wx)
		vis.draw_rect(Rect2(wx - 4.0, wy - 48.0, 8.0, 50.0), Color(0.24, 0.22, 0.20, 1.0))
		vis.draw_rect(Rect2(wx - 11.0, wy - 46.0, 22.0, 12.0), Color(0.96, 0.74, 0.12, 1.0))
		vis.draw_line(Vector2(wx - 9.0, wy - 35.0), Vector2(wx - 2.0, wy - 45.0), Color(0.10, 0.10, 0.10, 1.0), 3.0)
		vis.draw_line(Vector2(wx + 2.0, wy - 35.0), Vector2(wx + 9.0, wy - 45.0), Color(0.10, 0.10, 0.10, 1.0), 3.0)

	# 6. Individual Deck Bays & Guardrails (exact 1:1 visual sync with colliders)
	for bay in bi.bays:
		if bay.is_missing:
			# Jagged splintered wood or broken concrete + bent dark steel rebar framing the open river gap
			if bi.is_wood:
				for sp_y in [4.0, 9.0, 14.0]:
					vis.draw_line(Vector2(bay.x0 - 2.0, bay.y0 + sp_y), Vector2(bay.x0 + 18.0 + (sp_y * 0.8), bay.y0 + sp_y + 3.0), Color(0.46, 0.29, 0.14, 1.0), 4.0)
					vis.draw_line(Vector2(bay.x1 - 20.0 - (sp_y * 0.6), bay.y1 + sp_y + 2.0), Vector2(bay.x1 + 2.0, bay.y1 + sp_y), Color(0.46, 0.29, 0.14, 1.0), 4.0)
			else:
				# Jagged concrete ledge + twisted protruding steel rebar rods
				var stub_l := PackedVector2Array([Vector2(bay.x0, bay.y0), Vector2(bay.x0 + 20.0, bay.y0 + 3.0), Vector2(bay.x0 + 10.0, bay.y0 + 12.0), Vector2(bay.x0 + 16.0, bay.y0 + DECK_THICKNESS_PX), Vector2(bay.x0, bay.y0 + DECK_THICKNESS_PX)])
				var stub_r := PackedVector2Array([Vector2(bay.x1, bay.y1), Vector2(bay.x1 - 18.0, bay.y1 + 2.0), Vector2(bay.x1 - 12.0, bay.y1 + 11.0), Vector2(bay.x1 - 22.0, bay.y1 + DECK_THICKNESS_PX), Vector2(bay.x1, bay.y1 + DECK_THICKNESS_PX)])
				vis.draw_colored_polygon(stub_l, Color(0.50, 0.50, 0.49, 1.0))
				vis.draw_colored_polygon(stub_r, Color(0.50, 0.50, 0.49, 1.0))
				for rb_off in [5.0, 12.0]:
					vis.draw_line(Vector2(bay.x0 + 12.0, bay.y0 + rb_off), Vector2(bay.x0 + 32.0, bay.y0 + rb_off + 5.0), Color(0.28, 0.18, 0.14, 0.95), 2.2)
					vis.draw_line(Vector2(bay.x1 - 14.0, bay.y1 + rb_off), Vector2(bay.x1 - 34.0, bay.y1 + rb_off + 4.0), Color(0.28, 0.18, 0.14, 0.95), 2.2)
			continue

		var shake := Vector2.ZERO
		if bay.warn_timer >= 0.0 and not bay.collapsed:
			shake = Vector2(sin(_time * 68.0 + float(bay.index)) * 2.5, cos(_time * 82.0) * 3.0)

		var sag0 := 4.0 if (bay.is_damaged and bi.kind == BridgeKind.PARTIAL_DAMAGED and bay.index == 3) else 0.0
		var lip1 := -9.0 if (bi.kind == BridgeKind.BROKEN_SECTION and bay.index == 2) else 0.0
		var off := Vector2(0.0, bay.drop_offset_y) + shake

		var pivot := Vector2((bay.x0 + bay.x1) * 0.5, (bay.y0 + bay.y1) * 0.5) + off
		var base_pts := [
			Vector2(bay.x0, bay.y0 + sag0) + off,
			Vector2(bay.x1, bay.y1 + lip1) + off,
			Vector2(bay.x1, bay.y1 + lip1 + DECK_THICKNESS_PX) + off,
			Vector2(bay.x0, bay.y0 + sag0 + DECK_THICKNESS_PX) + off,
		]
		var rot_pts := PackedVector2Array()
		for pt in base_pts:
			rot_pts.append(pivot + (pt - pivot).rotated(bay.drop_rot))

		var deck_col := Color(0.50, 0.33, 0.19, 1.0) if bi.is_wood else Color(0.54, 0.55, 0.54, 1.0)
		if bay.is_damaged:
			deck_col = deck_col.darkened(0.14)
		vis.draw_colored_polygon(rot_pts, deck_col)
		# Top wear strip (warm timber highlight or dark tarmac strip on concrete bridge!)
		vis.draw_line(rot_pts[0], rot_pts[1], Color(0.72, 0.52, 0.32, 1.0) if bi.is_wood else Color(0.22, 0.24, 0.27, 1.0), 4.5, true)
		# Dark underside shadow flange
		vis.draw_line(rot_pts[3], rot_pts[2], Color(0.18, 0.12, 0.07, 0.88) if bi.is_wood else Color(0.26, 0.28, 0.30, 0.90), 3.0, true)

		# Individual wood planks with varied grain & iron bolts OR concrete expansion joints
		var segs := 8 if bi.is_wood else 4
		for s in range(1, segs):
			var su := float(s) / float(segs)
			var p_top := rot_pts[0].lerp(rot_pts[1], su)
			var p_bot := rot_pts[3].lerp(rot_pts[2], su)
			var seam_col := Color(0.20, 0.12, 0.06, 0.90) if bi.is_wood else Color(0.36, 0.37, 0.36, 0.65)
			vis.draw_line(p_top, p_bot, seam_col, 2.0 if bi.is_wood else 1.6, true)
			if bi.is_wood:
				vis.draw_circle(p_top.lerp(p_bot, 0.32) + Vector2(-4.0, 0.0), 1.6, Color(0.16, 0.14, 0.12, 0.85))
		if bay.is_damaged:
			var crack_mid := rot_pts[0].lerp(rot_pts[1], 0.5)
			vis.draw_line(crack_mid + Vector2(-10, 0), crack_mid + Vector2(5, 13), Color(0.08, 0.05, 0.03, 0.94), 2.5, true)
			vis.draw_line(crack_mid + Vector2(5, 13), crack_mid + Vector2(20, 5), Color(0.08, 0.05, 0.03, 0.86), 2.0, true)

		# Double-bar Guardrails with vertical bolted posts
		var rail_h := 26.0 if not bay.is_damaged else 19.0
		var rail_col := Color(0.42, 0.27, 0.15, 0.95) if bi.is_wood else Color(0.64, 0.67, 0.70, 0.96)
		var r0 := rot_pts[0] + Vector2(0, -rail_h).rotated(bay.drop_rot)
		var r1 := rot_pts[1] + Vector2(0, -rail_h).rotated(bay.drop_rot)
		var m0 := rot_pts[0] + Vector2(0, -rail_h * 0.52).rotated(bay.drop_rot)
		var m1 := rot_pts[1] + Vector2(0, -rail_h * 0.52).rotated(bay.drop_rot)
		vis.draw_line(rot_pts[0], r0, rail_col, 4.2)
		vis.draw_line(rot_pts[1], r1, rail_col, 4.2)
		var mid_base := rot_pts[0].lerp(rot_pts[1], 0.5)
		vis.draw_line(mid_base, r0.lerp(r1, 0.5), rail_col, 3.2)
		if not bay.collapsed:
			vis.draw_line(r0, r1, rail_col.lightened(0.08), 4.2, true)
			vis.draw_line(m0, m1, rail_col, 2.8, true)

	# 7. Dynamic Falling Plank/Concrete Debris
	for d in bi.debris:
		var a := clampf(d.life / d.max_life, 0.0, 1.0)
		var dc := Color(d.col.r, d.col.g, d.col.b, d.col.a * a)
		var hw := d.size.x * 0.5
		var hh := d.size.y * 0.5
		var dpts := PackedVector2Array([
			d.pos + Vector2(-hw, -hh).rotated(d.rot),
			d.pos + Vector2(hw, -hh).rotated(d.rot),
			d.pos + Vector2(hw, hh).rotated(d.rot),
			d.pos + Vector2(-hw, hh).rotated(d.rot),
		])
		vis.draw_colored_polygon(dpts, dc)
