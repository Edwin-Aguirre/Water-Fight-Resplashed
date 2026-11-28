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
@onready var ctf_flag_holder: Node3D = $PlayerCharacter/Body/CTFFlagHolder
@onready var power_up_manager: Node = $PowerUpManager

# =========================
# State
# =========================
var move_input: Vector2
var move_direction: Vector3
var last_movement_direction: Vector3 = Vector3.BACK
var ctf_respawn_position: Vector3

var is_throwing := false
var is_dead := false
var is_on_mount := false
var mount_started := false
var mount_idle_ready := false
var _shield_tween: Tween

# =========================
# Bot AI
# =========================
@export_group("Bot")
@export var is_bot: bool = false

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

var bot_danger_reaction_timer := 0.0
var bot_danger_reaction_delay: float = 0.25

var bot_ctf_update_timer := 0.0
var bot_ctf_objective := ""
var bot_ctf_target_flag: Flag = null
var bot_ctf_target_position := Vector3.ZERO

@export var bot_ctf_flag_detection_range: float = 6.0
@export var bot_ctf_arrival_distance: float = 0.65

# =========================
# Bot Repositioning
# =========================
var bot_repositioning := false
var bot_reposition_timer := 0.0
var bot_reposition_direction := Vector3.ZERO

var bot_progress_timer := 0.0
var bot_last_position := Vector3.ZERO

var bot_attack_throw_count := 0
var bot_attack_reposition_after := 3

# =========================
# Bot Object Throwing
# =========================
var bot_object_throw_timer := 0.0
var bot_object_throw_interval: float = 2.5
var bot_powerup_throw_timer := 0.0
var bot_powerup_throw_interval: float = 2.0

@export var bot_reposition_duration: float = 0.8
@export var bot_reposition_distance: float = 1.5
@export var bot_stuck_time: float = 1.5
@export var bot_min_attack_distance: float = 1.5
@export var bot_attack_range: float = 6.0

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
# Networked CTF Flag
# =========================
var _network_carrying_flag: int = -1

var network_carrying_flag: int:
	get:
		return _network_carrying_flag
	set(value):
		_network_carrying_flag = value

		call_deferred("update_ctf_flag")

# =========================
# Networked CTF Capture Progress
# =========================
var _network_capture_progress: float = 0.0

var network_capture_progress: float:
	get:
		return _network_capture_progress
	set(value):
		_network_capture_progress = value

# =========================
# Ready
# =========================
func _ready():
	var library = animation_player.get_animation_library("")
	if library:
		var unique_library := AnimationLibrary.new()
		for anim_name in library.get_animation_list():
			unique_library.add_animation(anim_name, library.get_animation(anim_name).duplicate(true))
		animation_player.remove_animation_library("")
		animation_player.add_animation_library("", unique_library)

	if fusion_replicator.has_authority():
		SignalHub.emit_get_player(self)
		network_name = PlayerData.nickname
		network_icon = PlayerData.selected_index

	if is_bot:
		bot_last_position = global_position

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

