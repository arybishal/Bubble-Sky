extends Node
## AudioManager autoload (task 2.3): Music/SFX buses (see
## default_bus_layout.tres), pooled SFX players, looping world-1
## music, aim-stretch loop, music ducking under win/lose, and
## Android vibration. All decisions (settings, pitch ladder,
## variant rotation, vibration lengths) live in pure
## scripts/core/audio_logic.gd; this node only plays.
##
## SFX are Bishal's realistic v2 pack (Bubble-Pop-SFX-Pack-v2.zip)
## renamed to the docs' names. v1.0.5: every event plays its v2
## sound at NATURAL pitch (1.0) and audible volume - no pitch
## ladder, no pitch-shifted click reuse, no buried bounce tick,
## so the pack sounds exactly as delivered.
## Music is an original procedural loop (tools/generate_music.py).
## Saved settings (3.4) are applied by ProgressStore after
## startup; config values are the first-run defaults.

const AudioLogicScript := preload("res://scripts/core/audio_logic.gd")

const MUSIC_STREAM: AudioStream = preload(
		"res://assets/audio/music/sky_festival_loop.ogg")
const SFX_STREAMS: Dictionary = {
	"aim_stretch": preload("res://assets/audio/sfx/aim_stretch.ogg"),
	"click": preload("res://assets/audio/sfx/click.ogg"),
	"drop_chime": preload("res://assets/audio/sfx/drop_chime.ogg"),
	"fanfare": preload("res://assets/audio/sfx/fanfare.ogg"),
	"land": preload("res://assets/audio/sfx/land.ogg"),
	"game_lose": preload("res://assets/audio/sfx/game_lose.ogg"),
	"pop": preload("res://assets/audio/sfx/pop.ogg"),
	"pop_2": preload("res://assets/audio/sfx/pop_2.ogg"),
	"pop_3": preload("res://assets/audio/sfx/pop_3.ogg"),
	"shoot": preload("res://assets/audio/sfx/shoot.ogg"),
	"game_win": preload("res://assets/audio/sfx/game_win.ogg"),
}
const POP_NAMES: Array[String] = ["pop", "pop_2", "pop_3"]
const POOL_SIZE: int = 16

var music_on: bool = true
var sfx_on: bool = true
var vibration_on: bool = true
var reduced_motion: bool = false
var music_volume_db: float = -8.0
var sfx_volume_db: float = 0.0

var _music_player: AudioStreamPlayer
var _aim_player: AudioStreamPlayer
var _pool: Array[AudioStreamPlayer] = []
var _pool_cursor: int = 0
var _pop_rotation: int = 0
var _duck_tween: Tween


func _ready() -> void:
	_load_settings()
	_music_player = AudioStreamPlayer.new()
	_music_player.bus = "Music"
	var loop_stream: AudioStreamOggVorbis = MUSIC_STREAM.duplicate()
	loop_stream.loop = true # seamless: tails wrap in the render
	_music_player.stream = loop_stream
	add_child(_music_player)
	_aim_player = AudioStreamPlayer.new()
	_aim_player.bus = "SFX"
	var aim_stream: AudioStreamOggVorbis = \
			SFX_STREAMS["aim_stretch"].duplicate()
	aim_stream.loop = true
	_aim_player.stream = aim_stream
	add_child(_aim_player)
	for i in range(POOL_SIZE):
		var player := AudioStreamPlayer.new()
		player.bus = "SFX"
		add_child(player)
		_pool.append(player)
	_apply_bus_settings()
	play_music()


func _exit_tree() -> void:
	# Stop playbacks cleanly so exit does not leak Ogg playbacks.
	if _music_player != null:
		_music_player.stop()
	stop_aim_stretch()
	for player in _pool:
		player.stop()


func _load_settings() -> void:
	var text: String = FileAccess.get_file_as_string(
			"res://data/config.json")
	var parsed: Variant = JSON.parse_string(text)
	if parsed is Dictionary:
		var settings: Dictionary = \
				AudioLogicScript.settings_from_config(parsed)
		music_on = bool(settings["music_on"])
		sfx_on = bool(settings["sfx_on"])
		vibration_on = bool(settings["vibration_on"])
		music_volume_db = float(settings["music_volume_db"])
		sfx_volume_db = float(settings["sfx_volume_db"])
		var accessibility: Dictionary = parsed.get("accessibility", {})
		reduced_motion = bool(accessibility.get("reduced_motion", false))


func _apply_bus_settings() -> void:
	var music_bus: int = AudioServer.get_bus_index("Music")
	if music_bus >= 0:
		AudioServer.set_bus_mute(music_bus, not music_on)
		AudioServer.set_bus_volume_db(music_bus, music_volume_db)
	var sfx_bus: int = AudioServer.get_bus_index("SFX")
	if sfx_bus >= 0:
		AudioServer.set_bus_mute(sfx_bus, not sfx_on)
		AudioServer.set_bus_volume_db(sfx_bus, sfx_volume_db)


## Settings setters for the 3.4 settings screen.
func set_music_on(enabled: bool) -> void:
	music_on = enabled
	_apply_bus_settings()
	if enabled:
		play_music()
	elif _music_player != null:
		_music_player.stop()


