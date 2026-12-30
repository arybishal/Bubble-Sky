class_name SplashScreen
extends Control
## Animated splash (v1.0.4): first scene after the boot splash
## image. The Bubble Sky logo bounces in with squash/stretch,
## glossy bubbles bounce and pop around it, sparkles twinkle,
## and a chunky loading bar tracks REAL loading: the Home scene
## loads on a thread (ResourceLoader progress) while key art /
## fonts / icons preload one step per frame. Shows at least
## ~1.2 s so the animation is seen, at most ~3 s, then hands
## over to Home (which owns first-launch consent + updater).
## Tap skips the minimum wait once loading is complete.
## Reduced motion: fade only, no bounce/pop/drift.

const ProgressStoreScript := preload(
		"res://scripts/game/progress_store.gd")
const UiKitScript := preload("res://scripts/ui/ui_kit.gd")
const BACKGROUND_TEXTURE: Texture2D = preload(
		"res://assets/art/home/home_bg.png")
const LOGO_TEXTURE: Texture2D = preload(
		"res://assets/art/splash_logo.png")
const CLOUD_TEXTURE: Texture2D = preload(
		"res://assets/art/home/cloud.png")
const STAR_ICON: Texture2D = preload(
		"res://assets/art/home/icon_star.png")
const BUBBLE_TEXTURES: Array[Texture2D] = [
	preload("res://assets/art/bubbles/bubble_blue.png"),
	preload("res://assets/art/bubbles/bubble_green.png"),
	preload("res://assets/art/bubbles/bubble_orange.png"),
	preload("res://assets/art/bubbles/bubble_purple.png"),
	preload("res://assets/art/bubbles/bubble_red.png"),
	preload("res://assets/art/bubbles/bubble_yellow.png"),
]
const HOME_SCENE: String = "res://scenes/screens/home.tscn"
## Real preload steps (each load() warms the cache Home needs).
const PRELOAD_STEPS: Array[String] = [
	"res://assets/art/home/title.png",
	"res://assets/art/home/icon_coin.png",
	"res://assets/art/home/icon_heart.png",
	"res://assets/art/home/icon_star.png",
	"res://assets/art/home/icon_map.png",
	"res://assets/art/home/icon_gear.png",
	"res://assets/art/home/icon_cart.png",
	"res://assets/fonts/Fredoka.ttf",
	"res://assets/fonts/Nunito.ttf",
	"res://scenes/screens/world_map.tscn",
]
const MIN_DISPLAY_SEC: float = 1.2
const MAX_DISPLAY_SEC: float = 3.0

var _reduced_motion: bool = false
var _logo: TextureRect
var _logo_base_y: float = 0.0
var _intro_done: bool = false
var _bubbles: Array[Dictionary] = []
var _sparkles: Array[Dictionary] = []
var _clouds: Array[Dictionary] = []
var _bar_track: Panel
var _bar_fill: Panel
var _loading_label: Label
var _fade: ColorRect
var _elapsed: float = 0.0
var _steps_done: int = 0
var _home_progress: float = 0.0
var _load_complete: bool = false
var _transitioning: bool = false


func _ready() -> void:
	var audio: Node = get_node_or_null("/root/AudioManager")
	ProgressStoreScript.ensure_loaded(audio)
	_reduced_motion = ProgressStoreScript.get_setting(
			"reduced_motion")
	if audio != null:
		audio.play_music()
	_build()
	ResourceLoader.load_threaded_request(HOME_SCENE)
	_start_intro()