# =========================
# Bot Movement
# =========================
func _handle_bot_movement() -> void:
	var delta := get_physics_process_delta_time()

	# =========================
	# Repositioning
	# =========================
	if _handle_bot_reposition(delta):
		return

	# =========================
	# Danger Detection
	# =========================
	_check_bot_danger()

	if bot_danger_detected:
		bot_danger_reaction_timer += delta

		if bot_danger_reaction_timer >= bot_danger_reaction_delay:
			if _avoid_bot_danger():
				return
	else:
		bot_danger_reaction_timer = 0.0

	# =========================
	# Stay completely stopped while throwing.
	# =========================
	if is_throwing:
		move_direction = Vector3.ZERO
		move_input = Vector2.ZERO
		return

	# =========================
	# Update Targets
	# =========================
	bot_target_update_timer -= delta

	if bot_target_update_timer <= 0.0:
		_find_bot_target()
		_find_bot_powerup()
		bot_target_update_timer = 0.5

	# =========================
	# Check Movement Progress
	# =========================
	var movement_distance := global_position.distance_to(bot_last_position)

	if movement_distance < 0.1:
		bot_progress_timer += delta
	else:
		bot_progress_timer = 0.0
		bot_last_position = global_position

	# Check whether the bot is already inside its capture area.
	var is_capturing_at_base := false

	if bot_ctf_objective == "capture":
		var capture_position := bot_ctf_target_position
		capture_position.y = global_position.y

		is_capturing_at_base = (
			global_position.distance_to(capture_position)
			<= bot_ctf_arrival_distance
		)

	# Don't treat standing in the capture area as being stuck.
	if is_capturing_at_base:
		bot_progress_timer = 0.0
		bot_last_position = global_position

	# Reposition only when genuinely stuck.
	elif bot_progress_timer >= bot_stuck_time:
		_start_bot_reposition()
		return
	
	# =========================
	# CTF Objectives
	# =========================
	if _handle_bot_ctf_objective(delta):
		return

	# =========================
	# Powerup Target
	# =========================
	if bot_powerup_target and is_instance_valid(bot_powerup_target):
		var powerup_distance := global_position.distance_to(
			bot_powerup_target.global_position
		)

		if powerup_distance <= 1.0:
			bot_powerup_target = null
			bot_powerup_throw_timer = 0.0
			bot_progress_timer = 0.0
			bot_last_position = global_position
		else:
			var powerup_direction := global_position.direction_to(
				bot_powerup_target.global_position
			)

			powerup_direction.y = 0.0

			if powerup_direction.length() > 0.1:
				powerup_direction = powerup_direction.normalized()

				move_direction = powerup_direction
				last_movement_direction = powerup_direction

				var powerup_forward := global_basis.z
				var powerup_right := global_basis.x

				move_input = Vector2(
					powerup_direction.dot(powerup_right),
					powerup_direction.dot(powerup_forward)
				).normalized()

				# =========================
				# Throw Toward Powerup
				# =========================
				bot_powerup_throw_timer -= delta

				if bot_powerup_throw_timer <= 0.0 and not is_throwing:
					bot_powerup_throw_timer = bot_powerup_throw_interval

					# Face the direction of the powerup.
					last_movement_direction = powerup_direction

					throw()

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

		# =========================
		# Enemy is too close
		# =========================
		if distance_to_target < bot_min_attack_distance:
			var away_from_target := bot_target.global_position.direction_to(
				global_position
			)

			away_from_target.y = 0.0

			if away_from_target.length() > 0.1:
				away_from_target = away_from_target.normalized()

				move_direction = away_from_target
				last_movement_direction = away_from_target

				var retreat_forward := global_basis.z
				var retreat_right := global_basis.x

				move_input = Vector2(
					move_direction.dot(retreat_right),
					move_direction.dot(retreat_forward)
				).normalized()

			return

		# =========================
		# Enemy is within attack range
		# =========================
		if distance_to_target <= bot_attack_range:
			move_input = Vector2.ZERO
			move_direction = Vector3.ZERO

			# Immediately stop existing movement.
			velocity = Vector3.ZERO

			# Face the enemy.
			if direction_to_target.length() > 0.1:
				last_movement_direction = direction_to_target.normalized()

			bot_throw_cooldown -= delta

			if bot_throw_cooldown <= 0.0 and not is_throwing:
				bot_throw_cooldown = 2.0

				bot_attack_throw_count += 1

				throw()

				# After several attacks from the same position,
				# move to a new angle instead of repeatedly throwing.
				if bot_attack_throw_count >= bot_attack_reposition_after:
					_start_bot_reposition()

			return

		# =========================
		# Enemy is too far away
		# =========================
		direction_to_target = direction_to_target.normalized()

		var chase_forward := global_basis.z
		var chase_right := global_basis.x

		var forward_amount := direction_to_target.dot(chase_forward)
		var right_amount := direction_to_target.dot(chase_right)

		move_input = Vector2(
			right_amount,
			forward_amount
		).normalized()

		move_direction = direction_to_target

		if move_direction.length() > 0.2:
			last_movement_direction = move_direction

		return

	# =========================
	# No Target - Wander
	# =========================
	bot_direction_timer -= delta

	if bot_direction_timer <= 0.0:
		bot_direction = Vector2(
			randf_range(-1.0, 1.0),
			randf_range(-1.0, 1.0)
		).normalized()

		bot_direction_timer = randf_range(1.0, 3.0)

	move_input = bot_direction

	var wander_forward := global_basis.z
	var wander_right := global_basis.x

	move_direction = (
		wander_right * move_input.x +
		wander_forward * move_input.y
	).normalized()

	if move_direction.length() > 0.2:
		last_movement_direction = move_direction

	# =========================
	# Throw At Objects While Wandering
	# =========================
	bot_object_throw_timer -= delta

	if bot_object_throw_timer <= 0.0 and not is_throwing:
		bot_object_throw_timer = bot_object_throw_interval

		throw()

