class_name PlayerHealth
extends Node3D

@export var heart_scene: PackedScene
@export var hearts: Array[Node3D]

@export var max_health: int = 3
var health: int = 3

@export var spacing: float = 1.0


# =========================
# Ready (ensure correct start)
# =========================
func _ready() -> void:
	# Sync health with existing hearts (prevents mismatch bugs)
	health = hearts.size()
	update_heart_positions()
	show_hearts()


# =========================
# Damage
# =========================
func take_damage() -> void:
	show_hearts()
	AudioManager.play_sfx(AudioManager.HURT)

	if health <= 0:
		return

	health -= 1

	# Update the HUD immediately, including when health reaches 0.
	sync_health_ui()

	var lost_heart = hearts[health]
	var anim_player = lost_heart.get_node("AnimationPlayer")
	anim_player.play("heart")

	hearts.remove_at(health)

	await anim_player.animation_finished
	lost_heart.queue_free()

	update_heart_positions()


# =========================
# Spawn Heart (shared helper)
# =========================
func _spawn_heart() -> void:
	var new_heart = heart_scene.instantiate()
	add_child(new_heart)

	new_heart.scale = Vector3.ZERO

	# Add to the array FIRST so layout is correct
	hearts.append(new_heart)

	# Animate scale
	var tween = create_tween()
	tween.tween_property(new_heart, "scale", Vector3.ONE, 0.2)


# =========================
# Add Heart (CAPPED)
# =========================
func add_heart() -> void:
	show_hearts()

	# Prevent exceeding max health
	if health >= max_health:
		return

	_spawn_heart()
	health += 1

	update_heart_positions()

	# Update HUD after gaining a heart
	sync_health_ui()


# =========================
# Layout System
# =========================
func update_heart_positions() -> void:
	if hearts.is_empty():
		return

	var count = hearts.size()

	for i in range(count):
		var heart = hearts[i]

		if not is_instance_valid(heart):
			continue

		# Centered layout (stable, no drift)
		var target_x = (i - (count - 1) / 2.0) * spacing

		var tween = create_tween()
		tween.tween_property(heart, "position:x", target_x, 0.2)


# =========================
# HUD Synchronization
# =========================
func sync_health_ui() -> void:
	var current_node: Node = self
	var true_player: Player = null

	while current_node != null:
		if current_node is Player:
			true_player = current_node
			break

		current_node = current_node.get_parent()

	if true_player \
	and not true_player.is_bot \
	and true_player.is_node_ready() \
	and true_player.has_node("FusionReplicator"):
		Fusion.rpc_to(
			Fusion.TARGET_OWNER,
			true_player.receive_health_ui_rpc,
			health,
			max_health
		)


# =========================
# Show Hearts
# =========================
func show_hearts() -> void:
	var tween = create_tween()

	# Scale up to 0.75
	tween.tween_property(
		self,
		"scale",
		Vector3(0.75, 0.75, 0.75),
		0.2
	).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

	tween.tween_interval(3.0)

	# Scale down to a tiny number instead of absolute zero
	tween.tween_property(
		self,
		"scale",
		Vector3(0.001, 0.001, 0.001),
		0.2
	).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)


# =========================
# Reset Health
# =========================
func reset_health() -> void:
	for heart in hearts:
		if is_instance_valid(heart):
			heart.queue_free()

	hearts.clear()

	for i in range(max_health):
		var new_heart = heart_scene.instantiate()
		add_child(new_heart)
		hearts.append(new_heart)

	health = max_health

	update_heart_positions()
	sync_health_ui()


# =========================
# Sync Damage Visuals
# =========================
func sync_damage_visuals(current_health: int) -> void:
	if current_health >= health:
		return

	health = current_health

	if health < hearts.size():
		var lost_heart = hearts[health]

		if is_instance_valid(lost_heart):
			var anim_player = lost_heart.get_node("AnimationPlayer")
			anim_player.play("heart")

			hearts.remove_at(health)

			await anim_player.animation_finished
			lost_heart.queue_free()

			update_heart_positions()


# =========================
# Sync Heart Gain Visuals
# =========================
func sync_heart_gain_visuals(current_health: int) -> void:
	# Mirrors sync_damage_visuals. The player who picked up the heart
	# already has this health value, so the call does nothing for them.
	if current_health <= health:
		return

	var target_health: int = mini(current_health, max_health)

	show_hearts()

	while health < target_health:
		_spawn_heart()
		health += 1

	update_heart_positions()
