extends PowerUpEffect

func apply():
	player.collision_layer = 0
	Fusion.rpc(player.sync_shield_rpc, true)
	AudioManager.play_sfx(AudioManager.SHIELD)


func remove():
	player.collision_layer = 1
	Fusion.rpc(player.sync_shield_rpc, false)

	# Wait for the shrink animation so the death flow still waits for it.
	await get_tree().create_timer(0.2).timeout
