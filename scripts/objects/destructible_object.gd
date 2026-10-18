@tool
extends Area3D

@export_range(0, 3, 1) var model_type: int:
	set(value):
		model_type = value
		_update_model()

@export var particle_color: Color = Color.WHITE
@export var can_spawn_powerup: bool = true

@onready var particle_explosion: GPUParticles3D = $ParticleExplosion
@onready var framed_mesh_instance: MeshInstance3D = $FramedMeshInstance
@onready var collision_shape_3d: CollisionShape3D = $FramedMeshInstance/StaticBody3D/CollisionShape3D
var powerup_spawner: FusionSpawner

var triggered : bool = false
signal destroyed

func _ready():
	if Engine.is_editor_hint():
		return
	
	powerup_spawner = get_tree().get_first_node_in_group("PowerupSpawner")

func _update_model():
	var mesh = get_node("FramedMeshInstance")
	if mesh:
		mesh.current_frame = model_type

@rpc("any_peer", "call_local", "reliable")
func destroy() -> void:
	if triggered:
		return

	triggered = true

	framed_mesh_instance.hide()
	collision_shape_3d.disabled = true
	particle_explosion.particle_color = particle_color
	particle_explosion.play_particles()

	if Fusion.is_master_client():
		emit_signal("destroyed")

func _on_area_entered(area: Area3D) -> void:
	if triggered:
		return

	if area.is_in_group("Splash"):
		destroy_object()
		
		if Fusion.is_master_client():
			if can_spawn_powerup:
				var powerup_index = randi() % powerup_spawner.spawnable_scenes.size()
				spawn_powerup(powerup_index)

func spawn_powerup(powerup_index: int) -> void:
	var powerup_scene = powerup_spawner.get_spawnable_scene(powerup_index)
	var instance = powerup_spawner.spawn(powerup_scene)
	instance.global_position = global_position

func destroy_object() -> void:
	Fusion.rpc(destroy)
	AudioManager.play_sfx(AudioManager.DESTROY)
