
extends Control

# =========================
# Settings Tabs
# =========================
@onready var video_button: Button = %VideoButton
@onready var audio_button: Button = %AudioButton
@onready var controls_button: Button = %ControlsButton
@onready var credits_button: Button = %CreditsButton

@onready var video_panel: MarginContainer = %Video
@onready var audio_panel: MarginContainer = %Audio
@onready var controls_panel: MarginContainer = %Controls
@onready var credits_panel: MarginContainer = %Credits

var current_tab_index: int = 0

var tab_buttons: Array[Button] = []
var tab_panels: Array[Control] = []


# =========================
# Video Settings
# =========================
@onready var resolution_slider: HSlider = %ResolutionSlider
@onready var screen_check_button: CheckButton = %ScreenCheckButton
@onready var v_sync_check_button: CheckButton = %VSyncCheckButton
@onready var x_ray_check_button: CheckButton = %XRayCheckButton

@onready var vignette_check_button: CheckButton = %VignetteCheckButton
@onready var blur_slider: HSlider = %BlurSlider
@onready var ssao_check_button: CheckButton = %SSAOCheckButton
@onready var ssil_check_button: CheckButton = %SSILCheckButton
@onready var video_scroll_container: ScrollContainer = %VideoScrollContainer


# =========================
# Audio Settings
# =========================
@onready var master_slider: HSlider = %MasterSlider
@onready var music_slider: HSlider = %MusicSlider
@onready var sfx_slider: HSlider = %SFXSlider


# =========================
# Controls Settings
# =========================
@onready var controls_scroll_container: ScrollContainer = %ControlsScrollContainer
@onready var menu_button: Panel = %Menu
@onready var vibration_check_button: CheckButton = %VibrationCheckButton


# =========================
# Credits Settings
# =========================
@onready var credits_scroll_container: ScrollContainer = %CreditsScrollContainer


# =========================
# Optional Level-Specific Nodes
# =========================
var world_environment: WorldEnvironment = null
var blur_mat: ShaderMaterial = null
var vignette: CanvasItem = null

var return_focus_button: Control = null


# =========================
# Materials
# =========================
var player_mat = preload("uid://d370n55wbpqei")


# =========================
# Input
# =========================
func _input(event: InputEvent) -> void:
	if not is_visible_in_tree():
		return

	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		close_settings()


func _process(_delta: float) -> void:
	if not is_visible_in_tree():
		return

	if Input.is_action_just_pressed("settings_tab_next"):
		_change_tab(1)

	elif Input.is_action_just_pressed("settings_tab_previous"):
		_change_tab(-1)


# =========================
# Open / Close Settings
# =========================
func open_settings(return_button: Control) -> void:
	return_focus_button = return_button

	UIPopTween.pop_in(self)

	_select_tab(0)


func close_settings() -> void:
	UIPopTween.pop_out(self)

	# Don't restore Settings focus if the match results are visible.
	var results_ui = get_tree().get_first_node_in_group("MatchResultsUI")

	if results_ui != null and results_ui.is_visible_in_tree():
		InputManager.set_focus_target(results_ui.return_lobby_button)
		return

	InputManager.set_focus_target(return_focus_button)


# =========================
# Ready
# =========================
func _ready() -> void:
	# Find level-specific nodes, if they exist.
	world_environment = get_tree().get_first_node_in_group(
		"SettingsWorldEnvironment"
	) as WorldEnvironment

	vignette = get_tree().get_first_node_in_group(
		"SettingsVignette"
	) as CanvasItem

	var blur_node := get_tree().get_first_node_in_group(
		"SettingsBlur"
	) as CanvasItem

	if blur_node != null:
		blur_mat = blur_node.material as ShaderMaterial

	SettingsManager.apply_scene_settings()

	# Connect tab buttons.
	video_button.pressed.connect(_on_video_button_pressed)
	audio_button.pressed.connect(_on_audio_button_pressed)
	controls_button.pressed.connect(_on_controls_button_pressed)
	credits_button.pressed.connect(_on_credits_button_pressed)

	# Initialize tab navigation arrays.
	tab_buttons = [
		video_button,
		audio_button,
		controls_button,
		credits_button
	]

	tab_panels = [
		video_panel,
		audio_panel,
		controls_panel,
		credits_panel
	]

	# Connect general video settings.
	screen_check_button.pressed.connect(_on_toggle_window_mode)
	v_sync_check_button.pressed.connect(_on_toggle_vsync)

	x_ray_check_button.button_pressed = SettingsManager.xray_enabled
	x_ray_check_button.pressed.connect(_on_toggle_xray)

	# Match check buttons to current settings.
	screen_check_button.button_pressed = (
		DisplayServer.window_get_mode()
		== DisplayServer.WINDOW_MODE_FULLSCREEN
	)

	v_sync_check_button.button_pressed = (
		DisplayServer.window_get_vsync_mode()
		== DisplayServer.VSYNC_ENABLED
	)

	# 3D render scale.
	resolution_slider.value = get_viewport().scaling_3d_scale
	resolution_slider.value_changed.connect(
		_on_resolution_slider_value_changed
	)

	# Audio settings.
	_setup_audio_slider(master_slider, "Master")
	_setup_audio_slider(music_slider, "Music")
	_setup_audio_slider(sfx_slider, "SFX")

	# Controller vibration setting.
	vibration_check_button.button_pressed = SettingsManager.vibration_enabled
	vibration_check_button.toggled.connect(_on_toggle_vibration)
	
	# Blur setting.
	blur_slider.editable = blur_mat != null

	if blur_mat != null:
		blur_slider.value = SettingsManager.blur_amount
		blur_slider.value_changed.connect(
			_on_blur_slider_value_changed
		)

	# Vignette setting.
	vignette_check_button.disabled = vignette == null

	if vignette != null:
		vignette_check_button.button_pressed = (
			SettingsManager.vignette_enabled
		)
		vignette_check_button.pressed.connect(
			_on_toggle_vignette
		)

	# SSAO and SSIL settings.
	var has_environment := (
		world_environment != null
		and world_environment.environment != null
	)

	ssao_check_button.disabled = not has_environment
	ssil_check_button.disabled = not has_environment

	if has_environment:
		ssao_check_button.button_pressed = SettingsManager.ssao_enabled
		ssil_check_button.button_pressed = SettingsManager.ssil_enabled

		ssao_check_button.pressed.connect(_on_toggle_ssao)
		ssil_check_button.pressed.connect(_on_toggle_ssil)

	# Show the default settings page.
	_show_tab(video_panel)
	
	# Fix controller clipping the last item
	var video_inputs: Array[Control] = [
		resolution_slider, screen_check_button, v_sync_check_button,
		x_ray_check_button, vignette_check_button, blur_slider,
		ssao_check_button, ssil_check_button
	]
	
	for input in video_inputs:
		input.focus_entered.connect(func():
			video_scroll_container.ensure_control_visible(input.get_parent())
		)

	# Keep your unique menu button connection separate
	menu_button.focus_entered.connect(func():
		controls_scroll_container.ensure_control_visible(menu_button)
	)


