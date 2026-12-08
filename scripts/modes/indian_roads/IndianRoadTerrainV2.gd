class_name IndianRoadTerrainV2
extends IndianRoadTerrain

## IndianRoadTerrainV2: Advanced procedural highway generator for Indian Roads mode.
## Renders multi-tiered asphalt cross-section, authentic regional roadside buildings, shops,
## trees, and culturally authentic props across 5-7 distinct visual environment zones per state.

const CheckpointV2Scene = preload("res://scenes/modes/indian_roads/visual_upgrade_v2/CheckpointV2.tscn")
const LandmarkV2Scene = preload("res://scenes/modes/indian_roads/visual_upgrade_v2/LandmarkV2.tscn")
const FinishArchV2Scene = preload("res://scenes/modes/indian_roads/visual_upgrade_v2/FinishArchV2.tscn")
const RoadsideLandmarkScene = preload("res://scenes/modes/indian_roads/visual_upgrade_v2/RoadsideLandmark.tscn")
const RoadsideLandmarkRegistry = preload("res://scripts/modes/indian_roads/RoadsideLandmarkRegistry.gd")
const RoadsideLandmarkScript = preload("res://scripts/modes/indian_roads/RoadsideLandmark.gd")
const GoaTerrainHelper = preload("res://scripts/modes/indian_roads/GoaTerrainHelper.gd")
const KeralaTerrainHelper = preload("res://scripts/modes/indian_roads/KeralaTerrainHelper.gd")
const RajasthanTerrainHelper = preload("res://scripts/modes/indian_roads/RajasthanTerrainHelper.gd")
const TelanganaTerrainHelper = preload("res://scripts/modes/indian_roads/TelanganaTerrainHelper.gd")
const TamilNaduTerrainHelper = preload("res://scripts/modes/indian_roads/TamilNaduTerrainHelper.gd")
const GujaratTerrainHelper = preload("res://scripts/modes/indian_roads/GujaratTerrainHelper.gd")
const KanyakumariGlassBridgeScene = preload("res://scenes/modes/indian_roads/visual_upgrade_v2/KanyakumariGlassBridge.tscn")
const KanyakumariGlassBridgeScript = preload("res://scripts/modes/indian_roads/KanyakumariGlassBridge.gd")
const IndianRoadSignBoardScript = preload("res://scripts/modes/indian_roads/IndianRoadSignBoard.gd")
const GoaObstacleDirectorScript = preload("res://scripts/modes/indian_roads/GoaObstacleDirector.gd")
const IndianRoadObstacleDirectorScript = preload("res://scripts/modes/indian_roads/IndianRoadObstacleDirector.gd")
const IndianRoadProfileDataScript = preload("res://scripts/modes/indian_roads/IndianRoadProfileData.gd")
const CoinScene = preload("res://scenes/pickups/Coin.tscn")
const FuelPickupScene = preload("res://scenes/pickups/FuelPickup.tscn")

const GOA_BRIDGE_START_X := 74800.0
const GOA_BRIDGE_END_X := 78200.0
const GOA_BRIDGE_DECK_START_X := 75400.0
const GOA_BRIDGE_DECK_END_X := 77600.0

const KER_BRIDGE_START_X := 66500.0
const KER_BRIDGE_END_X := 74500.0
const KER_BRIDGE_DECK_START_X := 67300.0
const KER_BRIDGE_DECK_END_X := 73700.0

@export var gravel_color: Color = Color(0.45, 0.42, 0.38, 1.0) # Graded aggregate shoulder
@export var edge_line_color: Color = Color(0.95, 0.95, 0.98, 0.85) # Reflective white edge line

var landmark_x_positions: Array[float] = []
var _height_cache: PackedFloat32Array = PackedFloat32Array()
var _height_cache_min_x: float = -1200.0
var _height_cache_step: float = 20.0
var _lip_flag_cache: PackedByteArray = PackedByteArray()
var _terrain_potholes: Array[Dictionary] = []
var _pothole_cluster_warnings: Array[Dictionary] = []
var _reserved_pothole_spans: Array[Vector2] = []
var _protected_spans_px: Array[Vector2] = []
var _rhythm_sections: Array[Dictionary] = []
var _calm_pads: Array[Dictionary] = []
var _debug_overlay: Node2D = null
var _debug_overlay_visible: bool = false
var _route_seed_phase: float = 0.0

func _ready() -> void:
	road_surface_color = Color(0.18, 0.20, 0.23, 1.0)
	shoulder_color = Color(0.65, 0.45, 0.30, 1.0)
	stripe_color = Color(0.98, 0.85, 0.15, 1.0)
	bottom_depth = 650.0

func _clear_existing() -> void:
	super._clear_existing()
	_height_cache = PackedFloat32Array()
	_lip_flag_cache = PackedByteArray()
	_terrain_potholes.clear()
	_pothole_cluster_warnings.clear()
	_reserved_pothole_spans.clear()
	_protected_spans_px.clear()
	_rhythm_sections.clear()
	_calm_pads.clear()
	_route_seed_phase = 0.0
	if is_instance_valid(_debug_overlay):
		_debug_overlay.queue_free()
		_debug_overlay = null
	for k: String in [
		"terrain_potholes", "terrain_pothole_warnings", "protected_spans_px",
		"rhythm_sections", "rhythm_feature_spans", "calm_pads_px",
		"_tn_scenery_slots", "_goa_scenery_slots", "_kerala_scenery_slots",
		"_rj_scenery_slots", "_gujarat_scenery_slots", "_tg_scenery_slots",
	]:
		if has_meta(k):
			remove_meta(k)

func get_height_at(x: float) -> float:
	if not _height_cache.is_empty():
		var fidx := (x - _height_cache_min_x) / _height_cache_step
		var max_i := _height_cache.size() - 1
		if fidx <= 0.0:
			return _height_cache[0]
		if fidx >= float(max_i):
			return _height_cache[max_i]
		var i0 := int(floorf(fidx))
		var t := fidx - float(i0)
		return lerpf(_height_cache[i0], _height_cache[mini(i0 + 1, max_i)], t)
	return _calculate_road_height(x)

func _apply_state_theme(state_id: String) -> void:
	match state_id:
		"goa":
			road_surface_color = Color(0.17, 0.19, 0.22, 1.0)
			shoulder_color = Color(0.87, 0.76, 0.51, 1.0) # Golden coastal beach sand (transitions inland)
			gravel_color = Color(0.68, 0.62, 0.52, 1.0)
			stripe_color = Color(0.98, 0.98, 0.96, 0.95)
			terrain_wave_amp = 0.75
			terrain_freq_mult = 0.85
		"kerala":
			road_surface_color = Color(0.16, 0.18, 0.20, 1.0) # Monsoon washed asphalt
			shoulder_color = Color(0.45, 0.30, 0.16, 1.0) # Western Ghats wet humus
			gravel_color = Color(0.38, 0.35, 0.30, 1.0)
			stripe_color = Color(0.98, 0.85, 0.15, 1.0)
			terrain_wave_amp = 1.25
			terrain_freq_mult = 1.15
		"rajasthan":
			road_surface_color = Color(0.26, 0.27, 0.28, 1.0) # Sun-baked desert asphalt
			shoulder_color = Color(0.86, 0.72, 0.44, 1.0) # Thar Desert golden sand
			gravel_color = Color(0.72, 0.64, 0.45, 1.0)
			stripe_color = Color(0.95, 0.80, 0.15, 1.0)
			terrain_wave_amp = 0.65
			terrain_freq_mult = 0.65
		"gujarat":
			road_surface_color = Color(0.21, 0.22, 0.24, 1.0)
			shoulder_color = Color(0.78, 0.76, 0.72, 1.0) # Rann salt-crusted pale clay
			gravel_color = Color(0.65, 0.64, 0.60, 1.0)
			stripe_color = Color(0.98, 0.85, 0.15, 1.0)
			terrain_wave_amp = 0.6
			terrain_freq_mult = 0.75
		"telangana":
			road_surface_color = Color(0.20, 0.21, 0.23, 1.0)
			shoulder_color = Color(0.52, 0.46, 0.40, 1.0) # Deccan plateau granite grit
			gravel_color = Color(0.42, 0.40, 0.38, 1.0)
			stripe_color = Color(0.98, 0.85, 0.15, 1.0)
			terrain_wave_amp = 1.1
			terrain_freq_mult = 1.05
		_: # tamil_nadu
			road_surface_color = Color(0.18, 0.20, 0.23, 1.0)
			shoulder_color = Color(0.65, 0.44, 0.28, 1.0) # South Indian red laterite
			gravel_color = Color(0.48, 0.44, 0.38, 1.0)
			stripe_color = Color(0.98, 0.85, 0.15, 1.0)
			terrain_wave_amp = 1.0
			terrain_freq_mult = 1.0

