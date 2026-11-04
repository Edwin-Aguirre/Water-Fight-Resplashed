extends Control

const LEVEL_1 = preload("uid://bbrkdadvg1do8")
const LEVEL_2 = preload("uid://ctkgnsbo4u3oy")
const LEVEL_3 = preload("uid://vnbypfwfs7ba")
const LEVEL_4 = preload("uid://oiq4ag2g2if3")
const LEVEL_5 = preload("uid://domkxv2v7n2cx")
const LEVEL_6 = preload("uid://cp3jqnc23niwx")

@onready var nickname_input: LineEdit = %NicknameInput
@onready var room_input: LineEdit = %RoomInput
@onready var create_player_panel: Panel = %CreatePlayerPanel
@onready var lobby_panel: Panel = %LobbyPanel
@onready var player_avatar_spawner: FusionSpawner = %PlayerAvatarSpawner
@onready var host_buttons: HBoxContainer = %HostButtons
@onready var room_label: Label = %RoomLabel
@onready var level_label: Label = %LevelLabel
@onready var gamemode_label: Label = %GamemodeLabel
@onready var levels_panel: Panel = %LevelsPanel
@onready var starter_player_avatar: MarginContainer = %PlayerAvatar
@onready var status_label: Label = %StatusLabel
@onready var host_status_label: Label = %HostStatusLabel
@onready var on_screen_keyboard: OnScreenKeyboard = %OnScreenKeyboard

@onready var level_1_button: Button = %Level1Button
@onready var level_2_button: Button = %Level2Button
@onready var level_3_button: Button = %Level3Button
@onready var level_4_button: Button = %Level4Button
@onready var level_5_button: Button = %Level5Button
@onready var level_6_button: Button = %Level6Button
@onready var connect_button: Button = %ConnectButton
@onready var add_bot_button: Button = %AddBotButton
@onready var remove_bot_button: Button = %RemoveBotButton
@onready var game_mode_option_button: OptionButton = %GameModeOptionButton
@onready var start_game_button: Button = %StartGameButton
@onready var title_screen_button: Button = %TitleScreenButton
@onready var start_from_level_panel: Button = %StartFromLevelPanel
@onready var change_level_button: Button = %ChangeLevelButton

var user_id: String
var my_avatar: MarginContainer
var level_to_load: PackedScene = LEVEL_1
var default_status_font_size: int = 25
static var _error: String

var selected_game_mode: int = 0
var _returning_to_create_player := false


func _ready() -> void:
	LoadingScreen.hide_loading_screen()
	InputManager.set_focus_target(nickname_input)
	on_screen_keyboard.register_line_edit(nickname_input)
	on_screen_keyboard.register_line_edit(room_input)
	get_tree().set_auto_accept_quit(false)

	add_to_group("Lobby")

	Fusion.connected_to_photon.connect(_on_connected_to_server)
	Fusion.room_joined.connect(_on_room_joined)
	Fusion.player_left.connect(_on_player_left)
	Fusion.connection_failed.connect(_on_connection_failed)
	Fusion.connection_status_changed.connect(_on_connection_status_changed)

	add_bot_button.pressed.connect(_on_add_bot_pressed)
	remove_bot_button.pressed.connect(_on_remove_bot_pressed)
	start_game_button.pressed.connect(_on_load_level)
	title_screen_button.pressed.connect(_on_title_screen_pressed)

	_setup_game_mode_option_button()

	status_label.label_settings = status_label.label_settings.duplicate()
	default_status_font_size = status_label.label_settings.font_size
	nickname_input.text = PlayerData.nickname
	nickname_input.caret_column = nickname_input.text.length()
	room_input.caret_column = room_input.text.length()

	start_game_button.disabled = true
	AudioManager.play_music(AudioManager.LOBBY)
	_select_level(level_to_load)
	_update_gamemode_label(selected_game_mode)
	Fusion.register_broadcast_receiver(self)


