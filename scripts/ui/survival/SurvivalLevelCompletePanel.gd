class_name SurvivalLevelCompletePanel
extends Control

## SurvivalLevelCompletePanel: wooden "LEVEL COMPLETED" popup shown when the car crosses the
## Survival finish line. Same wooden kit as the rest of the Survival UI: the Survival wood board,
## the finish sign from the finish-line pack as its header, and the Game Over plank buttons
## (WoodenGameOverSkin). Separate from the Game Over panel: the two never share state.

signal restart_pressed
signal menu_pressed

static var BOARD_TEX: Texture2D:
	get: return ModeArt.tex("res://assets/ui/survival_hud/survival_popup_wood_board.webp")
static var SIGN_TEX: Texture2D:
	get: return ModeArt.tex("res://assets/environment/survival/finish_line/finish_sign_complete.webp")
const BOARD_SIZE := Vector2(620.0, 300.0)
const SIGN_WIDTH := 380.0

var title_label: Label
var mode_label: Label
var destination_label: Label
var stats_label: Label
var restart_button: Button
var menu_button: Button
var _board: Control
var _sign: TextureRect
var _tween: Tween

func _init() -> void:
	name = "SurvivalLevelCompletePanel"
	process_mode = Node.PROCESS_MODE_ALWAYS
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_build()

func _build() -> void:
	var dim := ColorRect.new()
	dim.name = "Dim"
	dim.color = Color(0.0, 0.0, 0.0, 0.5)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(dim)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	# Board + sign live in one centred holder so they pop in together.
	_board = Control.new()
	_board.name = "Holder"
	_board.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_board)
	var sign_h: float = SIGN_WIDTH * SIGN_TEX.get_height() / SIGN_TEX.get_width()
	var holder_size := Vector2(BOARD_SIZE.x, BOARD_SIZE.y + sign_h * 0.55)
	_board.anchor_left = 0.5
	_board.anchor_right = 0.5
	_board.anchor_top = 0.5
	_board.anchor_bottom = 0.5
	_board.offset_left = -holder_size.x * 0.5
	_board.offset_right = holder_size.x * 0.5
	_board.offset_top = -holder_size.y * 0.5
	_board.offset_bottom = holder_size.y * 0.5
	_board.pivot_offset = holder_size * 0.5

	var board := TextureRect.new()
	board.name = "WoodBoard"
	board.texture = BOARD_TEX
	board.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	board.stretch_mode = TextureRect.STRETCH_SCALE
	board.mouse_filter = Control.MOUSE_FILTER_STOP
	board.position = Vector2(0.0, holder_size.y - BOARD_SIZE.y)
	board.size = BOARD_SIZE
	_board.add_child(board)

	_sign = TextureRect.new()
	_sign.name = "FinishSign"
	_sign.texture = SIGN_TEX
	_sign.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_sign.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_sign.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_sign.size = Vector2(SIGN_WIDTH, sign_h)
	_sign.position = Vector2((BOARD_SIZE.x - SIGN_WIDTH) * 0.5, 0.0)
	_sign.pivot_offset = _sign.size * 0.5
	_board.add_child(_sign)

	var margin := MarginContainer.new()
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	margin.add_theme_constant_override("margin_left", 34)
	margin.add_theme_constant_override("margin_right", 34)
	margin.add_theme_constant_override("margin_top", int(sign_h * 0.45) + 10)
	margin.add_theme_constant_override("margin_bottom", 24)
	board.add_child(margin)
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var vbox := VBoxContainer.new()
	vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	vbox.add_theme_constant_override("separation", 6)
	margin.add_child(vbox)

	title_label = _make_label("TitleLabel", "LEVEL COMPLETED", 30, WoodenGameOverSkin.YELLOW, 10)
	vbox.add_child(title_label)
	mode_label = _make_label("ModeLabel", "EASY MODE COMPLETED", 20, WoodenGameOverSkin.WHITE, 8)
	vbox.add_child(mode_label)
	destination_label = _make_label("DestinationLabel", "DESTINATION REACHED: 800M", 17, WoodenGameOverSkin.WHITE, 7)
	vbox.add_child(destination_label)
	stats_label = _make_label("StatsLabel", "DISTANCE: 800M   TIME: 0.0S", 17, WoodenGameOverSkin.YELLOW, 7)
	vbox.add_child(stats_label)

	var spacer := Control.new()
	spacer.custom_minimum_size = Vector2(0.0, 6.0)
	spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vbox.add_child(spacer)

	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 24)
	vbox.add_child(row)
	restart_button = _make_button("RestartButton", "RESTART")
	restart_button.pressed.connect(func(): restart_pressed.emit())
	row.add_child(restart_button)
	menu_button = _make_button("MenuButton", "MAIN MENU")
	menu_button.pressed.connect(func(): menu_pressed.emit())
	row.add_child(menu_button)

func _make_label(node_name: String, text: String, font_size: int, color: Color, outline: int) -> Label:
	var lbl := Label.new()
	lbl.name = node_name
	lbl.text = text
	WoodenGameOverSkin.style_label(lbl, font_size, color, outline, HORIZONTAL_ALIGNMENT_CENTER)
	return lbl

func _make_button(node_name: String, text: String) -> Button:
	var btn := Button.new()
	btn.name = node_name
	btn.text = text
	btn.custom_minimum_size = Vector2(200.0, 58.0)
	btn.focus_mode = Control.FOCUS_NONE
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	WoodenGameOverSkin.style_button(btn, 0.45, 17)
	return btn

## Fills in the run result and pops the panel in.
func show_result(difficulty_name: String, destination_m: float, distance_m: float, time_s: float) -> void:
	mode_label.text = "%s MODE COMPLETED" % difficulty_name.to_upper()
	destination_label.text = "DESTINATION REACHED: %dM" % int(destination_m)
	stats_label.text = "DISTANCE: %dM   TIME: %.1fS" % [int(distance_m), time_s]
	visible = true
	if _tween:
		_tween.kill()
	_board.scale = Vector2(0.6, 0.6)
	_board.modulate.a = 0.0
	_tween = create_tween().set_parallel(true)
	_tween.tween_property(_board, "scale", Vector2.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_tween.tween_property(_board, "modulate:a", 1.0, 0.2)

func hide_panel() -> void:
	if _tween:
		_tween.kill()
		_tween = null
	visible = false

## Art that ModeArt loads in the background before the mode opens.
static func mode_art() -> Array:
	return [BOARD_TEX, SIGN_TEX]
