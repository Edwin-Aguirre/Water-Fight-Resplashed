class_name MatchResultsUI
extends Control

@export var game_manager: GameManagerClass

@onready var result_label: Label = %ResultLabel
@onready var winner_label: Label = %WinnerLabel
@onready var winner_icon: TextureRect = %WinnerIcon
@onready var return_lobby_button: Button = %ReturnLobbyButton

func _ready() -> void:
	return_lobby_button.pressed.connect(_on_return_lobby_pressed)
	hide()

func show_result( did_win: bool, winner_name: String, winner_icon_index: int) -> void:
	if did_win:
		result_label.text = "YOU WIN!"
	else:
		result_label.text = "YOU LOSE!"

	winner_label.text = winner_name + " Wins!"

	if winner_icon_index >= 0 and winner_icon_index < PlayerData.player_options.size():
		winner_icon.texture = PlayerData.player_options[winner_icon_index]["icon"]

	show()

	scale = Vector2.ZERO

	var tween := create_tween()

	tween.tween_property(
		self,
		"scale",
		Vector2.ONE,
		0.4
	).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

func _on_return_lobby_pressed() -> void:
	if game_manager == null:
		push_error("MatchResultsUI: GameManager is not assigned!")
		return

	game_manager.return_to_lobby()
