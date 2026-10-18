extends PowerUpEffect

func apply():
	var mount_node = player.player_character.get_node("Mount")
	
	player.start_mount()
	AudioManager.play_sfx(AudioManager.SNAIL)
	
	player.move_speed = player.base_move_speed / 2
	player.acceleration = player.base_acceleration / 2
	
	mount_node.particle_color = Color("643747")  # Set color first
	mount_node.show_mount()                      # Then show mount
	mount_node.mount.current_frame = 1
	mount_node.adjust_player_offset(0.25, 0)
