extends RigidBody3D

@export var splash: PackedScene
@onready var waterballoon: MeshInstance3D = $Waterballoon

var thrower: Player = null
var thrower_team: int = 0

var throw_force: float = 5.0
var arc_height: float = 2.5
var has_hit: bool = false
var splash_size: Vector3 = Vector3.ONE

func _physics_process(_delta: float) -> void:
	if global_position.y < -5.0:
		queue_free()

func launch(direction: Vector3) -> void:
	var velocity = direction * throw_force
	velocity.y += arc_height
	linear_velocity = velocity
	angular_velocity = Vector3(randf() * 5, randf() * 5, randf() * 5)

func play_hit_tween() -> void:
	var original_scale := waterballoon.scale
	
	# Stop the balloon from continuing to move.
	freeze = true
	linear_velocity = Vector3.ZERO
	angular_velocity = Vector3.ZERO
	
	# Squash down and outward.
	var squash_scale := Vector3(
		original_scale.x * 1.35,
		original_scale.y * 0.55,
		original_scale.z * 1.35
	)
	
	var tween := create_tween()
	tween.set_trans(Tween.TRANS_BACK)
	tween.set_ease(Tween.EASE_OUT)
	
	# Quick squash.
	tween.tween_property(
		waterballoon,
		"scale",
		squash_scale,
		0.06
	)
	
	# Pop back slightly smaller before disappearing.
	tween.tween_property(
		waterballoon,
		"scale",
		original_scale * 0.15,
		0.08
	).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)

func _on_body_entered(_body: Node) -> void:
	if has_hit:
		return
	
	has_hit = true
	
	var original_scale := waterballoon.scale
	
	# =========================
	# Impact squash
	# =========================
	var squash_scale := Vector3(
		original_scale.x * 1.3,
		original_scale.y * 0.65,
		original_scale.z * 1.3
	)
	
	var squash_tween := create_tween()
	squash_tween.set_trans(Tween.TRANS_QUAD)
	squash_tween.set_ease(Tween.EASE_OUT)
	
	squash_tween.tween_property(
		waterballoon,
		"scale",
		squash_scale,
		0.08
	)
	
	squash_tween.tween_property(
		waterballoon,
		"scale",
		original_scale,
		0.12
	)
	
	# =========================
	# Wait until balloon stops
	# bouncing
	# =========================
	await get_tree().physics_frame
	
	while linear_velocity.length() > 0.2:
		await get_tree().physics_frame
	
	# =========================
	# Wait before exploding
	# =========================
	await get_tree().create_timer(1.0).timeout
	
	# =========================
	# Final warning pulse
	# =========================
	var warning_tween := create_tween()
	warning_tween.set_trans(Tween.TRANS_BACK)
	warning_tween.set_ease(Tween.EASE_OUT)
	
	warning_tween.tween_property(
		waterballoon,
		"scale",
		original_scale * 1.15,
		0.08
	)
	
	warning_tween.tween_property(
		waterballoon,
		"scale",
		original_scale * 0.9,
		0.06
	)
	
	warning_tween.tween_property(
		waterballoon,
		"scale",
		original_scale * 1.1,
		0.05
	)
	
	await warning_tween.finished
	
	# =========================
	# Create splash
	# =========================
	var splash_scene = splash.instantiate()
	AudioManager.play_sfx(AudioManager.SPLASH)
	
	splash_scene.thrower = thrower
	splash_scene.thrower_team = thrower_team
	
	splash_scene.scale = splash_size

	get_parent().add_child(splash_scene)

	splash_scene.global_position = global_position
	splash_scene.get_child(3).emitting = true
	splash_scene.scale = splash_size

	call_deferred("queue_free")
