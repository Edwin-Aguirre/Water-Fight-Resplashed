class_name Flag
extends Node3D

@export var team_id: int = 0

@onready var flag_mesh: MeshInstance3D = %Flag
@onready var pickup_area: Area3D = %PickupArea
@onready var ring: MeshInstance3D = $Ring

var can_pickup: bool = true
var base_parent: Node

# =========================
# Dropped Flag Animation
# =========================

var is_dropped: bool = false
var dropped_time: float = 0.0
var dropped_base_y: float = 0.0

var base_position: Vector3
var base_rotation: Vector3

const DROP_SPIN_SPEED: float = 2.0
const DROP_BOB_HEIGHT: float = 0.08
const DROP_BOB_SPEED: float = 2.0


func _ready() -> void:
	add_to_group("CTFFlag")

	update_appearance()

	base_position = position
	base_rotation = rotation
	base_parent = get_parent()

	pickup_area.body_entered.connect(_on_pickup_area_body_entered)


func _process(delta: float) -> void:
	if not is_dropped:
		return

	dropped_time += delta

	# =========================
	# Continuous Spin
	# =========================

	rotation.y += DROP_SPIN_SPEED * delta

	# =========================
	# Gentle Bobbing
	# =========================

	position.y = dropped_base_y + sin(dropped_time * DROP_BOB_SPEED) * DROP_BOB_HEIGHT


# =========================
# Flag Appearance
# =========================

func update_appearance() -> void:
	var data = PlayerData.player_options[team_id]

	var material = ring.get_active_material(0).duplicate() as StandardMaterial3D
	material.albedo_color = data["color"]

	ring.material_override = material
	ring.hide()

	flag_mesh.current_frame = team_id


# =========================
# Flag Pickup
# =========================

func _on_pickup_area_body_entered(body: Node3D) -> void:
	if not can_pickup:
		return

	if not body is Player:
		return

	var player: Player = body

	# =========================
	# Same Team
	# =========================

	if player.network_icon == team_id:
		if is_dropped and player.fusion_replicator.has_authority():
			Fusion.rpc(
				player.return_ctf_flag_to_base,
				team_id
			)

		return

	# =========================
	# Enemy Team
	# =========================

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


# =========================
# Dropped Flag Animation
# =========================

func start_dropped_animation() -> void:
	if is_dropped:
		return

	is_dropped = true
	ring.show()
	dropped_time = 0.0
	dropped_base_y = position.y


func stop_dropped_animation() -> void:
	is_dropped = false
	ring.hide()
	dropped_time = 0.0
	rotation = Vector3.ZERO


# =========================
# Return Flag To Base
# =========================

func return_to_base() -> void:
	is_dropped = false
	ring.hide()
	dropped_time = 0.0
	can_pickup = false

	# Reparent after the physics callback has finished.
	call_deferred("_return_to_base_deferred")


func _return_to_base_deferred() -> void:
	reparent(base_parent, false)

	var tween := create_tween()

	tween.tween_property(
		self,
		"position",
		base_position,
		0.5
	).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)

	tween.parallel().tween_property(
		self,
		"rotation",
		base_rotation,
		0.5
	).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)

	await tween.finished

	can_pickup = true


# =========================
# Temporary Pickup Lock
# =========================

func disable_pickup_temporarily() -> void:
	can_pickup = false

	await get_tree().create_timer(0.5).timeout

	can_pickup = true
