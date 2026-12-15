class_name RoadsideLandmark
extends Node2D

## RoadsideLandmark: Reusable roadside tourist attraction component for Indian Roads mode.
## Displays authentic monuments, forts, temples, bridges, and natural attractions along the road,
## anchored cleanly to roadside ground with highway identification signboards.

const IndianRoadSignBoardScript = preload("res://scripts/modes/indian_roads/IndianRoadSignBoard.gd")
const LandmarkShadowHelper = preload("res://scripts/modes/indian_roads/GroundContactShadowHelper.gd")
const GoaLandmarkEnvScript = preload("res://scripts/modes/indian_roads/GoaLandmarkEnv.gd")
const KeralaLandmarkEnvScript = preload("res://scripts/modes/indian_roads/KeralaLandmarkEnv.gd")

const TN_LAYERED_SCENES: Dictionary = {
	"LOC-TN-03": "res://scenes/modes/indian_roads/visual_upgrade_v2/tn_landmarks/PadmanabhapuramPalace.tscn",
	"LOC-TN-06": "res://scenes/modes/indian_roads/visual_upgrade_v2/tn_landmarks/CourtallamWaterfalls.tscn",
	"LOC-TN-08": "res://scenes/modes/indian_roads/visual_upgrade_v2/tn_landmarks/SrivilliputhurAndalTemple.tscn",
	"LOC-TN-11": "res://scenes/modes/indian_roads/visual_upgrade_v2/tn_landmarks/SamanarHills.tscn",
	"LOC-TN-12": "res://scenes/modes/indian_roads/visual_upgrade_v2/tn_landmarks/RockfortTemple.tscn",
	"LOC-TN-13": "res://scenes/modes/indian_roads/visual_upgrade_v2/tn_landmarks/SrirangamTemple.tscn",
	"LOC-TN-14": "res://scenes/modes/indian_roads/visual_upgrade_v2/tn_landmarks/PerambalurGopuram.tscn",
}

signal landmark_discovered(landmark_id: String, place_name: String)

@export var landmark_id: String = ""
@export var placement_category: String = "roadside_landmark"
@export var state_id: String = ""
@export var place_name: String = ""
@export var location_district: String = ""
@export var landmark_category: String = "medium_monument"
@export var route_segment: String = ""
@export var classification: String = "hero_landmark"
@export var visual_asset_path: String = ""
@export var target_height: float = 240.0
@export var target_width: float = 0.0
@export var ground_offset_y: float = 0.0
@export var show_signboard: bool = true
@export var is_discovered: bool = false
@export var is_checkpoint: bool = false
@export var is_destination: bool = false
@export var is_offshore: bool = false
@export var coins_reward: int = 50

@onready var monument_sprite: Sprite2D = $MonumentSprite
@onready var ground_shadow: Sprite2D = get_node_or_null("GroundShadow")
@onready var signboard: Node2D = get_node_or_null("Signboard")
@onready var title_label: Label = get_node_or_null("Signboard/TitleLabel")
@onready var subtitle_label: Label = get_node_or_null("Signboard/SubtitleLabel")
@onready var trigger_area: Area2D = get_node_or_null("TriggerArea")

func _ready() -> void:
	_setup_monument()
	_setup_signboard()
	if is_instance_valid(trigger_area) and not trigger_area.body_entered.is_connected(_on_body_entered):
		trigger_area.body_entered.connect(_on_body_entered)

