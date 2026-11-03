
extends CanvasLayer
class_name OnScreenKeyboard


# =========================================
# CUSTOMIZATION
# =========================================

@export_group("Layout")

@export_range(1, 128, 1) var overlay_layer: int = 10
@export_range(0.50, 0.98, 0.01) var keyboard_width_ratio: float = 0.90
@export_range(220.0, 520.0, 1.0) var keyboard_height: float = 380.0
@export_range(0.0, 100.0, 1.0) var bottom_margin: float = 24.0

@export_range(8.0, 120.0, 1.0) var key_height: float = 48.0
@export_range(20.0, 100.0, 1.0) var minimum_key_width: float = 38.0

@export_range(0, 24, 1) var key_separation: int = 6
@export_range(0, 24, 1) var row_separation: int = 6
@export_range(0, 40, 1) var panel_padding: int = 12


@export_group("Appearance")

@export var keyboard_theme: Theme

@export_group("Button Animation")

@export var hover_scale: Vector2 = Vector2(1.05, 1.05)
@export var press_scale: Vector2 = Vector2(0.95, 0.95)

@export_group("Controller Shortcuts")

@export_subgroup("Done")
@export var done_keyboard_texture: Texture2D
@export var done_xbox_texture: Texture2D
@export var done_playstation_texture: Texture2D

@export_subgroup("Space")
@export var space_keyboard_texture: Texture2D
@export var space_xbox_texture: Texture2D
@export var space_playstation_texture: Texture2D

@export_subgroup("Backspace")
@export var backspace_keyboard_texture: Texture2D
@export var backspace_xbox_texture: Texture2D
@export var backspace_playstation_texture: Texture2D

@export_subgroup("Appearance")
@export_range(12.0, 64.0, 1.0) var shortcut_icon_size: float = 24.0
@export_range(8, 32, 1) var shortcut_font_size: int = 16
@export_range(8, 32, 1) var shortcut_outline_size = 13

@export_range(0, 24, 1) var shortcut_item_separation: int = 6
@export_range(0, 48, 1) var shortcut_row_separation: int = 24


# =========================================
# VARIABLES
# =========================================

var _overlay: Control
var _panel: PanelContainer
var _preview_input: LineEdit

var _target_line_edit: LineEdit

var _letter_buttons: Array[Button] = []
var _first_letter_button: Button

var _done_shortcut_icon: TextureRect
var _space_shortcut_icon: TextureRect
var _backspace_shortcut_icon: TextureRect

var _caps_lock_enabled: bool = false
var _returning_focus: bool = false

var button_script = load("res://scripts/ui/button.gd")
var ui_blur = load("res://materials/ui_blur.tres")


# =========================================
# INITIALIZATION
# =========================================

func _ready() -> void:
	layer = overlay_layer

	_create_overlay()
	_build_keyboard()

	# Listen for input device changes.
	InputManager.input_device_changed.connect(_update_shortcut_icons)

	# Set the initial shortcut icons.
	_update_shortcut_icons()

	_panel.hide()
	_panel.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST


func _create_overlay() -> void:
	_overlay = Control.new()
	_overlay.name = "KeyboardOverlay"

	_overlay.set_anchors_and_offsets_preset(
		Control.PRESET_FULL_RECT
	)

	_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE

	# Apply the custom Theme if one was assigned.
	if keyboard_theme != null:
		_overlay.theme = keyboard_theme

	add_child(_overlay)


# =========================================
# BUILD KEYBOARD
# =========================================

