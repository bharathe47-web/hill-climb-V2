class_name StateSelectionController
extends Control

## StateSelectionController: Premium 2.5D destination showcase for Indian Roads mode.
## Composites layered regional scenery previews from each state's authentic sky/dist/mid/landmark
## assets, animated focus selection cards, interactive India locator pins, and progression locks.

const RouteData = preload("res://resources/routes/RouteData.gd")
const MobileSupport = preload("res://scripts/core/MobileSupport.gd")
const MobileLayout = preload("res://scripts/ui/MobileLayout.gd")
const RouteRegistry = preload("res://scripts/modes/indian_roads/RouteRegistry.gd")

signal route_selected(route: RouteData)
signal return_to_main_menu_requested

const STATE_PIN_CONFIGS := {
	"rajasthan": {"pos": Vector2(72, 68), "code": "RJ", "name": "Rajasthan"},
	"gujarat": {"pos": Vector2(54, 108), "code": "GJ", "name": "Gujarat"},
	"telangana": {"pos": Vector2(120, 142), "code": "TG", "name": "Telangana"},
	"goa": {"pos": Vector2(86, 166), "code": "GA", "name": "Goa"},
	"kerala": {"pos": Vector2(106, 200), "code": "KL", "name": "Kerala"},
	"tamil_nadu": {"pos": Vector2(136, 200), "code": "TN", "name": "Tamil Nadu"}
}

const REPRESENTATIVE_LANDMARKS := {
	"tamil_nadu": "res://assets/modes/indian_roadways/maps/starter/tamil_nadu/tamil_nadu_thiruvalluvar_statue.png",
	"goa": "res://assets/modes/indian_roadways/maps/optional/map_02/backgrounds/landmarks/basilica_of_bom_jesus.png",
	"kerala": "res://assets/modes/indian_roadways/maps/optional/map_03/locations/v3/attached_landmarks/hill-palace.png",
	"rajasthan": "res://assets/modes/indian_roadways/maps/optional/map_04/backgrounds/landmarks/hawa_mahal.png",
	"gujarat": "res://assets/modes/indian_roadways/maps/optional/map_05/locations/illustrations_clean/somnath_temple.png",
	"telangana": "res://assets/modes/indian_roadways/maps/optional/map_06/backgrounds/landmarks/charminar.png"
}