func _plan_road_features() -> void:
	speed_breaker_x_positions.clear()
	hazard_zone_x_positions.clear()
	pothole_x_positions.clear()
	speed_breaker_heights.clear()
	pothole_depths.clear()

	var state_id := active_route.state_id if active_route != null else ""
	var is_tamil_nadu := (state_id == "tamil_nadu")
	var is_goa := (state_id == "goa")
	var is_kerala := (state_id == "kerala")
	var is_rajasthan := (state_id == "rajasthan")
	var is_telangana := (state_id == "telangana")
	var is_indian_state := state_id in ["tamil_nadu", "goa", "kerala", "rajasthan", "gujarat", "telangana"]

	# Road work / construction zones: ONLY place in safe open highway stretches far away from all landmarks/checkpoints
	if is_tamil_nadu:
		# Tamil Nadu safe open stretches: 360m (between Kovilpatti & Virudhunagar) and 820m (between Trichy & Perambalur)
		hazard_zone_x_positions.append(36000.0)
		hazard_zone_x_positions.append(82000.0)
	elif is_kerala:
		hazard_zone_x_positions.append(39500.0)
		hazard_zone_x_positions.append(98500.0)
		hazard_zone_x_positions.append(156000.0)
	elif is_rajasthan:
		hazard_zone_x_positions.append(45800.0)
		hazard_zone_x_positions.append(68000.0)
	elif is_telangana:
		hazard_zone_x_positions.append(36000.0)
		hazard_zone_x_positions.append(69500.0)
	else:
		if total_length_px > 60000.0:
			hazard_zone_x_positions.append(50000.0)
		if total_length_px > 130000.0:
			hazard_zone_x_positions.append(115000.0)

	if is_indian_state:
		landmark_x_positions.clear()
		for lm_d in RoadsideLandmarkRegistry.get_landmarks_for_state(state_id):
			landmark_x_positions.append(float(lm_d.get("distance_m", 0.0)) * 100.0)

		var wp_xs: Array[float] = []
		if active_route != null:
			for wp in active_route.waypoints:
				wp_xs.append(wp.distance_m * 100.0)

		var obs_seed: int = IndianRoadObstacleDirectorScript.consume_run_seed()
		var has_profile := IndianRoadProfileDataScript.has_profile(state_id)
		var feature_spans: Array[Vector2] = []
		var obs_reserved: Array[Vector2] = []

		if has_profile:
			var profile := IndianRoadProfileDataScript.get_state_profile(state_id)
			_protected_spans_px = _build_protected_spans(state_id, wp_xs)
			var total_m := total_length_px * 0.01
			var plan := IndianRoadProfileDataScript.generate_rhythm_plan(profile, total_m, _protected_spans_px, obs_seed)
			_rhythm_sections = plan["sections"]
			_terrain_potholes = plan["potholes"]
			feature_spans = plan["feature_spans"]
			var buf_px: float = float(profile.get("feature_obstacle_buffer_m", 5.5)) * 100.0
			for fsp in feature_spans:
				obs_reserved.append(Vector2(fsp.x - buf_px, fsp.y + buf_px))
			for h_raw in _terrain_potholes:
				var h: Dictionary = h_raw
				obs_reserved.append(Vector2(float(h["x_start"]) - buf_px, float(h["x_end"]) + buf_px))
			if state_id == "tamil_nadu" and active_route != null:
				for wp_tn in active_route.waypoints:
					if wp_tn.waypoint_type == WaypointData.WaypointType.CHECKPOINT:
						var is_toll_tn: bool = wp_tn.get_meta("is_toll_plaza", false) if wp_tn.has_meta("is_toll_plaza") else ("toll" in wp_tn.title.to_lower() or "toll" in wp_tn.subtitle.to_lower())
						var cp_x_tn := 108000.0 if is_toll_tn else maxf(wp_tn.distance_m * 100.0 - 2800.0, 500.0)
						obs_reserved.append(Vector2(cp_x_tn - 1600.0, cp_x_tn + 1600.0))
			set_meta("protected_spans_px", _protected_spans_px)
			set_meta("rhythm_sections", _rhythm_sections)
			set_meta("rhythm_feature_spans", feature_spans)
			set_meta("terrain_potholes", _terrain_potholes)

		var obs_layout: Array[Dictionary] = IndianRoadObstacleDirectorScript.generate_layout(
			state_id,
			total_length_px,
			landmark_x_positions,
			wp_xs,
			obs_seed,
			obs_reserved,
			not has_profile
		)
		set_meta("indian_obstacle_seed", obs_seed)
		set_meta("indian_obstacle_layout", obs_layout)
		if is_goa:
			set_meta("goa_obstacle_seed", obs_seed)
			set_meta("goa_obstacle_layout", obs_layout)

		if has_profile:
			_plan_profile_warnings_and_pads(state_id, wp_xs, feature_spans, obs_layout)
			set_meta("terrain_pothole_warnings", _pothole_cluster_warnings)
			set_meta("calm_pads_px", _calm_pads)

		for obs in obs_layout:
			var ox: float = float(obs["x"])
			var otype: int = int(obs["type"])
			if otype == IndianRoadObstacleDirectorScript.ObstacleType.SPEED_BREAKER_SMALL:
				speed_breaker_x_positions.append(ox)
				speed_breaker_heights[int(round(ox))] = IndianRoadObstacleDirectorScript.SPEED_BREAKER_SMALL_HEIGHT
			elif otype == IndianRoadObstacleDirectorScript.ObstacleType.SPEED_BREAKER_MEDIUM:
				speed_breaker_x_positions.append(ox)
				speed_breaker_heights[int(round(ox))] = IndianRoadObstacleDirectorScript.SPEED_BREAKER_MEDIUM_HEIGHT
			elif not has_profile and otype == IndianRoadObstacleDirectorScript.ObstacleType.POTHOLE_SMALL:
				pothole_x_positions.append(ox)
				pothole_depths[int(round(ox))] = IndianRoadObstacleDirectorScript.POTHOLE_SMALL_DEPTH
			elif not has_profile and otype == IndianRoadObstacleDirectorScript.ObstacleType.POTHOLE_MEDIUM:
				pothole_x_positions.append(ox)
				pothole_depths[int(round(ox))] = IndianRoadObstacleDirectorScript.POTHOLE_MEDIUM_DEPTH

func _merge_spans(raw: Array[Vector2]) -> Array[Vector2]:
	if raw.is_empty():
		return []
	var sorted: Array[Vector2] = raw.duplicate()
	sorted.sort_custom(func(a: Vector2, b: Vector2) -> bool: return a.x < b.x)
	var out: Array[Vector2] = [sorted[0]]
	for i in range(1, sorted.size()):
		var cur: Vector2 = sorted[i]
		var prev: Vector2 = out[out.size() - 1]
		if cur.x <= prev.y:
			out[out.size() - 1] = Vector2(prev.x, maxf(prev.y, cur.y))
		else:
			out.append(cur)
	return out

func _build_protected_spans(state_id: String, wp_xs: Array[float]) -> Array[Vector2]:
	var spans: Array[Vector2] = []
	spans.append(Vector2(-1200.0, 2000.0)) # Start flat protection (0-20m)
	spans.append(Vector2(total_length_px - 8000.0, total_length_px + 1200.0)) # Final 80m REST & Finish arch
	for bsp in IndianRoadObstacleDirectorScript.get_bridge_spans(state_id):
		var v: Vector2 = bsp
		spans.append(Vector2(v.x - 400.0, v.y + 400.0))
	if state_id == "tamil_nadu":
		spans.append(Vector2(1600.0, 9400.0)) # Kanyakumari Glass Bridge (25m-85m) + 9m ease-in/out
	for lx in landmark_x_positions:
		spans.append(Vector2(float(lx) - 1000.0, float(lx) + 1000.0)) # Keep features clear of landmark pads
	for wx in wp_xs:
		spans.append(Vector2(float(wx) - 1000.0, float(wx) + 1000.0))
	if state_id == "tamil_nadu" and active_route != null:
		for wp in active_route.waypoints:
			if wp.waypoint_type == WaypointData.WaypointType.CHECKPOINT:
				var is_toll: bool = wp.get_meta("is_toll_plaza", false) if wp.has_meta("is_toll_plaza") else ("toll" in wp.title.to_lower() or "toll" in wp.subtitle.to_lower())
				var cp_x := 108000.0 if is_toll else maxf(wp.distance_m * 100.0 - 2800.0, 500.0)
				spans.append(Vector2(cp_x - 1000.0, cp_x + 1000.0))
	for hx in hazard_zone_x_positions:
		spans.append(Vector2(float(hx) - 900.0, float(hx) + 900.0))
	return _merge_spans(spans)

func _plan_profile_warnings_and_pads(
	state_id: String,
	wp_xs: Array[float],
	feature_spans: Array[Vector2],
	obs_layout: Array[Dictionary]
) -> void:
	_pothole_cluster_warnings.clear()
	_calm_pads.clear()

	# 1. Advance pothole warning signs (25-40 m ahead of each pothole/washout section cluster)
	var profile := IndianRoadProfileDataScript.get_state_profile(state_id)
	var lead_rng: Vector2 = profile.get("pothole_warning_lead_m", Vector2(25.0, 40.0))
	var lead_min := int(lead_rng.x * 100.0)
	var lead_max := int(lead_rng.y * 100.0)
	var bridge_spans := IndianRoadObstacleDirectorScript.get_bridge_spans(state_id)

	var seen_sections: Dictionary = {}
	for h_raw in _terrain_potholes:
		var h: Dictionary = h_raw
		var sec_idx := int(h.get("section_index", -1))
		if seen_sections.has(sec_idx):
			continue
		seen_sections[sec_idx] = true
		var hole_start := float(h.get("x_start", float(h["x"]) - 200.0))
		var best_warn := -1.0
		var best_score := 1e9
		for lead_off in range(lead_min, lead_max + 1, 100):
			var wx := hole_start - float(lead_off)
			if wx < 1000.0 or wx > total_length_px - 2400.0:
				continue
			var blocked := false
			for bsp in bridge_spans:
				var bv: Vector2 = bsp
				if wx >= bv.x and wx <= bv.y:
					blocked = true
					break
			if blocked:
				continue
			for lx in landmark_x_positions:
				if absf(wx - float(lx)) < 480.0:
					blocked = true
					break
			if blocked:
				continue
			for wpx in wp_xs:
				if absf(wx - float(wpx)) < 520.0:
					blocked = true
					break
			if blocked:
				continue
			for fsp in feature_spans:
				if wx >= fsp.x - 180.0 and wx <= fsp.y + 180.0:
					blocked = true
					break
			if blocked:
				continue
			for obs in obs_layout:
				if absf(wx - float(obs["x"])) < 360.0:
					blocked = true
					break
			if blocked:
				continue
			var ideal := absf(float(lead_off) - 3200.0)
			if ideal < best_score:
				best_score = ideal
				best_warn = wx
		if best_warn > 0.0:
			var cnt_in_sec := 0
			for h2_raw in _terrain_potholes:
				if int((h2_raw as Dictionary).get("section_index", -1)) == sec_idx:
					cnt_in_sec += 1
			_pothole_cluster_warnings.append({
				"x": snappedf(best_warn, 1.0),
				"warn_x": snappedf(best_warn, 1.0),
				"lead_pothole_x": float(h["x"]),
				"count": cnt_in_sec,
				"zone_id": String(h.get("zone_id", "")),
			})

	# 2. Calm pads: landmarks (12-16 m), checkpoints (14 m), warning signs (3.2 m), wide props (3.8-5.0 m)
	for lm_d in RoadsideLandmarkRegistry.get_landmarks_for_state(state_id):
		if bool(lm_d.get("is_offshore", false)):
			continue
		var lx := float(lm_d.get("distance_m", 0.0)) * 100.0
		_calm_pads.append({"x": lx, "flat_half": 320.0, "ease": 300.0}) # 12.4m total calm pad

	if active_route != null:
		for wp in active_route.waypoints:
			if wp.waypoint_type == WaypointData.WaypointType.CHECKPOINT:
				var is_toll: bool = wp.get_meta("is_toll_plaza", false) if wp.has_meta("is_toll_plaza") else ("toll" in wp.title.to_lower() or "toll" in wp.subtitle.to_lower())
				var cp_x := 108000.0 if (state_id == "tamil_nadu" and is_toll) else (maxf(wp.distance_m * 100.0 - 2800.0, 500.0) if state_id == "tamil_nadu" else wp.distance_m * 100.0)
				_calm_pads.append({"x": cp_x, "flat_half": 380.0, "ease": 320.0}) # 14.0m checkpoint/toll pad

	for w in _pothole_cluster_warnings:
		_calm_pads.append({"x": float(w["x"]), "flat_half": 120.0, "ease": 260.0})

	for obs in obs_layout:
		var otype_pad := int(obs.get("type", 0))
		if otype_pad == IndianRoadObstacleDirectorScript.ObstacleType.SPEED_BREAKER_SMALL or otype_pad == IndianRoadObstacleDirectorScript.ObstacleType.SPEED_BREAKER_MEDIUM or otype_pad == IndianRoadObstacleDirectorScript.ObstacleType.ROADWORK_BARRICADE:
			_calm_pads.append({"x": float(obs["x"]), "flat_half": 140.0, "ease": 240.0})
		if bool(obs.get("has_warning", false)):
			var wx_obs := float(obs.get("warning_x", float(obs["x"]) - 4600.0))
			_calm_pads.append({"x": wx_obs, "flat_half": 120.0, "ease": 260.0})

	for hz_x in hazard_zone_x_positions:
		_calm_pads.append({"x": float(hz_x), "flat_half": 240.0, "ease": 160.0})

	var prop_pads: Array[Dictionary] = []
	match state_id:
		"tamil_nadu":
			prop_pads = TamilNaduTerrainHelper.plan_scenery_slots(self, landmark_x_positions, _rhythm_sections, _pothole_cluster_warnings, obs_layout)
		"goa":
			prop_pads = GoaTerrainHelper.plan_scenery_slots(self, landmark_x_positions, _rhythm_sections, _pothole_cluster_warnings, obs_layout)
		"kerala":
			prop_pads = KeralaTerrainHelper.plan_scenery_slots(self, landmark_x_positions, _rhythm_sections, _pothole_cluster_warnings, obs_layout)
		"rajasthan":
			prop_pads = RajasthanTerrainHelper.plan_scenery_slots(self, landmark_x_positions, _rhythm_sections, _pothole_cluster_warnings, obs_layout)
		"gujarat":
			prop_pads = GujaratTerrainHelper.plan_scenery_slots(self, landmark_x_positions, _rhythm_sections, _pothole_cluster_warnings, obs_layout)
		"telangana":
			prop_pads = TelanganaTerrainHelper.plan_scenery_slots(self, landmark_x_positions, _rhythm_sections, _pothole_cluster_warnings, obs_layout)
	_calm_pads.append_array(prop_pads)

