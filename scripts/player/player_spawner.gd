extends Node3D

const PLAYER = preload("uid://cy7fctg1ku030")

@onready var player_spawner: FusionSpawner = $PlayerSpawner
@onready var player_spawn_points: Node3D = $PlayerSpawnPoints

func _ready() -> void:
	var lobbies = get_tree().get_nodes_in_group("Lobby")
	for lobby in lobbies:
		lobby.queue_free()
	
	#Stop the game from instantly dying when the window is closed
	get_tree().set_auto_accept_quit(false) 

	player_spawner.add_spawnable_scene(PLAYER)
	spawn_player()

#TEMP FOR TESTING
func _input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		# 1. Turn auto-quit back on so the main menu can close normally
		get_tree().set_auto_accept_quit(true)
		
		# 2. Await the despawn so the disconnect logic actually finishes
		await despawn_player()
		
		# 3. Now it is safe to change scenes
		get_tree().change_scene_to_file("res://scenes/shared/ui/connect_to_server.tscn")

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		await despawn_player()
		get_tree().quit()

func spawn_player() -> void:
	var spawns = player_spawn_points.get_children()
	if spawns.is_empty():
		push_error("No spawn points found!")
		return

	var my_id = Fusion.get_local_player_id()
	var current_ids: Array[int] = []
	
	# 1. Grab the room data directly
	var room = Fusion.get_room()
	
	# 2. Loop through the array of dictionaries and extract the "number"
	if room and room.get("players") != null:
		for p in room.players:
			# Safely grab the ID number from the dictionary
			var player_number = p.get("number", -1)
			if player_number != -1 and not current_ids.has(player_number):
				current_ids.append(player_number)
				
	# 3. Safety net: Always ensure our own ID is in the list
	if not current_ids.has(my_id):
		current_ids.append(my_id)
		
	# 4. Sort the list deterministically
	current_ids.sort()
	
	print("My ID: ", my_id, " | Sorted Room IDs: ", current_ids)
	
	# 5. Find our exact index
	var assigned_index = current_ids.find(my_id)
	
	if assigned_index == -1:
		assigned_index = 0
		
	# 6. Wrap around safely using modulo
	var spawn_index = assigned_index % spawns.size()
	var spawn_point = spawns[spawn_index]

	# 7. Spawn and position
	var player = player_spawner.spawn(PLAYER)
	player.global_position = spawn_point.global_position

func despawn_player() -> void:
	var player = get_tree().get_first_node_in_group("Player")
	player_spawner.despawn(player)
	await get_tree().create_timer(0.15).timeout 
	Fusion.disconnect_from_photon()
