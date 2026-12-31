class_name StateSelectionController
extends Control

## StateSelectionController: Cinematic full-bleed Indian Highways Atlas selector.
## Features a photorealistic highway hero backdrop with cross-fade & subtle camera drift,
## a floating transparent relief map of India with animated highway arcs & sonar beacons,
## open editorial typography, and a sleek bottom filmstrip switcher.

const RouteData = preload("res://resources/routes/RouteData.gd")
const MobileSupport = preload("res://scripts/core/MobileSupport.gd")
const MobileLayout = preload("res://scripts/ui/MobileLayout.gd")
const RouteRegistry = preload("res://scripts/modes/indian_roads/RouteRegistry.gd")

signal route_selected(route: RouteData)
signal return_to_main_menu_requested

## Calibrated normalized (0..1) coordinates on india_map_atlas.png.
const STATE_PIN_CONFIGS := {
	"rajasthan": {"uv": Vector2(0.25, 0.34), "label": "Rajasthan", "label_off": Vector2(-16, 4)},
	"gujarat": {"uv": Vector2(0.19, 0.47), "label": "Gujarat", "label_off": Vector2(-18, 22)},
	"telangana": {"uv": Vector2(0.40, 0.62), "label": "Telangana", "label_off": Vector2(18, 2)},
	"goa": {"uv": Vector2(0.255, 0.68), "label": "Goa", "label_off": Vector2(-16, 4)},
	"kerala": {"uv": Vector2(0.285, 0.885), "label": "Kerala", "label_off": Vector2(-16, 6)},
	"tamil_nadu": {"uv": Vector2(0.415, 0.79), "label": "Tamil Nadu", "label_off": Vector2(18, 5)}
}

const INDIA_ATLAS_MAP_PATH := "res://assets/modes/indian_roadways/common/ui/india_map_atlas.png"