func _eval_calm_pad_damp(x: float) -> float:
	var damp := 1.0
	for p_raw in _calm_pads:
		var p: Dictionary = p_raw
		var d := absf(x - float(p["x"]))
		var fh := float(p["flat_half"])
		if d <= fh:
			return 0.0
		var ez := float(p["ease"])
		if d < fh + ez:
			var t := (d - fh) / maxf(1.0, ez)
			var w := 0.5 * (1.0 - cos(PI * t))
			damp = minf(damp, w)
	return damp

func _generate_highway_profile() -> void:
	var state_id := active_route.state_id if active_route != null else ""
	var has_profile := IndianRoadProfileDataScript.has_profile(state_id)
	if not has_profile and state_id != "goa" and state_id != "kerala" and state_id != "rajasthan" and state_id != "telangana" and state_id != "tamil_nadu":
		super._generate_highway_profile()
		return

	var step := 20.0 if has_profile else 40.0
	var min_x := -1200.0
	var max_x := total_length_px + 1200.0
	var count := int((max_x - min_x) / step) + 4

	if has_profile:
		_height_cache_min_x = min_x
		_height_cache_step = step
		_height_cache.resize(count)
		_lip_flag_cache.resize(count)
		for i in range(count):
			var px := min_x + float(i) * step
			if px <= 0.0:
				_height_cache[i] = base_y
				_lip_flag_cache[i] = 0
			else:
				var eval_d := _eval_profiled_height_and_flag(state_id, px)
				_height_cache[i] = float(eval_d["y"])
				_lip_flag_cache[i] = 1 if bool(eval_d["is_lip"]) else 0
		var profile := IndianRoadProfileDataScript.get_state_profile(state_id)
		var max_norm_dy := tan(deg_to_rad(float(profile.get("max_slope_deg", 32.0)) - 0.3)) * step
		var max_lip_dy := tan(deg_to_rad(float(profile.get("max_launch_slope_deg", 40.0)) - 0.3)) * step
		for i in range(1, count):
			var cap_dy := max_lip_dy if (_lip_flag_cache[i] == 1 or _lip_flag_cache[i - 1] == 1) else max_norm_dy
			var d := _height_cache[i] - _height_cache[i - 1]
			if absf(d) > cap_dy:
				_height_cache[i] = _height_cache[i - 1] + signf(d) * cap_dy
		for i in range(count - 2, -1, -1):
			var cap_dy := max_lip_dy if (_lip_flag_cache[i] == 1 or _lip_flag_cache[i + 1] == 1) else max_norm_dy
			var d := _height_cache[i] - _height_cache[i + 1]
			if absf(d) > cap_dy:
				_height_cache[i] = _height_cache[i + 1] + signf(d) * cap_dy

	road_points.resize(count)
	for i in range(count):
		var x := min_x + float(i) * step
		var y := _height_cache[i] if has_profile else _calculate_road_height(x)
		road_points[i] = Vector2(x, y)
	road_normals.resize(count)
	for i in range(count):
		var p_prev := road_points[maxi(0, i - 1)]
		var p_next := road_points[mini(count - 1, i + 1)]
		var tangent := (p_next - p_prev).normalized()
		road_normals[i] = Vector2(-tangent.y, tangent.x)

func _calculate_road_height(x: float) -> float:
	if active_route == null:
		return super._calculate_road_height(x)
	var state_id := active_route.state_id
	if IndianRoadProfileDataScript.has_profile(state_id):
		if not _height_cache.is_empty():
			return get_height_at(x)
		return float(_eval_profiled_height_and_flag(state_id, x)["y"])
	if state_id == "kerala":
		return _calculate_kerala_road_height(x)
	if state_id == "rajasthan":
		return _calculate_rajasthan_road_height(x)
	if state_id == "telangana":
		return _calculate_telangana_road_height(x)
	if state_id == "tamil_nadu":
		return _calculate_tamil_nadu_road_height(x)
	if state_id != "goa":
		return super._calculate_road_height(x)

	if x <= 0.0:
		return base_y

	# Smoothly blended section wave amplitude (zero sudden cliff steps across section boundaries)
	var dist_m := x * 0.01
	var t_cent := smoothstep(280.0, 340.0, dist_m)
	var t_east := smoothstep(590.0, 650.0, dist_m)
	var t_south := smoothstep(870.0, 930.0, dist_m)
	var sec_amp := lerpf(0.72, 0.52, t_cent)
	sec_amp = lerpf(sec_amp, 1.08, t_east)
	sec_amp = lerpf(sec_amp, 0.62, t_south)

	var wave1 := sin(x * 0.0011) * (32.0 * sec_amp)
	var wave2 := sin(x * 0.00048) * (22.0 * sec_amp)
	var wave3 := cos(x * 0.0019) * (10.0 * sec_amp)

	var start_blend := clampf(x / 2500.0, 0.0, 1.0)
	start_blend = start_blend * start_blend * (3.0 - 2.0 * start_blend)

	var flatten := 1.0
	for wp in active_route.waypoints:
		var dist_to_wp := absf(x - wp.distance_m * 100.0)
		if dist_to_wp < 650.0:
			var lf := clampf(dist_to_wp / 650.0, 0.0, 1.0)
			lf = lf * lf * (3.0 - 2.0 * lf)
			flatten = minf(flatten, lf)

	# Also flatten smoothly around all Goa landmarks so vehicles drive steadily past them
	for lx in landmark_x_positions:
		var dist_to_lm := absf(x - lx)
		if dist_to_lm < 600.0:
			var lf := clampf(dist_to_lm / 600.0, 0.0, 1.0)
			lf = lf * lf * (3.0 - 2.0 * lf)
			flatten = minf(flatten, lf)

	# East Goa Mollem Forest Stone Bridge (748m - 782m)
	var bridge_elev := 0.0
	var bridge_flatten := 1.0
	if x >= GOA_BRIDGE_START_X and x <= GOA_BRIDGE_END_X:
		if x < GOA_BRIDGE_DECK_START_X:
			var t := (x - GOA_BRIDGE_START_X) / (GOA_BRIDGE_DECK_START_X - GOA_BRIDGE_START_X)
			var s := t * t * (3.0 - 2.0 * t)
			bridge_elev = -28.0 * s
		elif x <= GOA_BRIDGE_DECK_END_X:
			var u := (x - GOA_BRIDGE_DECK_START_X) / (GOA_BRIDGE_DECK_END_X - GOA_BRIDGE_DECK_START_X)
			bridge_elev = -28.0 - sin(u * PI) * 14.0
		else:
			var v := (x - GOA_BRIDGE_DECK_END_X) / (GOA_BRIDGE_END_X - GOA_BRIDGE_DECK_END_X)
			var sv := v * v * (3.0 - 2.0 * v)
			bridge_elev = -28.0 * (1.0 - sv)
		bridge_flatten = 0.0
	elif x >= GOA_BRIDGE_START_X - 500.0 and x < GOA_BRIDGE_START_X:
		bridge_flatten = clampf((GOA_BRIDGE_START_X - x) / 500.0, 0.0, 1.0)
	elif x > GOA_BRIDGE_END_X and x <= GOA_BRIDGE_END_X + 500.0:
		bridge_flatten = clampf((x - GOA_BRIDGE_END_X) / 500.0, 0.0, 1.0)

	var h := base_y + (wave1 + wave2 + wave3) * flatten * start_blend * bridge_flatten + bridge_elev

	return _apply_road_surface_obstacles(x, h)

