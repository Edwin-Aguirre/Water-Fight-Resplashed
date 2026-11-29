extends Panel

const LEFT_X: float = 150.0
const CENTER_X: float = 425.0
const RIGHT_X: float = 700.0

const HIDDEN_LEFT_X: float = -255.0
const HIDDEN_RIGHT_X: float = 1105.0

const CARD_Y: float = 25.0
const SLIDE_DURATION: float = 0.3

@onready var card_window: Control = %CardWindow
@onready var card_strip: Control = %CardStrip
@onready var previous_button: Button = %PreviousButton
@onready var next_button: Button = %NextButton

@onready var level_buttons: Array[Button] = [
	%Level1Button, %Level2Button, 
	%Level3Button, %Level4Button, 
	%Level5Button, %Level6Button
]

var selected_level: int = 0
var is_animating: bool = false

func _input(event: InputEvent) -> void:
	if not is_visible_in_tree() or is_animating:
		return

	if not event is InputEventJoypadButton:
		return

	if not event.pressed:
		return

	match event.button_index:
		JOY_BUTTON_LEFT_SHOULDER:
			_on_previous_pressed()
			get_viewport().set_input_as_handled()

		JOY_BUTTON_RIGHT_SHOULDER:
			_on_next_pressed()
			get_viewport().set_input_as_handled()

func _ready() -> void:
	previous_button.pressed.connect(_on_previous_pressed)
	next_button.pressed.connect(_on_next_pressed)

	_set_initial_card_positions()

func _set_initial_card_positions() -> void:
	for i in range(level_buttons.size()):
		var relative_index := (i - selected_level + level_buttons.size()) % level_buttons.size()

		if relative_index == 0:
			level_buttons[i].position = Vector2(CENTER_X, CARD_Y)
		elif relative_index == 1:
			level_buttons[i].position = Vector2(RIGHT_X, CARD_Y)
		elif relative_index == level_buttons.size() - 1:
			level_buttons[i].position = Vector2(LEFT_X, CARD_Y)
		elif relative_index <= 3:
			level_buttons[i].position = Vector2(HIDDEN_RIGHT_X, CARD_Y)
		else:
			level_buttons[i].position = Vector2(HIDDEN_LEFT_X, CARD_Y)

func _on_previous_pressed() -> void:
	if is_animating:
		return
	_move_carousel(-1)

func _on_next_pressed() -> void:
	if is_animating:
		return
	_move_carousel(1)

func _move_carousel(direction: int) -> void:
	is_animating = true
	selected_level = (selected_level + direction + level_buttons.size()) % level_buttons.size()

	for i in range(level_buttons.size()):
		var relative_index := (i - selected_level + level_buttons.size()) % level_buttons.size()
		var card := level_buttons[i]

		if relative_index == 0:
			_animate_card(card, CENTER_X)

		elif relative_index == 1:
			# When moving right, bring the incoming card
			# in from the right side.
			if direction == 1:
				card.position = Vector2(HIDDEN_RIGHT_X, CARD_Y)

			_animate_card(card, RIGHT_X)

		elif relative_index == level_buttons.size() - 1:
			# When moving left, bring the incoming card
			# in from the left side.
			if direction == -1:
				card.position = Vector2(HIDDEN_LEFT_X, CARD_Y)

			_animate_card(card, LEFT_X)

		elif relative_index <= 3:
			if card.position.x == LEFT_X or card.position.x == CENTER_X or card.position.x == RIGHT_X:
				_animate_card(card, HIDDEN_RIGHT_X)

		else:
			if card.position.x == LEFT_X or card.position.x == CENTER_X or card.position.x == RIGHT_X:
				_animate_card(card, HIDDEN_LEFT_X)
	_update_selected_button()
	await get_tree().create_timer(SLIDE_DURATION).timeout
	is_animating = false

func _animate_card(card: Button, target_x: float) -> void:
	var tween := create_tween()
	tween.set_trans(Tween.TRANS_SINE)
	tween.set_ease(Tween.EASE_OUT)
	tween.tween_property(
		card,
		"position",
		Vector2(target_x, CARD_Y),
		SLIDE_DURATION
	)

func _update_selected_button() -> void:
	for i in range(level_buttons.size()):
		var button = level_buttons[i]
		var is_selected = i == selected_level

		button.set_pressed_no_signal(is_selected)

		if is_selected:
			button.disabled = false
			button.modulate.a = 1.0
			button._on_mouse_entered()
			button.get_node("SubViewport").render_target_update_mode = SubViewport.UPDATE_ALWAYS
			UIPopTween.pop_in(button)
		else:
			button.disabled = true
			button.modulate.a = 0.5
			button._on_mouse_exited()
			button.get_node("SubViewport").render_target_update_mode = SubViewport.UPDATE_DISABLED

	var lobby = owner

	if lobby:
		match selected_level:
			0:
				lobby._select_level(lobby.LEVEL_1)
				AudioManager.play_level_music(AudioManager.LEVEL1)
			1:
				lobby._select_level(lobby.LEVEL_2)
				AudioManager.play_level_music(AudioManager.LEVEL2)
			2:
				lobby._select_level(lobby.LEVEL_3)
				AudioManager.play_level_music(AudioManager.LEVEL3)
			3:
				lobby._select_level(lobby.LEVEL_4)
				AudioManager.play_level_music(AudioManager.LEVEL4)
			4:
				lobby._select_level(lobby.LEVEL_5)
				AudioManager.play_level_music(AudioManager.LEVEL5)
			5:
				lobby._select_level(lobby.LEVEL_6)
				AudioManager.play_level_music(AudioManager.LEVEL6)