func _build() -> void:
	var background := TextureRect.new()
	background.texture = BACKGROUND_TEXTURE
	background.set_anchors_preset(Control.PRESET_FULL_RECT)
	background.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	background.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	add_child(background)

	var view: Vector2 = get_viewport_rect().size
	# Clouds fully inside the edges.
	for spec in [[0.16, 0.10, 300.0], [0.84, 0.16, 260.0],
			[0.20, 0.62, 240.0], [0.82, 0.68, 280.0]]:
		var cloud := TextureRect.new()
		cloud.texture = CLOUD_TEXTURE
		var w: float = spec[2]
		cloud.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		cloud.custom_minimum_size = Vector2(w, w * 340.0 / 560.0)
		cloud.size = cloud.custom_minimum_size
		cloud.position = Vector2(view.x * spec[0] - w * 0.5,
				view.y * spec[1])
		cloud.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		cloud.modulate.a = 0.9
		cloud.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(cloud)
		_clouds.append({"node": cloud, "x": cloud.position.x,
				"phase": randf() * TAU})

	_logo = TextureRect.new()
	_logo.texture = LOGO_TEXTURE
	_logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_logo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var logo_size: float = minf(view.x * 1.18, 1280.0)
	_logo.custom_minimum_size = Vector2(logo_size, logo_size)
	_logo.size = Vector2(logo_size, logo_size)
	_logo.position = Vector2((view.x - logo_size) * 0.5,
			view.y * 0.42 - logo_size * 0.5)
	_logo.pivot_offset = _logo.size * 0.5
	_logo_base_y = _logo.position.y
	add_child(_logo)

	# Bouncing / popping bubbles around the logo.
	var bubble_specs: Array = [
		[0, 0.13, 0.30, 150.0, false], [1, 0.88, 0.28, 165.0, false],
		[2, 0.16, 0.52, 120.0, true], [3, 0.85, 0.50, 130.0, false],
		[4, 0.30, 0.16, 105.0, true], [5, 0.72, 0.14, 115.0, false],
		[1, 0.24, 0.68, 95.0, false], [0, 0.78, 0.66, 100.0, true],
	]
	for spec in bubble_specs:
		var bubble := TextureRect.new()
		bubble.texture = BUBBLE_TEXTURES[int(spec[0])]
		var d: float = spec[3]
		bubble.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		bubble.custom_minimum_size = Vector2(d, d)
		bubble.size = Vector2(d, d)
		bubble.position = Vector2(view.x * float(spec[1]) - d * 0.5,
				view.y * float(spec[2]) - d * 0.5)
		bubble.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		bubble.pivot_offset = bubble.size * 0.5
		bubble.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(bubble)
		_bubbles.append({"node": bubble, "y": bubble.position.y,
				"phase": randf() * TAU, "pop": bool(spec[4]),
				"period": randf_range(2.2, 3.4)})

	for spec in [[0.20, 0.22], [0.80, 0.36], [0.36, 0.60],
			[0.66, 0.58], [0.50, 0.12]]:
		var sparkle := TextureRect.new()
		sparkle.texture = STAR_ICON
		sparkle.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		sparkle.custom_minimum_size = Vector2(64.0, 64.0)
		sparkle.size = Vector2(64.0, 64.0)
		sparkle.position = Vector2(view.x * spec[0] - 32.0,
				view.y * spec[1] - 32.0)
		sparkle.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		sparkle.pivot_offset = sparkle.size * 0.5
		sparkle.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(sparkle)
		_sparkles.append({"node": sparkle, "phase": randf() * TAU})

	_build_loading_bar(view)
	var version := UiKitScript.make_label(
			"v" + ProgressStoreScript.APP_VERSION, 36,
			Color.WHITE)
	version.autowrap_mode = TextServer.AUTOWRAP_OFF
	version.custom_minimum_size = Vector2.ZERO
	version.anchor_top = 1.0
	version.anchor_right = 1.0
	version.anchor_bottom = 1.0
	version.offset_left = 0.0
	version.offset_top = -96.0
	version.offset_right = 0.0
	version.offset_bottom = -40.0
	version.mouse_filter = Control.MOUSE_FILTER_IGNORE
	version.add_theme_color_override("font_outline_color",
			Color(0.05, 0.35, 0.18))
	version.add_theme_constant_override("outline_size", 8)
	add_child(version)

	_fade = UiKitScript.make_fade_overlay(false)
	add_child(_fade)


