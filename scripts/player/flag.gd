class_name Flag
extends Node3D

@export var team_id: int = 0

@onready var flag_mesh: MeshInstance3D = %Flag
@onready var pickup_area: Area3D = %PickupArea


func _ready() -> void:
	add_to_group("CTFFlag")

	update_appearance()

	pickup_area.body_entered.connect(_on_pickup_area_body_entered)


func update_appearance() -> void:
	flag_mesh.current_frame = team_id


func _on_pickup_area_body_entered(body: Node3D) -> void:
	if not body is Player:
		return

	var player: Player = body

	# Ignore players on the same team.
	if player.network_icon == team_id:
		return

	# Only the player with authority can pick up the flag.
	if not player.fusion_replicator.has_authority():
		return

	# Don't pick up another flag while already carrying one.
	if player.network_carrying_flag != -1:
		return

	player.network_carrying_flag = team_id

	print(
		"FLAG PICKED UP | Player: ",
		player.network_name,
		" | Flag Team: ",
		team_id
	)