func _on_title_screen_pressed() -> void:
	LoadingScreen.show_loading_screen()
	await get_tree().create_timer(1.5).timeout
	get_tree().change_scene_to_file("res://scenes/shared/ui/title.tscn")


func _exit_tree() -> void:
	if Fusion:
		Fusion.unregister_broadcast_receiver(self)


func _setup_game_mode_option_button() -> void:
	game_mode_option_button.clear()

	game_mode_option_button.add_item("Gamemode: FFA", 0)
	game_mode_option_button.add_item("Gamemode: TDM", 1)
	game_mode_option_button.add_item("Gamemode: CTF", 2)

	var popup: PopupMenu = game_mode_option_button.get_popup()

	popup.set_item_tooltip(0, "Free For All\nEvery player fights for themselves.")
	popup.set_item_tooltip(1, "Team Death Match\nTeams fight against each other.")
	popup.set_item_tooltip(2, "Capture The Flag\nCapture the enemy team's flag and return it to your base.")

	game_mode_option_button.select(0)
	selected_game_mode = 0

	game_mode_option_button.item_selected.connect(_on_game_mode_selected)


func _on_game_mode_selected(index: int) -> void:
	if not Fusion.is_master_client():
		return

	# Update the host's label immediately.
	_update_gamemode_label(index)

	var room = Fusion.get_room()

	if room == null:
		return

	# Save the selected game mode for everyone in the room.
	room.set_properties({
		"game_mode": selected_game_mode
	})

	# Broadcast the change to all clients.
	Fusion.rpc(_rpc_update_gamemode_label, selected_game_mode)

	update_start_game_button()


func _update_gamemode_label(index: int) -> void:
	selected_game_mode = index

	gamemode_label.text = "Gamemode: %s" % _get_game_mode_name()

	if index >= 0 and index < game_mode_option_button.get_item_count():
		game_mode_option_button.select(index)


@rpc("any_peer", "call_local", "reliable")
func _rpc_update_gamemode_label(index: int) -> void:
	_update_gamemode_label(index)


func _get_game_mode_name() -> String:
	match selected_game_mode:
		0:
			return "Free For All"
		1:
			return "Team Deathmatch"
		2:
			return "Capture The Flag"

	return "Unknown"


func _get_next_available_bot_index() -> int:
	var used_indices: Array[int] = []

	for avatar in get_tree().get_nodes_in_group("PlayerAvatar"):
		if not avatar.is_bot:
			used_indices.append(avatar.network_icon)

	for bot in BotData.bots:
		if bot.has("selected_index"):
			used_indices.append(int(bot["selected_index"]))

	for i in range(PlayerData.player_options.size()):
		if not used_indices.has(i):
			return i

	return -1


func _on_add_bot_pressed() -> void:
	if not Fusion.is_master_client():
		return

	var room = Fusion.get_room()

	if room == null:
		return

	var bot_count: int = int(room.custom_properties.get("bot_count", 0))
	var human_count: int = room.players.size()

	if human_count + bot_count >= 6:
		return

	var selected_index := _get_next_available_bot_index()

	if selected_index == -1:
		return

	var bot_avatar = player_avatar_spawner.spawn()

	if bot_avatar == null:
		return

	bot_count += 1

	var bot_data_index := BotData.bots.size()

	BotData.bots.append({
		"nickname": "Bot " + str(bot_count),
		"selected_index": selected_index
	})

	bot_avatar.bot_data_index = bot_data_index
	bot_avatar.is_bot = true
	bot_avatar.is_host = false
	bot_avatar.network_name = BotData.bots[bot_data_index]["nickname"]
	bot_avatar.network_icon = selected_index

	# Keep the complete bot list in room properties so a new host can restore it.
	room.set_properties({
		"bot_count": bot_count,
		"bot_data": JSON.stringify(BotData.bots)
	})

	room.open = human_count + bot_count < 6

	update_start_game_button()


