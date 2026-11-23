extends Control

const PANEL_TARGET_SIZE : Vector2 = Vector2(100, 50)

@onready var heart_panel: Panel = %HeartPanel
@onready var waterballoon_panel: Panel = %WaterballoonPanel
@onready var dumbell_panel: Panel = %DumbellPanel
@onready var waterbottle_panel: Panel = %WaterbottlePanel
@onready var shoes_panel: Panel = %ShoesPanel
@onready var shield_panel: Panel = %ShieldPanel

@onready var heart_icons: Array[TextureRect] = [%Heart1,%Heart2,%Heart3]
@onready var waterballoon_icons: Array[TextureRect] = [%Waterballoon1,%Waterballoon2,%Waterballoon3]
@onready var dumbell_icons: Array[TextureRect] = [%Dumbell1, %Dumbell2]
@onready var waterbottle_icons: Array[TextureRect] = [%Waterbottle1, %Waterbottle2]
@onready var shoes_icon: TextureRect = %Shoes
@onready var shoes_material: ShaderMaterial = shoes_icon.material

@onready var shield_icon: TextureRect = %Shield
@onready var shield_material: ShaderMaterial = shield_icon.material

@onready var speed_timer: Timer = $SpeedTimer
@onready var shield_timer: Timer = $ShieldTimer

var playerNode
var panel_tweens: Dictionary = {}

func _ready() -> void:
	SignalHub.get_powerup.connect(on_get_power_up)
	SignalHub.get_health.connect(on_get_health)
	SignalHub.get_player.connect(on_get_player)
	
	var temporary_panels = [dumbell_panel, waterbottle_panel, shoes_panel, shield_panel]
	for panel in temporary_panels:
		panel.visible = false
		panel.custom_minimum_size = Vector2.ZERO
		panel.modulate.a = 0.0
		panel.pivot_offset_ratio = Vector2(0.5, 0.5)
		panel.modulate.a = 0.0

func _process(_delta: float) -> void:
	if shield_timer.time_left > 0:
		var progress = shield_timer.time_left / shield_timer.wait_time
		shield_material.set_shader_parameter("fade_progress", progress)
	else:
		if shield_panel.visible and not shield_panel.get_meta("is_hiding", false):
			hide_panel_smoothly(shield_panel)
			
	if speed_timer.time_left > 0:
		var progress = speed_timer.time_left / speed_timer.wait_time
		shoes_material.set_shader_parameter("fade_progress", progress)
	else:
		if shoes_panel.visible and not shoes_panel.get_meta("is_hiding", false):
			hide_panel_smoothly(shoes_panel)

func on_get_power_up(powerup: PowerUp, player: Player) -> void:
	# Only update the UI for this player's powerups.
	if not is_instance_valid(playerNode) or player != playerNode:
		return

	match powerup.name:
		"HeartPowerup":
			pop_up_panel(heart_panel)
		"WaterBalloonPowerup":
			update_waterballoon_icons()
			pop_up_panel(waterballoon_panel)
		"StrengthPowerup":
			update_dumbell_icons()
			pop_up_panel(dumbell_panel)
		"WaterBoostPowerup":
			update_waterbottle_icons()
			pop_up_panel(waterbottle_panel)
		"SpeedPowerup":
			speed_timer.start(powerup.duration)
			pop_up_panel(shoes_panel)
		"ShieldPowerup":
			shield_timer.start(powerup.duration)
			pop_up_panel(shield_panel)

func on_get_health(health: PlayerHealth) -> void:
	pop_up_panel(heart_panel)
	
	for i in range(heart_icons.size()):
		if i < health.health:
			heart_icons[i].self_modulate.a = 1.0
		else:
			heart_icons[i].self_modulate.a = 0.0

func on_get_player(player: Player) -> void:
	if not is_instance_valid(player):
		return

	if player.is_bot:
		return

	playerNode = player
	update_waterballoon_icons()