func _build_loading_bar(view: Vector2) -> void:
	var bar_w: float = minf(view.x - 220.0, 760.0)
	var bar_x: float = (view.x - bar_w) * 0.5
	var bar_y: float = view.y - 330.0
	_loading_label = UiKitScript.make_label("Loading... 0%", 48,
			Color.WHITE)
	_loading_label.autowrap_mode = TextServer.AUTOWRAP_OFF
	_loading_label.custom_minimum_size = Vector2.ZERO
	_loading_label.position = Vector2(0.0, bar_y - 92.0)
	_loading_label.size = Vector2(view.x, 70.0)
	_loading_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_loading_label.add_theme_color_override("font_outline_color",
			Color(0.03, 0.28, 0.62))
	_loading_label.add_theme_constant_override("outline_size", 12)
	_loading_label.add_theme_color_override("font_shadow_color",
			Color(0.02, 0.18, 0.45, 0.55))
	_loading_label.add_theme_constant_override("shadow_offset_y", 6)
	add_child(_loading_label)

	_bar_track = Panel.new()
	_bar_track.position = Vector2(bar_x, bar_y)
	_bar_track.size = Vector2(bar_w, 64.0)
	var track_style := StyleBoxFlat.new()
	track_style.bg_color = Color(0.04, 0.22, 0.52, 0.85)
	track_style.border_width_left = 6
	track_style.border_width_top = 6
	track_style.border_width_right = 6
	track_style.border_width_bottom = 6
	track_style.border_color = Color.WHITE
	track_style.corner_radius_top_left = 32
	track_style.corner_radius_top_right = 32
	track_style.corner_radius_bottom_right = 32
	track_style.corner_radius_bottom_left = 32
	track_style.shadow_color = Color(0.02, 0.16, 0.40, 0.45)
	track_style.shadow_size = 12
	track_style.shadow_offset = Vector2(0, 6)
	_bar_track.add_theme_stylebox_override("panel", track_style)
	_bar_track.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_bar_track)

	_bar_fill = Panel.new()
	_bar_fill.position = Vector2(bar_x + 8.0, bar_y + 8.0)
	_bar_fill.size = Vector2(0.0, 48.0)
	var fill_style := StyleBoxFlat.new()
	fill_style.bg_color = Color(0.30, 0.85, 0.32)
	fill_style.border_width_bottom = 10
	fill_style.border_color = Color(0.14, 0.58, 0.18)
	fill_style.corner_radius_top_left = 24
	fill_style.corner_radius_top_right = 24
	fill_style.corner_radius_bottom_right = 24
	fill_style.corner_radius_bottom_left = 24
	_bar_fill.add_theme_stylebox_override("panel", fill_style)
	_bar_fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_bar_fill)


func _start_intro() -> void:
	if _reduced_motion:
		_logo.modulate.a = 0.0
		var fade_tween := create_tween()
		fade_tween.tween_property(_logo, "modulate:a", 1.0, 0.35)
		fade_tween.tween_callback(func() -> void:
			_intro_done = true)
		return
	_logo.scale = Vector2(0.55, 0.55)
	_logo.position.y = _logo_base_y - 130.0
	_logo.modulate.a = 0.0
	var tween := create_tween()
	tween.set_parallel(true)
	tween.tween_property(_logo, "modulate:a", 1.0, 0.18)
	tween.tween_property(_logo, "position:y", _logo_base_y, 0.55) \
			.set_trans(Tween.TRANS_BOUNCE) \
			.set_ease(Tween.EASE_OUT)
	# Squash on landing, stretch back, settle.
	tween.chain().tween_property(_logo, "scale",
			Vector2(1.10, 0.88), 0.42) \
			.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_property(_logo, "scale", Vector2(0.96, 1.05), 0.16) \
			.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tween.tween_property(_logo, "scale", Vector2.ONE, 0.18) \
			.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tween.tween_callback(func() -> void: _intro_done = true)


func _process(delta: float) -> void:
	if _transitioning:
		return
	_elapsed += delta
	_poll_loading()
	_animate(delta)
	var progress: float = _progress()
	_bar_fill.size.x = maxf(_bar_track.size.x - 16.0, 0.0) \
			* progress
	_loading_label.text = "Loading... %d%%" % int(progress * 100.0)
	if _load_complete and _elapsed >= MIN_DISPLAY_SEC:
		_finish()
	elif _elapsed >= MAX_DISPLAY_SEC:
		_finish()