func _setup_monument() -> void:
	if placement_category == "drivable_structure":
		# Drivable structures (like Kanyakumari Glass Bridge) are physically modeled into the highway
		# terrain mesh and rendered with interactive glass bridge geometry, not static blocking sprites.
		if is_instance_valid(monument_sprite):
			monument_sprite.visible = false
		if is_instance_valid(ground_shadow):
			ground_shadow.visible = false
		if is_instance_valid(signboard):
			signboard.visible = false
		return

	if landmark_id in ["GOA-10", "GOA-11"]:
		if is_instance_valid(monument_sprite):
			monument_sprite.visible = false
		if is_instance_valid(ground_shadow):
			ground_shadow.visible = false
		var old_goa_env := get_node_or_null("GoaLandmarkEnv")
		if is_instance_valid(old_goa_env):
			old_goa_env.queue_free()
		var goa_env := GoaLandmarkEnvScript.new()
		goa_env.name = "GoaLandmarkEnv"
		if landmark_id == "GOA-11":
			goa_env.configure(GoaLandmarkEnvScript.EnvKind.PALOLEM_BEACH)
		else:
			goa_env.configure(GoaLandmarkEnvScript.EnvKind.DUDHSAGAR_FALLS)
		add_child(goa_env)
		return

	if landmark_id in ["LOC-KL-08", "LOC-KL-09"]:
		if is_instance_valid(monument_sprite):
			monument_sprite.visible = false
		if is_instance_valid(ground_shadow):
			ground_shadow.visible = false
		var old_ker_env := get_node_or_null("KeralaLandmarkEnv")
		if is_instance_valid(old_ker_env):
			old_ker_env.queue_free()
		var ker_env := KeralaLandmarkEnvScript.new()
		ker_env.name = "KeralaLandmarkEnv"
		if landmark_id == "LOC-KL-08":
			ker_env.configure(KeralaLandmarkEnvScript.EnvKind.VALARA_WATERFALLS)
		else:
			ker_env.configure(KeralaLandmarkEnvScript.EnvKind.CHEEYAPPARA_WATERFALLS)
		add_child(ker_env)
		return

	var target_sprite: Sprite2D = monument_sprite
	var old_layered := get_node_or_null("LayeredLandmarkEnv")
	if is_instance_valid(old_layered):
		old_layered.queue_free()

	if TN_LAYERED_SCENES.has(landmark_id):
		var scene_path: String = str(TN_LAYERED_SCENES[landmark_id])
		if ResourceLoader.exists(scene_path):
			var packed := load(scene_path) as PackedScene
			if packed:
				var layered_env := packed.instantiate()
				layered_env.name = "LayeredLandmarkEnv"
				add_child(layered_env)
				if is_instance_valid(monument_sprite):
					monument_sprite.visible = false
				if layered_env.has_method("get_monument_sprite"):
					var sub_spr: Sprite2D = layered_env.call("get_monument_sprite")
					if is_instance_valid(sub_spr):
						target_sprite = sub_spr

	if visual_asset_path == "" or not ResourceLoader.exists(visual_asset_path):
		return

	var tex: Texture2D = load(visual_asset_path) as Texture2D
	if not tex or not is_instance_valid(target_sprite):
		return

	target_sprite.texture = tex
	if target_sprite.material == null:
		target_sprite.material = LandmarkShadowHelper.get_shared_prop_depth_material()
	if state_id == "rajasthan":
		target_sprite.modulate = Color(0.91, 0.87, 0.82, 0.98)
	var th := float(tex.get_height())
	var tw := float(tex.get_width())

	if th > 0.0:
		var s := target_height / th
		if target_width > 0.0 and tw > 0.0:
			s = minf(target_height / th, target_width / tw)
		target_sprite.scale = Vector2(s, s)
		var effective_height := th * s
		var alpha_thresh := 0.55 if state_id in ["goa", "kerala", "gujarat", "rajasthan"] else (0.05 if state_id in ["tamil_nadu", "telangana"] else 0.03)
		var bottom_pad_px := _get_bottom_alpha_pad(visual_asset_path, tex, alpha_thresh) * s

		if is_offshore:
			# Offshore monuments sit in the coastal/lake water layer, cleanly seated without floating sky gap
			var off_lift := -144.0 if state_id == "telangana" else -30.0
			target_sprite.position = Vector2(0.0, ground_offset_y - (effective_height * 0.5) + off_lift + bottom_pad_px)
			target_sprite.z_index = -3
		else:
			# Roadside ground anchor: Base of monument rests flush behind the roadside shoulder
			var sink_px := 9.0 if state_id == "goa" else (7.0 if state_id == "rajasthan" else (6.0 if state_id == "tamil_nadu" else (5.0 if state_id in ["kerala", "gujarat"] else (1.5 if state_id == "telangana" else 2.0))))
			target_sprite.position = Vector2(0.0, ground_offset_y - (effective_height * 0.5) + bottom_pad_px + sink_px)
			match landmark_category:
				"tall_temple", "tall_tower":
					target_sprite.z_index = -2
				"large_fort", "palace":
					target_sprite.z_index = -2 if state_id == "telangana" else -3
				"distant_monument":
					target_sprite.z_index = -4
				"bridge", "aqueduct":
					target_sprite.z_index = -2
				_:
					target_sprite.z_index = -2
			if state_id in ["goa", "kerala", "gujarat", "rajasthan", "tamil_nadu", "telangana"]:
				_attach_goa_ground_plinth(tw * s, ground_offset_y, target_sprite.z_index - 1)


