extends Node3D

const PLAYER_SPEED: float = 5.0
const PLAYER_ACCELERATION: float = 10.0

const MOUNT_DATA := {
	0: {"color": Color("b2434d"), "y": 0.0,  "z": 0.0},  # car
	1: {"color": Color("643747"), "y": 0.25, "z": 0.0},  # snail
	2: {"color": Color("a5b0b6"), "y": 0.0,  "z": 0.1},  # shopping cart
}

var particle_color: Color = Color.WHITE
var original_position_keys: Dictionary = {}
var has_cached_keys: bool = false
var _hide_id := 0

@onready var particle_explosion: GPUParticles3D = $ParticleExplosion
@onready var mount: MeshInstance3D = $Mount
@onready var player: CharacterBody3D = $"../.."

func reset_mount() -> void:
	particle_explosion.emitting = false
	particle_explosion.one_shot = false
	
	var anim = player.animation_player.get_animation("mount_idle")
	
	# Restore original keyframes
	for track_idx in original_position_keys.keys():
		var values = original_position_keys[track_idx]
		
		for key_idx in range(values.size()):
			anim.track_set_key_value(track_idx, key_idx, values[key_idx])
	
	# Allow caching again if needed later
	has_cached_keys = false
	original_position_keys.clear()

func setup_mount(frame: int) -> void:
	var data: Dictionary = MOUNT_DATA[frame]
	particle_color = data["color"]
	mount.current_frame = frame
	adjust_player_offset(data["y"], data["z"])
	show_mount()

func show_mount() -> void:
	_hide_id += 1  # cancels any pending hide from a previous mount
	show()
	mount.show()
	particle_explosion.material_override.albedo_color = particle_color

func hide_mount() -> void:
	_hide_id += 1
	var my_id := _hide_id
	mount.hide()
	player.move_speed = PLAYER_SPEED
	player.acceleration = PLAYER_ACCELERATION
	start_particles()
	await get_tree().create_timer(particle_explosion.lifetime).timeout
	if my_id != _hide_id:
		return  # a new mount was picked up in the meantime
	reset_mount()
	hide()

func start_particles() -> void:
	particle_explosion.show()
	particle_explosion.one_shot = true
	particle_explosion.emitting = true

func adjust_player_offset(y_amount: float, z_amount: float) -> void:
	var anim = player.animation_player.get_animation("mount_idle")
	
	for track_idx in range(anim.get_track_count()):
		if anim.track_get_type(track_idx) != Animation.TYPE_VALUE:
			continue
		
		var path = anim.track_get_path(track_idx)
		if not str(path).ends_with(":position"):
			continue
		
		# Cache original values only once
		if not has_cached_keys:
			original_position_keys[track_idx] = []
		
		for key_idx in range(anim.track_get_key_count(track_idx)):
			var original_value
			
			if not has_cached_keys:
				var value = anim.track_get_key_value(track_idx, key_idx)
				original_position_keys[track_idx].append(value)
				original_value = value
			else:
				# Always start from original values
				original_value = original_position_keys[track_idx][key_idx]
			
			if original_value is Vector3:
				var new_value = original_value
				new_value.y += y_amount
				new_value.z += z_amount
				
				anim.track_set_key_value(track_idx, key_idx, new_value)
	
	has_cached_keys = true
