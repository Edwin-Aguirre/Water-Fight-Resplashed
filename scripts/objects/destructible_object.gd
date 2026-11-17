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

var triggered: bool = false
var powerup_spawned: bool = false

signal destroyed

func _ready() -> void:
	if Engine.is_editor_hint():
		return

	powerup_spawner = get_tree().get_first_node_in_group("PowerupSpawner")

func _update_model() -> void:
	var mesh = get_node_or_null("FramedMeshInstance")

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
		destroyed.emit()

		if can_spawn_powerup and not powerup_spawned:
			powerup_spawned = true
			_spawn_random_powerup()

func _on_area_entered(area: Area3D) -> void:
	if triggered:
		return

	if area.is_in_group("Splash"):
		destroy_object(area)

func destroy_object(splash: Area3D) -> void:
	if triggered:
		return

	var splash_thrower: Player = splash.get("thrower") as Player

	InputManager.vibrate_player(splash_thrower, 0.5, 0, 0.1)

	Fusion.rpc(destroy)
	AudioManager.play_sfx(AudioManager.DESTROY)

func _spawn_random_powerup() -> void:
	if powerup_spawner == null:
		push_warning("PowerupSpawner is null for " + name)
		return

	if powerup_spawner.spawnable_scenes.is_empty():
		push_warning("No power-up scenes assigned to PowerupSpawner.")
		return

	var powerup_index: int = randi() % powerup_spawner.spawnable_scenes.size()
	spawn_powerup(powerup_index)

func spawn_powerup(powerup_index: int) -> void:
	if not Fusion.is_master_client():
		return

	var powerup_scene = powerup_spawner.get_spawnable_scene(powerup_index)

	if powerup_scene == null:
		push_warning("Power-up scene is null for index " + str(powerup_index))
		return

	var instance = powerup_spawner.spawn(powerup_scene)

	if instance == null:
		push_warning("PowerupSpawner.spawn() returned null.")
		return

	instance.global_position = global_position
