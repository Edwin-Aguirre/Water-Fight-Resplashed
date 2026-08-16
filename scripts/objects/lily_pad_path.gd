extends PathFollow3D

@export var speed: float = 1.0

func _process(delta):
	progress += speed * delta
