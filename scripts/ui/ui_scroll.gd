extends ScrollContainer

@export var scroll_speed: float = 600.0

func _process(delta: float) -> void:
	if Input.is_action_pressed("ui_down"):
		scroll_vertical += int(scroll_speed * delta)

	elif Input.is_action_pressed("ui_up"):
		scroll_vertical -= int(scroll_speed * delta)