const STATE_SHOWCASE_PROFILES := {
	"tamil_nadu": {
		"hero": "res://assets/modes/indian_roadways/common/ui/hero_tamil_nadu.png",
		"fallback": "res://assets/modes/indian_roadways/common/ui/state_select_tamil_nadu.png",
		"sky": "res://assets/modes/indian_roadways/maps/starter/tamil_nadu/backgrounds/sky/sky_tn_01_coastal_morning.png",
		"dist": "res://assets/modes/indian_roadways/maps/starter/tamil_nadu/backgrounds/z3_madurai/dist_madurai.png",
		"mid": "res://assets/modes/indian_roadways/maps/starter/tamil_nadu/backgrounds/z3_madurai/mid_madurai.png",
		"highway": "NH 44 · Coastal Highway",
		"terrain": "Highway",
		"atmosphere": "Morning Mist",
		"endpoints": "Kanyakumari to Chennai",
		"accent": Color(0.95, 0.69, 0.24, 1.0),
	},
	"goa": {
		"hero": "res://assets/modes/indian_roadways/common/ui/hero_goa.png",
		"fallback": "res://assets/modes/indian_roadways/common/ui/state_select_goa.png",
		"sky": "res://assets/modes/indian_roadways/maps/optional/map_02/backgrounds/sky/sky_goa_sunset.png",
		"dist": "res://assets/modes/indian_roadways/maps/optional/map_02/backgrounds/south_goa/dist_south_goa.png",
		"mid": "res://assets/modes/indian_roadways/maps/optional/map_02/backgrounds/south_goa/mid_south_goa.png",
		"highway": "NH 66 · Konkan Coast",
		"terrain": "Coastal",
		"atmosphere": "Golden Sunset",
		"endpoints": "North Goa to South Goa",
		"accent": Color(0.32, 0.84, 0.92, 1.0),
	},
	"kerala": {
		"hero": "res://assets/modes/indian_roadways/common/ui/hero_kerala.png",
		"fallback": "res://assets/modes/indian_roadways/common/ui/state_select_kerala.png",
		"sky": "res://assets/modes/indian_roadways/maps/optional/map_03/backgrounds/sky/sky_kerala_highlands.png",
		"dist": "res://assets/modes/indian_roadways/maps/optional/map_03/backgrounds/munnar/dist_pallivasal.png",
		"mid": "res://assets/modes/indian_roadways/maps/optional/map_03/backgrounds/munnar/mid_adimali.png",
		"highway": "NH 85 · Western Ghats",
		"terrain": "Hill Curves",
		"atmosphere": "Monsoon Mist",
		"endpoints": "Kochi to Munnar",
		"accent": Color(0.42, 0.88, 0.56, 1.0),
	},
	"rajasthan": {
		"hero": "res://assets/modes/indian_roadways/common/ui/hero_rajasthan.png",
		"fallback": "res://assets/modes/indian_roadways/common/ui/state_select_rajasthan.png",
		"sky": "res://assets/modes/indian_roadways/maps/optional/map_04/backgrounds/sky/sky_rj_jaisalmer_sunset.png",
		"dist": "res://assets/modes/indian_roadways/maps/optional/map_04/backgrounds/thar_desert/dist_thar_desert.png",
		"mid": "res://assets/modes/indian_roadways/maps/optional/map_04/backgrounds/thar_desert/mid_thar_desert.png",
		"highway": "NH 11 · Thar Expressway",
		"terrain": "Endurance",
		"atmosphere": "Desert Dusk",
		"endpoints": "Jaipur to Jaisalmer",
		"accent": Color(0.96, 0.60, 0.25, 1.0),
	},
	"gujarat": {
		"hero": "res://assets/modes/indian_roadways/common/ui/hero_gujarat.png",
		"fallback": "res://assets/modes/indian_roadways/common/ui/state_select_gujarat.png",
		"sky": "res://assets/modes/indian_roadways/maps/optional/map_05/backgrounds/sky/sky_gujarat_day.png",
		"dist": "res://assets/modes/indian_roadways/maps/optional/map_05/backgrounds/great_rann/dist_great_rann.png",
		"mid": "res://assets/modes/indian_roadways/maps/optional/map_05/backgrounds/great_rann/mid_great_rann.png",
		"highway": "NH 947 · Salt Plains",
		"terrain": "Expressway",
		"atmosphere": "Golden Hour",
		"endpoints": "Ahmedabad to Rann of Kutch",
		"accent": Color(0.95, 0.80, 0.46, 1.0),
	},
	"telangana": {
		"hero": "res://assets/modes/indian_roadways/common/ui/hero_telangana.png",
		"fallback": "res://assets/modes/indian_roadways/common/ui/state_select_telangana.png",
		"sky": "res://assets/modes/indian_roadways/maps/optional/map_06/backgrounds/sky/sky_golconda_sunset.png",
		"dist": "res://assets/modes/indian_roadways/maps/optional/map_06/backgrounds/zones/dist_05_golconda_dest.png",
		"mid": "res://assets/modes/indian_roadways/maps/optional/map_06/backgrounds/zones/mid_05_golconda_dest.png",
		"highway": "Hyderabad · Deccan Loop",
		"terrain": "City Tour",
		"atmosphere": "Blue Hour",
		"endpoints": "Charminar to Golconda Fort",
		"accent": Color(0.96, 0.56, 0.34, 1.0),
	},
}