func _attach_goa_ground_plinth(vis_w: float, ground_y: float, plinth_z: int) -> void:
	var old_plinth := get_node_or_null("GoaGroundPlinth")
	if is_instance_valid(old_plinth):
		old_plinth.queue_free()
	var plinth := _GoaGroundPlinth.new()
	plinth.name = "GoaGroundPlinth"
	plinth.half_w = clampf(vis_w * 0.46, 70.0, 195.0)
	if state_id == "goa":
		if route_segment == "central_goa" or route_segment == "east_goa":
			plinth.top_col = Color(0.54, 0.30, 0.19, 0.95)
			plinth.rim_col = Color(0.42, 0.24, 0.15, 0.85)
		else:
			plinth.top_col = Color(0.68, 0.56, 0.36, 0.95)
			plinth.rim_col = Color(0.50, 0.42, 0.27, 0.85)
	elif state_id == "rajasthan":
		plinth.top_col = Color(0.72, 0.54, 0.32, 0.92)
		plinth.rim_col = Color(0.56, 0.40, 0.22, 0.82)
	elif state_id == "tamil_nadu":
		if route_segment in ["kanyakumari_coast", "chennai_city"]:
			plinth.top_col = Color(0.70, 0.56, 0.36, 0.94)
			plinth.rim_col = Color(0.52, 0.40, 0.25, 0.85)
		elif route_segment in ["trichy_heritage", "central_northern_plains"]:
			plinth.top_col = Color(0.32, 0.46, 0.24, 0.94)
			plinth.rim_col = Color(0.42, 0.34, 0.22, 0.85)
		else:
			plinth.top_col = Color(0.56, 0.36, 0.22, 0.95)
			plinth.rim_col = Color(0.42, 0.26, 0.16, 0.85)
	elif state_id == "telangana":
		if route_segment == "hussain_sagar":
			plinth.top_col = Color(0.43, 0.45, 0.47, 0.94)
			plinth.rim_col = Color(0.56, 0.58, 0.60, 0.86)
		elif route_segment in ["golconda_heritage", "golconda_destination"]:
			plinth.top_col = Color(0.49, 0.41, 0.33, 0.94)
			plinth.rim_col = Color(0.39, 0.32, 0.25, 0.85)
		else:
			plinth.top_col = Color(0.47, 0.42, 0.36, 0.94)
			plinth.rim_col = Color(0.37, 0.33, 0.28, 0.85)
	plinth.position = Vector2(0.0, ground_y + 2.0)
	plinth.z_index = plinth_z
	add_child(plinth)


class _GoaGroundPlinth extends Node2D:
	var half_w: float = 120.0
	var top_col: Color = Color(0.22, 0.54, 0.25, 1.0)
	var rim_col: Color = Color(0.38, 0.68, 0.32, 0.85)

	func _draw() -> void:
		# Softly tapered earthy/stone foundation embankment extending down behind the road verge (no hard rectangle)
		var bot_col := Color(top_col.r * 0.72, top_col.g * 0.72, top_col.b * 0.72, 0.0)
		var terrace := PackedVector2Array([
			Vector2(-half_w * 1.04, -2.0),
			Vector2(half_w * 1.04, -2.0),
			Vector2(half_w * 1.18, 28.0),
			Vector2(-half_w * 1.18, 28.0),
		])
		draw_polygon(terrace, PackedColorArray([top_col, top_col, bot_col, bot_col]))
		draw_rect(Rect2(-half_w * 0.92, -2.0, half_w * 1.84, 5.0), Color(0.08, 0.08, 0.06, 0.24))
		draw_line(Vector2(-half_w * 1.02, -1.0), Vector2(half_w * 1.02, -1.0), rim_col, 2.0, true)

static var _bottom_alpha_cache: Dictionary = {}

static func _get_bottom_alpha_pad(path: String, tex: Texture2D, alpha_thresh: float = 0.03) -> float:
	var cache_key := "%s|%.2f" % [path, alpha_thresh]
	if _bottom_alpha_cache.has(cache_key):
		return float(_bottom_alpha_cache[cache_key])
	var img: Image = tex.get_image()
	if img == null or img.is_empty():
		_bottom_alpha_cache[cache_key] = 0.0
		return 0.0
	var w := img.get_width()
	var h := img.get_height()
	var pad := 0
	var step_x := maxi(1, w / 48)
	for y in range(h - 1, -1, -1):
		var has_opaque := false
		for x in range(0, w, step_x):
			if img.get_pixel(x, y).a > alpha_thresh:
				has_opaque = true
				break
		if has_opaque:
			break
		pad += 1
	_bottom_alpha_cache[cache_key] = float(pad)
	return float(pad)