# =========================
# Tab Navigation
# =========================
func _change_tab(direction: int) -> void:
	var next_index := wrapi(
		current_tab_index + direction,
		0,
		tab_buttons.size()
	)

	_select_tab(next_index)


func _select_tab(index: int) -> void:
	current_tab_index = index

	_show_tab(tab_panels[current_tab_index])
	tab_buttons[current_tab_index].button_pressed = true
	video_scroll_container.scroll_vertical = 0
	controls_scroll_container.scroll_vertical = 0
	credits_scroll_container.scroll_vertical = 0

	InputManager.set_focus_target(
		tab_buttons[current_tab_index]
	)


# =========================
# Settings Tabs
# =========================
func _on_video_button_pressed() -> void:
	_select_tab(0)


func _on_audio_button_pressed() -> void:
	_select_tab(1)


func _on_controls_button_pressed() -> void:
	_select_tab(2)


func _on_credits_button_pressed() -> void:
	_select_tab(3)


func _show_tab(selected_panel: Control) -> void:
	video_panel.hide()
	audio_panel.hide()
	controls_panel.hide()
	credits_panel.hide()

	selected_panel.show()


# =========================
# Render Scale
# =========================
func _on_resolution_slider_value_changed(value: float) -> void:
	get_viewport().scaling_3d_scale = value


# =========================
# Fullscreen
# =========================
func _on_toggle_window_mode() -> void:
	if DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN:
		DisplayServer.window_set_mode(
			DisplayServer.WINDOW_MODE_WINDOWED
		)
	else:
		DisplayServer.window_set_mode(
			DisplayServer.WINDOW_MODE_FULLSCREEN
		)


# =========================
# V-Sync
# =========================
func _on_toggle_vsync() -> void:
	if DisplayServer.window_get_vsync_mode() == DisplayServer.VSYNC_ENABLED:
		DisplayServer.window_set_vsync_mode(
			DisplayServer.VSYNC_DISABLED
		)
	else:
		DisplayServer.window_set_vsync_mode(
			DisplayServer.VSYNC_ENABLED
		)


# =========================
# X-Ray
# =========================
func _on_toggle_xray() -> void:
	SettingsManager.set_xray_enabled(
		x_ray_check_button.button_pressed
	)


# =========================
# Blur
# =========================
func _on_blur_slider_value_changed(value: float) -> void:
	SettingsManager.set_blur_amount(value)


# =========================
# Vignette
# =========================
func _on_toggle_vignette() -> void:
	SettingsManager.set_vignette_enabled(
		vignette_check_button.button_pressed
	)


# =========================
# SSAO
# =========================
func _on_toggle_ssao() -> void:
	SettingsManager.set_ssao_enabled(
		ssao_check_button.button_pressed
	)


# =========================
# SSIL
# =========================
func _on_toggle_ssil() -> void:
	SettingsManager.set_ssil_enabled(
		ssil_check_button.button_pressed
	)


# =========================
# Controller Vibration
# =========================
func _on_toggle_vibration(enabled: bool) -> void:
	SettingsManager.set_vibration_enabled(enabled)

	print("Vibration Enabled: ", enabled)


# =========================
# Audio Slider Setup
# =========================
func _setup_audio_slider(
	slider: HSlider,
	bus_name: String
) -> void:
	var bus_index := AudioServer.get_bus_index(bus_name)

	if bus_index == -1:
		push_warning("Audio bus not found: " + bus_name)
		return

	slider.value = AudioServer.get_bus_volume_linear(bus_index)

	slider.value_changed.connect(
		_on_audio_slider_value_changed.bind(bus_name)
	)


func _on_audio_slider_value_changed(
	value: float,
	bus_name: String
) -> void:
	var bus_index := AudioServer.get_bus_index(bus_name)

	if bus_index == -1:
		return

	AudioServer.set_bus_volume_linear(bus_index, value)