func _calculate_kerala_road_height(x: float) -> float:
	if x <= 0.0:
		return base_y

	# Smoothly blended Kerala section wave amplitudes across all 9 zones (zero abrupt jumps)
	var dist_m := x * 0.01
	var sec_amp := lerpf(0.55, 0.85, smoothstep(180.0, 225.0, dist_m))
	sec_amp = lerpf(sec_amp, 1.02, smoothstep(380.0, 430.0, dist_m))
	sec_amp = lerpf(sec_amp, 1.16, smoothstep(790.0, 845.0, dist_m))
	sec_amp = lerpf(sec_amp, 1.05, smoothstep(1185.0, 1235.0, dist_m))
	sec_amp = lerpf(sec_amp, 1.18, smoothstep(1385.0, 1435.0, dist_m))

	var wave1 := sin(x * 0.00105) * (34.0 * sec_amp)
	var wave2 := sin(x * 0.00046) * (24.0 * sec_amp)
	var wave3 := cos(x * 0.00180) * (10.0 * sec_amp)

	var start_blend := clampf(x / 2500.0, 0.0, 1.0)
	start_blend = start_blend * start_blend * (3.0 - 2.0 * start_blend)

	var flatten := 1.0
	for wp in active_route.waypoints:
		var dist_to_wp := absf(x - wp.distance_m * 100.0)
		if dist_to_wp < 650.0:
			var lf := clampf(dist_to_wp / 650.0, 0.0, 1.0)
			lf = lf * lf * (3.0 - 2.0 * lf)
			flatten = minf(flatten, lf)

	for lx in landmark_x_positions:
		var dist_to_lm := absf(x - lx)
		if dist_to_lm < 600.0:
			var lf := clampf(dist_to_lm / 600.0, 0.0, 1.0)
			lf = lf * lf * (3.0 - 2.0 * lf)
			flatten = minf(flatten, lf)

	# Playable Neriamangalam 5-Arch Bridge over Periyar River (665m - 745m)
	var bridge_elev := 0.0
	var bridge_flatten := 1.0
	if x >= KER_BRIDGE_START_X and x <= KER_BRIDGE_END_X:
		if x < KER_BRIDGE_DECK_START_X:
			var t := (x - KER_BRIDGE_START_X) / (KER_BRIDGE_DECK_START_X - KER_BRIDGE_START_X)
			var s := t * t * (3.0 - 2.0 * t)
			bridge_elev = -34.0 * s
		elif x <= KER_BRIDGE_DECK_END_X:
			var u := (x - KER_BRIDGE_DECK_START_X) / (KER_BRIDGE_DECK_END_X - KER_BRIDGE_DECK_START_X)
			bridge_elev = -34.0 - sin(u * PI) * 16.0
		else:
			var v := (x - KER_BRIDGE_DECK_END_X) / (KER_BRIDGE_END_X - KER_BRIDGE_DECK_END_X)
			var sv := v * v * (3.0 - 2.0 * v)
			bridge_elev = -34.0 * (1.0 - sv)
		bridge_flatten = 0.0
	elif x >= KER_BRIDGE_START_X - 500.0 and x < KER_BRIDGE_START_X:
		var bt := clampf((KER_BRIDGE_START_X - x) / 500.0, 0.0, 1.0)
		bridge_flatten = bt * bt * (3.0 - 2.0 * bt)
	elif x > KER_BRIDGE_END_X and x <= KER_BRIDGE_END_X + 500.0:
		var bt2 := clampf((x - KER_BRIDGE_END_X) / 500.0, 0.0, 1.0)
		bridge_flatten = bt2 * bt2 * (3.0 - 2.0 * bt2)

	var h := base_y + (wave1 + wave2 + wave3) * flatten * start_blend * bridge_flatten + bridge_elev

	return _apply_road_surface_obstacles(x, h)

func _calculate_rajasthan_road_height(x: float) -> float:
	if x <= 0.0:
		return base_y

	# Smoothly blended desert road wave amplitudes (Jaipur -> Aravalli -> Dunes -> Jodhpur -> Jaisalmer)
	var dist_m := x * 0.01
	var sec_amp := lerpf(0.45, 0.85, smoothstep(215.0, 265.0, dist_m))
	sec_amp = lerpf(sec_amp, 0.72, smoothstep(455.0, 505.0, dist_m))
	sec_amp = lerpf(sec_amp, 0.80, smoothstep(695.0, 745.0, dist_m))
	sec_amp = lerpf(sec_amp, 0.62, smoothstep(935.0, 985.0, dist_m))

	var wave1 := sin(x * 0.00095) * (28.0 * sec_amp)
	var wave2 := sin(x * 0.00042) * (18.0 * sec_amp)
	var wave3 := cos(x * 0.00155) * (8.0 * sec_amp)

	var start_blend := clampf(x / 2500.0, 0.0, 1.0)
	start_blend = start_blend * start_blend * (3.0 - 2.0 * start_blend)

	var flatten := 1.0
	for wp in active_route.waypoints:
		var dist_to_wp := absf(x - wp.distance_m * 100.0)
		if dist_to_wp < 650.0:
			var lf := clampf(dist_to_wp / 650.0, 0.0, 1.0)
			lf = lf * lf * (3.0 - 2.0 * lf)
			flatten = minf(flatten, lf)

	for lx in landmark_x_positions:
		var dist_to_lm := absf(x - lx)
		if dist_to_lm < 600.0:
			var lf := clampf(dist_to_lm / 600.0, 0.0, 1.0)
			lf = lf * lf * (3.0 - 2.0 * lf)
			flatten = minf(flatten, lf)

	var h := base_y + (wave1 + wave2 + wave3) * flatten * start_blend

	return _apply_road_surface_obstacles(x, h)

func _calculate_telangana_road_height(x: float) -> float:
	if x <= 0.0:
		return base_y

	# Smoothly blended Hyderabad city elevation: Old City boulevard -> City Heritage -> Hussain Sagar waterfront -> Golconda hill citadel approach
	var dist_m := x * 0.01
	var sec_amp := lerpf(0.38, 0.65, smoothstep(205.0, 245.0, dist_m))
	sec_amp = lerpf(sec_amp, 0.42, smoothstep(415.0, 455.0, dist_m))
	sec_amp = lerpf(sec_amp, 0.78, smoothstep(665.0, 715.0, dist_m))
	sec_amp = lerpf(sec_amp, 0.56, smoothstep(885.0, 930.0, dist_m))

	var wave1 := sin(x * 0.00090) * (24.0 * sec_amp)
	var wave2 := sin(x * 0.00040) * (15.0 * sec_amp)
	var wave3 := cos(x * 0.00145) * (7.0 * sec_amp)
	# Subtle gentle climb approaching Golconda citadel (~ -36px over final 315m)
	var fort_rise := -36.0 * smoothstep(685.0, 970.0, dist_m)

	var start_blend := clampf(x / 2000.0, 0.0, 1.0)
	start_blend = start_blend * start_blend * (3.0 - 2.0 * start_blend)

	var flatten := 1.0
	for wp in active_route.waypoints:
		var dist_to_wp := absf(x - wp.distance_m * 100.0)
		if dist_to_wp < 550.0:
			var lf := clampf(dist_to_wp / 550.0, 0.0, 1.0)
			lf = lf * lf * (3.0 - 2.0 * lf)
			flatten = minf(flatten, lf)

	for lx in landmark_x_positions:
		var dist_to_lm := absf(x - lx)
		if dist_to_lm < 480.0:
			var lf := clampf(dist_to_lm / 480.0, 0.0, 1.0)
			lf = lf * lf * (3.0 - 2.0 * lf)
			flatten = minf(flatten, lf)

	var h := base_y + fort_rise + (wave1 + wave2 + wave3) * flatten * start_blend

	return _apply_road_surface_obstacles(x, h)

func _eval_profiled_height_and_flag(state_id: String, x: float) -> Dictionary:
	if x <= 0.0:
		return {"y": base_y, "is_lip": false}

	var sec_res := IndianRoadProfileDataScript.eval_sections_at(_rhythm_sections, x)
	var dy := float(sec_res["dy"])
	var is_lip := bool(sec_res["is_lip"])
	var in_feature := bool(sec_res["in_feature"])

	var start_blend := smoothstep(1800.0, 2700.0, x)
	var finish_blend := 1.0 - smoothstep(total_length_px - 3600.0, total_length_px - 2200.0, x)

	var bridge_elev := 0.0
	var bridge_flatten := 1.0
	if state_id == "tamil_nadu":
		if x >= 2500.0 and x <= 8500.0:
			if x < 3500.0:
				bridge_elev = -75.0 * smoothstep(2500.0, 3500.0, x)
			elif x <= 7500.0:
				var u := (x - 3500.0) / 4000.0
				bridge_elev = -75.0 - sin(u * PI) * 18.0
			else:
				bridge_elev = -75.0 * (1.0 - smoothstep(7500.0, 8500.0, x))
			bridge_flatten = 0.0
		elif x >= 1600.0 and x < 2500.0:
			bridge_flatten = smoothstep(2500.0, 1600.0, x)
		elif x > 8500.0 and x <= 9400.0:
			bridge_flatten = smoothstep(8500.0, 9400.0, x)
	elif state_id == "goa":
		if x >= GOA_BRIDGE_START_X and x <= GOA_BRIDGE_END_X:
			if x < GOA_BRIDGE_DECK_START_X:
				bridge_elev = -28.0 * smoothstep(GOA_BRIDGE_START_X, GOA_BRIDGE_DECK_START_X, x)
			elif x <= GOA_BRIDGE_DECK_END_X:
				var u_goa := (x - GOA_BRIDGE_DECK_START_X) / (GOA_BRIDGE_DECK_END_X - GOA_BRIDGE_DECK_START_X)
				bridge_elev = -28.0 - sin(u_goa * PI) * 14.0
			else:
				bridge_elev = -28.0 * (1.0 - smoothstep(GOA_BRIDGE_DECK_END_X, GOA_BRIDGE_END_X, x))
			bridge_flatten = 0.0
		elif x >= GOA_BRIDGE_START_X - 900.0 and x < GOA_BRIDGE_START_X:
			bridge_flatten = smoothstep(GOA_BRIDGE_START_X, GOA_BRIDGE_START_X - 900.0, x)
		elif x > GOA_BRIDGE_END_X and x <= GOA_BRIDGE_END_X + 900.0:
			bridge_flatten = smoothstep(GOA_BRIDGE_END_X, GOA_BRIDGE_END_X + 900.0, x)
	elif state_id == "kerala":
		if x >= KER_BRIDGE_START_X and x <= KER_BRIDGE_END_X:
			if x < KER_BRIDGE_DECK_START_X:
				bridge_elev = -34.0 * smoothstep(KER_BRIDGE_START_X, KER_BRIDGE_DECK_START_X, x)
			elif x <= KER_BRIDGE_DECK_END_X:
				var u_ker := (x - KER_BRIDGE_DECK_START_X) / (KER_BRIDGE_DECK_END_X - KER_BRIDGE_DECK_START_X)
				bridge_elev = -34.0 - sin(u_ker * PI) * 16.0
			else:
				bridge_elev = -34.0 * (1.0 - smoothstep(KER_BRIDGE_DECK_END_X, KER_BRIDGE_END_X, x))
			bridge_flatten = 0.0
		elif x >= KER_BRIDGE_START_X - 900.0 and x < KER_BRIDGE_START_X:
			bridge_flatten = smoothstep(KER_BRIDGE_START_X, KER_BRIDGE_START_X - 900.0, x)
		elif x > KER_BRIDGE_END_X and x <= KER_BRIDGE_END_X + 900.0:
			bridge_flatten = smoothstep(KER_BRIDGE_END_X, KER_BRIDGE_END_X + 900.0, x)
	elif state_id == "telangana":
		# Preserve subtle steady climb approaching Golconda Citadel
		bridge_elev = -36.0 * smoothstep(685.0, 970.0, x * 0.01)

	var pad_damp := 1.0 if in_feature else _eval_calm_pad_damp(x)
	var h := base_y + bridge_elev + dy * pad_damp * start_blend * finish_blend * bridge_flatten
	return {"y": _apply_road_surface_obstacles(x, h), "is_lip": is_lip}