@onready var map_texture_rect: TextureRect = %MapTextureRect
@onready var atlas_overlay: IndiaAtlasOverlay = get_node_or_null("%AtlasOverlay")
@onready var pins_container: Control = get_node_or_null("%PinsContainer")
@onready var route_cards_container: HBoxContainer = %RouteCardsContainer
@onready var back_button: Button = %BackButton
@onready var state_title_label: Label = %StateTitleLabel
@onready var route_endpoints_label: Label = get_node_or_null("%RouteEndpointsLabel")
@onready var route_desc_label: Label = %RouteDescLabel
@onready var stats_row: HBoxContainer = get_node_or_null("%StatsRow")
@onready var journey_label: Label = get_node_or_null("%JourneyLabel")
@onready var start_button: Button = %StartButton
@onready var unlocked_count_label: Label = get_node_or_null("%UnlockedCountLabel")
@onready var env_tag_label: Label = get_node_or_null("%EnvTagLabel")
@onready var accent_rule: Panel = get_node_or_null("%AccentRule")
@onready var route_quick_hint: Label = get_node_or_null("%RouteQuickHint")
@onready var hero_photo_prev: TextureRect = get_node_or_null("%HeroPhotoPrev")
@onready var hero_photo_rect: TextureRect = get_node_or_null("%HeroPhotoRect")
@onready var backdrop_sky: TextureRect = get_node_or_null("%BackdropSky")
@onready var backdrop_dist: TextureRect = get_node_or_null("%BackdropDist")
@onready var backdrop_mid: TextureRect = get_node_or_null("%BackdropMid")
@onready var preview_sky_rect: TextureRect = get_node_or_null("%PreviewSkyRect")
@onready var preview_dist_rect: TextureRect = get_node_or_null("%PreviewDistRect")
@onready var preview_mid_rect: TextureRect = get_node_or_null("%PreviewMidRect")
@onready var landmark_preview_rect: TextureRect = get_node_or_null("%LandmarkPreviewRect")
@onready var scene_preview_frame: PanelContainer = get_node_or_null("%ScenePreviewFrame")

var all_routes: Array[RouteData] = []
var selected_route: RouteData = null
var _click_sfx: AudioStreamPlayer = null
var _tex_cache: Dictionary = {}
var _drift_time: float = 0.0
var _hero_tween: Tween = null
var _pin_nodes: Dictionary = {}
var _font_black: Font = null
var _font_bold: Font = null
var _font_reg: Font = null
var _tab_bot_grad: GradientTexture2D = null

func _ready() -> void:
	_font_black = load("res://assets/fonts/NotoSans-Black.ttf")
	_font_bold = load("res://assets/fonts/NotoSans-Bold.ttf")
	_font_reg = load("res://assets/fonts/NotoSans-Regular.ttf")

	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.45, 1.0])
	g.colors = PackedColorArray([
		Color(0.02, 0.03, 0.06, 0.0),
		Color(0.02, 0.03, 0.06, 0.56),
		Color(0.02, 0.03, 0.06, 0.90)
	])
	_tab_bot_grad = GradientTexture2D.new()
	_tab_bot_grad.gradient = g
	_tab_bot_grad.width = 4
	_tab_bot_grad.height = 64
	_tab_bot_grad.fill_from = Vector2(0.5, 0.0)
	_tab_bot_grad.fill_to = Vector2(0.5, 1.0)

	if is_instance_valid(atlas_overlay):
		var uvs := {}
		var lbls := {}
		var offs := {}
		for sid in STATE_PIN_CONFIGS.keys():
			uvs[sid] = STATE_PIN_CONFIGS[sid]["uv"]
			lbls[sid] = STATE_PIN_CONFIGS[sid]["label"]
			offs[sid] = STATE_PIN_CONFIGS[sid]["label_off"]
		atlas_overlay.pin_uvs = uvs
		atlas_overlay.pin_labels = lbls
		atlas_overlay.pin_label_offsets = offs
		atlas_overlay.label_font = _font_bold

	if is_instance_valid(pins_container):
		pins_container.resized.connect(_reposition_map_pins)

	if MobileSupport.is_mobile():
		_apply_mobile_layout()
	refresh_routes()

	if is_instance_valid(back_button):
		back_button.pressed.connect(func():
			_play_click_sfx()
			return_to_main_menu_requested.emit()
		)
	if is_instance_valid(start_button):
		start_button.pressed.connect(_on_start_pressed)
		if visible and not start_button.disabled:
			start_button.call_deferred("grab_focus")

