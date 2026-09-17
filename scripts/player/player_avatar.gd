extends MarginContainer

@onready var nickname_label: Label = %NicknameLabel
@onready var player_icon: TextureRect = %PlayerIcon
@onready var left_button: Button = %LeftButton
@onready var right_button: Button = %RightButton
@onready var fusion_replicator: FusionSharedReplicator = $FusionReplicator
@onready var host_label: Label = %HostLabel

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

	if fusion_replicator.has_authority():
		is_host = Fusion.is_master_client()
		network_icon = PlayerData.selected_index

	update_icon()
	update_buttons()
	update_host_label()

	if Fusion.is_in_room():
		nickname_label.show()

	left_button.pressed.connect(_on_left_button_pressed)
	right_button.pressed.connect(_on_right_button_pressed)

func update_buttons():
	if fusion_replicator.has_authority():
		left_button.show()
		right_button.show()
	else:
		left_button.hide()
		right_button.hide()

func update_icon():
	var data = PlayerData.player_options[network_icon]
	player_icon.texture = data["icon"]

func update_host_label():
	# If this avatar belongs to the host AND it is not my local avatar -> show it!
	if is_host and not fusion_replicator.has_authority():
		host_label.show()
	else:
		host_label.hide()

func _on_player_left(_peer_id: int, _is_inactive: bool = false) -> void:
	# If the host leaves, Photon auto-assigns a new one. 
	# If that happens to be us, tell everyone!
	if fusion_replicator.has_authority():
		is_host = Fusion.is_master_client()

func _on_left_button_pressed():
	var new_icon = network_icon - 1
	
	if new_icon < 0:
		new_icon = PlayerData.player_options.size() - 1
	
	network_icon = new_icon
	
	if is_bot:
		BotData.bots[bot_data_index]["selected_index"] = new_icon
	else:
		PlayerData.selected_index = new_icon
	
	_update_lobby_start_button()


func _on_right_button_pressed():
	var new_icon = network_icon + 1
	
	if new_icon >= PlayerData.player_options.size():
		new_icon = 0
	
	network_icon = new_icon
	
	if is_bot:
		BotData.bots[bot_data_index]["selected_index"] = new_icon
	else:
		PlayerData.selected_index = new_icon
	
	_update_lobby_start_button()


func _update_lobby_start_button():
	var lobby = get_tree().get_first_node_in_group("Lobby")
	
	if lobby != null and lobby.has_method("update_start_game_button"):
		lobby.update_start_game_button()
