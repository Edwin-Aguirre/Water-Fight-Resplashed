extends PowerUpEffect

@export var extra_amount: int = 1

func apply():
	player.extra_projectiles += extra_amount
	AudioManager.play_sfx(AudioManager.WATERBALLOON)

func remove():
	player.extra_projectiles -= extra_amount
