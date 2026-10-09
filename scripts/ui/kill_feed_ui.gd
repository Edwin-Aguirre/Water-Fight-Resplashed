extends Control

const KILL_FEED_ENTRY = preload("uid://irhtwfj4w4do")
const MAX_ENTRIES: int = 3

@onready var entries_container: VBoxContainer = $VBoxContainer

func add_kill(
	killer_nickname: String,
	killer_icon_index: int,
	victim_nickname: String,
	victim_icon_index: int
) -> void:
	var entry = KILL_FEED_ENTRY.instantiate()

	entries_container.add_child(entry)

	entry.setup(
		killer_nickname,
		killer_icon_index,
		victim_nickname,
		victim_icon_index
	)
	
	while entries_container.get_child_count() > MAX_ENTRIES:
		var oldest_entry = entries_container.get_child(0)
		entries_container.remove_child(oldest_entry)
		oldest_entry.queue_free()

func show_elimination(
	killer_nickname: String,
	killer_icon_index: int,
	victim_nickname: String,
	victim_icon_index: int
) -> void:
	add_kill(
		killer_nickname,
		killer_icon_index,
		victim_nickname,
		victim_icon_index
	)
