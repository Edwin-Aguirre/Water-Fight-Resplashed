extends Node3D

@export var target: CharacterBody3D
@export var follow_speed: float = 6.0
@export var look_ahead_distance: float = 2.5
@export var look_ahead_smoothing: float = 5.0

var look_ahead_offset: Vector3 = Vector3.ZERO


func _process(delta: float) -> void:
	# =====================================================
	# Spectator Mode
	# =====================================================
	if _is_local_player_dead():
		# If the current target died, automatically
		# switch to another living player.
		if target == null or (target is Player and target.is_dead):
			_find_alive_player()
			if target == null:
				return
	# =====================================================
	# Normal Camera
	# =====================================================
	else:
		# While the local player is alive, the camera
		# continues following its normal Inspector target.
		if target == null:
			return
	# =====================================================
	# Camera Follow
	# =====================================================
	var vel := target.velocity
	# Direction player is moving.
	var dir := vel
	dir.y = 0
	if dir.length() > 0.1:
		dir = dir.normalized()
	var target_offset := dir * look_ahead_distance
	# Smooth the look ahead.
	look_ahead_offset = look_ahead_offset.lerp(
		target_offset,
		delta * look_ahead_smoothing
	)
	# Final camera position.
	var desired_position := target.global_position + look_ahead_offset
	global_position = global_position.lerp(
		desired_position,
		delta * follow_speed
	)

# =========================================================
# Find Living Player
# =========================================================
func _find_alive_player() -> void:
	var player_nodes := get_tree().get_nodes_in_group("Player")
	for node in player_nodes:
		if not node is Player:
			continue
		var player := node as Player
		if player.is_dead:
			continue
		_set_target(player)
		print("Camera target changed to: ", player.name)
		return
	# No alive players remain.
	target = null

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

# =========================================================
# Local Player Death Check
# =========================================================
func _is_local_player_dead() -> bool:
	var local_player := get_parent()
	if local_player is Player:
		return local_player.is_dead
	return false
