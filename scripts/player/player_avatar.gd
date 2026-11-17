extends MarginContainer

@onready var nickname_label: Label = %NicknameLabel
@onready var player_icon: TextureRect = %PlayerIcon
@onready var left_button: Button = %LeftButton
@onready var right_button: Button = %RightButton
@onready var fusion_replicator: FusionSharedReplicator = $FusionReplicator
@onready var host_label: Label = %HostLabel

@onready var preview_character: Node3D = %PlayerCharacter
@onready var preview_hat: MeshInstance3D = preview_character.get_node("Head/Hat")
@onready var preview_backpack: MeshInstance3D = preview_character.get_node("Body/Backpack")

var _network_icon: int = 0
var network_icon: int:
	get:
		return _network_icon
	set(value):
		_network_icon = value
		update_icon()

var _network_name: String = ""
var network_name: String:
	get:
		return _network_name
	set(value):
		_network_name = value
		nickname_label.text = network_name

var _is_host: bool = false
var is_host: bool:
	get:
		return _is_host
	set(value):
		_is_host = value
		update_host_label()

var _is_bot: bool = false
var is_bot: bool:
	get:
		return _is_bot
	set(value):
		_is_bot = value

var bot_data_index: int = -1


func _ready() -> void:
	add_to_group("PlayerAvatar")
	host_label.hide()

	Fusion.player_left.connect(_on_player_left)
	fusion_replicator.authority_changed.connect(_on_authority_changed)

	if fusion_replicator.has_authority():
		is_host = Fusion.is_master_client()
		network_icon = PlayerData.selected_index

	update_icon()
	update_buttons()
	update_host_label()

	if Fusion.is_in_room():
		nickname_label.show()
		UIPopTween.pop_in(self)

	left_button.pressed.connect(_on_left_button_pressed)
	right_button.pressed.connect(_on_right_button_pressed)

func _on_authority_changed(_has_authority: bool) -> void:
	update_buttons()

@rpc("any_peer", "call_local", "reliable")
func play_leave_animation() -> void:
	UIPopTween.pop_out(self)

func update_buttons() -> void:
	if fusion_replicator.has_authority():
		left_button.show()
		right_button.show()
	else:
		left_button.hide()
		right_button.hide()

	call_deferred("update_focus_neighbors")


func update_icon() -> void:
	if not is_node_ready():
		return
	
	preview_hat.current_frame = network_icon
	preview_backpack.current_frame = network_icon
	UIPopTween.pop_in(player_icon)
	update_local_joy_light()

func update_host_label() -> void:
	if is_host and not fusion_replicator.has_authority():
		host_label.show()
	else:
		host_label.hide()


func _on_player_left(_peer_id: int, _is_inactive: bool = false) -> void:
	await get_tree().process_frame

	# The new host should claim existing bots.
	if Fusion.is_master_client() and is_bot:
		if not fusion_replicator.has_authority():
			fusion_replicator.want_authority(true)

	# Update the buttons based on actual authority.
	update_buttons()

	# Update the host label for this player's own avatar.
	if fusion_replicator.has_authority():
		is_host = Fusion.is_master_client()


func _on_left_button_pressed() -> void:
	var new_icon = network_icon - 1

	if new_icon < 0:
		new_icon = PlayerData.player_options.size() - 1

	network_icon = new_icon

	_save_selected_icon(new_icon)

	_update_lobby_start_button()


func _on_right_button_pressed() -> void:
	var new_icon = network_icon + 1

	if new_icon >= PlayerData.player_options.size():
		new_icon = 0

	network_icon = new_icon

	_save_selected_icon(new_icon)

	_update_lobby_start_button()


func _update_lobby_start_button() -> void:
	var lobby = get_tree().get_first_node_in_group("Lobby")

	if lobby != null and lobby.has_method("update_start_game_button"):
		lobby.update_start_game_button()


func _save_selected_icon(new_icon: int) -> void:
	if not is_bot:
		PlayerData.selected_index = new_icon
		return

	# Check whether this bot's current data index is valid.
	var index := bot_data_index

	if (
		index < 0
		or index >= BotData.bots.size()
		or BotData.bots[index].get("nickname", "") != network_name
	):
		# Rebuild the local bot data if the index is missing or outdated.
		_rebuild_bot_data()
		index = bot_data_index

	if index >= 0 and index < BotData.bots.size():
		BotData.bots[index]["selected_index"] = new_icon

	# Save updated bot colors to room properties.
		var room = Fusion.get_room()

		if room != null and Fusion.is_master_client():
			room.set_properties({
				"bot_data": JSON.stringify(BotData.bots)
			})
	else:
		push_warning(
			"Could not find BotData entry for: " + network_name
		)


func _rebuild_bot_data() -> void:
	var bot_avatars: Array = []

	for avatar in get_tree().get_nodes_in_group("PlayerAvatar"):
		if not is_instance_valid(avatar):
			continue

		if avatar.is_queued_for_deletion() or not avatar.is_bot:
			continue

		bot_avatars.append(avatar)

	# Keep bot indices in a consistent order.
	bot_avatars.sort_custom(
		func(a, b):
			return a.network_name < b.network_name
	)

	BotData.bots.clear()

	for avatar in bot_avatars:
		avatar.bot_data_index = BotData.bots.size()

		BotData.bots.append({
			"nickname": avatar.network_name,
			"selected_index": avatar.network_icon
		})


func update_focus_neighbors() -> void:
	var parent_container := get_parent()

	if not parent_container is HBoxContainer:
		return

	var avatars: Array = []

	for child in parent_container.get_children():
		if not child.is_in_group("PlayerAvatar"):
			continue

		if child.is_queued_for_deletion():
			continue

		if not child.is_visible_in_tree():
			continue

		if not child.left_button.visible or not child.right_button.visible:
			continue

		avatars.append(child)

	for i in range(avatars.size()):
		var avatar = avatars[i]
		var left: Button = avatar.left_button
		var right: Button = avatar.right_button

		# Connect the two arrows on the same avatar.
		left.focus_neighbor_right = left.get_path_to(right)
		right.focus_neighbor_left = right.get_path_to(left)

		# Default to staying on the current button at the ends.
		left.focus_neighbor_left = NodePath(".")
		right.focus_neighbor_right = NodePath(".")

		# Connect this avatar to the next avatar.
		if i + 1 < avatars.size():
			var next_avatar = avatars[i + 1]

			# Moving right goes to the next avatar's left arrow.
			right.focus_neighbor_right = \
				right.get_path_to(next_avatar.left_button)

			# Moving left returns to this avatar's right arrow.
			next_avatar.left_button.focus_neighbor_left = \
				next_avatar.left_button.get_path_to(right)

		# Connect this avatar to the previous avatar.
		if i > 0:
			var previous_avatar = avatars[i - 1]

			# Moving left goes to the previous avatar's right arrow.
			left.focus_neighbor_left = \
				left.get_path_to(previous_avatar.right_button)

			# Moving right returns to this avatar's left arrow.
			previous_avatar.right_button.focus_neighbor_right = \
				previous_avatar.right_button.get_path_to(left)


func update_local_joy_light() -> void:
	if not fusion_replicator.has_authority() or is_bot:
		return

	var color: Color = PlayerData.player_options[network_icon]["color"]
	InputManager.set_joy_light_color(color)
