class_name GameManagerClass
extends Node

@export var match_results_ui: Control

var players: Array[Player] = []
var match_started := false
var match_over := false

func _exit_tree() -> void:
	if Fusion:
		Fusion.unregister_broadcast_receiver(self)

func _ready() -> void:
	Fusion.register_broadcast_receiver(self)

	Fusion.player_left.connect(_on_player_left)

	print("=== FFA GameManager Started ===")

	# Only the Master Client should determine the winner.
	if not Fusion.is_master_client():
		print("GameManager: This client is not the Master Client.")
		return

	print("GameManager: Waiting for all players to spawn...")

	await _wait_for_all_players()

	print("GameManager: All players have spawned.")
	print("FFA Match Started!")

	match_started = true

	check_for_winner()

func _on_player_left(player_id: int, is_inactive: bool) -> void:
	# Only the Master Client determines the winner.
	if not Fusion.is_master_client():
		return

	# If the player is temporarily inactive, don't eliminate them yet.
	if is_inactive:
		return

	print("================================")
	print("PLAYER DISCONNECTED: ", player_id)
	print("================================")

	# Give Fusion a moment to remove/despawn the player's object.
	await get_tree().process_frame

	register_players()
	check_for_winner()

func _wait_for_all_players() -> void:
	while true:
		var expected_player_count := get_expected_player_count()
		var spawned_player_count := get_spawned_player_count()

		print(
			"Waiting for players... Expected: ",
			expected_player_count,
			" | Spawned: ",
			spawned_player_count
		)

		if expected_player_count > 0 and spawned_player_count >= expected_player_count:
			register_players()
			return

		await get_tree().create_timer(0.25).timeout


func get_expected_player_count() -> int:
	var room = Fusion.get_room()

	if room == null:
		return 0

	if room.players == null:
		return 0

	var human_count: int = room.players.size()
	var bot_count: int = room.custom_properties.get("bot_count", 0)

	return human_count + bot_count


func get_spawned_player_count() -> int:
	var player_nodes := get_tree().get_nodes_in_group("Player")

	var count := 0

	for node in player_nodes:
		if node is Player:
			count += 1

	return count


func register_players() -> void:
	players.clear()

	var player_nodes := get_tree().get_nodes_in_group("Player")

	for node in player_nodes:
		if node is Player:
			players.append(node)

	print("================================")
	print("FFA Players Registered: ", players.size())

	for player in players:
		print(" - ", player.name)

	print("================================")


func _process(_delta: float) -> void:
	if not match_started:
		return

	if match_over:
		return

	check_for_winner()

func check_for_winner() -> void:
	var alive_players: Array[Player] = []

	for player in players:
		if not is_instance_valid(player):
			continue

		if not player.is_dead:
			alive_players.append(player)

	# The match is over when exactly one player remains.
	if alive_players.size() == 1:
		declare_winner(alive_players[0])

func declare_winner(winner: Player) -> void:
	if match_over:
		return

	match_over = true

	print("================================")
	print("FFA WINNER: ", winner.network_name)
	print("WINNER ICON: ", winner.network_icon)
	print("PLAYER NODE: ", winner.name)
	print("================================")

	Fusion.rpc(
		show_match_result_rpc,
		winner.network_name,
		winner.network_icon
	)

@rpc("authority", "call_local", "reliable")
func show_match_result_rpc(winner_name: String, winner_icon_index: int) -> void:
	var spectator_ui := get_tree().get_first_node_in_group("SpectatorUI")

	if spectator_ui != null:
		spectator_ui.hide_spectator_ui()

	if match_results_ui == null:
		push_error("GameManager: Match Results UI is not assigned!")
		return

	var local_player := get_local_player()

	if local_player == null:
		push_error("GameManager: Could not find local Player!")
		return

	var did_win := local_player.network_name == winner_name

	match_results_ui.show_result(
		did_win,
		winner_name,
		winner_icon_index
	)

func get_local_player() -> Player:
	var player_nodes := get_tree().get_nodes_in_group("Player")

	for node in player_nodes:
		if node is Player:
			if node.fusion_replicator.has_authority():
				return node

	return null

func return_to_lobby() -> void:
	print("Returning to Lobby...")

	var level = get_parent()

	if level.has_method("despawn_player"):
		await level.despawn_player()
	else:
		push_error("GameManager: Level 1 does not have despawn_player().")
		return

	get_tree().change_scene_to_file(
		"res://scenes/shared/ui/connect_to_server.tscn"
	)