const STATE_SHOWCASE_PROFILES := {
	"tamil_nadu": {
		"sky": "res://assets/modes/indian_roadways/maps/starter/tamil_nadu/backgrounds/sky/sky_tn_01_coastal_morning.png",
		"dist": "res://assets/modes/indian_roadways/maps/starter/tamil_nadu/backgrounds/z3_madurai/dist_madurai.png",
		"mid": "res://assets/modes/indian_roadways/maps/starter/tamil_nadu/backgrounds/z3_madurai/mid_madurai.png",
		"climate": "TROPICAL COAST • TEMPLES • MONSOON",
		"biome_short": "TEMPLE COASTWAY",
		"accent": Color(1.0, 0.80, 0.24, 1.0),
	},
	"goa": {
		"sky": "res://assets/modes/indian_roadways/maps/optional/map_02/backgrounds/sky/sky_goa_sunset.png",
		"dist": "res://assets/modes/indian_roadways/maps/optional/map_02/backgrounds/south_goa/dist_south_goa.png",
		"mid": "res://assets/modes/indian_roadways/maps/optional/map_02/backgrounds/south_goa/mid_south_goa.png",
		"climate": "PALM BEACHES • GHATS • SUNSET SEA",
		"biome_short": "BEACHES & GHATS",
		"accent": Color(0.28, 0.88, 0.94, 1.0),
	},
	"kerala": {
		"sky": "res://assets/modes/indian_roadways/maps/optional/map_03/backgrounds/sky/sky_kerala_highlands.png",
		"dist": "res://assets/modes/indian_roadways/maps/optional/map_03/backgrounds/munnar/dist_pallivasal.png",
		"mid": "res://assets/modes/indian_roadways/maps/optional/map_03/backgrounds/munnar/mid_adimali.png",
		"climate": "BACKWATERS • MISTY GHATS • TEA HILLS",
		"biome_short": "MUNNAR HIGHLANDS",
		"accent": Color(0.38, 0.94, 0.56, 1.0),
	},
	"rajasthan": {
		"sky": "res://assets/modes/indian_roadways/maps/optional/map_04/backgrounds/sky/sky_rj_jaisalmer_sunset.png",
		"dist": "res://assets/modes/indian_roadways/maps/optional/map_04/backgrounds/thar_desert/dist_thar_desert.png",
		"mid": "res://assets/modes/indian_roadways/maps/optional/map_04/backgrounds/thar_desert/mid_thar_desert.png",
		"climate": "PINK FORTS • GOLDEN DUNES • DESERT SUN",
		"biome_short": "ROYAL THAR DUNES",
		"accent": Color(0.98, 0.66, 0.26, 1.0),
	},
	"gujarat": {
		"sky": "res://assets/modes/indian_roadways/maps/optional/map_05/backgrounds/sky/sky_gujarat_day.png",
		"dist": "res://assets/modes/indian_roadways/maps/optional/map_05/backgrounds/great_rann/dist_great_rann.png",
		"mid": "res://assets/modes/indian_roadways/maps/optional/map_05/backgrounds/great_rann/mid_great_rann.png",
		"climate": "HERITAGE POLS • RANN SALT DESERT",
		"biome_short": "WHITE RANN",
		"accent": Color(0.94, 0.84, 0.52, 1.0),
	},
	"telangana": {
		"sky": "res://assets/modes/indian_roadways/maps/optional/map_06/backgrounds/sky/sky_golconda_sunset.png",
		"dist": "res://assets/modes/indian_roadways/maps/optional/map_06/backgrounds/zones/dist_05_golconda_dest.png",
		"mid": "res://assets/modes/indian_roadways/maps/optional/map_06/backgrounds/zones/mid_05_golconda_dest.png",
		"climate": "CHARMINAR • HUSSAIN SAGAR • GOLCONDA",
		"biome_short": "DECCAN CITADEL",
		"accent": Color(0.98, 0.56, 0.36, 1.0),
	},
}

@onready var map_texture_rect: TextureRect = %MapTextureRect
@onready var pins_container: Control = get_node_or_null("%PinsContainer")
@onready var landmark_preview_rect: TextureRect = get_node_or_null("%LandmarkPreviewRect")
@onready var route_cards_container: HBoxContainer = %RouteCardsContainer
@onready var back_button: Button = %BackButton
@onready var state_title_label: Label = %StateTitleLabel
@onready var route_desc_label: Label = %RouteDescLabel
@onready var start_button: Button = %StartButton
@onready var unlocked_count_label: Label = get_node_or_null("%UnlockedCountLabel")
@onready var env_tag_label: Label = get_node_or_null("%EnvTagLabel")
@onready var route_quick_hint: Label = get_node_or_null("%RouteQuickHint")
@onready var backdrop_sky: TextureRect = get_node_or_null("%BackdropSky")
@onready var backdrop_dist: TextureRect = get_node_or_null("%BackdropDist")
@onready var backdrop_mid: TextureRect = get_node_or_null("%BackdropMid")
@onready var preview_sky_rect: TextureRect = get_node_or_null("%PreviewSkyRect")
@onready var preview_dist_rect: TextureRect = get_node_or_null("%PreviewDistRect")
@onready var preview_mid_rect: TextureRect = get_node_or_null("%PreviewMidRect")
@onready var scene_preview_frame: PanelContainer = get_node_or_null("%ScenePreviewFrame")

var all_routes: Array[RouteData] = []
var selected_route: RouteData = null
var _click_sfx: AudioStreamPlayer = null
var _tex_cache: Dictionary = {}
var _parallax_time: float = 0.0
var _backdrop_tween: Tween = null
var _card_nodes: Dictionary = {}

func _ready() -> void:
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

