extends Node

const LOBBY = preload("uid://b6uhltwbsf4f1")
const LEVEL1 = preload("uid://bwdb3dbeduohh")
const LEVEL2 = preload("uid://bshltgvjj476")
const LEVEL3 = preload("uid://c50vu4y3nkue7")
const LEVEL4 = preload("uid://dxn538stro8ge")
const LEVEL5 = preload("uid://bvyb2tbxjadoy")
const LEVEL6 = preload("uid://lmxy8ycl2pn2")

const DESTROY = preload("uid://dua2ee2cc7mtn")
const DUMBELL = preload("uid://ch0hp538ds3qb")
const HEART = preload("uid://cb2v658fif5lj")
const SHIELD = preload("uid://cxm72h314mao6")
const SHOES = preload("uid://ph0v24hkt7i3")
const WATERBALLOON = preload("uid://c6gikadm1yqpb")
const WATERBOTTLE = preload("uid://dn3t84eepnbe1")
const SPLASH = preload("uid://d3tejsliwcrmv")
const CAR = preload("uid://cm4jrgf6sxxym")
const SNAIL = preload("uid://vllbhgpue6le")
const SHOPPINGCART = preload("uid://0ha1dl1mh61e")
const HURT = preload("uid://cptxobew5eqro")
const DIE = preload("uid://qcek51iq7f6w")
const MOUNT_EXPLOSION = preload("uid://baxkfgrms0dc4")
const FLAG = preload("uid://c3esxvl06peks")
const FLAG_CAPTURE = preload("uid://bxsito67qys4l")
const BUTTON_CLICK = preload("uid://brp7i45p8bmm")
const BUTTON_HOVER = preload("uid://dd0orbxdu63qo")

# =========================
# Audio Players
# =========================
# Main music player (lobby and other main music).
var music_player: AudioStreamPlayer

# Separate player for level-selection music.
var level_music_player: AudioStreamPlayer

# Reusable sound effect players.
var sfx_players: Array[AudioStreamPlayer] = []

var is_muted: bool = false

const SFX_POOL_SIZE: int = 12
const MUSIC_FADE_DURATION: float = 0.5

##TEMP##
func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_M:
			toggle_mute()

# =========================
# Initialization
# =========================
func _ready() -> void:
	# Create the main music player.
	music_player = AudioStreamPlayer.new()
	music_player.name = "MusicPlayer"
	music_player.bus = "Music"
	add_child(music_player)

	# Create the level-selection music player.
	level_music_player = AudioStreamPlayer.new()
	level_music_player.name = "LevelMusicPlayer"
	level_music_player.bus = "Music"
	add_child(level_music_player)

	# Create reusable sound effect players.
	for i in range(SFX_POOL_SIZE):
		var player := AudioStreamPlayer.new()
		player.name = "SFXPlayer" + str(i + 1)
		player.bus = "SFX"
		add_child(player)
		sfx_players.append(player)
	
	_set_default_volumes()

func _set_default_volumes() -> void:
	for bus_name in ["Master", "Music", "SFX"]:
		var bus_index := AudioServer.get_bus_index(bus_name)

		if bus_index != -1:
			AudioServer.set_bus_volume_linear(bus_index, 0.5)

func toggle_mute() -> void:
	is_muted = not is_muted
	AudioServer.set_bus_mute(AudioServer.get_bus_index("Master"), is_muted)
	print("Audio: ", "MUTED" if is_muted else "UNMUTED")

# =========================
# Main Background Music
# =========================
func play_music(stream: AudioStream) -> void:
	if stream == null:
		return

	# Don't restart the same song if it's already playing.
	if music_player.stream == stream and music_player.playing:
		return

	# Fade out the current song.
	if music_player.playing:
		var fade_out := create_tween()
		fade_out.tween_property(
			music_player,
			"volume_linear",
			0.0,
			MUSIC_FADE_DURATION
		)
		await fade_out.finished

	# Load and start the new song.
	music_player.stream = stream
	music_player.volume_linear = 0.0
	music_player.stream_paused = false
	music_player.play()

	# Fade in the new song.
	var fade_in := create_tween()
	fade_in.tween_property(
		music_player,
		"volume_linear",
		1.0,
		MUSIC_FADE_DURATION
	)

func stop_music() -> void:
	if not music_player.playing:
		return

	var fade_out := create_tween()
	fade_out.tween_property(
		music_player,
		"volume_linear",
		0.0,
		MUSIC_FADE_DURATION
	)
	await fade_out.finished

	music_player.stop()

# =========================
# Pause / Resume Main Music
# =========================
func pause_music(target_song: AudioStream) -> void:
	if music_player.stream != target_song:
		return

	if not music_player.playing or music_player.stream_paused:
		return

	# Fade the main song out.
	var fade_out := create_tween()
	fade_out.tween_property(
		music_player,
		"volume_linear",
		0.0,
		MUSIC_FADE_DURATION
	)
	await fade_out.finished

	# Pause at the current playback position.
	if music_player.stream == target_song:
		music_player.stream_paused = true

func resume_music(target_song: AudioStream) -> void:
	if music_player.stream != target_song:
		print("Resume failed: Different song is loaded.")
		return

	if not music_player.stream_paused:
		print("Resume skipped: Music is not paused.")
		return

	# Restore playback from the paused position.
	music_player.volume_linear = 0.0
	music_player.stream_paused = false

	# Fade the main song back in.
	var fade_in := create_tween()
	fade_in.tween_property(
		music_player,
		"volume_linear",
		1.0,
		MUSIC_FADE_DURATION
	)

# =========================
# Level-Selection Music
# =========================
func play_level_music(stream: AudioStream) -> void:
	if stream == null:
		return

	# Don't restart the same level-selection song.
	if level_music_player.stream == stream and level_music_player.playing:
		return

	# Fade out the previous level-selection song, if any.
	if level_music_player.playing:
		var fade_out := create_tween()
		fade_out.tween_property(
			level_music_player,
			"volume_linear",
			0.0,
			MUSIC_FADE_DURATION
		)
		await fade_out.finished

	# Start the new level-selection song independently.
	level_music_player.stop()
	level_music_player.stream = stream
	level_music_player.volume_linear = 0.0
	level_music_player.stream_paused = false
	level_music_player.play()

	# Fade in the level-selection song.
	var fade_in := create_tween()
	fade_in.tween_property(
		level_music_player,
		"volume_linear",
		1.0,
		MUSIC_FADE_DURATION
	)

func stop_level_music() -> void:
	if not level_music_player.playing:
		return

	# Fade out the level-selection song.
	var fade_out := create_tween()
	fade_out.tween_property(
		level_music_player,
		"volume_linear",
		0.0,
		MUSIC_FADE_DURATION
	)
	await fade_out.finished

	level_music_player.stop()

# =========================
# Sound Effects
# =========================
func play_sfx(stream: AudioStream) -> void:
	if stream == null:
		return

	for player in sfx_players:
		if not player.playing:
			player.pitch_scale = randf_range(0.9, 1.1)
			player.stream = stream
			player.play()
			return
	# If every player is busy, skip this sound.
