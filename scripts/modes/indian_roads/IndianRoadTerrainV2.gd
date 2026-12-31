class_name IndianRoadTerrainV2
extends IndianRoadTerrain

## IndianRoadTerrainV2: Advanced procedural highway generator for Indian Roads mode.
## Renders multi-tiered asphalt cross-section, authentic regional roadside buildings, shops,
## trees, and culturally authentic props across 5-7 distinct visual environment zones per state.

static var CheckpointV2Scene: PackedScene:
	get: return ModeArt.scene("res://scenes/modes/indian_roads/visual_upgrade_v2/CheckpointV2.tscn")
static var LandmarkV2Scene: PackedScene:
	get: return ModeArt.scene("res://scenes/modes/indian_roads/visual_upgrade_v2/LandmarkV2.tscn")
static var FinishArchV2Scene: PackedScene:
	get: return ModeArt.scene("res://scenes/modes/indian_roads/visual_upgrade_v2/FinishArchV2.tscn")
static var RoadsideLandmarkScene: PackedScene:
	get: return ModeArt.scene("res://scenes/modes/indian_roads/visual_upgrade_v2/RoadsideLandmark.tscn")
const RoadsideLandmarkRegistry = preload("res://scripts/modes/indian_roads/RoadsideLandmarkRegistry.gd")
const RoadsideLandmarkScript = preload("res://scripts/modes/indian_roads/RoadsideLandmark.gd")
const GoaTerrainHelper = preload("res://scripts/modes/indian_roads/GoaTerrainHelper.gd")
const KeralaTerrainHelper = preload("res://scripts/modes/indian_roads/KeralaTerrainHelper.gd")
const RajasthanTerrainHelper = preload("res://scripts/modes/indian_roads/RajasthanTerrainHelper.gd")
const TelanganaTerrainHelper = preload("res://scripts/modes/indian_roads/TelanganaTerrainHelper.gd")
const TamilNaduTerrainHelper = preload("res://scripts/modes/indian_roads/TamilNaduTerrainHelper.gd")
const GujaratTerrainHelper = preload("res://scripts/modes/indian_roads/GujaratTerrainHelper.gd")
static var KanyakumariGlassBridgeScene: PackedScene:
	get: return ModeArt.scene("res://scenes/modes/indian_roads/visual_upgrade_v2/KanyakumariGlassBridge.tscn")
const KanyakumariGlassBridgeScript = preload("res://scripts/modes/indian_roads/KanyakumariGlassBridge.gd")
const IndianRoadSignBoardScript = preload("res://scripts/modes/indian_roads/IndianRoadSignBoard.gd")
const GoaObstacleDirectorScript = preload("res://scripts/modes/indian_roads/GoaObstacleDirector.gd")
const IndianRoadObstacleDirectorScript = preload("res://scripts/modes/indian_roads/IndianRoadObstacleDirector.gd")
const IndianRoadProfileDataScript = preload("res://scripts/modes/indian_roads/IndianRoadProfileData.gd")
const GroundContactShadowHelper = preload("res://scripts/modes/indian_roads/GroundContactShadowHelper.gd")
static var CoinScene: PackedScene:
	get: return ModeArt.scene("res://scenes/pickups/Coin.tscn")
static var FuelPickupScene: PackedScene:
	get: return ModeArt.scene("res://scenes/pickups/FuelPickup.tscn")
static var NitroPickupScene: PackedScene:
	get: return ModeArt.scene("res://scenes/pickups/NitroPickup.tscn")

signal nitro_collected(amount: float)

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
var _storm_gaps: Array[Dictionary] = []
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
	_storm_gaps.clear()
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
		"terrain_potholes", "storm_gaps", "terrain_pothole_warnings", "protected_spans_px",
		"rhythm_sections", "rhythm_feature_spans", "calm_pads_px",
		"tn_fuel_pickup_xs", "tn_nitro_pickup_xs", "_active_rhythm_meta_prefix",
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
		set_meta("obstacle_run_seed", obs_seed)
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

## PERF: chunk length in px for RoadCollisionChunk_XXX (~500px / 25 pts keeps runtime swaps <20ms).
const COLLISION_CHUNK_WIDTH_PX := 500.0
const COLLISION_CHUNK_POINTS := 25

