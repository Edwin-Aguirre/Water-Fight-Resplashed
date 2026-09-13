extends Node3D

@export var spawn_points: Array[Node3D]

@onready var parachute_timer: Timer = $ParachuteTimer
@onready var parachute_spawner: FusionSpawner = $ParachuteSpawner

var destroyed_count: int = 0
var total_destructibles: int = 0


# =========================
# Ready
# =========================

func _ready() -> void:
	hide_all_landing_zones()
	
	parachute_timer.timeout.connect(_on_parachute_timer_timeout)

	var destructibles = get_tree().get_nodes_in_group("destructible")
	total_destructibles = destructibles.size()
	
	for obj in destructibles:
		if obj.has_signal("destroyed"):
			obj.connect("destroyed", Callable(self, "_on_object_destroyed"))


# =========================
# Destructibles
# =========================

func _on_object_destroyed() -> void:
	destroyed_count += 1
	
	if destroyed_count >= total_destructibles and parachute_timer.is_stopped():
		parachute_timer.start()


# =========================
# Parachute Timer
# =========================

func _on_parachute_timer_timeout() -> void:
	if spawn_points.size() == 0:
		return
	
	if parachute_spawner.spawnable_scenes == null:
		return
	
	# Keep the original working spawn authority check.
	if Fusion.is_master_client():
		var spawn_index = randi_range(
			0,
			spawn_points.size() - 1
		)
		
		spawn_parachute(
			spawn_points[spawn_index],
			spawn_index
		)


# =========================
# Landing Zones
# =========================

func hide_all_landing_zones() -> void:
	for spawn_point in spawn_points:
		var landing_zone = spawn_point.get_node("LandingZone")
		var collision_shape = landing_zone.get_node("CollisionShape3D")
		
		landing_zone.hide()
		collision_shape.set_deferred("disabled", true)


func show_selected_landing_zone(spawn_index: int) -> void:
	if spawn_index < 0 or spawn_index >= spawn_points.size():
		return
	
	hide_all_landing_zones()
	
	var spawn_point = spawn_points[spawn_index]
	var landing_zone = spawn_point.get_node("LandingZone")
	var collision_shape = landing_zone.get_node("CollisionShape3D")
	
	landing_zone.show()
	collision_shape.set_deferred("disabled", false)


func disable_landing_zone(spawn_index: int) -> void:
	if spawn_index < 0 or spawn_index >= spawn_points.size():
		return
	
	var spawn_point = spawn_points[spawn_index]
	var landing_zone = spawn_point.get_node("LandingZone")
	var collision_shape = landing_zone.get_node("CollisionShape3D")
	
	collision_shape.set_deferred("disabled", true)
	landing_zone.hide()


# =========================
# Spawn Parachute
# =========================

func spawn_parachute(
	spawn_point: Node3D,
	spawn_index: int
) -> void:
	var instance = parachute_spawner.spawn()
	
	instance.global_position = spawn_point.global_position
	
	instance.landing_zone_index = spawn_index
