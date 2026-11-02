extends Control

@onready var main_header: Panel = %MainHeader
@onready var scroll_container: ScrollContainer = %ScrollContainer

var return_focus_button: Control = null

func open_settings(return_button: Control) -> void:
	scroll_container.scroll_vertical = 0
	return_focus_button = return_button

	UIPopTween.pop_in(self)

	InputManager.set_focus_target(main_header)