# =========================
# Find Bot Target
# =========================
func _find_bot_target() -> void:
	var players = get_tree().get_nodes_in_group("Player")

	var closest_player: Player = null
	var closest_distance := INF

	var closest_flag_carrier: Player = null
	var closest_carrier_distance := INF

	var room = Fusion.get_room()
	var game_mode: int = 0

	if room != null:
		game_mode = room.custom_properties.get("game_mode", 0)

	for player in players:
		if player == self:
			continue

		if player.is_dead:
			continue

		# Ignore teammates in team-based modes.
		if (game_mode == 1 or game_mode == 2) and player.network_icon == network_icon:
			continue

		var distance := global_position.distance_to(
			player.global_position
		)

		if distance > bot_detection_range:
			continue

		# In CTF, prioritize enemies carrying our team's flag
		# when this bot is carrying an enemy flag.
		if game_mode == 2 and network_carrying_flag != -1:
			if player.network_carrying_flag == network_icon:
				if distance < closest_carrier_distance:
					closest_carrier_distance = distance
					closest_flag_carrier = player

		if distance < closest_distance:
			closest_distance = distance
			closest_player = player

	# Prioritize the enemy flag carrier when appropriate.
	if closest_flag_carrier != null:
		bot_target = closest_flag_carrier
	else:
		bot_target = closest_player

# =========================
# Find Bot Powerup
# =========================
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

# =========================
# Bot CTF Objectives
# =========================

func _handle_bot_ctf_objective(delta: float) -> bool:
	var room = Fusion.get_room()

	# Only use CTF objectives in Capture the Flag.
	if room == null or room.custom_properties.get("game_mode", 0) != 2:
		bot_ctf_objective = ""
		bot_ctf_target_flag = null
		return false

	# Update objectives periodically instead of every frame.
	bot_ctf_update_timer -= delta

	if bot_ctf_update_timer <= 0.0:
		_update_bot_ctf_objective()
		bot_ctf_update_timer = 0.5

	# When carrying a flag, stop pursuing powerups.
	if network_carrying_flag != -1:
		bot_powerup_target = null

		# Attack an opponent carrying our team's flag.
		if is_instance_valid(bot_target):
			if bot_target.network_carrying_flag == network_icon:
				bot_ctf_objective = "attack_flag_carrier"
				return false

	if bot_ctf_objective.is_empty():
		return false

	var target_position := bot_ctf_target_position

	# Follow flags that are still moving in the world.
	# Capture objectives always use the original base position.
	if bot_ctf_objective != "capture":
		if is_instance_valid(bot_ctf_target_flag):
			target_position = bot_ctf_target_flag.global_position

	# Ignore vertical distance when navigating.
	target_position.y = global_position.y

	var direction := global_position.direction_to(target_position)
	var distance := global_position.distance_to(target_position)

	# Stop when close enough to interact with the flag or capture area.
	if distance <= bot_ctf_arrival_distance:
		move_direction = Vector3.ZERO
		move_input = Vector2.ZERO
		velocity = Vector3.ZERO
		return true

	direction.y = 0.0
	direction = direction.normalized()

	move_direction = direction
	last_movement_direction = direction

	var forward := global_basis.z
	var right := global_basis.x

	move_input = Vector2(
		direction.dot(right),
		direction.dot(forward)
	).normalized()

	# Don't throw while returning to our own base to capture.
	if bot_ctf_objective != "capture":
		bot_object_throw_timer -= delta

		if bot_object_throw_timer <= 0.0 and not is_throwing:
			bot_object_throw_timer = bot_object_throw_interval
			throw()

	return true


