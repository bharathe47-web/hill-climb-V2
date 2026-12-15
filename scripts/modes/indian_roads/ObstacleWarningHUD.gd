class_name ObstacleWarningHUD
extends Control

## ObstacleWarningHUD: Premium animated warning card, live distance indicator,
## impact feedback flash, safe-pass reward banner, and atmospheric visibility veil
## for non-Tamil Nadu Indian Roads V2 maps. Never enabled for Tamil Nadu.

const Config = preload("res://scripts/modes/indian_roads/ObstacleConfigRegistry.gd")

var _font_bold: SystemFont = null
var _font_reg: SystemFont = null

var _enabled: bool = false
var _vis_veil: ColorRect = null
var _card: PanelContainer = null
var _card_style: StyleBoxFlat = null
var _accent_bar: ColorRect = null
var _icon_panel: PanelContainer = null
var _icon_draw: _HazardIconCanvas = null
var _cat_lbl: Label = null
var _diff_pill: PanelContainer = null
var _diff_lbl: Label = null
var _dist_lbl: Label = null
var _title_lbl: Label = null
var _msg_lbl: Label = null
var _hint_lbl: Label = null
var _prox_fill: ColorRect = null
var _prox_bg: ColorRect = null
var _radar_badge: PanelContainer = null
var _radar_lbl: Label = null

var _active_hazard_uid: int = -1
var _active_spec: Dictionary = {}
var _last_dist_int: int = -999
var _accent_col: Color = Color(1.0, 0.78, 0.18, 1.0)
var _card_tween: Tween = null
var _feedback_lock_until: float = 0.0
var _anim_t: float = 0.0
var _base_card_x: float = 0.0
var _visibility_dim_target: float = 0.0
var _visibility_dim_col: Color = Color(0.75, 0.84, 0.92, 1.0)
var _showing_card: bool = false


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ensure_fonts()
	_build_ui()
	_sync_viewport_size()
	if get_viewport() and not get_viewport().size_changed.is_connected(_sync_viewport_size):
		get_viewport().size_changed.connect(_sync_viewport_size)
	visible = false


func _sync_viewport_size() -> void:
	var vp := get_viewport()
	if vp:
		position = Vector2.ZERO
		size = vp.get_visible_rect().size
	if is_instance_valid(_card):
		var narrow := size.x < 1060.0
		var top_y := 152.0 if narrow else 92.0
		var card_h := _card.offset_bottom - _card.offset_top
		if card_h < 80.0:
			card_h = 88.0
		_card.offset_top = top_y
		_card.offset_bottom = top_y + card_h


func _ensure_fonts() -> void:
	if _font_bold == null:
		_font_bold = SystemFont.new()
		_font_bold.font_names = PackedStringArray(["Noto Sans", "Roboto", "DejaVu Sans", "Liberation Sans", "sans-serif"])
		_font_bold.font_weight = 800
	if _font_reg == null:
		_font_reg = SystemFont.new()
		_font_reg.font_names = PackedStringArray(["Noto Sans", "Roboto", "DejaVu Sans", "Liberation Sans", "sans-serif"])
		_font_reg.font_weight = 500