func _process(delta: float) -> void:
	if not visible:
		return
	_drift_time += delta
	# Gentle cinematic camera drift across the full-bleed highway photograph
	if is_instance_valid(hero_photo_rect):
		hero_photo_rect.position.x = -36.0 + sin(_drift_time * 0.14) * 22.0
		hero_photo_rect.position.y = -18.0 + cos(_drift_time * 0.11) * 10.0

func _get_cached_tex(path: String) -> Texture2D:
	if path == "":
		return null
	if _tex_cache.has(path):
		return _tex_cache[path] as Texture2D
	if ResourceLoader.exists(path):
		var tex := load(path) as Texture2D
		if tex != null:
			_tex_cache[path] = tex
		return tex
	return null

func _get_hero_tex(state_id: String, fallback_path: String = "") -> Texture2D:
	var prof: Dictionary = STATE_SHOWCASE_PROFILES.get(state_id, {})
	var t := _get_cached_tex(str(prof.get("hero", "")))
	if t != null:
		return t
	t = _get_cached_tex(str(prof.get("fallback", "")))
	if t != null:
		return t
	return _get_cached_tex(fallback_path)

func _play_click_sfx() -> void:
	if _click_sfx == null:
		_click_sfx = AudioStreamPlayer.new()
		_click_sfx.bus = &"UI"
		if ResourceLoader.exists("res://assets/garage/06_audio/ui/sfx_button_click.wav"):
			_click_sfx.stream = load("res://assets/garage/06_audio/ui/sfx_button_click.wav")
		add_child(_click_sfx)
	if is_instance_valid(_click_sfx) and _click_sfx.stream != null and _click_sfx.is_inside_tree():
		_click_sfx.play()

## Phones: readable text, thumb-sized Back/Drive buttons and room for a notch.
func _apply_mobile_layout() -> void:
	MobileLayout.raise_text(self)
	back_button.custom_minimum_size = Vector2(120.0, 62.0)
	back_button.add_theme_font_size_override("font_size", 18)
	MobileLayout.extend_touch(back_button)
	start_button.custom_minimum_size = Vector2(280.0, 74.0)
	start_button.add_theme_font_size_override("font_size", 22)
	MobileLayout.extend_touch(start_button)
	($InfoStage as VBoxContainer).add_theme_constant_override("separation", 10)
	get_viewport().size_changed.connect(_apply_mobile_insets)
	_apply_mobile_insets()

func _apply_mobile_insets() -> void:
	var inset := maxf(36.0, MobileLayout.side_inset(self))
	MobileLayout.inset_sides($TopBar as Control, inset)
	MobileLayout.inset_sides(route_cards_container, inset)
	var map := $AtlasMapStage as Control
	map.offset_left = inset + 8.0
	map.offset_right = inset + 528.0
	var info := $InfoStage as Control
	info.offset_left = -inset - 604.0
	info.offset_right = -inset - 8.0

func refresh_routes() -> void:
	all_routes = RouteRegistry.get_all_routes()
	if selected_route == null:
		selected_route = all_routes[0]
	else:
		selected_route = RouteRegistry.get_route(selected_route.state_id)

	var unlocked_cnt := 0
	for r in all_routes:
		if r.is_unlocked:
			unlocked_cnt += 1
	if is_instance_valid(unlocked_count_label):
		unlocked_count_label.text = "%d of %d routes open" % [unlocked_cnt, all_routes.size()]

	_populate_state_cards()
	_populate_map_pins()
	_update_details_panel()

func _reposition_map_pins() -> void:
	if not is_instance_valid(pins_container):
		return
	var sz := pins_container.size
	if sz.x < 10.0 or sz.y < 10.0:
		return
	for state_id in _pin_nodes.keys():
		var hit := _pin_nodes[state_id] as Button
		if not is_instance_valid(hit):
			continue
		var cfg: Dictionary = STATE_PIN_CONFIGS.get(state_id, {})
		var uv: Vector2 = cfg.get("uv", Vector2(0.5, 0.5))
		var half := hit.custom_minimum_size * 0.5
		hit.position = Vector2(uv.x * sz.x, uv.y * sz.y) - half