func _setup_signboard() -> void:
	if not is_instance_valid(signboard):
		return

	if placement_category == "drivable_structure":
		signboard.visible = false
		return

	signboard.visible = show_signboard
	if not show_signboard:
		return

	signboard.z_index = -1 # Always behind vehicle

	if is_instance_valid(title_label):
		title_label.text = place_name.to_upper()
	if is_instance_valid(subtitle_label):
		subtitle_label.text = location_district

	# Dynamic signboard width for crystal-clear readability
	var sign_bg: ColorRect = signboard.get_node_or_null("SignBg")
	var sign_border: ReferenceRect = signboard.get_node_or_null("SignBorder")
	var title_len: int = place_name.length()
	var half_w: float = 110.0
	if title_len > 16:
		half_w = maxf(110.0, float(title_len) * 5.4 + 18.0)
	if is_instance_valid(sign_bg):
		sign_bg.offset_left = -half_w
		sign_bg.offset_right = half_w
	if is_instance_valid(sign_border):
		sign_border.offset_left = -half_w
		sign_border.offset_right = half_w
	if is_instance_valid(title_label):
		title_label.offset_left = -half_w + 4.0
		title_label.offset_right = half_w - 4.0
	if is_instance_valid(subtitle_label):
		subtitle_label.offset_left = -half_w + 4.0
		subtitle_label.offset_right = half_w - 4.0

	if is_offshore:
		# Offshore monument (e.g. Thiruvalluvar Statue): positioned on approach platform to the left
		# Elevated clear of vehicle and monument pedestal
		signboard.position = Vector2(-220.0, -115.0)
		signboard.z_index = -2
	else:
		# Roadside landmark: positioned at road shoulder, well clear of vehicle and monument
		if state_id in ["goa", "kerala", "gujarat", "rajasthan", "tamil_nadu", "telangana"]:
			var extra_pad := 170.0 if state_id in ["kerala", "gujarat", "rajasthan"] else 135.0
			var min_x := 295.0 if state_id in ["kerala", "gujarat", "rajasthan"] else 265.0
			var clear_x := -maxf(min_x, (target_width * 0.5 if target_width > 0.0 else 160.0) + extra_pad)
			signboard.position = Vector2(clear_x, -100.0)
			signboard.z_index = -1
		else:
			signboard.position = Vector2(-180.0, -100.0)
			signboard.z_index = -2

	# Replace legacy ColorRect box visuals with professional IndianRoadSignBoard
	for legacy_name in ["SignPost", "SignBg", "SignBorder", "TitleLabel", "SubtitleLabel"]:
		var legacy_node := signboard.get_node_or_null(legacy_name)
		if is_instance_valid(legacy_node):
			legacy_node.visible = false

	var old_board := signboard.get_node_or_null("IndianRoadSignBoard")
	if is_instance_valid(old_board):
		old_board.queue_free()

	var board := IndianRoadSignBoardScript.new()
	board.name = "IndianRoadSignBoard"
	board.configure(
		IndianRoadSignBoardScript.SignType.TOURIST,
		place_name,
		location_district,
		"",
		"",
		IndianRoadSignBoardScript.WarningKind.SPEED_BREAKER,
		true,
		0.0,
		-signboard.position.y
	)
	signboard.add_child(board)

func _on_body_entered(body: Node) -> void:
	if is_discovered:
		return

	if body is VehicleController or body.is_in_group("vehicle") or body.name == "Vehicle" or body.get_parent() is VehicleController:
		discover_landmark()

func discover_landmark() -> void:
	if is_discovered:
		return
	is_discovered = true

	# Celebrate with gentle elevation bounce
	if is_instance_valid(monument_sprite):
		var tw := create_tween()
		if is_instance_valid(tw):
			tw.tween_property(monument_sprite, "position:y", monument_sprite.position.y - 14.0, 0.25).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
			tw.tween_property(monument_sprite, "position:y", monument_sprite.position.y, 0.25).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)

	landmark_discovered.emit(landmark_id, place_name)