func _build_collision() -> void:
	if not is_instance_valid(collision_poly) or road_points.is_empty():
		return

	# Split road collision into ~500px CollisionPolygon2D chunks on StaticBody2D.
	# Neighbouring chunks share boundary vertices seamlessly, and small chunk size
	# prevents Bayazit convex decomposition stalls during runtime storm mutations.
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
	var chunk_pts := maxi(20, int(roundf(COLLISION_CHUNK_WIDTH_PX / step_px)))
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
				if wp.get_meta("no_checkpoint_gate", false):
					# Removed incorrect Tirunelveli highway signboard from Tamil Nadu route
					continue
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
					var goa_arch_tex := _load_tex("res://assets/modes/indian_roadways/maps/optional/map_02/locations/v3/props/prop_goa_arch_welcome.png")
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
					var ker_arch_tex := _load_tex("res://assets/modes/indian_roadways/maps/optional/map_03/locations/v3/props/prop_kerala_arch_munnar.png")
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
					var rj_arch_tex := _load_tex("res://assets/modes/indian_roadways/maps/optional/map_04/locations/v3/props/prop_rajasthan_arch_jaisalmer.png")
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
					var tg_arch_tex := _load_tex("res://assets/modes/indian_roadways/maps/optional/map_06/backgrounds/props/prop_hyd_arch_golconda.png")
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
					var tn_arch_tex := _load_tex("res://assets/modes/indian_roadways/maps/starter/tamil_nadu/locations/v3/props/prop_tn_arch_chennai.png")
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

	# 1.75 All roadside place/destination/direction/warning signboards removed per gameplay upgrade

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
	var tex_barricade := _load_tex("res://assets/modes/indian_roadways/common/roads/indian_road_barricade_yellow_black.png")
	var tex_cone := _load_tex("res://assets/modes/indian_roadways/common/roads/indian_traffic_cone.png")
	var tex_guardrail := _load_tex("res://assets/modes/indian_roadways/common/roads/indian_guardrail_concrete.png")
	var tex_milestone := _load_tex("res://assets/modes/indian_roadways/common/roads/indian_roadside_milestone_km.png")

	# 3. Small roadwork barricades & traffic cones removed per gameplay update

	# 4. Load State-Specific Asset Palettes for Supporting Scenery
	var state_loc_base := _get_state_locations_base(state_id)
	var buildings: Array[Texture2D] = _load_textures_in_folder("%s/buildings/" % state_loc_base)
	var shops: Array[Texture2D] = _load_textures_in_folder("%s/shops/" % state_loc_base)
	var vegetation: Array[Texture2D] = _load_textures_in_folder("%s/vegetation/" % state_loc_base)
	var props: Array[Texture2D] = _load_textures_in_folder("%s/roadside_props/" % state_loc_base)

	if buildings.is_empty():
		buildings = _load_textures_in_folder("res://assets/modes/indian_roadways/maps/starter/tamil_nadu/locations/buildings/")
	if shops.is_empty():
		shops = _load_textures_in_folder("res://assets/modes/indian_roadways/maps/starter/tamil_nadu/locations/shops/")
	if vegetation.is_empty():
		vegetation = _load_textures_in_folder("res://assets/modes/indian_roadways/maps/starter/tamil_nadu/locations/vegetation/")
	if props.is_empty():
		props = _load_textures_in_folder("res://assets/modes/indian_roadways/maps/starter/tamil_nadu/locations/roadside_props/")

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

func _is_seeded_pickup_x_clear(
	cand_x: float,
	state_id: String,
	obs_xs: Array[float],
	existing_pickups: Array[float],
	min_sep_px: float = 280.0,
	allow_relaxed: bool = false
) -> bool:
	if cand_x < 9200.0 or cand_x > total_length_px - 4500.0:
		return false
	if state_id == "tamil_nadu" and cand_x >= 2100.0 and cand_x <= 8900.0:
		return false
	for sp in _protected_spans_px:
		if cand_x >= sp.x and cand_x <= sp.y:
			return false
	for lx in landmark_x_positions:
		if absf(cand_x - lx) < (380.0 if allow_relaxed else 550.0):
			return false
	if active_route != null:
		for wp in active_route.waypoints:
			if absf(cand_x - wp.distance_m * 100.0) < (420.0 if allow_relaxed else 600.0):
				return false
	for ox in obs_xs:
		if absf(cand_x - ox) < (240.0 if allow_relaxed else 360.0):
			return false
	for h_raw in _terrain_potholes:
		var h: Dictionary = h_raw
		if cand_x >= float(h.get("x_start", 0.0)) - 140.0 and cand_x <= float(h.get("x_end", 0.0)) + 140.0:
			return false
	if not allow_relaxed:
		var feature_spans_meta: Array = get_meta("rhythm_feature_spans", [])
		for fsp in feature_spans_meta:
			var fv: Vector2 = fsp
			if cand_x >= fv.x - 100.0 and cand_x <= fv.y + 100.0:
				return false
	for px in existing_pickups:
		if absf(cand_x - px) < min_sep_px:
			return false
	return true

