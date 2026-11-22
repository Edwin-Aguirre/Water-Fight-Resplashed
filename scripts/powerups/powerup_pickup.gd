extends Area3D

@export var powerup: PowerUp

@onready var animation_player: AnimationPlayer = $AnimationPlayer

func _on_body_entered(body):
	if body is Player and body.has_node("PowerUpManager"):

		var manager = body.get_node("PowerUpManager")

		if manager.can_apply_powerup(powerup):
			manager.apply_powerup(powerup, body)

			if powerup.duration == 0 and powerup.can_drop:
				var pickup_scene = load(scene_file_path) as PackedScene
				manager.active_pickup_scenes.append(pickup_scene)

		if not body.is_bot:
			Fusion.rpc_to(
				Fusion.TARGET_OWNER,
				body.receive_powerup_ui_rpc,
				powerup.name,
				powerup.duration
			)

		var tween = create_tween()
		tween.tween_property(
			self,
			"scale",
			Vector3(0.01, 0.01, 0.01),
			0.2
		).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
		
		InputManager.vibrate_player(body, 0.5, 0, 0.1)
		await get_tree().create_timer(0.5).timeout
		call_deferred("queue_free")

func _on_animation_player_animation_finished(anim_name: StringName) -> void:
	if anim_name == "drop":
		animation_player.play("pickup")