func _build_ui() -> void:
	# 1. Atmospheric haze/dust veil (strictly light edge-soft tint for Fog/Dust Storm hazards)
	_vis_veil = ColorRect.new()
	_vis_veil.name = "HazardVisibilityVeil"
	_vis_veil.set_anchors_preset(Control.PRESET_FULL_RECT)
	_vis_veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_vis_veil.color = Color(0.82, 0.88, 0.94, 0.0)
	_vis_veil.visible = false
	add_child(_vis_veil)

	# 2. Top-Right Notification Card (docked cleanly at y=92..180 below TopBar, clear of Toast & Pedals)
	_card = PanelContainer.new()
	_card.name = "ObstacleAlertCard"
	_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_card.anchor_left = 1.0
	_card.anchor_right = 1.0
	_card.anchor_top = 0.0
	_card.anchor_bottom = 0.0
	_card.offset_left = -362.0
	_card.offset_right = -14.0
	_card.offset_top = 92.0
	_card.offset_bottom = 178.0
	_card.custom_minimum_size = Vector2(348.0, 84.0)

	_card_style = StyleBoxFlat.new()
	_card_style.bg_color = Color(0.05, 0.08, 0.14, 0.93)
	_card_style.border_width_left = 2
	_card_style.border_width_top = 2
	_card_style.border_width_right = 2
	_card_style.border_width_bottom = 2
	_card_style.border_color = _accent_col
	_card_style.corner_radius_top_left = 12
	_card_style.corner_radius_top_right = 12
	_card_style.corner_radius_bottom_left = 12
	_card_style.corner_radius_bottom_right = 12
	_card_style.shadow_color = Color(0.0, 0.0, 0.0, 0.55)
	_card_style.shadow_size = 10
	_card.add_theme_stylebox_override("panel", _card_style)
	_card.visible = false
	add_child(_card)

	var outer_hbox := HBoxContainer.new()
	outer_hbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	outer_hbox.add_theme_constant_override("separation", 0)
	_card.add_child(outer_hbox)

	# Left glowing accent stripe
	_accent_bar = ColorRect.new()
	_accent_bar.custom_minimum_size = Vector2(5.0, 0.0)
	_accent_bar.color = _accent_col
	_accent_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	outer_hbox.add_child(_accent_bar)

	var margin := MarginContainer.new()
	margin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	margin.add_theme_constant_override("margin_left", 9)
	margin.add_theme_constant_override("margin_top", 7)
	margin.add_theme_constant_override("margin_right", 10)
	margin.add_theme_constant_override("margin_bottom", 7)
	outer_hbox.add_child(margin)

	var body_vbox := VBoxContainer.new()
	body_vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	body_vbox.add_theme_constant_override("separation", 5)
	margin.add_child(body_vbox)

	var content_hbox := HBoxContainer.new()
	content_hbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	content_hbox.add_theme_constant_override("separation", 10)
	body_vbox.add_child(content_hbox)

	# Framed illustration badge
	_icon_panel = PanelContainer.new()
	_icon_panel.custom_minimum_size = Vector2(54.0, 54.0)
	_icon_panel.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_icon_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var icon_box := StyleBoxFlat.new()
	icon_box.bg_color = Color(0.09, 0.14, 0.22, 0.96)
	icon_box.border_width_left = 1
	icon_box.border_width_top = 1
	icon_box.border_width_right = 1
	icon_box.border_width_bottom = 1
	icon_box.border_color = Color(1.0, 1.0, 1.0, 0.18)
	icon_box.set_corner_radius_all(10)
	_icon_panel.add_theme_stylebox_override("panel", icon_box)
	content_hbox.add_child(_icon_panel)

	_icon_draw = _HazardIconCanvas.new()
	_icon_draw.custom_minimum_size = Vector2(52.0, 52.0)
	_icon_draw.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_icon_panel.add_child(_icon_draw)

	# Text hierarchy column
	var text_col := VBoxContainer.new()
	text_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text_col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	text_col.add_theme_constant_override("separation", 2)
	content_hbox.add_child(text_col)

	var top_meta := HBoxContainer.new()
	top_meta.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_meta.add_theme_constant_override("separation", 6)
	text_col.add_child(top_meta)

	_cat_lbl = _make_lbl("⚠ ROAD HAZARD", _font_bold, 10, Color(1.0, 0.85, 0.35, 1.0))
	_cat_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top_meta.add_child(_cat_lbl)

	_diff_pill = PanelContainer.new()
	_diff_pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var d_style := StyleBoxFlat.new()
	d_style.bg_color = Color(0.20, 0.55, 0.35, 0.30)
	d_style.set_corner_radius_all(5)
	d_style.content_margin_left = 5
	d_style.content_margin_right = 5
	d_style.content_margin_top = 1
	d_style.content_margin_bottom = 1
	_diff_pill.add_theme_stylebox_override("panel", d_style)
	top_meta.add_child(_diff_pill)

	_diff_lbl = _make_lbl("MED", _font_bold, 9, Color(1.0, 0.82, 0.28, 1.0))
	_diff_pill.add_child(_diff_lbl)

	_dist_lbl = _make_lbl("42m", _font_bold, 11, Color(0.45, 0.94, 1.0, 1.0))
	top_meta.add_child(_dist_lbl)

	_title_lbl = _make_lbl("POTHOLE AHEAD", _font_bold, 14, Color(1.0, 1.0, 1.0, 1.0))
	_title_lbl.clip_text = true
	text_col.add_child(_title_lbl)

	_msg_lbl = _make_lbl("Slow down cleanly across damaged road.", _font_reg, 10, Color(0.84, 0.90, 0.96, 0.92))
	_msg_lbl.clip_text = true
	text_col.add_child(_msg_lbl)

	# Bottom proximity gauge + action hint row
	var foot_hbox := HBoxContainer.new()
	foot_hbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	foot_hbox.add_theme_constant_override("separation", 8)
	body_vbox.add_child(foot_hbox)

	var bar_holder := Control.new()
	bar_holder.custom_minimum_size = Vector2(0.0, 4.0)
	bar_holder.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bar_holder.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	bar_holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	foot_hbox.add_child(bar_holder)

	_prox_bg = ColorRect.new()
	_prox_bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	_prox_bg.color = Color(0.14, 0.20, 0.28, 0.95)
	_prox_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar_holder.add_child(_prox_bg)

	_prox_fill = ColorRect.new()
	_prox_fill.anchor_left = 0.0
	_prox_fill.anchor_top = 0.0
	_prox_fill.anchor_bottom = 1.0
	_prox_fill.anchor_right = 0.3
	_prox_fill.color = _accent_col
	_prox_fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar_holder.add_child(_prox_fill)

	_hint_lbl = _make_lbl("SLOW DOWN ▸▸", _font_bold, 9, _accent_col)
	foot_hbox.add_child(_hint_lbl)

	# 3. Right-edge compact proximity radar chevron (mid-screen right, well above Gas pedal)
	_radar_badge = PanelContainer.new()
	_radar_badge.name = "HazardEdgeRadar"
	_radar_badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_radar_badge.anchor_left = 1.0
	_radar_badge.anchor_right = 1.0
	_radar_badge.anchor_top = 0.5
	_radar_badge.anchor_bottom = 0.5
	_radar_badge.offset_left = -84.0
	_radar_badge.offset_right = -14.0
	_radar_badge.offset_top = -18.0
	_radar_badge.offset_bottom = 12.0
	var rad_st := StyleBoxFlat.new()
	rad_st.bg_color = Color(0.07, 0.09, 0.15, 0.84)
	rad_st.border_width_left = 2
	rad_st.border_width_top = 1
	rad_st.border_width_right = 2
	rad_st.border_width_bottom = 1
	rad_st.border_color = _accent_col
	rad_st.set_corner_radius_all(8)
	_radar_badge.add_theme_stylebox_override("panel", rad_st)
	_radar_badge.visible = false
	add_child(_radar_badge)

	_radar_lbl = _make_lbl("! 18m ▶", _font_bold, 11, _accent_col)
	_radar_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_radar_badge.add_child(_radar_lbl)


