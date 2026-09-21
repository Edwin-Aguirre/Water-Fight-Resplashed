class_name Player
extends CharacterBody3D

# =========================
# Movement
# =========================
@export_group("Movement")
@export var base_move_speed: float = 5.0
@export var base_acceleration: float = 10.0
@export var rotation_speed: float = 10.0
@export var remote_rotation_smoothing: float = 8.0

var move_speed: float
var acceleration: float

# =========================
# Lean
# =========================
@export_group("Lean")
@export var side_lean_angle: float = 12.0
@export var forward_lean_angle: float = 8.0
@export var lean_speed: float = 8.0

# =========================
# Projectile
# =========================
var waterballoon_spawner: FusionSpawner
var extra_projectiles: int = 0
var throw_force_bonus: float = 0.0
var arc_height_bonus: float = 0.0
var splash_size_bonus: Vector3 = Vector3.ZERO

# =========================
# Nodes
# =========================
@onready var player_character: Node3D = $PlayerCharacter
@onready var animation_player: AnimationPlayer = $PlayerCharacter/AnimationPlayer
@onready var throw_point: Marker3D = $PlayerCharacter/RightArm/ThrowPoint
@onready var fusion_replicator: FusionSharedReplicator = $FusionReplicator

# =========================
# State
# =========================
var move_input: Vector2
var move_direction: Vector3
var last_movement_direction: Vector3 = Vector3.BACK

var is_throwing := false
var is_dead := false
var is_on_mount := false
var mount_started := false
var mount_idle_ready := false

var is_bot: bool = false
var bot_direction := Vector2(0, 1)
var bot_direction_timer := 0.0
var bot_stuck_timer := 0.0
var bot_target: Player = null
var bot_target_update_timer := 0.0
var bot_throw_cooldown := 0.0
var bot_danger_radius: float = 2.0
var bot_danger_detected := false
var bot_detection_range: float = 5.0
var bot_stopping_to_throw := false
var bot_powerup_target: Node3D = null
var bot_powerup_detection_range: float = 3.0

@export var bot_attack_range: float = 3.0

# =========================
# Networked Animation
# =========================
var _current_anim: String = ""

var current_anim: String:
	get:
		return _current_anim
	set(value):
		if _current_anim == value:
			return
		_current_anim = value
		animation_player.play(value, 0.15)

# =========================
# Networked Rotation
# =========================
var _network_rotation: float = 0.0

var network_rotation: float:
	get:
		return _network_rotation
	set(value):
		_network_rotation = value

# =========================
# Networked Leaning
# =========================
var _network_lean: Vector2 = Vector2.ZERO

var network_lean: Vector2:
	get:
		return _network_lean
	set(value):
		_network_lean = value

var _network_name: String = ""

var network_name: String:
	get:
		return _network_name
	set(value):
		_network_name = value

var _network_icon: int = 0

var network_icon: int:
	get:
		return _network_icon
	set(value):
		_network_icon = value

# =========================
# Ready
# =========================
func _ready():
	# Give this Player their own copy of the animation library.
	var animation_library = animation_player.get_animation_library("")
	
	if animation_library:
		var unique_library = animation_library.duplicate(true)
		
		animation_player.remove_animation_library("")
		animation_player.add_animation_library("", unique_library)

	if fusion_replicator.has_authority():
		SignalHub.emit_get_player(self)
		network_name = PlayerData.nickname
		network_icon = PlayerData.selected_index

	move_speed = base_move_speed
	acceleration = base_acceleration

	animation_player.animation_finished.connect(_on_animation_finished)

	waterballoon_spawner = get_tree().get_first_node_in_group("WaterballoonSpawner")

# =========================
# Remote smoothing
# =========================
func _process(delta: float) -> void:
	if not fusion_replicator.has_authority():
		player_character.rotation.y = lerp_angle(
			player_character.rotation.y,
			network_rotation,
			remote_rotation_smoothing * delta
		)

		player_character.rotation.x = lerp(
			player_character.rotation.x,
			network_lean.x,
			remote_rotation_smoothing * delta
		)

		player_character.rotation.z = lerp(
			player_character.rotation.z,
			network_lean.y,
			remote_rotation_smoothing * delta
		)

