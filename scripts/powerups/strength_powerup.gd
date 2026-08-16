extends PowerUpEffect

@export var extra_amount : float = 0.5

func apply():
	player.throw_force_bonus += extra_amount
	player.arc_height_bonus += extra_amount

func remove():
	pass
