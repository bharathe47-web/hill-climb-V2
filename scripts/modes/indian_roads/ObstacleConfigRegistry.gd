class_name ObstacleConfigRegistry
extends RefCounted

## ObstacleConfigRegistry: Data-driven multi-map obstacle configuration, UI presentation specs,
## difficulty tier progression, and gameplay effect metadata for Indian Roads V2.
## IMPORTANT: Tamil Nadu ("tamil_nadu") is explicitly EXCLUDED and retains its own untouched system.

const EXCLUDED_STATES: Array[String] = ["tamil_nadu"]
const UPGRADED_STATES: Array[String] = ["goa", "kerala", "rajasthan", "gujarat", "telangana"]

enum Difficulty {
	EASY = 0,
	MEDIUM = 1,
	HARD = 2,
	EXPERT = 3,
}

enum Behavior {
	STATIC = 0,
	SURFACE = 1,
	CROSSING = 2,
	MOVING = 3,
	VISIBILITY = 4,
}

enum HazardId {
	SPEED_BREAKER_SMALL = 0,
	SPEED_BREAKER_MEDIUM = 1,
	SMALL_STONE = 2,
	MEDIUM_ROCK = 3,
	ROCK_CLUSTER = 4,
	POTHOLE_SMALL = 5,
	POTHOLE_MEDIUM = 6,
	FALLEN_BRANCH = 7,
	SAND_DRIFT = 8,
	GRAVEL_PATCH = 9,
	ROADWORK_BARRICADE = 10,
	TRAFFIC_CONE = 11,
	WATERLOGGED_ROAD = 12,
	WATER_TANKER = 16,
	HEAVY_TRUCK = 17,
	FOG_MIST_BANK = 18,
	DUST_STORM_GUST = 19,
	TRAFFIC_DIVERSION = 20,
}

const DIFFICULTY_LABELS: Dictionary = {
	Difficulty.EASY: "EASY",
	Difficulty.MEDIUM: "MEDIUM",
	Difficulty.HARD: "HARD",
	Difficulty.EXPERT: "EXPERT",
}

const DIFFICULTY_COLORS: Dictionary = {
	Difficulty.EASY: Color(0.28, 0.86, 0.52, 1.0),
	Difficulty.MEDIUM: Color(1.0, 0.78, 0.18, 1.0),
	Difficulty.HARD: Color(1.0, 0.45, 0.16, 1.0),
	Difficulty.EXPERT: Color(0.96, 0.24, 0.30, 1.0),
}

static var _catalog: Dictionary = {}


static func is_state_excluded(state_id: String) -> bool:
	return state_id in EXCLUDED_STATES or not (state_id in UPGRADED_STATES)


static func get_difficulty_for_progress(progress: float) -> int:
	if progress < 0.26:
		return Difficulty.EASY
	elif progress < 0.52:
		return Difficulty.MEDIUM
	elif progress < 0.78:
		return Difficulty.HARD
	return Difficulty.EXPERT