func _pick_seeded_slot_in_band(
	band_m: Vector2,
	state_id: String,
	rng: RandomNumberGenerator,
	obs_xs: Array[float],
	existing_pickups: Array[float]
) -> float:
	var cands: Array[float] = []
	var lo_px := band_m.x * 100.0
	var hi_px := band_m.y * 100.0
	var sx := lo_px
	while sx <= hi_px:
		if _is_seeded_pickup_x_clear(sx, state_id, obs_xs, existing_pickups, 280.0, false):
			cands.append(sx)
		sx += 200.0
	# Widen ±14m around target band if landmark/protected span covered the primary band
	if cands.is_empty():
		var wx := maxf(9400.0, lo_px - 1400.0)
		var whi := minf(total_length_px - 4500.0, hi_px + 1400.0)
		while wx <= whi:
			if _is_seeded_pickup_x_clear(wx, state_id, obs_xs, existing_pickups, 240.0, false):
				cands.append(wx)
			wx += 200.0
	# Tier 2 fallback: ±32m relaxing rhythm_feature exclusion while keeping potholes/obstacles/protected spans strict
	if cands.is_empty():
		var rx := maxf(9400.0, lo_px - 3200.0)
		var rhi := minf(total_length_px - 4500.0, hi_px + 3200.0)
		while rx <= rhi:
			if _is_seeded_pickup_x_clear(rx, state_id, obs_xs, existing_pickups, 220.0, true):
				cands.append(rx)
			rx += 200.0
	if cands.is_empty():
		return -1.0
	return cands[rng.randi() % cands.size()]

func _spawn_seeded_resources(
	state_id: String,
	rng: RandomNumberGenerator,
	obs_xs: Array[float],
	spawned_pickup_xs: Array[float]
) -> void:
	var res_prof := IndianRoadProfileDataScript.get_resource_profile(state_id)
	var fuel_bands: Array = res_prof.get("fuel_target_bands_m", [])
	var nitro_bands: Array = res_prof.get("nitro_target_bands_m", [])
	var fuel_amt := float(res_prof.get("fuel_can_amount", 32.0))
	var nitro_amt := float(res_prof.get("nitro_refill_amount", 25.0))

	var fuel_xs: Array[float] = []
	for band_raw in fuel_bands:
		var band: Vector2 = band_raw
		var fx := _pick_seeded_slot_in_band(band, state_id, rng, obs_xs, spawned_pickup_xs)
		if fx > 0.0:
			var fuel_inst: Area2D = FuelPickupScene.instantiate()
			if "fuel_amount" in fuel_inst:
				fuel_inst.fuel_amount = fuel_amt
			fuel_inst.position = Vector2(fx, get_height_at(fx) - 26.0)
			if fuel_inst.has_signal("collected"):
				fuel_inst.collected.connect(func(amt): fuel_collected.emit(amt))
			props_container.add_child(fuel_inst)
			spawned_pickup_xs.append(fx)
			fuel_xs.append(fx)

	var nitro_xs: Array[float] = []
	for nband_raw in nitro_bands:
		var nband: Vector2 = nband_raw
		var nx := _pick_seeded_slot_in_band(nband, state_id, rng, obs_xs, spawned_pickup_xs)
		if nx > 0.0:
			var nitro_inst: Area2D = NitroPickupScene.instantiate()
			if "nitro_amount" in nitro_inst:
				nitro_inst.nitro_amount = nitro_amt
			nitro_inst.position = Vector2(nx, get_height_at(nx) - 26.0)
			if nitro_inst.has_signal("collected"):
				nitro_inst.collected.connect(func(amt): nitro_collected.emit(amt))
			props_container.add_child(nitro_inst)
			spawned_pickup_xs.append(nx)
			nitro_xs.append(nx)

	set_meta("seeded_fuel_pickup_xs", fuel_xs)
	set_meta("seeded_nitro_pickup_xs", nitro_xs)
	if state_id == "tamil_nadu":
		set_meta("tn_fuel_pickup_xs", fuel_xs)
		set_meta("tn_nitro_pickup_xs", nitro_xs)

func _populate_pickups_and_coins(total_len: float, state_id: String, rng: RandomNumberGenerator) -> void:
	var pickup_x := 1000.0
	var obs_xs: Array[float] = []
	var spawned_pickup_xs: Array[float] = []
	if has_meta("indian_obstacle_layout"):
		for obs in get_meta("indian_obstacle_layout"):
			obs_xs.append(float(obs.get("x", -99999.0)))

	# All 6 states use seeded, terrain-aware Fuel & Nitro bands aligned to route length & hazards
	_spawn_seeded_resources(state_id, rng, obs_xs, spawned_pickup_xs)
	var use_seeded := true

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

		# Avoid overlapping seeded fuel/nitro pickups with coin clusters
		var near_resource := false
		for rx in spawned_pickup_xs:
			if absf(pickup_x + 90.0 - rx) < 280.0:
				near_resource = true
				break
		if near_resource:
			pickup_x += 360.0
			continue

		if not use_seeded:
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
			spawned_pickup_xs.append(cx)

		pickup_x += rng.randf_range(1800.0, 2600.0)

