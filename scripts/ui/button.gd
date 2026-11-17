extends Button

@export var hover_scale: Vector2 = Vector2(1.1, 1.1)
@export var click_scale: Vector2 = Vector2(0.9, 0.9)

var default_scale: Vector2 = Vector2(1.0, 1.0)
var current_tween: Tween


func _ready() -> void:
	# Center the pivot offset so the button scales from the middle.
	pivot_offset_ratio = Vector2(0.5, 0.5)

	# Connect signals.
	mouse_entered.connect(_on_mouse_entered)
	mouse_exited.connect(_on_mouse_exited)
	button_down.connect(_on_button_down)
	button_up.connect(_on_button_up)
	focus_entered.connect(_on_mouse_entered)
	focus_exited.connect(_on_mouse_exited)


func _start_tween(target_scale: Vector2, duration: float) -> void:
	# Kill the active tween to prevent jittering.
	if current_tween and current_tween.is_running():
		current_tween.kill()

	current_tween = create_tween().set_trans(
		Tween.TRANS_SINE
	).set_ease(Tween.EASE_OUT)

	current_tween.tween_property(
		self,
		"scale",
		target_scale,
		duration
	)


func _on_mouse_entered() -> void:
	_start_tween(hover_scale, 0.1)
	AudioManager.play_sfx(AudioManager.BUTTON_HOVER)

	InputManager.vibrate_controller(0.5, 0.0, 0.1)


func _on_mouse_exited() -> void:
	_start_tween(default_scale, 0.1)


func _on_button_down() -> void:
	# Shrink quickly when pressed down.
	_start_tween(click_scale, 0.05)
	AudioManager.play_sfx(AudioManager.BUTTON_CLICK)

	InputManager.vibrate_controller(0.25, 0.125, 0.1)


func _on_button_up() -> void:
	# Check if the mouse is still over the button when released.
	var mouse_position := get_global_mouse_position()

	if (
		mouse_position.x >= global_position.x
		and mouse_position.x <= global_position.x + size.x
		and mouse_position.y >= global_position.y
		and mouse_position.y <= global_position.y + size.y
	):
		_start_tween(hover_scale, 0.1)
	else:
		_start_tween(default_scale, 0.1)

	InputManager.vibrate_controller(0.5, 0.25, 0.1)
