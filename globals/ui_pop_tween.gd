class_name UIPopTween
extends RefCounted

# =========================
# Animation Settings
# =========================
const POP_IN_DURATION := 0.24
const POP_OUT_DURATION := 0.12

const POP_IN_START_SCALE := 0.50
const POP_IN_OVERSHOOT_SCALE := 1.10

const POP_OUT_END_SCALE := 0.82

# =========================
# Internal Metadata
# =========================
const TWEEN_META := "_ui_pop_tween"
const BASE_SCALE_META := "_ui_pop_base_scale"
const BASE_ALPHA_META := "_ui_pop_base_alpha"


# =========================
# Pop In
# =========================
static func pop_in(
	control: Control,
	duration: float = POP_IN_DURATION
) -> void:
	if not is_instance_valid(control):
		return

	_stop_existing_tween(control)

	var base_scale: Vector2 = _get_base_scale(control)
	var base_alpha: float = _get_base_alpha(control)

	control.visible = true

	# Scale around the center.
	control.pivot_offset = Vector2.ZERO
	control.pivot_offset_ratio = Vector2(0.5, 0.5)

	# Start small and transparent.
	control.scale = base_scale * POP_IN_START_SCALE
	control.modulate.a = 0.0

	var tween: Tween = control.create_tween()
	control.set_meta(TWEEN_META, tween)

	# Phase 1: Grow past the final size.
	tween.tween_property(
		control,
		"scale",
		base_scale * POP_IN_OVERSHOOT_SCALE,
		duration * 0.72
	).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)

	# Fade in alongside the growth.
	tween.parallel().tween_property(
		control,
		"modulate:a",
		base_alpha,
		duration * 0.55
	).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)

	# Phase 2: Settle back to the original size.
	tween.chain().tween_property(
		control,
		"scale",
		base_scale,
		duration * 0.28
	).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)



# =========================
# Pop Out
# =========================
static func pop_out(
	control: Control,
	duration: float = POP_OUT_DURATION
) -> void:
	if not is_instance_valid(control):
		return

	_stop_existing_tween(control)

	if not control.visible:
		return

	var base_scale: Vector2 = _get_base_scale(control)
	var base_alpha: float = _get_base_alpha(control)

	# Scale from the center of the control.
	control.pivot_offset = Vector2.ZERO
	control.pivot_offset_ratio = Vector2(0.5, 0.5)

	var tween: Tween = control.create_tween()
	control.set_meta(TWEEN_META, tween)

	# Shrink and fade out together.
	tween.set_parallel(true)

	tween.tween_property(
		control,
		"scale",
		base_scale * POP_OUT_END_SCALE,
		duration
	).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)

	tween.parallel().tween_property(
		control,
		"modulate:a",
		0.0,
		duration
	).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)

	# Hide the control after the animation finishes.
	tween.chain().tween_callback(
		func() -> void:
			if not is_instance_valid(control):
				return

			control.visible = false

			# Restore the original appearance for next time.
			control.scale = base_scale
			control.modulate.a = base_alpha
	)


# =========================
# Internal Helpers
# =========================
static func _stop_existing_tween(control: Control) -> void:
	if not control.has_meta(TWEEN_META):
		return

	var previous: Variant = control.get_meta(TWEEN_META)

	if previous is Tween and previous.is_valid():
		previous.kill()


static func _get_base_scale(control: Control) -> Vector2:
	if not control.has_meta(BASE_SCALE_META):
		control.set_meta(BASE_SCALE_META, control.scale)

	var base_scale: Vector2 = control.get_meta(BASE_SCALE_META)
	return base_scale


static func _get_base_alpha(control: Control) -> float:
	if not control.has_meta(BASE_ALPHA_META):
		control.set_meta(BASE_ALPHA_META, control.modulate.a)

	var base_alpha: float = control.get_meta(BASE_ALPHA_META)
	return base_alpha
