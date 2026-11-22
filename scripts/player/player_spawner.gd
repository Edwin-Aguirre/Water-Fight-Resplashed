extends Node3D

const PLAYER = preload("uid://cy7fctg1ku030")
const BOT = preload("uid://deab81abqryk")

@onready var player_spawner: FusionSpawner = $PlayerSpawner
@onready var player_spawn_points: Node3D = $PlayerSpawnPoints


func _ready() -> void:
	play_level_gameplay_music()

	var lobbies = get_tree().get_nodes_in_group("Lobby")

	for lobby in lobbies:
		lobby.queue_free()

	get_tree().set_auto_accept_quit(false)

	player_spawner.add_spawnable_scene(PLAYER)
	player_spawner.add_spawnable_scene(BOT)

	# Spawn the local human player first.
	var local_player = spawn_player()

	if local_player != null:
		SignalHub.emit_get_player(local_player)

	# Configure CTF flags.
	setup_ctf_flags()

	# The Master Client waits for all human players
	# before spawning bots.
	wait_for_human_players_then_spawn_bots()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		await despawn_player()
		get_tree().quit()


# ============================================================
# SPAWN LOCAL PLAYER
# ============================================================

func spawn_player() -> Player:
	var spawns = player_spawn_points.get_children()

	if spawns.is_empty():
		push_error("No spawn points found!")
		return null

	var room = Fusion.get_room()

	if room == null:
		push_error("PlayerSpawner: Room is null!")
		return null

	var game_mode: int = room.custom_properties.get("game_mode", 0)

	# ========================================================
	# TEAM GAME MODES
	# ========================================================

	if game_mode == 1 or game_mode == 2:
		return spawn_player_at_team_spawn(spawns)

	# ========================================================
	# FFA
	# ========================================================

	return spawn_player_ffa(spawns)


# ============================================================
# FFA SPAWNING
# ============================================================

func spawn_player_ffa(spawns: Array) -> Player:
	var my_id = Fusion.get_local_player_id()

	var current_ids: Array[int] = []

	var room = Fusion.get_room()

	if room != null and room.get("players") != null:
		for p in room.players:
			var player_number = p.get("number", -1)

			if player_number != -1 and not current_ids.has(player_number):
				current_ids.append(player_number)

	# Always make sure our own ID is included.
	if not current_ids.has(my_id):
		current_ids.append(my_id)

	current_ids.sort()

	print("================================")
	print("FFA SPAWNING")
	print("My ID: ", my_id)
	print("Sorted Room IDs: ", current_ids)

	var assigned_index = current_ids.find(my_id)

	if assigned_index == -1:
		assigned_index = 0

	var ffa_spawn_order: Array[int] = [1, 4, 0, 3, 2, 5]

	var spawn_index = ffa_spawn_order[
		assigned_index % ffa_spawn_order.size()
	]
	
	var spawn_point = spawns[spawn_index]

	print("FFA Spawn Index: ", spawn_index)
	print("FFA Spawn Point: ", spawn_point.name)
	print("================================")

	var player = player_spawner.spawn(PLAYER)

	if player == null:
		push_error("Failed to spawn player!")
		return null

	# Set the final position immediately.
	player.global_position = spawn_point.global_position

	player.network_name = PlayerData.nickname
	player.network_icon = PlayerData.selected_index

	player.player_character.update_appearance()

	return player


# ============================================================
# TDM / CTF SPAWNING
# ============================================================

func spawn_player_at_team_spawn(spawns: Array) -> Player:
	var room = Fusion.get_room()

	if room == null:
		push_error("PlayerSpawner: Room is null!")
		return null

	var my_id = Fusion.get_local_player_id()

	var assignments_text: String = room.custom_properties.get(
		"human_spawn_assignments",
		""
	)

	print("================================")
	print("TEAM GAME SPAWNING")
	print("My Player ID: ", my_id)
	print("Saved Human Assignments: ", assignments_text)

	if assignments_text.is_empty():
		push_error("No human spawn assignments were found!")
		return null

	var parsed = JSON.parse_string(assignments_text)

	if parsed == null:
		push_error("Failed to parse human spawn assignments!")
		return null

	var human_spawn_assignments: Dictionary = parsed

	var my_key := str(my_id)

	if not human_spawn_assignments.has(my_key):
		push_error(
			"No spawn assignment found for Player ID: ",
			my_id
		)
		return null

	var spawn_index: int = human_spawn_assignments[my_key]

	if spawn_index < 0 or spawn_index >= spawns.size():
		push_error(
			"Invalid spawn index: ",
			spawn_index
		)
		return null

	var spawn_point = spawns[spawn_index]

	print("Team Spawn Index: ", spawn_index)
	print("Team Spawn Point: ", spawn_point.name)
	print("================================")

	var player = player_spawner.spawn(PLAYER)

	if player == null:
		push_error("Failed to spawn player!")
		return null

	# IMPORTANT:
	# The player is positioned immediately after spawning.
	# There is no temporary spawn point.
	player.global_position = spawn_point.global_position
	player.ctf_respawn_position = spawn_point.global_position

	player.network_name = PlayerData.nickname
	player.network_icon = PlayerData.selected_index

	player.player_character.update_appearance()

	return player