func _build_keyboard() -> void:
	_panel = PanelContainer.new()
	_panel.material = ui_blur
	_panel.name = "KeyboardPanel"
	_panel.mouse_filter = Control.MOUSE_FILTER_STOP

	# Position the keyboard near the bottom of the screen.
	var horizontal_margin: float = (1.0 - keyboard_width_ratio) / 2.0

	_panel.anchor_left = horizontal_margin
	_panel.anchor_right = 1.0 - horizontal_margin

	_panel.anchor_top = 1.0
	_panel.anchor_bottom = 1.0

	_panel.offset_top = -keyboard_height - bottom_margin
	_panel.offset_bottom = -bottom_margin

	_overlay.add_child(_panel)

	# Panel padding.
	var margin := MarginContainer.new()

	margin.add_theme_constant_override("margin_left", panel_padding)
	margin.add_theme_constant_override("margin_right", panel_padding)
	margin.add_theme_constant_override("margin_top", panel_padding)
	margin.add_theme_constant_override("margin_bottom", panel_padding)

	_panel.add_child(margin)

	# Main keyboard layout.
	var layout := VBoxContainer.new()
	layout.add_theme_constant_override("separation", row_separation)

	margin.add_child(layout)

	# Read-only preview showing the text being entered.
	_preview_input = LineEdit.new()
	_preview_input.name = "TextPreview"
	_preview_input.editable = false
	_preview_input.focus_mode = Control.FOCUS_NONE
	_preview_input.placeholder_text = "Text preview"
	_preview_input.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_preview_input.custom_minimum_size.y = 38.0
	_preview_input.add_theme_font_size_override("font_size", 25)
	_preview_input.add_theme_constant_override("outline_size", 13)
	layout.add_child(_preview_input)

	# Number row.
	_add_key_row(layout, [
		"1", "2", "3", "4", "5",
		"6", "7", "8", "9", "0"
	])

	# QWERTY row.
	_add_key_row(layout, [
		"q", "w", "e", "r", "t",
		"y", "u", "i", "o", "p"
	])

	# Home row.
	_add_key_row(layout, [
		"a", "s", "d", "f", "g",
		"h", "j", "k", "l"
	])

	# Bottom letter row.
	_add_key_row(layout, [
		"Caps Lock", "z", "x", "c",
		"v", "b", "n", "m", "-", "."
	])

	# Special keys.
	_add_key_row(layout, [
		"Clear", "Backspace", "Space", "Done"
	])

	# Controller shortcut icons.
	_add_shortcut_row(layout)


func _add_key_row(parent: VBoxContainer, keys: Array) -> void:
	var row := HBoxContainer.new()

	row.size_flags_horizontal = Control.SIZE_EXPAND_FILL

	row.add_theme_constant_override(
		"separation",
		key_separation
	)

	parent.add_child(row)

	for key in keys:
		var button := Button.new()

		button.set_script(button_script)

		# Apply button animation settings.
		button.hover_scale = hover_scale
		button.click_scale = press_scale

		button.text = key
		button.focus_mode = Control.FOCUS_ALL

		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL

		button.custom_minimum_size = Vector2(
			minimum_key_width,
			key_height
		)

		# Give special buttons a little more space.
		match key:
			"Caps Lock":
				button.custom_minimum_size.x = 105

			"Backspace":
				button.custom_minimum_size.x = 110

			"Clear":
				button.custom_minimum_size.x = 85

			"Space":
				button.custom_minimum_size.x = 180

			"Done":
				button.custom_minimum_size.x = 95

		# Keep track of the letter buttons for Caps Lock.
		if key.length() == 1 and key.to_lower() != key.to_upper():
			button.set_meta("key_character", key)
			_letter_buttons.append(button)

		if key == "q":
			_first_letter_button = button

		button.pressed.connect(_on_key_pressed.bind(key))

		row.add_child(button)


# =========================================
# CONTROLLER SHORTCUT ROW
# =========================================

func _add_shortcut_row(parent: VBoxContainer) -> void:
	var row := HBoxContainer.new()

	row.name = "ControllerShortcuts"
	row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.alignment = BoxContainer.ALIGNMENT_CENTER

	row.add_theme_constant_override(
		"separation",
		shortcut_row_separation
	)

	parent.add_child(row)

	# Triangle / Y / Enter = Done.
	_done_shortcut_icon = _add_shortcut(
		row,
		"Done",
		"TriangleShortcut"
	)

	# Square / X / Spacebar = Space.
	_space_shortcut_icon = _add_shortcut(
		row,
		"Space",
		"SquareShortcut"
	)

	# Circle / B / Backspace = Backspace.
	_backspace_shortcut_icon = _add_shortcut(
		row,
		"Backspace",
		"CircleShortcut"
	)


