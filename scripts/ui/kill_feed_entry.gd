extends Panel

const DISPLAY_DURATION: float = 5.0
const POP_IN_DURATION: float = 0.25
const POP_OUT_DURATION: float = 0.2

@onready var killer_name: Label = %KillerName
@onready var killer_icon: TextureRect = %KillerIcon
@onready var kill_action: TextureRect = %KillAction
@onready var victim_icon: TextureRect = %VictimIcon
@onready var victim_name: Label = %VictimName

func _ready() -> void:
	call_deferred("_play_popup_animation")

func setup(
	killer_nickname: String,
	killer_icon_index: int,
	victim_nickname: String,
	victim_icon_index: int
) -> void:
	killer_name.text = killer_nickname
	victim_name.text = victim_nickname

	if killer_icon_index >= 0 and killer_icon_index < PlayerData.player_options.size():
		killer_icon.texture = PlayerData.player_options[killer_icon_index]["icon"]

	if victim_icon_index >= 0 and victim_icon_index < PlayerData.player_options.size():
		victim_icon.texture = PlayerData.player_options[victim_icon_index]["icon"]

func _play_popup_animation() -> void:
	# Start small and transparent.
	scale = Vector2(0.65, 0.65)
	modulate.a = 0.0

	# Pop into view.
	var tween := create_tween()
	tween.set_parallel(true)

	tween.tween_property(
		self,
		"scale",
		Vector2(1.08, 1.08),
		POP_IN_DURATION * 0.7
	).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

	tween.tween_property(
		self,
		"modulate:a",
		1.0,
		POP_IN_DURATION * 0.7
	)

	await tween.finished

	# Settle at normal size.
	var settle_tween := create_tween()
	settle_tween.tween_property(
		self,
		"scale",
		Vector2.ONE,
		POP_IN_DURATION * 0.3
	).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)

	await settle_tween.finished

	# Stay visible for a few seconds.
	await get_tree().create_timer(DISPLAY_DURATION).timeout

	if not is_inside_tree():
		return

	# Pop away and fade out.
	var exit_tween := create_tween()
	exit_tween.set_parallel(true)

	exit_tween.tween_property(
		self,
		"scale",
		Vector2(0.7, 0.7),
		POP_OUT_DURATION
	).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)

	exit_tween.tween_property(
		self,
		"modulate:a",
		0.0,
		POP_OUT_DURATION
	)

	await exit_tween.finished

	queue_free()