func _process(delta: float) -> void:
	if not visible:
		return
	_parallax_time += delta
	# Subtle living 2.5D atmospheric drift across backdrop sky, distant hills, and midground
	var sky_dx := sin(_parallax_time * 0.22) * 14.0
	var dist_dx := sin(_parallax_time * 0.34 + 0.6) * 26.0
	var mid_dx := sin(_parallax_time * 0.48 + 1.2) * 42.0
	if is_instance_valid(backdrop_sky):
		backdrop_sky.position.x = -40.0 + sky_dx
	if is_instance_valid(backdrop_dist):
		backdrop_dist.position.x = -60.0 + dist_dx
	if is_instance_valid(backdrop_mid):
		backdrop_mid.position.x = -90.0 + mid_dx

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

func _play_click_sfx() -> void:
	if _click_sfx == null:
		_click_sfx = AudioStreamPlayer.new()
		if ResourceLoader.exists("res://assets/audio/sfx/ui/ui_button_click.wav"):
			_click_sfx.stream = load("res://assets/audio/sfx/ui/ui_button_click.wav")
		add_child(_click_sfx)
	if is_instance_valid(_click_sfx) and _click_sfx.stream != null and _click_sfx.is_inside_tree():
		_click_sfx.play()

## Phones: readable text, thumb-sized Back/Drive buttons and room for a notch.
func _apply_mobile_layout() -> void:
	MobileLayout.raise_text(self)
	back_button.custom_minimum_size = Vector2(MobileLayout.TOUCH_MIN, 62.0)
	MobileLayout.extend_touch(back_button)
	start_button.custom_minimum_size = Vector2(320.0, 74.0)
	start_button.add_theme_font_size_override("font_size", 22)
	MobileLayout.extend_touch(start_button)
	var details := $Margin/VBox/DetailsPanel/DetailsMargin as MarginContainer
	for side in ["margin_top", "margin_bottom"]:
		details.add_theme_constant_override(side, 8)
	($Margin/VBox as VBoxContainer).add_theme_constant_override("separation", 8)
	route_cards_container.add_theme_constant_override("separation", 10)
	($Margin/VBox/ScrollContainer as ScrollContainer).scroll_deadzone = 16
	get_viewport().size_changed.connect(_apply_mobile_insets)
	_apply_mobile_insets()

func _apply_mobile_insets() -> void:
	var inset := maxi(28, int(MobileLayout.side_inset(self)))
	for side in ["margin_left", "margin_right"]:
		($Margin as MarginContainer).add_theme_constant_override(side, inset)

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
		unlocked_count_label.text = "%d / %d ROUTES UNLOCKED" % [unlocked_cnt, all_routes.size()]

	_populate_state_cards()
	_populate_map_pins()
	_update_details_panel()

func _populate_map_pins() -> void:
	if not is_instance_valid(pins_container):
		return

	for child in pins_container.get_children():
		child.queue_free()

	var font_narrow = load("res://assets/fonts/Kenney_Future_Narrow.ttf")

	for state_id in STATE_PIN_CONFIGS.keys():
		var cfg: Dictionary = STATE_PIN_CONFIGS[state_id]
		var r: RouteData = RouteRegistry.get_route(state_id)
		if r == null:
			continue

		var is_current: bool = (selected_route != null and r.state_id == selected_route.state_id)
		var pin_btn := Button.new()
		pin_btn.custom_minimum_size = Vector2(40, 26)
		var pos_v: Vector2 = cfg["pos"]
		pin_btn.position = pos_v - Vector2(20, 13)
		pin_btn.text = ("★ " if is_current else "") + str(cfg["code"])
		pin_btn.add_theme_font_override("font", font_narrow)
		pin_btn.add_theme_font_size_override("font_size", 10)
		pin_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND

		var pin_style := StyleBoxFlat.new()
		pin_style.set_corner_radius_all(6)

		if is_current:
			pin_style.bg_color = Color(0.98, 0.78, 0.18, 1.0)
			pin_style.set_border_width_all(2)
			pin_style.border_color = Color(1.0, 1.0, 0.92, 1.0)
			pin_style.shadow_color = Color(1.0, 0.85, 0.2, 0.65)
			pin_style.shadow_size = 7
			pin_btn.add_theme_color_override("font_color", Color(0.05, 0.08, 0.12, 1.0))
		elif r.is_unlocked:
			pin_style.bg_color = Color(0.14, 0.44, 0.72, 0.92)
			pin_style.set_border_width_all(1)
			pin_style.border_color = Color(0.45, 0.85, 1.0, 0.85)
			pin_btn.add_theme_color_override("font_color", Color(1.0, 1.0, 1.0, 1.0))
		else:
			pin_style.bg_color = Color(0.18, 0.20, 0.25, 0.84)
			pin_style.set_border_width_all(1)
			pin_style.border_color = Color(0.42, 0.46, 0.52, 0.55)
			pin_btn.text = "🔒" + str(cfg["code"])
			pin_btn.add_theme_color_override("font_color", Color(0.72, 0.75, 0.80, 0.75))

		pin_btn.add_theme_stylebox_override("normal", pin_style)
		var hover_st := pin_style.duplicate() as StyleBoxFlat
		hover_st.bg_color = hover_st.bg_color.lightened(0.15)
		pin_btn.add_theme_stylebox_override("hover", hover_st)
		var target_route: RouteData = r
		pin_btn.pressed.connect(func(): _on_card_selected(target_route))
		pins_container.add_child(pin_btn)
		if MobileSupport.is_mobile():
			MobileLayout.raise_text(pin_btn, 13)