# =========================
# Physics
# =========================
func _physics_process(delta: float) -> void:
	if not fusion_replicator.has_authority():
		return

	if is_dead:
		return

	if is_bot:
		_handle_bot_movement()
	else:
		_handle_input()

	_handle_movement(delta)
	move_and_slide()
	_handle_rotation(delta)
	_handle_lean(delta)
	_handle_animations()

func _handle_bot_movement() -> void:
	_check_bot_danger()

	if bot_danger_detected:
		if _avoid_bot_danger():
			return

	# Stay completely stopped while throwing.
	if is_throwing:
		move_direction = Vector3.ZERO
		move_input = Vector2.ZERO
		return

	bot_target_update_timer -= get_physics_process_delta_time()

	if bot_target_update_timer <= 0.0:
		_find_bot_target()
		_find_bot_powerup()

		bot_target_update_timer = 1.0

	# =========================
	# Powerup Target
	# =========================
	if bot_powerup_target and is_instance_valid(bot_powerup_target):
		var direction_to_powerup := global_position.direction_to(
			bot_powerup_target.global_position
		)

		direction_to_powerup.y = 0.0

		if direction_to_powerup.length() > 0.0:
			move_direction = direction_to_powerup.normalized()
			last_movement_direction = move_direction

			var forward = global_basis.z
			var right = global_basis.x

			move_input = Vector2(
				move_direction.dot(right),
				move_direction.dot(forward)
			).normalized()

		# Check if the bot is stuck while trying to reach a powerup.
		if velocity.length() < 0.1:
			bot_stuck_timer += get_physics_process_delta_time()
		else:
			bot_stuck_timer = 0.0

		# Throw a balloon if stuck for half a second.
		if bot_stuck_timer > 0.5:
			if not is_throwing:
				throw()

			bot_stuck_timer = 0.0

		return

	# =========================
	# Player Target
	# =========================
	if bot_target:
		var direction_to_target := global_position.direction_to(
			bot_target.global_position
		)

		direction_to_target.y = 0.0

		var distance_to_target := global_position.distance_to(
			bot_target.global_position
		)

		if distance_to_target <= bot_attack_range:
			move_input = Vector2.ZERO
			move_direction = Vector3.ZERO

			bot_throw_cooldown -= get_physics_process_delta_time()

			if bot_throw_cooldown <= 0.0 and not is_throwing:
				if velocity.length() < 0.1:
					bot_throw_cooldown = 2.0
					throw()

			return

		direction_to_target = direction_to_target.normalized()

		var forward = global_basis.z
		var right = global_basis.x

		var forward_amount = direction_to_target.dot(forward)
		var right_amount = direction_to_target.dot(right)

		move_input = Vector2(
			right_amount,
			forward_amount
		).normalized()

		move_direction = direction_to_target

		if move_direction.length() > 0.2:
			last_movement_direction = move_direction

	else:
		# No target found, so continue wandering.
		if bot_stopping_to_throw:
			move_direction = Vector3.ZERO
			move_input = Vector2.ZERO

			# Wait until the bot has actually stopped.
			if velocity.length() < 0.1:
				bot_stopping_to_throw = false
				bot_throw_cooldown = 2.5
				throw()

		else:
			bot_direction_timer -= get_physics_process_delta_time()

			if bot_direction_timer <= 0.0:
				bot_direction = Vector2(
					randf_range(-1.0, 1.0),
					randf_range(-1.0, 1.0)
				).normalized()

				bot_direction_timer = 2.0

			move_input = bot_direction

			var forward = global_basis.z
			var right = global_basis.x

			move_direction = (
				forward * move_input.y
				+ right * move_input.x
			)

			move_direction.y = 0
			move_direction = move_direction.normalized()

			if move_direction.length() > 0.2:
				last_movement_direction = move_direction

			bot_throw_cooldown -= get_physics_process_delta_time()

			if bot_throw_cooldown <= 0.0:
				bot_stopping_to_throw = true
				move_direction = Vector3.ZERO
				move_input = Vector2.ZERO

	# =========================
	# Normal Stuck Detection
	# =========================
	if velocity.length() < 0.1:
		bot_stuck_timer += get_physics_process_delta_time()
	else:
		bot_stuck_timer = 0.0

	if bot_stuck_timer > 0.5:
		bot_direction_timer = 0.0
		bot_stuck_timer = 0.0

