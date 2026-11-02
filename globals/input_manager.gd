
extends Node

signal input_device_changed

enum InputDevice {
	KEYBOARD_MOUSE,
	XBOX,
	PLAYSTATION,
	OTHER_CONTROLLER
}

var current_device: InputDevice = InputDevice.KEYBOARD_MOUSE
var current_controller_id: int = -1

# The button that should receive focus in the active menu.
var focus_target: Control = null
var gameplay_input_enabled := true

func _ready() -> void:
	# Detect a controller that is already connected.
	var connected_joypads := Input.get_connected_joypads()

	if not connected_joypads.is_empty():
		_detect_controller(connected_joypads[0])


func _input(event: InputEvent) -> void:
	if event is InputEventKey:
		if event.pressed and not event.is_echo():
			_set_device(InputDevice.KEYBOARD_MOUSE)
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

	elif event is InputEventMouseButton:
		if event.pressed:
			_set_device(InputDevice.KEYBOARD_MOUSE)
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

	elif event is InputEventMouseMotion:
		if event.relative.length_squared() > 0.0:
			_set_device(InputDevice.KEYBOARD_MOUSE)
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

	elif event is InputEventJoypadButton:
		if event.pressed:
			_detect_controller(event.device)
			Input.mouse_mode = Input.MOUSE_MODE_HIDDEN

	elif event is InputEventJoypadMotion:
		if absf(event.axis_value) > 0.2:
			_detect_controller(event.device)
			Input.mouse_mode = Input.MOUSE_MODE_HIDDEN


func _detect_controller(device_id: int) -> void:
	current_controller_id = device_id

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

	# Update UI focus when the input device changes.
	update_focus()

	input_device_changed.emit()

	print("Input device changed: ", InputDevice.keys()[device])


# =========================
# UI Focus
# =========================

func set_focus_target(control: Control) -> void:
	focus_target = control

	clear_focus()
	update_focus()


func clear_focus() -> void:
	var focused_control := get_viewport().gui_get_focus_owner()

	if focused_control != null:
		focused_control.release_focus()


func update_focus() -> void:
	if current_device == InputDevice.KEYBOARD_MOUSE:
		clear_focus()
	else:
		_grab_focus_if_controller.call_deferred()


func _grab_focus_if_controller() -> void:
	if current_device == InputDevice.KEYBOARD_MOUSE:
		return

	if not is_instance_valid(focus_target):
		return

	if not focus_target.is_visible_in_tree():
		return

	if focus_target.focus_mode == Control.FOCUS_NONE:
		return

	focus_target.grab_focus()


func get_controller_name() -> String:
	if current_controller_id == -1:
		return ""

	return Input.get_joy_name(current_controller_id)