## Builds a real open road gap with a raised physical launch ramp (4–7 m approach rising smoothly at ~15–17 deg)
## aligned cleanly to the road_points vertex grid.
func build_storm_pothole_cfg(x_center: float, rng: RandomNumberGenerator, strike_index: int = 0) -> Dictionary:
	var step := maxf(10.0, _height_cache_step)
	var raw_w: float
	if strike_index <= 0:
		raw_w = rng.randf_range(310.0, 330.0)
	elif strike_index == 1:
		raw_w = rng.randf_range(325.0, 345.0)
	else:
		raw_w = rng.randf_range(335.0, 355.0)
	var gap_w := clampf(roundf(raw_w / step) * step, 310.0, 360.0)
	var x0 := _height_cache_min_x + roundf((x_center - gap_w * 0.5 - _height_cache_min_x) / step) * step
	var x1 := x0 + gap_w

	# Physical launch ramp geometry (C1 quadratic ease-in -> straight launch angle ending at gap lip x0)
	var ramp_angles: Array[float] = [17.0, 17.5, 18.0]
	var ramp_lens: Array[float] = [520.0, 540.0, 560.0]
	var v_idx := strike_index % 3
	var ramp_len := roundf(ramp_lens[v_idx] / step) * step
	var ramp_ease := roundf(200.0 / step) * step
	var ramp_angle := ramp_angles[v_idx]
	var ramp_start_x := x0 - ramp_len

	var state_id := active_route.state_id if active_route != null else "tamil_nadu"
	var prof := IndianRoadProfileDataScript.get_state_profile(state_id)
	var zones: Array = prof.get("zones", [])
	var z_idx := IndianRoadProfileDataScript.get_zone_index(prof, x0 * 0.01)
	var z_cfg: Dictionary = zones[z_idx] if (z_idx >= 0 and z_idx < zones.size()) else {}
	var ramp_style := String(z_cfg.get("storm_ramp_style", "broken_road"))

	var bolt_seed := absi(rng.randi())
	if bolt_seed == 0:
		bolt_seed = 2026 + strike_index * 97
	return {
		"kind": "storm_gap",
		"gap": true,
		"storm": true,
		"patch_style": "storm_crater",
		"ramp_style": ramp_style,
		"strike_index": strike_index,
		"variant": v_idx,
		"bolt_seed": bolt_seed,
		"branch_count": 1 + v_idx,
		"ramp_start_x": ramp_start_x,
		"ramp_length": ramp_len,
		"ramp_ease_px": ramp_ease,
		"ramp_angle_deg": ramp_angle,
		"x_start": x0,
		"x": snappedf((x0 + x1) * 0.5, 1.0),
		"x_end": x1,
		"gap_width": gap_w,
	}

## Computes world-true C1-continuous upward (-Y) ramp height from base (r0, y_r0, m_r0)
## blending smoothly over ramp_ease_px into a steady world launch angle (17-18 deg above horizontal).
static func _eval_physical_ramp_world_y(hole_cfg: Dictionary, x_px: float, orig_y_r0: float, m_r0: float) -> float:
	var r0 := float(hole_cfg.get("ramp_start_x", 0.0))
	var d := maxf(0.0, x_px - r0)
	var ease := maxf(60.0, float(hole_cfg.get("ramp_ease_px", 200.0)))
	var slope := -tan(deg_to_rad(float(hole_cfg.get("ramp_angle_deg", 17.0)))) # Negative Y is upward
	# Cubic Hermite on [0..ease] matching (0, m_r0) at d=0 and steady straight slope s at d=ease
	var y_ease_end := orig_y_r0 + (m_r0 + slope) * 0.5 * ease
	if d <= ease:
		var t := clampf(d / ease, 0.0, 1.0)
		var t2 := t * t
		var t3 := t2 * t
		var h00 := 2.0 * t3 - 3.0 * t2 + 1.0
		var h10 := t3 - 2.0 * t2 + t
		var h01 := -2.0 * t3 + 3.0 * t2
		var h11 := t3 - t2
		return h00 * orig_y_r0 + h10 * (ease * m_r0) + h01 * y_ease_end + h11 * (ease * slope)
	return y_ease_end + slope * (d - ease)

