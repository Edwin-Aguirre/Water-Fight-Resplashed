class_name Flag
extends Node3D

@export var team_id: int = 0

@onready var flag_mesh: MeshInstance3D = %Flag

func _ready() -> void:
	add_to_group("CTFFlag")
	update_appearance()

func update_appearance() -> void:
	flag_mesh.current_frame = team_id
