extends Node3D

const CONNECT_TO_SERVER = preload("uid://cbyxomfxy25gc")

@onready var play_game_button: Button = %PlayGameButton
@onready var settings_button: Button = %SettingsButton
@onready var quit_game_button: Button = %QuitGameButton
@onready var settings: Control = $CanvasLayer/Settings

func _ready() -> void:
	LoadingScreen.hide_loading_screen()
	InputManager.set_focus_target(play_game_button)
	play_game_button.pressed.connect(_on_play_game_button_pressed)
	settings_button.pressed.connect(_on_settings_button_pressed)
	quit_game_button.pressed.connect(_on_quit_game_button_pressed)
	AudioManager.play_music(AudioManager.LOBBY)

func _on_play_game_button_pressed() -> void:
	LoadingScreen.show_loading_screen()
	await get_tree().create_timer(1.5).timeout
	get_tree().change_scene_to_packed(CONNECT_TO_SERVER)

func _on_settings_button_pressed() -> void:
	settings.call("open_settings", settings_button)
	UIPopTween.pop_in(settings)

func _on_quit_game_button_pressed() -> void:
	get_tree().quit()
	InputManager.stop_controller_vibration()
