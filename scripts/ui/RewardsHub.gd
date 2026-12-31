class_name RewardsHub
extends CanvasLayer

## RewardsHub: Shared optional rewarded-ad overlay matching Hill Climb V2's wooden/gold style.
## Never displays a banner inside. Keeps the game paused when opened from the Pause Menu.
## All claims route through /root/AdMobService with persistent claim-ID deduplication.

signal closed

const SaveManager = preload("res://scripts/core/SaveManager.gd")
const AdConfig = preload("res://scripts/core/AdConfig.gd")
const FONT_TITLE: FontFile = preload("res://assets/garage/05_ui/fonts/Kenney_Future.ttf")
const FONT_BODY: FontFile = preload("res://assets/fonts/Boxy-Bold.ttf")

var _status_label: Label = null
var _hub_btn: Button = null
var _context_container: VBoxContainer = null
var _busy: bool = false
var _prev_banner_placement: String = ""

func _init() -> void:
	name = "RewardsHub"
	layer = 95
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false

func _ready() -> void:
	_build_ui()

func _build_ui() -> void:
	var dim := ColorRect.new()
	dim.color = Color(0.0, 0.0, 0.0, 0.62)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(dim)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(520.0, 0.0)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.33, 0.18, 0.08, 0.98)
	sb.border_width_left = 4
	sb.border_width_top = 4
	sb.border_width_right = 4
	sb.border_width_bottom = 4
	sb.border_color = Color(0.95, 0.7, 0.25, 1.0)
	sb.set_corner_radius_all(16)
	sb.shadow_color = Color(0, 0, 0, 0.5)
	sb.shadow_size = 14
	panel.add_theme_stylebox_override("panel", sb)
	center.add_child(panel)

	var margin := MarginContainer.new()
	for side in ["margin_left", "margin_right"]:
		margin.add_theme_constant_override(side, 28)
	for side in ["margin_top", "margin_bottom"]:
		margin.add_theme_constant_override(side, 24)
	panel.add_child(margin)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 14)
	margin.add_child(vbox)

	var title := Label.new()
	title.text = "REWARDS"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_override("font", FONT_TITLE)
	title.add_theme_font_size_override("font_size", 28)
	title.add_theme_color_override("font_color", Color(1.0, 0.88, 0.45))
	title.add_theme_color_override("font_outline_color", Color(0.15, 0.07, 0.02))
	title.add_theme_constant_override("outline_size", 6)
	vbox.add_child(title)

	var subtitle := Label.new()
	subtitle.text = "Optional ads — rewards granted only after watching."
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	subtitle.add_theme_font_override("font", FONT_BODY)
	subtitle.add_theme_font_size_override("font_size", 13)
	subtitle.add_theme_color_override("font_color", Color(0.95, 0.88, 0.75))
	vbox.add_child(subtitle)

	_hub_btn = _make_gold_button("")
	_hub_btn.pressed.connect(_on_hub_coins_pressed)
	vbox.add_child(_hub_btn)

	_context_container = VBoxContainer.new()
	_context_container.add_theme_constant_override("separation", 10)
	vbox.add_child(_context_container)

	_status_label = Label.new()
	_status_label.text = ""
	_status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_status_label.add_theme_font_override("font", FONT_BODY)
	_status_label.add_theme_font_size_override("font_size", 14)
	_status_label.add_theme_color_override("font_color", Color(0.98, 0.84, 0.48))
	vbox.add_child(_status_label)

	var close_btn := _make_gold_button("CLOSE")
	close_btn.custom_minimum_size = Vector2(180.0, 48.0)
	close_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	close_btn.pressed.connect(close_hub)
	vbox.add_child(close_btn)

func _make_gold_button(text_val: String) -> Button:
	var btn := Button.new()
	btn.text = text_val
	btn.custom_minimum_size = Vector2(0.0, 52.0)
	btn.add_theme_font_override("font", FONT_TITLE)
	btn.add_theme_font_size_override("font_size", 15)
	btn.add_theme_color_override("font_color", Color(1.0, 0.96, 0.85))
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.5, 0.29, 0.12, 1.0)
	sb.border_width_left = 3
	sb.border_width_top = 3
	sb.border_width_right = 3
	sb.border_width_bottom = 3
	sb.border_color = Color(0.95, 0.7, 0.25, 1.0)
	sb.set_corner_radius_all(10)
	btn.add_theme_stylebox_override("normal", sb)
	var hover := sb.duplicate() as StyleBoxFlat
	hover.bg_color = Color(0.66, 0.39, 0.16, 1.0)
	btn.add_theme_stylebox_override("hover", hover)
	var pressed := sb.duplicate() as StyleBoxFlat
	pressed.bg_color = Color(0.36, 0.2, 0.08, 1.0)
	btn.add_theme_stylebox_override("pressed", pressed)
	return btn

