extends Node3D

@onready var name_tag: Label3D = $Head/NameTag
@onready var hat: MeshInstance3D = $Head/Hat
@onready var backpack: MeshInstance3D = $Body/Backpack

var data = PlayerData.player_options[PlayerData.selected_index]

func _ready() -> void:
	hat.current_frame = PlayerData.selected_index
	backpack.current_frame = PlayerData.selected_index
	
	name_tag.modulate = data["color"]
	name_tag.text = PlayerData.nickname
	
	# Changes outline when Black color is chosen for player
	if name_tag.modulate == Color("211d25"):
		name_tag.outline_modulate = Color.BLACK
