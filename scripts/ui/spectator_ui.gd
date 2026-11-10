class_name SpectatorUI
extends Control

@onready var left_button: Button = %LeftButton
@onready var spectating_label: Label = %SpectatingLabel
@onready var right_button: Button = %RightButton

var match_over: bool = false


func _ready() -> void:
	left_button.pressed.connect(_on_left_pressed)
	right_button.pressed.connect(_on_right_pressed)
	visible = false


func _input(event: InputEvent) -> void:
	if not is_visible_in_tree() or match_over:
		return

	if not event is InputEventJoypadButton:
		return

	if not event.pressed:
		return

	match event.button_index:
		JOY_BUTTON_LEFT_SHOULDER:
			_on_left_pressed()
			get_viewport().set_input_as_handled()

		JOY_BUTTON_RIGHT_SHOULDER:
			_on_right_pressed()
			get_viewport().set_input_as_handled()


func hide_spectator_ui() -> void:
	match_over = true
	visible = false


func update_target(player: Player) -> void:
	if player == null:
		return
	if match_over:
		return

	visible = true
	spectating_label.text = player.network_name


func _on_left_pressed() -> void:
	var camera := _get_camera()
	if camera == null:
		return

	camera.spectate_previous()


func _on_right_pressed() -> void:
	var camera := _get_camera()
	if camera == null:
		return

	camera.spectate_next()


func _get_camera() -> Node:
	var cameras := get_tree().get_nodes_in_group("Player")

	for node in cameras:
		if not node is Player:
			continue

		var player := node as Player

		if not player.fusion_replicator.has_authority():
			continue

		var camera_pivot := player.get_node_or_null("CameraPivot")

		if camera_pivot != null and camera_pivot.has_method("spectate_next"):
			return camera_pivot

	return null