func _find_bot_target() -> void:
	var players = get_tree().get_nodes_in_group("Player")
	var closest_player: Player = null
	var closest_distance := INF

	# Check the current game mode.
	var room = Fusion.get_room()
	var game_mode: int = 0

	if room != null:
		game_mode = room.custom_properties.get("game_mode", 0)

	for player in players:
		if player == self:
			continue

		if player.is_dead:
			continue

		# In Team Deathmatch, ignore teammates.
		if game_mode == 1 and player.network_icon == network_icon:
			continue

		var distance = global_position.distance_to(player.global_position)

		if distance > bot_detection_range:
			continue

		if distance < closest_distance:
			closest_distance = distance
			closest_player = player

	bot_target = closest_player

func _find_bot_powerup() -> void:
	var powerups = get_tree().get_nodes_in_group("Powerup")

	var closest_powerup: Node3D = null
	var closest_distance := INF

	for powerup in powerups:
		if not is_instance_valid(powerup):
			continue

		var distance = global_position.distance_to(
			powerup.global_position
		)

		if distance > bot_powerup_detection_range:
			continue

		if distance < closest_distance:
			closest_distance = distance
			closest_powerup = powerup

	bot_powerup_target = closest_powerup

func _check_bot_danger() -> void:
	bot_danger_detected = false

	var dangers = []

	dangers.append_array(
		get_tree().get_nodes_in_group("Waterballoon")
	)

	dangers.append_array(
		get_tree().get_nodes_in_group("Splash")
	)

	for danger in dangers:
		if not is_instance_valid(danger):
			continue

		var distance = global_position.distance_to(
			danger.global_position
		)

		if distance <= bot_danger_radius:
			bot_danger_detected = true
			break

func _avoid_bot_danger() -> bool:
	var dangers = []

	dangers.append_array(
		get_tree().get_nodes_in_group("Waterballoon")
	)

	dangers.append_array(
		get_tree().get_nodes_in_group("Splash")
	)

	var danger_direction := Vector3.ZERO

	for danger in dangers:
		if not is_instance_valid(danger):
			continue

		var distance = global_position.distance_to(
			danger.global_position
		)

		if distance > bot_danger_radius:
			continue

		var away_direction = global_position - danger.global_position
		away_direction.y = 0.0

		if away_direction.length() > 0.0:
			danger_direction += away_direction.normalized()

	if danger_direction.length() == 0.0:
		return false

	danger_direction = danger_direction.normalized()

	move_direction = danger_direction
	last_movement_direction = danger_direction
	move_input = Vector2.ZERO

	return true

# =========================
# Input
# =========================
func _handle_input() -> void:
	if not get_window().has_focus(): #Stops from moving both players for controllers
		return
	move_input = Input.get_vector("move_left", "move_right", "move_up", "move_down")

	var forward = global_basis.z
	var right = global_basis.x

	move_direction = (forward * move_input.y + right * move_input.x)
	move_direction.y = 0
	move_direction = move_direction.normalized()

	if move_direction.length() > 0.2:
		last_movement_direction = move_direction

	if Input.is_action_just_pressed("throw") and velocity.length() < 0.1:
		throw()

# =========================
# Movement
# =========================
func _handle_movement(delta: float) -> void:
	velocity = velocity.move_toward(move_direction * move_speed, acceleration * delta)

# =========================
# Rotation
# =========================
func _handle_rotation(delta: float) -> void:
	var target_angle = Vector3.BACK.signed_angle_to(last_movement_direction, Vector3.UP)

	var new_rot = lerp_angle(
		player_character.rotation.y,
		target_angle,
		rotation_speed * delta
	)

	player_character.rotation.y = new_rot
	network_rotation = new_rot