## Precomputes off-tree split CollisionPolygon2D chunks (physical raised ramp + missing gap [x_start..x_end]),
## prebuilds visual chunk ribbons/broken-edge walls/optional prop deck, and precomputes StormStrikeVFX
## without altering live collision or terrain heights until commit_prepared_storm_pothole().
func prepare_storm_pothole(hole_cfg: Dictionary) -> Dictionary:
	if _height_cache.is_empty() or road_points.size() != _height_cache.size():
		push_error("prepare_storm_pothole: height cache unavailable (%d vs %d)" % [_height_cache.size(), road_points.size()])
		return {"ok": false}
	var n := _height_cache.size()
	var step := _height_cache_step
	var x0 := float(hole_cfg.get("x_start", 0.0))
	var x1 := float(hole_cfg.get("x_end", x0 + 340.0))
	var ramp_x0 := float(hole_cfg.get("ramp_start_x", x0 - 520.0))
	var xc := float(hole_cfg.get("x", (x0 + x1) * 0.5))
	var min_loaded_x := _height_cache_min_x
	var max_loaded_x := _height_cache_min_x + float(n - 1) * step
	if is_nan(xc) or ramp_x0 < min_loaded_x or x1 > max_loaded_x or x1 <= x0 + step:
		push_error("prepare_storm_pothole: strike x=%.1f [ramp %.1f..gap %.1f] outside loaded terrain range [%.1f..%.1f]" % [xc, ramp_x0, x1, min_loaded_x, max_loaded_x])
		return {"ok": false}

	var r_i0 := clampi(int(roundf((ramp_x0 - _height_cache_min_x) / step)), 1, n - 4)
	var g_i0 := clampi(int(roundf((x0 - _height_cache_min_x) / step)), r_i0 + 4, n - 3)
	var g_i1 := clampi(int(roundf((x1 - _height_cache_min_x) / step)), g_i0 + 2, n - 2)
	var state_id := active_route.state_id if active_route != null else "tamil_nadu"

	# Snapshot & temporarily patch [r_i0 - 1 .. g_i0 + 1] so off-tree collision/visuals match raised ramp geometry
	var patch_lo := maxi(0, r_i0 - 1)
	var patch_hi := mini(n - 1, g_i0 + 1)
	var patch_len := patch_hi - patch_lo + 1
	var orig_h := PackedFloat32Array()
	var orig_pts := PackedVector2Array()
	var orig_nrm := PackedVector2Array()
	var patched_h := PackedFloat32Array()
	var patched_pts := PackedVector2Array()
	var patched_nrm := PackedVector2Array()
	orig_h.resize(patch_len)
	orig_pts.resize(patch_len)
	orig_nrm.resize(patch_len)
	patched_h.resize(patch_len)
	patched_pts.resize(patch_len)
	patched_nrm.resize(patch_len)

	var orig_y_r0 := _height_cache[r_i0]
	var orig_y_prev := _height_cache[maxi(0, r_i0 - 1)]
	var m_r0 := clampf((orig_y_r0 - orig_y_prev) / step, -0.38, 0.38)

	for k in range(patch_len):
		var idx := patch_lo + k
		orig_h[k] = _height_cache[idx]
		orig_pts[k] = road_points[idx]
		orig_nrm[k] = road_normals[idx] if idx < road_normals.size() else Vector2(0, 1)
		var px := road_points[idx].x
		var ny := orig_h[k]
		if idx > r_i0 and idx <= g_i0:
			ny = _eval_physical_ramp_world_y(hole_cfg, px, orig_y_r0, m_r0)
		patched_h[k] = ny
		patched_pts[k] = Vector2(px, ny)
		_height_cache[idx] = ny
		road_points[idx] = Vector2(px, ny)

	for k in range(patch_len):
		var idx := patch_lo + k
		var p_prev := road_points[maxi(0, idx - 1)]
		var p_next := road_points[mini(n - 1, idx + 1)]
		var tang := (p_next - p_prev).normalized()
		var nrm := Vector2(-tang.y, tang.x)
		patched_nrm[k] = nrm
		if idx < road_normals.size():
			road_normals[idx] = nrm

	var pre_chunks: Array[Dictionary] = []
	if is_instance_valid(collision_poly):
		var static_body_node := collision_poly.get_parent()
		var bottom := base_y + bottom_depth + 500.0
		var step_px := maxf(10.0, road_points[1].x - road_points[0].x)
		var chunk_pts := maxi(20, int(roundf(COLLISION_CHUNK_WIDTH_PX / step_px)))
		var c0 := r_i0 / chunk_pts
		var c1 := g_i1 / chunk_pts
		for c_idx in range(c0, c1 + 1):
			var ci0 := c_idx * chunk_pts
			if ci0 >= n - 1:
				break
			var ci1 := mini(ci0 + chunk_pts, n - 1)
			var nodes_for_chunk: Array[Dictionary] = []

			# Solid chunk fully before gap edge [ci0..ci1] or left split up to g_i0
			if ci1 <= g_i0:
				var poly_full := road_points.slice(ci0, ci1 + 1)
				poly_full.append(Vector2(road_points[ci1].x, bottom))
				poly_full.append(Vector2(road_points[ci0].x, bottom))
				var node_f := CollisionPolygon2D.new()
				node_f.name = "_PreparedChunk_%03d_F" % c_idx
				node_f.disabled = true
				node_f.polygon = poly_full
				if is_instance_valid(static_body_node):
					static_body_node.add_child(node_f)
				nodes_for_chunk.append({"name": "RoadCollisionChunk_%03d" % c_idx, "node": node_f})
			else:
				var left_end := mini(ci1, g_i0)
				if left_end - ci0 >= 1:
					var poly_l := road_points.slice(ci0, left_end + 1)
					poly_l.append(Vector2(road_points[left_end].x, bottom))
					poly_l.append(Vector2(road_points[ci0].x, bottom))
					var node_l := CollisionPolygon2D.new()
					node_l.name = "_PreparedChunk_%03d_L" % c_idx
					node_l.disabled = true
					node_l.polygon = poly_l
					if is_instance_valid(static_body_node):
						static_body_node.add_child(node_l)
					nodes_for_chunk.append({"name": "RoadCollisionChunk_%03d" % c_idx, "node": node_l})

				var right_start := maxi(ci0, g_i1)
				if ci1 - right_start >= 1:
					var poly_r := road_points.slice(right_start, ci1 + 1)
					poly_r.append(Vector2(road_points[ci1].x, bottom))
					poly_r.append(Vector2(road_points[right_start].x, bottom))
					var r_name := ("RoadCollisionChunk_%03d_R" % c_idx) if not nodes_for_chunk.is_empty() else ("RoadCollisionChunk_%03d" % c_idx)
					var node_r := CollisionPolygon2D.new()
					node_r.name = "_PreparedChunk_%03d_R" % c_idx
					node_r.disabled = true
					node_r.polygon = poly_r
					if is_instance_valid(static_body_node):
						static_body_node.add_child(node_r)
					nodes_for_chunk.append({"name": r_name, "node": node_r})

			pre_chunks.append({"c_idx": c_idx, "nodes": nodes_for_chunk})

	var preview_gaps: Array = _storm_gaps.duplicate()
	preview_gaps.append(hole_cfg)
	var pre_visuals: Array[Dictionary] = []
	var meta_prefix := String(get_meta("_active_rhythm_meta_prefix", ""))
	if meta_prefix != "":
		var renderer := load("res://scripts/modes/indian_roads/RhythmRoadRenderer.gd")
		if renderer != null:
			pre_visuals = renderer.prepare_overlapping_chunks(self, state_id, meta_prefix, ramp_x0 - 140.0, x1 + 140.0, preview_gaps)

	# Prebuild world lightning bolt + debris burst off-tree
	var pre_vfx: Node2D = null
	var vfx_script := load("res://scripts/modes/indian_roads/StormStrikeVFX.gd")
	if vfx_script != null:
		var vfx_inst = vfx_script.new()
		if vfx_inst is Node2D and vfx_inst.has_method("prepare"):
			var prof := IndianRoadProfileDataScript.get_state_profile(state_id)
			var pal := IndianRoadProfileDataScript.eval_palette_at(prof, xc * 0.01)
			var strike_y := get_height_at(x0)
			vfx_inst.prepare(hole_cfg, strike_y, pal)
			pre_vfx = vfx_inst as Node2D

	# Restore original heights cleanly until strike commit fires
	for k in range(patch_len):
		var idx := patch_lo + k
		_height_cache[idx] = orig_h[k]
		road_points[idx] = orig_pts[k]
		if idx < road_normals.size():
			road_normals[idx] = orig_nrm[k]

	return {
		"ok": true,
		"state_id": state_id,
		"hole_cfg": hole_cfg,
		"n": n,
		"r_i0": r_i0,
		"g_i0": g_i0,
		"g_i1": g_i1,
		"patch_lo": patch_lo,
		"patched_h": patched_h,
		"patched_pts": patched_pts,
		"patched_nrm": patched_nrm,
		"orig_h": orig_h,
		"pre_chunks": pre_chunks,
		"pre_visuals": pre_visuals,
		"pre_vfx": pre_vfx,
	}

