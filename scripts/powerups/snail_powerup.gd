extends PowerUpEffect

func apply():
	player.start_mount(1)
	AudioManager.play_sfx(AudioManager.SNAIL)

	player.move_speed = player.base_move_speed / 2
	player.acceleration = player.base_acceleration / 2
