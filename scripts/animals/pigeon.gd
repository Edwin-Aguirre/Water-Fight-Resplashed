extends AnimationPlayer

func _ready() -> void:
	var animations = ["idle", "fly"]
	randomize()
	var random_anim = animations.pick_random()
	speed_scale = randf_range(0.35, 0.75)
	play(random_anim)