func pop_up_panel(panel: Panel) -> void:
	panel.set_meta("is_hiding", false)
	
	# Stop any existing tween for this specific panel.
	if panel_tweens.has(panel):
		panel_tweens[panel].kill()
	
	if panel.visible and panel.custom_minimum_size == PANEL_TARGET_SIZE:
		var pulse_tween = create_tween()
		panel_tweens[panel] = pulse_tween
		
		panel.scale = Vector2.ONE
		
		pulse_tween.tween_property(panel, "scale", Vector2(1.3, 1.3), 0.1)\
			.set_trans(Tween.TRANS_QUAD)\
			.set_ease(Tween.EASE_OUT)
			
		pulse_tween.tween_property(panel, "scale", Vector2.ONE, 0.25)\
			.set_trans(Tween.TRANS_BACK)\
			.set_ease(Tween.EASE_OUT)
		
		return
	
	panel.visible = true
	panel.scale = Vector2.ONE
	
	var tween = create_tween().set_parallel(true)
	panel_tweens[panel] = tween
	
	tween.tween_property(panel, "custom_minimum_size", PANEL_TARGET_SIZE, 0.35)\
		.set_trans(Tween.TRANS_BACK)\
		.set_ease(Tween.EASE_OUT)
		
	tween.tween_property(panel, "modulate:a", 1.0, 0.2)\
		.set_trans(Tween.TRANS_LINEAR)


func hide_panel_smoothly(panel: Panel) -> void:
	panel.set_meta("is_hiding", true)
	
	# Stop any existing tween for this specific panel.
	if panel_tweens.has(panel):
		panel_tweens[panel].kill()
	
	var tween = create_tween().set_parallel(true)
	panel_tweens[panel] = tween
	
	tween.tween_property(panel, "custom_minimum_size", Vector2.ZERO, 0.25)\
		.set_trans(Tween.TRANS_QUAD)\
		.set_ease(Tween.EASE_IN)
		
	tween.tween_property(panel, "modulate:a", 0.0, 0.25)\
		.set_trans(Tween.TRANS_LINEAR)
		
	tween.chain().tween_callback(func():
		panel.visible = false
		panel.set_meta("is_hiding", false)
	)

func update_waterballoon_icons() -> void:
	var total_balloons = 1 + playerNode.extra_projectiles

	for i in range(waterballoon_icons.size()):
		if i < total_balloons:
			waterballoon_icons[i].self_modulate.a = 1.0
		else:
			waterballoon_icons[i].self_modulate.a = 0.0

func update_dumbell_icons() -> void:
	var total_dumbells = 0.5 + playerNode.throw_force_bonus
	
	for i in range(dumbell_icons.size()):
		if i < total_dumbells:
			dumbell_icons[i].self_modulate.a = 1.0
		else:
			dumbell_icons[i].self_modulate.a = 0.0

func update_waterbottle_icons() -> void:
	var total_waterbottles = int(playerNode.splash_size_bonus.x / 0.5)

	for i in range(waterbottle_icons.size()):
		if i < total_waterbottles:
			waterbottle_icons[i].self_modulate.a = 1.0
		else:
			waterbottle_icons[i].self_modulate.a = 0.0

func reset_powerup_ui() -> void:
	# Stop active timers.
	speed_timer.stop()
	shield_timer.stop()

	# Hide temporary powerup panels.
	var temporary_panels = [
		dumbell_panel,
		waterbottle_panel,
		shoes_panel,
		shield_panel
	]

	for panel in temporary_panels:
		hide_panel_smoothly(panel)

	# Reset water balloons to the default count.
	for i in range(waterballoon_icons.size()):
		waterballoon_icons[i].self_modulate.a = 1.0 if i == 0 else 0.0

	# Reset Strength icons.
	for icon in dumbell_icons:
		icon.self_modulate.a = 0.0

	# Reset Water Boost icons.
	for icon in waterbottle_icons:
		icon.self_modulate.a = 0.0

	# Reset timer shader animations.
	shoes_material.set_shader_parameter("fade_progress", 0.0)
	shield_material.set_shader_parameter("fade_progress", 0.0)