func get_team_spawn_position(player: Player) -> Vector3:
	var room = Fusion.get_room()

	if room == null:
		push_error("PlayerSpawner: Room is null!")
		return player.global_position

	var spawns = player_spawn_points.get_children()

	if spawns.is_empty():
		push_error("No spawn points found!")
		return player.global_position

	var assignments_text: String = room.custom_properties.get(
		"human_spawn_assignments",
		""
	)

	if assignments_text.is_empty():
		push_error("No human spawn assignments were found!")
		return player.global_position

	var parsed = JSON.parse_string(assignments_text)

	if parsed == null:
		push_error("Failed to parse human spawn assignments!")
		return player.global_position

	var human_spawn_assignments: Dictionary = parsed
	var my_id = Fusion.get_local_player_id()
	var my_key := str(my_id)

	if not human_spawn_assignments.has(my_key):
		push_error(
			"No spawn assignment found for Player ID: ",
			my_id
		)
		return player.global_position

	var spawn_index: int = human_spawn_assignments[my_key]

	if spawn_index < 0 or spawn_index >= spawns.size():
		push_error(
			"Invalid spawn index: ",
			spawn_index
		)
		return player.global_position

	return spawns[spawn_index].global_position


# ============================================================
# SPAWN BOTS
# ============================================================

func spawn_bots() -> void:
	if not Fusion.is_master_client():
		return

	var room = Fusion.get_room()

	if room == null:
		return

	var bot_count: int = room.custom_properties.get(
		"bot_count",
		0
	)

	if bot_count <= 0:
		return

	var spawns = player_spawn_points.get_children()

	if spawns.is_empty():
		push_error("No spawn points found!")
		return

	var game_mode: int = room.custom_properties.get(
		"game_mode",
		0
	)

	# ========================================================
	# TEAM GAME MODES
	# ========================================================

	if game_mode == 1 or game_mode == 2:
		spawn_bots_at_team_spawns(spawns)
		return

	# ========================================================
	# FFA
	# ========================================================

	var ffa_spawn_order: Array[int] = [1, 4, 0, 3, 2, 5]

	for i in range(bot_count):
		var player_index: int = room.players.size() + i
		var bot_spawn_index := ffa_spawn_order[
			player_index % ffa_spawn_order.size()
		]

		var bot_spawn_point = spawns[bot_spawn_index]

		var bot = player_spawner.spawn(BOT)

		if bot == null:
			push_error("Failed to spawn bot!")
			continue

		bot.is_bot = true

		if i >= BotData.bots.size():
			push_error(
				"BotData does not contain bot index: ",
				i
			)
			continue

		var bot_data = BotData.bots[i]

		bot.network_name = bot_data["nickname"]
		bot.network_icon = bot_data["selected_index"]

		bot.player_character.update_appearance()

		bot.global_position = bot_spawn_point.global_position

		print(
			"FFA Bot ",
			i,
			" spawned at index ",
			bot_spawn_index
		)


# ============================================================
# TDM / CTF BOT SPAWNING
# ============================================================

func spawn_bots_at_team_spawns(spawns: Array) -> void:
	var room = Fusion.get_room()

	if room == null:
		return

	var bot_count: int = room.custom_properties.get(
		"bot_count",
		0
	)

	var assignments_text: String = room.custom_properties.get(
		"bot_spawn_assignments",
		""
	)

	print("================================")
	print("TEAM BOT SPAWNING")
	print("Saved Bot Assignments: ", assignments_text)

	if assignments_text.is_empty():
		push_error("No bot spawn assignments were found!")
		return

	var parsed = JSON.parse_string(assignments_text)

	if parsed == null:
		push_error("Failed to parse bot spawn assignments!")
		return

	var bot_spawn_assignments: Dictionary = parsed

	for i in range(bot_count):

		if i >= BotData.bots.size():
			push_error(
				"BotData does not contain bot index: ",
				i
			)
			continue

		var bot_key := str(i)

		if not bot_spawn_assignments.has(bot_key):
			push_error(
				"No spawn assignment found for Bot Index: ",
				i
			)
			continue

		var spawn_index: int = bot_spawn_assignments[bot_key]

		if spawn_index < 0 or spawn_index >= spawns.size():
			push_error(
				"Invalid bot spawn index: ",
				spawn_index
			)
			continue

		var spawn_point = spawns[spawn_index]

		var bot = player_spawner.spawn(BOT)

		if bot == null:
			push_error("Failed to spawn bot!")
			continue

		bot.is_bot = true

		var bot_data = BotData.bots[i]

		bot.network_name = bot_data["nickname"]
		bot.network_icon = bot_data["selected_index"]

		bot.player_character.update_appearance()

		# Position the bot immediately at its assigned spawn.
		bot.global_position = spawn_point.global_position
		bot.ctf_respawn_position = spawn_point.global_position

		print(
			"Bot Index: ",
			i,
			" | Spawn Index: ",
			spawn_index,
			" | Spawn Point: ",
			spawn_point.name
		)

	print("================================")


