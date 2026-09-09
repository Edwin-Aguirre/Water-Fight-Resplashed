extends Area3D

func destroy_splash() -> void:
	var tween = create_tween()
	tween.tween_property(self, "scale", Vector3(0.01, 0.01, 0.01), 1)\
	.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	await get_tree().create_timer(1).timeout
	queue_free()

func _on_body_entered(body: Node3D) -> void:
	if not body.is_in_group("Player"):
		return

	if not body.fusion_replicator.has_authority():
		return

	var player_health = body.get_node("PlayerCharacter/Head/Health")

	if not body.is_on_mount:
		player_health.take_damage()

	if player_health.health == 0:
		body.die()
		print("Player Died")

	remove_mount(body)
	print("Take Damage")

func remove_mount(player: Node3D) -> void:
	if player.is_on_mount:
		player.player_character.get_node("Mount").hide_mount()
		player.animation_player.play_backwards("mount_start")
		await get_tree().create_timer(1).timeout
		player.is_on_mount = false
