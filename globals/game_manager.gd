class_name GameManagerClass
extends Node

@export var match_results_ui: Control

var players: Array[Player] = []
var match_started := false
var match_over := false

var ctf_points_to_win: int = 3

var ctf_team_scores: Dictionary = {}


func _exit_tree() -> void:
	if Fusion:
		Fusion.unregister_broadcast_receiver(self)


func _ready() -> void:
	add_to_group("GameManager")

	Fusion.register_broadcast_receiver(self)
	Fusion.player_left.connect(_on_player_left)

	# CLIENTS: Wait only for their own player to spawn.
	if not Fusion.is_master_client():
		await _wait_for_local_player()

		LoadingScreen.hide_loading_screen()

		return

	# HOST: Wait for everyone to spawn.
	await _wait_for_all_players()

	LoadingScreen.hide_loading_screen()

	match_started = true

	check_for_winner()


func _wait_for_local_player() -> void:
	while true:
		var local_player := get_local_player()

		if local_player != null:
			return

		await get_tree().process_frame


func _on_player_left(_player_id: int, is_inactive: bool) -> void:
	if not Fusion.is_master_client():
		return
	
	if is_inactive:
		return
	
	await get_tree().process_frame
	
	register_players()
	check_for_winner()


func _wait_for_all_players() -> void:
	while true:
		var expected_player_count := get_expected_player_count()
		var spawned_player_count := get_spawned_player_count()
		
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

func get_game_mode() -> int:
	var room = Fusion.get_room()
	
	if room == null:
		return 0
	
	return room.custom_properties.get("game_mode", 0)


func check_for_winner() -> void:
	if match_over:
		return
	
	var game_mode := get_game_mode()
	
	if game_mode == 0:
		check_ffa_winner()
	elif game_mode == 1:
		check_team_deathmatch_winner()


func check_ffa_winner() -> void:
	var alive_players: Array[Player] = []
	
	for player in players:
		if not is_instance_valid(player):
			continue
		
		if not player.is_dead:
			alive_players.append(player)
	
	if alive_players.size() == 1:
		declare_ffa_winner(alive_players[0])


func declare_ffa_winner(winner: Player) -> void:
	if match_over:
		return
	
	match_over = true
	
	Fusion.rpc(
		show_match_result_rpc,
		winner.network_name,
		winner.network_icon,
		false
	)


func check_team_deathmatch_winner() -> void:
	var alive_teams: Array[int] = []
	var alive_players: Array[Player] = []
	
	for player in players:
		if not is_instance_valid(player):
			continue
		
		if player.is_dead:
			continue
		
		alive_players.append(player)
		
		var team_id := player.network_icon
		
		if not alive_teams.has(team_id):
			alive_teams.append(team_id)
	
	# One team remains.
	if alive_teams.size() == 1:
		var winning_team := alive_teams[0]
		
		var winning_player: Player = null
		
		for player in alive_players:
			if player.network_icon == winning_team:
				winning_player = player
				break
		
		if winning_player != null:
			declare_team_winner(winning_player, winning_team)


func declare_team_winner(winner: Player, winning_team: int) -> void:
	if match_over:
		return
	
	match_over = true
	
	Fusion.rpc(
		show_match_result_rpc,
		winner.network_name,
		winning_team,
		true
	)


# ============================================================
# CAPTURE THE FLAG
# ============================================================
func declare_ctf_score(scoring_team: int, scoring_player_name: String) -> void:
	if match_over:
		return

	if not ctf_team_scores.has(scoring_team):
		ctf_team_scores[scoring_team] = 0

	ctf_team_scores[scoring_team] += 1

	var current_score: int = ctf_team_scores[scoring_team]

	# Send the scoring team and its new score.
	Fusion.rpc(
		update_ctf_score_rpc,
		scoring_team,
		current_score
	)

	if current_score >= ctf_points_to_win:
		declare_ctf_winner(
			scoring_team,
			scoring_player_name
		)


@rpc("authority", "call_local", "reliable")
func update_ctf_score_rpc(
	scoring_team: int,
	new_score: int
) -> void:
	ctf_team_scores[scoring_team] = new_score

	var flags := get_tree().get_nodes_in_group("CTFFlag")

	for flag in flags:
		flag.update_ctf_score_display()


func declare_ctf_winner(winning_team: int, winning_player_name: String) -> void:
	if match_over:
		return
	
	match_over = true
	
	Fusion.rpc(
		show_match_result_rpc,
		winning_player_name,
		winning_team,
		true
	)


@rpc("authority", "call_local", "reliable")
func show_match_result_rpc(
	winner_name: String,
	winner_icon_index: int,
	is_team_match: bool
) -> void:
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
	
	var did_win := false
	
	if is_team_match:
		# In Team Deathmatch and Capture the Flag,
		# everyone with the same network_icon is
		# on the same team.
		did_win = local_player.network_icon == winner_icon_index
	else:
		# In FFA, only the actual winning player wins.
		did_win = local_player.network_name == winner_name
	
	match_results_ui.show_result(
		did_win,
		winner_name,
		winner_icon_index,
		is_team_match,
		local_player.network_icon
	)


func get_local_player() -> Player:
	var player_nodes := get_tree().get_nodes_in_group("Player")
	
	for node in player_nodes:
		if node is Player:
			if node.fusion_replicator.has_authority():
				return node
	
	return null


func return_to_lobby() -> void:
	LoadingScreen.show_loading_screen()

	await get_tree().create_timer(1.5).timeout

	var level = get_parent()

	if level.has_method("despawn_player"):
		await level.despawn_player()
	else:
		push_error("GameManager: Level does not have despawn_player().")
		return

	get_tree().change_scene_to_file("res://scenes/shared/ui/connect_to_server.tscn")
