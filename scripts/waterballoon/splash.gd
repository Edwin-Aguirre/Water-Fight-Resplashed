extends Area3D

var thrower: Player = null
var thrower_team: int = 0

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

func _on_body_entered(body: Node3D) -> void:
	if not body.is_in_group("Player"):
		return

	var player_health = body.get_node("PlayerCharacter/Head/Health")

	if body.fusion_replicator.has_authority():

		var room = Fusion.get_room()
		var game_mode: int = 0

		if room != null:
			game_mode = room.custom_properties.get("game_mode", 0)

		# Team Deathmatch
		if game_mode == 1:

			# If we know the actual thrower, allow them
			# to damage themselves.
			if thrower != null and thrower == body:
				pass

			# Otherwise, if the target is on the same team,
			# block the damage.
			elif thrower_team == body.network_icon:
				print(
					"Friendly fire blocked: Team ",
					thrower_team,
					" -> Team ",
					body.network_icon
				)
				remove_mount(body)
				return

		if not body.is_on_mount:
			player_health.take_damage()

		if player_health.health == 0:
			body.die()

	remove_mount(body)

func remove_mount(player: Node3D) -> void:
	if player.is_on_mount:
		player.player_character.get_node("Mount").hide_mount()
		player.animation_player.play_backwards("mount_start")
		await get_tree().create_timer(1.0).timeout
		player.is_on_mount = false
