class_name SettingsMenuController
extends Control

## SettingsMenuController: Handles volume sliders for Music & SFX,
## updating AudioServer buses and persisting values in SaveManager.

const SaveManager = preload("res://scripts/core/SaveManager.gd")
const MobileSupport = preload("res://scripts/core/MobileSupport.gd")
const MobileLayout = preload("res://scripts/ui/MobileLayout.gd")

signal close_requested

## Lets the main menu underneath know Settings is open, so Back only closes Settings.
const OPEN_GROUP := &"settings_menu_open"

@onready var music_slider: HSlider = %MusicSlider
@onready var sfx_slider: HSlider = %SFXSlider
@onready var close_button: Button = %CloseButton
@onready var music_value_label: Label = get_node_or_null("%MusicValueLabel")
@onready var sfx_value_label: Label = get_node_or_null("%SFXValueLabel")
@onready var haptics_toggle: CheckButton = get_node_or_null("%HapticsCheckButton")
@onready var quality_option: OptionButton = get_node_or_null("%QualityOptionButton")
@onready var privacy_options_button: Button = get_node_or_null("%PrivacyOptionsButton")

var _dragging_slider: bool = false

func _ready() -> void:
	add_to_group(OPEN_GROUP)
	if MobileSupport.is_mobile():
		_apply_mobile_layout()
	_init_sliders()
	for slider: HSlider in [music_slider, sfx_slider]:
		if is_instance_valid(slider):
			slider.drag_started.connect(_on_slider_drag_started)
			slider.drag_ended.connect(_on_slider_drag_ended)
	_init_haptics_toggle()
	_init_quality_option()
	_init_privacy_options()
	if is_instance_valid(close_button):
		close_button.pressed.connect(_on_close_pressed)

## Phones: controls tall enough for a finger, and a clearer font for the values.
func _apply_mobile_layout() -> void:
	($Center/Panel as Control).custom_minimum_size.x = 640.0
	($Center/Panel/Margin/VBox as VBoxContainer).add_theme_constant_override("separation", 10)
	var font := close_button.get_theme_font("font")
	for c: Control in [music_value_label, sfx_value_label, haptics_toggle]:
		if is_instance_valid(c):
			c.add_theme_font_override("font", font)
			c.add_theme_font_size_override("font_size", 20)
	for slider: HSlider in [music_slider, sfx_slider]:
		slider.custom_minimum_size.y = 72.0
	if is_instance_valid(haptics_toggle):
		haptics_toggle.custom_minimum_size = Vector2(130.0, MobileLayout.TOUCH_MIN)
	if is_instance_valid(quality_option):
		quality_option.add_theme_font_override("font", font)
		quality_option.add_theme_font_size_override("font_size", 20)
		quality_option.custom_minimum_size = Vector2(150.0, MobileLayout.TOUCH_MIN)
	if is_instance_valid(privacy_options_button):
		privacy_options_button.custom_minimum_size.y = MobileLayout.TOUCH_MIN
		privacy_options_button.add_theme_font_size_override("font_size", 18)
	close_button.custom_minimum_size = Vector2(240.0, MobileLayout.TOUCH_MIN)
	close_button.add_theme_font_size_override("font_size", 24)

func _init_sliders() -> void:
	var music_vol := SaveManager.get_music_volume()
	var sfx_vol := SaveManager.get_sound_volume()

	if is_instance_valid(music_slider):
		music_slider.min_value = 0.0
		music_slider.max_value = 1.0
		music_slider.step = 0.01
		music_slider.value = music_vol
		if not music_slider.value_changed.is_connected(_on_music_value_changed):
			music_slider.value_changed.connect(_on_music_value_changed)
		_update_music_label(music_vol)

	if is_instance_valid(sfx_slider):
		sfx_slider.min_value = 0.0
		sfx_slider.max_value = 1.0
		sfx_slider.step = 0.01
		sfx_slider.value = sfx_vol
		if not sfx_slider.value_changed.is_connected(_on_sfx_value_changed):
			sfx_slider.value_changed.connect(_on_sfx_value_changed)
		_update_sfx_label(sfx_vol)

## While a slider is dragged the sound changes live, but the save file is written once, on release.
func _on_slider_drag_started() -> void:
	_dragging_slider = true

func _on_slider_drag_ended(_changed: bool) -> void:
	_save_dragged_volume()

func _save_dragged_volume() -> void:
	if not _dragging_slider:
		return
	_dragging_slider = false
	if not is_equal_approx(SaveManager.get_music_volume(), music_slider.value):
		SaveManager.set_music_volume(music_slider.value)
	if not is_equal_approx(SaveManager.get_sound_volume(), sfx_slider.value):
		SaveManager.set_sound_volume(sfx_slider.value)

