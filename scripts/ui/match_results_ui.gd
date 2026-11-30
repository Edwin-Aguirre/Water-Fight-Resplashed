class_name MatchResultsUI
extends Control

@export var game_manager: GameManagerClass

@onready var result_label: Label = %ResultLabel
@onready var winner_label: Label = %WinnerLabel
@onready var winner_icon: TextureRect = %WinnerIcon
@onready var return_lobby_button: Button = %ReturnLobbyButton


@onready var preview_character: Node3D = %PlayerCharacter
@onready var animation_player: AnimationPlayer = preview_character.get_node("AnimationPlayer")
@onready var preview_hat: MeshInstance3D = preview_character.get_node("Head/Hat")
@onready var preview_backpack: MeshInstance3D = preview_character.get_node("Body/Backpack")

func _ready() -> void:
	return_lobby_button.pressed.connect(_on_return_lobby_pressed)
	hide()


func show_result(
	did_win: bool,
	winner_name: String,
	winner_icon_index: int,
	is_team_match: bool = false,
	local_player_icon_index: int = -1
) -> void:
	if did_win:
		result_label.text = "YOU WIN!"
		animation_player.play("win")
	else:
		result_label.text = "YOU LOSE!"
		animation_player.play("lose")

	if is_team_match:
		winner_label.text = _get_team_name(winner_icon_index) + " Wins!"
	else:
		winner_label.text = winner_name + " Wins!"

	# Display the local player's appearance, not the winner's.
	if local_player_icon_index >= 0:
		_update_winner_preview(local_player_icon_index)
	else:
		_update_winner_preview(winner_icon_index)

	UIPopTween.pop_in(self)
	_focus_return_lobby_button.call_deferred()
	if InputManager.current_device == InputManager.InputDevice.KEYBOARD_MOUSE:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _focus_return_lobby_button() -> void:
	await get_tree().process_frame

	if not is_visible_in_tree():
		return

	if return_lobby_button.disabled:
		return

	InputManager.set_focus_target(return_lobby_button)
	return_lobby_button.grab_focus()


func _update_winner_preview(icon_index: int) -> void:
	if icon_index < 0 or icon_index >= PlayerData.player_options.size():
		push_warning("MatchResultsUI: Invalid winner icon index.")
		return

	# Match the winner's selected hat and backpack.
	preview_hat.current_frame = icon_index
	preview_backpack.current_frame = icon_index

func _get_team_name(team_index: int) -> String:
	match team_index:
		0:
			return "Team Red"
		1:
			return "Team Orange"
		2:
			return "Team Yellow"
		3:
			return "Team Green"
		4:
			return "Team Blue"
		5:
			return "Team Purple"
		6:
			return "Team Pink"
		7:
			return "Team Cyan"
		8:
			return "Team Black"
		9:
			return "Team Gray"

	return "Team"


func _on_return_lobby_pressed() -> void:
	if game_manager == null:
		push_error("MatchResultsUI: GameManager is not assigned!")
		return

	game_manager.return_to_lobby()
	AudioManager.stop_level_music()
