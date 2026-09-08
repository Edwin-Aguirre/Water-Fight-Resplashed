extends Node3D

@onready var name_tag: Label3D = $Head/NameTag
@onready var hat: MeshInstance3D = $Head/Hat
@onready var backpack: MeshInstance3D = $Body/Backpack
@onready var player: Player = get_parent()

func _ready() -> void:
	update_appearance()

func update_appearance() -> void:
	var data = PlayerData.player_options[player.network_icon]

	hat.current_frame = player.network_icon
	backpack.current_frame = player.network_icon

	name_tag.modulate = data["color"]
	name_tag.text = player.network_name

	# Changes outline when Black color is chosen for player
	if name_tag.modulate == Color("211d25"):
		name_tag.outline_modulate = Color.BLACK