## One preload step per frame + threaded Home status, so the
## percentage reflects work actually done, never a fake timer.
func _poll_loading() -> void:
	if _steps_done < PRELOAD_STEPS.size() and _elapsed > 0.05:
		load(PRELOAD_STEPS[_steps_done])
		_steps_done += 1
	var progress: Array = []
	var status: ResourceLoader.ThreadLoadStatus = \
			ResourceLoader.load_threaded_get_status(
					HOME_SCENE, progress)
	match status:
		ResourceLoader.THREAD_LOAD_LOADED:
			_home_progress = 1.0
		ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			if not progress.is_empty():
				_home_progress = clampf(float(progress[0]),
						0.0, 1.0)
		_:
			# Failed/invalid: fall back to a plain scene change
			# at finish time rather than hanging on the splash.
			_home_progress = 1.0
	_load_complete = _home_progress >= 1.0 \
			and _steps_done >= PRELOAD_STEPS.size()


func _progress() -> float:
	var steps: float = float(_steps_done) \
			/ float(PRELOAD_STEPS.size())
	return clampf(0.65 * _home_progress + 0.35 * steps, 0.0, 1.0)


func _animate(_delta: float) -> void:
	if _reduced_motion:
		return
	var t: float = _elapsed
	if _intro_done:
		_logo.position.y = _logo_base_y + sin(t * 2.1) * 14.0
		var squash: float = sin(t * 4.2) * 0.018
		_logo.scale = Vector2(1.0 + squash, 1.0 - squash)
	for entry in _clouds:
		var cloud: TextureRect = entry["node"]
		cloud.position.x = float(entry["x"]) \
				+ sin(t * 0.35 + float(entry["phase"])) * 26.0
	for entry in _bubbles:
		var bubble: TextureRect = entry["node"]
		var phase: float = float(entry["phase"])
		bubble.position.y = float(entry["y"]) \
				+ sin(t * 2.4 + phase) * 24.0
		var squash_b: float = sin(t * 4.8 + phase) * 0.04
		var scale_v := Vector2(1.0 + squash_b, 1.0 - squash_b)
		var alpha: float = 1.0
		if bool(entry["pop"]):
			# Pop cycle: swell + fade at the end, then respawn.
			var cycle: float = fmod(t + phase,
					float(entry["period"])) / float(entry["period"])
			if cycle > 0.86:
				var pop_t: float = (cycle - 0.86) / 0.14
				scale_v *= 1.0 + pop_t * 0.55
				alpha = 1.0 - pop_t
			elif cycle < 0.10:
				var grow_t: float = cycle / 0.10
				scale_v *= 0.4 + 0.6 * grow_t
				alpha = grow_t
		bubble.scale = scale_v
		bubble.modulate.a = alpha
	for entry in _sparkles:
		var sparkle: TextureRect = entry["node"]
		var pulse: float = 0.5 + 0.5 * sin(t * 3.6
				+ float(entry["phase"]))
		var s: float = 0.65 + pulse * 0.55
		sparkle.scale = Vector2(s, s)
		sparkle.modulate.a = 0.45 + pulse * 0.55
		sparkle.rotation_degrees = sin(t * 2.0
				+ float(entry["phase"])) * 24.0


func _gui_input(event: InputEvent) -> void:
	# Tap to skip the minimum wait once loading is complete.
	if _load_complete and not _transitioning \
			and ((event is InputEventScreenTouch
					and event.pressed)
				or (event is InputEventMouseButton
					and event.pressed)):
		_finish()


func _finish() -> void:
	if _transitioning:
		return
	_transitioning = true
	_bar_fill.size.x = maxf(_bar_track.size.x - 16.0, 0.0)
	_loading_label.text = "Loading... 100%"
	var home: Resource = null
	if ResourceLoader.load_threaded_get_status(HOME_SCENE) \
			== ResourceLoader.THREAD_LOAD_LOADED:
		home = ResourceLoader.load_threaded_get(HOME_SCENE)
	UiKitScript.fade_out_then(_fade, _reduced_motion, func() -> void:
		if home is PackedScene:
			get_tree().change_scene_to_packed(home)
		else:
			get_tree().change_scene_to_file(HOME_SCENE))