func _update_bot_ctf_objective() -> void:
	var flags := get_tree().get_nodes_in_group("CTFFlag")

	var own_flag: Flag = null
	var closest_enemy_flag: Flag = null
	var closest_distance := INF

	for node in flags:
		if not node is Flag:
			continue

		var flag: Flag = node

		if flag.team_id == network_icon:
			own_flag = flag
			continue

		# Ignore flags that are already carried or returning.
		if flag.is_carried or flag.returning_to_base:
			continue

		if not flag.can_pickup:
			continue

		var distance := global_position.distance_to(
			flag.global_position
		)

		# Only pursue nearby enemy flags.
		if distance > bot_ctf_flag_detection_range:
			continue

		if distance < closest_distance:
			closest_distance = distance
			closest_enemy_flag = flag

	# ========================================================
	# PRIORITY 1: Recover our own nearby dropped flag.
	# ========================================================

	if own_flag != null and own_flag.is_dropped:
		var own_flag_distance := global_position.distance_to(
			own_flag.global_position
		)

		if own_flag_distance <= bot_ctf_flag_detection_range:
			bot_ctf_objective = "recover_own_flag"
			bot_ctf_target_flag = own_flag
			bot_ctf_target_position = own_flag.global_position
			return

	# ========================================================
	# PRIORITY 2: Return to base with an enemy flag.
	# Only return when our own flag is safely at base.
	# ========================================================

	if network_carrying_flag != -1:
		if own_flag != null and not own_flag.is_carried and not own_flag.is_dropped and not own_flag.returning_to_base:
			bot_ctf_objective = "capture"
			bot_ctf_target_flag = own_flag
			bot_ctf_target_position = _get_bot_ctf_base_position(own_flag)
			return

		# Our flag is away from base.
		# Leave the capture objective so normal combat AI can take over.
		bot_ctf_objective = ""
		bot_ctf_target_flag = null
		return

	# ========================================================
	# PRIORITY 3: Find a nearby enemy flag.
	# ========================================================

	if closest_enemy_flag != null:
		bot_ctf_objective = "steal_enemy_flag"
		bot_ctf_target_flag = closest_enemy_flag
		bot_ctf_target_position = closest_enemy_flag.global_position
		return

	# ========================================================
	# No available objective.
	# ========================================================

	bot_ctf_objective = ""
	bot_ctf_target_flag = null


func _get_bot_ctf_base_position(flag: Flag) -> Vector3:
	var base_parent_3d := flag.base_parent as Node3D

	if base_parent_3d == null:
		return flag.global_position

	# Reconstruct the flag's original base transform.
	# This still works when the flag is being carried.
	var base_transform := base_parent_3d.global_transform * Transform3D(
		Basis.from_euler(flag.base_rotation),
		flag.base_position
	)

	# Target the actual capture area rather than just the flagpole.
	return (base_transform * flag.capture_area.transform).origin

# =========================
# Bot Danger Detection
# =========================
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

# =========================
# Avoid Bot Danger
# =========================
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
# Bot Repositioning
# =========================
func _start_bot_reposition() -> void:
	if bot_repositioning:
		return

	bot_repositioning = true
	bot_reposition_timer = bot_reposition_duration

	# Pick a sideways direction relative to the current movement.
	var forward := last_movement_direction

	if forward.length() < 0.1:
		forward = Vector3.FORWARD

	forward.y = 0.0
	forward = forward.normalized()

	# Pick either left or right.
	var side_direction := Vector3(-forward.z, 0.0, forward.x)

	if randf() < 0.5:
		side_direction *= -1.0

	bot_reposition_direction = side_direction.normalized()

	move_direction = bot_reposition_direction
	last_movement_direction = bot_reposition_direction
	move_input = Vector2.ZERO

	# Clear old attack attempts.
	bot_attack_throw_count = 0

func _handle_bot_reposition(delta: float) -> bool:
	if not bot_repositioning:
		return false

	bot_reposition_timer -= delta

	move_direction = bot_reposition_direction
	last_movement_direction = bot_reposition_direction
	move_input = Vector2.ZERO

	if bot_reposition_timer <= 0.0:
		bot_repositioning = false
		bot_progress_timer = 0.0
		bot_last_position = global_position

	return true

