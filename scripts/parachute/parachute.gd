extends RigidBody3D

@onready var particle_explosion: GPUParticles3D = $ParticleExplosion
@onready var framed_mesh_instance: MeshInstance3D = $FramedMeshInstance
@onready var fusion_replicator: FusionSharedReplicator = $FusionReplicator

var _random_parachute: int = 0
var powerup_spawner: FusionSpawner
var has_landed: bool = false

var random_parachute: int:
	get:
		return _random_parachute
	set(value):
		_random_parachute = value
		framed_mesh_instance.current_frame = value

func _ready() -> void:
	if fusion_replicator.has_authority(): # Ensure only the server dictates the parachute frame
		var value = randi_range(0, 5)
		_set_parachute.rpc(value)
	
	powerup_spawner = get_tree().get_first_node_in_group("PowerupSpawner")

func _on_body_entered(body: Node) -> void:
	# Exit early if we've already hit the ground once
	if has_landed:
		return

	if body.name == "Ground":
		has_landed = true 
		
		# 1. EVERYONE waits 1 second and plays the visual effects locally
		await get_tree().create_timer(1).timeout
		framed_mesh_instance.hide()
		particle_explosion.play_particles()
		
		# 2. ONLY the Master Client spawns the powerup
		if fusion_replicator.has_authority():
			var powerup_index = randi() % powerup_spawner.spawnable_scenes.size()
			spawn_powerup(powerup_index) 

@rpc("authority", "call_local", "reliable")
func _set_parachute(value: int):
	random_parachute = value

func spawn_powerup(powerup_index: int) -> void:
	var powerup_scene = powerup_spawner.get_spawnable_scene(powerup_index)
	var instance = powerup_spawner.spawn(powerup_scene)
	instance.global_position = global_position