func _make_lbl(txt: String, fnt: Font, sz: int, col: Color) -> Label:
	var l := Label.new()
	l.text = txt
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.add_theme_font_override("font", fnt)
	l.add_theme_font_size_override("font_size", sz)
	l.add_theme_color_override("font_color", col)
	l.add_theme_color_override("font_shadow_color", Color(0.0, 0.0, 0.0, 0.72))
	l.add_theme_constant_override("shadow_offset_x", 1)
	l.add_theme_constant_override("shadow_offset_y", 1)
	return l


func set_enabled_for_route(is_enabled: bool) -> void:
	_enabled = is_enabled
	_active_hazard_uid = -1
	_last_dist_int = -999
	_feedback_lock_until = 0.0
	_visibility_dim_target = 0.0
	_showing_card = false
	if is_instance_valid(_card_tween):
		_card_tween.kill()
	if is_instance_valid(_card):
		_card.visible = false
	if is_instance_valid(_radar_badge):
		_radar_badge.visible = false
	if is_instance_valid(_vis_veil):
		_vis_veil.visible = false
		_vis_veil.color.a = 0.0
	visible = is_enabled
	if is_enabled:
		_sync_viewport_size()


func set_visibility_effect(dim_amount: float, tint_col: Color) -> void:
	if not _enabled:
		return
	_visibility_dim_target = clampf(dim_amount, 0.0, 0.55)
	_visibility_dim_col = tint_col


