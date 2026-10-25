
extends Node

signal input_device_changed

enum InputDevice {
	KEYBOARD_MOUSE,
	XBOX,
	PLAYSTATION,
	OTHER_CONTROLLER
}

var current_device: InputDevice = InputDevice.KEYBOARD_MOUSE


func _input(event: InputEvent) -> void:
	if event is InputEventKey:
		if event.pressed and not event.is_echo():
			_set_device(InputDevice.KEYBOARD_MOUSE)

	elif event is InputEventMouseButton:
		if event.pressed:
			_set_device(InputDevice.KEYBOARD_MOUSE)

	elif event is InputEventJoypadButton:
		if event.pressed:
			_detect_controller(event.device)

	elif event is InputEventJoypadMotion:
		if absf(event.axis_value) > 0.2:
			_detect_controller(event.device)


func _detect_controller(device_id: int) -> void:
	var controller_name := Input.get_joy_name(device_id).to_lower()

	if "xbox" in controller_name or "xinput" in controller_name:
		_set_device(InputDevice.XBOX)

	elif (
		"playstation" in controller_name
		or "dualshock" in controller_name
		or "dualsense" in controller_name
		or "wireless controller" in controller_name
	):
		_set_device(InputDevice.PLAYSTATION)

	else:
		_set_device(InputDevice.OTHER_CONTROLLER)


func _set_device(device: InputDevice) -> void:
	if current_device == device:
		return

	current_device = device
	input_device_changed.emit()

	print("Input device changed: ", InputDevice.keys()[device])


func get_controller_name() -> String:
	return Input.get_joy_name(0)
