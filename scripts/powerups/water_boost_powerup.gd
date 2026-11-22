extends PowerUpEffect

@export var extra_amount: Vector3 = Vector3(0.5, 0.5, 0.5)

func apply():
	player.splash_size_bonus += extra_amount
	AudioManager.play_sfx(AudioManager.WATERBOTTLE)

func remove():
	player.splash_size_bonus -= extra_amount