func _on_remove_bot_pressed() -> void:
	if not Fusion.is_master_client():
		return

	var room = Fusion.get_room()

	if room == null:
		return

	var bot_avatars: Array = []

	for avatar in get_tree().get_nodes_in_group("PlayerAvatar"):
		if avatar.is_bot:
			bot_avatars.append(avatar)

	if bot_avatars.is_empty():
		return

	var bot_avatar = bot_avatars[bot_avatars.size() - 1]

	# Send the exit animation to every client through Fusion.
	Fusion.rpc(bot_avatar.play_leave_animation)

	# Allow time for the animation and network delivery.
	await get_tree().create_timer(
		UIPopTween.POP_OUT_DURATION
	).timeout

	# Despawn only after the animation has had time to play.
	if is_instance_valid(bot_avatar):
		player_avatar_spawner.despawn(bot_avatar)

	if not BotData.bots.is_empty():
		BotData.bots.pop_back()
	else:
		push_warning("A bot avatar was removed, but BotData.bots was already empty.")

	var bot_count: int = int(room.custom_properties.get("bot_count", 0))
	bot_count = max(bot_count - 1, 0)

	room.set_properties({
		"bot_count": bot_count,
		"bot_data": JSON.stringify(BotData.bots)
	})

	room.open = room.players.size() + bot_count < 6

	await get_tree().process_frame
	update_start_game_button()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		await _on_disconnect_from_server()
		get_tree().quit()


func _connect_and_join_room() -> void:
	var nickname := nickname_input.text.strip_edges()
	var room_name := room_input.text.strip_edges()

	# Check that the nickname isn't empty.
	if nickname.is_empty():
		status_label.text = "Please enter a nickname."
		status_label.show()
		nickname_input.grab_focus()
		return

	# Check that the room name isn't empty.
	if room_name.is_empty():
		status_label.text = "Please enter a room name."
		status_label.show()
		room_input.grab_focus()
		return

	if Fusion.is_connected_to_photon():
		Fusion.disconnect_from_photon()

	nickname_input.text = nickname
	room_input.text = room_name

	PlayerData.nickname = nickname
	user_id = nickname
	Fusion.connect_to_photon(user_id)


func _on_connected_to_server() -> void:
	await get_tree().process_frame
	Fusion.join_or_create_room(room_input.text, {"max_players": 6})


func _on_room_joined() -> void:
	InputManager.set_focus_target(start_game_button)
	# Animate the transition from the connection panel to the lobby.
	UIPopTween.pop_out(create_player_panel)
	UIPopTween.pop_in(lobby_panel)

	my_avatar = player_avatar_spawner.spawn()

	if my_avatar == null:
		push_error("Failed to spawn the local player avatar.")
		return

	my_avatar.network_name = PlayerData.nickname
	my_avatar.network_icon = PlayerData.selected_index

	room_label.text = "Room: " + room_input.text

	var room = Fusion.get_room()

	if room != null:
		# Only the master client initializes missing room properties.
		if Fusion.is_master_client():
			var default_properties: Dictionary = {}

			if not room.custom_properties.has("bot_count"):
				default_properties["bot_count"] = 0

			if not room.custom_properties.has("bot_data"):
				default_properties["bot_data"] = "[]"

			if not room.custom_properties.has("game_mode"):
				default_properties["game_mode"] = 0

			if not room.custom_properties.has("selected_level_name"):
				default_properties["selected_level_name"] = \
					level_label.text.trim_prefix("Level: ")

			if not default_properties.is_empty():
				room.set_properties(default_properties)

		# Load bot data only after missing defaults have been initialized.
		_load_bot_data_from_room()

		var saved_game_mode: int = int(
			room.custom_properties.get("game_mode", 0)
		)

		_update_gamemode_label(saved_game_mode)

		var display_name: String = str(
			room.custom_properties.get("selected_level_name", "")
		)

		if display_name.is_empty():
			display_name = level_label.text.trim_prefix("Level: ")

		level_label.text = "Level: %s" % display_name

	if Fusion.is_master_client():
		host_buttons.show()
		host_status_label.hide()
		game_mode_option_button.disabled = false
	else:
		host_buttons.hide()
		host_status_label.show()
		game_mode_option_button.disabled = true

	update_start_game_button()


