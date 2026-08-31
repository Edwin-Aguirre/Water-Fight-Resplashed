extends Node

var nickname: String = ""
var selected_index: int = 0
var player_options := [
	{
		"icon": preload("res://sprites/Red.png"),
		"color": Color("#b2434d"),
	},
	{
		"icon": preload("res://sprites/Orange.png"),
		"color": Color("#ce6442"),
	},
	{
		"icon": preload("res://sprites/Yellow.png"),
		"color": Color("#f3db6f"),
	},
	{
		"icon": preload("res://sprites/Green.png"),
		"color": Color("#29684a"),
	},
	{
		"icon": preload("res://sprites/Blue.png"),
		"color": Color("#346376"),
	},
	{
		"icon": preload("res://sprites/Purple.png"),
		"color": Color("#944e89"),
	},
	{
		"icon": preload("res://sprites/Pink.png"),
		"color": Color("#ef93b5"),
	},
	{
		"icon": preload("res://sprites/Cyan.png"),
		"color": Color("#aae3db"),
	},
	{
		"icon": preload("res://sprites/Black.png"),
		"color": Color("#211d25"),
	},
	{
		"icon": preload("res://sprites/Gray.png"),
		"color": Color("#7c808b"),
	},
]
