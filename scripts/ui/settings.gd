extends Control

# =========================
# Settings Tabs
# =========================
@onready var game_button: Button = %GameButton
@onready var video_button: Button = %VideoButton
@onready var audio_button: Button = %AudioButton
@onready var controls_button: Button = %ControlsButton
@onready var credits_button: Button = %CreditsButton

@onready var game_panel: MarginContainer = %Game
@onready var video_panel: MarginContainer = %Video
@onready var audio_panel: MarginContainer = %Audio
@onready var controls_panel: MarginContainer = %Controls
@onready var credits_panel: MarginContainer = %Credits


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


# =========================
# Audio Settings
# =========================
@onready var master_slider: HSlider = %MasterSlider
@onready var music_slider: HSlider = %MusicSlider
@onready var sfx_slider: HSlider = %SFXSlider


# =========================
# Optional Level-Specific Nodes
# =========================
var world_environment: WorldEnvironment = null
var blur_mat: ShaderMaterial = null
var vignette: CanvasItem = null


# =========================
# Materials
# =========================
var player_mat = preload("uid://d370n55wbpqei")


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
	game_button.pressed.connect(_on_game_button_pressed)
	video_button.pressed.connect(_on_video_button_pressed)
	audio_button.pressed.connect(_on_audio_button_pressed)
	controls_button.pressed.connect(_on_controls_button_pressed)
	credits_button.pressed.connect(_on_credits_button_pressed)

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
	_show_tab(game_panel)


# =========================
# Open / Close Settings
# =========================
func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.is_echo():
		if event.keycode == KEY_I:
			_toggle_settings()


func _toggle_settings() -> void:
	if visible:
		UIPopTween.pop_out(self)
	else:
		UIPopTween.pop_in(self)


# =========================
# Settings Tabs
# =========================
func _on_game_button_pressed() -> void:
	_show_tab(game_panel)


func _on_video_button_pressed() -> void:
	_show_tab(video_panel)


func _on_audio_button_pressed() -> void:
	_show_tab(audio_panel)


func _on_controls_button_pressed() -> void:
	_show_tab(controls_panel)


func _on_credits_button_pressed() -> void:
	_show_tab(credits_panel)


func _show_tab(selected_panel: Control) -> void:
	game_panel.hide()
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
