extends Control

@export var game_manager: GameManagerClass

@onready var back_to_game_button: Button = %BackToGameButton
@onready var settings_button: Button = %SettingsButton
@onready var powerups_button: Button = %PowerupsButton
@onready var leave_game_button: Button = %LeaveGameButton

@onready var settings: Control = %Settings
@onready var powerups: Control = %Powerups


func _ready() -> void:
	back_to_game_button.pressed.connect(_toggle_menu)
	settings_button.pressed.connect(_toggle_settings)
	powerups_button.pressed.connect(_toggle_powerups)
	leave_game_button.pressed.connect(_leave_game)

func _input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
			_toggle_menu()

func _toggle_menu() -> void:
	# Don't open the pause menu after the match ends.
	if not visible:
		var results_ui := get_tree().get_first_node_in_group("MatchResultsUI")

		if results_ui != null and results_ui.is_visible_in_tree():
			return

	if visible:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		InputManager.gameplay_input_enabled = true
		UIPopTween.pop_out(self)
	else:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		InputManager.gameplay_input_enabled = false
		InputManager.set_focus_target(back_to_game_button)
		UIPopTween.pop_in(self)
		UIPopTween.pop_out(settings)
		UIPopTween.pop_out(powerups)

func _toggle_settings() -> void:
	if visible:
		settings.call("open_settings", settings_button)
		UIPopTween.pop_out(self)
		UIPopTween.pop_in(settings)
	else:
		UIPopTween.pop_in(self)
		UIPopTween.pop_out(settings)

func _toggle_powerups() -> void:
	if visible:
		powerups.call("open_settings", powerups_button)
		UIPopTween.pop_out(self)
		UIPopTween.pop_in(powerups)
	else:
		UIPopTween.pop_in(self)
		UIPopTween.pop_out(powerups)

func _leave_game() -> void:
	InputManager.gameplay_input_enabled = true

	game_manager.return_to_lobby()
	AudioManager.stop_level_music()
