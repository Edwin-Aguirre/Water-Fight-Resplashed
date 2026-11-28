extends PowerUpEffect

func apply():
	player.start_mount(2)
	AudioManager.play_sfx(AudioManager.SHOPPINGCART)

	player.move_speed = player.base_move_speed * 1.5
	player.acceleration = player.base_acceleration * 1.5
