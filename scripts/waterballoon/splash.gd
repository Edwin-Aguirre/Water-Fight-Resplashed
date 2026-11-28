extends Area3D

var thrower: Player = null
var thrower_team: int = 0
var damaged_players: Array[Node] = []

# =========================
# Water Material
# =========================
@export var tdm_water_material: StandardMaterial3D

@onready var water_mesh: MeshInstance3D = $Splash

func _ready() -> void:
	_set_water_color()
	_pop_in()


func _pop_in() -> void:
	InputManager.vibrate_player(thrower, 0.5, 0, 0.1)
	var final_scale := scale

	scale = final_scale * 0.2

	var tween := create_tween()

	tween.tween_property(
		self,
		"scale",
		final_scale * 1.15,
		0.12
	).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

	tween.tween_property(
		self,
		"scale",
		final_scale,
		0.08
	).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)


# =========================
# Set Water Color
# =========================
func _set_water_color() -> void:
	var room = Fusion.get_room()
	var game_mode: int = 0

	if room != null:
		game_mode = room.custom_properties.get("game_mode", 0)

	# =========================
	# FFA
	# =========================
	# Do nothing.
	# The FramedMeshInstance keeps its
	# default Main material.
	if game_mode == 0:
		return

	# =========================
	# Team Deathmatch & Capture The Flag
	# =========================
	if game_mode == 1 or game_mode == 2:

		if tdm_water_material == null:
			print("Splash: TDM water material is not assigned.")
			return

		if thrower_team < 0 or thrower_team >= PlayerData.player_options.size():
			print("Splash: Invalid thrower team: ", thrower_team)
			return

		# Make a unique copy of the material
		# so each splash can have its own color.
		var material := tdm_water_material.duplicate() as StandardMaterial3D

		# Get the team's color from PlayerData.
		var team_color: Color = PlayerData.player_options[thrower_team]["color"]

		# Apply the team color.
		material.albedo_color = team_color

		# Apply the unique material to this splash.
		water_mesh.material_override = material


# =========================
# Destroy Splash
# =========================
func destroy_splash() -> void:
	var tween = create_tween()
	tween.tween_property(
		self,
		"scale",
		Vector3(0.01, 0.01, 0.01),
		1
	).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)

	await get_tree().create_timer(1.0).timeout
	queue_free()


# =========================
# Body Entered
# =========================
func _on_body_entered(body: Node3D) -> void:
	if not body.is_in_group("Player"):
		return

	if not body.fusion_replicator.has_authority():
		return

	if body in damaged_players:
		return

	InputManager.vibrate_player(body, 0.5, 0.25, 0.1)

	damaged_players.append(body)

	var player_health = body.get_node("PlayerCharacter/Head/Health")

	var room = Fusion.get_room()
	var game_mode: int = 0

	if room != null:
		game_mode = room.custom_properties.get("game_mode", 0)

	# =========================
	# Team Deathmatch & Capture The Flag
	# =========================
	if game_mode == 1 or game_mode == 2:

		# Block damage to teammates.
		if thrower_team == body.network_icon:
			print(
				"Friendly fire blocked: Team ",
				thrower_team,
				" -> Team ",
				body.network_icon
			)
			remove_mount(body)
			InputManager.stop_controller_vibration()
			return

	# =========================
	# Damage
	# =========================
	# The mount only protects the player while it is actually there,
	# not while it is already being dismounted.
	var protected_by_mount: bool = body.is_on_mount and not body.is_dismounting

	if not protected_by_mount:
		player_health.take_damage()
		Fusion.rpc(
			body.sync_damage_visuals_rpc,
			player_health.health
		)

	# =========================
	# CTF Flag Drop
	# =========================
	if body.network_carrying_flag != -1:
		Fusion.rpc_to(
			Fusion.TARGET_OWNER,
			body.drop_ctf_flag
		)


	if player_health.health == 0:
		var killer = find_killer_by_icon(thrower_team)
		body.die(killer)

	remove_mount(body)


# =========================
# Remove Mount
# =========================
func remove_mount(player: Node3D) -> void:
	if player.is_on_mount and not player.is_dismounting:
		player.stop_mount()
		AudioManager.play_sfx(AudioManager.MOUNT_EXPLOSION)


func find_killer_by_icon(icon_index: int) -> Player:
	if icon_index < 0:
		return null

	for node in get_tree().get_nodes_in_group("Player"):
		if node is Player and node.network_icon == icon_index:
			return node

	return null
