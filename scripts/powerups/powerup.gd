extends Resource
class_name PowerUp

@export var name: String
@export var duration: float = 5.0
@export var effect: Script
@export var max_stacks: int = 1   # how many of this powerup can be active
@export var unlimited_stacks: bool = false
@export var stackable: bool = true
@export var can_drop: bool = true