func _calculate_tamil_nadu_road_height(x: float) -> float:
	if not _height_cache.is_empty():
		return get_height_at(x)
	return float(_eval_profiled_height_and_flag("tamil_nadu", x)["y"])

func debug_print_sections() -> void:
	print("\n=== INDIAN ROADS RHYTHM SECTIONS (%s) ===" % (active_route.state_id if active_route != null else "unknown"))
	for s_raw in _rhythm_sections:
		var s: Dictionary = s_raw
		print("  [%02d] %.1f-%.1f m | zone=%-23s | feat=%-15s %s | roll_lam=%.1fm amp=%.0fpx" % [
			int(s["index"]),
			float(s["min_m"]),
			float(s["max_m"]),
			String(s["zone_id"]),
			String(s["feature_name"]),
			str(s["feature_m"]),
			float(s.get("roller_lambda_m", 0.0)),
			float(s.get("roller_amp_px", 0.0)),
		])

func toggle_debug_height_overlay() -> void:
	_debug_overlay_visible = not _debug_overlay_visible
	if _debug_overlay_visible:
		if not is_instance_valid(_debug_overlay):
			_debug_overlay = Node2D.new()
			_debug_overlay.name = "DebugHeightOverlay"
			_debug_overlay.z_index = 40
			_debug_overlay.draw.connect(_draw_debug_height_overlay)
			add_child(_debug_overlay)
		_debug_overlay.visible = true
		_debug_overlay.queue_redraw()
	elif is_instance_valid(_debug_overlay):
		_debug_overlay.visible = false

func _draw_debug_height_overlay() -> void:
	if not is_instance_valid(_debug_overlay) or road_points.size() < 2:
		return
	_debug_overlay.draw_polyline(road_points, Color(0.1, 0.95, 1.0, 0.9), 3.0, true)
	for h_raw in _terrain_potholes:
		var h: Dictionary = h_raw
		var hx := float(h["x"])
		_debug_overlay.draw_circle(Vector2(hx, get_height_at(hx)), 8.0, Color(1.0, 0.35, 0.1, 0.95))
	for p_raw in _calm_pads:
		var p: Dictionary = p_raw
		var px := float(p["x"])
		var py := get_height_at(px)
		_debug_overlay.draw_line(Vector2(px - float(p["flat_half"]), py - 12.0), Vector2(px + float(p["flat_half"]), py - 12.0), Color(0.2, 1.0, 0.35, 0.85), 3.0)

## PERF: number of road points per collision chunk (~4000px per chunk).
const COLLISION_CHUNK_POINTS := 100

func _build_collision() -> void:
	if not is_instance_valid(collision_poly) or road_points.is_empty():
		return

	# PERF: The road used to be ONE CollisionPolygon2D with 3000-4500 vertices. Godot's convex
	# decomposition of a polygon that size is super-linear (0.25s-0.9s stall at route start).
	# We now split the exact same solid into ~4000px CollisionPolygon2D chunks on the same
	# StaticBody2D. Neighbouring chunks share their boundary road vertex, so the top surface the
	# wheels touch is identical, point for point, to the old single polygon.
	var static_body_node := collision_poly.get_parent()
	for child in static_body_node.get_children():
		if child != collision_poly and child is CollisionPolygon2D and String(child.name).begins_with("RoadCollisionChunk_"):
			static_body_node.remove_child(child)
			child.queue_free()
	collision_poly.polygon = PackedVector2Array()

	var bottom := base_y + bottom_depth + 500.0
	var n := road_points.size()
	if n < 2:
		return
	var step_px := maxf(10.0, road_points[1].x - road_points[0].x)
	var chunk_pts := maxi(50, int(roundf(4000.0 / step_px)))
	var i0 := 0
	var chunk_idx := 0
	while i0 < n - 1:
		var i1 := mini(i0 + chunk_pts, n - 1)
		var poly := road_points.slice(i0, i1 + 1)
		poly.append(Vector2(road_points[i1].x, bottom))
		poly.append(Vector2(road_points[i0].x, bottom))
		var chunk := CollisionPolygon2D.new()
		chunk.name = "RoadCollisionChunk_%03d" % chunk_idx
		chunk.polygon = poly
		static_body_node.add_child(chunk)
		chunk_idx += 1
		i0 = i1

## Total number of vertices across all road collision chunks (diagnostics / tests).
func get_collision_point_count() -> int:
	var total := 0
	if not is_instance_valid(collision_poly):
		return 0
	for child in collision_poly.get_parent().get_children():
		if child is CollisionPolygon2D:
			total += (child as CollisionPolygon2D).polygon.size()
	return total

func _spawn_waypoints() -> void:
	if active_route == null or not is_instance_valid(waypoints_container):
		return

	for wp in active_route.waypoints:
		var wp_x := wp.distance_m * 100.0
		var wp_y := get_height_at(wp_x)
		var spawn_pos := Vector2(wp_x, wp_y)

		match wp.waypoint_type:
			WaypointData.WaypointType.CHECKPOINT:
				var is_tn: bool = active_route != null and active_route.state_id == "tamil_nadu"
				var is_toll: bool = wp.get_meta("is_toll_plaza", false) if wp.has_meta("is_toll_plaza") else false
				if is_tn and not wp.has_meta("is_toll_plaza"):
					is_toll = ("toll" in wp.title.to_lower()) or ("toll" in wp.subtitle.to_lower())

				var cp := CheckpointV2Scene.instantiate() as IndianCheckpointV2
				cp.waypoint = wp
				cp.is_toll_plaza = is_toll

				var cp_x := wp_x
				if is_tn:
					if not is_toll:
						# Place city checkpoint arch 28m (2800px) before landmark so there is zero overlap
						cp_x = maxf(wp_x - 2800.0, 500.0)
					else:
						# Paranur Highway Toll Plaza at 1080m (before Mahabalipuram Shore Temple at 1135m)
						cp_x = 108000.0

				var cp_y := get_height_at(cp_x)
				cp.global_position = Vector2(cp_x, cp_y)
				cp.checkpoint_cleared.connect(func(id, w): checkpoint_cleared.emit(id, w))
				waypoints_container.add_child(cp)

			WaypointData.WaypointType.LANDMARK, WaypointData.WaypointType.START:
				# Skip spawning redundant LandmarkV2 trigger when a RoadsideLandmark sits at the same stop (< 12m),
				# preventing duplicate discovery rewards & toasts while preserving RoadsideLandmark HUD visuals.
				var skip_dup_trigger := false
				if wp.waypoint_type == WaypointData.WaypointType.LANDMARK and active_route != null:
					for lm_chk in RoadsideLandmarkRegistry.get_landmarks_for_state(active_route.state_id):
						if absf(float(lm_chk.get("distance_m", -999.0)) - wp.distance_m) <= 12.0:
							skip_dup_trigger = true
							break
				if not skip_dup_trigger:
					var lm := LandmarkV2Scene.instantiate() as IndianLandmarkV2
					lm.waypoint = wp
					lm.global_position = spawn_pos
					lm.landmark_reached.connect(func(id, w): landmark_reached.emit(id, w))
					waypoints_container.add_child(lm)

			WaypointData.WaypointType.DESTINATION:
				var fin := FinishArchV2Scene.instantiate() as IndianFinishArchV2
				fin.waypoint = wp
				fin.global_position = spawn_pos
				fin.destination_reached.connect(func(id, w): destination_reached.emit(id, w))
				waypoints_container.add_child(fin)
				if active_route != null and active_route.state_id == "goa":
					var arch_spr := fin.get_node_or_null("ArchSprite") as Sprite2D
					var goa_arch_tex := _load_tex("res://assets/indian_locations/goa/v3/props/prop_goa_arch_welcome.png")
					if is_instance_valid(arch_spr) and goa_arch_tex:
						arch_spr.texture = goa_arch_tex
						var ah := float(goa_arch_tex.get_height())
						if ah > 0.0:
							var sc := 240.0 / ah
							arch_spr.scale = Vector2(sc, sc)
							arch_spr.position = Vector2(0.0, -120.0)
					var city_lbl := fin.get_node_or_null("CityLabel") as Label
					if is_instance_valid(city_lbl):
						city_lbl.position.y = -255.0
					var sub_lbl := fin.get_node_or_null("SubtitleLabel") as Label
					if is_instance_valid(sub_lbl):
						sub_lbl.offset_top = -178.0
						sub_lbl.offset_bottom = -154.0
						sub_lbl.text = "GOA ROUTE COMPLETE"
				elif active_route != null and active_route.state_id == "kerala":
					var arch_spr := fin.get_node_or_null("ArchSprite") as Sprite2D
					var ker_arch_tex := _load_tex("res://assets/indian_locations/kerala/v3/props/prop_kerala_arch_munnar.png")
					if is_instance_valid(arch_spr) and ker_arch_tex:
						arch_spr.texture = ker_arch_tex
						var ah := float(ker_arch_tex.get_height())
						if ah > 0.0:
							var sc := 240.0 / ah
							arch_spr.scale = Vector2(sc, sc)
							arch_spr.position = Vector2(0.0, -120.0)
					var city_lbl := fin.get_node_or_null("CityLabel") as Label
					if is_instance_valid(city_lbl):
						city_lbl.text = "WELCOME TO MUNNAR"
						city_lbl.position.y = -265.0
					var sub_lbl := fin.get_node_or_null("SubtitleLabel") as Label
					if is_instance_valid(sub_lbl):
						sub_lbl.offset_top = -178.0
						sub_lbl.offset_bottom = -154.0
						sub_lbl.text = "KOCHI → MUNNAR"
				elif active_route != null and active_route.state_id == "rajasthan":
					var arch_spr := fin.get_node_or_null("ArchSprite") as Sprite2D
					var rj_arch_tex := _load_tex("res://assets/indian_locations/rajasthan/v3/props/prop_rajasthan_arch_jaisalmer.png")
					if is_instance_valid(arch_spr) and rj_arch_tex:
						arch_spr.texture = rj_arch_tex
						var ah := float(rj_arch_tex.get_height())
						if ah > 0.0:
							var sc := 240.0 / ah
							arch_spr.scale = Vector2(sc, sc)
							arch_spr.position = Vector2(0.0, -120.0)
					var city_lbl := fin.get_node_or_null("CityLabel") as Label
					if is_instance_valid(city_lbl):
						city_lbl.text = "WELCOME TO JAISALMER"
						city_lbl.position.y = -265.0
					var sub_lbl := fin.get_node_or_null("SubtitleLabel") as Label
					if is_instance_valid(sub_lbl):
						sub_lbl.offset_top = -178.0
						sub_lbl.offset_bottom = -154.0
						sub_lbl.text = "JAIPUR → JAISALMER"
				elif active_route != null and active_route.state_id == "telangana":
					var arch_spr := fin.get_node_or_null("ArchSprite") as Sprite2D
					var tg_arch_tex := _load_tex("res://assets/backgrounds/telangana/props/prop_hyd_arch_golconda.png")
					if is_instance_valid(arch_spr) and tg_arch_tex:
						arch_spr.texture = tg_arch_tex
						var ah := float(tg_arch_tex.get_height())
						if ah > 0.0:
							var sc := 240.0 / ah
							arch_spr.scale = Vector2(sc, sc)
							arch_spr.position = Vector2(0.0, -120.0)
					var city_lbl := fin.get_node_or_null("CityLabel") as Label
					if is_instance_valid(city_lbl):
						city_lbl.text = "WELCOME TO GOLCONDA FORT"
						city_lbl.position.y = -265.0
					var sub_lbl := fin.get_node_or_null("SubtitleLabel") as Label
					if is_instance_valid(sub_lbl):
						sub_lbl.offset_top = -176.0
						sub_lbl.offset_bottom = -152.0
						sub_lbl.add_theme_font_size_override("font_size", 11)
						sub_lbl.text = "HYDERABAD → GOLCONDA"
				elif active_route != null and active_route.state_id == "tamil_nadu":
					var arch_spr := fin.get_node_or_null("ArchSprite") as Sprite2D
					var tn_arch_tex := _load_tex("res://assets/indian_locations/tamil_nadu/v3/props/prop_tn_arch_chennai.png")
					if is_instance_valid(arch_spr) and tn_arch_tex:
						arch_spr.texture = tn_arch_tex
						var ah := float(tn_arch_tex.get_height())
						if ah > 0.0:
							var sc := 240.0 / ah
							arch_spr.scale = Vector2(sc, sc)
							arch_spr.position = Vector2(0.0, -120.0)
					var city_lbl := fin.get_node_or_null("CityLabel") as Label
					if is_instance_valid(city_lbl):
						city_lbl.text = "WELCOME TO CHENNAI!"
						city_lbl.position.y = -265.0
					var sub_lbl := fin.get_node_or_null("SubtitleLabel") as Label
					if is_instance_valid(sub_lbl):
						sub_lbl.offset_top = -157.0
						sub_lbl.offset_bottom = -133.0
						sub_lbl.text = "KANYAKUMARI → CHENNAI"

