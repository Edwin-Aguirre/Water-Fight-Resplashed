extends Node

# =========================
# Saved Settings
# =========================
var xray_enabled: bool = false
var blur_amount: float = 0.0
var vignette_enabled: bool = true
var ssao_enabled: bool = false
var ssil_enabled: bool = false
var vibration_enabled: bool = true


# =========================
# Initialization Flags
# =========================
var _xray_initialized: bool = false
var _blur_initialized: bool = false
var _vignette_initialized: bool = false
var _ssao_initialized: bool = false
var _ssil_initialized: bool = false


# =========================
# Player Material
# =========================
var player_mat: BaseMaterial3D = preload("uid://d370n55wbpqei")


# =========================
# Apply Settings To Current Scene
# =========================
func apply_scene_settings() -> void:
	# X-Ray
	if not _xray_initialized:
		xray_enabled = (
			player_mat.stencil_mode
			== BaseMaterial3D.STENCIL_MODE_XRAY
		)
		_xray_initialized = true

	_apply_xray()

	# Blur
	var blur_node := get_tree().get_first_node_in_group(
		"SettingsBlur"
	) as CanvasItem

	if blur_node != null:
		var material := blur_node.material as ShaderMaterial

		if material != null:
			if not _blur_initialized:
				blur_amount = float(
					material.get_shader_parameter("blur")
				)
				_blur_initialized = true
			else:
				material.set_shader_parameter(
					"blur", blur_amount
				)

	# Vignette
	var vignette_node := get_tree().get_first_node_in_group(
		"SettingsVignette"
	) as CanvasItem

	if vignette_node != null:
		if not _vignette_initialized:
			vignette_enabled = vignette_node.visible
			_vignette_initialized = true
		else:
			vignette_node.visible = vignette_enabled

	# SSAO and SSIL
	var environment_node := get_tree().get_first_node_in_group(
		"SettingsWorldEnvironment"
	) as WorldEnvironment

	if environment_node != null:
		var environment := environment_node.environment

		if environment != null:
			if not _ssao_initialized:
				ssao_enabled = environment.ssao_enabled
				_ssao_initialized = true
			else:
				environment.ssao_enabled = ssao_enabled

			if not _ssil_initialized:
				ssil_enabled = environment.ssil_enabled
				_ssil_initialized = true
			else:
				environment.ssil_enabled = ssil_enabled


# =========================
# X-Ray
# =========================
func set_xray_enabled(enabled: bool) -> void:
	xray_enabled = enabled
	_xray_initialized = true
	_apply_xray()


func _apply_xray() -> void:
	if xray_enabled:
		player_mat.stencil_mode = BaseMaterial3D.STENCIL_MODE_XRAY
	else:
		player_mat.stencil_mode = BaseMaterial3D.STENCIL_MODE_DISABLED


# =========================
# Blur
# =========================
func set_blur_amount(value: float) -> void:
	blur_amount = value
	_blur_initialized = true

	var blur_node := get_tree().get_first_node_in_group(
		"SettingsBlur"
	) as CanvasItem

	if blur_node != null:
		var material := blur_node.material as ShaderMaterial

		if material != null:
			material.set_shader_parameter("blur", blur_amount)


# =========================
# Vignette
# =========================
func set_vignette_enabled(enabled: bool) -> void:
	vignette_enabled = enabled
	_vignette_initialized = true

	var vignette_node := get_tree().get_first_node_in_group(
		"SettingsVignette"
	) as CanvasItem

	if vignette_node != null:
		vignette_node.visible = vignette_enabled


# =========================
# SSAO
# =========================
func set_ssao_enabled(enabled: bool) -> void:
	ssao_enabled = enabled
	_ssao_initialized = true

	var environment_node := get_tree().get_first_node_in_group(
		"SettingsWorldEnvironment"
	) as WorldEnvironment

	if environment_node != null:
		if environment_node.environment != null:
			environment_node.environment.ssao_enabled = ssao_enabled


# =========================
# SSIL
# =========================
func set_ssil_enabled(enabled: bool) -> void:
	ssil_enabled = enabled
	_ssil_initialized = true

	var environment_node := get_tree().get_first_node_in_group(
		"SettingsWorldEnvironment"
	) as WorldEnvironment

	if environment_node != null:
		if environment_node.environment != null:
			environment_node.environment.ssil_enabled = ssil_enabled

# =========================
# Controller Vibration
# =========================
func set_vibration_enabled(enabled: bool) -> void:
	vibration_enabled = enabled

	if not enabled:
		InputManager.stop_controller_vibration()