func _add_shortcut(
	parent: HBoxContainer,
	action_name: String,
	shortcut_name: String
) -> TextureRect:

	var shortcut := HBoxContainer.new()

	shortcut.name = shortcut_name

	shortcut.add_theme_constant_override(
		"separation",
		shortcut_item_separation
	)

	# Icon.
	var icon := TextureRect.new()

	icon.name = "Icon"

	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED

	icon.custom_minimum_size = Vector2(
		shortcut_icon_size,
		shortcut_icon_size
	)

	shortcut.add_child(icon)

	# Action label.
	var label := Label.new()

	label.name = "Label"
	label.text = action_name
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER

	label.add_theme_font_size_override(
		"font_size",
		shortcut_font_size
	)
	
	label.add_theme_constant_override(
		"outline_size",
		shortcut_outline_size
	)

	shortcut.add_child(label)

	parent.add_child(shortcut)

	return icon


# =========================================
# UPDATE SHORTCUT ICONS
# =========================================

func _update_shortcut_icons() -> void:

	if not is_instance_valid(_done_shortcut_icon):
		return

	var done_texture: Texture2D
	var space_texture: Texture2D
	var backspace_texture: Texture2D

	match InputManager.current_device:

		InputManager.InputDevice.KEYBOARD_MOUSE:
			done_texture = done_keyboard_texture
			space_texture = space_keyboard_texture
			backspace_texture = backspace_keyboard_texture

		InputManager.InputDevice.XBOX:
			done_texture = done_xbox_texture
			space_texture = space_xbox_texture
			backspace_texture = backspace_xbox_texture

		InputManager.InputDevice.PLAYSTATION:
			done_texture = done_playstation_texture
			space_texture = space_playstation_texture
			backspace_texture = backspace_playstation_texture

		_:
			done_texture = done_keyboard_texture
			space_texture = space_keyboard_texture
			backspace_texture = backspace_keyboard_texture

	# Update textures.
	_done_shortcut_icon.texture = done_texture
	_space_shortcut_icon.texture = space_texture
	_backspace_shortcut_icon.texture = backspace_texture

	# Hide icons if no texture has been assigned.
	_done_shortcut_icon.visible = done_texture != null
	_space_shortcut_icon.visible = space_texture != null
	_backspace_shortcut_icon.visible = backspace_texture != null


# =========================================
# CONTROLLER INPUT
# =========================================

func _input(event: InputEvent) -> void:

	if not event is InputEventJoypadButton:
		return

	if not event.pressed:
		return

	match event.button_index:

		# Cross = Open keyboard.
		JOY_BUTTON_A:
			if not _panel.visible:
				var focus_owner := get_viewport().gui_get_focus_owner()

				if focus_owner is LineEdit:
					_show_keyboard(focus_owner)

					get_viewport().set_input_as_handled()

		# Triangle = Done.
		JOY_BUTTON_Y:
			if _panel.visible:
				_on_key_pressed("Done")

				get_viewport().set_input_as_handled()

		# Square = Space.
		JOY_BUTTON_X:
			if _panel.visible:
				_on_key_pressed("Space")

				get_viewport().set_input_as_handled()

		# Circle = Backspace.
		JOY_BUTTON_B:
			if _panel.visible:
				_on_key_pressed("Backspace")

				get_viewport().set_input_as_handled()


# =========================================
# LINE EDIT REGISTRATION
# =========================================

func register_line_edit(line_edit: LineEdit) -> void:
	if not is_instance_valid(line_edit):
		return

	var entered_callable = _on_line_edit_focus_entered.bind(line_edit)
	var exited_callable = _on_line_edit_focus_exited.bind(line_edit)

	if not line_edit.focus_entered.is_connected(entered_callable):
		line_edit.focus_entered.connect(entered_callable)

	if not line_edit.focus_exited.is_connected(exited_callable):
		line_edit.focus_exited.connect(exited_callable)

	var text_changed_callable = _on_registered_line_edit_text_changed.bind(line_edit)
	if not line_edit.text_changed.is_connected(text_changed_callable):
		line_edit.text_changed.connect(text_changed_callable)


func _on_registered_line_edit_text_changed(_new_text: String, line_edit: LineEdit) -> void:
	if line_edit == _target_line_edit:
		_update_text_preview()


