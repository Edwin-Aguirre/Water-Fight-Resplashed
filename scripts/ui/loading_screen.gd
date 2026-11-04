
extends CanvasLayer

@onready var background: ColorRect = $Background
@onready var logo: TextureRect = $Logo
@onready var animation_player: AnimationPlayer = $AnimationPlayer

enum Direction { UP, DOWN, LEFT, RIGHT }

@export var swipe_direction: Direction = Direction.UP

var transition_tween: Tween

const SLIDE_DURATION := 0.5


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	hide()


func show_loading_screen() -> void:
	if transition_tween and transition_tween.is_running():
		transition_tween.kill()

	show()

	# Start off-screen.
	offset = _get_offscreen_offset(true)

	# Slide into view.
	transition_tween = create_tween()

	transition_tween.tween_property(
		self,
		"offset",
		Vector2.ZERO,
		SLIDE_DURATION
	).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)

	transition_tween.tween_callback(func():
		if animation_player.has_animation("RESET"):
			animation_player.play("RESET")

		animation_player.play("logo")
	)


func hide_loading_screen() -> void:
	if not visible:
		return

	if transition_tween and transition_tween.is_running():
		transition_tween.kill()

	animation_player.stop()

	# Slide off-screen.
	transition_tween = create_tween()

	transition_tween.tween_property(
		self,
		"offset",
		_get_offscreen_offset(false),
		SLIDE_DURATION
	).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)

	transition_tween.tween_callback(func():
		hide()
		offset = Vector2.ZERO
	)


func _get_offscreen_offset(entering: bool) -> Vector2:
	var screen_size := get_viewport().get_visible_rect().size

	match swipe_direction:
		Direction.UP:
			return Vector2(0, screen_size.y if entering else -screen_size.y)

		Direction.DOWN:
			return Vector2(0, -screen_size.y if entering else screen_size.y)

		Direction.LEFT:
			return Vector2(screen_size.x if entering else -screen_size.x, 0)

		Direction.RIGHT:
			return Vector2(-screen_size.x if entering else screen_size.x, 0)

	return Vector2.ZERO