func _exit_tree() -> void:
	_save_dragged_volume()

func _on_music_value_changed(val: float) -> void:
	apply_music_volume(val)
	if not _dragging_slider:
		SaveManager.set_music_volume(val)
	_update_music_label(val)

func _on_sfx_value_changed(val: float) -> void:
	apply_sound_volume(val)
	if not _dragging_slider:
		SaveManager.set_sound_volume(val)
	_update_sfx_label(val)

func _init_haptics_toggle() -> void:
	var enabled := SaveManager.get_haptics_enabled()
	if is_instance_valid(haptics_toggle):
		haptics_toggle.button_pressed = enabled
		_update_haptics_label(enabled)
		if not haptics_toggle.toggled.is_connected(_on_haptics_toggled):
			haptics_toggle.toggled.connect(_on_haptics_toggled)

func _on_haptics_toggled(toggled_on: bool) -> void:
	SaveManager.set_haptics_enabled(toggled_on)
	_update_haptics_label(toggled_on)

func _update_haptics_label(enabled: bool) -> void:
	if is_instance_valid(haptics_toggle):
		haptics_toggle.text = "ON" if enabled else "OFF"

func _init_quality_option() -> void:
	if not is_instance_valid(quality_option):
		return
	quality_option.clear()
	quality_option.add_item("AUTO", 0)
	quality_option.add_item("LOW", 1)
	quality_option.add_item("HIGH", 2)
	quality_option.selected = SaveManager.get_quality_mode()
	if not quality_option.item_selected.is_connected(_on_quality_selected):
		quality_option.item_selected.connect(_on_quality_selected)

func _on_quality_selected(idx: int) -> void:
	var qm := get_node_or_null("/root/QualityManager")
	if qm != null and qm.has_method("set_mode"):
		qm.set_mode(idx)
	else:
		SaveManager.set_quality_mode(idx)

func _init_privacy_options() -> void:
	if not is_instance_valid(privacy_options_button):
		return
	var ad_svc := get_node_or_null("/root/AdMobService")
	var required: bool = ad_svc != null and ad_svc.has_method("is_privacy_options_required") and ad_svc.is_privacy_options_required()
	privacy_options_button.visible = required
	if not privacy_options_button.pressed.is_connected(_on_privacy_options_pressed):
		privacy_options_button.pressed.connect(_on_privacy_options_pressed)
	if ad_svc != null and ad_svc.has_signal("consent_updated") and not ad_svc.consent_updated.is_connected(_on_consent_updated):
		ad_svc.consent_updated.connect(_on_consent_updated)

func _on_consent_updated(_can_req: bool, privacy_req: bool) -> void:
	if is_instance_valid(privacy_options_button):
		privacy_options_button.visible = privacy_req

func _on_privacy_options_pressed() -> void:
	var ad_svc := get_node_or_null("/root/AdMobService")
	if ad_svc != null and ad_svc.has_method("show_privacy_options_form"):
		ad_svc.show_privacy_options_form()

func _update_music_label(val: float) -> void:
	if is_instance_valid(music_value_label):
		music_value_label.text = str(roundi(val * 100.0)) + "%"

func _update_sfx_label(val: float) -> void:
	if is_instance_valid(sfx_value_label):
		sfx_value_label.text = str(roundi(val * 100.0)) + "%"

func _notification(what: int) -> void:
	if MobileSupport.is_going_to_background(what) and is_node_ready():
		_save_dragged_volume()
	if what == NOTIFICATION_WM_GO_BACK_REQUEST and is_inside_tree():
		_on_close_pressed.call_deferred()

func _on_close_pressed() -> void:
	close_requested.emit()

static func apply_music_volume(val: float) -> void:
	var db: float = linear_to_db(val) if val > 0.0001 else -80.0
	var music_bus := AudioServer.get_bus_index("Music")
	if music_bus >= 0:
		AudioServer.set_bus_volume_db(music_bus, db)
	var amb_bus := AudioServer.get_bus_index("Ambience")
	if amb_bus >= 0:
		AudioServer.set_bus_volume_db(amb_bus, db)

static func apply_sound_volume(val: float) -> void:
	var db: float = linear_to_db(val) if val > 0.0001 else -80.0
	var sfx_bus := AudioServer.get_bus_index("SFX")
	if sfx_bus >= 0:
		AudioServer.set_bus_volume_db(sfx_bus, db)
	var ui_bus := AudioServer.get_bus_index("UI")
	if ui_bus >= 0:
		AudioServer.set_bus_volume_db(ui_bus, db)