func _on_player_left(_peer_id: int, _is_inactive: bool = false) -> void:
	if Fusion.is_master_client():
		host_buttons.show()
		host_status_label.hide()
		game_mode_option_button.disabled = false

	# Host migration and room player-list updates may finish after this signal.
	call_deferred("_refresh_room_after_player_left")
	update_start_game_button()


func _refresh_room_after_player_left() -> void:
	# Wait for Photon to finish updating the player list and master-client status.
	await get_tree().process_frame

	if not Fusion.is_in_room():
		return

	if not Fusion.is_master_client():
		return

	var room = Fusion.get_room()

	if room == null:
		return

	# A newly promoted host may have stale/empty local bot data.
	_load_bot_data_from_room()

	host_buttons.show()
	host_status_label.hide()
	game_mode_option_button.disabled = false

	var human_count: int = room.players.size()
	var bot_count: int = int(
		room.custom_properties.get("bot_count", 0)
	)

	# Reopen the room if a slot is available after the player has left.
	room.open = human_count + bot_count < 6
	
	update_start_game_button()


func _load_bot_data_from_room() -> void:
	var room = Fusion.get_room()

	if room == null:
		return

	var saved_data: String = str(
		room.custom_properties.get("bot_data", "[]")
	)

	var parsed_data: Variant = JSON.parse_string(saved_data)

	if not (parsed_data is Array):
		push_error("Failed to load bot data from room properties. Data: " + saved_data)
		return

	BotData.bots.clear()

	for entry in parsed_data:
		if entry is Dictionary:
			BotData.bots.append(entry)


func update_start_game_button() -> void:
	if not Fusion.is_master_client():
		start_game_button.disabled = true
		return

	# Defer one frame so Fusion can finish spawning/despawning avatars.
	call_deferred("_update_start_game_button_deferred")


func _update_start_game_button_deferred() -> void:
	if not is_instance_valid(start_game_button):
		return

	if not Fusion.is_master_client():
		start_game_button.disabled = true
		return

	# FFA can always start.
	if selected_game_mode == 0:
		start_game_button.disabled = false
		start_game_button.tooltip_text = ""
		return

	# TDM and CTF require valid teams.
	if selected_game_mode == 1 or selected_game_mode == 2:
		start_game_button.disabled = not are_teams_valid()
		if selected_game_mode == 1:
			start_game_button.tooltip_text = "Players must pick the same color to form a team.\nTeam size must be at least 2v2."
		if selected_game_mode == 2:
			start_game_button.tooltip_text = "Players must pick the same color to form a team.\nCTF team size must be 2v2 or 3v3."
		return


func are_teams_valid() -> bool:
	var team_counts := {}

	for avatar in get_tree().get_nodes_in_group("PlayerAvatar"):
		if not is_instance_valid(avatar):
			continue

		# Do not count the starter/template avatar.
		if avatar == starter_player_avatar:
			continue

		# Ignore avatars that are being removed.
		if avatar.is_queued_for_deletion():
			continue

		var team_id: int = avatar.network_icon

		if not team_counts.has(team_id):
			team_counts[team_id] = 0

		team_counts[team_id] += 1

	var team_count := team_counts.size()

	# CTF requires exactly TWO teams, sized 2v2 or 3v3.
	if selected_game_mode == 2:
		if team_count != 2:
			return false

		var team_sizes: Array[int] = []

		for team_id in team_counts:
			team_sizes.append(team_counts[team_id])

		team_sizes.sort()

		if team_sizes != [2, 2] and team_sizes != [3, 3]:
			return false

	# TDM allows either two or three teams.
	elif selected_game_mode == 1:
		if team_count < 2:
			return false

		if team_count > 3:
			return false

	# Every team must have at least two players.
	for team_id in team_counts:
		if team_counts[team_id] < 2:
			return false

	return true


