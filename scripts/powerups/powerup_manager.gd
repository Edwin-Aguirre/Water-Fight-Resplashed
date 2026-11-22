extends Node

var active_effects = []
var active_pickup_scenes: Array[PackedScene] = []

func apply_powerup(powerup: PowerUp, player):
	var existing_effects = active_effects.filter(func(e):
		return e.get_script() == powerup.effect
	)

	# Not stackable → replace
	if not powerup.stackable and existing_effects.size() > 0:
		for e in existing_effects:
			remove_effect(e)

	# At max stacks → do nothing (unless unlimited)
	if not powerup.unlimited_stacks and existing_effects.size() >= powerup.max_stacks:
		return

	var effect = powerup.effect.new()
	effect.player = player
	
	add_child(effect)
	effect.apply()
	
	active_effects.append(effect)
	
	if powerup.duration > 0:
		await get_tree().create_timer(powerup.duration).timeout
		remove_effect(effect)

func remove_effect(effect):
	if effect in active_effects:
		# Remove from tracking before awaiting cleanup.
		active_effects.erase(effect)

		await effect.remove()
		effect.queue_free()

func clear_all_powerups() -> void:
	for effect in active_effects.duplicate():
		await remove_effect(effect)

func can_apply_powerup(powerup: PowerUp) -> bool:
	var existing_effects = active_effects.filter(func(e):
		return e.get_script() == powerup.effect
	)

	if not powerup.stackable and existing_effects.size() > 0:
		return true

	if not powerup.unlimited_stacks and existing_effects.size() >= powerup.max_stacks:
		return false

	return true

func clear_tracked_drops() -> void:
	active_pickup_scenes.clear()
