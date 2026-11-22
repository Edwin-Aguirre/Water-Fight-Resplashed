extends PowerUpEffect

@export var extra_amount : float = 0.5

func apply():
	player.throw_force_bonus += extra_amount
	player.arc_height_bonus += extra_amount
	AudioManager.play_sfx(AudioManager.DUMBELL)

func remove():
	player.throw_force_bonus -= extra_amount
	player.arc_height_bonus -= extra_amount