## Commits a precomputed storm road gap + physical terrain ramp atomically: updates _height_cache/road_points,
## enables prebuilt CollisionPolygon2D chunks BEFORE disabling old chunks, swaps visual chunks, and re-seats props.
func commit_prepared_storm_pothole(prepared: Dictionary) -> bool:
	if not bool(prepared.get("ok", false)):
		return false
	var expected_n := int(prepared.get("n", -1))
	if _height_cache.is_empty() or _height_cache.size() != expected_n or road_points.size() != expected_n:
		cleanup_prepared_storm_pothole(prepared)
		return false

	var hole_cfg: Dictionary = prepared["hole_cfg"]
	var patch_lo := int(prepared.get("patch_lo", 0))
	var patched_h: PackedFloat32Array = prepared.get("patched_h", PackedFloat32Array())
	var patched_pts: PackedVector2Array = prepared.get("patched_pts", PackedVector2Array())
	var patched_nrm: PackedVector2Array = prepared.get("patched_nrm", PackedVector2Array())
	var orig_h: PackedFloat32Array = prepared.get("orig_h", PackedFloat32Array())

	for k in range(patched_h.size()):
		var idx := patch_lo + k
		_height_cache[idx] = patched_h[k]
		road_points[idx] = patched_pts[k]
		if idx < road_normals.size() and k < patched_nrm.size():
			road_normals[idx] = patched_nrm[k]

	# Re-seat any non-structural props/pickups inside the lifted ramp span (including chunked pickups)
	var r0 := float(hole_cfg.get("ramp_start_x", 0.0))
	var x0 := float(hole_cfg.get("x_start", 0.0))
	if is_instance_valid(props_container) and orig_h.size() == patched_h.size():
		var targets: Array[Node2D] = []
		for ch in props_container.get_children():
			if ch.name.contains("PropChunk"):
				for sub in ch.get_children():
					if sub is Coin or sub is FuelPickup:
						targets.append(sub as Node2D)
			elif ch is Node2D:
				targets.append(ch as Node2D)
		var x1 := float(hole_cfg.get("x_end", x0))
		for ch in targets:
			var cx := ch.position.x
			# Pickups over the gap rise with the ramp lip, into the path of the jump
			if (ch is Coin or ch is FuelPickup) and cx > x0 and cx < x1:
				cx = x0
			if cx >= r0 - 10.0 and cx <= x0 + 10.0:
				var f_off := clampf((cx - _height_cache_min_x) / _height_cache_step - float(patch_lo), 0.0, float(orig_h.size() - 1))
				var oi := int(floorf(f_off))
				var ot := f_off - float(oi)
				var old_y := lerpf(orig_h[oi], orig_h[mini(oi + 1, orig_h.size() - 1)], ot)
				var new_y := get_height_at(cx)
				ch.position.y += (new_y - old_y)

	_storm_gaps.append(hole_cfg)
	set_meta("storm_gaps", _storm_gaps)
	_terrain_potholes.append(hole_cfg)
	set_meta("terrain_potholes", _terrain_potholes)

	if is_instance_valid(collision_poly):
		var static_body_node := collision_poly.get_parent()
		var pre_chunks: Array = prepared.get("pre_chunks", [])
		for entry_raw in pre_chunks:
			var entry: Dictionary = entry_raw
			var c_idx := int(entry["c_idx"])
			var old_main := static_body_node.get_node_or_null("RoadCollisionChunk_%03d" % c_idx) as CollisionPolygon2D
			var old_right := static_body_node.get_node_or_null("RoadCollisionChunk_%03d_R" % c_idx) as CollisionPolygon2D
			if is_instance_valid(old_main):
				old_main.name = "_ObsoleteChunk_%03d" % c_idx
			if is_instance_valid(old_right):
				old_right.name = "_ObsoleteChunk_%03d_R" % c_idx

			var new_nodes: Array = entry.get("nodes", [])
			for nd_raw in new_nodes:
				var nd := nd_raw as Dictionary
				var new_chunk := nd["node"] as CollisionPolygon2D
				if is_instance_valid(new_chunk) and not new_chunk.polygon.is_empty():
					new_chunk.name = String(nd["name"])
					if new_chunk.get_parent() != static_body_node:
						static_body_node.add_child(new_chunk)
					new_chunk.disabled = false

			for old_node in [old_main, old_right]:
				if is_instance_valid(old_node):
					old_node.disabled = true
					old_node.queue_free()
		prepared["pre_chunks"] = []

	var pre_visuals: Array = prepared.get("pre_visuals", [])
	if not pre_visuals.is_empty():
		var renderer := load("res://scripts/modes/indian_roads/RhythmRoadRenderer.gd")
		if renderer != null:
			var typed_vis: Array[Dictionary] = []
			for pv in pre_visuals:
				typed_vis.append(pv)
			renderer.commit_prepared_visual_chunks(typed_vis)
		prepared["pre_visuals"] = []
	else:
		var meta_prefix := String(get_meta("_active_rhythm_meta_prefix", ""))
		var state_id := String(prepared.get("state_id", active_route.state_id if active_route != null else "tamil_nadu"))
		if meta_prefix != "":
			var renderer2 := load("res://scripts/modes/indian_roads/RhythmRoadRenderer.gd")
			if renderer2 != null:
				renderer2.rebuild_overlapping_chunks(self, state_id, meta_prefix, r0 - 140.0, float(hole_cfg["x_end"]) + 140.0)

	var pre_vfx = prepared.get("pre_vfx", null)
	if is_instance_valid(pre_vfx):
		var vfx_parent: Node = props_container if is_instance_valid(props_container) else self
		vfx_parent.add_child(pre_vfx)
		if pre_vfx.has_method("trigger"):
			pre_vfx.trigger()
		set_meta("_last_storm_strike_vfx", pre_vfx)
	prepared["pre_vfx"] = null

	if _debug_overlay_visible and is_instance_valid(_debug_overlay):
		_debug_overlay.queue_redraw()
	return true

