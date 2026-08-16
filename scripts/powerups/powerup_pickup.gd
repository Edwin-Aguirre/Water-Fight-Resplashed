extends Area3D

@export var powerup: PowerUp

func _on_body_entered(body):
	if body.has_node("PowerUpManager"):
		var manager = body.get_node("PowerUpManager")
		manager.apply_powerup(powerup, body)
		var tween = create_tween()
		tween.tween_property(self, "scale", Vector3(0.01, 0.01, 0.01), 0.2)\
		.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
		await get_tree().create_timer(0.5).timeout
		call_deferred("queue_free")
