extends Node

signal get_powerup(powerup: PowerUp)
signal get_health(health: PlayerHealth)
signal get_player(player: Player)

func emit_get_powerup(powerup: PowerUp) -> void:
	get_powerup.emit(powerup)

func emit_get_health(health: PlayerHealth) -> void:
	get_health.emit(health)

func emit_get_player(player: Player) -> void:
	get_player.emit(player)
