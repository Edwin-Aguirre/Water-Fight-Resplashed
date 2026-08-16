extends Node3D

@export var spawn_points: Array[Node3D]

@onready var parachute_timer: Timer = $ParachuteTimer
@onready var parachute_spawner: FusionSpawner = $ParachuteSpawner

var destroyed_count: int = 0
var total_destructibles: int = 0

func _ready() -> void:
	parachute_timer.timeout.connect(_on_parachute_timer_timeout)

	var destructibles = get_tree().get_nodes_in_group("destructible")
	total_destructibles = destructibles.size()
	
	for obj in destructibles:
		if obj.has_signal("destroyed"):
			obj.connect("destroyed", Callable(self, "_on_object_destroyed"))

func _on_object_destroyed() -> void:
	destroyed_count += 1
	
	if destroyed_count >= total_destructibles and parachute_timer.is_stopped():
		parachute_timer.start()

func _on_parachute_timer_timeout() -> void:
	if spawn_points.size() == 0 or parachute_spawner.spawnable_scenes == null:
		return
	
	if Fusion.is_master_client():
		var spawn_point = spawn_points.pick_random()
		spawn_parachute(spawn_point)

func spawn_parachute(spawn_point: Node3D) -> void:
	var instance = parachute_spawner.spawn()
	instance.global_position = spawn_point.global_position
