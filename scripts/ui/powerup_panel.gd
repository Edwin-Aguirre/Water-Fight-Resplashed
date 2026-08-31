extends Control

const PANEL_TARGET_SIZE : Vector2 = Vector2(100, 50)

@onready var heart_panel: Panel = $HBoxContainer/HeartPanel
@onready var waterballoon_panel: Panel = $HBoxContainer/WaterballoonPanel
@onready var dumbell_panel: Panel = $HBoxContainer/DumbellPanel
@onready var waterbottle_panel: Panel = $HBoxContainer/WaterbottlePanel
@onready var shoes_panel: Panel = $HBoxContainer/ShoesPanel
@onready var shield_panel: Panel = $HBoxContainer/ShieldPanel

@onready var heart_label: Label = $HBoxContainer/HeartPanel/PowerupLabel/HeartLabel
@onready var waterballoon_label: Label = $HBoxContainer/WaterballoonPanel/PowerupLabel/WaterballoonLabel
@onready var dumbell_label: Label = $HBoxContainer/DumbellPanel/PowerupLabel/DumbellLabel
@onready var waterbottle_label: Label = $HBoxContainer/WaterbottlePanel/PowerupLabel/WaterbottleLabel
@onready var shoes_label: Label = $HBoxContainer/ShoesPanel/PowerupLabel/ShoesLabel
@onready var shield_label: Label = $HBoxContainer/ShieldPanel/PowerupLabel/ShieldLabel

@onready var speed_timer: Timer = $SpeedTimer
@onready var shield_timer: Timer = $ShieldTimer

var playerNode

func _ready() -> void:
	SignalHub.get_powerup.connect(on_get_power_up)
	SignalHub.get_health.connect(on_get_health)
	SignalHub.get_player.connect(on_get_player)
	
	var temporary_panels = [waterballoon_panel, dumbell_panel, waterbottle_panel, shoes_panel, shield_panel]
	for panel in temporary_panels:
		panel.visible = false
		panel.custom_minimum_size = Vector2.ZERO
		panel.modulate.a = 0.0
		panel.pivot_offset_ratio = Vector2(0.5, 0.5)
		panel.modulate.a = 0.0

func _process(_delta: float) -> void:
	if shield_timer.time_left > 0:
		var clean_time = snapped(shield_timer.time_left, 0.1)
		shield_label.text = str(clean_time) + "s"
	else:
		if shield_panel.visible and not shield_panel.get_meta("is_hiding", false):
			hide_panel_smoothly(shield_panel)
			
	if speed_timer.time_left > 0:
		var clean_time = snapped(speed_timer.time_left, 0.1)
		shoes_label.text = str(clean_time) + "s"
	else:
		if shoes_panel.visible and not shoes_panel.get_meta("is_hiding", false):
			hide_panel_smoothly(shoes_panel)

func on_get_power_up(powerup: PowerUp) -> void:
	match powerup.name:
		"HeartPowerup":
			pop_up_panel(heart_panel)
		"WaterBalloonPowerup":
			waterballoon_label.text = "+" + str(playerNode.extra_projectiles)
			pop_up_panel(waterballoon_panel)
		"StrengthPowerup":
			dumbell_label.text = "+" + str(playerNode.throw_force_bonus)
			pop_up_panel(dumbell_panel)
		"WaterBoostPowerup":
			waterbottle_label.text = "+" + str(playerNode.splash_size_bonus.x)
			pop_up_panel(waterbottle_panel)
		"SpeedPowerup":
			speed_timer.start(powerup.duration)
			pop_up_panel(shoes_panel)
		"ShieldPowerup":
			shield_timer.start(powerup.duration)
			pop_up_panel(shield_panel)

func on_get_health(health: PlayerHealth) -> void:
	heart_label.text = str(health.health) + "/" + str(health.max_health)

func on_get_player(player: Player) -> void:
	playerNode = player

func pop_up_panel(panel: Panel) -> void:
	panel.set_meta("is_hiding", false)
	
	if panel.visible and panel.custom_minimum_size == PANEL_TARGET_SIZE:
		var pulse_tween = create_tween()
		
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
	
	tween.tween_property(panel, "custom_minimum_size", PANEL_TARGET_SIZE, 0.35)\
		.set_trans(Tween.TRANS_BACK)\
		.set_ease(Tween.EASE_OUT)
		
	tween.tween_property(panel, "modulate:a", 1.0, 0.2)\
		.set_trans(Tween.TRANS_LINEAR)


func hide_panel_smoothly(panel: Panel) -> void:
	panel.set_meta("is_hiding", true)
	
	var tween = create_tween().set_parallel(true)
	
	tween.tween_property(panel, "custom_minimum_size", Vector2.ZERO, 0.25)\
		.set_trans(Tween.TRANS_QUAD)\
		.set_ease(Tween.EASE_IN)
		
	tween.tween_property(panel, "modulate:a", 0.0, 0.25)\
		.set_trans(Tween.TRANS_LINEAR)
		
	tween.chain().tween_callback(func():
		panel.visible = false
		panel.set_meta("is_hiding", false)
	)
