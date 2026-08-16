extends Node3D

@export var target: CharacterBody3D
@export var follow_speed: float = 6.0
@export var look_ahead_distance: float = 2.5
@export var look_ahead_smoothing: float = 5.0

var look_ahead_offset: Vector3 = Vector3.ZERO

func _physics_process(delta):

	if target == null:
		return

	# Get player velocity
	var vel = Vector3.ZERO
	if target.has_method("get_velocity"):
		vel = target.get_velocity()

	# Direction player is moving
	var dir = vel
	dir.y = 0
	
	if dir.length() > 0.1:
		dir = dir.normalized()

	var target_offset = dir * look_ahead_distance

	# Smooth the look ahead
	look_ahead_offset = look_ahead_offset.lerp(target_offset, delta * look_ahead_smoothing)

	# Final camera position
	var desired_position = target.global_position + look_ahead_offset

	global_position = global_position.lerp(desired_position, delta * follow_speed)