# =========================
# Input
# =========================
func _handle_input() -> void:
	if not get_window().has_focus() or not InputManager.gameplay_input_enabled:
		move_input = Vector2.ZERO
		move_direction = Vector3.ZERO
		velocity = Vector3.ZERO
		return

	move_input = Input.get_vector(
		"move_left",
		"move_right",
		"move_up",
		"move_down"
	)

	var forward = global_basis.z
	var right = global_basis.x

	move_direction = (
		forward * move_input.y +
		right * move_input.x
	)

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
	velocity = velocity.move_toward(
		move_direction * move_speed,
		acceleration * delta
	)

# =========================
# Rotation
# =========================
func _handle_rotation(delta: float) -> void:
	var target_angle = Vector3.BACK.signed_angle_to(
		last_movement_direction,
		Vector3.UP
	)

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

	var new_z = lerp(
		player_character.rotation.z,
		target_side,
		lean_speed * delta
	)

	var new_x = lerp(
		player_character.rotation.x,
		target_forward,
		lean_speed * delta
	)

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

# =========================
# Spawn Projectiles
# =========================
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
	dir = dir.rotated(
		Vector3.UP,
		deg_to_rad(angle_offset)
	)

	projectile.throw_force += throw_force_bonus
	projectile.arc_height += arc_height_bonus
	projectile.splash_size += splash_size_bonus
	projectile.launch(dir)

# =========================
# Mount
# =========================
var is_dismounting := false
var _mount_session := 0  # bumped on every mount start/stop

func start_mount(frame: int):
	if not fusion_replicator.has_authority():
		return

	is_on_mount = true
	mount_started = true
	current_anim = "mount_start"

	Fusion.rpc(sync_mount_started_rpc, frame)


@rpc("any_peer", "call_local", "reliable")
func sync_mount_started_rpc(frame: int) -> void:
	_mount_session += 1  # cancels any dismount still in progress
	is_dismounting = false
	is_on_mount = true
	mount_started = true
	mount_idle_ready = false
	current_anim = "mount_start"

	player_character.get_node("Mount").setup_mount(frame)


func stop_mount() -> void:
	if not fusion_replicator.has_authority():
		return

	if not is_on_mount or is_dismounting:
		return

	Fusion.rpc(sync_mount_stopped_rpc)


@rpc("any_peer", "call_local", "reliable")
func sync_mount_stopped_rpc() -> void:
	if not is_on_mount or is_dismounting:
		return

	_mount_session += 1
	var my_session := _mount_session

	# Keep the mount state active while the dismount animation plays.
	is_dismounting = true
	is_on_mount = true
	mount_started = true
	mount_idle_ready = false

	current_anim = "mount_start"
	animation_player.play_backwards("mount_start")

	var mount_node = player_character.get_node("Mount")
	if mount_node.visible:
		mount_node.hide_mount()

	# A timer can't be interrupted by another animation, unlike animation_finished.
	var length: float = animation_player.get_animation("mount_start").length
	await get_tree().create_timer(length).timeout

	if my_session != _mount_session:
		return  # a new mount was picked up during the dismount

	is_on_mount = false
	mount_started = false
	mount_idle_ready = false
	is_dismounting = false


func _on_animation_finished(anim_name: String) -> void:
	if anim_name == "mount_start" and not is_dismounting:
		mount_started = false
		mount_idle_ready = true


@rpc("any_peer", "call_local", "reliable")
func sync_shield_rpc(active: bool) -> void:
	var shield: Node3D = player_character.get_node("Body/Shield")

	# Stop any shield animation that's still running.
	if _shield_tween != null and _shield_tween.is_valid():
		_shield_tween.kill()

	_shield_tween = create_tween()

	if active:
		shield.visible = true
		shield.scale = Vector3(0.01, 0.01, 0.01)
		_shield_tween.tween_property(shield, "scale", Vector3(1.5, 1.5, 1.5), 0.2) \
			.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	else:
		_shield_tween.tween_property(shield, "scale", Vector3(0.01, 0.01, 0.01), 0.2) \
			.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
		_shield_tween.tween_callback(func(): shield.visible = false)