func show_hazard_warning(_uid: int, _spec: Dictionary, _dist_m: float, _state_override_note: String = "") -> void:
	# Upcoming obstacle warning cards & proximity radar removed per gameplay update
	hide_warning(-1)
	return


func hide_warning(uid: int = -1) -> void:
	if uid >= 0 and uid != _active_hazard_uid:
		return
	var now_s := Time.get_ticks_msec() * 0.001
	if now_s < _feedback_lock_until:
		return
	_active_hazard_uid = -1
	_showing_card = false
	if is_instance_valid(_radar_badge):
		_radar_badge.visible = false
	if is_instance_valid(_card) and _card.visible:
		if is_instance_valid(_card_tween):
			_card_tween.kill()
		_card_tween = create_tween()
		_card_tween.parallel().tween_property(_card, "modulate:a", 0.0, 0.20)
		_card_tween.parallel().tween_property(_card, "offset_left", -320.0, 0.20)
		_card_tween.tween_callback(func():
			if is_instance_valid(_card):
				_card.visible = false
		)


func trigger_impact_feedback(title_txt: String = "HAZARD IMPACT!", sub_txt: String = "Control disrupted — recover pace!") -> void:
	if not _enabled or not is_instance_valid(_card):
		return
	var now_s := Time.get_ticks_msec() * 0.001
	_feedback_lock_until = now_s + 0.95
	_showing_card = true
	var col := Color(1.0, 0.28, 0.24, 1.0)
	_set_card_accent(col)
	if is_instance_valid(_cat_lbl):
		_cat_lbl.text = "💥 COLLISION IMPACT"
		_cat_lbl.add_theme_color_override("font_color", col)
	if is_instance_valid(_title_lbl):
		_title_lbl.text = title_txt.to_upper()
	if is_instance_valid(_msg_lbl):
		_msg_lbl.text = sub_txt
	if is_instance_valid(_dist_lbl):
		_dist_lbl.text = "HIT!"
	if is_instance_valid(_hint_lbl):
		_hint_lbl.text = "RECOVERING"
		_hint_lbl.add_theme_color_override("font_color", col)
	if is_instance_valid(_radar_badge):
		_radar_badge.visible = false

	_card.visible = true
	_card.modulate = Color(1.0, 1.0, 1.0, 1.0)
	if is_instance_valid(_card_tween):
		_card_tween.kill()
	_card_tween = create_tween()
	_card_tween.tween_property(_card, "offset_left", -372.0, 0.05)
	_card_tween.tween_property(_card, "offset_left", -352.0, 0.06)
	_card_tween.tween_property(_card, "offset_left", -366.0, 0.06)
	_card_tween.tween_property(_card, "offset_left", -362.0, 0.08)
	_card_tween.tween_interval(0.55)
	_card_tween.tween_property(_card, "modulate:a", 0.0, 0.22)
	_card_tween.tween_callback(func():
		_showing_card = false
		_active_hazard_uid = -1
		if is_instance_valid(_card):
			_card.visible = false
	)


