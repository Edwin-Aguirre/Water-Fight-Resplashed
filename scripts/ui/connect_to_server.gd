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
@onready var levels_panel: Panel = %LevelsPanel
@onready var starter_player_avatar: MarginContainer = %PlayerAvatar
@onready var status_label: Label = %StatusLabel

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

var user_id: String
var my_avatar: MarginContainer
var level_to_load: PackedScene = LEVEL_1
var default_status_font_size: int = 25
static var _error: String

var selected_game_mode: int = 0


func _ready() -> void:
	get_tree().set_auto_accept_quit(false)
	
	add_to_group("Lobby")
	
	Fusion.connected_to_photon.connect(_on_connected_to_server)
	Fusion.room_joined.connect(_on_room_joined)
	Fusion.player_left.connect(_on_player_left)
	Fusion.connection_failed.connect(_on_connection_failed)
	Fusion.connection_status_changed.connect(_on_connection_status_changed)
	
	level_1_button.pressed.connect(_select_level.bind(LEVEL_1))
	level_2_button.pressed.connect(_select_level.bind(LEVEL_2))
	level_3_button.pressed.connect(_select_level.bind(LEVEL_3))
	level_4_button.pressed.connect(_select_level.bind(LEVEL_4))
	level_5_button.pressed.connect(_select_level.bind(LEVEL_5))
	level_6_button.pressed.connect(_select_level.bind(LEVEL_6))
	
	add_bot_button.pressed.connect(_on_add_bot_pressed)
	remove_bot_button.pressed.connect(_on_remove_bot_pressed)
	start_game_button.pressed.connect(_on_load_level)
	
	_setup_game_mode_option_button()
	
	status_label.label_settings = status_label.label_settings.duplicate()
	default_status_font_size = status_label.label_settings.font_size
	nickname_input.text = PlayerData.nickname
	
	start_game_button.disabled = true


func _setup_game_mode_option_button() -> void:
	game_mode_option_button.clear()
	
	game_mode_option_button.add_item("Gamemode: FFA", 0)
	game_mode_option_button.add_item("Gamemode: TDM", 1)
	game_mode_option_button.add_item("Gamemode: CTF", 2)
	
	var popup: PopupMenu = game_mode_option_button.get_popup()

	popup.set_item_tooltip(0, "Free For All\nEvery player fights for themselves.")
	popup.set_item_tooltip(1, "Team Death Match\nTwo teams fight against each other.")
	popup.set_item_tooltip(2, "Capture The Flag\nCapture the enemy team's flag and return it to your base.")
	
	game_mode_option_button.select(0)
	selected_game_mode = 0
	
	game_mode_option_button.item_selected.connect(_on_game_mode_selected)


func _on_game_mode_selected(index: int) -> void:
	if not Fusion.is_master_client():
		return
	
	selected_game_mode = index
	
	print("Selected Game Mode: ", _get_game_mode_name())
	
	var room = Fusion.get_room()
	
	if room == null:
		return
	
	room.set_properties({
		"game_mode": selected_game_mode
	})
	
	update_start_game_button()


func _get_game_mode_name() -> String:
	match selected_game_mode:
		0:
			return "FFA"
		1:
			return "Team Deathmatch"
		2:
			return "Capture the Flag"
	
	return "Unknown"


func _get_next_available_bot_index() -> int:
	var used_indices: Array[int] = []

	for avatar in get_tree().get_nodes_in_group("PlayerAvatar"):
		if not avatar.is_bot:
			used_indices.append(avatar.network_icon)

	for bot in BotData.bots:
		if bot.has("selected_index"):
			used_indices.append(bot["selected_index"])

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

	var bot_count: int = room.custom_properties.get("bot_count", 0)
	var human_count: int = room.players.size()

	if human_count + bot_count >= 6:
		print("Lobby is full. Cannot add another bot.")
		return

	var selected_index := _get_next_available_bot_index()

	if selected_index == -1:
		print("No available bot index.")
		return

	var bot_avatar = player_avatar_spawner.spawn()

	if bot_avatar == null:
		push_error("Failed to spawn bot avatar")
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

	room.set_properties({
		"bot_count": bot_count
	})

	room.open = human_count + bot_count < 6

	print(
		"Bot spawned! Name: ",
		bot_avatar.network_name,
		" | Selected index: ",
		selected_index
	)
	
	update_start_game_button()


func _on_remove_bot_pressed() -> void:
	if not Fusion.is_master_client():
		return

	var room = Fusion.get_room()

	if room == null:
		return

	var bot_avatars = []

	for avatar in get_tree().get_nodes_in_group("PlayerAvatar"):
		if avatar.is_bot:
			bot_avatars.append(avatar)

	if bot_avatars.is_empty():
		print("No bots to remove.")
		return

	var bot_avatar = bot_avatars[bot_avatars.size() - 1]

	player_avatar_spawner.despawn(bot_avatar)
	BotData.bots.pop_back()

	var bot_count: int = room.custom_properties.get("bot_count", 0)
	bot_count = max(bot_count - 1, 0)

	room.set_properties({
		"bot_count": bot_count
	})

	room.open = true

	print("Bot removed! Total bots: ", bot_count)
	
	await get_tree().process_frame
	update_start_game_button()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		await _on_disconnect_from_server()
		get_tree().quit()