func _spawn_roadside_props() -> void:
	if not is_instance_valid(props_container):
		return

	var state_id := active_route.state_id if active_route != null else "tamil_nadu"
	landmark_x_positions.clear()

	# 1. Spawn Curated Famous Roadside Landmarks (The Central Tourism Attraction)
	var landmarks: Array[Dictionary] = RoadsideLandmarkRegistry.get_landmarks_for_state(state_id)
	for lm_data in landmarks:
		var lm_dist_m: float = lm_data.get("distance_m", 0.0)
		var lm_x: float = lm_dist_m * 100.0
		var is_dest_lm: bool = bool(lm_data.get("is_destination", false))
		if lm_x <= 400.0 or (not is_dest_lm and lm_x >= total_length_px - 400.0) or lm_x > total_length_px:
			continue

		var lm_y := get_height_at(lm_x)
		var lm: Node2D = RoadsideLandmarkScene.instantiate()
		if lm:
			lm.landmark_id = lm_data.get("id", "")
			lm.placement_category = lm_data.get("placement_category", "roadside_landmark")
			lm.state_id = state_id
			lm.place_name = lm_data.get("name", "")
			lm.location_district = lm_data.get("district", "")
			lm.landmark_category = lm_data.get("category", "medium_monument")
			lm.route_segment = lm_data.get("route_segment", "")
			lm.classification = lm_data.get("classification", "hero_landmark")
			lm.visual_asset_path = lm_data.get("asset", "")
			lm.target_height = lm_data.get("target_height", 240.0)
			lm.target_width = lm_data.get("target_width", 0.0)
			lm.is_offshore = lm_data.get("is_offshore", false)
			lm.show_signboard = lm_data.get("show_sign", true)
			lm.coins_reward = lm_data.get("coins_reward", 50)
			lm.ground_offset_y = lm_data.get("ground_offset_y", 0.0)
			lm.global_position = Vector2(lm_x, lm_y)
			if lm.has_signal("landmark_discovered"):
				var reward_coins: int = lm.coins_reward
				var lm_dist: float = lm_data.get("distance_m", 0.0)
				lm.landmark_discovered.connect(func(l_id: String, p_name: String):
					var wp_mock := WaypointData.new()
					wp_mock.id = l_id
					wp_mock.title = p_name
					wp_mock.distance_m = lm_dist
					wp_mock.announcement_text = "DISCOVERED: " + p_name.to_upper()
					wp_mock.coins_reward = reward_coins
					landmark_reached.emit(l_id, wp_mock)
				)
			props_container.add_child(lm)
			landmark_x_positions.append(lm_x)

	# 1.5 Spawn Kanyakumari Glass Bridge playable ocean structure (Tamil Nadu Hero Feature)
	if state_id == "tamil_nadu":
		var bridge: Node2D = KanyakumariGlassBridgeScene.instantiate()
		if bridge:
			if bridge.has_method("setup_bridge"):
				bridge.setup_bridge(self)
			props_container.add_child(bridge)

	# 1.75 Spawn unified Indian National Highway-inspired Direction, Location, Info & Warning signs across all 6 states
	IndianRoadSignBoardScript.spawn_route_signage(self, state_id, active_route, landmark_x_positions)

	# Helper check to ensure props/signs never clash with landmarks or bridge spans
	if state_id == "goa":
		GoaTerrainHelper.spawn_goa_scenery(self, landmark_x_positions)
		var goa_rng := RandomNumberGenerator.new()
		goa_rng.seed = 20261128
		_populate_pickups_and_coins(total_length_px, state_id, goa_rng)
		GoaTerrainHelper.finalize_pickup_chunks(self)
		if has_meta("indian_obstacle_layout"):
			IndianRoadObstacleDirectorScript.spawn_obstacles(self, state_id, get_meta("indian_obstacle_layout"))
		return
	elif state_id == "kerala":
		KeralaTerrainHelper.spawn_kerala_scenery(self, landmark_x_positions)
		var ker_rng := RandomNumberGenerator.new()
		ker_rng.seed = 20261130
		_populate_pickups_and_coins(total_length_px, state_id, ker_rng)
		KeralaTerrainHelper.finalize_pickup_chunks(self)
		if has_meta("indian_obstacle_layout"):
			IndianRoadObstacleDirectorScript.spawn_obstacles(self, state_id, get_meta("indian_obstacle_layout"))
		return
	elif state_id == "rajasthan":
		RajasthanTerrainHelper.spawn_rajasthan_scenery(self, landmark_x_positions)
		var rj_rng := RandomNumberGenerator.new()
		rj_rng.seed = 20261128
		_populate_pickups_and_coins(total_length_px, state_id, rj_rng)
		RajasthanTerrainHelper.finalize_pickup_chunks(self)
		if has_meta("indian_obstacle_layout"):
			IndianRoadObstacleDirectorScript.spawn_obstacles(self, state_id, get_meta("indian_obstacle_layout"))
		return
	elif state_id == "telangana":
		TelanganaTerrainHelper.spawn_telangana_scenery(self, landmark_x_positions)
		var tg_rng := RandomNumberGenerator.new()
		tg_rng.seed = 20261128
		_populate_pickups_and_coins(total_length_px, state_id, tg_rng)
		TelanganaTerrainHelper.finalize_pickup_chunks(self)
		if has_meta("indian_obstacle_layout"):
			IndianRoadObstacleDirectorScript.spawn_obstacles(self, state_id, get_meta("indian_obstacle_layout"))
		return
	elif state_id == "tamil_nadu":
		TamilNaduTerrainHelper.spawn_tamil_nadu_scenery(self, landmark_x_positions)
		var tn_rng := RandomNumberGenerator.new()
		tn_rng.seed = 20261129
		_populate_pickups_and_coins(total_length_px, state_id, tn_rng)
		TamilNaduTerrainHelper.finalize_pickup_chunks(self)
		if has_meta("indian_obstacle_layout"):
			IndianRoadObstacleDirectorScript.spawn_obstacles(self, state_id, get_meta("indian_obstacle_layout"))
		return
	elif state_id == "gujarat":
		GujaratTerrainHelper.spawn_gujarat_scenery(self, landmark_x_positions)
		var gj_rng := RandomNumberGenerator.new()
		gj_rng.seed = 20261124
		_populate_pickups_and_coins(total_length_px, state_id, gj_rng)
		GujaratTerrainHelper.finalize_pickup_chunks(self)
		if has_meta("indian_obstacle_layout"):
			IndianRoadObstacleDirectorScript.spawn_obstacles(self, state_id, get_meta("indian_obstacle_layout"))
		return

	var is_clear := func(check_x: float, min_gap: float = 1200.0) -> bool:
		for lx in landmark_x_positions:
			if absf(check_x - lx) < min_gap:
				return false
		if state_id == "tamil_nadu" and check_x >= 2400.0 and check_x <= 8600.0:
			return false
		return true

	# 2. Warning signs handled by IndianRoadSignBoard.spawn_route_signage
	var tex_barricade := _load_tex("res://assets/indian_roads/visual_upgrade_v2/indian_road_barricade_yellow_black.png")
	var tex_cone := _load_tex("res://assets/indian_roads/visual_upgrade_v2/indian_traffic_cone.png")
	var tex_guardrail := _load_tex("res://assets/indian_roads/visual_upgrade_v2/indian_guardrail_concrete.png")
	var tex_milestone := _load_tex("res://assets/indian_roads/visual_upgrade_v2/indian_roadside_milestone_km.png")

	# 3. Road Work / Hazard zone markers
	for hz_x in hazard_zone_x_positions:
		if is_clear.call(hz_x):
			if tex_cone:
				for cone_off: float in [-1800.0, -900.0, 900.0, 1800.0]:
					var cx: float = hz_x + cone_off
					if is_clear.call(cx, 300.0):
						_add_roadside_sprite(tex_cone, 32.0, cx, get_height_at(cx), -1)
			if tex_barricade:
				_add_roadside_sprite(tex_barricade, 55.0, hz_x, get_height_at(hz_x), -1)

	# 4. Load State-Specific Asset Palettes for Supporting Scenery
	var buildings: Array[Texture2D] = _load_textures_in_folder("res://assets/indian_locations/%s/buildings/" % state_id)
	var shops: Array[Texture2D] = _load_textures_in_folder("res://assets/indian_locations/%s/shops/" % state_id)
	var vegetation: Array[Texture2D] = _load_textures_in_folder("res://assets/indian_locations/%s/vegetation/" % state_id)
	var props: Array[Texture2D] = _load_textures_in_folder("res://assets/indian_locations/%s/roadside_props/" % state_id)

	if buildings.is_empty():
		buildings = _load_textures_in_folder("res://assets/indian_locations/tamil_nadu/buildings/")
	if shops.is_empty():
		shops = _load_textures_in_folder("res://assets/indian_locations/tamil_nadu/shops/")
	if vegetation.is_empty():
		vegetation = _load_textures_in_folder("res://assets/indian_locations/tamil_nadu/vegetation/")
	if props.is_empty():
		props = _load_textures_in_folder("res://assets/indian_locations/tamil_nadu/roadside_props/")

	var rng := RandomNumberGenerator.new()
	rng.seed = 20261114 + state_id.hash()

	var current_x := 800.0
	var last_bldg_idx := -1
	var last_tree_idx := -1

	# Organically populate highway with varied architecture, vegetation, and props
	# Landmark proximity clears heavy clumping so monuments stand out grandly
	while current_x < total_length_px - 800.0:
		var norm_pos: float = current_x / total_length_px
		var y := get_height_at(current_x)

		# Ensure clear visual breathing room around all famous landmarks and checkpoint arches
		var is_near_landmark := false
		for lx in landmark_x_positions:
			if absf(current_x - lx) < 1100.0:
				is_near_landmark = true
				break
		if not is_near_landmark and active_route != null:
			for wp in active_route.waypoints:
				var wp_x := wp.distance_m * 100.0
				if absf(current_x - wp_x) < 1100.0 or absf(current_x - (wp_x - 2800.0)) < 900.0:
					is_near_landmark = true
					break

		if is_near_landmark:
			current_x += 1050.0
			continue

		# For Tamil Nadu: Keep ocean glass bridge span clear of terrestrial cottages, shops, and trees
		if state_id == "tamil_nadu" and current_x >= 2400.0 and current_x <= 8600.0:
			current_x += 600.0
			continue

		var roll := rng.randf()

		# Zone-specific texture selection for Tamil Nadu (13 regional environments)
		var active_buildings := buildings
		var active_vegetation := vegetation
		var active_shops := shops
		var active_props := props

		if state_id == "tamil_nadu":
			var zone_idx: int = clampi(int(current_x / 10000.0), 0, 12)
			match zone_idx:
				0: # TN-01 Kanyakumari (Coastal)
					active_buildings = _filter_by_name(buildings, ["coastal", "cottage"])
					active_vegetation = _filter_by_name(vegetation, ["coconut", "bougainvillea"])
					active_props = _filter_by_name(props, ["boat", "kolam"])
				1: # TN-02 Nagercoil (Coconut groves & Travancore)
					active_vegetation = _filter_by_name(vegetation, ["coconut", "banana"])
					active_shops = _filter_by_name(shops, ["coconut", "tea"])
				2: # TN-03 Tirunelveli (Thamirabarani plains)
					active_vegetation = _filter_by_name(vegetation, ["palmyra", "neem"])
					active_props = _filter_by_name(props, ["bullock"])
					active_shops = _filter_by_name(shops, ["tea"])
				3: # TN-04 Kovilpatti (Semi-dry candy junction)
					active_vegetation = _filter_by_name(vegetation, ["palmyra", "neem"])
					active_shops = _filter_by_name(shops, ["potti", "tea"])
				4: # TN-05 Virudhunagar (Agricultural basin)
					active_buildings = _filter_by_name(buildings, ["thatched", "cottage"])
					active_vegetation = _filter_by_name(vegetation, ["neem"])
					active_props = _filter_by_name(props, ["bullock"])
				5: # TN-06 Madurai (Temple city urban)
					active_buildings = _filter_by_name(buildings, ["agraharam", "temple_residence"])
					active_shops = _filter_by_name(shops, ["poo_kadai", "tea"])
				6: # TN-07 Melur (Granite hills & transition)
					active_vegetation = _filter_by_name(vegetation, ["banyan", "bougainvillea"])
					active_shops = _filter_by_name(shops, ["tea", "potti"])
				7: # TN-08 Tiruchirappalli (Cauvery river & mansions)
					active_buildings = _filter_by_name(buildings, ["chettinad", "temple_residence"])
					active_shops = _filter_by_name(shops, ["poo_kadai", "tea"])
				8: # TN-09 Perambalur (Agricultural highway)
					active_vegetation = _filter_by_name(vegetation, ["neem", "banyan"])
					active_buildings = _filter_by_name(buildings, ["thatched"])
				9: # TN-10 Villupuram (Highway junction)
					active_shops = _filter_by_name(shops, ["tea", "potti"])
					active_vegetation = _filter_by_name(vegetation, ["banyan", "neem"])
				10: # TN-11 Tindivanam (Tamarind belt)
					active_vegetation = _filter_by_name(vegetation, ["banyan", "neem"])
					active_shops = _filter_by_name(shops, ["tea"])
				11: # TN-12 Chengalpattu (Suburban & coastal approach)
					active_buildings = _filter_by_name(buildings, ["modern_terrace"])
					active_vegetation = _filter_by_name(vegetation, ["bougainvillea", "coconut"])
				12: # TN-13 Chennai (Metropolitan destination)
					active_buildings = _filter_by_name(buildings, ["modern_terrace", "chettinad"])
					active_props = _filter_by_name(props, ["kolam"])

		# Only spawn village buildings at start/end settlement zones to eliminate repetitive housing
		var is_settlement_zone: bool = (norm_pos < 0.18 or norm_pos > 0.85 or (state_id == "tamil_nadu" and (int(current_x / 10000.0) in [0, 5, 7, 11, 12])))

		if is_settlement_zone and roll < 0.35 and not active_buildings.is_empty():
			# Place architectural building (Z-index -3, behind road) with generous spacing
			var b_idx: int = rng.randi() % active_buildings.size()
			if b_idx == last_bldg_idx and active_buildings.size() > 1:
				b_idx = (b_idx + 1) % active_buildings.size()
			last_bldg_idx = b_idx

			var b_tex: Texture2D = active_buildings[b_idx]
			var b_height: float = rng.randf_range(145.0, 175.0)
			_add_roadside_sprite(b_tex, b_height, current_x, y, -3)

			# Small shrub accent
			if rng.randf() < 0.40 and not active_vegetation.is_empty():
				var shrub_tex: Texture2D = active_vegetation[rng.randi() % active_vegetation.size()]
				_add_roadside_sprite(shrub_tex, 85.0, current_x + 95.0, get_height_at(current_x + 95.0), -2)

			current_x += rng.randf_range(800.0, 1150.0)

		elif roll < 0.72 and not active_vegetation.is_empty():
			# Place regional tree or vegetation variant with organic natural clustering
			var t_idx: int = rng.randi() % active_vegetation.size()
			if t_idx == last_tree_idx and active_vegetation.size() > 1:
				t_idx = (t_idx + 1) % active_vegetation.size()
			last_tree_idx = t_idx

			var t_tex: Texture2D = active_vegetation[t_idx]
			var base_tree_h: float = 215.0 if "tall" in t_tex.resource_path or "palm" in t_tex.resource_path else 170.0
			var tree_height: float = base_tree_h * rng.randf_range(0.85, 1.18)
			_add_roadside_sprite(t_tex, tree_height, current_x, y, -2)

			# 35% chance to spawn an organic companion tree forming a natural grove, followed by a scenic gap
			if rng.randf() < 0.35 and active_vegetation.size() > 1:
				var comp_idx := (t_idx + 1) % active_vegetation.size()
				var comp_tex: Texture2D = active_vegetation[comp_idx]
				var comp_x: float = current_x + rng.randf_range(95.0, 150.0)
				var comp_h: float = tree_height * rng.randf_range(0.78, 0.96)
				_add_roadside_sprite(comp_tex, comp_h, comp_x, get_height_at(comp_x), -2)
				current_x += rng.randf_range(1100.0, 1550.0) # Reveal scenic distant horizon
			else:
				current_x += rng.randf_range(800.0, 1250.0)

		elif roll < 0.88 and not active_shops.is_empty():
			# Place roadside local shop / market kiosk (Z-index -1)
			var s_idx: int = rng.randi() % active_shops.size()
			var s_tex: Texture2D = active_shops[s_idx]
			_add_roadside_sprite(s_tex, 95.0, current_x, y, -1)
			current_x += rng.randf_range(750.0, 1100.0)

		else:
			# Place authentic cultural prop (Z-index -1, behind vehicle)
			# All milestone and mark boards removed for clean scenic roadside view
			if not active_props.is_empty():
				var p_idx: int = rng.randi() % active_props.size()
				var p_tex: Texture2D = active_props[p_idx]
				_add_roadside_sprite(p_tex, 75.0, current_x, y, -1)
			elif not active_shops.is_empty():
				var s_idx: int = rng.randi() % active_shops.size()
				var s_tex: Texture2D = active_shops[s_idx]
				_add_roadside_sprite(s_tex, 85.0, current_x, y, -1)
			current_x += rng.randf_range(650.0, 1000.0)

		# Add guardrail on steep slope variations (Z-index -1)
		if absf(get_height_at(current_x + 60.0) - y) > 2.5 and tex_guardrail:
			_add_roadside_sprite(tex_guardrail, 36.0, current_x, y, -1)

	# 5. Populate structured coins and fuel canister pickups
	_populate_pickups_and_coins(total_length_px, state_id, rng)
	if has_meta("indian_obstacle_layout"):
		IndianRoadObstacleDirectorScript.spawn_obstacles(self, state_id, get_meta("indian_obstacle_layout"))

