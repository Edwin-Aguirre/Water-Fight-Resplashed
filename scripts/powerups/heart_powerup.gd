extends PowerUpEffect

func apply():
	player.get_node("PlayerCharacter/Head/Health").add_heart()
	AudioManager.play_sfx(AudioManager.HEART)
