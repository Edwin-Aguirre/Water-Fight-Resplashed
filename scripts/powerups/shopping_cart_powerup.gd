extends PowerUpEffect

func apply():
	var mount_node = player.player_character.get_node("Mount")
	
	player.start_mount()
	AudioManager.play_sfx(AudioManager.SHOPPINGCART)
	
	player.move_speed = player.base_move_speed * 1.5
	player.acceleration = player.base_acceleration * 1.5
	
	mount_node.particle_color = Color("a5b0b6")  # Set color first
	mount_node.show_mount()                      # Then show mount
	mount_node.mount.current_frame = 2
	mount_node.adjust_player_offset(0, 0.1)
