extends PowerUpEffect

@export var extra_amount : int = 1

func apply():
	player.move_speed += extra_amount
	player.acceleration += extra_amount
	player.forward_lean_angle += -20

func remove():
	player.move_speed -= extra_amount
	player.acceleration -= extra_amount
	player.forward_lean_angle -= -20
