extends RigidBody3D

@export var splash: PackedScene
@onready var waterballoon: MeshInstance3D = $Waterballoon

var thrower: Player = null
var thrower_team: int = 0

var throw_force: float = 5.0
var arc_height: float = 2.5
var has_hit: bool = false
var splash_size: Vector3 = Vector3.ONE

func launch(direction: Vector3) -> void:
	var velocity = direction * throw_force
	velocity.y += arc_height
	linear_velocity = velocity
	angular_velocity = Vector3(randf() * 5, randf() * 5, randf() * 5)

func _on_body_entered(_body: Node) -> void:
	if has_hit:
		return
	
	has_hit = true
	
	await get_tree().create_timer(1.0).timeout
	
	call_deferred("queue_free")
	
	var splash_scene = splash.instantiate()
	
	splash_scene.thrower = thrower
	splash_scene.thrower_team = thrower_team
	
	get_parent().add_child(splash_scene)
	
	splash_scene.global_position = global_position
	splash_scene.get_child(3).emitting = true
	splash_scene.scale = splash_size


func _on_visible_on_screen_notifier_3d_screen_exited() -> void:
	queue_free()
