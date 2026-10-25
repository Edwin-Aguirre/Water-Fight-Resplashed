extends TextureRect

@export_group("Input Textures")
@export var keyboard_texture: Texture2D
@export var xbox_texture: Texture2D
@export var playstation_texture: Texture2D

func _ready() -> void:
	InputManager.input_device_changed.connect(_update_prompt)
	_update_prompt()

func _update_prompt() -> void:
	match InputManager.current_device:
		InputManager.InputDevice.KEYBOARD_MOUSE:
			texture = keyboard_texture

		InputManager.InputDevice.XBOX:
			texture = xbox_texture

		InputManager.InputDevice.PLAYSTATION:
			texture = playstation_texture

		_:
			texture = keyboard_texture
