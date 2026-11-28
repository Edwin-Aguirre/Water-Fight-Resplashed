extends Area3D

@export var powerup: PowerUp

@onready var animation_player: AnimationPlayer = $AnimationPlayer
@onready var pickup_replicator: FusionReplicator = $FusionReplicator  # adjust to your node name

var _collected := false


func _on_body_entered(body):
	if _collected or not body is Player:
		return
	# Only the peer that owns this player decides pickups
	if not body.fusion_replicator.has_authority():
		return
	# Dying players can't re-collect their own drops
	if body.is_dead:
		return
	var manager = body.get_node_or_null("PowerUpManager")
	if manager == null:
		return

	_collected = true

	if manager.can_apply_powerup(powerup):
		manager.apply_powerup(powerup, body)

		if powerup.duration == 0 and powerup.can_drop:
			manager.active_pickup_scenes.append(load(scene_file_path) as PackedScene)

		if not body.is_bot:
			body.receive_powerup_ui_rpc(powerup.name, powerup.duration)

	InputManager.vibrate_player(body, 0.5, 0, 0.1)

	# Shrink animation on every screen
	Fusion.rpc(collect_visual_rpc)

	# Only the pickup's owner may despawn it
	if pickup_replicator.has_authority():
		_despawn_after_delay()
	else:
		Fusion.rpc_to(Fusion.TARGET_OWNER, request_despawn_rpc)


@rpc("any_peer", "call_local", "reliable")
func collect_visual_rpc() -> void:
	_collected = true  # also blocks other peers from grabbing it mid-animation

	var tween = create_tween()
	tween.tween_property(
		self,
		"scale",
		Vector3(0.01, 0.01, 0.01),
		0.2
	).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)


@rpc("any_peer", "call_remote", "reliable")
func request_despawn_rpc() -> void:
	if pickup_replicator.has_authority():
		_despawn_after_delay()


func _despawn_after_delay() -> void:
	await get_tree().create_timer(0.5).timeout

	if not is_inside_tree():
		return

	var spawner: FusionSpawner = get_tree().get_first_node_in_group("PowerupSpawner")
	spawner.despawn(self)  # removes it on all clients


func _on_animation_player_animation_finished(anim_name: StringName) -> void:
	if anim_name == "drop":
		animation_player.play("pickup")