static func get_catalog() -> Dictionary:
	if not _catalog.is_empty():
		return _catalog

	_catalog = {
		HazardId.SPEED_BREAKER_SMALL: {
			"id": HazardId.SPEED_BREAKER_SMALL,
			"key": "speed_breaker_small",
			"category": "TRAFFIC CALMING",
			"title": "SPEED BREAKER",
			"warning_msg": "Ease throttle smoothly before the painted hump.",
			"action_hint": "CHECK SPEED",
			"difficulty": Difficulty.EASY,
			"behavior": Behavior.STATIC,
			"maps": UPGRADED_STATES,
			"warning_lead_m": 44.0,
			"span_px": 95.0,
			"speed_limit_kmh": 19.0,
			"speed_px_s": 0.0,
			"collision_extent": Vector2(46.0, 9.0),
			"accent_color": Color(0.98, 0.80, 0.16, 1.0),
			"icon_kind": "speed_breaker",
			"effect": {"pass_coins": 5, "bump_dx": -55.0, "bump_dy": -40.0},
		},
		HazardId.SPEED_BREAKER_MEDIUM: {
			"id": HazardId.SPEED_BREAKER_MEDIUM,
			"key": "speed_breaker_medium",
			"category": "ROAD HAZARD",
			"title": "TALL SPEED BREAKER",
			"warning_msg": "Slow down to prevent a harsh suspension bounce.",
			"action_hint": "SLOW DOWN",
			"difficulty": Difficulty.MEDIUM,
			"behavior": Behavior.STATIC,
			"maps": UPGRADED_STATES,
			"warning_lead_m": 48.0,
			"span_px": 115.0,
			"speed_limit_kmh": 16.5,
			"speed_px_s": 0.0,
			"collision_extent": Vector2(54.0, 14.0),
			"accent_color": Color(1.0, 0.68, 0.14, 1.0),
			"icon_kind": "speed_breaker",
			"effect": {"pass_coins": 8, "bump_dx": -90.0, "bump_dy": -65.0},
		},
		HazardId.POTHOLE_SMALL: {
			"id": HazardId.POTHOLE_SMALL,
			"key": "pothole_small",
			"category": "ROAD HAZARD",
			"title": "DAMAGED ASPHALT",
			"warning_msg": "Rough dip ahead — hold balance across the break.",
			"action_hint": "STEADY PACE",
			"difficulty": Difficulty.EASY,
			"behavior": Behavior.SURFACE,
			"maps": ["goa", "kerala", "rajasthan", "gujarat", "telangana"],
			"warning_lead_m": 42.0,
			"span_px": 75.0,
			"speed_limit_kmh": 21.0,
			"speed_px_s": 0.0,
			"collision_extent": Vector2(28.0, 6.0),
			"accent_color": Color(0.96, 0.64, 0.20, 1.0),
			"icon_kind": "pothole",
			"effect": {"grip_mult": 0.85, "drag": 0.45, "wobble": 0.35, "pass_coins": 5},
		},
		HazardId.POTHOLE_MEDIUM: {
			"id": HazardId.POTHOLE_MEDIUM,
			"key": "pothole_medium",
			"category": "ROAD HAZARD",
			"title": "POTHOLE AHEAD",
			"warning_msg": "Slow down and absorb the damaged road dip cleanly.",
			"action_hint": "SLOW & BALANCE",
			"difficulty": Difficulty.MEDIUM,
			"behavior": Behavior.SURFACE,
			"maps": ["goa", "kerala", "rajasthan", "gujarat", "telangana"],
			"warning_lead_m": 48.0,
			"span_px": 95.0,
			"speed_limit_kmh": 18.0,
			"speed_px_s": 0.0,
			"collision_extent": Vector2(36.0, 8.0),
			"accent_color": Color(1.0, 0.48, 0.16, 1.0),
			"icon_kind": "pothole",
			"effect": {"grip_mult": 0.72, "drag": 0.75, "wobble": 0.55, "bump_dx": -65.0, "bump_dy": 25.0, "pass_coins": 8},
		},
		HazardId.SMALL_STONE: {
			"id": HazardId.SMALL_STONE,
			"key": "small_stone",
			"category": "DEBRIS ALERT",
			"title": "LOOSE STONE",
			"warning_msg": "Roll gently over small shoulder rock debris.",
			"action_hint": "KEEP GRIP",
			"difficulty": Difficulty.EASY,
			"behavior": Behavior.STATIC,
			"maps": UPGRADED_STATES,
			"warning_lead_m": 38.0,
			"span_px": 40.0,
			"speed_limit_kmh": 22.0,
			"speed_px_s": 0.0,
			"collision_extent": Vector2(12.0, 10.0),
			"accent_color": Color(0.75, 0.82, 0.88, 1.0),
			"icon_kind": "rock",
			"effect": {"pass_coins": 4},
		},
		HazardId.MEDIUM_ROCK: {
			"id": HazardId.MEDIUM_ROCK,
			"key": "medium_rock",
			"category": "DEBRIS ALERT",
			"title": "BOULDER ON ROAD",
			"warning_msg": "Heavy rock ahead — control speed on impact.",
			"action_hint": "BRACE IMPACT",
			"difficulty": Difficulty.MEDIUM,
			"behavior": Behavior.STATIC,
			"maps": UPGRADED_STATES,
			"warning_lead_m": 46.0,
			"span_px": 60.0,
			"speed_limit_kmh": 17.5,
			"speed_px_s": 0.0,
			"collision_extent": Vector2(18.0, 15.0),
			"accent_color": Color(0.95, 0.62, 0.24, 1.0),
			"icon_kind": "rock",
			"effect": {"pass_coins": 8},
		},
		HazardId.ROCK_CLUSTER: {
			"id": HazardId.ROCK_CLUSTER,
			"key": "rock_cluster",
			"category": "TERRAIN HAZARD",
			"title": "ROCKSLIDE DEBRIS",
			"warning_msg": "Uneven rock cluster — modulate gas to clear.",
			"action_hint": "MODULATE GAS",
			"difficulty": Difficulty.HARD,
			"behavior": Behavior.STATIC,
			"maps": UPGRADED_STATES,
			"warning_lead_m": 50.0,
			"span_px": 95.0,
			"speed_limit_kmh": 16.0,
			"speed_px_s": 0.0,
			"collision_extent": Vector2(36.0, 14.0),
			"accent_color": Color(0.98, 0.42, 0.18, 1.0),
			"icon_kind": "rock",
			"effect": {"pass_coins": 10},
		},
		HazardId.FALLEN_BRANCH: {
			"id": HazardId.FALLEN_BRANCH,
			"key": "fallen_branch",
			"category": "FOREST HAZARD",
			"title": "FALLEN TREE BRANCH",
			"warning_msg": "Timber limb partially blocks road — adjust pitch cleanly.",
			"action_hint": "CARRY MOMENTUM",
			"difficulty": Difficulty.MEDIUM,
			"behavior": Behavior.STATIC,
			"maps": ["goa", "kerala"],
			"warning_lead_m": 48.0,
			"span_px": 70.0,
			"speed_limit_kmh": 20.0,
			"speed_px_s": 0.0,
			"collision_extent": Vector2(30.0, 10.0),
			"accent_color": Color(0.45, 0.85, 0.42, 1.0),
			"icon_kind": "branch",
			"effect": {"pass_coins": 10},
		},
		HazardId.SAND_DRIFT: {
			"id": HazardId.SAND_DRIFT,
			"key": "sand_drift",
			"category": "SURFACE HAZARD",
			"title": "LOOSE SAND DRIFT",
			"warning_msg": "Soft sand saps wheel traction — maintain steady pull.",
			"action_hint": "KEEP MOMENTUM",
			"difficulty": Difficulty.MEDIUM,
			"behavior": Behavior.SURFACE,
			"maps": ["goa", "rajasthan", "gujarat"],
			"warning_lead_m": 45.0,
			"span_px": 180.0,
			"speed_limit_kmh": 20.0,
			"speed_px_s": 0.0,
			"collision_extent": Vector2(90.0, 6.0),
			"accent_color": Color(0.96, 0.78, 0.36, 1.0),
			"icon_kind": "sand",
			"effect": {"grip_mult": 0.64, "drag": 0.95, "wobble": 0.25, "pass_coins": 8},
		},
		HazardId.GRAVEL_PATCH: {
			"id": HazardId.GRAVEL_PATCH,
			"key": "gravel_patch",
			"category": "SURFACE HAZARD",
			"title": "LOOSE GRAVEL",
			"warning_msg": "Skid risk on loose aggregate — avoid hard braking.",
			"action_hint": "LOW TRACTION",
			"difficulty": Difficulty.EASY,
			"behavior": Behavior.SURFACE,
			"maps": ["goa", "kerala", "rajasthan", "gujarat", "telangana"],
			"warning_lead_m": 42.0,
			"span_px": 160.0,
			"speed_limit_kmh": 20.0,
			"speed_px_s": 0.0,
			"collision_extent": Vector2(80.0, 5.0),
			"accent_color": Color(0.84, 0.78, 0.62, 1.0),
			"icon_kind": "gravel",
			"effect": {"grip_mult": 0.70, "drag": 0.60, "wobble": 0.45, "pass_coins": 6},
		},
		HazardId.ROADWORK_BARRICADE: {
			"id": HazardId.ROADWORK_BARRICADE,
			"key": "roadwork_barricade",
			"category": "ROAD WORK",
			"title": "CONSTRUCTION BARRICADE",
			"warning_msg": "Slow for temporary roadwork barrier & work zone.",
			"action_hint": "REDUCE SPEED",
			"difficulty": Difficulty.MEDIUM,
			"behavior": Behavior.STATIC,
			"maps": UPGRADED_STATES,
			"warning_lead_m": 50.0,
			"span_px": 80.0,
			"speed_limit_kmh": 16.5,
			"speed_px_s": 0.0,
			"collision_extent": Vector2(24.0, 14.0),
			"accent_color": Color(1.0, 0.52, 0.14, 1.0),
			"icon_kind": "barricade",
			"effect": {"pass_coins": 8},
		},
		HazardId.TRAFFIC_CONE: {
			"id": HazardId.TRAFFIC_CONE,
			"key": "traffic_cone",
			"category": "LANE CONTROL",
			"title": "TRAFFIC CONE ZONE",
			"warning_msg": "Tight channel marked with safety cones ahead.",
			"action_hint": "STAY STEADY",
			"difficulty": Difficulty.EASY,
			"behavior": Behavior.STATIC,
			"maps": UPGRADED_STATES,
			"warning_lead_m": 40.0,
			"span_px": 45.0,
			"speed_limit_kmh": 21.0,
			"speed_px_s": 0.0,
			"collision_extent": Vector2(12.0, 10.0),
			"accent_color": Color(1.0, 0.44, 0.10, 1.0),
			"icon_kind": "cone",
			"effect": {"pass_coins": 5},
		},
		HazardId.WATERLOGGED_ROAD: {
			"id": HazardId.WATERLOGGED_ROAD,
			"key": "waterlogged_road",
			"category": "MONSOON HAZARD",
			"title": "WATERLOGGED ROAD",
			"warning_msg": "Standing floodwater reduces steering grip and drags speed.",
			"action_hint": "HYDROPLANE RISK",
			"difficulty": Difficulty.HARD,
			"behavior": Behavior.SURFACE,
			"maps": ["kerala", "goa"],
			"warning_lead_m": 52.0,
			"span_px": 320.0,
			"speed_limit_kmh": 16.0,
			"speed_px_s": 0.0,
			"collision_extent": Vector2(160.0, 8.0),
			"accent_color": Color(0.24, 0.78, 1.0, 1.0),
			"icon_kind": "water",
			"effect": {"grip_mult": 0.52, "drag": 1.35, "wobble": 0.85, "pass_coins": 12},
		},
		HazardId.WATER_TANKER: {
			"id": HazardId.WATER_TANKER,
			"key": "water_tanker",
			"category": "HEAVY VEHICLE",
			"title": "WATER TANKER AHEAD",
			"warning_msg": "Slow heavy water tanker cruising ahead — control closing speed!",
			"action_hint": "HEAVY TRAFFIC",
			"difficulty": Difficulty.HARD,
			"behavior": Behavior.MOVING,
			"maps": ["gujarat", "telangana"],
			"warning_lead_m": 60.0,
			"span_px": 145.0,
			"speed_limit_kmh": 16.0,
			"speed_px_s": 240.0,
			"collision_extent": Vector2(56.0, 32.0),
			"accent_color": Color(0.32, 0.80, 0.98, 1.0),
			"icon_kind": "tanker",
			"effect": {"bump_dx": -240.0, "bump_dy": -50.0, "pass_coins": 16},
		},
		HazardId.HEAVY_TRUCK: {
			"id": HazardId.HEAVY_TRUCK,
			"key": "heavy_truck",
			"category": "HIGHWAY TRAFFIC",
			"title": "HEAVY FREIGHT TRUCK",
			"warning_msg": "Lumbering highway truck ahead — brake smoothly before contact!",
			"action_hint": "BRAKE / BOOST OVER",
			"difficulty": Difficulty.EXPERT,
			"behavior": Behavior.MOVING,
			"maps": ["rajasthan", "gujarat", "telangana"],
			"warning_lead_m": 62.0,
			"span_px": 150.0,
			"speed_limit_kmh": 16.0,
			"speed_px_s": 220.0,
			"collision_extent": Vector2(58.0, 34.0),
			"accent_color": Color(0.98, 0.36, 0.26, 1.0),
			"icon_kind": "truck",
			"effect": {"bump_dx": -260.0, "bump_dy": -55.0, "pass_coins": 18},
		},
		HazardId.FOG_MIST_BANK: {
			"id": HazardId.FOG_MIST_BANK,
			"key": "fog_mist_bank",
			"category": "VISIBILITY ALERT",
			"title": "DENSE GHAT FOG",
			"warning_msg": "Mountain mist ahead reduces road visibility temporarily.",
			"action_hint": "CAUTION LOW VIS",
			"difficulty": Difficulty.HARD,
			"behavior": Behavior.VISIBILITY,
			"maps": ["kerala", "goa"],
			"warning_lead_m": 54.0,
			"span_px": 420.0,
			"speed_limit_kmh": 17.5,
			"speed_px_s": 0.0,
			"collision_extent": Vector2(210.0, 40.0),
			"accent_color": Color(0.70, 0.88, 1.0, 1.0),
			"icon_kind": "fog",
			"effect": {"grip_mult": 0.82, "drag": 0.45, "visibility_dim": 0.48, "pass_coins": 12},
		},
		HazardId.DUST_STORM_GUST: {
			"id": HazardId.DUST_STORM_GUST,
			"key": "dust_storm_gust",
			"category": "DESERT SQUALL",
			"title": "DESERT DUST GUST",
			"warning_msg": "Swirling Thar dust reduces sight & pushes headwind drag!",
			"action_hint": "HOLD THROTTLE",
			"difficulty": Difficulty.EXPERT,
			"behavior": Behavior.VISIBILITY,
			"maps": ["rajasthan", "gujarat"],
			"warning_lead_m": 56.0,
			"span_px": 400.0,
			"speed_limit_kmh": 18.0,
			"speed_px_s": 0.0,
			"collision_extent": Vector2(200.0, 40.0),
			"accent_color": Color(0.98, 0.68, 0.30, 1.0),
			"icon_kind": "dust",
			"effect": {"grip_mult": 0.78, "drag": 1.15, "visibility_dim": 0.50, "pass_coins": 14},
		},
		HazardId.TRAFFIC_DIVERSION: {
			"id": HazardId.TRAFFIC_DIVERSION,
			"key": "traffic_diversion",
			"category": "LANE DIVERSION",
			"title": "WORKZONE DIVERSION",
			"warning_msg": "Narrowed cone & barrier chute — slow carefully through.",
			"action_hint": "TIGHT CHUTE",
			"difficulty": Difficulty.EXPERT,
			"behavior": Behavior.SURFACE,
			"maps": ["gujarat", "telangana", "kerala", "goa"],
			"warning_lead_m": 56.0,
			"span_px": 240.0,
			"speed_limit_kmh": 15.0,
			"speed_px_s": 0.0,
			"collision_extent": Vector2(120.0, 14.0),
			"accent_color": Color(1.0, 0.34, 0.24, 1.0),
			"icon_kind": "barricade",
			"effect": {"grip_mult": 0.86, "drag": 0.80, "bump_dx": -95.0, "bump_dy": -30.0, "pass_coins": 16},
		},
	}
	return _catalog