## Frees any uncommitted prebuilt collision, visual nodes, or VFX from a prepared storm gap.
func cleanup_prepared_storm_pothole(prepared: Dictionary) -> void:
	if prepared.is_empty():
		return
	for entry_raw in prepared.get("pre_chunks", []):
		for nd_raw in (entry_raw as Dictionary).get("nodes", []):
			var pn := (nd_raw as Dictionary).get("node") as CollisionPolygon2D
			if is_instance_valid(pn):
				if pn.get_parent() != null:
					pn.queue_free()
				else:
					pn.free()
	for vis_raw in prepared.get("pre_visuals", []):
		var fr := (vis_raw as Dictionary).get("fresh") as Node
		if is_instance_valid(fr):
			fr.free()
	var pv = prepared.get("pre_vfx", null)
	if is_instance_valid(pv):
		if pv is Node and (pv as Node).get_parent() != null:
			(pv as Node).queue_free()
		elif pv is Object:
			(pv as Node).free()
	prepared["pre_chunks"] = []
	prepared["pre_visuals"] = []
	prepared["pre_vfx"] = null

## Immediate storm gap convenience wrapper (prepare + atomic commit).
func apply_storm_pothole(hole_cfg: Dictionary) -> bool:
	var prep := prepare_storm_pothole(hole_cfg)
	if not bool(prep.get("ok", false)):
		return false
	return commit_prepared_storm_pothole(prep)