func _populate_map_pins() -> void:
	if not is_instance_valid(pins_container):
		return
	for child in pins_container.get_children():
		child.queue_free()
	_pin_nodes.clear()

	var empty_sb := StyleBoxEmpty.new()
	var focus_sb := StyleBoxFlat.new()
	focus_sb.bg_color = Color(0, 0, 0, 0)
	focus_sb.set_border_width_all(2)
	focus_sb.border_color = Color(0.95, 0.69, 0.24, 0.85)
	focus_sb.set_corner_radius_all(20)

	for state_id in STATE_PIN_CONFIGS.keys():
		var cfg: Dictionary = STATE_PIN_CONFIGS[state_id]
		var r: RouteData = RouteRegistry.get_route(state_id)
		if r == null:
			continue
		var hit := Button.new()
		hit.custom_minimum_size = Vector2(40, 40)
		hit.size = Vector2(40, 40)
		hit.flat = true
		hit.text = ""
		hit.tooltip_text = str(cfg["label"])
		hit.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		hit.focus_mode = Control.FOCUS_ALL
		hit.add_theme_stylebox_override("normal", empty_sb)
		hit.add_theme_stylebox_override("hover", empty_sb)
		hit.add_theme_stylebox_override("pressed", empty_sb)
		hit.add_theme_stylebox_override("focus", focus_sb)
		var target_route: RouteData = r
		hit.pressed.connect(func(): _on_card_selected(target_route))
		if MobileSupport.is_mobile():
			hit.custom_minimum_size = Vector2(56, 56)
			hit.size = Vector2(56, 56)
		pins_container.add_child(hit)
		_pin_nodes[state_id] = hit

	call_deferred("_reposition_map_pins")

