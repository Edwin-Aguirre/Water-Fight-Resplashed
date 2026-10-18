extends PowerUpEffect

func apply():
	player.collision_layer = 0
	var shield = player.player_character.get_node("Body/Shield")

	shield.visible = true
	shield.scale = Vector3(0.01, 0.01, 0.01) # start small

	var tween = create_tween()
	tween.tween_property(shield, "scale", Vector3(1.5, 1.5, 1.5), 0.2) \
		.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	AudioManager.play_sfx(AudioManager.SHIELD)


func remove():
	player.collision_layer = 1
	var shield = player.player_character.get_node("Body/Shield")

	var tween = create_tween()
	tween.tween_property(shield, "scale", Vector3(0.01, 0.01, 0.01), 0.2) \
		.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)

	await tween.finished

	shield.visible = false