static func get_hazard_spec(hazard_id: int) -> Dictionary:
	var cat := get_catalog()
	if cat.has(hazard_id):
		return cat[hazard_id]
	return cat.get(HazardId.POTHOLE_SMALL, {})


## Weighted hazard pool per upgraded non-Tamil Nadu map and 4-tier progression level.
static func get_map_weighted_pool(state_id: String, diff_tier: int, dist_m: float = 0.0) -> Array:
	if is_state_excluded(state_id):
		return []

	match state_id:
		"kerala":
			match diff_tier:
				Difficulty.EASY:
					return [
						[HazardId.SPEED_BREAKER_SMALL, 34],
						[HazardId.POTHOLE_SMALL, 28],
						[HazardId.GRAVEL_PATCH, 22],
						[HazardId.TRAFFIC_CONE, 16],
					]
				Difficulty.MEDIUM:
					return [
						[HazardId.FALLEN_BRANCH, 28],
						[HazardId.ROADWORK_BARRICADE, 22],
						[HazardId.POTHOLE_MEDIUM, 26],
						[HazardId.SPEED_BREAKER_MEDIUM, 24],
					]
				Difficulty.HARD:
					return [
						[HazardId.WATERLOGGED_ROAD, 32],
						[HazardId.FOG_MIST_BANK, 24],
						[HazardId.FALLEN_BRANCH, 24],
						[HazardId.ROADWORK_BARRICADE, 20],
					]
				_:
					return [
						[HazardId.WATERLOGGED_ROAD, 36],
						[HazardId.FOG_MIST_BANK, 34],
						[HazardId.TRAFFIC_DIVERSION, 30],
					]

		"gujarat":
			match diff_tier:
				Difficulty.EASY:
					return [
						[HazardId.SPEED_BREAKER_SMALL, 34],
						[HazardId.SAND_DRIFT, 26],
						[HazardId.GRAVEL_PATCH, 22],
						[HazardId.TRAFFIC_CONE, 18],
					]
				Difficulty.MEDIUM:
					return [
						[HazardId.ROADWORK_BARRICADE, 28],
						[HazardId.SAND_DRIFT, 26],
						[HazardId.SPEED_BREAKER_MEDIUM, 24],
						[HazardId.POTHOLE_MEDIUM, 22],
					]
				Difficulty.HARD:
					return [
						[HazardId.WATER_TANKER, 36],
						[HazardId.TRAFFIC_DIVERSION, 32],
						[HazardId.SAND_DRIFT, 32],
					]
				_:
					return [
						[HazardId.WATER_TANKER, 26],
						[HazardId.HEAVY_TRUCK, 26],
						[HazardId.TRAFFIC_DIVERSION, 26],
						[HazardId.DUST_STORM_GUST, 22],
					]

		"rajasthan":
			match diff_tier:
				Difficulty.EASY:
					return [
						[HazardId.SAND_DRIFT, 32],
						[HazardId.SPEED_BREAKER_SMALL, 28],
						[HazardId.GRAVEL_PATCH, 24],
						[HazardId.TRAFFIC_CONE, 16],
					]
				Difficulty.MEDIUM:
					return [
						[HazardId.SAND_DRIFT, 38],
						[HazardId.GRAVEL_PATCH, 28],
						[HazardId.POTHOLE_MEDIUM, 34],
					]
				Difficulty.HARD:
					return [
						[HazardId.DUST_STORM_GUST, 38],
						[HazardId.ROADWORK_BARRICADE, 32],
						[HazardId.SAND_DRIFT, 30],
					]
				_:
					return [
						[HazardId.DUST_STORM_GUST, 40],
						[HazardId.HEAVY_TRUCK, 36],
						[HazardId.TRAFFIC_DIVERSION, 24],
					]

		"goa":
			# Preserve Goa's distinct 4 zones while adding dynamic monsoon/coastal/urban hazards
			match diff_tier:
				Difficulty.EASY:
					return [
						[HazardId.SPEED_BREAKER_SMALL, 34],
						[HazardId.SAND_DRIFT, 30],
						[HazardId.TRAFFIC_CONE, 18],
						[HazardId.POTHOLE_SMALL, 18],
					]
				Difficulty.MEDIUM:
					return [
						[HazardId.ROADWORK_BARRICADE, 28],
						[HazardId.SPEED_BREAKER_MEDIUM, 26],
						[HazardId.POTHOLE_MEDIUM, 24],
						[HazardId.GRAVEL_PATCH, 22],
					]
				Difficulty.HARD:
					if dist_m >= 600.0 and dist_m <= 920.0:
						return [
							[HazardId.WATERLOGGED_ROAD, 32],
							[HazardId.FALLEN_BRANCH, 28],
							[HazardId.FOG_MIST_BANK, 24],
							[HazardId.GRAVEL_PATCH, 16],
						]
					return [
						[HazardId.WATERLOGGED_ROAD, 34],
						[HazardId.FALLEN_BRANCH, 32],
						[HazardId.TRAFFIC_DIVERSION, 34],
					]
				_:
					return [
						[HazardId.WATERLOGGED_ROAD, 36],
						[HazardId.TRAFFIC_DIVERSION, 34],
						[HazardId.SAND_DRIFT, 30],
					]

		"telangana":
			match diff_tier:
				Difficulty.EASY:
					return [
						[HazardId.SPEED_BREAKER_SMALL, 34],
						[HazardId.GRAVEL_PATCH, 24],
						[HazardId.POTHOLE_SMALL, 22],
						[HazardId.TRAFFIC_CONE, 20],
					]
				Difficulty.MEDIUM:
					return [
						[HazardId.ROADWORK_BARRICADE, 36],
						[HazardId.SPEED_BREAKER_MEDIUM, 34],
						[HazardId.GRAVEL_PATCH, 30],
					]
				Difficulty.HARD:
					return [
						[HazardId.WATER_TANKER, 36],
						[HazardId.TRAFFIC_DIVERSION, 34],
						[HazardId.POTHOLE_MEDIUM, 30],
					]
				_:
					return [
						[HazardId.HEAVY_TRUCK, 36],
						[HazardId.TRAFFIC_DIVERSION, 34],
						[HazardId.WATER_TANKER, 30],
					]

	return []