func _populate_state_cards() -> void:
	if not is_instance_valid(route_cards_container):
		return
	for child in route_cards_container.get_children():
		child.queue_free()

	for r in all_routes:
		var prof: Dictionary = STATE_SHOWCASE_PROFILES.get(r.state_id, {})
		var accent: Color = prof.get("accent", Color(0.95, 0.66, 0.23, 1.0))
		var is_current := (selected_route != null and r.state_id == selected_route.state_id)

		var tab := Control.new()
		tab.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tab.custom_minimum_size = Vector2(0, 84)
		tab.clip_contents = true

		# Sleek widescreen photographic thumbnail
		var img_holder := PanelContainer.new()
		img_holder.anchor_right = 1.0
		img_holder.anchor_bottom = 1.0
		img_holder.offset_top = 0.0 if is_current else 6.0
		img_holder.clip_contents = true
		img_holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var bg_sb := StyleBoxFlat.new()
		bg_sb.bg_color = Color(0.05, 0.07, 0.11, 0.92)
		bg_sb.set_corner_radius_all(6)
		bg_sb.border_width_top = 3 if is_current else 1
		bg_sb.border_width_left = 1 if is_current else 0
		bg_sb.border_width_right = 1 if is_current else 0
		bg_sb.border_width_bottom = 1 if is_current else 0
		bg_sb.border_color = accent if is_current else Color(1, 1, 1, 0.22)
		bg_sb.shadow_color = Color(accent.r, accent.g, accent.b, 0.32 if is_current else 0.0)
		bg_sb.shadow_size = 10 if is_current else 0
		img_holder.add_theme_stylebox_override("panel", bg_sb)
		tab.add_child(img_holder)

		var tex := _get_hero_tex(r.state_id, r.state_card_icon_path)
		if tex:
			var art := TextureRect.new()
			art.texture = tex
			art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
			art.mouse_filter = Control.MOUSE_FILTER_IGNORE
			if not r.is_unlocked:
				art.modulate = Color(0.45, 0.48, 0.52, 0.72)
			elif not is_current:
				art.modulate = Color(0.76, 0.80, 0.86, 0.88)
			img_holder.add_child(art)

		var scrim := TextureRect.new()
		scrim.texture = _tab_bot_grad
		scrim.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		scrim.stretch_mode = TextureRect.STRETCH_SCALE
		scrim.mouse_filter = Control.MOUSE_FILTER_IGNORE
		img_holder.add_child(scrim)

		# Clean bottom-left label inside thumbnail (sentence case, natural, crisp)
		var pad := MarginContainer.new()
		pad.mouse_filter = Control.MOUSE_FILTER_IGNORE
		pad.add_theme_constant_override("margin_left", 10)
		pad.add_theme_constant_override("margin_right", 10)
		pad.add_theme_constant_override("margin_bottom", 7)
		img_holder.add_child(pad)

		var row := HBoxContainer.new()
		row.size_flags_vertical = Control.SIZE_SHRINK_END
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		pad.add_child(row)

		var name_lbl := Label.new()
		name_lbl.text = r.state_name if r.is_unlocked else (r.state_name + " (Locked)")
		name_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		name_lbl.clip_text = true
		name_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		name_lbl.add_theme_font_override("font", _font_bold if is_current else _font_reg)
		name_lbl.add_theme_font_size_override("font_size", 13 if is_current else 12)
		name_lbl.add_theme_color_override("font_color", Color(1, 0.98, 0.94, 1) if is_current else Color(0.94, 0.96, 0.99, 0.96))
		name_lbl.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.92))
		name_lbl.add_theme_constant_override("shadow_offset_y", 1)
		row.add_child(name_lbl)

		var dist_lbl := Label.new()
		dist_lbl.text = "%dm" % int(r.total_distance_m)
		dist_lbl.add_theme_font_override("font", _font_reg)
		dist_lbl.add_theme_font_size_override("font_size", 11)
		dist_lbl.add_theme_color_override("font_color", accent if is_current else Color(0.86, 0.90, 0.94, 0.90))
		dist_lbl.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.88))
		dist_lbl.add_theme_constant_override("shadow_offset_y", 1)
		row.add_child(dist_lbl)

		# Invisible interactive button covering entire tab
		var hit_btn := Button.new()
		hit_btn.set_anchors_preset(Control.PRESET_FULL_RECT)
		hit_btn.flat = true
		hit_btn.focus_mode = Control.FOCUS_ALL
		hit_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		var empty_sb := StyleBoxEmpty.new()
		var focus_sb := StyleBoxFlat.new()
		focus_sb.bg_color = Color(0, 0, 0, 0)
		focus_sb.set_border_width_all(2)
		focus_sb.border_color = Color(1, 0.94, 0.72, 0.95)
		focus_sb.set_corner_radius_all(6)
		hit_btn.add_theme_stylebox_override("normal", empty_sb)
		hit_btn.add_theme_stylebox_override("hover", empty_sb)
		hit_btn.add_theme_stylebox_override("pressed", empty_sb)
		hit_btn.add_theme_stylebox_override("focus", focus_sb)

		var target_route := r
		hit_btn.pressed.connect(func(): _on_card_selected(target_route))
		hit_btn.mouse_entered.connect(func():
			if not is_current and is_instance_valid(img_holder):
				var tw := create_tween()
				tw.tween_property(img_holder, "offset_top", 2.0, 0.12).set_trans(Tween.TRANS_QUAD)
		)
		hit_btn.mouse_exited.connect(func():
			if not is_current and is_instance_valid(img_holder):
				var tw := create_tween()
				tw.tween_property(img_holder, "offset_top", 6.0, 0.12).set_trans(Tween.TRANS_QUAD)
		)
		tab.add_child(hit_btn)

		route_cards_container.add_child(tab)
		if MobileSupport.is_mobile():
			MobileLayout.raise_text(tab)

func _on_card_selected(route: RouteData) -> void:
	if selected_route != null and route.state_id == selected_route.state_id:
		return
	_play_click_sfx()
	selected_route = route
	_populate_state_cards()
	_populate_map_pins()
	_update_details_panel()