func trigger_pass_feedback(hazard_title: String, bonus_coins: int) -> void:
	if not _enabled or not is_instance_valid(_card):
		return
	var now_s := Time.get_ticks_msec() * 0.001
	_feedback_lock_until = now_s + 1.05
	_showing_card = true
	var col := Color(0.24, 0.92, 0.56, 1.0)
	_set_card_accent(col)
	if is_instance_valid(_cat_lbl):
		_cat_lbl.text = "✓ OBSTACLE CLEARED"
		_cat_lbl.add_theme_color_override("font_color", col)
	if is_instance_valid(_title_lbl):
		_title_lbl.text = hazard_title.to_upper()
	if is_instance_valid(_msg_lbl):
		_msg_lbl.text = "Clean navigation across the hazard zone!"
	if is_instance_valid(_dist_lbl):
		_dist_lbl.text = "+%d🪙" % bonus_coins if bonus_coins > 0 else "SAFE"
	if is_instance_valid(_hint_lbl):
		_hint_lbl.text = "CLEAN PASS"
		_hint_lbl.add_theme_color_override("font_color", col)
	if is_instance_valid(_prox_fill):
		_prox_fill.anchor_right = 1.0
	if is_instance_valid(_radar_badge):
		_radar_badge.visible = false

	_card.visible = true
	_card.modulate.a = 1.0
	if is_instance_valid(_card_tween):
		_card_tween.kill()
	_card_tween = create_tween()
	_card_tween.tween_property(_card, "scale", Vector2(1.03, 1.03), 0.10)
	_card_tween.tween_property(_card, "scale", Vector2.ONE, 0.14)
	_card_tween.tween_interval(0.60)
	_card_tween.tween_property(_card, "modulate:a", 0.0, 0.22)
	_card_tween.tween_callback(func():
		_showing_card = false
		_active_hazard_uid = -1
		if is_instance_valid(_card):
			_card.visible = false
	)


func _apply_spec_to_card(spec: Dictionary, state_override_note: String) -> void:
	_set_card_accent(_accent_col)
	var diff := int(spec.get("difficulty", Config.Difficulty.EASY))
	var d_col: Color = Config.DIFFICULTY_COLORS.get(diff, _accent_col)
	var d_txt: String = str(Config.DIFFICULTY_LABELS.get(diff, "MED"))
	if is_instance_valid(_cat_lbl):
		_cat_lbl.text = "⚠ " + str(spec.get("category", "ROAD HAZARD")).to_upper()
		_cat_lbl.add_theme_color_override("font_color", _accent_col)
	if is_instance_valid(_diff_lbl):
		_diff_lbl.text = d_txt
		_diff_lbl.add_theme_color_override("font_color", d_col)
	if is_instance_valid(_diff_pill):
		var dst := _diff_pill.get_theme_stylebox("panel") as StyleBoxFlat
		if dst:
			dst.bg_color = Color(d_col.r, d_col.g, d_col.b, 0.22)
	if is_instance_valid(_title_lbl):
		_title_lbl.text = str(spec.get("title", "HAZARD AHEAD")).to_upper()
	if is_instance_valid(_msg_lbl):
		_msg_lbl.text = state_override_note if state_override_note != "" else str(spec.get("warning_msg", ""))
	if is_instance_valid(_hint_lbl):
		_hint_lbl.text = str(spec.get("action_hint", "CAUTION")) + " ▸▸"
		_hint_lbl.add_theme_color_override("font_color", _accent_col)
	if is_instance_valid(_icon_draw):
		_icon_draw.icon_kind = str(spec.get("icon_kind", "pothole"))
		_icon_draw.accent_col = _accent_col
		_icon_draw.queue_redraw()


func _set_card_accent(col: Color) -> void:
	if _card_style:
		_card_style.border_color = col
	if is_instance_valid(_accent_bar):
		_accent_bar.color = col
	if is_instance_valid(_prox_fill):
		_prox_fill.color = col
	if is_instance_valid(_dist_lbl):
		_dist_lbl.add_theme_color_override("font_color", Color(0.55, 0.96, 1.0, 1.0) if col.g < 0.85 else col)


