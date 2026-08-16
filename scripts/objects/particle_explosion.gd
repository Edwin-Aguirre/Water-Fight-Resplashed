extends GPUParticles3D

@export var particle_color: Color

func play_particles() -> void:
	material_override.albedo_color = particle_color
	one_shot = true
	emitting = true

func _on_finished() -> void:
	get_parent().queue_free()