@rpc("any_peer", "call_local", "reliable")
func play_death_particles_rpc() -> void:
	var death_particles: GPUParticles3D = player_character.get_node_or_null("ParticleExplosion")

	if death_particles == null:
		return

	death_particles.restart()
	death_particles.emitting = true

# =========================
# Death
# =========================
func die(killer: Player = null):
	# Only the victim's authority runs the death sequence.
	# Any other peer forwards the request to the owner.
	if not fusion_replicator.has_authority():
		Fusion.rpc_to(Fusion.TARGET_OWNER, request_die_rpc, killer)
		return

	if is_dead:
		return

	is_dead = true

	if killer != null:
		Fusion.rpc(
			death_rpc,
			killer.network_name,
			killer.network_icon,
			network_name,
			network_icon
		)
	else:
		Fusion.rpc(
			death_rpc,
			"",
			-1,
			network_name,
			network_icon
		)

	current_anim = "dead"

	var room = Fusion.get_room()
	var is_ctf: bool = room != null and room.custom_properties.get("game_mode", 0) == 2

	if not is_bot and not is_ctf:
		var camera_pivot = get_node_or_null("CameraPivot")

		if camera_pivot != null:
			camera_pivot.start_spectating()

	AudioManager.play_sfx(AudioManager.DIE)

	await get_tree().create_timer(1.5).timeout

	Fusion.rpc(play_death_particles_rpc)

	# Spawn drops first, while the dead player's power-up list is still intact.
	drop_powerups()

	# Reset the panel in every game mode, before anything that could stall.
	if not is_bot:
		var powerup_ui = get_tree().get_first_node_in_group("PowerUpUI")

		if powerup_ui != null:
			powerup_ui.reset_powerup_ui()

	await power_up_manager.clear_all_powerups()

	if is_ctf:
		respawn_for_ctf()
	else:
		await get_tree().create_timer(0.5).timeout
		Fusion.rpc(hide_after_death_rpc)


@rpc("any_peer", "call_remote", "reliable")
func request_die_rpc(killer: Player) -> void:
	die(killer)

func drop_powerups() -> void:
	if not fusion_replicator.has_authority():
		return

	var powerup_spawner: FusionSpawner = get_tree().get_first_node_in_group("PowerupSpawner")

	if powerup_spawner == null:
		push_warning("PowerupSpawner not found.")
		return

	var drop_count = power_up_manager.active_pickup_scenes.size()
	var drop_radius = 1.0

	for i in range(drop_count):
		var pickup_scene = power_up_manager.active_pickup_scenes[i]
		var instance = powerup_spawner.spawn(pickup_scene)

		if instance != null:
			var angle = (TAU / drop_count) * i

			var offset = Vector3(
				cos(angle) * drop_radius,
				0.0,
				sin(angle) * drop_radius
			)

			instance.global_position = global_position + offset

	power_up_manager.clear_tracked_drops()

func respawn_for_ctf() -> void:
	if not fusion_replicator.has_authority():
		return

	global_position = ctf_respawn_position

	Fusion.rpc(reset_ctf_health_rpc)
	is_dead = false

	var camera_pivot = get_node_or_null("CameraPivot")

	if camera_pivot != null and not is_bot:
		camera_pivot.stop_spectating()

@rpc("any_peer", "call_local")
func sync_damage_visuals_rpc(current_health: int) -> void:
	var player_health: PlayerHealth = get_node("PlayerCharacter/Head/Health")
	player_health.show_hearts()
	player_health.sync_damage_visuals(current_health)

@rpc("any_peer", "call_local", "reliable")
func sync_heart_gain_visuals_rpc(current_health: int) -> void:
	var player_health: PlayerHealth = get_node("PlayerCharacter/Head/Health")
	player_health.sync_heart_gain_visuals(current_health)

# =========================
# Death RPC
# =========================
@rpc("any_peer", "call_local", "reliable")
func death_rpc(
	killer_nickname: String,
	killer_icon_index: int,
	victim_nickname: String,
	victim_icon_index: int
) -> void:
	is_dead = true

	if killer_icon_index >= 0:
		var kill_feed = get_tree().get_first_node_in_group("KillFeedUI")

		if kill_feed != null:
			kill_feed.add_kill(
				killer_nickname,
				killer_icon_index,
				victim_nickname,
				victim_icon_index
			)

	if Fusion.is_master_client():
		var game_manager := get_tree().get_first_node_in_group("GameManager")

		if game_manager != null and game_manager.match_started and not game_manager.match_over:
			game_manager.check_for_winner()

