extends PowerUpEffect

func apply():
	player.start_mount(0)
	AudioManager.play_sfx(AudioManager.CAR)

	player.move_speed = player.base_move_speed * 2
	player.acceleration = player.base_acceleration * 2