func _populate_state_cards() -> void:
	if not is_instance_valid(route_cards_container):
		return

	for child in route_cards_container.get_children():
		child.queue_free()
	_card_nodes.clear()

	var font_future = load("res://assets/fonts/Kenney_Future.ttf")
	var font_narrow = load("res://assets/fonts/Kenney_Future_Narrow.ttf")

	for r in all_routes:
		var prof: Dictionary = STATE_SHOWCASE_PROFILES.get(r.state_id, {})
		var accent: Color = prof.get("accent", Color(1.0, 0.85, 0.25, 1.0))
		var is_current := (selected_route != null and r.state_id == selected_route.state_id)

		var card := PanelContainer.new()
		card.custom_minimum_size = Vector2(218, 224)
		card.pivot_offset = Vector2(109, 112)
		card.scale = Vector2(1.03, 1.03) if is_current else Vector2(0.97, 0.97)
		card.clip_contents = true

		var style := StyleBoxFlat.new()
		style.set_corner_radius_all(14)
		if is_current:
			style.bg_color = Color(0.10, 0.16, 0.26, 0.96)
			style.set_border_width_all(3)
			style.border_color = accent
			style.shadow_color = Color(accent.r, accent.g, accent.b, 0.42)
			style.shadow_size = 12
		else:
			style.bg_color = Color(0.06, 0.09, 0.14, 0.90)
			style.set_border_width_all(1)
			style.border_color = Color(0.28, 0.40, 0.56, 0.65)
			style.shadow_color = Color(0, 0, 0, 0.35)
			style.shadow_size = 5
		card.add_theme_stylebox_override("panel", style)

		var root_ctl := Control.new()
		root_ctl.custom_minimum_size = Vector2(218, 224)
		root_ctl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		card.add_child(root_ctl)

		# 1. Layered 2.5D Mini-Environment Canvas inside Card (Sky + Distant + Mid + Landmark)
		var env_clip := Control.new()
		env_clip.anchor_right = 1.0
		env_clip.anchor_bottom = 0.64
		env_clip.clip_contents = true
		env_clip.mouse_filter = Control.MOUSE_FILTER_IGNORE
		root_ctl.add_child(env_clip)

		for layer_spec in [
			{"path": str(prof.get("sky", "")), "top": 0.0, "bot": 1.0, "tint": Color.WHITE},
			{"path": str(prof.get("dist", "")), "top": 0.16, "bot": 1.0, "tint": Color.WHITE},
			{"path": str(prof.get("mid", "")), "top": 0.28, "bot": 1.0, "tint": Color.WHITE},
		]:
			var l_tex := _get_cached_tex(layer_spec["path"])
			if l_tex:
				var tr := TextureRect.new()
				tr.texture = l_tex
				tr.anchor_right = 1.0
				tr.anchor_bottom = 1.0
				tr.anchor_top = float(layer_spec["top"])
				tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
				tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
				tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
				if not r.is_unlocked:
					tr.modulate = Color(0.50, 0.54, 0.60, 0.78)
				env_clip.add_child(tr)

		# Representative landmark silhouette nested into foreground corner
		var lm_tex := _get_cached_tex(str(REPRESENTATIVE_LANDMARKS.get(r.state_id, "")))
		if lm_tex:
			var lm_tr := TextureRect.new()
			lm_tr.texture = lm_tex
			lm_tr.anchor_left = 0.56
			lm_tr.anchor_right = 0.96
			lm_tr.anchor_top = 0.16
			lm_tr.anchor_bottom = 0.98
			lm_tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			lm_tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			lm_tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
			lm_tr.modulate = Color(1, 1, 1, 0.96) if r.is_unlocked else Color(0.45, 0.48, 0.55, 0.65)
			env_clip.add_child(lm_tr)

		# Soft dark strip only at the very bottom edge of the 2.5D card window
		var shade := ColorRect.new()
		shade.anchor_top = 0.80
		shade.anchor_right = 1.0
		shade.anchor_bottom = 1.0
		shade.color = Color(0.05, 0.08, 0.13, 0.72)
		shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
		env_clip.add_child(shade)

		# 2. Card Metadata Overlay (Top badge + Bottom state info & select button)
		var info_margin := MarginContainer.new()
		info_margin.set_anchors_preset(Control.PRESET_FULL_RECT)
		info_margin.add_theme_constant_override("margin_left", 10)
		info_margin.add_theme_constant_override("margin_top", 8)
		info_margin.add_theme_constant_override("margin_right", 10)
		info_margin.add_theme_constant_override("margin_bottom", 8)
		info_margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
		root_ctl.add_child(info_margin)

		var vbox := VBoxContainer.new()
		vbox.add_theme_constant_override("separation", 4)
		vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
		info_margin.add_child(vbox)

		# Top Pill: Terrain Tag & Distance
		var top_row := HBoxContainer.new()
		top_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		vbox.add_child(top_row)

		var tag_lbl := Label.new()
		tag_lbl.text = str(prof.get("biome_short", "HIGHWAY")) if r.is_unlocked else "LOCKED"
		tag_lbl.add_theme_font_override("font", font_narrow)
		tag_lbl.add_theme_font_size_override("font_size", 9)
		tag_lbl.add_theme_color_override("font_color", Color(0.06, 0.08, 0.12, 1.0) if r.is_unlocked else Color(1.0, 0.82, 0.72, 1.0))
		var tag_bg := StyleBoxFlat.new()
		tag_bg.bg_color = accent if r.is_unlocked else Color(0.42, 0.16, 0.18, 0.92)
		tag_bg.set_corner_radius_all(5)
		tag_bg.content_margin_left = 6
		tag_bg.content_margin_right = 6
		tag_bg.content_margin_top = 2
		tag_bg.content_margin_bottom = 2
		tag_lbl.add_theme_stylebox_override("normal", tag_bg)
		top_row.add_child(tag_lbl)

		var sp := Control.new()
		sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		sp.mouse_filter = Control.MOUSE_FILTER_IGNORE
		top_row.add_child(sp)

		var dist_lbl := Label.new()
		dist_lbl.text = "%dm" % int(r.total_distance_m)
		dist_lbl.add_theme_font_override("font", font_future)
		dist_lbl.add_theme_font_size_override("font_size", 10)
		dist_lbl.add_theme_color_override("font_color", Color(0.95, 0.98, 1.0, 0.95))
		dist_lbl.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.85))
		dist_lbl.add_theme_constant_override("shadow_offset_x", 1)
		dist_lbl.add_theme_constant_override("shadow_offset_y", 1)
		top_row.add_child(dist_lbl)

		var mid_spacer := Control.new()
		mid_spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
		mid_spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
		vbox.add_child(mid_spacer)

		# State Name
		var title_lbl := Label.new()
		title_lbl.text = r.state_name.to_upper()
		title_lbl.add_theme_font_override("font", font_future)
		title_lbl.add_theme_font_size_override("font_size", 13)
		title_lbl.add_theme_color_override("font_color", accent if is_current else (Color(1, 1, 1, 1) if r.is_unlocked else Color(0.75, 0.78, 0.84, 0.82)))
		title_lbl.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.85))
		title_lbl.add_theme_constant_override("shadow_offset_x", 1)
		title_lbl.add_theme_constant_override("shadow_offset_y", 1)
		vbox.add_child(title_lbl)

		# Route endpoints or unlock requirement
		var sub_lbl := Label.new()
		if r.is_unlocked:
			sub_lbl.text = "HYDERABAD CITY EXPLORER" if r.state_id == "telangana" else ("%s → %s" % [r.start_city, r.destination_city])
			sub_lbl.add_theme_color_override("font_color", Color(0.84, 0.94, 1.0, 0.90))
		else:
			var req := RouteRegistry.get_required_state_for(r.state_id)
			sub_lbl.text = "🔒 Complete %s first" % req
			sub_lbl.add_theme_color_override("font_color", Color(0.95, 0.56, 0.45, 0.92))
		sub_lbl.add_theme_font_override("font", font_narrow)
		sub_lbl.add_theme_font_size_override("font_size", 10)
		sub_lbl.clip_text = true
		vbox.add_child(sub_lbl)

		# Select / Active Button
		var btn := Button.new()
		btn.custom_minimum_size = Vector2(0, 28)
		btn.add_theme_font_override("font", font_future)
		btn.add_theme_font_size_override("font_size", 11)
		btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND

		var btn_style := StyleBoxFlat.new()
		btn_style.set_corner_radius_all(7)
		if r.is_unlocked:
			if is_current:
				btn.text = "SELECTED"
				btn_style.bg_color = accent
				btn.add_theme_color_override("font_color", Color(0.06, 0.08, 0.12, 1.0))
			else:
				btn.text = "EXPLORE"
				btn_style.bg_color = Color(0.16, 0.40, 0.64, 0.96)
				btn.add_theme_color_override("font_color", Color(1, 1, 1, 1))
		else:
			btn.text = "VIEWING" if is_current else "PREVIEW"
			btn_style.bg_color = Color(0.20, 0.22, 0.28, 0.85)
			btn.add_theme_color_override("font_color", Color(0.82, 0.86, 0.90, 0.88))

		btn.add_theme_stylebox_override("normal", btn_style)
		var btn_hover := btn_style.duplicate() as StyleBoxFlat
		btn_hover.bg_color = btn_hover.bg_color.lightened(0.14)
		btn.add_theme_stylebox_override("hover", btn_hover)

		# Invisible full-card hit overlay behind the button so clicking anywhere on the card selects it
		var hit_btn := Button.new()
		hit_btn.set_anchors_preset(Control.PRESET_FULL_RECT)
		hit_btn.flat = true
		hit_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		var empty_sb := StyleBoxEmpty.new()
		hit_btn.add_theme_stylebox_override("normal", empty_sb)
		hit_btn.add_theme_stylebox_override("hover", empty_sb)
		hit_btn.add_theme_stylebox_override("pressed", empty_sb)
		hit_btn.add_theme_stylebox_override("focus", empty_sb)

		var target_route := r
		hit_btn.pressed.connect(func(): _on_card_selected(target_route))
		btn.pressed.connect(func(): _on_card_selected(target_route))
		hit_btn.mouse_entered.connect(func(): _on_card_hover(card, true, is_current))
		hit_btn.mouse_exited.connect(func(): _on_card_hover(card, false, is_current))

		card.add_child(hit_btn)
		vbox.add_child(btn)

		route_cards_container.add_child(card)
		if MobileSupport.is_mobile():
			# 16:9 phones can't fit all six cards: slightly narrower ones leave the sixth peeking
			# out at the edge, which shows that the row can be swiped.
			var narrow := get_viewport().get_visible_rect().size.x < 1400.0
			var card_width := 222.0 if narrow else 236.0
			MobileLayout.raise_text(card, 11 if narrow else 12)
			title_lbl.add_theme_font_size_override("font_size", 16)
			btn.add_theme_font_size_override("font_size", 14)
			btn.custom_minimum_size.y = 34.0
			for part: Control in [card, root_ctl]:
				part.custom_minimum_size.x = card_width
			card.pivot_offset.x = card_width * 0.5
			# Let a swipe that starts on a card reach the scroll row; a tap still selects the card.
			for part: Control in [card, hit_btn, btn]:
				part.mouse_filter = Control.MOUSE_FILTER_PASS
		_card_nodes[r.state_id] = card

