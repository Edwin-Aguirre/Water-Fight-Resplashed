class_name Flag
extends Node3D

@export var team_id: int = 0

@onready var flag_mesh: MeshInstance3D = %Flag
@onready var pickup_area: Area3D = %PickupArea
@onready var capture_area: Area3D = %CaptureArea
@onready var ring: MeshInstance3D = %Ring
@onready var score_label: Label3D = %ScoreLabel

var can_pickup: bool = true
var base_parent: Node
var returning_to_base: bool = false
var is_carried: bool = false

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
	capture_area.body_entered.connect(_on_capture_area_body_entered)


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
	update_ctf_score_display()


func update_score_label(text: String, color: Color) -> void:
	var score_labels = [score_label] + score_label.get_children()

	for label in score_labels:
		if label is Label3D:
			label.modulate = color
			label.text = text

			if color == Color("211d25"):
				label.outline_modulate = Color.BLACK


func update_ctf_score_display() -> void:
	var game_manager := get_tree().get_first_node_in_group("GameManager")

	if game_manager == null:
		return

	var score: int = game_manager.ctf_team_scores.get(team_id, 0)
	var points_to_win: int = game_manager.ctf_points_to_win

	var data = PlayerData.player_options[team_id]

	update_score_label(
		str(score) + "/" + str(points_to_win),
		data["color"]
	)


# =========================
# Flag Pickup
# =========================

func _on_pickup_area_body_entered(body: Node3D) -> void:
	if not can_pickup:
		return

	if is_carried:
		score_label.hide()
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
	
	is_carried = false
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
	is_carried = false
	ring.hide()
	score_label.show()
	dropped_time = 0.0
	can_pickup = false
	returning_to_base = true
	set_capture_area_enabled(false)

	# Reparent after the physics callback has finished.
	call_deferred("_return_to_base_deferred")


func _return_to_base_deferred() -> void:
	# Remember where the flag currently is in the world.
	var start_position := global_position

	# Reparent back to the Flags node.
	reparent(base_parent, true)

	# Start from the same world position.
	global_position = start_position

	# Raise the flag slightly while it travels.
	var travel_position := global_position.lerp(
		global_position + (base_parent.to_global(base_position) - global_position),
		1.0
	)

	travel_position.y += 0.25

	var tween := create_tween()

	# =========================
	# Fly Toward Base
	# =========================

	tween.tween_property(
		self,
		"global_position",
		travel_position,
		0.7
	).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)

	# =========================
	# Settle Onto Flagpole
	# =========================

	tween.tween_property(
		self,
		"global_position",
		base_parent.to_global(base_position),
		0.4
	).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

	tween.parallel().tween_property(
		self,
		"rotation",
		base_rotation,
		0.7
	).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)

	await tween.finished

	returning_to_base = false
	set_capture_area_enabled(true)
	can_pickup = true


# =========================
# Temporary Pickup Lock
# =========================

func disable_pickup_temporarily() -> void:
	can_pickup = false

	await get_tree().create_timer(0.5).timeout

	can_pickup = true


func set_capture_area_enabled(enabled: bool) -> void:
	capture_area.set_deferred("monitoring", enabled)
	capture_area.set_deferred("monitorable", enabled)


func _on_capture_area_body_entered(body: Node3D) -> void:
	if not body is Player:
		return

	var player: Player = body
	
	if not player.fusion_replicator.has_authority():
		return

	# Only the player's own team base can capture.
	if player.network_icon != team_id:
		return

	# Player must be carrying the enemy flag.
	if player.network_carrying_flag == -1:
		return

	# The player's own flag must be at its base.
	if is_dropped:
		return

	# Make sure the flag being carried is actually the enemy flag.
	if player.network_carrying_flag == team_id:
		return

	print(
	"================================"
	)
	print(
		"VALID CTF CAPTURE!"
	)
	print(
		"Player: ",
		player.network_name
	)
	print(
		"Scoring Team: ",
		team_id
	)
	print(
		"Captured Flag Team: ",
		player.network_carrying_flag
	)
	print(
		"================================"
	)

	var captured_flag_team := player.network_carrying_flag

	# Return the captured flag to its own base for everyone.
	Fusion.rpc(
		player.return_ctf_flag_to_base,
		captured_flag_team
	)

	# Remove the flag from the player's back.
	player.network_carrying_flag = -1
	
	var game_manager := get_tree().get_first_node_in_group("GameManager")

	if game_manager != null:
		game_manager.declare_ctf_score(
			team_id,
			player.network_name
		)

func set_flag_active(active: bool) -> void:
	if active:
		pickup_area.set_deferred("monitoring", true)
		pickup_area.set_deferred("monitorable", true)

		capture_area.set_deferred("monitoring", true)
		capture_area.set_deferred("monitorable", true)
	else:
		pickup_area.set_deferred("monitoring", false)
		pickup_area.set_deferred("monitorable", false)

		capture_area.set_deferred("monitoring", false)
		capture_area.set_deferred("monitorable", false)