func _make_stat_column(value_text: String, caption_text: String) -> VBoxContainer:
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 2)
	var v_lbl := Label.new()
	v_lbl.text = value_text
	v_lbl.add_theme_font_override("font", _font_bold)
	v_lbl.add_theme_font_size_override("font_size", 17)
	v_lbl.add_theme_color_override("font_color", Color(0.957, 0.945, 0.918, 1.0))
	vb.add_child(v_lbl)
	var c_lbl := Label.new()
	c_lbl.text = caption_text
	c_lbl.add_theme_font_override("font", _font_reg)
	c_lbl.add_theme_font_size_override("font_size", 11)
	c_lbl.add_theme_color_override("font_color", Color(0.68, 0.75, 0.83, 0.84))
	vb.add_child(c_lbl)
	return vb

func _format_distance(dist_m: int) -> String:
	if dist_m >= 1000:
		return "%d,%03d m" % [dist_m / 1000, dist_m % 1000]
	return "%d m" % dist_m

func _update_details_panel() -> void:
	if selected_route == null:
		return

	var prof: Dictionary = STATE_SHOWCASE_PROFILES.get(selected_route.state_id, {})
	var accent: Color = prof.get("accent", Color(0.95, 0.66, 0.23, 1.0))
	var sky_t := _get_cached_tex(str(prof.get("sky", "")))
	var dist_t := _get_cached_tex(str(prof.get("dist", "")))
	var mid_t := _get_cached_tex(str(prof.get("mid", "")))

	# Keep hidden parallax textures populated for existing automated test assertions
	if is_instance_valid(backdrop_sky): backdrop_sky.texture = sky_t
	if is_instance_valid(backdrop_dist): backdrop_dist.texture = dist_t
	if is_instance_valid(backdrop_mid): backdrop_mid.texture = mid_t
	if is_instance_valid(preview_sky_rect): preview_sky_rect.texture = sky_t
	if is_instance_valid(preview_dist_rect): preview_dist_rect.texture = dist_t
	if is_instance_valid(preview_mid_rect): preview_mid_rect.texture = mid_t

	# Silky cross-fade on the full-bleed photorealistic hero highway photograph
	var hero_t := _get_hero_tex(selected_route.state_id, selected_route.state_card_icon_path)
	if is_instance_valid(hero_photo_rect) and hero_t != null:
		if is_instance_valid(_hero_tween):
			_hero_tween.kill()
		if is_instance_valid(hero_photo_prev) and hero_photo_rect.texture != null:
			hero_photo_prev.texture = hero_photo_rect.texture
		hero_photo_rect.texture = hero_t
		hero_photo_rect.modulate.a = 0.0
		_hero_tween = create_tween()
		_hero_tween.tween_property(hero_photo_rect, "modulate:a", 1.0, 0.36).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)

	if is_instance_valid(map_texture_rect):
		map_texture_rect.texture = _get_cached_tex(INDIA_ATLAS_MAP_PATH)

	if is_instance_valid(atlas_overlay):
		var unlocked_dict := {}
		for r in all_routes:
			unlocked_dict[r.state_id] = r.is_unlocked
		atlas_overlay.set_state(selected_route.state_id, accent, unlocked_dict)

	if is_instance_valid(accent_rule):
		var rsb := StyleBoxFlat.new()
		rsb.bg_color = accent
		accent_rule.add_theme_stylebox_override("panel", rsb)

	if is_instance_valid(env_tag_label):
		env_tag_label.text = str(prof.get("highway", "Indian Highway"))
		env_tag_label.add_theme_color_override("font_color", accent)

	if is_instance_valid(state_title_label):
		state_title_label.text = selected_route.state_name.to_upper()

	if is_instance_valid(route_endpoints_label):
		if selected_route.is_unlocked:
			route_endpoints_label.text = str(prof.get("endpoints", "%s to %s" % [selected_route.start_city, selected_route.destination_city]))
			route_endpoints_label.add_theme_color_override("font_color", Color(0.92, 0.94, 0.97, 0.95))
		else:
			var req := RouteRegistry.get_required_state_for(selected_route.state_id)
			route_endpoints_label.text = "Locked — complete %s first" % req
			route_endpoints_label.add_theme_color_override("font_color", Color(0.96, 0.58, 0.45, 0.95))

	if is_instance_valid(route_desc_label):
		route_desc_label.text = selected_route.description

	if is_instance_valid(stats_row):
		for ch in stats_row.get_children():
			ch.queue_free()
		stats_row.add_child(_make_stat_column(_format_distance(int(selected_route.total_distance_m)), "Distance"))
		stats_row.add_child(_make_stat_column(str(selected_route.get_checkpoint_count()), "Stops"))
		stats_row.add_child(_make_stat_column(str(prof.get("terrain", "Highway")), "Terrain"))
		stats_row.add_child(_make_stat_column(str(prof.get("atmosphere", "Clear")), "Atmosphere"))
		if MobileSupport.is_mobile():
			MobileLayout.raise_text(stats_row)

	if is_instance_valid(journey_label):
		if selected_route.state_id == "telangana":
			journey_label.text = "Charminar  ·  Old City Heritage  ·  Hussain Sagar  ·  Golconda Fort"
		else:
			var parts: Array[String] = []
			for wp in selected_route.waypoints:
				if wp.waypoint_type in [
					WaypointData.WaypointType.START,
					WaypointData.WaypointType.CHECKPOINT,
					WaypointData.WaypointType.DESTINATION
				]:
					parts.append(wp.title)
			journey_label.text = "  ·  ".join(parts)

	if is_instance_valid(start_button):
		if selected_route.is_unlocked:
			start_button.disabled = false
			start_button.text = "Drive Route"
		else:
			start_button.disabled = true
			var req2 := RouteRegistry.get_required_state_for(selected_route.state_id)
			start_button.text = "Complete %s" % req2

	if is_instance_valid(route_quick_hint):
		var rec: Dictionary = SaveManager.get_indian_road_record(selected_route.state_id)
		var medal_suffix := ""
		if not rec.is_empty():
			var s_cnt := int(rec.get("stars", 0))
			var stars_str := ("★".repeat(clampi(s_cnt, 0, 3))) + ("☆".repeat(maxi(0, 3 - s_cnt)))
			medal_suffix = "  ·  %s  Best %.1fs" % [stars_str, float(rec.get("best_time_s", 0.0))]
		if selected_route.is_unlocked:
			var hint := "Tap a state to browse" if MobileSupport.is_mobile() else "Enter to drive  ·  Arrow keys to browse"
			route_quick_hint.text = hint + medal_suffix
		else:
			var req3 := RouteRegistry.get_required_state_for(selected_route.state_id)
			route_quick_hint.text = "Finish %s to unlock this highway" % req3

func _cycle_route(step: int) -> void:
	if all_routes.is_empty():
		return
	var idx := 0
	for i in range(all_routes.size()):
		if selected_route != null and all_routes[i].state_id == selected_route.state_id:
			idx = i
			break
	var next_idx := (idx + step + all_routes.size()) % all_routes.size()
	_on_card_selected(all_routes[next_idx])

func _on_start_pressed() -> void:
	_play_click_sfx()
	if selected_route != null and selected_route.is_unlocked:
		route_selected.emit(selected_route)

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST and visible and is_inside_tree():
		_play_click_sfx()
		# Deferred so the main menu it opens can't receive the same Back press.
		return_to_main_menu_requested.emit.call_deferred()

func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	if event.is_action_pressed("pause") or event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_play_click_sfx()
		return_to_main_menu_requested.emit()
	elif event.is_action_pressed("ui_left"):
		get_viewport().set_input_as_handled()
		_cycle_route(-1)
	elif event.is_action_pressed("ui_right"):
		get_viewport().set_input_as_handled()
		_cycle_route(1)