func _load_tex(path: String) -> Texture2D:
	if ResourceLoader.exists(path):
		return load(path) as Texture2D
	return null

## Exported games list only "x.png.import", the editor lists both "x.png" and "x.png.import",
## so the suffix is removed and each image is loaded once.
func _load_textures_in_folder(dir_path: String) -> Array[Texture2D]:
	var result: Array[Texture2D] = []
	var seen := {}
	var da := DirAccess.open(dir_path)
	if da:
		da.list_dir_begin()
		var file_name := da.get_next()
		while file_name != "":
			var image_name := file_name.trim_suffix(".import")
			if not da.current_is_dir() and image_name.ends_with(".png") and not seen.has(image_name):
				seen[image_name] = true
				var tex := _load_tex(dir_path.path_join(image_name))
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
	var s := 1.0
	var th := float(tex.get_height())
	if th > 0.0:
		s = target_height / th
		spr.scale = Vector2(s, s)
	var vis_w := maxf(20.0, float(tex.get_width()) * s)
	GroundContactShadowHelper.attach_shadow(
		props_container,
		Vector2(pos_x + 3.0, road_y + 2.0),
		clampf(vis_w * 0.80, 22.0, 170.0),
		clampf(vis_w * 0.16, 6.5, 20.0),
		0.34 if target_height <= 125.0 else 0.28,
		z_idx,
		false,
		false
	)
	spr.centered = true
	spr.position = Vector2(pos_x, road_y - (target_height * 0.5))
	spr.z_index = z_idx
	var tex_p := tex.resource_path.to_lower()
	var is_foliage := target_height >= 110.0 and (("tree_" in tex_p) or ("palm" in tex_p) or ("banyan" in tex_p) or ("neem" in tex_p) or ("babul" in tex_p) or ("gulmohar" in tex_p) or ("coconut" in tex_p) or ("banana" in tex_p) or ("acacia" in tex_p))
	if is_foliage:
		spr.material = GroundContactShadowHelper.get_shared_foliage_wind_material()
	elif target_height <= 175.0:
		spr.material = GroundContactShadowHelper.get_shared_prop_depth_material()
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

func _get_state_locations_base(state_id: String) -> String:
	match state_id:
		"tamil_nadu": return "res://assets/modes/indian_roadways/maps/starter/tamil_nadu/locations"
		"goa": return "res://assets/modes/indian_roadways/maps/optional/map_02/locations"
		"kerala": return "res://assets/modes/indian_roadways/maps/optional/map_03/locations"
		"rajasthan": return "res://assets/modes/indian_roadways/maps/optional/map_04/locations"
		"gujarat": return "res://assets/modes/indian_roadways/maps/optional/map_05/locations"
		"telangana": return "res://assets/modes/indian_roadways/maps/optional/map_06/locations"
		_: return "res://assets/modes/indian_roadways/maps/starter/tamil_nadu/locations"

## Art that ModeArt loads in the background before the mode opens.
static func mode_art() -> Array:
	return [CheckpointV2Scene, LandmarkV2Scene, FinishArchV2Scene, RoadsideLandmarkScene,
		KanyakumariGlassBridgeScene, CoinScene, FuelPickupScene, NitroPickupScene]