func create_team_spawn_assignments() -> void:
	var room = Fusion.get_room()

	if room == null:
		return

	var team_ids: Array[int] = []

	# Find all teams.
	for avatar in get_tree().get_nodes_in_group("PlayerAvatar"):
		if not is_instance_valid(avatar):
			continue

		if avatar == starter_player_avatar:
			continue

		if avatar.is_queued_for_deletion():
			continue

		var team_id: int = avatar.network_icon

		if not team_ids.has(team_id):
			team_ids.append(team_id)

	team_ids.sort()

	# Fusion Player ID -> Spawn Index.
	var human_spawn_assignments: Dictionary = {}

	# Bot index -> Spawn Index.
	var bot_spawn_assignments: Dictionary = {}

	for team_index in range(team_ids.size()):
		var team_id: int = team_ids[team_index]
		var team_humans: Array = []
		var team_bots: Array = []

		# Find avatars belonging to this team.
		for avatar in get_tree().get_nodes_in_group("PlayerAvatar"):
			if not is_instance_valid(avatar):
				continue

			if avatar == starter_player_avatar:
				continue

			if avatar.is_queued_for_deletion():
				continue

			if avatar.network_icon != team_id:
				continue

			if avatar.is_bot:
				team_bots.append(avatar)
			else:
				team_humans.append(avatar)

		# Sort humans by their Fusion player ID.
		team_humans.sort_custom(
			func(a, b):
				var a_id := get_avatar_player_id(a)
				var b_id := get_avatar_player_id(b)
				return a_id < b_id
		)

		# Sort bots by bot_data_index.
		team_bots.sort_custom(
			func(a, b):
				return a.bot_data_index < b.bot_data_index
		)

		var team_spawn_order: Array[int] = []
		var total_team_players := team_humans.size() + team_bots.size()

		if team_ids.size() == 2:
			if total_team_players == 2:
				if team_index == 0:
					team_spawn_order = [0, 2]
				else:
					team_spawn_order = [3, 5]
			elif total_team_players == 3:
				if team_index == 0:
					team_spawn_order = [0, 1, 2]
				else:
					team_spawn_order = [3, 4, 5]
		elif total_team_players == 4:
				# This branch keeps four-player teams from producing an empty order.
				# Adjust only if your intended team rules use a different layout.
				if team_index == 0:
					team_spawn_order = [0, 1, 2, 3]
				else:
					team_spawn_order = [2, 3, 4, 5]
		elif total_team_players == 1:
			team_spawn_order = [0] if team_index == 0 else [3]

		elif team_ids.size() == 3:
			if total_team_players == 2:
				if team_index == 0:
					team_spawn_order = [0, 3]
				elif team_index == 1:
					team_spawn_order = [1, 4]
				elif team_index == 2:
					team_spawn_order = [2, 5]
			elif total_team_players == 1:
				team_spawn_order = [team_index]

		if team_spawn_order.is_empty():
			push_error(
				"Could not create team spawn order! ",
				"Team: ",
				team_index,
				" | Players: ",
				total_team_players
			)
			continue

		# Assign human players.
		for i in range(team_humans.size()):
			if i >= team_spawn_order.size():
				break

			var avatar = team_humans[i]
			var player_id := get_avatar_player_id(avatar)
			var spawn_index := team_spawn_order[i]

			if player_id == -1:
				continue

			human_spawn_assignments[str(player_id)] = spawn_index

		# Assign bots after humans in each team's spawn order.
		for i in range(team_bots.size()):
			var spawn_position := team_humans.size() + i

			if spawn_position >= team_spawn_order.size():
				break

			var avatar = team_bots[i]
			var bot_index: int = avatar.bot_data_index
			var spawn_index := team_spawn_order[spawn_position]

			bot_spawn_assignments[str(bot_index)] = spawn_index

	# Save assignments to room properties.
	room.set_properties({
		"human_spawn_assignments": JSON.stringify(human_spawn_assignments),
		"bot_spawn_assignments": JSON.stringify(bot_spawn_assignments),
		"ctf_team_ids": JSON.stringify(team_ids)
	})


