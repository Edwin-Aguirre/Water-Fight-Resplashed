class_name Flag
extends Node3D

@export var team_id: int = 0

@onready var flag_mesh: MeshInstance3D = %Flag
@onready var pickup_area: Area3D = %PickupArea
@onready var capture_area: Area3D = %CaptureArea
@onready var ring: MeshInstance3D = %Ring
@onready var capture_ring: MeshInstance3D = %CaptureRing
@onready var score_label: Label3D = %ScoreLabel
@onready var capture_particles: GPUParticles3D = $CaptureParticles

var can_pickup: bool = true
var base_parent: Node
var returning_to_base: bool = false
var is_carried: bool = false

# =========================
# Capture Progress
# =========================

var capture_ring_material: ShaderMaterial
var capture_player: Player = null
var capture_draining: bool = false

const CAPTURE_DURATION: float = 5.0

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
	capture_area.body_exited.connect(_on_capture_area_body_exited)


func _process(delta: float) -> void:
	# =========================
	# Capture Progress
	# =========================

	# Only the player who has authority over the
	# capturing player should change the networked value.
	if capture_player != null:
		if capture_player.fusion_replicator.has_authority():

			if not is_instance_valid(capture_player):
				capture_player = null
				capture_draining = false
			else:
				if capture_draining:
					# Player left the capture area.
					capture_player.network_capture_progress -= (
						delta / CAPTURE_DURATION
					)

					capture_player.network_capture_progress = clamp(
						capture_player.network_capture_progress,
						0.0,
						1.0
					)

					if capture_player.network_capture_progress <= 0.0:
						capture_player.network_capture_progress = 0.0
						# Keep draining mode active.
						# The player must re-enter the capture area
						# before progress can start filling again.
						capture_draining = true
				else:
					# Player is inside the capture area.
					capture_player.network_capture_progress += (
						delta / CAPTURE_DURATION
					)

					capture_player.network_capture_progress = clamp(
						capture_player.network_capture_progress,
						0.0,
						1.0
					)

					if capture_player.network_capture_progress >= 1.0:
						complete_capture()

	# =========================
	# Display Networked Progress
	# =========================

	update_capture_ring_from_network()

	# =========================
	# Dropped Flag Animation
	# =========================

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

	position.y = dropped_base_y + sin(
		dropped_time * DROP_BOB_SPEED
	) * DROP_BOB_HEIGHT


# =========================
# Display Networked Capture
# =========================

func update_capture_ring_from_network() -> void:
	if capture_ring_material == null:
		return

	var players := get_tree().get_nodes_in_group("Player")

	for player in players:
		if not player is Player:
			continue

		# This flag belongs to this player's team.
		if player.network_icon != team_id:
			continue

		# Player must be carrying an enemy flag.
		if player.network_carrying_flag == -1:
			continue

		if player.network_carrying_flag == team_id:
			continue

		var progress: float = player.network_capture_progress

		capture_ring_material.set_shader_parameter(
			"progress",
			progress
		)

		# Show the ring while there is capture progress.
		# Also keep it visible at 0 so it is ready for the
		# next capture.
		if not is_carried and not returning_to_base:
			capture_ring.show()

		return

	# Nobody on this team is currently carrying an enemy flag.
	if not is_carried and not returning_to_base:
		capture_ring_material.set_shader_parameter(
			"progress",
			0.0
		)


# =========================
# Flag Appearance
# =========================

func update_appearance() -> void:
	var data = PlayerData.player_options[team_id]

	# Create a unique material for this flag's capture ring.
	capture_ring_material = capture_ring.get_active_material(0).duplicate() as ShaderMaterial
	capture_ring.material_override = capture_ring_material

	capture_ring_material.set_shader_parameter("progress", 0.0)
	capture_ring_material.set_shader_parameter("filled_color", data["color"])

	var material = ring.get_active_material(0).duplicate() as StandardMaterial3D
	material.albedo_color = data["color"]
	
	var particle_color = capture_particles.material_override.duplicate() as StandardMaterial3D
	capture_particles.material_override = particle_color
	particle_color.albedo_color = data["color"]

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
		capture_ring.hide()
		return

	if not body is Player:
		return

	var player: Player = body
	
	InputManager.vibrate_player(player, 0.5, 0, 0.1)

	# =========================
	# Same Team
	# =========================

	if player.network_icon == team_id:
		InputManager.stop_controller_vibration()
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
	AudioManager.play_sfx(AudioManager.FLAG)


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
	capture_ring.show()
	dropped_time = 0.0
	can_pickup = false
	returning_to_base = true

	# Reset capture state.
	capture_player = null
	capture_draining = false

	# Reset the networked capture progress.
	for player in get_tree().get_nodes_in_group("Player"):
		if not player is Player:
			continue

		if player.network_icon != team_id:
			continue

		if player.network_capture_progress != 0.0:
			if player.fusion_replicator.has_authority():
				player.network_capture_progress = 0.0

	if capture_ring_material != null:
		capture_ring_material.set_shader_parameter(
			"progress",
			0.0
		)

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

	# Reset the visual progress.
	if capture_ring_material != null:
		capture_ring_material.set_shader_parameter(
			"progress",
			0.0
		)

	capture_ring.show()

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


# =========================
# Capture Area
# =========================

func _on_capture_area_body_entered(body: Node3D) -> void:
	if not body is Player:
		return

	var player: Player = body

	if not player.fusion_replicator.has_authority():
		return

	# Only the player's own team base can capture.
	if player.network_icon != team_id:
		return

	# Player must be carrying a flag.
	if player.network_carrying_flag == -1:
		return

	# The player's own flag must be at its base.
	if is_dropped:
		return

	# Make sure the carried flag is actually an enemy flag.
	if player.network_carrying_flag == team_id:
		return

	# Start or resume capturing.
	capture_player = player
	capture_draining = false


func _on_capture_area_body_exited(body: Node3D) -> void:
	if not body is Player:
		return

	if body != capture_player:
		return

	# Keep capture_player assigned while draining.
	# This allows the same networked property to decrease.
	capture_draining = true


func play_capture_particles_local() -> void:
	capture_particles.restart()
	capture_particles.emitting = true


# =========================
# Complete Capture
# =========================
func complete_capture() -> void:
	if capture_player == null:
		return

	var player: Player = capture_player
	
	InputManager.vibrate_player(capture_player, 0.5, 0.25, 0.1)

	# Make sure the player is still valid.
	if not is_instance_valid(player):
		capture_player = null
		capture_draining = false
		return

	# Make sure the player is still carrying an enemy flag.
	if player.network_carrying_flag == -1:
		player.network_capture_progress = 0.0
		capture_player = null
		capture_draining = false
		return

	var captured_flag_team := player.network_carrying_flag

	AudioManager.play_sfx(AudioManager.FLAG_CAPTURE)

	# Play capture particles for everyone.
	Fusion.rpc(
		player.play_ctf_capture_particles,
		team_id
	)

	# Reset capture progress.
	player.network_capture_progress = 0.0

	# Stop capturing.
	capture_player = null
	capture_draining = false

	# Return the captured flag to its base for everyone.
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


# =========================
# Flag Active State
# =========================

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