func _populate_pickups_and_coins(total_len: float, state_id: String, rng: RandomNumberGenerator) -> void:
	var pickup_x := 1000.0
	var next_fuel_x := 6500.0
	var obs_xs: Array[float] = []
	if has_meta("indian_obstacle_layout"):
		for obs in get_meta("indian_obstacle_layout"):
			obs_xs.append(float(obs.get("x", -99999.0)))

	while pickup_x < total_len - 1200.0:
		# Don't place inside ocean bridge span on Tamil Nadu
		if state_id == "tamil_nadu" and pickup_x >= 2400.0 and pickup_x <= 8600.0:
			pickup_x += 600.0
			continue

		# Check if near landmark
		var near_lm := false
		for lx in landmark_x_positions:
			if absf(pickup_x - lx) < 550.0:
				near_lm = true
				break
		if near_lm:
			pickup_x += 500.0
			continue

		# Check if near road obstacle
		var near_obs := false
		for ox in obs_xs:
			if absf(pickup_x + 90.0 - ox) < 360.0:
				near_obs = true
				break
		if near_obs:
			pickup_x += 450.0
			continue

		# Check if time to spawn fuel
		if pickup_x >= next_fuel_x:
			var fuel_inst: Area2D = FuelPickupScene.instantiate()
			var fy := get_height_at(pickup_x) - 24.0
			fuel_inst.position = Vector2(pickup_x, fy)
			if fuel_inst.has_signal("collected"):
				fuel_inst.collected.connect(func(amt): fuel_collected.emit(amt))
			props_container.add_child(fuel_inst)
			next_fuel_x = pickup_x + rng.randf_range(6500.0, 8500.0)
			pickup_x += 450.0
			continue

		# Otherwise spawn a coin pattern (straight line or gentle parabolic arch)
		var pattern_type := rng.randi() % 2
		var coin_count := rng.randi_range(3, 5)
		var spacing := 45.0

		for ci in range(coin_count):
			var cx := pickup_x + ci * spacing
			var cy := get_height_at(cx) - 26.0
			if pattern_type == 1:
				# Gentle parabolic arch
				var norm: float = float(ci) / float(coin_count - 1)
				cy -= sin(norm * PI) * 22.0

			var coin_inst: Area2D = CoinScene.instantiate()
			coin_inst.position = Vector2(cx, cy)
			if coin_inst.has_signal("collected"):
				coin_inst.collected.connect(func(val): coin_collected.emit(val))
			props_container.add_child(coin_inst)

		pickup_x += rng.randf_range(1800.0, 2600.0)