func get_avatar_player_id(avatar) -> int:
	var room = Fusion.get_room()

	if room == null:
		return -1

	for player in room.players:
		var player_number: int = player.get("number", -1)

		if player_number == -1:
			continue

		# Lobby avatars are created in the same order as room players.
		var avatars: Array = []

		for other_avatar in get_tree().get_nodes_in_group("PlayerAvatar"):
			if not is_instance_valid(other_avatar):
				continue

			if other_avatar == starter_player_avatar:
				continue

			if other_avatar.is_queued_for_deletion():
				continue

			if other_avatar.is_bot:
				continue

			avatars.append(other_avatar)

		var avatar_index := avatars.find(avatar)

		if avatar_index == -1:
			return -1

		if avatar_index < room.players.size():
			return room.players[avatar_index].get("number", -1)

		return -1

	return -1


func _on_disconnect_from_server() -> void:
	if is_instance_valid(starter_player_avatar) and is_instance_valid(my_avatar):
		starter_player_avatar.network_icon = my_avatar.network_icon

	if is_instance_valid(my_avatar):
		# Tell every client to animate my avatar leaving.
		my_avatar.rpc("play_leave_animation")

		# Wait for the animation to finish.
		await get_tree().create_timer(
			UIPopTween.POP_OUT_DURATION
		).timeout

		if is_instance_valid(my_avatar):
			player_avatar_spawner.despawn(my_avatar)

	# Return to the connection panel with the same UI animation.
	if is_instance_valid(create_player_panel) and not create_player_panel.visible:
		UIPopTween.pop_in(create_player_panel)
		InputManager.set_focus_target(nickname_input)

	if is_instance_valid(lobby_panel) and lobby_panel.visible:
		UIPopTween.pop_out(lobby_panel)

	# Wait until both panel animations have finished.
	await get_tree().create_timer(
		max(
			UIPopTween.POP_IN_DURATION,
			UIPopTween.POP_OUT_DURATION
		) + 0.05
	).timeout

	nickname_input.caret_column = nickname_input.text.length()
	room_input.caret_column = room_input.text.length()

	# If the current host is leaving, reopen the room based on the
	# expected capacity after this host disconnects. Do this immediately
	# before disconnecting to reduce the chance of a rejoin race.
	var room = Fusion.get_room()
	if room != null and Fusion.is_master_client():
		var humans_after_disconnect: int = max(room.players.size() - 1, 0)
		var bot_count: int = int(room.custom_properties.get("bot_count", 0))
		room.open = humans_after_disconnect + bot_count < 6

	# Mark this as an intentional disconnect.
	_returning_to_create_player = true
	Fusion.disconnect_from_photon()


func _select_level(selected_scene: PackedScene) -> void:
	# Only the host can change the level while in a room.
	if Fusion.is_in_room() and not Fusion.is_master_client():
		return

	level_to_load = selected_scene

	var scene_state = selected_scene.get_state()
	var display_name = "Unknown Level"
	var property_count = scene_state.get_node_property_count(0)

	for i in property_count:
		var prop_name = scene_state.get_node_property_name(0, i)

		if prop_name == "metadata/LevelName":
			display_name = str(
				scene_state.get_node_property_value(0, i)
			)
			break

	# Update the host and broadcast the selection.
	level_label.text = "Level: %s" % display_name

	var room = Fusion.get_room()

	if room != null and Fusion.is_master_client():
		room.set_properties({
			"selected_level_name": display_name
		})

		Fusion.rpc(_rpc_update_level_label, display_name)


