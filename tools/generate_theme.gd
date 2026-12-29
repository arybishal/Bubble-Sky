extends SceneTree
## Dev tool (task 2.1): build the Bubble Sky theme resource and save it
## to assets/art/ui/bubble_sky_theme.tres. Re-run after editing styles:
## godot --headless --path . --script res://tools/generate_theme.gd
## Calm cream panels, rounded toy buttons, Fredoka for buttons/numbers,
## Nunito for body text (both SIL OFL 1.1, see assets/CREDITS.md).

const OUT_PATH := "res://assets/art/ui/bubble_sky_theme.tres"
const INK := Color(0.11, 0.18, 0.34)
const CREAM := Color(1.0, 0.985, 0.94)
const SKY := Color(0.18, 0.50, 0.93)
const CORAL := Color(0.94, 0.27, 0.31)


func _font_variation(path: String, weight: float) -> FontVariation:
	var variation := FontVariation.new()
	variation.base_font = load(path)
	variation.variation_opentype = {"wght": weight}
	return variation


func _box(bg: Color, border: Color, radius: int, border_width: int,
		shadow: bool = true) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = bg
	box.border_color = border
	box.set_border_width_all(border_width)
	box.set_corner_radius_all(radius)
	box.content_margin_left = 24.0
	box.content_margin_right = 24.0
	box.content_margin_top = 14.0
	box.content_margin_bottom = 14.0
	if shadow:
		box.shadow_color = Color(0.08, 0.22, 0.42, 0.28)
		box.shadow_size = 8
		box.shadow_offset = Vector2(0.0, 4.0)
	return box


func _init() -> void:
	var fredoka := _font_variation("res://assets/fonts/Fredoka.ttf", 600.0)
	var nunito := _font_variation("res://assets/fonts/Nunito.ttf", 700.0)
	var theme := Theme.new()
	theme.default_font = nunito
	theme.default_font_size = 36

	# Buttons: cream toy pills, coral when pressed.
	theme.set_font("font", "Button", fredoka)
	theme.set_font_size("font_size", "Button", 36)
	theme.set_color("font_color", "Button", INK)
	theme.set_color("font_hover_color", "Button", INK)
	theme.set_color("font_focus_color", "Button", INK)
	theme.set_color("font_pressed_color", "Button", Color.WHITE)
	theme.set_color("font_disabled_color", "Button",
			Color(0.45, 0.52, 0.62))
	theme.set_stylebox("normal", "Button",
			_box(CREAM, SKY, 26, 4))
	theme.set_stylebox("hover", "Button",
			_box(Color(1.0, 0.96, 0.82), SKY, 26, 4))
	theme.set_stylebox("pressed", "Button",
			_box(CORAL, Color(0.70, 0.16, 0.20), 26, 4))
	theme.set_stylebox("focus", "Button",
			_box(Color(1, 1, 1, 0), Color(1.0, 0.79, 0.30), 26, 5, false))
	theme.set_stylebox("disabled", "Button",
			_box(Color(0.88, 0.92, 0.96), Color(0.62, 0.70, 0.80), 26, 4))

	# Calm panels and body labels.
	theme.set_stylebox("panel", "PanelContainer",
			_box(Color(1.0, 0.985, 0.94, 0.97), SKY, 36, 5))
	theme.set_font("font", "Label", nunito)
	theme.set_font_size("font_size", "Label", 36)
	theme.set_color("font_color", "Label", INK)
	theme.set_color("font_shadow_color", "Label",
			Color(1, 1, 1, 0.55))
	theme.set_constant("shadow_offset_x", "Label", 0)
	theme.set_constant("shadow_offset_y", "Label", 2)

	var error := ResourceSaver.save(theme, OUT_PATH)
	print("theme saved to %s (error %d)" % [OUT_PATH, error])
	quit(0 if error == OK else 1)
