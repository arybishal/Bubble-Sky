class_name UiKit
extends RefCounted
## Shared screen-building helpers for task 2.4 (Home, HUD popups):
## themed big-touch buttons, settings toggles, dimmed popup
## overlays with fade/slide-in, press squash and screen fades.
## Screens own their layout; this kit owns the repeated mechanics
## so Home and Game behave identically. Reduced motion shortens
## every transition and removes sliding/squash.

const UiLogicScript := preload("res://scripts/core/ui_logic.gd")
const ProgressStoreScript := preload(
		"res://scripts/game/progress_store.gd")
const UI_THEME: Theme = preload(
		"res://assets/art/ui/bubble_sky_theme.tres")
const INK := Color(0.11, 0.18, 0.34)
const CORAL := Color(0.94, 0.27, 0.31)
const GOLD := Color(0.95, 0.72, 0.10)


static func themed(control: Control) -> Control:
	control.theme = UI_THEME
	return control


## Big readable button, never smaller than the 96 px touch target.
static func make_button(text: String, font_size: int = 44,
		min_height: float = UiLogicScript.MIN_TOUCH_PX) -> Button:
	var button := Button.new()
	button.text = text
	button.custom_minimum_size = Vector2(
			UiLogicScript.MIN_TOUCH_PX, min_height)
	button.add_theme_font_size_override("font_size", font_size)
	button.focus_mode = Control.FOCUS_NONE
	return themed(button) as Button


static func make_label(text: String, font_size: int = 40,
		color: Color = INK,
		align: HorizontalAlignment = HORIZONTAL_ALIGNMENT_CENTER
		) -> Label:
	var label := Label.new()
	label.text = text
	label.horizontal_alignment = align
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	# Without a minimum width, autowrap labels report a huge
	# minimum height and stretch popup panels off-screen.
	label.custom_minimum_size.x = 640.0 if font_size >= 40 else 420.0
	return themed(label) as Label


## Press squash (task 2.2 feel) for every Button under `root_node`.
## `on_press` (optional) runs on button_down, e.g. click sound.
static func wire_button_press(root_node: Node, reduced_motion: bool,
		on_press: Callable = Callable()) -> void:
	for child in root_node.get_children():
		if child is Button:
			var button: Button = child
			button.button_down.connect(func() -> void:
				if on_press.is_valid():
					on_press.call(button)
				button.pivot_offset = button.size * 0.5
				var target: float = 0.98 if reduced_motion else 0.94
				button.scale = Vector2(target, target))
			button.button_up.connect(func() -> void:
				button.pivot_offset = button.size * 0.5
				if reduced_motion or not button.is_inside_tree():
					button.scale = Vector2.ONE
					return
				var tween: Tween = button.create_tween()
				tween.tween_property(button, "scale",
						Vector2(1.04, 1.04), 0.07)
				tween.tween_property(button, "scale",
						Vector2.ONE, 0.10))
		wire_button_press(child, reduced_motion, on_press)


## 2x2 settings toggles (Music / SFX / Vibration / Reduced
## motion) bound to ProgressStore; `apply` receives (key, enabled)
## so the screen can push the change into AudioManager / board.
static func make_settings_grid(apply: Callable) -> GridContainer:
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 24)
	grid.add_theme_constant_override("v_separation", 24)
	var entries: Array = [
		["music_on", "Music"], ["sfx_on", "SFX"],
		["vibration_on", "Vibration"],
		["reduced_motion", "Reduced motion"],
	]
	for entry in entries:
		var key: String = entry[0]
		var name: String = entry[1]
		var button := make_button(UiLogicScript.toggle_label(
				name, ProgressStoreScript.get_setting(key)), 38)
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.pressed.connect(func() -> void:
			var enabled: bool = \
					not ProgressStoreScript.get_setting(key)
			ProgressStoreScript.set_setting(key, enabled)
			button.text = UiLogicScript.toggle_label(name, enabled)
			apply.call(key, enabled))
		grid.add_child(button)
	return grid


## Full-screen dim + centred cream panel. Returns
## {root, panel, box}; caller adds title/buttons into box, then
## calls show_popup(). Root starts hidden and blocks board input
## (mouse_filter STOP) while visible.
static func make_popup(panel_size: Vector2) -> Dictionary:
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_STOP
	root.visible = false
	var dim := ColorRect.new()
	dim.color = Color(0.05, 0.12, 0.28, 0.55)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(dim)
	var panel := PanelContainer.new()
	panel.size = panel_size
	panel.position = (Vector2(1080.0, 1920.0) - panel_size) * 0.5
	root.add_child(themed(panel))
	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 48)
	margin.add_theme_constant_override("margin_right", 48)
	margin.add_theme_constant_override("margin_top", 44)
	margin.add_theme_constant_override("margin_bottom", 44)
	panel.add_child(margin)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 26)
	margin.add_child(box)
	return {"root": root, "panel": panel, "box": box, "dim": dim}


## Fade the dim in and slide the panel up into place (fade only
## under reduced motion). Panel rest position is its current one.
static func show_popup(popup: Dictionary, reduced_motion: bool) -> void:
	var root: Control = popup["root"]
	var panel: PanelContainer = popup["panel"]
	var dim: ColorRect = popup["dim"]
	var rest_pos: Vector2 = panel.position
	root.visible = true
	var duration: float = UiLogicScript.transition_sec(reduced_motion)
	dim.modulate.a = 0.0
	panel.modulate.a = 0.0
	if not reduced_motion:
		panel.position = rest_pos + Vector2(0.0, 90.0)
	var tween: Tween = root.create_tween()
	tween.set_parallel(true)
	tween.tween_property(dim, "modulate:a", 1.0, duration)
	tween.tween_property(panel, "modulate:a", 1.0, duration)
	tween.tween_property(panel, "position", rest_pos, duration) \
			.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


static func hide_popup(popup: Dictionary) -> void:
	(popup["root"] as Control).visible = false


## Safe-area insets for the current window (notch / gesture bar),
## minimum 40 px per side. Pure maths lives in UiLogic.
static func safe_insets(viewport_size: Vector2) -> Vector4:
	var window_size := Vector2(DisplayServer.window_get_size())
	var safe: Rect2i = DisplayServer.get_display_safe_area()
	return UiLogicScript.safe_insets(viewport_size, window_size,
			Rect2(safe))


## Full-screen fade overlay for screen transitions. Add last so it
## sits on top; starts opaque for fade-in, or transparent.
static func make_fade_overlay(opaque: bool) -> ColorRect:
	var fade := ColorRect.new()
	fade.color = Color(0.36, 0.62, 0.90, 1.0 if opaque else 0.0)
	fade.set_anchors_preset(Control.PRESET_FULL_RECT)
	fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return fade


static func fade_in(fade: ColorRect, reduced_motion: bool) -> void:
	var tween: Tween = fade.create_tween()
	tween.tween_property(fade, "color:a", 0.0,
			UiLogicScript.transition_sec(reduced_motion))


## Fade out, then run `after` (scene change). Input is blocked
## during the fade so double-taps cannot queue two transitions.
static func fade_out_then(fade: ColorRect, reduced_motion: bool,
		after: Callable) -> void:
	fade.mouse_filter = Control.MOUSE_FILTER_STOP
	var tween: Tween = fade.create_tween()
	tween.tween_property(fade, "color:a", 1.0,
			UiLogicScript.transition_sec(reduced_motion))
	tween.tween_callback(after)
