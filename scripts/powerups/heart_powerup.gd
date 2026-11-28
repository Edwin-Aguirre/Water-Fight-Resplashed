extends PowerUpEffect

func apply():
	var player_health: PlayerHealth = player.get_node("PlayerCharacter/Head/Health")

	player_health.add_heart()
	Fusion.rpc(player.sync_heart_gain_visuals_rpc, player_health.health)

	AudioManager.play_sfx(AudioManager.HEART)