func open_hub() -> void:
	var ad_svc := get_node_or_null("/root/AdMobService")
	if ad_svc != null:
		_prev_banner_placement = str(ad_svc.get_active_banner_placement())
		ad_svc.hide_banner()
	else:
		_prev_banner_placement = ""
	visible = true
	refresh()

func close_hub() -> void:
	if _busy:
		return
	visible = false
	var ad_svc := get_node_or_null("/root/AdMobService")
	if ad_svc != null and not _prev_banner_placement.is_empty():
		ad_svc.show_banner(_prev_banner_placement)
	_prev_banner_placement = ""
	closed.emit()

func refresh() -> void:
	if not is_instance_valid(_hub_btn):
		return
	var ad_svc := get_node_or_null("/root/AdMobService")
	var ready: bool = ad_svc != null and ad_svc.is_rewarded_ready()
	var remaining := SaveManager.get_hub_claims_remaining(AdConfig.HUB_DAILY_LIMIT)
	_hub_btn.text = "WATCH AD — +%d COINS (%d/%d LEFT TODAY)" % [AdConfig.HUB_COIN_REWARD, remaining, AdConfig.HUB_DAILY_LIMIT]
	_hub_btn.disabled = _busy or remaining <= 0 or not ready

	if remaining <= 0:
		_status_label.text = "Daily coin reward limit reached. Come back tomorrow!"
	elif not ready:
		_status_label.text = "Ad unavailable right now (offline or loading)."
	else:
		_status_label.text = "Ad ready — tap an offer to watch."

	# Contextual mode offers (only shown when genuinely eligible & unclaimed).
	for c in _context_container.get_children():
		c.queue_free()
	if ad_svc == null or ad_svc.active_context.is_empty():
		return
	var ctx: Dictionary = ad_svc.active_context
	var claim_id := str(ctx.get("claim_id", ""))
	if claim_id.is_empty() or SaveManager.is_reward_claimed(claim_id):
		return
	var label_txt := str(ctx.get("label", ""))
	var reward_type := str(ctx.get("reward_type", ""))
	var bonus_coins := int(ctx.get("bonus_coins", 0))
	var on_claimed: Callable = ctx.get("on_claimed", Callable())
	if label_txt.is_empty() or reward_type.is_empty():
		return
	var ctx_btn := _make_gold_button(label_txt)
	ctx_btn.disabled = _busy or not ready
	ctx_btn.pressed.connect(func() -> void:
		_on_context_offer_pressed(claim_id, reward_type, bonus_coins, on_claimed)
	)
	_context_container.add_child(ctx_btn)

func _on_hub_coins_pressed() -> void:
	if _busy:
		return
	var ad_svc := get_node_or_null("/root/AdMobService")
	if ad_svc == null:
		_status_label.text = "Ad service unavailable."
		return
	_busy = true
	_status_label.text = "Loading ad..."
	refresh()
	ad_svc.claim_hub_coins(func(res: Dictionary) -> void:
		_busy = false
		if bool(res.get("success", false)):
			_status_label.text = "Reward earned! +%d Coins added." % int(res.get("coins_granted", AdConfig.HUB_COIN_REWARD))
		else:
			_status_label.text = _reason_message(str(res.get("reason", "")))
		refresh()
	)

func _on_context_offer_pressed(claim_id: String, reward_type: String, bonus_coins: int, on_claimed: Callable) -> void:
	if _busy:
		return
	var ad_svc := get_node_or_null("/root/AdMobService")
	if ad_svc == null:
		return
	_busy = true
	_status_label.text = "Loading ad..."
	refresh()
	ad_svc.request_rewarded_ad(claim_id, reward_type, func(res: Dictionary) -> void:
		_busy = false
		if bool(res.get("success", false)):
			if bonus_coins > 0:
				SaveManager.add_coins(bonus_coins)
			if on_claimed.is_valid():
				on_claimed.call(res)
			_status_label.text = "Reward earned!"
		else:
			_status_label.text = _reason_message(str(res.get("reason", "")))
		refresh()
	)

func _reason_message(reason: String) -> String:
	match reason:
		"dismissed_without_reward":
			return "Ad closed early — no reward granted."
		"already_claimed":
			return "Reward already claimed."
		"daily_limit_reached":
			return "Daily limit reached."
		"not_loaded", "ads_unavailable":
			return "Ad unavailable — try again later."
		_:
			return "Ad failed — no reward granted."

func _unhandled_input(event: InputEvent) -> void:
	if visible and event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		close_hub()
