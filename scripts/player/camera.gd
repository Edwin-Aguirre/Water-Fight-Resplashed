extends Node3D

@export var target: CharacterBody3D
@export var follow_speed: float = 6.0
@export var look_ahead_distance: float = 2.5
@export var look_ahead_smoothing: float = 5.0

var look_ahead_offset: Vector3 = Vector3.ZERO


func _process(delta: float) -> void:
	if target == null:
		return

	var vel := target.velocity

	var dir := vel
	dir.y = 0

	if dir.length() > 0.1:
		dir = dir.normalized()

	var target_offset := dir * look_ahead_distance

	look_ahead_offset = look_ahead_offset.lerp(
		target_offset,
		delta * look_ahead_smoothing
	)

	var desired_position := target.global_position + look_ahead_offset

	global_position = global_position.lerp(
		desired_position,
		delta * follow_speed
	)


# =========================================================
# Start Spectating
# =========================================================
func start_spectating() -> void:
	var alive_players := _get_alive_players()

	if alive_players.is_empty():
		return

	_set_target(alive_players[0])

	print("Spectator mode started. Camera target: ", alive_players[0].name)


# =========================================================
# Get Living Players
# =========================================================
func _get_alive_players() -> Array[Player]:
	var alive_players: Array[Player] = []

	var player_nodes := get_tree().get_nodes_in_group("Player")

	for node in player_nodes:
		if not node is Player:
			continue

		var player := node as Player

		if not is_instance_valid(player):
			continue

		if player.is_dead:
			continue

		alive_players.append(player)

	return alive_players


# =========================================================
# Set Target
# =========================================================
func _set_target(new_target: Player) -> void:
	if new_target == null:
		return

	target = new_target
	look_ahead_offset = Vector3.ZERO

	_update_spectator_ui()


# =========================================================
# Spectate Next
# =========================================================
func spectate_next() -> void:
	var alive_players := _get_alive_players()

	if alive_players.is_empty():
		return

	var current_player := target as Player

	if current_player == null:
		_set_target(alive_players[0])
		return

	var current_index := alive_players.find(current_player)

	if current_index == -1:
		_set_target(alive_players[0])
		return

	var next_index := (current_index + 1) % alive_players.size()

	_set_target(alive_players[next_index])

	print("Spectating next: ", alive_players[next_index].name)


# =========================================================
# Spectate Previous
# =========================================================
func spectate_previous() -> void:
	var alive_players := _get_alive_players()

	if alive_players.is_empty():
		return

	var current_player := target as Player

	if current_player == null:
		_set_target(alive_players[0])
		return

	var current_index := alive_players.find(current_player)

	if current_index == -1:
		_set_target(alive_players[0])
		return

	var previous_index := current_index - 1

	if previous_index < 0:
		previous_index = alive_players.size() - 1

	_set_target(alive_players[previous_index])

	print("Spectating previous: ", alive_players[previous_index].name)


# =========================================================
# Spectator UI
# =========================================================
func _update_spectator_ui() -> void:
	var local_player := get_parent()

	if not local_player is Player:
		return

	if not local_player.fusion_replicator.has_authority():
		return

	var spectator_ui := get_tree().get_first_node_in_group("SpectatorUI")

	if spectator_ui == null:
		return

	if target is Player:
		spectator_ui.update_target(target as Player)

func stop_spectating() -> void:
	var local_player := get_parent()

	if not local_player is Player:
		return

	target = local_player
	look_ahead_offset = Vector3.ZERO

	var spectator_ui := get_tree().get_first_node_in_group("SpectatorUI")

	if spectator_ui != null:
		spectator_ui.hide()