func _load_tex(path: String) -> Texture2D:
	if ResourceLoader.exists(path):
		return load(path) as Texture2D
	return null

func _load_textures_in_folder(dir_path: String) -> Array[Texture2D]:
	var result: Array[Texture2D] = []
	var da := DirAccess.open(dir_path)
	if da:
		da.list_dir_begin()
		var file_name := da.get_next()
		while file_name != "":
			if not da.current_is_dir() and file_name.ends_with(".png") and not file_name.ends_with(".import"):
				var full_p := dir_path.path_join(file_name)
				if ResourceLoader.exists(full_p):
					var tex := load(full_p) as Texture2D
					if tex:
						result.append(tex)
			file_name = da.get_next()
		da.list_dir_end()
	return result

func _filter_by_name(list: Array[Texture2D], keywords: Array[String]) -> Array[Texture2D]:
	var filtered: Array[Texture2D] = []
	for tex in list:
		for kw in keywords:
			if kw in tex.resource_path.to_lower():
				filtered.append(tex)
				break
	return filtered if not filtered.is_empty() else list

func _add_roadside_sprite(tex: Texture2D, target_height: float, pos_x: float, road_y: float, z_idx: int) -> Sprite2D:
	if not tex:
		return null
	var spr := Sprite2D.new()
	spr.texture = tex
	var th := float(tex.get_height())
	if th > 0.0:
		var s := target_height / th
		spr.scale = Vector2(s, s)
	spr.centered = true
	spr.position = Vector2(pos_x, road_y - (target_height * 0.5))
	spr.z_index = z_idx
	props_container.add_child(spr)
	return spr

func _draw_stratified_embankment(pts: PackedVector2Array, start_x: float, end_x: float) -> void:
	if pts.size() < 2:
		return

	# Subsurface Layer 3: Deep bedrock foundation (down to bottom_depth)
	var poly_deep := PackedVector2Array()
	poly_deep.append_array(pts)
	poly_deep.append(Vector2(end_x, base_y + bottom_depth))
	poly_deep.append(Vector2(start_x, base_y + bottom_depth))
	draw_colored_polygon(poly_deep, shoulder_color.darkened(0.42))

	# Subsurface Layer 2: Weathered subsoil & compacted aggregate strata (down to +130px)
	var poly_mid := PackedVector2Array()
	poly_mid.append_array(pts)
	for i in range(pts.size() - 1, -1, -1):
		poly_mid.append(Vector2(pts[i].x, minf(pts[i].y + 130.0, base_y + bottom_depth)))
	draw_colored_polygon(poly_mid, shoulder_color.darkened(0.20))

	# Subsurface Layer 1: Regional topsoil & roadside verge (down to +42px)
	var poly_top := PackedVector2Array()
	poly_top.append_array(pts)
	for i in range(pts.size() - 1, -1, -1):
		poly_top.append(Vector2(pts[i].x, minf(pts[i].y + 42.0, base_y + bottom_depth)))
	draw_colored_polygon(poly_top, shoulder_color)

	# Subtle geological strata dividing line
	var strata_line := PackedVector2Array()
	for i in range(0, pts.size(), 2):
		strata_line.append(Vector2(pts[i].x, pts[i].y + 42.0))
	if strata_line.size() >= 2:
		draw_polyline(strata_line, shoulder_color.darkened(0.12), 2.0, true)

func _offset_polyline(pts: PackedVector2Array, offset_y: float) -> PackedVector2Array:
	var res := PackedVector2Array()
	res.resize(pts.size())
	for i in range(pts.size()):
		res[i] = Vector2(pts[i].x, pts[i].y + offset_y)
	return res

func _draw() -> void:
	if road_points.size() < 2:
		return

	if active_route != null and active_route.state_id == "goa":
		GoaTerrainHelper.draw_goa_world(self)
		return
	elif active_route != null and active_route.state_id == "kerala":
		KeralaTerrainHelper.draw_kerala_world(self)
		return
	elif active_route != null and active_route.state_id == "rajasthan":
		RajasthanTerrainHelper.draw_rajasthan_world(self)
		return
	elif active_route != null and active_route.state_id == "telangana":
		TelanganaTerrainHelper.draw_telangana_world(self)
		return
	elif active_route != null and active_route.state_id == "tamil_nadu":
		TamilNaduTerrainHelper.draw_tamil_nadu_world(self)
		return
	elif active_route != null and active_route.state_id == "gujarat":
		GujaratTerrainHelper.draw_gujarat_world(self)
		return

	var is_tamil_nadu := (active_route != null and active_route.state_id == "tamil_nadu")
	var bridge_min_x := 2500.0
	var bridge_max_x := 8500.0

	# 1. Foundation polygon (multi-tiered subsurface earth foundation)
	if is_tamil_nadu:
		# Split earth foundation so ocean water is visible beneath the glass bridge span!
		var poly_west := PackedVector2Array()
		var poly_east := PackedVector2Array()
		var first_x := road_points[0].x
		var last_x := road_points[road_points.size() - 1].x

		for pt in road_points:
			if pt.x <= bridge_min_x + 50.0:
				poly_west.append(pt)
			elif pt.x >= bridge_max_x - 50.0:
				poly_east.append(pt)

		if poly_west.size() >= 2:
			var w_last_x := poly_west[poly_west.size() - 1].x
			_draw_stratified_embankment(poly_west, first_x, w_last_x)

		if poly_east.size() >= 2:
			var e_first_x := poly_east[0].x
			_draw_stratified_embankment(poly_east, e_first_x, last_x)
	else:
		var last_x := road_points[road_points.size() - 1].x
		var first_x := road_points[0].x
		_draw_stratified_embankment(road_points, first_x, last_x)

	# 2. Graded aggregate shoulder strip & 3. Main dark asphalt
	# Draw asphalt and gravel extending downwards from road_points, so the top contact surface aligns
	# 100% pixel-perfect with road_points (zero wheel sinking, zero vehicle floating).
	if is_tamil_nadu:
		var seg_west := PackedVector2Array()
		var seg_east := PackedVector2Array()
		for pt in road_points:
			if pt.x <= bridge_min_x:
				seg_west.append(pt)
			elif pt.x >= bridge_max_x:
				seg_east.append(pt)

		if seg_west.size() >= 2:
			var gravel_pts := _offset_polyline(seg_west, 14.0)
			var asphalt_pts := _offset_polyline(seg_west, 10.0)
			draw_polyline(gravel_pts, gravel_color, 28.0, true)
			draw_polyline(asphalt_pts, road_surface_color, 20.0, true)
			draw_polyline(seg_west, road_surface_color.lightened(0.12), 2.0, true)
		if seg_east.size() >= 2:
			var gravel_pts := _offset_polyline(seg_east, 14.0)
			var asphalt_pts := _offset_polyline(seg_east, 10.0)
			draw_polyline(gravel_pts, gravel_color, 28.0, true)
			draw_polyline(asphalt_pts, road_surface_color, 20.0, true)
			draw_polyline(seg_east, road_surface_color.lightened(0.12), 2.0, true)
	else:
		var gravel_pts := _offset_polyline(road_points, 14.0)
		var asphalt_pts := _offset_polyline(road_points, 10.0)
		draw_polyline(gravel_pts, gravel_color, 28.0, true)
		draw_polyline(asphalt_pts, road_surface_color, 20.0, true)
		draw_polyline(road_points, road_surface_color.lightened(0.12), 2.0, true)

	# 5. Continuous reflective white road shoulder edge lines
	for i in range(road_points.size() - 1):
		var p1 := road_points[i]
		var p2 := road_points[i + 1]
		if is_tamil_nadu and p1.x >= bridge_min_x and p2.x <= bridge_max_x:
			continue # Handled by glass bridge deck balustrades
		var dir := (p2 - p1).normalized()
		var norm := Vector2(-dir.y, dir.x)
		# Top white shoulder line: flush at top contact surface
		draw_line(p1 + norm * 1.5, p2 + norm * 1.5, edge_line_color, 2.5, true)
		# Bottom shoulder boundary line
		draw_line(p1 + norm * 19.0, p2 + norm * 19.0, edge_line_color, 2.0, true)

	# 6. Asphalt potholes (recessed depression with cracked edge)
	for pt_x in pothole_x_positions:
		var py := get_height_at(pt_x)
		draw_circle(Vector2(pt_x, py + 8.0), 14.0, road_surface_color.darkened(0.55))
		draw_arc(Vector2(pt_x, py + 8.0), 14.0, 0.0, TAU, 12, road_surface_color.lightened(0.25), 1.5)

	# 7. Speed breaker yellow stripes
	for sb_x in speed_breaker_x_positions:
		for offset: float in [-18.0, -9.0, 0.0, 9.0, 18.0]:
			var px: float = sb_x + offset
			var py := get_height_at(px)
			draw_line(Vector2(px, py), Vector2(px, py + 20.0), Color(1.0, 0.88, 0.2, 0.95), 3.0)

	# 8. Yellow dashed highway center line
	var stripe_len := 40.0
	var gap_len := 30.0
	var cycle := stripe_len + gap_len

	for i in range(road_points.size() - 1):
		var p1 := road_points[i]
		var p2 := road_points[i + 1]
		if is_tamil_nadu and p1.x >= bridge_min_x and p2.x <= bridge_max_x:
			continue # Glass bridge has its own expansion transoms instead of yellow highway stripes
		var dir := (p2 - p1).normalized()
		var normal := Vector2(-dir.y, dir.x)
		var c1 := p1 + normal * 10.0
		var c2 := p2 + normal * 10.0

		var dist_along := fmod(p1.x, cycle)
		if dist_along < stripe_len:
			draw_line(c1, c2, stripe_color, 3.0, true)
