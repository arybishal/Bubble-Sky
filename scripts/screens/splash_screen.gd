class_name SplashScreen
extends Control
## Simple splash (v1.0.5, owner order: opening was too much).
## ONE clean 3D Bubble Sky logo, gentle fade-in, and below it
## only a loading bar with real percentage: the Home scene
## loads on a thread (ResourceLoader progress) while key art /
## fonts / icons preload one step per frame. No bouncing
## bubbles, no sparkles, no clutter. Tap skips the minimum
## wait once loading is complete. Reduced motion: fade only.

const ProgressStoreScript := preload(
		"res://scripts/game/progress_store.gd")
const UiKitScript := preload("res://scripts/ui/ui_kit.gd")
const BACKGROUND_TEXTURE: Texture2D = preload(
		"res://assets/art/home/home_bg.png")
const LOGO_TEXTURE: Texture2D = preload(
		"res://assets/art/splash_logo.png")
const HOME_SCENE: String = "res://scenes/screens/world_map.tscn"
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
const MIN_DISPLAY_SEC: float = 0.9
const MAX_DISPLAY_SEC: float = 3.0

var _reduced_motion: bool = false
var _logo: TextureRect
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
	# The one clean 3D logo, centred above the loading bar.
	_logo = TextureRect.new()
	_logo.texture = LOGO_TEXTURE
	_logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_logo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var logo_size: float = minf(view.x * 0.92, 1000.0)
	_logo.custom_minimum_size = Vector2(logo_size, logo_size)
	_logo.size = Vector2(logo_size, logo_size)
	_logo.position = Vector2((view.x - logo_size) * 0.5,
			view.y * 0.40 - logo_size * 0.5)
	_logo.pivot_offset = _logo.size * 0.5
	add_child(_logo)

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
	var bar_y: float = view.y * 0.72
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
	# Gentle fade-in only; no bounce, no squash.
	_logo.modulate.a = 0.0
	var tween := create_tween()
	tween.tween_property(_logo, "modulate:a", 1.0,
			0.35 if _reduced_motion else 0.5)


func _process(delta: float) -> void:
	if _transitioning:
		return
	_elapsed += delta
	_poll_loading()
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