# =========================
# Lean
# =========================
func _handle_lean(delta: float) -> void:
	var target_side = move_input.x * deg_to_rad(side_lean_angle)
	var speed_ratio = velocity.length() / move_speed
	var target_forward = speed_ratio * deg_to_rad(forward_lean_angle)

	var new_z = lerp(player_character.rotation.z, target_side, lean_speed * delta)
	var new_x = lerp(player_character.rotation.x, target_forward, lean_speed * delta)

	player_character.rotation.z = new_z
	player_character.rotation.x = new_x

	network_lean = Vector2(new_x, new_z)

# =========================
# Animations
# =========================
func _handle_animations() -> void:
	if is_throwing:
		return

	if is_on_mount and mount_started:
		return

	if is_on_mount:
		current_anim = "mount_idle"
		return

	var target_anim := "idle"

	if velocity.length() > 0.1:
		target_anim = "run" if move_speed > 3.5 else "walk"

	current_anim = target_anim

# =========================
# Throw
# =========================
func throw():
	if is_throwing:
		return

	is_throwing = true

	var anim_name := "throw"
	if is_on_mount:
		anim_name = "mount_throw"

	current_anim = anim_name

	await get_tree().create_timer(0.5).timeout
	await spawn_projectiles_burst()

	var anim_length = animation_player.get_animation(anim_name).length
	var remaining_time = anim_length - 0.2
	if remaining_time > 0.0:
		await get_tree().create_timer(remaining_time).timeout

	is_throwing = false

	if is_on_mount:
		mount_idle_ready = true

func spawn_projectiles_burst():
	var total = 1 + extra_projectiles
	var delay = 0.1
	var spread = 15.0

	for i in range(total):
		var t = float(i) / max(total - 1, 1)
		var angle = lerp(-spread, spread, t)

		spawn_single_projectile(angle)

		if i < total - 1:
			await get_tree().create_timer(delay).timeout

func spawn_single_projectile(angle_offset := 0.0):
	if not fusion_replicator.has_authority():
		return

	var projectile = waterballoon_spawner.spawn()

	projectile.thrower = self
	projectile.thrower_team = network_icon

	projectile.global_transform.origin = throw_point.global_transform.origin

	var dir = player_character.basis.z
	dir = dir.rotated(Vector3.UP, deg_to_rad(angle_offset))

	projectile.throw_force += throw_force_bonus
	projectile.arc_height += arc_height_bonus
	projectile.splash_size += splash_size_bonus
	projectile.launch(dir)

# =========================
# Mount
# =========================
func start_mount():
	is_on_mount = true
	mount_started = true
	current_anim = "mount_start"

func _on_animation_finished(anim_name: String) -> void:
	if anim_name == "mount_start":
		mount_started = false
		mount_idle_ready = true

# =========================
# Death
# =========================
func die():
	if is_dead:
		return

	is_dead = true
	Fusion.rpc(death_rpc)

	current_anim = "dead"

	if not is_bot:
		var camera_pivot = get_node_or_null("CameraPivot")

		if camera_pivot != null:
			camera_pivot.start_spectating()

	var particles = player_character.get_node("ParticleExplosion")

	await get_tree().create_timer(1.5).timeout
	particles.emitting = true
	particles.one_shot = true

	await get_tree().create_timer(0.5).timeout
	Fusion.rpc(hide_after_death_rpc)

@rpc("any_peer", "call_local", "reliable")
func death_rpc() -> void:
	is_dead = true

	if Fusion.is_master_client():
		var game_manager := get_tree().get_first_node_in_group("GameManager")

		if game_manager != null and game_manager.match_started and not game_manager.match_over:
			game_manager.check_for_winner()

@rpc("any_peer", "call_local", "reliable")
func hide_after_death_rpc() -> void:
	visible = false
	set_collision_layer_value(1, false)

@rpc("any_peer", "call_local")
func receive_health_ui_rpc(current_health: int, maximum_health: int) -> void:
	var temp_health = PlayerHealth.new()
	temp_health.health = current_health
	temp_health.max_health = maximum_health
	
	SignalHub.emit_get_health(temp_health)

@rpc("any_peer", "call_local")
func receive_powerup_ui_rpc(powerup_name: String, duration: float) -> void:
	if is_bot:
		return

	var temp_powerup = PowerUp.new()
	temp_powerup.name = powerup_name
	temp_powerup.duration = duration
	
	SignalHub.emit_get_powerup(temp_powerup)
