class_name Flag
extends Node3D

@export var team_id: int = 0

@onready var flag_mesh: MeshInstance3D = %Flag
@onready var pickup_area: Area3D = %PickupArea

var can_pickup: bool = true

# =========================
# Dropped Flag Animation
# =========================
var is_dropped: bool = false
var dropped_time: float = 0.0
var dropped_base_y: float = 0.0

const DROP_SPIN_SPEED: float = 2.0
const DROP_BOB_HEIGHT: float = 0.08
const DROP_BOB_SPEED: float = 2.0


func _ready() -> void:
	add_to_group("CTFFlag")

	update_appearance()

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


# =========================
# Dropped Flag Animation
# =========================

func start_dropped_animation() -> void:
	if is_dropped:
		return

	is_dropped = true
	dropped_time = 0.0
	dropped_base_y = position.y


func stop_dropped_animation() -> void:
	is_dropped = false
	dropped_time = 0.0
	rotation = Vector3.ZERO


# =========================
# Temporary Pickup Lock
# =========================

func disable_pickup_temporarily() -> void:
	can_pickup = false

	await get_tree().create_timer(0.5).timeout

	can_pickup = true