# ============================================================
# DESPAWN
# ============================================================

func despawn_player() -> void:
	var player = get_tree().get_first_node_in_group("Player")

	if player != null:
		player_spawner.despawn(player)

	await get_tree().create_timer(0.15).timeout

	Fusion.disconnect_from_photon()


# ============================================================
# CTF FLAGS
# ============================================================

func setup_ctf_flags() -> void:
	var room = Fusion.get_room()

	if room == null:
		return

	var game_mode: int = room.custom_properties.get(
		"game_mode",
		0
	)

	var flags := get_tree().get_nodes_in_group("CTFFlag")

	# ========================================================
	# FFA / TDM
	# ========================================================

	if game_mode != 2:
		for flag in flags:
			if flag is Flag:
				flag.visible = false
				flag.set_flag_active(false)

		print("CTF flags hidden because game mode is not CTF.")
		return

	# ========================================================
	# CTF
	# ========================================================

	var team_ids_text: String = room.custom_properties.get(
		"ctf_team_ids",
		""
	)

	if team_ids_text.is_empty():
		push_error("No CTF team IDs were found!")
		return

	var parsed = JSON.parse_string(team_ids_text)

	if parsed == null:
		push_error("Failed to parse CTF team IDs!")
		return

	var team_ids: Array = parsed

	print("================================")
	print("SETTING UP CTF FLAGS")
	print("CTF Teams: ", team_ids)
	print("CTF Flags: ", flags.size())

	# ========================================================
	# Assign team colors to flags
	# ========================================================

	for i in range(flags.size()):
		var flag = flags[i]

		if not flag is Flag:
			continue

		if i >= team_ids.size():
			flag.visible = false
			continue

		flag.team_id = team_ids[i]
		flag.update_appearance()
		flag.visible = true
		flag.set_flag_active(true)

		print(
			"CTF Flag ",
			i,
			" assigned to team color index ",
			flag.team_id
		)

	print("================================")


func get_expected_player_count() -> int:
	var room = Fusion.get_room()

	if room == null:
		return 0

	if room.players == null:
		return 0

	var human_count: int = room.players.size()
	var bot_count: int = room.custom_properties.get(
		"bot_count",
		0
	)

	return human_count + bot_count

func play_level_gameplay_music() -> void:
	var scene_name := scene_file_path.get_file().get_basename()

	match scene_name:
		"level_1":
			AudioManager.play_music(AudioManager.LEVEL1)
		"level_2":
			AudioManager.play_music(AudioManager.LEVEL2)
		"level_3":
			AudioManager.play_music(AudioManager.LEVEL3)
		"level_4":
			AudioManager.play_music(AudioManager.LEVEL4)
		"level_5":
			AudioManager.play_music(AudioManager.LEVEL5)
		"level_6":
			AudioManager.play_music(AudioManager.LEVEL6)
		_:
			print("Gameplay music skipped for scene: ", scene_name)

# ============================================================
# WAIT FOR HUMAN PLAYERS
# ============================================================

func wait_for_human_players_then_spawn_bots() -> void:
	if not Fusion.is_master_client():
		return

	var room = Fusion.get_room()

	if room == null:
		push_error("Cannot wait for players: Room is null!")
		return

	var bot_count: int = room.custom_properties.get(
		"bot_count",
		0
	)

	if bot_count <= 0:
		return

	var wait_elapsed := 0.0

	while is_inside_tree():

		room = Fusion.get_room()

		if room == null:
			push_error("Room disappeared while waiting for players!")
			return

		if not Fusion.is_master_client():
			print("[BOT SPAWNING] Master Client changed. Aborting.")
			return

		var expected_players: int = room.players.size()

		var spawned_players: int = get_spawned_human_player_count()

		# All human players must exist locally before bots spawn.
		if expected_players > 0 and spawned_players >= expected_players:
			spawn_bots()
			
			return

		# Print progress once per second.
		if wait_elapsed >= 1.0:
			wait_elapsed = 0.0

		await get_tree().create_timer(0.25).timeout

		wait_elapsed += 0.25

func get_spawned_human_player_count() -> int:
	var spawn_parent = player_spawner.get_parent()

	if spawn_parent == null:
		return 0

	var human_count := 0

	for child in spawn_parent.get_children():

		# Count only the original Player scene.
		# Bot scenes are inherited and have a different scene path.
		if child.scene_file_path == PLAYER.resource_path:
			human_count += 1

	return human_count
