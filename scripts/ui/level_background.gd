extends Node3D

@onready var preview_timer: Timer = %PreviewTimer

const PREVIEW_SPACING: float = 20.0
const LAST_PREVIEW_INDEX: int = 5
const SLIDE_DURATION: float = 8.0
const PREVIEW_WAIT_TIME: float = 5.0

var preview_index: int = 0
var direction: int = 1


func _ready() -> void:
	preview_timer.wait_time = PREVIEW_WAIT_TIME
	preview_timer.one_shot = true
	preview_timer.timeout.connect(_on_preview_timer_timeout)
	preview_timer.start()


func _on_preview_timer_timeout() -> void:
	# Reverse direction at either endpoint.
	if preview_index >= LAST_PREVIEW_INDEX:
		direction = -1
	elif preview_index <= 0:
		direction = 1

	# Move to the next preview.
	preview_index += direction

	var target_x: float = -PREVIEW_SPACING * preview_index

	var tween := create_tween()
	tween.set_trans(Tween.TRANS_SINE)
	tween.set_ease(Tween.EASE_IN_OUT)

	tween.tween_property(
		self,
		"position:x",
		target_x,
		SLIDE_DURATION
	)

	# Wait until the slide finishes before starting the next timer.
	await tween.finished
	preview_timer.start()