@rpc("any_peer", "call_local", "reliable")
func _rpc_update_level_label(display_name: String) -> void:
	level_label.text = "Level: %s" % display_name


func _on_change_level() -> void:
	# Animate the transition from the lobby to level selection.
	InputManager.set_focus_target(start_from_level_panel)
	UIPopTween.pop_out(lobby_panel)
	UIPopTween.pop_in(levels_panel)
	levels_panel._update_selected_button()
	AudioManager.pause_music(AudioManager.LOBBY)
	_select_level(level_to_load)


@rpc("any_peer", "call_local", "reliable")
func _rpc_show_loading_screen() -> void:
	LoadingScreen.show_loading_screen()


func _on_load_level() -> void:
	if not Fusion.is_master_client():
		return

	if (selected_game_mode == 1 or selected_game_mode == 2) and not are_teams_valid():
		return

	# Ensure the current host has the latest saved bot data.
	_load_bot_data_from_room()

	# Create team spawn assignments before leaving the lobby.
	if selected_game_mode == 1 or selected_game_mode == 2:
		create_team_spawn_assignments()

	# Tell every player to display their loading screen.
	Fusion.rpc(_rpc_show_loading_screen)

	# Give the loading screen time to appear.
	await get_tree().create_timer(1.5).timeout

	# Load the selected level for everyone.
	Fusion.load_scene(level_to_load)

	Fusion.get_room().open = false
	AudioManager.stop_level_music()


func _on_back_to_lobby() -> void:
	# Animate the transition back to the lobby.
	UIPopTween.pop_out(levels_panel)
	UIPopTween.pop_in(lobby_panel)
	InputManager.set_focus_target(change_level_button)

	AudioManager.stop_level_music()
	AudioManager.resume_music(AudioManager.LOBBY)


func _on_connection_failed(error: String) -> void:
	_error = error
	_update_status()
	_fit_error_text()
	connect_button.text = "Disconnect"


func _on_connection_status_changed(status: int) -> void:
	if status == Fusion.STATUS_DISCONNECTED:
		if not _returning_to_create_player:
			get_tree().reload_current_scene()
			return

		_returning_to_create_player = false

	_error = ""
	_reset_status_font()
	_update_status()


func _update_status() -> void:
	var status := Fusion.get_connection_status()
	var status_text := _get_connection_status_text(status)

	if _error:
		status_label.text = _error
		status_label.visible = true
	else:
		status_label.text = status_text
		status_label.visible = status != Fusion.STATUS_IN_ROOM and status != Fusion.STATUS_DISCONNECTED


func _get_connection_status_text(status: int) -> String:
	match status:
		Fusion.STATUS_DISCONNECTED:
			return "Disconnected"
		Fusion.STATUS_CONNECTING_TO_PHOTON:
			return "Connecting..."
		Fusion.STATUS_CONNECTED_TO_PHOTON:
			return "Connected"
		Fusion.STATUS_JOINING_ROOM:
			return "Joining Room..."
		Fusion.STATUS_IN_ROOM:
			return "In Room"
		Fusion.STATUS_ERROR:
			return "Error"

	return "Unknown"


func _reset_status_font() -> void:
	status_label.label_settings.font_size = default_status_font_size


func _fit_error_text() -> void:
	var settings := status_label.label_settings

	if settings == null:
		return

	var max_size := 25
	var min_size := 16
	var current_size := max_size
	var font := settings.font

	while current_size >= min_size:
		var text_size = font.get_string_size(
			status_label.text,
			HORIZONTAL_ALIGNMENT_LEFT,
			-1,
			current_size
		)

		if text_size.x <= status_label.size.x:
			break

		current_size -= 1

	settings.font_size = current_size