func set_sfx_on(enabled: bool) -> void:
	sfx_on = enabled
	_apply_bus_settings()
	if not enabled:
		stop_aim_stretch()


func set_vibration_on(enabled: bool) -> void:
	vibration_on = enabled


func set_reduced_motion(enabled: bool) -> void:
	reduced_motion = enabled


func set_music_volume_db(volume_db: float) -> void:
	music_volume_db = clampf(volume_db, -40.0, 0.0)
	_apply_bus_settings()


func set_sfx_volume_db(volume_db: float) -> void:
	sfx_volume_db = clampf(volume_db, -40.0, 0.0)
	_apply_bus_settings()


func play_music() -> void:
	if music_on and _music_player != null \
			and not _music_player.playing:
		_music_player.play()


## Duck music under a win/lose stinger, then ease back.
func duck_music() -> void:
	if _music_player == null or not music_on:
		return
	if _duck_tween != null and _duck_tween.is_valid():
		_duck_tween.kill()
	_music_player.volume_db = \
			AudioLogicScript.ducked_music_db(0.0)
	_duck_tween = create_tween()
	_duck_tween.tween_interval(AudioLogicScript.DUCK_HOLD_SEC)
	_duck_tween.tween_property(_music_player, "volume_db", 0.0, 0.8)


## One pooled SFX. Round-robin pool: a burst reuses the oldest
## player instead of allocating or cutting the newest sounds.
func play_sfx(sfx_name: String, pitch: float = 1.0,
		volume_db: float = 0.0) -> void:
	if not sfx_on or not SFX_STREAMS.has(sfx_name) or _pool.is_empty():
		return
	var player: AudioStreamPlayer = _pool[_pool_cursor]
	_pool_cursor = (_pool_cursor + 1) % POOL_SIZE
	player.stream = SFX_STREAMS[sfx_name]
	player.pitch_scale = pitch
	player.volume_db = volume_db
	player.play()


func play_click() -> void:
	play_sfx("click")


func play_swap() -> void:
	play_sfx("click")


func play_bounce() -> void:
	# Wall tick: v2 click at natural pitch, slightly softer so
	# repeated bounces do not shout over the shot.
	play_sfx("click", 1.0, -4.0)


func play_shoot() -> void:
	play_sfx("shoot")


func play_land() -> void:
	play_sfx("land")
	# Bubble-hit takka (v1.0.5): every landing vibrates lightly.
	vibrate("land", 1)


## Pop chain: v2 pop variants rotate at natural pitch,
## staggered by the docs' 40 ms, with pop vibration.
func play_pops(popped: int, combo: int) -> void:
	var count: int = AudioLogicScript.pop_sound_count(popped)
	for i in range(count):
		var variant: int = AudioLogicScript.pop_variant(
				_pop_rotation, i)
		if i == 0:
			play_sfx(POP_NAMES[variant])
		else:
			_play_delayed(POP_NAMES[variant], 1.0,
					float(i) * AudioLogicScript.POP_STAGGER_SEC)
	_pop_rotation = posmod(_pop_rotation + count,
			AudioLogicScript.POP_VARIANT_COUNT)
	vibrate("pop", popped)


func play_drop(dropped: int) -> void:
	if dropped <= 0:
		return
	play_sfx("drop_chime")
	vibrate("drop", dropped)


func play_win() -> void:
	duck_music()
	play_sfx("fanfare")
	# Celebration follows the fanfare; it also covers the star
	# pop-in (no separate star ding in the v2 pack).
	_play_delayed("game_win", 1.0, 0.45)
	vibrate("win", 0)


func play_lose() -> void:
	duck_music()
	play_sfx("game_lose")
	vibrate("lose", 0)


func _play_delayed(sfx_name: String, pitch: float,
		delay_sec: float) -> void:
	if not sfx_on:
		return
	var timer: SceneTreeTimer = get_tree().create_timer(delay_sec)
	timer.timeout.connect(play_sfx.bind(sfx_name, pitch))


## Bow-draw creak while aiming, v2 aim_stretch at natural pitch.
## Loops until release/cancel.
func start_aim_stretch(_angle: float) -> void:
	if not sfx_on or _aim_player == null:
		return
	_aim_player.pitch_scale = 1.0
	_aim_player.volume_db = -3.0
	if not _aim_player.playing:
		_aim_player.play()


func update_aim_stretch(_angle: float) -> void:
	# Natural pitch always (v1.0.5); nothing to update.
	pass


func stop_aim_stretch() -> void:
	if _aim_player != null and _aim_player.playing:
		_aim_player.stop()


## Android-only haptics, guarded: desktop/web simply stay silent.
## Durations from AudioLogic; off under vibration_off/reduced motion.
func vibrate(event: String, count: int) -> void:
	var duration_ms: int = AudioLogicScript.vibration_ms(
			event, count, vibration_on, reduced_motion)
	if duration_ms <= 0:
		return
	if OS.has_feature("android"):
		Input.vibrate_handheld(duration_ms)