# =========================
# Hide After Death
# =========================
@rpc("any_peer", "call_local", "reliable")
func hide_after_death_rpc() -> void:
	visible = false
	set_collision_layer_value(1, false)

@rpc("any_peer", "call_local", "reliable")
func reset_ctf_health_rpc() -> void:
	var player_health: PlayerHealth = get_node("PlayerCharacter/Head/Health")
	player_health.reset_health()

# =========================
# Health UI RPC
# =========================
@rpc("any_peer", "call_local")
func receive_health_ui_rpc(
	current_health: int,
	maximum_health: int
) -> void:
	var temp_health = PlayerHealth.new()

	temp_health.health = current_health
	temp_health.max_health = maximum_health

	SignalHub.emit_get_health(temp_health)

# =========================
# Powerup UI RPC
# =========================
@rpc("any_peer", "call_local")
func receive_powerup_ui_rpc(
	powerup_name: String,
	duration: float
) -> void:
	if is_bot:
		return

	var temp_powerup = PowerUp.new()

	temp_powerup.name = powerup_name
	temp_powerup.duration = duration

	SignalHub.emit_get_powerup(temp_powerup, self)

func update_ctf_flag() -> void:
	# =========================
	# Drop Flag
	# =========================
	if network_carrying_flag == -1:
		for flag in get_tree().get_nodes_in_group("CTFFlag"):
			if flag.get_parent() != ctf_flag_holder:
				continue

			if flag.returning_to_base:
				continue

			var drop_position := global_position + Vector3(0, 0.08, 0)

			flag.reparent(get_tree().root, true)

			# Start above the ground.
			var start_position := drop_position + Vector3(0, 0.8, 0)

			flag.global_position = start_position
			flag.rotation = Vector3.ZERO

			# Floating fall.
			var tween := create_tween()

			tween.tween_property(
				flag,
				"global_position",
				drop_position,
				0.7
			).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

			# Small soft bounce.
			tween.tween_property(
				flag,
				"global_position:y",
				drop_position.y + 0.12,
				0.12
			).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)

			tween.tween_property(
				flag,
				"global_position:y",
				drop_position.y,
				0.15
			).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

			tween.tween_callback(flag.start_dropped_animation)

			flag.disable_pickup_temporarily()

		return

	# =========================
	# Pick Up Flag
	# =========================
	var flags := get_tree().get_nodes_in_group("CTFFlag")

	for flag in flags:
		if flag.team_id != network_carrying_flag:
			continue

		if flag.get_parent() == ctf_flag_holder:
			return

		flag.stop_dropped_animation()
		flag.is_carried = true
		flag.set_capture_area_enabled(false)

		var start_position: Vector3 = flag.global_position

		flag.reparent(ctf_flag_holder, false)

		flag.global_position = start_position

		var tween := create_tween()

		tween.tween_property(
			flag,
			"position",
			Vector3.ZERO,
			0.35
		).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)

		tween.parallel().tween_property(
			flag,
			"rotation",
			Vector3.ZERO,
			0.35
		).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)

		print(
			"CTF FLAG ATTACHED | Player: ",
			network_name,
			" | Flag Team: ",
			flag.team_id
		)

		return

@rpc("any_peer", "call_local", "reliable")
func play_ctf_capture_particles(flag_team_id: int) -> void:
	for flag in get_tree().get_nodes_in_group("CTFFlag"):
		if flag is Flag and flag.team_id == flag_team_id:
			flag.play_capture_particles_local()
			return

@rpc("any_peer", "call_local", "reliable")
func drop_ctf_flag() -> void:
	if not fusion_replicator.has_authority():
		return

	if network_carrying_flag == -1:
		return

	network_carrying_flag = -1

@rpc("any_peer", "call_local", "reliable")
func return_ctf_flag_to_base(flag_team_id: int) -> void:
	var flags := get_tree().get_nodes_in_group("CTFFlag")

	for flag in flags:
		if flag.team_id != flag_team_id:
			continue

		flag.return_to_base()
		return