func _on_card_hover(card: PanelContainer, hovered: bool, is_current: bool) -> void:
	if not is_instance_valid(card) or is_current:
		return
	var tw := create_tween()
	tw.tween_property(card, "scale", Vector2(1.01, 1.01) if hovered else Vector2(0.97, 0.97), 0.14).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)

func _on_card_selected(route: RouteData) -> void:
	_play_click_sfx()
	selected_route = route
	_populate_state_cards()
	_populate_map_pins()
	_update_details_panel()
	if _card_nodes.has(route.state_id):
		var c := _card_nodes[route.state_id] as Control
		if is_instance_valid(c):
			c.scale = Vector2(0.98, 0.98)
			var tw := create_tween()
			tw.tween_property(c, "scale", Vector2(1.04, 1.04), 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

func _update_details_panel() -> void:
	if selected_route == null:
		return

	var prof: Dictionary = STATE_SHOWCASE_PROFILES.get(selected_route.state_id, {})
	var sky_t := _get_cached_tex(str(prof.get("sky", "")))
	var dist_t := _get_cached_tex(str(prof.get("dist", "")))
	var mid_t := _get_cached_tex(str(prof.get("mid", "")))

	if is_instance_valid(_backdrop_tween):
		_backdrop_tween.kill()
	for pair in [[backdrop_sky, sky_t], [backdrop_dist, dist_t], [backdrop_mid, mid_t]]:
		var node := pair[0] as TextureRect
		var tex := pair[1] as Texture2D
		if is_instance_valid(node) and tex:
			node.texture = tex
			node.modulate.a = 0.0
	_backdrop_tween = create_tween()
	_backdrop_tween.set_parallel(true)
	for node in [backdrop_sky, backdrop_dist, backdrop_mid]:
		if is_instance_valid(node):
			_backdrop_tween.tween_property(node, "modulate:a", 1.0, 0.28).set_trans(Tween.TRANS_SINE)

	for pair_p in [[preview_sky_rect, sky_t], [preview_dist_rect, dist_t], [preview_mid_rect, mid_t]]:
		var pnode := pair_p[0] as TextureRect
		var ptex := pair_p[1] as Texture2D
		if is_instance_valid(pnode):
			pnode.texture = ptex
			pnode.modulate = Color(1, 1, 1, 1) if selected_route.is_unlocked else Color(0.58, 0.62, 0.68, 0.85)

	if is_instance_valid(env_tag_label):
		env_tag_label.text = str(prof.get("climate", "INDIAN HIGHWAY"))
		var accent: Color = prof.get("accent", Color(0.4, 0.85, 1.0, 1.0))
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(accent.r * 0.16, accent.g * 0.20, accent.b * 0.26, 0.92)
		sb.set_border_width_all(1)
		sb.border_color = accent
		sb.set_corner_radius_all(8)
		sb.content_margin_left = 10
		sb.content_margin_right = 10
		sb.content_margin_top = 4
		sb.content_margin_bottom = 4
		env_tag_label.add_theme_stylebox_override("normal", sb)
		env_tag_label.add_theme_color_override("font_color", accent.lightened(0.35))

	if is_instance_valid(scene_preview_frame):
		var p_sb := scene_preview_frame.get_theme_stylebox("panel").duplicate() as StyleBoxFlat
		if p_sb:
			p_sb.border_color = prof.get("accent", Color(0.95, 0.76, 0.25, 0.65))
			scene_preview_frame.add_theme_stylebox_override("panel", p_sb)

	if is_instance_valid(landmark_preview_rect):
		var lm_path: String = REPRESENTATIVE_LANDMARKS.get(selected_route.state_id, "")
		var lm_tex := _get_cached_tex(lm_path)
		if lm_tex:
			landmark_preview_rect.texture = lm_tex
			landmark_preview_rect.visible = true
			landmark_preview_rect.modulate = Color.WHITE if selected_route.is_unlocked else Color(0.65, 0.68, 0.72, 0.8)
		else:
			landmark_preview_rect.visible = false

	if is_instance_valid(state_title_label):
		if selected_route.is_unlocked:
			if selected_route.state_id == "telangana":
				state_title_label.text = "TELANGANA: HYDERABAD CITY EXPLORER"
			else:
				state_title_label.text = "%s: %s → %s" % [selected_route.state_name.to_upper(), selected_route.start_city.to_upper(), selected_route.destination_city.to_upper()]
		else:
			var req := RouteRegistry.get_required_state_for(selected_route.state_id)
			state_title_label.text = "🔒 %s (LOCKED: COMPLETE %s FIRST)" % [selected_route.state_name.to_upper(), req.to_upper()]

	if is_instance_valid(route_desc_label):
		var lock_msg := ""
		if not selected_route.is_unlocked:
			var req := RouteRegistry.get_required_state_for(selected_route.state_id)
			lock_msg = "\n\n🔒 [LOCKED] Complete %s highway first to unlock this route." % req

		var itinerary_str := ""
		if selected_route.state_id == "telangana":
			itinerary_str = "CHARMINAR → OLD CITY HERITAGE → HUSSAIN SAGAR → GOLCONDA FORT"
		else:
			var itinerary_parts: Array[String] = []
			for wp in selected_route.waypoints:
				if wp.waypoint_type == WaypointData.WaypointType.START:
					itinerary_parts.append("🚩 %s (0m)" % wp.title)
				elif wp.waypoint_type == WaypointData.WaypointType.CHECKPOINT:
					itinerary_parts.append("📍 %s (%dm)" % [wp.title, int(wp.distance_m)])
				elif wp.waypoint_type == WaypointData.WaypointType.DESTINATION:
					itinerary_parts.append("🏁 %s (%dm)" % [wp.title, int(wp.distance_m)])
			itinerary_str = " ➔ ".join(itinerary_parts)

		var difficulty_str := "STANDARD HIGHWAY (NH44)"
		match selected_route.state_id:
			"goa": difficulty_str = "EASY (COASTAL CRUISE)"
			"kerala": difficulty_str = "CHALLENGING (HILL CURVES)"
			"rajasthan": difficulty_str = "ENDURANCE (DESERT SPEEDWAY)"
			"gujarat": difficulty_str = "MODERATE (EXPRESSWAY)"
			"telangana": difficulty_str = "CITY EXPLORER / URBAN ADVENTURE"

		if selected_route.state_id == "telangana":
			route_desc_label.text = "%s\n\n🛣 ROUTE JOURNEY:\n%s\n🏁 DESTINATION: GOLCONDA FORT, HYDERABAD\n\n⚡ %s | 📏 %dm | 🚩 %d CHECKPOINTS%s" % [
				selected_route.description.to_upper(),
				itinerary_str,
				difficulty_str,
				int(selected_route.total_distance_m),
				selected_route.get_checkpoint_count(),
				lock_msg
			]
		else:
			route_desc_label.text = "%s\n\n🛣 ROUTE JOURNEY:\n%s\n\n⚡ %s | 📏 %dm | 🚩 %d CHECKPOINTS%s" % [
				selected_route.description,
				itinerary_str,
				difficulty_str,
				int(selected_route.total_distance_m),
				selected_route.get_checkpoint_count(),
				lock_msg
			]

	if is_instance_valid(map_texture_rect):
		map_texture_rect.texture = _get_cached_tex("res://assets/modes/indian_roadways/common/ui/india_map_states.png")
		map_texture_rect.modulate = Color(1, 1, 1, 1)

	if is_instance_valid(route_quick_hint):
		if selected_route.is_unlocked:
			route_quick_hint.text = "Ready to roll • Full multi-zone weather & landmarks active"
		else:
			var req2 := RouteRegistry.get_required_state_for(selected_route.state_id)
			route_quick_hint.text = "Finish %s to unlock %s for driving" % [req2, selected_route.state_name]

	if is_instance_valid(start_button):
		if selected_route.is_unlocked:
			start_button.disabled = false
			start_button.text = "DRIVE ROUTE"
		else:
			start_button.disabled = true
			var req := RouteRegistry.get_required_state_for(selected_route.state_id)
			start_button.text = "🔒 COMPLETE %s FIRST" % req.to_upper()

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
