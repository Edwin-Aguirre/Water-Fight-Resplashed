extends RigidBody3D

@onready var particle_explosion: GPUParticles3D = $ParticleExplosion
@onready var framed_mesh_instance: MeshInstance3D = $FramedMeshInstance
@onready var fusion_replicator: FusionSharedReplicator = $FusionReplicator
@onready var collision_shape_3d: CollisionShape3D = $CollisionShape3D

var _random_parachute: int = 0
var powerup_spawner: FusionSpawner
var has_landed: bool = false

# =========================
# Networked Landing Zone
# =========================

var _landing_zone_index: int = -1

var landing_zone_index: int:
	get:
		return _landing_zone_index
	set(value):
		_landing_zone_index = value
		
		var parachute_spawner = get_tree().get_first_node_in_group("ParachuteSpawner")
		
		if parachute_spawner == null:
			return
		
		if value >= 0:
			parachute_spawner.show_selected_landing_zone(value)
		else:
			parachute_spawner.hide_all_landing_zones()


# =========================
# Networked Parachute Frame
# =========================

var random_parachute: int:
	get:
		return _random_parachute
	set(value):
		_random_parachute = value
		framed_mesh_instance.current_frame = value


# =========================
# Ready
# =========================

func _ready() -> void:
	if fusion_replicator.has_authority():
		var value = randi_range(0, 5)
		_set_parachute.rpc(value)
	
	powerup_spawner = get_tree().get_first_node_in_group("PowerupSpawner")


# =========================
# Landing
# =========================

func _on_body_entered(body: Node) -> void:
	if has_landed:
		return

	if body.name == "Ground":
		has_landed = true
		
		# Disable the landing zone for everyone.
		_disable_landing_zone.rpc()
		
		await get_tree().create_timer(1).timeout
		
		framed_mesh_instance.hide()
		collision_shape_3d.disabled = true
		particle_explosion.play_particles()
		
		if fusion_replicator.has_authority():
			var powerup_index = randi() % powerup_spawner.spawnable_scenes.size()
			spawn_powerup(powerup_index)


# =========================
# Disable Landing Zone
# =========================

@rpc("authority", "call_local", "reliable")
func _disable_landing_zone() -> void:
	if landing_zone_index < 0:
		return
	
	var parachute_spawner = get_tree().get_first_node_in_group("ParachuteSpawner")
	
	if parachute_spawner == null:
		return
	
	parachute_spawner.disable_landing_zone(landing_zone_index)


# =========================
# Set Parachute Frame
# =========================

@rpc("authority", "call_local", "reliable")
func _set_parachute(value: int):
	random_parachute = value


# =========================
# Spawn Powerup
# =========================

func spawn_powerup(powerup_index: int) -> void:
	var powerup_scene = powerup_spawner.get_spawnable_scene(powerup_index)
	var instance = powerup_spawner.spawn(powerup_scene)
	
	instance.global_position = global_position