func _animate_card_in() -> void:
	_sync_viewport_size()
	if is_instance_valid(_card_tween):
		_card_tween.kill()
	_card.visible = true
	_card.scale = Vector2(0.95, 0.95)
	_card.pivot_offset = Vector2(174.0, 42.0)
	_card.modulate.a = 0.0
	_card.offset_left = -322.0
	_card.offset_right = 26.0
	_card_tween = create_tween()
	_card_tween.parallel().tween_property(_card, "offset_left", -362.0, 0.24).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_card_tween.parallel().tween_property(_card, "offset_right", -14.0, 0.24).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_card_tween.parallel().tween_property(_card, "modulate:a", 1.0, 0.18)
	_card_tween.parallel().tween_property(_card, "scale", Vector2.ONE, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _process(delta: float) -> void:
	if not _enabled or get_tree().paused:
		return
	_anim_t += delta
	if is_instance_valid(_vis_veil):
		var curr_a := _vis_veil.color.a
		var next_a := lerpf(curr_a, _visibility_dim_target, clampf(delta * 4.0, 0.0, 1.0))
		_vis_veil.visible = next_a > 0.01
		if _vis_veil.visible:
			_vis_veil.color = Color(_visibility_dim_col.r, _visibility_dim_col.g, _visibility_dim_col.b, next_a)
	if is_instance_valid(_icon_draw) and _showing_card:
		var pulse := 1.0 + 0.04 * sin(_anim_t * 6.0)
		_icon_draw.scale = Vector2(pulse, pulse)
		_icon_draw.pivot_offset = Vector2(26.0, 26.0)


class _HazardIconCanvas extends Control:
	var icon_kind: String = "pothole"
	var accent_col: Color = Color(1.0, 0.78, 0.18, 1.0)

	func _draw() -> void:
		var c := Vector2(26.0, 26.0)
		# Soft glowing aura behind icon
		draw_circle(c, 20.0, Color(accent_col.r, accent_col.g, accent_col.b, 0.16))
		match icon_kind:
			"water":
				for wy in [20.0, 29.0, 37.0]:
					var pts := PackedVector2Array([
						Vector2(8.0, wy), Vector2(14.0, wy - 3.5), Vector2(21.0, wy),
						Vector2(28.0, wy + 3.5), Vector2(36.0, wy), Vector2(44.0, wy - 2.5)
					])
					draw_polyline(pts, Color(0.28, 0.84, 1.0, 1.0), 2.8, true)
				draw_circle(Vector2(18.0, 13.0), 2.5, Color(0.65, 0.94, 1.0))
				draw_circle(Vector2(34.0, 15.0), 2.0, Color(0.65, 0.94, 1.0))
			"tanker":
				draw_rect(Rect2(8.0, 20.0, 24.0, 13.0), Color(0.24, 0.74, 0.96))
				draw_rect(Rect2(10.0, 22.0, 20.0, 4.0), Color(0.72, 0.94, 1.0, 0.75))
				draw_rect(Rect2(33.0, 22.0, 10.0, 11.0), Color(0.95, 0.58, 0.16))
				for wx in [14.0, 27.0, 38.0]:
					draw_circle(Vector2(wx, 36.0), 4.0, Color(0.12, 0.14, 0.18))
			"truck":
				draw_rect(Rect2(7.0, 17.0, 25.0, 16.0), Color(0.88, 0.30, 0.22))
				draw_rect(Rect2(33.0, 21.0, 11.0, 12.0), Color(0.98, 0.76, 0.22))
				draw_rect(Rect2(35.0, 23.0, 7.0, 5.0), Color(0.65, 0.92, 1.0))
				for wx in [13.0, 27.0, 39.0]:
					draw_circle(Vector2(wx, 36.0), 4.2, Color(0.12, 0.14, 0.18))
			"fog", "dust":
				var sw_c := Color(0.74, 0.90, 1.0, 0.90) if icon_kind == "fog" else Color(0.96, 0.72, 0.34, 0.90)
				for sy in [18.0, 26.0, 34.0]:
					draw_line(Vector2(8.0, sy), Vector2(36.0 if sy != 26.0 else 44.0, sy), sw_c, 3.2, true)
					draw_arc(Vector2(38.0, sy - 3.0), 3.0, 0.0, PI, 8, sw_c, 2.2)
			"barricade":
				draw_line(Vector2(14.0, 38.0), Vector2(18.0, 16.0), Color(0.55, 0.60, 0.68), 3.0, true)
				draw_line(Vector2(38.0, 38.0), Vector2(34.0, 16.0), Color(0.55, 0.60, 0.68), 3.0, true)
				draw_rect(Rect2(8.0, 18.0, 36.0, 10.0), Color(0.98, 0.45, 0.10))
				draw_rect(Rect2(17.0, 18.0, 8.0, 10.0), Color(1.0, 1.0, 1.0))
				draw_rect(Rect2(33.0, 18.0, 8.0, 10.0), Color(1.0, 1.0, 1.0))
			"cone":
				draw_rect(Rect2(12.0, 36.0, 28.0, 4.0), Color(0.20, 0.22, 0.28))
				draw_colored_polygon(PackedVector2Array([Vector2(16.0, 36.0), Vector2(23.0, 12.0), Vector2(29.0, 12.0), Vector2(36.0, 36.0)]), Color(0.98, 0.42, 0.08))
				draw_colored_polygon(PackedVector2Array([Vector2(19.5, 26.0), Vector2(21.0, 21.0), Vector2(31.0, 21.0), Vector2(32.5, 26.0)]), Color(1.0, 1.0, 1.0))
			"branch":
				draw_line(Vector2(9.0, 32.0), Vector2(41.0, 26.0), Color(0.56, 0.36, 0.18), 5.0, true)
				draw_line(Vector2(26.0, 29.0), Vector2(36.0, 17.0), Color(0.44, 0.28, 0.14), 2.5, true)
				draw_circle(Vector2(37.0, 16.0), 6.0, Color(0.32, 0.78, 0.34))
			"speed_breaker":
				draw_line(Vector2(7.0, 34.0), Vector2(45.0, 34.0), Color(0.45, 0.50, 0.58), 2.5, true)
				draw_arc(Vector2(26.0, 34.0), 13.0, PI, TAU, 14, Color(0.98, 0.80, 0.14), 5.0)
			"rock":
				draw_colored_polygon(PackedVector2Array([Vector2(11.0, 36.0), Vector2(16.0, 20.0), Vector2(27.0, 14.0), Vector2(39.0, 24.0), Vector2(41.0, 36.0)]), Color(0.60, 0.56, 0.52))
				draw_colored_polygon(PackedVector2Array([Vector2(16.0, 20.0), Vector2(27.0, 14.0), Vector2(32.0, 22.0), Vector2(22.0, 25.0)]), Color(0.80, 0.76, 0.70))
			"sand", "gravel":
				draw_colored_polygon(PackedVector2Array([Vector2(8.0, 35.0), Vector2(18.0, 23.0), Vector2(29.0, 21.0), Vector2(44.0, 35.0)]), Color(0.94, 0.76, 0.42))
				for dx in [16.0, 26.0, 35.0]:
					draw_circle(Vector2(dx, 32.0), 2.2, Color(0.62, 0.44, 0.18))
			_:
				# Pothole / damaged road amber hazard
				draw_line(Vector2(8.0, 28.0), Vector2(17.0, 28.0), Color(0.76, 0.82, 0.90), 3.0, true)
				draw_arc(Vector2(26.0, 28.0), 9.0, 0.0, PI, 12, accent_col, 3.2)
				draw_line(Vector2(35.0, 28.0), Vector2(44.0, 28.0), Color(0.76, 0.82, 0.90), 3.0, true)
				draw_colored_polygon(PackedVector2Array([Vector2(26.0, 10.0), Vector2(33.0, 22.0), Vector2(19.0, 22.0)]), Color(0.98, 0.76, 0.14))