func _on_line_edit_focus_entered(line_edit: LineEdit) -> void:
	# Remember which LineEdit currently has focus.
	_target_line_edit = line_edit


func _on_line_edit_focus_exited(line_edit: LineEdit) -> void:
	# Wait until Godot has finished transferring focus.
	call_deferred(
		"_check_focus_after_line_edit_exit",
		line_edit
	)


func _check_focus_after_line_edit_exit(line_edit: LineEdit) -> void:
	if _panel == null or _returning_focus:
		return

	if not is_instance_valid(line_edit):
		return

	var focus_owner := get_viewport().gui_get_focus_owner()

	# Don't close if focus is still on the LineEdit.
	if focus_owner == line_edit:
		return

	# Don't close if focus moved to one of our keyboard buttons.
	if focus_owner != null and _panel.is_ancestor_of(focus_owner):
		return

	# Don't interfere if another LineEdit has received focus.
	if _target_line_edit != line_edit:
		return

	_target_line_edit = null
	_panel.hide()
	_update_text_preview()


# =========================================
# SHOW / HIDE KEYBOARD
# =========================================

func _show_keyboard(line_edit: LineEdit) -> void:
	if not is_instance_valid(line_edit):
		return

	_target_line_edit = line_edit

	if _panel.visible:
		_update_text_preview()
		return

	_caps_lock_enabled = false
	_update_letter_labels()
	_update_text_preview()

	UIPopTween.pop_in(_panel)

	# Start controller navigation at the first letter.
	if is_instance_valid(_first_letter_button):
		_first_letter_button.call_deferred("grab_focus")


func _finish_editing() -> void:
	if not is_instance_valid(_target_line_edit):
		_panel.hide()
		return

	var target := _target_line_edit

	# Prevent focus-exit checks from interfering with restoration.
	_returning_focus = true

	# Hide the keyboard.
	UIPopTween.pop_out(_panel)

	# Restore focus after the keyboard has been hidden.
	call_deferred("_restore_line_edit_focus", target)


func _restore_line_edit_focus(line_edit: LineEdit) -> void:
	if is_instance_valid(line_edit):
		if line_edit.is_inside_tree() and line_edit.is_visible_in_tree():
			line_edit.grab_focus()

	_returning_focus = false


# =========================================
# KEY BUTTON ACTIONS
# =========================================

func _on_key_pressed(key: String) -> void:
	if not is_instance_valid(_target_line_edit):
		return

	match key:

		"Caps Lock":
			_caps_lock_enabled = not _caps_lock_enabled
			_update_letter_labels()

		"Backspace":
			_backspace()

		"Space":
			_target_line_edit.insert_text_at_caret(" ")

		"Clear":
			_target_line_edit.clear()

		"Done":
			_finish_editing()

		_:
			var character := key

			if _caps_lock_enabled:
				character = key.to_upper()

			_target_line_edit.insert_text_at_caret(character)

	_update_text_preview()


func _update_text_preview() -> void:
	if not is_instance_valid(_preview_input):
		return

	if is_instance_valid(_target_line_edit):
		_preview_input.text = _target_line_edit.text
		_preview_input.caret_column = _preview_input.text.length()
	else:
		_preview_input.text = ""


# =========================================
# BACKSPACE
# =========================================

func _backspace() -> void:
	var line_edit := _target_line_edit

	if line_edit.has_selection():
		var selection_start := line_edit.get_selection_from_column()
		var selection_end := line_edit.get_selection_to_column()

		line_edit.delete_text(selection_start, selection_end)
		line_edit.caret_column = selection_start
		line_edit.deselect()

	elif line_edit.caret_column > 0:
		var previous_column := line_edit.get_previous_composite_character_column(
			line_edit.caret_column
		)

		line_edit.delete_text(
			previous_column,
			line_edit.caret_column
		)

		line_edit.caret_column = previous_column


# =========================================
# CAPS LOCK LABELS
# =========================================

func _update_letter_labels() -> void:
	for button in _letter_buttons:
		var character: String = button.get_meta("key_character")

		if _caps_lock_enabled:
			button.text = character.to_upper()
		else:
			button.text = character
