class_name RoadsideLandmark
extends Node2D

## RoadsideLandmark: Reusable roadside tourist attraction component for Indian Roads mode.
## Displays authentic monuments, forts, temples, bridges, and natural attractions along the road,
## anchored cleanly to roadside ground with highway identification signboards.

const IndianRoadSignBoardScript = preload("res://scripts/modes/indian_roads/IndianRoadSignBoard.gd")
const LandmarkShadowHelper = preload("res://scripts/modes/indian_roads/GroundContactShadowHelper.gd")
const GoaLandmarkEnvScript = preload("res://scripts/modes/indian_roads/GoaLandmarkEnv.gd")
const KeralaLandmarkEnvScript = preload("res://scripts/modes/indian_roads/KeralaLandmarkEnv.gd")
const PLACE_MARK_FONT_BOLD: Font = preload("res://assets/fonts/NotoSans-Bold.ttf")
const PLACE_MARK_FONT_REG: Font = preload("res://assets/fonts/NotoSans-Regular.ttf")

const TN_LAYERED_SCENES: Dictionary = {
	"LOC-TN-03": "res://scenes/modes/indian_roads/visual_upgrade_v2/tn_landmarks/PadmanabhapuramPalace.tscn",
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
		_attach_place_mark(-225.0)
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
		_attach_place_mark(-225.0)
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
		# Cap monument height so tall landmarks stay fully visible beneath the top HUD bar on mobile & desktop.
		var max_h := 285.0
		if is_offshore:
			var off_lift_cap := -38.0 if state_id == "telangana" else -30.0
			max_h = maxf(210.0, 295.0 + off_lift_cap)
		var eff_target_h := minf(target_height, max_h)
		var s := eff_target_h / th
		if target_width > 0.0 and tw > 0.0:
			s = minf(eff_target_h / th, target_width / tw)
		target_sprite.scale = Vector2(s, s)
		var effective_height := th * s
		var alpha_thresh := 0.55 if state_id in ["goa", "kerala", "gujarat", "rajasthan"] else (0.05 if state_id in ["tamil_nadu", "telangana"] else 0.03)
		var bottom_pad_px := _get_bottom_alpha_pad(visual_asset_path, tex, alpha_thresh) * s

		if is_offshore:
			# Offshore monuments sit in the coastal/lake water layer, cleanly seated without floating sky gap
			var off_lift := -38.0 if state_id == "telangana" else -30.0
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

		var top_pad_px := _get_top_alpha_pad(visual_asset_path, tex, alpha_thresh) * s
		var sprite_top_y := target_sprite.position.y - (effective_height * 0.5) + top_pad_px
		_attach_place_mark(maxf(sprite_top_y - 8.0, -292.0))


func _attach_goa_ground_plinth(vis_w: float, ground_y: float, plinth_z: int) -> void:
	var old_plinth := get_node_or_null("GoaGroundPlinth")
	if is_instance_valid(old_plinth):
		old_plinth.queue_free()
	var plinth := _GoaGroundPlinth.new()
	plinth.name = "GoaGroundPlinth"
	plinth.half_w = clampf(vis_w * 0.46, 70.0, 290.0)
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
static var _top_alpha_cache: Dictionary = {}

static func _get_bottom_alpha_pad(path: String, tex: Texture2D, alpha_thresh: float = 0.03) -> float:
	var cache_key := "%s|%.2f" % [path, alpha_thresh]
	if _bottom_alpha_cache.has(cache_key):
		return float(_bottom_alpha_cache[cache_key])
	if tex == null or DisplayServer.get_name() == "headless":
		_bottom_alpha_cache[cache_key] = 0.0
		return 0.0
	var img: Image = tex.get_image()
	if img == null or img.is_empty():
		_bottom_alpha_cache[cache_key] = 0.0
		return 0.0
	if img.is_compressed():
		img.decompress()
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

static func _get_top_alpha_pad(path: String, tex: Texture2D, alpha_thresh: float = 0.03) -> float:
	var cache_key := "%s|%.2f" % [path, alpha_thresh]
	if _top_alpha_cache.has(cache_key):
		return float(_top_alpha_cache[cache_key])
	if tex == null or DisplayServer.get_name() == "headless":
		_top_alpha_cache[cache_key] = 0.0
		return 0.0
	var img: Image = tex.get_image()
	if img == null or img.is_empty():
		_top_alpha_cache[cache_key] = 0.0
		return 0.0
	var w := img.get_width()
	var h := img.get_height()
	var pad := 0
	var step_x := maxi(1, w / 48)
	for y in range(0, h):
		var has_opaque := false
		for x in range(0, w, step_x):
			if img.get_pixel(x, y).a > alpha_thresh:
				has_opaque = true
				break
		if has_opaque:
			break
		pad += 1
	_top_alpha_cache[cache_key] = float(pad)
	return float(pad)

func _attach_place_mark(tip_y: float) -> void:
	var old_mark := get_node_or_null("PlaceMarkBadge")
	if is_instance_valid(old_mark):
		old_mark.queue_free()
	var clean_name := place_name.strip_edges()
	if clean_name == "":
		return
	var mark := _PlaceMarkBadge.new()
	mark.name = "PlaceMarkBadge"
	mark.title_text = clean_name
	mark.subtitle_text = location_district.strip_edges()
	mark.discovered = is_discovered
	mark.position = Vector2(0.0, tip_y)
	mark.z_index = 6
	add_child(mark)


class _PlaceMarkBadge extends Node2D:
	var title_text: String = ""
	var subtitle_text: String = ""
	var discovered: bool = false

	func _draw() -> void:
		if title_text == "":
			return
		var title_sz := 14
		var sub_sz := 10
		var title_w := PLACE_MARK_FONT_BOLD.get_string_size(title_text, HORIZONTAL_ALIGNMENT_LEFT, -1, title_sz).x
		var has_sub := subtitle_text != ""
		var sub_w := PLACE_MARK_FONT_REG.get_string_size(subtitle_text, HORIZONTAL_ALIGNMENT_LEFT, -1, sub_sz).x if has_sub else 0.0
		var icon_space := 22.0
		var pad_x := 12.0
		var pad_y := 6.0
		var content_w := maxf(title_w, sub_w)
		var pill_w := icon_space + content_w + pad_x * 2.0
		var title_h := PLACE_MARK_FONT_BOLD.get_height(title_sz)
		var sub_h := (PLACE_MARK_FONT_REG.get_height(sub_sz) - 2.0) if has_sub else 0.0
		var pill_h := title_h + sub_h + pad_y * 2.0
		var pointer_h := 8.0
		var pill_rect := Rect2(-pill_w * 0.5, -(pill_h + pointer_h), pill_w, pill_h)

		var accent := Color(0.99, 0.82, 0.24, 1.0) if discovered else Color(0.98, 0.72, 0.20, 0.96)
		var bg_col := Color(0.06, 0.11, 0.18, 0.91) if not discovered else Color(0.11, 0.14, 0.08, 0.93)

		# Soft drop shadow
		var sh_style := StyleBoxFlat.new()
		sh_style.bg_color = Color(0.0, 0.0, 0.0, 0.36)
		sh_style.set_corner_radius_all(10)
		draw_style_box(sh_style, Rect2(pill_rect.position + Vector2(0.0, 2.5), pill_rect.size))

		# Pointer triangle pointing straight at the landmark top
		var tri := PackedVector2Array([
			Vector2(-7.0, -pointer_h - 1.0),
			Vector2(7.0, -pointer_h - 1.0),
			Vector2(0.0, 0.0),
		])
		draw_colored_polygon(tri, accent)
		var inner_tri := PackedVector2Array([
			Vector2(-5.2, -pointer_h - 1.0),
			Vector2(5.2, -pointer_h - 1.0),
			Vector2(0.0, -2.0),
		])
		draw_colored_polygon(inner_tri, bg_col)

		# Main pill badge
		var style := StyleBoxFlat.new()
		style.bg_color = bg_col
		style.border_color = accent
		style.set_border_width_all(2)
		style.set_corner_radius_all(10)
		draw_style_box(style, pill_rect)

		# Map-pin teardrop icon on the left side
		var pin_cx := pill_rect.position.x + pad_x + 7.5
		var pin_cy := pill_rect.position.y + pill_h * 0.5 - 2.0
		draw_circle(Vector2(pin_cx, pin_cy), 6.5, accent)
		draw_colored_polygon(PackedVector2Array([
			Vector2(pin_cx - 5.2, pin_cy + 2.5),
			Vector2(pin_cx + 5.2, pin_cy + 2.5),
			Vector2(pin_cx, pin_cy + 10.2),
		]), accent)
		draw_circle(Vector2(pin_cx, pin_cy), 2.7, bg_col)

		# Place name + district subtitle
		var text_x := pill_rect.position.x + pad_x + icon_space
		var title_baseline := pill_rect.position.y + pad_y + PLACE_MARK_FONT_BOLD.get_ascent(title_sz)
		draw_string(PLACE_MARK_FONT_BOLD, Vector2(text_x, title_baseline), title_text, HORIZONTAL_ALIGNMENT_LEFT, -1, title_sz, Color(1.0, 0.97, 0.90, 1.0))
		if has_sub:
			var sub_baseline := title_baseline + PLACE_MARK_FONT_REG.get_descent(title_sz) + PLACE_MARK_FONT_REG.get_ascent(sub_sz) - 1.0
			draw_string(PLACE_MARK_FONT_REG, Vector2(text_x, sub_baseline), subtitle_text, HORIZONTAL_ALIGNMENT_LEFT, -1, sub_sz, Color(0.96, 0.84, 0.52, 0.95))

func _setup_signboard() -> void:
	if not is_instance_valid(signboard):
		return

	# All roadside place/location signboards removed across every map; keep node hidden for scene compatibility.
	signboard.visible = false
	if is_offshore:
		signboard.position = Vector2(-220.0, -115.0)
		signboard.z_index = -2
	else:
		signboard.position = Vector2(-265.0, -100.0)
		signboard.z_index = -2
	for legacy_name in ["SignPost", "SignBg", "SignBorder", "TitleLabel", "SubtitleLabel"]:
		var legacy_node := signboard.get_node_or_null(legacy_name)
		if is_instance_valid(legacy_node):
			legacy_node.visible = false
	var old_board := signboard.get_node_or_null("IndianRoadSignBoard")
	if is_instance_valid(old_board):
		old_board.queue_free()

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

	var mark := get_node_or_null("PlaceMarkBadge") as _PlaceMarkBadge
	if is_instance_valid(mark):
		mark.discovered = true
		mark.queue_redraw()
		var mtw := create_tween()
		if is_instance_valid(mtw):
			mtw.tween_property(mark, "scale", Vector2(1.12, 1.12), 0.16).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
			mtw.tween_property(mark, "scale", Vector2(1.0, 1.0), 0.22).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)

	landmark_discovered.emit(landmark_id, place_name)