func _connect_and_join_room():
	if Fusion.is_connected_to_photon():
		Fusion.disconnect_from_photon()

	PlayerData.nickname = nickname_input.text
	user_id = nickname_input.text
	Fusion.connect_to_photon(user_id)


func _on_connected_to_server():
	await get_tree().process_frame
	Fusion.join_or_create_room(room_input.text, {"max_players": 6})


func _on_room_joined():
	BotData.bots.clear()
	
	create_player_panel.hide()
	lobby_panel.show()
	
	my_avatar = player_avatar_spawner.spawn()

	my_avatar.network_name = PlayerData.nickname
	my_avatar.network_icon = PlayerData.selected_index

	room_label.text = "Room: " + room_input.text
	
	if Fusion.is_master_client():
		var room = Fusion.get_room()

		if room != null:
			if not room.custom_properties.has("bot_count"):
				room.set_properties({
					"bot_count": 0
				})

			if not room.custom_properties.has("game_mode"):
				room.set_properties({
					"game_mode": 0
				})

			selected_game_mode = room.custom_properties.get("game_mode", 0)
			game_mode_option_button.select(selected_game_mode)

		host_buttons.show()
		game_mode_option_button.disabled = false
	else:
		host_buttons.hide()
		game_mode_option_button.disabled = true
	
	update_start_game_button()


func _on_player_left(_peer_id: int, _is_inactive: bool = false) -> void:
	if Fusion.is_master_client():
		host_buttons.show()
		game_mode_option_button.disabled = false
	
	update_start_game_button()


func update_start_game_button() -> void:
	if not Fusion.is_master_client():
		start_game_button.disabled = true
		return
	
	# Wait until the current frame finishes.
	# This gives Fusion time to finish spawning/despawning avatars.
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
		start_game_button.tooltip_text = "Players must pick the same color to form a team.\nTeam size must be at least 2v2."
		return


func are_teams_valid() -> bool:
	var team_counts := {}
	
	for avatar in get_tree().get_nodes_in_group("PlayerAvatar"):
		if not is_instance_valid(avatar):
			continue
		
		# Do not count the starter/template avatar.
		if avatar == starter_player_avatar:
			continue
		
		# Ignore avatars that are in the process of being removed.
		if avatar.is_queued_for_deletion():
			continue
		
		var team_id: int = avatar.network_icon
		
		if not team_counts.has(team_id):
			team_counts[team_id] = 0
		
		team_counts[team_id] += 1
	
	var team_count := team_counts.size()
	
	print("================================")
	print("TEAM CHECK")
	print("Number of Teams: ", team_count)
	
	for team_id in team_counts:
		print(
			"Team Color Index: ",
			team_id,
			" | Players: ",
			team_counts[team_id]
		)
	
	print("================================")
	
	# Need at least 2 teams.
	if team_count < 2:
		return false
	
	# Maximum of 3 teams.
	if team_count > 3:
		return false
	
	# Every team must have at least 2 players.
	for team_id in team_counts:
		if team_counts[team_id] < 2:
			return false
	
	return true


func _on_disconnect_from_server():
	if is_instance_valid(starter_player_avatar) and is_instance_valid(my_avatar):
		starter_player_avatar.network_icon = my_avatar.network_icon
	
	if is_instance_valid(my_avatar):
		player_avatar_spawner.despawn(my_avatar)
	
	if is_instance_valid(create_player_panel):
		create_player_panel.show()
	
	if is_instance_valid(lobby_panel):
		lobby_panel.hide()
	
	await get_tree().create_timer(0.15).timeout
	
	Fusion.disconnect_from_photon()


func _select_level(level: PackedScene):
	level_to_load = level
	print("Selected level:", level.resource_path)


func _on_change_level():
	lobby_panel.hide()
	levels_panel.show()


func _on_load_level():
	if not Fusion.is_master_client():
		return
	
	if (selected_game_mode == 1 or selected_game_mode == 2) and not are_teams_valid():
		print("Cannot start this team-based game mode. Teams are not valid.")
		return
	
	print("Starting Game Mode: ", _get_game_mode_name())
	
	Fusion.load_scene(level_to_load)
	Fusion.get_room().open = false


func _on_back_to_lobby():
	lobby_panel.show()
	levels_panel.hide()


func _on_connection_failed(error: String) -> void:
	_error = error
	_update_status()
	_fit_error_text()
	connect_button.text = "Disconnect"


func _on_connection_status_changed(status: int) -> void:
	if status == Fusion.STATUS_DISCONNECTED:
		get_tree().reload_current_scene()
	else:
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


func _reset_status_font():
	status_label.label_settings.font_size = default_status_font_size


func _fit_error_text():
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
