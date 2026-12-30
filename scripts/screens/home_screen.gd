class_name HomeScreen
extends Control
## Home screen: Bubble Sky title, Play Level N, World Map /
## Shop / Settings buttons (task 3.4; v1.0.4 game-feel fix),
## how-to-play popup, pre-level booster pick. Progress,
## economy and settings persist via ProgressStore + SaveSystem
## (user://save.json). Level select lives on the world map.
## Layout respects safe areas; every touch target is >= 96 px.
## v1.0.4: polished casual-game look, not an app dashboard -
## chunky colourful buttons, title plate + mascot bubble,
## lively symbol bubbles, game banner, icon-card popups.

const UiLogicScript := preload("res://scripts/core/ui_logic.gd")
const ProgressStoreScript := preload(
		"res://scripts/game/progress_store.gd")
const UiKitScript := preload("res://scripts/ui/ui_kit.gd")
const LevelLoaderScript := preload("res://scripts/core/level_loader.gd")
const EconomyScript := preload("res://scripts/core/economy.gd")
const ShopLogicScript := preload("res://scripts/core/shop_logic.gd")
const AdsLogicScript := preload("res://scripts/core/ads_logic.gd")
const ConsentLogicScript := preload(
		"res://scripts/core/consent_logic.gd")
const PrivacyPolicyTextScript := preload(
		"res://scripts/core/privacy_policy_text.gd")
const UpdateServiceScript := preload(
		"res://scripts/services/update_service.gd")
const MAP_SCENE: String = "res://scenes/screens/world_map.tscn"
const BACKGROUND_TEXTURE: Texture2D = preload(
		"res://assets/art/home/sky_island_bg.png")
const TITLE_TEXTURE: Texture2D = preload(
		"res://assets/art/home/title_sky_island.png")
const CLOUD_TEXTURE: Texture2D = preload(
		"res://assets/art/home/cloud.png")
const ICON_COIN: Texture2D = preload(
		"res://assets/art/home/icon_coin.png")
const ICON_HEART: Texture2D = preload(
		"res://assets/art/home/icon_heart.png")
const ICON_PLUS: Texture2D = preload(
		"res://assets/art/home/icon_plus.png")
const ICON_PLAY: Texture2D = preload(
		"res://assets/art/home/icon_play.png")
# PLAY as bare 3D word art, no button/pill background
# (owner order 2026-12-30). LEVEL is real dynamic TEXT
# (owner correction: level 7/123 must just work), styled
# in the logo family, swoosh ribbon under the text.
const WORD_PLAY: Texture2D = preload(
		"res://assets/art/home/word_play_3d.png")
const LEVEL_SWOOSH: Texture2D = preload(
		"res://assets/art/home/level_swoosh.png")
const ICON_MAP: Texture2D = preload(
		"res://assets/art/home/icon_map.png")
const ICON_CART: Texture2D = preload(
		"res://assets/art/home/icon_cart_blue.png")
const ICON_GEAR: Texture2D = preload(
		"res://assets/art/home/icon_gear_grey.png")
const ICON_HELP: Texture2D = preload(
		"res://assets/art/home/icon_help_purple.png")
const ICON_CHEVRON: Texture2D = preload(
		"res://assets/art/home/icon_chevron.png")
const ICON_RAINBOW: Texture2D = preload(
		"res://assets/art/home/icon_rainbow.png")
const ICON_FLAME: Texture2D = preload(
		"res://assets/art/home/icon_flame.png")
const ICON_LIFEBUOY: Texture2D = preload(
		"res://assets/art/home/icon_lifebuoy.png")
const ICON_CHECK: Texture2D = preload(
		"res://assets/art/home/icon_check.png")
const ICON_BOX: Texture2D = preload(
		"res://assets/art/home/icon_box.png")
const ICON_STAR: Texture2D = preload(
		"res://assets/art/home/icon_star.png")
const ICON_BOMB: Texture2D = preload(
		"res://assets/art/home/icon_bomb.png")
const ICON_SHOTS: Texture2D = preload(
		"res://assets/art/home/icon_shots.png")
const ICON_STAR_GREY: Texture2D = preload(
		"res://assets/art/home/icon_star_grey.png")
const BUBBLE_TEXTURES: Array[Texture2D] = [
	preload("res://assets/art/bubbles/bubble_red.png"),
	preload("res://assets/art/bubbles/bubble_yellow.png"),
	preload("res://assets/art/bubbles/bubble_green.png"),
	preload("res://assets/art/bubbles/bubble_blue.png"),
	preload("res://assets/art/bubbles/bubble_purple.png"),
	preload("res://assets/art/bubbles/bubble_orange.png"),
]
const GAME_SCENE: String = "res://scenes/game/game.tscn"
const DARK_OUTLINE := Color(0.04, 0.20, 0.45, 0.90)


## Tiny drawn illustrations (leaf fix over the feather-like
## green-bubble art, mascot face, aim guide, danger line,
## swap arrows, stone/ice/chain glyphs) - no emoji, no tofu.
class DrawHelper:
	extends Control
	var kind: String = ""

	func _init(draw_kind: String = "") -> void:
		kind = draw_kind
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		match kind:
			"leaf":
				_draw_leaf()
			"face":
				_draw_face()
			"aim":
				_draw_aim()
			"danger":
				_draw_danger()
			"swap":
				_draw_swap()
			"stone":
				_draw_stone()
			"ice":
				_draw_ice()
			"chain":
				_draw_chain()

	func _draw_leaf() -> void:
		# White leaf body covering the feather symbol, green vein.
		var c: Vector2 = size * 0.5
		var r: float = minf(size.x, size.y) * 0.30
		var points := PackedVector2Array()
		for i in range(25):
			var t: float = float(i) / 24.0
			var along: float = lerpf(-r, r, t)
			var width: float = sin(t * PI) * r * 0.62
			points.append(c + Vector2(along, -width)
					.rotated(-0.7))
		for i in range(24, -1, -1):
			var t: float = float(i) / 24.0
			var along: float = lerpf(-r, r, t)
			var width: float = sin(t * PI) * r * 0.62
			points.append(c + Vector2(along, width)
					.rotated(-0.7))
		draw_colored_polygon(points, Color.WHITE)
		draw_line(c + Vector2(-r * 1.05, 0).rotated(-0.7),
				c + Vector2(r * 1.05, 0).rotated(-0.7),
				Color(0.10, 0.55, 0.25), 5.0, true)

	func _draw_face() -> void:
		var c: Vector2 = size * 0.5
		var r: float = minf(size.x, size.y) * 0.5
		var eye_y: float = c.y - r * 0.08
		for side in [-1.0, 1.0]:
			var eye := Vector2(c.x + side * r * 0.34, eye_y)
			draw_circle(eye, r * 0.13, Color(0.05, 0.12, 0.28))
			draw_circle(eye + Vector2(-r * 0.04, -r * 0.05),
					r * 0.045, Color.WHITE)
			draw_circle(Vector2(c.x + side * r * 0.58,
					c.y + r * 0.24), r * 0.14,
					Color(1.0, 0.55, 0.62, 0.75))
		draw_arc(Vector2(c.x, c.y + r * 0.10), r * 0.30,
				deg_to_rad(25.0), deg_to_rad(155.0), 24,
				Color(0.05, 0.12, 0.28), 7.0, true)

	func _draw_aim() -> void:
		# Dotted aim path bouncing off the right wall up to a
		# target ring, like the real guide.
		var start := Vector2(size.x * 0.18, size.y * 0.92)
		var bounce := Vector2(size.x * 0.92, size.y * 0.45)
		var target := Vector2(size.x * 0.55, size.y * 0.14)
		for segment in [[start, bounce], [bounce, target]]:
			var a: Vector2 = segment[0]
			var b: Vector2 = segment[1]
			var steps: int = 9
			for i in range(steps + 1):
				var p: Vector2 = a.lerp(b, float(i) / steps)
				draw_circle(p, 9.0, Color(0.55, 0.80, 1.0))
				draw_arc(p, 9.0, 0.0, TAU, 20,
						Color(0.08, 0.35, 0.70), 3.0, true)
		draw_arc(target, 30.0, 0.0, TAU, 32,
				Color(0.92, 0.30, 0.32), 7.0, true)
		draw_circle(start, 20.0, Color(0.13, 0.55, 0.95))
		draw_arc(start, 20.0, 0.0, TAU, 28, Color.WHITE,
				5.0, true)

	func _draw_danger() -> void:
		var y: float = size.y * 0.5
		var x: float = 6.0
		while x < size.x - 40.0:
			draw_line(Vector2(x, y), Vector2(x + 42.0, y),
					Color(0.92, 0.22, 0.26), 10.0, true)
			x += 66.0

	func _draw_swap() -> void:
		var c: Vector2 = size * 0.5
		var r: float = minf(size.x, size.y) * 0.36
		var col := Color(0.08, 0.45, 0.85)
		draw_arc(c, r, deg_to_rad(-40.0), deg_to_rad(140.0),
				28, col, 11.0, true)
		draw_arc(c, r, deg_to_rad(140.0), deg_to_rad(320.0),
				28, col, 11.0, true)
		for angle in [140.0, 320.0]:
			var tip: Vector2 = c + Vector2.RIGHT.rotated(
					deg_to_rad(angle)) * r
			var dir: Vector2 = Vector2.RIGHT.rotated(
					deg_to_rad(angle + 90.0))
			var side: Vector2 = Vector2.RIGHT.rotated(
					deg_to_rad(angle))
			draw_colored_polygon(PackedVector2Array([
					tip + dir * 30.0, tip - dir * 12.0
					+ side * 20.0, tip - dir * 12.0
					- side * 20.0]), col)

	func _draw_stone() -> void:
		var c: Vector2 = size * 0.5
		var r: float = minf(size.x, size.y) * 0.42
		draw_circle(c, r, Color(0.45, 0.50, 0.58))
		draw_arc(c, r, 0.0, TAU, 36, Color(0.25, 0.30, 0.38),
				6.0, true)
		draw_line(c + Vector2(-r * 0.5, -r * 0.4),
				c + Vector2(-r * 0.1, r * 0.1),
				Color(0.25, 0.30, 0.38), 5.0, true)
		draw_line(c + Vector2(-r * 0.1, r * 0.1),
				c + Vector2(r * 0.45, -r * 0.15),
				Color(0.25, 0.30, 0.38), 5.0, true)
		draw_line(c + Vector2(-r * 0.1, r * 0.1),
				c + Vector2(r * 0.2, r * 0.55),
				Color(0.25, 0.30, 0.38), 5.0, true)

	func _draw_ice() -> void:
		var c: Vector2 = size * 0.5
		var r: float = minf(size.x, size.y) * 0.42
		draw_circle(c, r, Color(0.75, 0.92, 1.0))
		draw_arc(c, r, 0.0, TAU, 36, Color(0.30, 0.65, 0.95),
				6.0, true)
		for i in range(6):
			var dir: Vector2 = Vector2.RIGHT.rotated(
					TAU * float(i) / 6.0)
			draw_line(c, c + dir * r * 0.78,
					Color(0.30, 0.65, 0.95), 6.0, true)
			var tip: Vector2 = c + dir * r * 0.55
			for s in [-1.0, 1.0]:
				draw_line(tip, tip + dir.rotated(
						s * 0.8) * r * 0.30,
						Color(0.30, 0.65, 0.95), 5.0, true)

	func _draw_chain() -> void:
		var c: Vector2 = size * 0.5
		var r: float = minf(size.x, size.y) * 0.42
		draw_circle(c, r, Color(0.62, 0.68, 0.78))
		draw_arc(c, r, 0.0, TAU, 36, Color(0.32, 0.38, 0.48),
				6.0, true)
		for offset in [-0.45, 0.0, 0.45]:
			draw_arc(c + Vector2(offset * r, 0.0), r * 0.34,
					0.0, TAU, 28, Color(0.22, 0.28, 0.40),
					9.0, true)


var _audio: Node
var _fade: ColorRect
var _howto_popup: Dictionary
var _prelevel_popup: Dictionary
var _prelevel_title: Label
var _prelevel_body: Label
var _prelevel_booster_buttons: Dictionary = {}
var _confirm_popup: Dictionary
var _confirm_title: Label
var _confirm_body: Label
var _confirm_ok: Button
var _confirm_action: Callable
var _pending_level: int = 1
var _prelevel_lives_ad_button: Button
var _prelevel_lives_ad_label: Label
var _prelevel_booster: String = ""
var _coins_label: Label
var _lives_label: Label
var _lives_badge: PanelContainer
var _lives_plus: Button
var _lives_caption: Label
var _world_label: Label
var _level_number_labels: Array = []
var _level_number_holder: Control
var _progress_label: Label
var _stars_label: Label
var _star_icons: Array = []
var _booster_count_labels: Dictionary = {}
var _play_button: Button
var _prelevel_icon: TextureRect
var _prelevel_number: Label
var _prelevel_goal_label: Label
var _prelevel_checks: Dictionary = {}
var _settings_popup: Dictionary
var _shop_popup: Dictionary
var _shop_balance_label: Label
var _shop_test_badge: PanelContainer
var _shop_rows: VBoxContainer
var _consent_popup: Dictionary
var _privacy_popup: Dictionary
var _consent_toggles: Dictionary = {} # key -> Button
var _consent_draft: Dictionary = {}
var _transitioning: bool = false
var _update_service: Node
var _update_popup: Dictionary
var _update_title: Label
var _update_body: Label
var _update_progress: ProgressBar
var _update_action: Button
var _update_info: Dictionary = {}
var _update_status_label: Label


func _ready() -> void:
	_audio = get_node_or_null("/root/AudioManager")
	ProgressStoreScript.ensure_loaded(_audio)
	if _audio != null:
		_audio.play_music()
	_build()
	_fade = UiKitScript.make_fade_overlay(true)
	add_child(_fade)
	UiKitScript.fade_in(_fade, _reduced_motion())


func _reduced_motion() -> bool:
	return ProgressStoreScript.get_setting("reduced_motion")


func _apply_setting(key: String, enabled: bool) -> void:
	if _audio == null:
		return
	match key:
		"music_on":
			_audio.set_music_on(enabled)
		"sfx_on":
			_audio.set_sfx_on(enabled)
		"vibration_on":
			_audio.set_vibration_on(enabled)
		"reduced_motion":
			_audio.set_reduced_motion(enabled)


## Home labels never wrap (wrapping collapsed badge/hint text
## into vertical letter stacks in the first v1.0.3 screenshot).
func _plain_label(text: String, font_size: int = 40,
		color: Color = UiKitScript.INK,
		align: HorizontalAlignment = HORIZONTAL_ALIGNMENT_CENTER
		) -> Label:
	var label := UiKitScript.make_label(text, font_size, color,
			align)
	label.autowrap_mode = TextServer.AUTOWRAP_OFF
	label.custom_minimum_size.x = 0.0
	return label


func _outlined(label: Label, outline_size: int = 8) -> Label:
	label.add_theme_color_override("font_outline_color",
			DARK_OUTLINE)
	label.add_theme_constant_override("outline_size",
			outline_size)
	label.add_theme_color_override("font_shadow_color",
			Color(0.03, 0.16, 0.38, 0.45))
	label.add_theme_constant_override("shadow_offset_y", 4)
	return label


## Chunky Fredoka display font at any size. UiKit only uses
## it from 44px up, so smaller home text (meta pill, wallet
## captions, FULL badge) fell back to thin Nunito and was
## hard to read over the home art (owner report).
func _bold(label: Label) -> Label:
	var display := FontVariation.new()
	display.base_font = preload("res://assets/fonts/Fredoka.ttf")
	display.variation_opentype = {"wght": 650.0}
	display.variation_embolden = 1.0
	label.add_theme_font_override("font", display)
	return label


## Dynamic text in the Bubble Sky logo family: chunky
## Fredoka 700, thick white outline, navy depth extrusion
## stacked under the face. Real Label text, so any level
## number renders (owner: LEVEL stays text, not art).
## Returns holder; layers appended to `collect` if given
## so the caller can update every layer's text together.
func _logo_text(text: String, color: Color, font_size: int,
		collect: Array = []) -> Control:
	var holder := Control.new()
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var layers: Array = [
		[Color(0.02, 0.13, 0.42), 30, Color(0.02, 0.13, 0.42), 16.0],
		[Color.WHITE, 30, Color.WHITE, 7.0],
		[color, 14, Color.WHITE, 0.0],
	]
	var width: float = 0.0
	var height: float = 0.0
	for spec in layers:
		var label := _plain_label(text, font_size, spec[0])
		var display := FontVariation.new()
		display.base_font = preload(
				"res://assets/fonts/Fredoka.ttf")
		display.variation_opentype = {"wght": 700.0}
		display.variation_embolden = 1.1
		label.add_theme_font_override("font", display)
		label.add_theme_color_override(
				"font_outline_color", spec[2])
		label.add_theme_constant_override(
				"outline_size", spec[1])
		label.position = Vector2(16.0, spec[3])
		holder.add_child(label)
		collect.append(label)
		var min_size: Vector2 = display.get_string_size(
				text, HORIZONTAL_ALIGNMENT_LEFT, -1,
				font_size)
		width = maxf(width, min_size.x)
		height = maxf(height, min_size.y)
	for child in holder.get_children():
		(child as Label).size = Vector2(
				width + 32.0, height + 24.0)
	holder.custom_minimum_size = Vector2(
			width + 32.0, maxf(height + 24.0, 196.0))
	holder.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return holder


func _icon_rect(texture: Texture2D, px: float) -> TextureRect:
	var rect := TextureRect.new()
	rect.texture = texture
	rect.custom_minimum_size = Vector2(px, px)
	rect.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return rect


## Nine-patch style from a glossy 3D face texture: corners keep
## the thick rim/depth, centre stretches to the control size.
func _face_style(texture: Texture2D, margin_x: float,
		margin_y: float) -> StyleBoxTexture:
	var style := StyleBoxTexture.new()
	style.texture = texture
	style.texture_margin_left = margin_x
	style.texture_margin_right = margin_x
	style.texture_margin_top = margin_y
	style.texture_margin_bottom = margin_y
	style.axis_stretch_horizontal = \
			StyleBoxTexture.AXIS_STRETCH_MODE_TILE_FIT
	style.axis_stretch_vertical = \
			StyleBoxTexture.AXIS_STRETCH_MODE_TILE_FIT
	style.content_margin_left = 40
	style.content_margin_right = 40
	style.content_margin_top = 16
	style.content_margin_bottom = 30
	return style


func _flex_spacer(ratio: float, tall_share: float = 0.0,
		min_share: float = 0.0) -> Control:
	var spacer := Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	spacer.size_flags_stretch_ratio = ratio
	# Tall phones: claim a share of the height beyond the
	# 1920 design height so spare space spreads between
	# sections instead of pooling above the hills.
	var extra: float = maxf(0.0,
			get_viewport_rect().size.y - 1920.0)
	spacer.custom_minimum_size.y = extra * tall_share \
			+ get_viewport_rect().size.y * min_share
	spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return spacer


func _booster_icon(booster: String) -> Texture2D:
	match booster:
		"rainbow":
			return ICON_RAINBOW
		"bomb":
			return ICON_BOMB
		"fireball":
			return ICON_FLAME
		_:
			return ICON_SHOTS


## Show a popup centred on the real viewport. UiKit stores
## rest_pos as an anchor offset but tweens absolute position,
## so hand it the absolute centred position first.
func _show_popup(popup: Dictionary) -> void:
	var panel: PanelContainer = popup["panel"]
	popup["rest_pos"] = (get_viewport_rect().size
			- panel.size) * 0.5
	UiKitScript.show_popup(popup, _reduced_motion())


## UiKit labels with autowrap + minimum width 0 report a
## huge minimum height (one word per line), which can blow
## a popup panel off-screen when it is shown. Give those
## labels a sane minimum width (or no wrap for short
## single-line labels), then reset every panel to its
## intended size.
func _fix_label_mins(node: Node) -> void:
	if node is Label:
		var label := node as Label
		if label.autowrap_mode != TextServer.AUTOWRAP_OFF \
				and label.custom_minimum_size.x <= 1.0:
			if label.text.length() > 60 \
					or "\n" in label.text:
				label.custom_minimum_size.x = 620.0
			else:
				label.autowrap_mode = TextServer.AUTOWRAP_OFF
			# Without this, the stale one-word-per-line
			# minimum height from the hidden layout pass
			# blows the panel off-screen when shown.
			label.update_minimum_size()
	for child in node.get_children():
		_fix_label_mins(child)


func _normalize_popups() -> void:
	var entries: Array = [
		[_howto_popup, Vector2(880.0, 1600.0)],
		[_prelevel_popup, Vector2(880.0, 1330.0)],
		[_confirm_popup, Vector2(820.0, 700.0)],
		[_settings_popup, Vector2(880.0, 1520.0)],
		[_shop_popup, Vector2(880.0, 1640.0)],
		[_consent_popup, Vector2(900.0, 1700.0)],
		[_privacy_popup, Vector2(920.0, 1680.0)],
		[_update_popup, Vector2(880.0, 940.0)],
	]
	for entry in entries:
		var popup: Dictionary = entry[0]
		_fix_label_mins(popup["box"])
		(popup["panel"] as PanelContainer).size = entry[1]
		(popup["depth"] as Panel).size = entry[1]


func _total_stars() -> int:
	var total: int = 0
	for level_id in ProgressStoreScript.stars_by_level.keys():
		total += int(ProgressStoreScript.stars_by_level[level_id])
	return total


func _build() -> void:
	# Sky Island home (owner-approved Sample 1): floating
	# island diorama, chunky 3D logo with swoosh on the sky
	# (no plate), white wallet pills, bare 3D PLAY/LEVEL words
	# (no button background), frosted dock, white round icons.
	# No booster bar on home; boosters are picked in-level.
	# Expand spacers spread spare height on tall phones so
	# nothing overlaps at 1080x1920 or 1080x2400.
	var background := TextureRect.new()
	background.texture = BACKGROUND_TEXTURE
	background.set_anchors_preset(Control.PRESET_FULL_RECT)
	background.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	background.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	background.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(background)
	_build_drifting_clouds()

	var insets: Vector4 = UiKitScript.safe_insets(
			get_viewport_rect().size)
	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override(
			"margin_left", int(maxf(insets.x, 52.0)))
	margin.add_theme_constant_override(
			"margin_right", int(maxf(insets.z, 52.0)))
	margin.add_theme_constant_override(
			"margin_top", int(maxf(insets.y, 48.0)))
	margin.add_theme_constant_override(
			"margin_bottom", int(maxf(insets.w, 36.0)))
	add_child(margin)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 18)
	margin.add_child(box)

	var pills := HBoxContainer.new()
	pills.add_theme_constant_override("separation", 26)
	box.add_child(pills)
	_coins_label = _make_wallet_pill(pills, ICON_COIN, "Coins",
			true, func() -> void:
				_refresh_shop()
				_show_popup(_shop_popup))
	_lives_label = _make_wallet_pill(pills, ICON_HEART, "Lives",
			false, func() -> void:
				var economy: RefCounted = \
						ProgressStoreScript.economy()
				_show_message("Lives", "%s\nStarting a level "
						% economy.lives_text(
								ProgressStoreScript.now_unix())
						+ "uses 1 life; winning refunds it. "
						+ "Lives refill over time."))

	box.add_child(_build_sky_island_title())
	box.add_child(_flex_spacer(3.0, 0.55, 0.14))

	# Bare 3D PLAY word: no button background at all, the
	# word itself is the button (large invisible hitbox).
	var play := Button.new()
	_play_button = play
	play.text = ""
	play.tooltip_text = "PLAY"
	play.custom_minimum_size = Vector2(775.0, 465.0)
	play.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	play.focus_mode = Control.FOCUS_NONE
	for state in ["normal", "hover", "focus", "pressed",
			"disabled"]:
		play.add_theme_stylebox_override(state,
				StyleBoxEmpty.new())
	var play_word := TextureRect.new()
	play_word.texture = WORD_PLAY
	play_word.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	play_word.stretch_mode = \
			TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	play_word.set_anchors_preset(Control.PRESET_FULL_RECT)
	play_word.mouse_filter = Control.MOUSE_FILTER_IGNORE
	play.add_child(play_word)
	play.pressed.connect(func() -> void:
		_start_level(ProgressStoreScript.play_target()))
	box.add_child(play)
	_pulse_glow(play)
	box.add_child(_build_level_pill())
	box.add_child(_flex_spacer(0.25, 0.15))
	var dock := _build_dock()
	box.add_child(dock)
	box.add_child(_flex_spacer(0.35, 0.30))
	_refresh_wallet()
	_build_floating_bubbles()
	_stagger_pop_in([play, dock])

	_build_howto_popup()
	_build_prelevel_popup()
	_build_confirm_popup()
	_build_settings_popup()
	_build_shop_popup()
	_build_consent_popup()
	_build_privacy_popup()
	_build_update_popup()
	_normalize_popups()
	_update_service = UpdateServiceScript.new()
	add_child(_update_service)
	_update_service.check_finished.connect(_on_update_checked)
	_update_service.download_progress.connect(
			func(fraction: float) -> void:
				_update_progress.value = fraction * 100.0)
	_update_service.download_finished.connect(
			_on_update_downloaded)
	# Auto-check on launch, throttled to once per 6 hours.
	_update_service.check_for_updates(
			ProgressStoreScript.APP_VERSION, false)
	# First launch / policy update: ask before optional
	# features run. Declining keeps the game fully playable.
	if ProgressStoreScript.needs_consent_prompt():
		_open_consent_popup()
	UiKitScript.wire_button_press(self, _reduced_motion(),
			func(_button: Button) -> void:
				if _audio != null:
					_audio.play_click())


## Chunky 3D logo with swoosh straight on the sky,
## white-outlined art, gentle bob. No plate, no symbol row.
func _build_sky_island_title() -> Control:
	var holder := Control.new()
	holder.custom_minimum_size = Vector2(920.0, 372.0)
	holder.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var title := TextureRect.new()
	title.texture = TITLE_TEXTURE
	title.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	title.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	title.position = Vector2(10.0, 0.0)
	title.size = Vector2(900.0, 372.0)
	title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.add_child(title)
	_bob(title, 10.0, 2.6, 0.0, 4.0)
	return holder


## LEVEL as dynamic logo-family TEXT under PLAY (blue
## letters, orange number, white outline, navy depth,
## swoosh ribbon under), no pill background. World +
## stars bold meta line under it.
func _build_level_pill() -> VBoxContainer:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 0)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 26)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(row)
	row.add_child(_logo_text("LEVEL",
			Color(0.05, 0.55, 1.0), 148))
	_level_number_labels = []
	_level_number_holder = _logo_text("6",
			Color(1.0, 0.48, 0.02), 148,
			_level_number_labels)
	row.add_child(_level_number_holder)
	var swoosh := TextureRect.new()
	swoosh.texture = LEVEL_SWOOSH
	swoosh.custom_minimum_size = Vector2(680.0, 72.0)
	swoosh.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	swoosh.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	swoosh.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	swoosh.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(swoosh)
	var meta_panel := PanelContainer.new()
	# Solid dark navy, not translucent: pale thin text over the
	# bright art was hard to read (owner report).
	var meta_style := UiKitScript.card_style(
			Color(0.03, 0.14, 0.38, 1.0), 36)
	meta_style.border_width_left = 6
	meta_style.border_width_top = 6
	meta_style.border_width_right = 6
	meta_style.border_width_bottom = 12
	meta_style.border_color = Color(1.0, 1.0, 1.0, 0.9)
	meta_style.content_margin_left = 34
	meta_style.content_margin_right = 34
	meta_style.content_margin_top = 12
	meta_style.content_margin_bottom = 18
	meta_panel.add_theme_stylebox_override("panel", meta_style)
	meta_panel.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	box.add_child(meta_panel)
	var meta := HBoxContainer.new()
	meta.alignment = BoxContainer.ALIGNMENT_CENTER
	meta.add_theme_constant_override("separation", 18)
	meta_panel.add_child(meta)
	_world_label = _outlined(_bold(_plain_label("", 42,
			Color(1.0, 0.88, 0.35))), 6)
	meta.add_child(_world_label)
	_stars_label = _outlined(_bold(_plain_label("", 44,
			Color.WHITE)), 6)
	meta.add_child(_stars_label)
	_progress_label = _outlined(_bold(_plain_label("", 42,
			Color.WHITE)), 6)
	meta.add_child(_progress_label)
	return box


## Frosted dock pill, four white round icon-only buttons
## (red pin / blue cart / grey gear / purple ?). No labels.
## White glossy round dock button face (Sample 1): white
## face, pale blue rim, soft bottom edge.
func _dock_button_style(pressed: bool) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.93, 0.97, 1.0) if pressed \
			else Color.WHITE
	style.border_width_left = 5
	style.border_width_top = 5
	style.border_width_right = 5
	style.border_width_bottom = 9 if pressed else 16
	style.border_color = Color(0.62, 0.82, 0.98)
	style.corner_radius_top_left = 84
	style.corner_radius_top_right = 84
	style.corner_radius_bottom_right = 84
	style.corner_radius_bottom_left = 84
	style.shadow_color = Color(0.03, 0.20, 0.45, 0.30)
	style.shadow_size = 10
	style.shadow_offset = Vector2(0, 5)
	style.anti_aliasing = true
	return style


func _build_dock() -> PanelContainer:
	var dock := PanelContainer.new()
	var style := UiKitScript.card_style(
			Color(1.0, 1.0, 1.0, 0.72), 92)
	style.border_width_left = 4
	style.border_width_top = 4
	style.border_width_right = 4
	style.border_width_bottom = 8
	style.border_color = Color(1.0, 1.0, 1.0, 0.95)
	style.content_margin_left = 34
	style.content_margin_right = 34
	style.content_margin_top = 20
	style.content_margin_bottom = 28
	style.shadow_color = Color(0.03, 0.20, 0.45, 0.35)
	style.shadow_size = 14
	style.shadow_offset = Vector2(0, 6)
	dock.add_theme_stylebox_override("panel", style)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 30)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	dock.add_child(row)
	var specs: Array = [
		[ICON_MAP, "World Map"],
		[ICON_CART, "Shop"],
		[ICON_GEAR, "Settings"],
		[ICON_HELP, "How to Play"],
	]
	for i in range(specs.size()):
		var button := Button.new()
		button.focus_mode = Control.FOCUS_NONE
		button.tooltip_text = str(specs[i][1])
		button.custom_minimum_size = Vector2(168.0, 168.0)
		for state in ["normal", "hover", "focus"]:
			button.add_theme_stylebox_override(state,
					_dock_button_style(false))
		button.add_theme_stylebox_override("pressed",
				_dock_button_style(true))
		var icon := _icon_rect(specs[i][0], 104.0)
		icon.set_anchors_preset(Control.PRESET_CENTER)
		icon.position = Vector2(-52.0, -56.0)
		icon.size = Vector2(104.0, 104.0)
		button.add_child(icon)
		match i:
			0:
				button.pressed.connect(func() -> void:
					_go_to_scene(MAP_SCENE))
			1:
				button.pressed.connect(func() -> void:
					_refresh_shop()
					_show_popup(_shop_popup))
			2:
				button.pressed.connect(func() -> void:
					_show_popup(_settings_popup))
			3:
				button.pressed.connect(func() -> void:
					_show_popup(_howto_popup))
		row.add_child(button)
	return dock


## Glossy bubbles floating at the sides over the island,
## bobbing gently; still when reduced motion is on.
func _build_floating_bubbles() -> void:
	var specs: Array = [
		[3, Vector2(28.0, 720.0), 110.0],
		[0, Vector2(936.0, 700.0), 96.0],
		[1, Vector2(40.0, 1040.0), 80.0],
		[4, Vector2(952.0, 1000.0), 84.0],
	]
	for i in range(specs.size()):
		var bubble := _icon_rect(
				BUBBLE_TEXTURES[int(specs[i][0])],
				float(specs[i][2]))
		bubble.position = specs[i][1]
		bubble.size = Vector2(specs[i][2], specs[i][2])
		bubble.modulate.a = 0.92
		add_child(bubble)
		move_child(bubble, 2)
		_bob(bubble, 14.0, 2.4 + 0.35 * i, 0.3 * i, 6.0)


## Compact symmetric wallet pill: icon, value over its name,
## then a chunky plus (coins -> Shop, lives -> refill info
## when not full) or a FULL badge (lives full). Whole pill
## tappable. Returns the value label.
func _make_wallet_pill(parent: HBoxContainer, icon: Texture2D,
		caption: String, is_coins: bool,
		on_tap: Callable) -> Label:
	var pill := PanelContainer.new()
	var style := UiKitScript.card_style(Color(1.0, 1.0, 1.0, 0.97), 54)
	style.border_width_left = 5
	style.border_width_top = 5
	style.border_width_right = 5
	style.border_width_bottom = 10
	style.border_color = Color(0.05, 0.20, 0.52, 0.90)
	style.content_margin_left = 22
	style.content_margin_right = 16
	style.content_margin_top = 10
	style.content_margin_bottom = 12
	pill.add_theme_stylebox_override("panel", style)
	pill.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pill.custom_minimum_size = Vector2(0.0, 108.0)
	pill.mouse_filter = Control.MOUSE_FILTER_STOP
	pill.gui_input.connect(func(event: InputEvent) -> void:
		if event is InputEventMouseButton \
				and event.pressed \
				and event.button_index == MOUSE_BUTTON_LEFT:
			on_tap.call())
	parent.add_child(pill)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pill.add_child(row)
	row.add_child(_icon_rect(icon, 76.0))
	var texts := VBoxContainer.new()
	texts.add_theme_constant_override("separation", 0)
	texts.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	texts.alignment = BoxContainer.ALIGNMENT_CENTER
	texts.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(texts)
	var label := _bold(_plain_label("", 56,
			Color(0.05, 0.20, 0.52), HORIZONTAL_ALIGNMENT_LEFT))
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	texts.add_child(label)
	var caption_label := _bold(_plain_label(caption, 32,
			Color(0.25, 0.42, 0.68), HORIZONTAL_ALIGNMENT_LEFT))
	caption_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	texts.add_child(caption_label)
	var plus := UiKitScript.make_3d_button(
			"", "play", 40, 84.0, ICON_PLUS, true)
	plus.custom_minimum_size = Vector2(84.0, 84.0)
	plus.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	plus.pressed.connect(on_tap)
	row.add_child(plus)
	if not is_coins:
		_lives_caption = caption_label
		_lives_plus = plus
		_lives_badge = PanelContainer.new()
		var badge_style := UiKitScript.card_style(
				Color(0.84, 0.96, 0.87), 28)
		badge_style.content_margin_left = 18
		badge_style.content_margin_right = 18
		badge_style.content_margin_top = 8
		badge_style.content_margin_bottom = 10
		_lives_badge.add_theme_stylebox_override("panel",
				badge_style)
		_lives_badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_lives_badge.size_flags_vertical = \
				Control.SIZE_SHRINK_CENTER
		var badge_label := _bold(_plain_label("FULL", 34,
				Color(0.05, 0.42, 0.20)))
		badge_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_lives_badge.add_child(badge_label)
		row.add_child(_lives_badge)
	return label


## World display name for a level, from data/worlds.json.
func _world_name(level_id: int) -> String:
	var parsed: Variant = JSON.parse_string(
			FileAccess.get_file_as_string("res://data/worlds.json"))
	if parsed is Dictionary:
		for world in parsed.get("worlds", []):
			if level_id >= int(world.get("level_start", 0)) \
					and level_id <= int(world.get("level_end", 0)):
				return "WORLD %d · %s" % [int(world.get("id", 1)),
						str(world.get("name", "")).to_upper()]
	return "WORLD 1"


## Two soft clouds drifting fully inside the frame at the
## sides, behind the UI, never over title or buttons.
func _build_drifting_clouds() -> void:
	for spec in [[Vector2(8, 640), 196.0, 10.0],
			[Vector2(876, 640), 196.0, -10.0]]:
		var cloud := TextureRect.new()
		cloud.texture = CLOUD_TEXTURE
		cloud.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		cloud.custom_minimum_size = Vector2(spec[1],
				spec[1] * 0.61)
		cloud.position = spec[0]
		cloud.size = Vector2(spec[1], spec[1] * 0.61)
		cloud.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		cloud.modulate.a = 0.26
		cloud.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(cloud)
		if _reduced_motion():
			continue
		var drift: float = spec[2]
		var tween := create_tween().set_loops()
		tween.tween_property(cloud, "position:x",
				cloud.position.x + drift * 3.0, 9.0) \
				.set_trans(Tween.TRANS_SINE) \
				.set_ease(Tween.EASE_IN_OUT)
		tween.tween_property(cloud, "position:x",
				cloud.position.x, 9.0) \
				.set_trans(Tween.TRANS_SINE) \
				.set_ease(Tween.EASE_IN_OUT)

## Endless gentle bob (+ optional sideways sway), phase-delayed
## so neighbours do not move in lockstep. No-op if reduced motion.
func _bob(control: Control, amplitude: float, period: float,
		delay: float, sway: float = 0.0) -> void:
	if _reduced_motion():
		return
	# Wait one frame so container layout has placed the control.
	await get_tree().process_frame
	if not is_instance_valid(control) or not control.is_inside_tree():
		return
	var base: Vector2 = control.position
	var tween := create_tween().set_loops()
	if delay > 0.0:
		tween.tween_interval(delay)
	tween.tween_property(control, "position",
			base + Vector2(sway, -amplitude), period * 0.5) \
			.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tween.tween_property(control, "position",
			base + Vector2(-sway, amplitude * 0.6), period * 0.5) \
			.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


## Play button breathing pulse (scale + brightness glow).
func _pulse_glow(button: Button) -> void:
	if _reduced_motion():
		return
	await get_tree().process_frame
	if not is_instance_valid(button):
		return
	button.pivot_offset = button.size * 0.5
	var tween := create_tween().set_loops()
	# Press squash (wire_button_press) wins while held.
	button.button_down.connect(func() -> void: tween.pause())
	button.button_up.connect(func() -> void:
		await get_tree().create_timer(0.22).timeout
		if is_instance_valid(button):
			tween.play())
	tween.tween_property(button, "scale",
			Vector2(1.035, 1.035), 0.85) \
			.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tween.parallel().tween_property(button, "modulate",
			Color(1.12, 1.12, 1.05), 0.85)
	tween.tween_property(button, "scale", Vector2.ONE, 0.85) \
			.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tween.parallel().tween_property(button, "modulate",
			Color.WHITE, 0.85)


## Buttons pop in one after another (scale bounce) on load.
func _stagger_pop_in(controls: Array) -> void:
	if _reduced_motion():
		return
	for i in range(controls.size()):
		var control: Control = controls[i]
		control.modulate.a = 0.0
		control.scale = Vector2(0.82, 0.82)
		var tween := create_tween()
		tween.tween_interval(0.08 * i)
		tween.tween_callback(func() -> void:
			control.pivot_offset = control.size * 0.5)
		tween.set_parallel(true)
		tween.tween_property(control, "modulate:a", 1.0, 0.28)
		tween.tween_property(control, "scale", Vector2.ONE, 0.42) \
				.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## One numbered how-to step card: chunky number badge, title,
## short text, optional visual row under the text.
func _howto_card(number: int, title: String, body: String,
		visual: Control = null) -> PanelContainer:
	var card := PanelContainer.new()
	var style := UiKitScript.card_style(Color.WHITE, 36)
	style.content_margin_left = 30
	style.content_margin_right = 30
	style.content_margin_top = 22
	style.content_margin_bottom = 24
	card.add_theme_stylebox_override("panel", style)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 22)
	card.add_child(row)
	var badge := PanelContainer.new()
	var badge_style := UiKitScript.chunky_style("blue", false, 34)
	badge_style.content_margin_left = 6
	badge_style.content_margin_right = 6
	badge_style.content_margin_top = 4
	badge_style.content_margin_bottom = 12
	badge.add_theme_stylebox_override("panel", badge_style)
	badge.custom_minimum_size = Vector2(68.0, 68.0)
	badge.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	badge.add_child(_outlined(_plain_label(str(number), 42,
			Color.WHITE), 6))
	row.add_child(badge)
	var texts := VBoxContainer.new()
	texts.add_theme_constant_override("separation", 8)
	texts.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(texts)
	var title_label := _plain_label(title, 44, UiKitScript.INK,
			HORIZONTAL_ALIGNMENT_LEFT)
	texts.add_child(title_label)
	var body_label := UiKitScript.make_label(body, 35,
			Color(0.16, 0.24, 0.40), HORIZONTAL_ALIGNMENT_LEFT)
	body_label.custom_minimum_size.x = 560.0
	body_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	texts.add_child(body_label)
	if visual != null:
		texts.add_child(visual)
	return card


func _bubble_visual(indexes: Array, px: float,
		labels: Array = []) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 16)
	for i in range(indexes.size()):
		var cell := VBoxContainer.new()
		cell.add_theme_constant_override("separation", 0)
		row.add_child(cell)
		var holder := Control.new()
		holder.custom_minimum_size = Vector2(px, px)
		holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cell.add_child(holder)
		var icon := _icon_rect(
				BUBBLE_TEXTURES[int(indexes[i])], px)
		icon.size = Vector2(px, px)
		holder.add_child(icon)
		if int(indexes[i]) == 2:
			var leaf := DrawHelper.new("leaf")
			leaf.size = Vector2(px, px)
			holder.add_child(leaf)
		if i < labels.size():
			var name_label := _plain_label(str(labels[i]), 28,
					Color(0.16, 0.24, 0.40))
			name_label.custom_minimum_size.x = px
			cell.add_child(name_label)
	return row


func _build_howto_popup() -> void:
	_howto_popup = UiKitScript.make_popup(Vector2(880.0, 1600.0))
	add_child(_howto_popup["root"])
	var box: VBoxContainer = _howto_popup["box"]
	box.add_theme_constant_override("separation", 20)
	box.add_child(UiKitScript.make_title_row("How to Play",
			func() -> void:
				UiKitScript.hide_popup(_howto_popup), 62))
	var scroll := UiKitScript.make_scroll(900.0)
	box.add_child(scroll)
	var cards := VBoxContainer.new()
	cards.add_theme_constant_override("separation", 20)
	cards.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(cards)

	var aim_visual := DrawHelper.new("aim")
	aim_visual.custom_minimum_size = Vector2(0.0, 230.0)
	aim_visual.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cards.add_child(_howto_card(1, "Aim & shoot",
			"Drag to aim — the dotted guide shows the path, "
			+ "including wall bounces. Release to shoot. "
			+ "Drag below the launcher to cancel for free.",
			aim_visual))
	cards.add_child(_howto_card(2, "Match 3 to pop",
			"Match 3 or more bubbles of one colour to pop "
			+ "them. Bubbles left hanging drop for double "
			+ "points!",
			_bubble_visual([0, 0, 0], 118.0)))
	var swap_visual := HBoxContainer.new()
	swap_visual.alignment = BoxContainer.ALIGNMENT_CENTER
	swap_visual.add_theme_constant_override("separation", 18)
	swap_visual.add_child(_bubble_visual([3], 118.0, ["Now"]))
	var swap_icon := DrawHelper.new("swap")
	swap_icon.custom_minimum_size = Vector2(110.0, 110.0)
	swap_visual.add_child(swap_icon)
	swap_visual.add_child(_bubble_visual([5], 118.0, ["NEXT"]))
	cards.add_child(_howto_card(3, "Swap the NEXT bubble",
			"Tap the NEXT bubble to swap colours, free "
			+ "any time.", swap_visual))
	var danger_visual := VBoxContainer.new()
	danger_visual.add_theme_constant_override("separation", 2)
	danger_visual.add_child(_bubble_visual([4, 1, 3], 104.0))
	var danger_line := DrawHelper.new("danger")
	danger_line.custom_minimum_size = Vector2(0.0, 34.0)
	danger_line.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	danger_visual.add_child(danger_line)
	var danger_label := _plain_label("Danger line", 30,
			Color(0.85, 0.16, 0.20))
	danger_visual.add_child(danger_label)
	cards.add_child(_howto_card(4, "Beat the danger line",
			"Clear every bubble before your shots run out — "
			+ "and keep bubbles above the red danger line.",
			danger_visual))
	cards.add_child(_howto_card(5, "Level goals",
			"Rescue marked friends and pop target balloons "
			+ "by popping or dropping their bubbles. The boss "
			+ "loses 1 HP when a bubble next to it pops "
			+ "or drops.",
			_bubble_visual([0, 1, 4], 112.0,
					["Rescue", "Balloons", "Boss"])))
	cards.add_child(_howto_card(6, "Symbols help you",
			"Every colour also carries a symbol, so colour "
			+ "is never the only clue.",
			_bubble_visual([0, 1, 2, 3, 4, 5], 96.0,
					["Heart", "Star", "Leaf", "Drop", "Moon",
					"Sun"])))

	# Special bubbles: drawn glyphs for stone/ice/chain,
	# short bullet lines for the rest (same facts as before).
	var special_box := VBoxContainer.new()
	special_box.add_theme_constant_override("separation", 12)
	var glyph_kinds: Array[String] = ["stone", "ice", "chain"]
	var special_lines: Array[String] = \
			UiLogicScript.special_howto_lines()
	for i in range(special_lines.size()):
		var line: String = special_lines[i]
		var space_at: int = line.find(" ")
		var text: String = line.substr(space_at + 1) \
				if space_at >= 0 else line
		var line_row := HBoxContainer.new()
		line_row.add_theme_constant_override("separation", 16)
		special_box.add_child(line_row)
		if i < glyph_kinds.size():
			var glyph := DrawHelper.new(glyph_kinds[i])
			glyph.custom_minimum_size = Vector2(72.0, 72.0)
			glyph.size_flags_vertical = \
					Control.SIZE_SHRINK_CENTER
			line_row.add_child(glyph)
		else:
			var bullet := _plain_label("•", 40,
					Color(0.08, 0.45, 0.85))
			bullet.custom_minimum_size.x = 72.0
			line_row.add_child(bullet)
		var text_label := UiKitScript.make_label(text, 33,
				Color(0.16, 0.24, 0.40),
				HORIZONTAL_ALIGNMENT_LEFT)
		text_label.custom_minimum_size.x = 520.0
		text_label.size_flags_horizontal = \
				Control.SIZE_EXPAND_FILL
		text_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		line_row.add_child(text_label)
	cards.add_child(_howto_card(7, "Special bubbles",
			"Watch out for these:", special_box))

	var booster_box := VBoxContainer.new()
	booster_box.add_theme_constant_override("separation", 12)
	for booster in EconomyScript.BOOSTERS:
		var booster_row := HBoxContainer.new()
		booster_row.add_theme_constant_override("separation", 16)
		booster_box.add_child(booster_row)
		booster_row.add_child(_icon_rect(
				_booster_icon(booster), 80.0))
		var booster_text := UiKitScript.make_label(
				"%s — %s" % [
				EconomyScript.booster_label(booster),
				EconomyScript.booster_description(booster)],
				33, Color(0.16, 0.24, 0.40),
				HORIZONTAL_ALIGNMENT_LEFT)
		booster_text.custom_minimum_size.x = 560.0
		booster_text.size_flags_horizontal = \
				Control.SIZE_EXPAND_FILL
		booster_text.vertical_alignment = \
				VERTICAL_ALIGNMENT_CENTER
		booster_row.add_child(booster_text)
	cards.add_child(_howto_card(8, "Boosters",
			"Never required to win. Inventory is used first, "
			+ "then coins — you always confirm before "
			+ "spending.", booster_box))

	var wallet_visual := HBoxContainer.new()
	wallet_visual.alignment = BoxContainer.ALIGNMENT_CENTER
	wallet_visual.add_theme_constant_override("separation", 34)
	for icon in [ICON_COIN, ICON_HEART, ICON_STAR]:
		wallet_visual.add_child(_icon_rect(icon, 92.0))
	cards.add_child(_howto_card(9, "Coins, lives & stars",
			"Win coins for first completions and new stars. "
			+ "Starting a level uses 1 life; winning "
			+ "refunds it. Lives refill over time.",
			wallet_visual))

	var hint_row := HBoxContainer.new()
	hint_row.alignment = BoxContainer.ALIGNMENT_CENTER
	hint_row.add_theme_constant_override("separation", 10)
	box.add_child(hint_row)
	var chevron := _icon_rect(ICON_CHEVRON, 40.0)
	chevron.pivot_offset = Vector2(20.0, 20.0)
	chevron.rotation = PI * 0.5
	hint_row.add_child(chevron)
	hint_row.add_child(_plain_label("Scroll for more steps",
			30, Color(0.78, 0.90, 1.0)))
	var close := UiKitScript.make_3d_button(
			"Got it!", "play", 54, 126.0, ICON_CHECK, true)
	close.pressed.connect(func() -> void:
		UiKitScript.hide_popup(_howto_popup))
	box.add_child(close)


## Pre-level pick (task 3.3): tapping Play/a level opens a
## small popup — goal, coins/lives, optional Rainbow/Fireball
## to start armed (paid on Start, after confirm). Bomb and
## +5 Shots are used from the in-game booster bar.
func _start_level(level_id: int) -> void:
	if _transitioning:
		return
	_pending_level = level_id
	_prelevel_booster = ""
	var loader: RefCounted = LevelLoaderScript.new()
	var level: RefCounted = loader.load_level_by_id(level_id)
	var goal: String = level.goal if level != null else "clear"
	var economy: RefCounted = ProgressStoreScript.economy()
	_prelevel_title.text = "Level"
	_prelevel_number.text = str(level_id)
	_prelevel_goal_label.text = UiLogicScript.goal_label(goal)
	_prelevel_body.text = "%d coins    Lives %s" % [
			economy.coins,
			economy.lives_text(ProgressStoreScript.now_unix())
					.replace("♥ ", "")]
	if _prelevel_icon != null:
		_prelevel_icon.texture = BUBBLE_TEXTURES[
				{"rescue": 0, "balloons": 1, "boss": 4}.get(goal, 3)]
	_refresh_prelevel_buttons()
	_show_popup(_prelevel_popup)


func _refresh_wallet() -> void:
	var economy: RefCounted = ProgressStoreScript.economy()
	var now: float = ProgressStoreScript.now_unix()
	if _coins_label != null:
		_coins_label.text = str(economy.coins)
	if _lives_label != null:
		_lives_label.text = economy.lives_text(now) \
				.replace("♥ ", "")
		var full: bool = not economy.lives_enabled \
				or economy.lives >= economy.max_lives
		if _lives_badge != null:
			_lives_badge.visible = full
		if _lives_plus != null:
			_lives_plus.visible = not full
		if _lives_caption != null:
			_lives_caption.text = "Lives" if full else \
					"Lives · +1 in %s" % \
					EconomyScript.format_countdown(
							economy.seconds_to_next_life(now))
	for booster in _booster_count_labels.keys():
		(_booster_count_labels[booster] as Label).text = \
				"×%d" % economy.count(booster)
	if not _level_number_labels.is_empty():
		var target: int = ProgressStoreScript.play_target()
		_world_label.text = _world_name(target)
		for label in _level_number_labels:
			(label as Label).text = str(target)
		if _level_number_holder != null and \
				not _level_number_labels.is_empty():
			var num_label: Label = _level_number_labels[0]
			var num_size: Vector2 = num_label.get_theme_font(
					"font").get_string_size(num_label.text,
					HORIZONTAL_ALIGNMENT_LEFT, -1, 148)
			_level_number_holder.custom_minimum_size.x = \
					num_size.x + 32.0
		_stars_label.text = "★ %d" % _total_stars()
		_progress_label.text = "· %d/%d" % [
				ProgressStoreScript.highest_completed,
				ProgressStoreScript.total_levels()]


func _build_prelevel_popup() -> void:
	# Chunky game panel: floating goal bubble, extruded-style
	# "Level N", blue goal pill, Close X, side-by-side booster
	# cards with check badge, purple watch-ad pill, huge green
	# Start, grey Cancel. Bounce pop-in/out via UiKit.
	_prelevel_popup = UiKitScript.make_popup(Vector2(880.0, 1330.0))
	add_child(_prelevel_popup["root"])
	var box: VBoxContainer = _prelevel_popup["box"]
	box.add_theme_constant_override("separation", 22)
	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 10)
	box.add_child(header)
	_prelevel_icon = _icon_rect(BUBBLE_TEXTURES[0], 238.0)
	header.add_child(_prelevel_icon)
	_bob(_prelevel_icon, 14.0, 2.0, 0.0, 5.0)
	var header_text := VBoxContainer.new()
	header_text.add_theme_constant_override("separation", 8)
	header_text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(header_text)
	var title_row := HBoxContainer.new()
	title_row.alignment = BoxContainer.ALIGNMENT_CENTER
	title_row.add_theme_constant_override("separation", 16)
	header_text.add_child(title_row)
	_prelevel_title = UiKitScript.make_label(
			"Level", 100, Color(1.0, 0.72, 0.10))
	_prelevel_title.custom_minimum_size.x = 278.0
	_prelevel_title.add_theme_color_override("font_outline_color",
			Color(0.78, 0.42, 0.05))
	_prelevel_title.add_theme_constant_override("outline_size", 10)
	_prelevel_title.add_theme_color_override("font_shadow_color",
			Color(0.78, 0.42, 0.05, 0.9))
	_prelevel_title.add_theme_constant_override("shadow_offset_y", 7)
	title_row.add_child(_prelevel_title)
	_prelevel_number = UiKitScript.make_label(
			"3", 144, Color(0.30, 0.82, 0.24))
	_prelevel_number.custom_minimum_size.x = 124.0
	_prelevel_number.add_theme_color_override("font_outline_color",
			Color(0.12, 0.55, 0.18))
	_prelevel_number.add_theme_constant_override("outline_size", 11)
	_prelevel_number.add_theme_color_override("font_shadow_color",
			Color(0.12, 0.55, 0.18, 0.9))
	_prelevel_number.add_theme_constant_override("shadow_offset_y", 8)
	title_row.add_child(_prelevel_number)
	# Blue goal pill with lifebuoy.
	var goal_pill := PanelContainer.new()
	var goal_style := UiKitScript.chunky_style("blue", false, 52)
	goal_style.content_margin_left = 24
	goal_style.content_margin_right = 24
	goal_style.content_margin_top = 10
	goal_style.content_margin_bottom = 22
	goal_pill.add_theme_stylebox_override("panel", goal_style)
	goal_pill.custom_minimum_size = Vector2(0.0, 104.0)
	header_text.add_child(goal_pill)
	var goal_row := HBoxContainer.new()
	goal_row.alignment = BoxContainer.ALIGNMENT_CENTER
	goal_row.add_theme_constant_override("separation", 16)
	goal_pill.add_child(goal_row)
	goal_row.add_child(_icon_rect(ICON_LIFEBUOY, 76.0))
	_prelevel_goal_label = _outlined(UiKitScript.make_label(
			"Rescue", 56, Color.WHITE), 8)
	_prelevel_goal_label.custom_minimum_size.x = 220.0
	goal_row.add_child(_prelevel_goal_label)
	goal_row.add_child(_icon_rect(ICON_STAR, 70.0))
	var prelevel_close := UiKitScript.make_close_x(func() -> void:
		UiKitScript.hide_popup(_prelevel_popup))
	prelevel_close.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	header.add_child(prelevel_close)

	box.add_child(UiKitScript.make_label(
			"Start with a booster?", 56, Color(0.08, 0.22, 0.48)))
	_prelevel_body = UiKitScript.make_label("", 40,
			Color(0.30, 0.40, 0.55))
	box.add_child(_prelevel_body)

	# Side-by-side booster cards.
	var cards := HBoxContainer.new()
	cards.add_theme_constant_override("separation", 24)
	box.add_child(cards)
	var card_specs: Dictionary = {
		"rainbow": ["pink", ICON_RAINBOW],
		"fireball": ["orange", ICON_FLAME],
	}
	for booster in ["rainbow", "fireball"]:
		var spec: Array = card_specs[booster]
		var button := UiKitScript.make_3d_button(
				"", spec[0], 48, 238.0, spec[1])
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.pressed.connect(func() -> void:
			_prelevel_booster = "" \
					if _prelevel_booster == booster else booster
			_refresh_prelevel_buttons())
		cards.add_child(button)
		_prelevel_booster_buttons[booster] = button
		var check := TextureRect.new()
		check.texture = ICON_BOX
		check.anchor_left = 1.0
		check.anchor_top = 1.0
		check.anchor_right = 1.0
		check.anchor_bottom = 1.0
		check.offset_left = -92.0
		check.offset_top = -108.0
		check.offset_right = -20.0
		check.offset_bottom = -36.0
		check.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		check.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		check.mouse_filter = Control.MOUSE_FILTER_IGNORE
		button.add_child(check)
		_prelevel_checks[booster] = check
	# Rewarded lives refill (5.1): visible only when an ad is
	# actually available and lives are not full. Player choice.
	# R4: always labeled (owner reported an unlabeled purple
	# heart row on device) — text is set here AND refreshed.
	_prelevel_lives_ad_button = UiKitScript.make_3d_button(
			"Watch ad: +1 life", "purple", 46, 126.0,
			ICON_HEART, true)
	_prelevel_lives_ad_label = _prelevel_lives_ad_button.get_node_or_null(
			"CenterContainer/HBoxContainer/CenteredLabel") as Label
	_prelevel_lives_ad_button.pressed.connect(_on_lives_ad_pressed)
	box.add_child(_prelevel_lives_ad_button)
	var start := UiKitScript.make_3d_button(
			"Start", "play", 84, 192.0, ICON_PLAY, true)
	start.pressed.connect(_on_prelevel_start)
	box.add_child(start)
	_pulse_glow(start)
	var cancel := UiKitScript.make_3d_button(
			"Cancel", "grey", 52, 122.0)
	cancel.custom_minimum_size.x = 440.0
	cancel.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	cancel.pressed.connect(func() -> void:
		UiKitScript.hide_popup(_prelevel_popup))
	box.add_child(cancel)


func _refresh_prelevel_buttons() -> void:
	var economy: RefCounted = ProgressStoreScript.economy()
	var show_lives_ad: bool = false
	if _prelevel_lives_ad_button != null:
		var ads: RefCounted = ProgressStoreScript.ads_service()
		show_lives_ad = AdsLogicScript.rewarded_offer_visible(
				ads.is_rewarded_available(),
				AdsLogicScript.PLACEMENT_LIVES, false,
				ProgressStoreScript.config()) \
				and economy.lives_enabled \
				and economy.lives < economy.max_lives
		_prelevel_lives_ad_button.visible = show_lives_ad
		if _prelevel_lives_ad_label != null:
			var test_tag: String = " (Test)" \
					if ads.is_test_mode() else ""
			_prelevel_lives_ad_label.text = \
					"Watch ad: +1 life%s" % test_tag
	_resize_prelevel_panel(show_lives_ad)
	for booster in _prelevel_booster_buttons.keys():
		var button: Button = _prelevel_booster_buttons[booster]
		var count: int = economy.count(booster)
		var cost: String = "(x%d)" % count if count > 0 \
				else "(%d coins)" % economy.price(booster)
		var selected: bool = _prelevel_booster == booster
		button.text = "%s\n%s" % [
				EconomyScript.booster_label(booster), cost]
		button.modulate = Color(1.10, 1.06, 1.0) \
				if selected else Color.WHITE
		if _prelevel_checks.has(booster):
			(_prelevel_checks[booster] as TextureRect).texture = \
					ICON_CHECK if selected else ICON_BOX


## Panel hugs content: shorter when the watch-ad row is hidden
## (lives full / no ad). Centred on the real viewport, so
## tall phones do not get a panel stuck at design height.
func _resize_prelevel_panel(show_ad: bool) -> void:
	var height: float = 1330.0 if show_ad else 1186.0
	var panel: PanelContainer = _prelevel_popup["panel"]
	var depth: Panel = _prelevel_popup["depth"]
	var rest: Vector2 = (get_viewport_rect().size
			- Vector2(880.0, height)) * 0.5
	_prelevel_popup["rest_pos"] = rest
	panel.size = Vector2(880.0, height)
	panel.position = rest
	depth.size = Vector2(880.0, height)
	depth.position = rest + Vector2(0.0, 20.0)


## Rewarded lives (5.1): grant ONLY on earned; skipped/failed
## grants nothing and says so.
func _on_lives_ad_pressed() -> void:
	var ads: RefCounted = ProgressStoreScript.ads_service()
	ads.show_rewarded(AdsLogicScript.PLACEMENT_LIVES,
			func(result: Dictionary) -> void:
				if bool(result.get("earned", false)):
					ProgressStoreScript.economy()\
							.refill_lives_full(
							ProgressStoreScript.now_unix())
					ProgressStoreScript.record_rewarded_earned()
					ProgressStoreScript.notify_economy_changed()
					_refresh_wallet()
					_refresh_prelevel_buttons()
					_show_message("Lives refilled!",
							"♥ %d/%d — good luck!" % [
							ProgressStoreScript.economy().lives,
							ProgressStoreScript.economy().max_lives])
				else:
					_show_message("No reward",
							"The ad did not finish, so no lives "
							+ "were added."))


func _on_prelevel_start() -> void:
	if _transitioning:
		return
	if not ProgressStoreScript.can_start_level():
		var economy: RefCounted = ProgressStoreScript.economy()
		var ad_hint: String = "\nOr watch an ad above to refill." \
				if ProgressStoreScript.ads_service()\
						.is_rewarded_available() else ""
		_show_message("Out of lives",
				("Next life in %s.\nWinning a level refunds its life."
				+ ad_hint) % EconomyScript.format_countdown(
						economy.seconds_to_next_life(
								ProgressStoreScript.now_unix())))
		return
	if _prelevel_booster == "":
		_begin_level()
		return
	var booster: String = _prelevel_booster
	_confirm_spend(booster, func() -> void:
		ProgressStoreScript.pending_booster = booster
		_begin_level())


func _begin_level() -> void:
	_transitioning = true
	ProgressStoreScript.selected_level = _pending_level
	UiKitScript.fade_out_then(_fade, _reduced_motion(), func() -> void:
		get_tree().change_scene_to_file(GAME_SCENE))


## Confirm-before-spending + message popup (mirrors game board).
func _build_confirm_popup() -> void:
	_confirm_popup = UiKitScript.make_popup(Vector2(820.0, 700.0))
	add_child(_confirm_popup["root"])
	var box: VBoxContainer = _confirm_popup["box"]
	box.add_theme_constant_override("separation", 22)
	var title_row := HBoxContainer.new()
	title_row.add_theme_constant_override("separation", 12)
	box.add_child(title_row)
	var spacer := Control.new()
	spacer.custom_minimum_size = Vector2(92.0, 1.0)
	title_row.add_child(spacer)
	_confirm_title = UiKitScript.make_label("", 58)
	_confirm_title.custom_minimum_size.x = 0.0
	_confirm_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_row.add_child(_confirm_title)
	title_row.add_child(UiKitScript.make_close_x(func() -> void:
		_confirm_action = Callable()
		UiKitScript.hide_popup(_confirm_popup)))
	_confirm_body = UiKitScript.make_label("", 42,
			Color(0.16, 0.24, 0.40))
	_confirm_body.custom_minimum_size.x = 600.0
	_confirm_body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_confirm_body.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	box.add_child(_confirm_body)
	_confirm_ok = UiKitScript.make_3d_button(
			"Confirm", "play", 52, 128.0, ICON_CHECK, true)
	_confirm_ok.pressed.connect(func() -> void:
		UiKitScript.hide_popup(_confirm_popup)
		var action: Callable = _confirm_action
		_confirm_action = Callable()
		if action.is_valid():
			action.call())
	box.add_child(_confirm_ok)
	var cancel := UiKitScript.make_3d_button(
			"Cancel", "grey", 48, 110.0)
	cancel.pressed.connect(func() -> void:
		_confirm_action = Callable()
		UiKitScript.hide_popup(_confirm_popup))
	box.add_child(cancel)


func _show_message(title: String, body: String) -> void:
	_confirm_title.text = title
	_confirm_body.text = body
	var ok_label := _confirm_ok.get_node_or_null(
			"CenterContainer/HBoxContainer/CenteredLabel") as Label
	if ok_label != null:
		ok_label.text = "OK"
	_confirm_action = Callable()
	_show_popup(_confirm_popup)


func _set_confirm_ok(text: String) -> void:
	var ok_label := _confirm_ok.get_node_or_null(
			"CenterContainer/HBoxContainer/CenteredLabel") as Label
	if ok_label != null:
		ok_label.text = text


func _confirm_spend(booster: String, action: Callable) -> void:
	var economy: RefCounted = ProgressStoreScript.economy()
	var label: String = EconomyScript.booster_label(booster)
	if not economy.can_acquire(booster):
		_show_message("Not enough coins",
				"%s costs %d coins. You have %d coins.\nWin levels to earn more coins." % [
						label, economy.price(booster),
						economy.coins])
		return
	_confirm_title.text = label
	var spend_text: String = ""
	if economy.count(booster) > 0:
		spend_text = "Use 1 from your inventory? (%d left after)" \
				% (economy.count(booster) - 1)
	else:
		spend_text = "Buy for %d coins? (balance %d coins)" % [
				economy.price(booster), economy.coins]
	_confirm_body.text = "%s\n%s" % [
			EconomyScript.booster_description(booster), spend_text]
	_set_confirm_ok("Use it")
	_confirm_action = func() -> void:
		var result: Dictionary = economy.acquire(booster)
		ProgressStoreScript.notify_economy_changed()
		if bool(result["ok"]):
			action.call()
		_refresh_wallet()
	_show_popup(_confirm_popup)


func _go_to_scene(scene_path: String) -> void:
	if _transitioning:
		return
	_transitioning = true
	UiKitScript.fade_out_then(_fade, _reduced_motion(), func() -> void:
		get_tree().change_scene_to_file(scene_path))


## Full settings (task 3.4): Sound / Gameplay / About
## sections, real switch rows, chunky volume sliders with %
## labels, condensed credits/privacy, Reset progress separated
## in red at the bottom. Every change persists immediately.
func _compact_switch_row(key: String, name: String,
		icon_text: String) -> PanelContainer:
	var panel := UiKitScript.make_switch_row(key, name,
			icon_text, _apply_setting)
	var style := panel.get_theme_stylebox("panel") as StyleBoxFlat
	style.content_margin_top = 8
	style.content_margin_bottom = 8
	style.content_margin_left = 26
	style.content_margin_right = 22
	for child in panel.get_child(0).get_children():
		if child is Button:
			(child as Button).custom_minimum_size = \
					Vector2(190.0, 84.0)
	return panel


func _compact_heading(text: String) -> PanelContainer:
	var panel := UiKitScript.make_section_heading(text)
	var style := panel.get_theme_stylebox("panel") as StyleBoxFlat
	style.content_margin_top = 5
	style.content_margin_bottom = 7
	return panel


func _build_settings_popup() -> void:
	_settings_popup = UiKitScript.make_popup(Vector2(880.0, 1520.0))
	add_child(_settings_popup["root"])
	var box: VBoxContainer = _settings_popup["box"]
	box.add_theme_constant_override("separation", 12)
	box.add_child(UiKitScript.make_title_row("Settings",
			func() -> void:
				UiKitScript.hide_popup(_settings_popup), 64))
	box.add_child(_compact_heading("Sound"))
	box.add_child(_compact_switch_row("music_on", "Music", "♪"))
	box.add_child(_compact_switch_row("sfx_on", "SFX", "♫"))
	box.add_child(_make_volume_row("Music volume",
			"music_volume_db"))
	box.add_child(_make_volume_row("SFX volume",
			"sfx_volume_db"))
	box.add_child(_compact_heading("Gameplay"))
	box.add_child(_compact_switch_row("vibration_on",
			"Vibration", "♥"))
	box.add_child(_compact_switch_row("reduced_motion",
			"Reduced motion", "★"))
	box.add_child(_compact_heading("About"))
	var credits := UiKitScript.make_label(
			"Original art, music & code for Bubble Sky. "
			+ "Fonts Fredoka + Nunito (SIL OFL).",
			31, Color(0.16, 0.24, 0.40),
			HORIZONTAL_ALIGNMENT_LEFT)
	credits.custom_minimum_size.x = 780.0
	box.add_child(credits)
	var privacy := UiKitScript.make_label(
			"Progress saves only on this device. Ads, "
			+ "analytics & crash reports are opt-in "
			+ "(policy v%d)." % ConsentLogicScript.POLICY_VERSION,
			31, Color(0.16, 0.24, 0.40),
			HORIZONTAL_ALIGNMENT_LEFT)
	privacy.custom_minimum_size.x = 780.0
	box.add_child(privacy)
	var privacy_row := HBoxContainer.new()
	privacy_row.add_theme_constant_override("separation", 20)
	box.add_child(privacy_row)
	var consent_button := UiKitScript.make_3d_button(
			"Privacy & consent", "blue", 42, 104.0)
	consent_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	consent_button.size_flags_stretch_ratio = 1.35
	consent_button.pressed.connect(func() -> void:
		UiKitScript.hide_popup(_settings_popup)
		_open_consent_popup())
	privacy_row.add_child(consent_button)
	var policy_button := UiKitScript.make_quiet_button(
			"View policy", 40, 104.0, null, false,
			Color(0.88, 0.93, 1.0))
	policy_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	policy_button.pressed.connect(func() -> void:
		_show_popup(_privacy_popup))
	privacy_row.add_child(policy_button)
	var update_row := HBoxContainer.new()
	update_row.add_theme_constant_override("separation", 20)
	box.add_child(update_row)
	var update_button := UiKitScript.make_quiet_button(
			"Check for updates", 40, 96.0, null, false,
			Color(0.90, 0.97, 0.90))
	update_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	update_button.pressed.connect(func() -> void:
		_update_status_label.text = "Checking for updates..."
		_update_service.check_for_updates(
				ProgressStoreScript.APP_VERSION, true))
	update_row.add_child(update_button)
	var version_label := _plain_label(
			"Bubble Sky v%s" % ProgressStoreScript.APP_VERSION,
			32, Color(0.78, 0.90, 1.0))
	version_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	update_row.add_child(version_label)
	_update_status_label = _plain_label(
			"Updates come from GitHub Releases.", 30,
			Color(0.78, 0.90, 1.0))
	box.add_child(_update_status_label)
	box.add_child(_flex_spacer(1.0))
	# Danger zone: separated, red, existing confirm flow.
	var reset := UiKitScript.make_3d_button(
			"Reset progress", "red", 46, 110.0, ICON_BOMB, true)
	reset.pressed.connect(func() -> void:
		_confirm_title.text = "Reset progress?"
		_confirm_body.text = "Stars, coins, boosters and lives " \
				+ "go back to a fresh start.\n" \
				+ "Settings are kept. This cannot be undone."
		_set_confirm_ok("Reset")
		_confirm_action = func() -> void:
			ProgressStoreScript.reset_progress()
			_refresh_wallet()
			_show_message("Done",
					"Progress reset. Fresh sky, fresh start!")
		_show_popup(_confirm_popup))
	box.add_child(reset)


## Round slider knob texture (big thumb, white with blue rim).
func _make_knob_texture() -> ImageTexture:
	var size_px: int = 72
	var image := Image.create(size_px, size_px, false,
			Image.FORMAT_RGBA8)
	var centre: float = size_px * 0.5
	for y in range(size_px):
		for x in range(size_px):
			var dist: float = Vector2(x - centre, y - centre).length()
			if dist <= centre - 2.0:
				image.set_pixel(x, y, Color.WHITE
						if dist < centre - 9.0
						else Color(0.08, 0.45, 0.85))
	return ImageTexture.create_from_image(image)


func _make_volume_row(label_text: String, key: String) -> PanelContainer:
	var panel := PanelContainer.new()
	var style := UiKitScript.card_style(
			Color(1.0, 1.0, 1.0, 0.92), 32)
	style.content_margin_left = 26
	style.content_margin_right = 22
	style.content_margin_top = 8
	style.content_margin_bottom = 8
	panel.add_theme_stylebox_override("panel", style)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 18)
	panel.add_child(row)
	var label := _plain_label(label_text, 38, UiKitScript.INK,
			HORIZONTAL_ALIGNMENT_LEFT)
	label.custom_minimum_size.x = 252.0
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(label)
	var slider := HSlider.new()
	slider.min_value = -30.0
	slider.max_value = 0.0
	slider.step = 1.0
	slider.value = ProgressStoreScript.get_volume(key)
	slider.custom_minimum_size = Vector2(300.0, 72.0)
	slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	slider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var track := StyleBoxFlat.new()
	track.bg_color = Color(0.82, 0.90, 0.98)
	track.corner_radius_top_left = 18
	track.corner_radius_top_right = 18
	track.corner_radius_bottom_right = 18
	track.corner_radius_bottom_left = 18
	track.content_margin_top = 17
	track.content_margin_bottom = 17
	var filled := track.duplicate() as StyleBoxFlat
	filled.bg_color = Color(0.25, 0.78, 0.28)
	slider.add_theme_stylebox_override("slider", track)
	slider.add_theme_stylebox_override("grabber_area", filled)
	slider.add_theme_stylebox_override(
			"grabber_area_highlight", filled)
	var knob := _make_knob_texture()
	slider.add_theme_icon_override("grabber", knob)
	slider.add_theme_icon_override("grabber_highlight", knob)
	var percent := _plain_label("", 40, UiKitScript.INK,
			HORIZONTAL_ALIGNMENT_RIGHT)
	percent.custom_minimum_size.x = 104.0
	percent.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	var refresh_percent := func(value: float) -> void:
		percent.text = "%d%%" % int(round(
				(value + 30.0) / 30.0 * 100.0))
	refresh_percent.call(slider.value)
	slider.value_changed.connect(func(value: float) -> void:
		refresh_percent.call(value)
		ProgressStoreScript.set_volume(key, value)
		if _audio != null:
			if key == "music_volume_db":
				_audio.set_music_volume_db(value)
			else:
				_audio.set_sfx_volume_db(value)
				_audio.play_click())
	row.add_child(UiKitScript.themed(slider))
	row.add_child(percent)
	return panel


## Shop (3.4 + 5.1): boosters with earned coins; coin packs /
## remove ads via BillingService (small TEST MODE badge while
## billing.test_mode is on, "Coming soon" when unavailable);
## rewarded-coins offer only when an ad is available. Close
## stays fixed below the invisible-scrollbar scroll area.
func _build_shop_popup() -> void:
	_shop_popup = UiKitScript.make_popup(Vector2(880.0, 1640.0))
	add_child(_shop_popup["root"])
	var box: VBoxContainer = _shop_popup["box"]
	box.add_theme_constant_override("separation", 20)
	box.add_child(UiKitScript.make_title_row("Shop",
			func() -> void:
				UiKitScript.hide_popup(_shop_popup), 64))
	var balance_row := HBoxContainer.new()
	balance_row.alignment = BoxContainer.ALIGNMENT_CENTER
	balance_row.add_theme_constant_override("separation", 20)
	box.add_child(balance_row)
	var balance_pill := PanelContainer.new()
	var pill_style := UiKitScript.card_style(
			Color(1.0, 0.94, 0.78), 44)
	pill_style.border_color = Color(0.94, 0.72, 0.25)
	pill_style.border_width_bottom = 8
	pill_style.content_margin_left = 24
	pill_style.content_margin_right = 30
	pill_style.content_margin_top = 8
	pill_style.content_margin_bottom = 12
	balance_pill.add_theme_stylebox_override("panel", pill_style)
	balance_row.add_child(balance_pill)
	var pill_row := HBoxContainer.new()
	pill_row.add_theme_constant_override("separation", 14)
	balance_pill.add_child(pill_row)
	pill_row.add_child(_icon_rect(ICON_COIN, 64.0))
	_shop_balance_label = _plain_label("", 48,
			Color(0.55, 0.36, 0.04))
	_shop_balance_label.vertical_alignment = \
			VERTICAL_ALIGNMENT_CENTER
	pill_row.add_child(_shop_balance_label)
	_shop_test_badge = PanelContainer.new()
	var badge_style := UiKitScript.chunky_style("red", false, 26)
	badge_style.content_margin_left = 20
	badge_style.content_margin_right = 20
	badge_style.content_margin_top = 6
	badge_style.content_margin_bottom = 14
	_shop_test_badge.add_theme_stylebox_override("panel",
			badge_style)
	_shop_test_badge.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_shop_test_badge.add_child(_outlined(_plain_label(
			"TEST MODE", 30, Color.WHITE), 5))
	balance_row.add_child(_shop_test_badge)
	var scroll := UiKitScript.make_scroll(900.0)
	box.add_child(scroll)
	_shop_rows = VBoxContainer.new()
	_shop_rows.add_theme_constant_override("separation", 20)
	_shop_rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(_shop_rows)
	var hint_row := HBoxContainer.new()
	hint_row.alignment = BoxContainer.ALIGNMENT_CENTER
	hint_row.add_theme_constant_override("separation", 10)
	box.add_child(hint_row)
	var chevron := _icon_rect(ICON_CHEVRON, 40.0)
	chevron.pivot_offset = Vector2(20.0, 20.0)
	chevron.rotation = PI * 0.5
	hint_row.add_child(chevron)
	hint_row.add_child(_plain_label(
			"Scroll for coin packs & more", 30,
			Color(0.78, 0.90, 1.0)))
	var close := UiKitScript.make_3d_button(
			"Close", "grey", 50, 116.0)
	close.custom_minimum_size.x = 460.0
	close.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	close.pressed.connect(func() -> void:
		UiKitScript.hide_popup(_shop_popup))
	box.add_child(close)


func _shop_card() -> PanelContainer:
	var card := PanelContainer.new()
	var style := UiKitScript.card_style(Color.WHITE, 36)
	style.content_margin_left = 28
	style.content_margin_right = 28
	style.content_margin_top = 20
	style.content_margin_bottom = 22
	card.add_theme_stylebox_override("panel", style)
	return card


func _refresh_shop() -> void:
	var economy: RefCounted = ProgressStoreScript.economy()
	var billing: RefCounted = ProgressStoreScript.billing_service()
	var ads: RefCounted = ProgressStoreScript.ads_service()
	_shop_balance_label.text = "%d coins" % economy.coins
	_shop_test_badge.visible = billing.is_fake_backend() \
			or ads.is_fake_backend()
	for child in _shop_rows.get_children():
		child.queue_free()
	# Rewarded coins (5.1): hidden unless an ad is available.
	if AdsLogicScript.rewarded_offer_visible(
			ads.is_rewarded_available(),
			AdsLogicScript.PLACEMENT_COINS, false,
			ProgressStoreScript.config()):
		var coins_ad := UiKitScript.make_3d_button(
				"Watch ad  +%d coins" % AdsLogicScript.\
				reward_amount(ProgressStoreScript.config(),
						AdsLogicScript.PLACEMENT_COINS),
				"purple", 50, 128.0, ICON_COIN, true)
		coins_ad.pressed.connect(_on_coins_ad_pressed)
		_shop_rows.add_child(coins_ad)
	_shop_rows.add_child(UiKitScript.make_section_heading(
			"Boosters — buy with coins"))
	for booster in EconomyScript.BOOSTERS:
		_shop_rows.add_child(_make_booster_shop_row(booster))
	_shop_rows.add_child(UiKitScript.make_section_heading(
			"Coin packs"))
	for pack in ShopLogicScript.COIN_PACKS:
		_shop_rows.add_child(_make_pack_shop_row(pack))
	_shop_rows.add_child(UiKitScript.make_section_heading(
			"Remove ads"))
	_shop_rows.add_child(_make_remove_ads_row())
	var restore := UiKitScript.make_quiet_button(
			"Restore purchases", 42, 108.0, null, false,
			Color(0.88, 0.93, 1.0))
	restore.disabled = not (billing.has_plugin() \
			or billing.is_test_mode())
	restore.pressed.connect(_on_restore_pressed)
	_shop_rows.add_child(restore)
	UiKitScript.wire_button_press(_shop_rows, _reduced_motion(),
			func(_button: Button) -> void:
				if _audio != null:
					_audio.play_click())


func _make_pack_shop_row(pack: Dictionary) -> PanelContainer:
	var billing: RefCounted = ProgressStoreScript.billing_service()
	var pack_id: String = str(pack["id"])
	var available: bool = billing.is_available(pack_id)
	var card := _shop_card()
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 20)
	card.add_child(row)
	row.add_child(_icon_rect(ICON_COIN, 96.0))
	var texts := VBoxContainer.new()
	texts.add_theme_constant_override("separation", 0)
	texts.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	texts.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_child(texts)
	texts.add_child(_plain_label(
			ShopLogicScript.coin_pack_label(pack), 48,
			UiKitScript.INK, HORIZONTAL_ALIGNMENT_LEFT))
	texts.add_child(_plain_label("Coin pack", 30,
			Color(0.78, 0.90, 1.0), HORIZONTAL_ALIGNMENT_LEFT))
	var buy := UiKitScript.make_3d_button(
			str(pack["price_label"]) if available
			else "Coming soon",
			"gold" if available else "grey", 44, 108.0)
	buy.custom_minimum_size.x = 252.0
	buy.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	buy.disabled = not available
	if available:
		buy.pressed.connect(func() -> void:
			_confirm_purchase(pack_id,
					ShopLogicScript.coin_pack_label(pack)))
	row.add_child(buy)
	return card


func _make_remove_ads_row() -> PanelContainer:
	var billing: RefCounted = ProgressStoreScript.billing_service()
	var owned: bool = ProgressStoreScript.remove_ads
	var available: bool = billing.is_available("remove_ads") \
			and not owned
	var card := _shop_card()
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 20)
	card.add_child(row)
	row.add_child(_icon_rect(ICON_LIFEBUOY, 96.0))
	var texts := VBoxContainer.new()
	texts.add_theme_constant_override("separation", 0)
	texts.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	texts.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_child(texts)
	texts.add_child(_plain_label("Remove ads", 46,
			UiKitScript.INK, HORIZONTAL_ALIGNMENT_LEFT))
	var sub := UiKitScript.make_label(
			"No forced ads. Rewarded offers stay "
			+ "your choice.", 30, Color(0.78, 0.90, 1.0),
			HORIZONTAL_ALIGNMENT_LEFT)
	sub.custom_minimum_size.x = 0.0
	texts.add_child(sub)
	var buy := UiKitScript.make_3d_button(
			"Owned" if owned else
			(str(ShopLogicScript.REMOVE_ADS["price_label"])
			if available else "Coming soon"),
			"play" if owned else
			("gold" if available else "grey"),
			44, 108.0, ICON_CHECK if owned else null, owned)
	buy.custom_minimum_size.x = 252.0
	buy.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	buy.disabled = not available
	if available:
		buy.pressed.connect(func() -> void:
			_confirm_purchase("remove_ads", "Remove ads"))
	row.add_child(buy)
	return card


## Rewarded coins (5.1): grant ONLY on earned.
func _on_coins_ad_pressed() -> void:
	var ads: RefCounted = ProgressStoreScript.ads_service()
	ProgressStoreScript.analytics_service().ad_event(
			"ad_shown", AdsLogicScript.PLACEMENT_COINS,
			{"ad_type": "rewarded",
			"test_mode": ads.is_fake_backend()})
	ads.show_rewarded(AdsLogicScript.PLACEMENT_COINS,
			func(result: Dictionary) -> void:
				if bool(result.get("earned", false)):
					var amount: int = AdsLogicScript.\
							reward_amount(
							ProgressStoreScript.config(),
							AdsLogicScript.PLACEMENT_COINS)
					ProgressStoreScript.economy()\
							.grant_coins(amount)
					ProgressStoreScript.record_rewarded_earned()
					ProgressStoreScript.notify_economy_changed()
					_refresh_wallet()
					_refresh_shop()
					_show_message("+%d coins!" % amount,
							"Balance %d coins" % ProgressStoreScript\
									.economy().coins)
				else:
					_show_message("No reward",
							"The ad did not finish, so no coins "
							+ "were added."))


## Real-money buy (5.1): explicit confirm first; in test mode
## the confirm says clearly that no money moves. Grant only on
## a successful billing callback.
func _confirm_purchase(product_key: String, label: String) -> void:
	var billing: RefCounted = ProgressStoreScript.billing_service()
	_confirm_title.text = label
	_confirm_body.text = "TEST MODE: simulated purchase, " \
			+ "no money will be charged." \
			if billing.is_fake_backend() else \
			"Continue to Google Play to complete this purchase?"
	_set_confirm_ok("Buy (Test)"
			if billing.is_fake_backend() else "Buy")
	_confirm_action = func() -> void:
		ProgressStoreScript.analytics_service()\
				.purchase_event("purchase_started",
				product_key, billing.is_fake_backend())
		billing.purchase(product_key,
				func(result: Dictionary) -> void:
					if bool(result.get("ok", false)):
						ProgressStoreScript.analytics_service()\
								.purchase_event(
								"purchase_completed",
								product_key,
								billing.is_fake_backend())
						ProgressStoreScript.\
								apply_purchase_result(result)
						_refresh_wallet()
						_refresh_shop()
						_show_message("Thank you!",
								"Remove ads is active. Rewarded "
								+ "offers stay your choice." \
								if bool(result.get("remove_ads",
										false)) else
								"+%d coins — balance %d coins" % [
								int(result.get("coins", 0)),
								ProgressStoreScript.economy().coins])
					else:
						ProgressStoreScript.analytics_service()\
								.purchase_event(
								"purchase_failed", product_key,
								billing.is_fake_backend(),
								str(result.get("reason", "")))
						_show_message("Purchase not completed",
								"Nothing was charged and nothing "
								+ "was granted. (%s)" % str(
										result.get("reason", ""))))
	_show_popup(_confirm_popup)


func _on_restore_pressed() -> void:
	var billing: RefCounted = ProgressStoreScript.billing_service()
	billing.restore_purchases(func(result: Dictionary) -> void:
		if bool(result.get("ok", false)):
			var ent: Dictionary = result.get("entitlements", {})
			if bool(ent.get("remove_ads", false)):
				ProgressStoreScript.set_remove_ads(true)
			_refresh_shop()
			_show_message("Restore complete",
					"Remove ads restored ✓" \
					if ProgressStoreScript.remove_ads else
					"No purchases found for this account.")
		else:
			_show_message("Restore unavailable",
					"Could not restore right now. (%s)" % str(
							result.get("reason", ""))))


## Booster icon card: icon, name, owned badge, readable
## description, Buy x1 / Buy x3 chunky buttons with coin icon
## + price, x3 saving, balance-after / shortfall line.
## Unaffordable buttons are disabled (grey).
func _make_booster_shop_row(booster: String) -> PanelContainer:
	var economy: RefCounted = ProgressStoreScript.economy()
	var card := _shop_card()
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 14)
	card.add_child(box)
	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 20)
	box.add_child(header)
	header.add_child(_icon_rect(_booster_icon(booster), 108.0))
	var texts := VBoxContainer.new()
	texts.add_theme_constant_override("separation", 2)
	texts.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	texts.alignment = BoxContainer.ALIGNMENT_CENTER
	header.add_child(texts)
	texts.add_child(_plain_label(
			EconomyScript.booster_label(booster), 48,
			UiKitScript.INK, HORIZONTAL_ALIGNMENT_LEFT))
	var description := UiKitScript.make_label(
			EconomyScript.booster_description(booster), 33,
			Color(0.20, 0.30, 0.46), HORIZONTAL_ALIGNMENT_LEFT)
	description.custom_minimum_size.x = 400.0
	texts.add_child(description)
	var owned_badge := PanelContainer.new()
	var owned_style := UiKitScript.card_style(
			Color(0.86, 0.93, 1.0), 26)
	owned_style.content_margin_left = 18
	owned_style.content_margin_right = 18
	owned_style.content_margin_top = 8
	owned_style.content_margin_bottom = 10
	owned_badge.add_theme_stylebox_override("panel", owned_style)
	owned_badge.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	owned_badge.add_child(_plain_label(
			"Owned ×%d" % economy.count(booster), 32,
			Color(0.08, 0.32, 0.62)))
	header.add_child(owned_badge)
	var buttons := HBoxContainer.new()
	buttons.add_theme_constant_override("separation", 18)
	box.add_child(buttons)
	var price_one: int = ShopLogicScript.booster_pack_price(
			economy.price(booster), 1)
	var price_bundle: int = ShopLogicScript.booster_pack_price(
			economy.price(booster), ShopLogicScript.BUNDLE_COUNT)
	for count in [1, ShopLogicScript.BUNDLE_COUNT]:
		var price: int = ShopLogicScript.booster_pack_price(
				economy.price(booster), count)
		var button := UiKitScript.make_3d_button(
				"Buy ×%d · %d" % [count, price],
				"play" if count == 1 else "gold",
				44, 112.0, ICON_COIN, true)
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.disabled = economy.coins < price
		var buy_count: int = count
		button.pressed.connect(func() -> void:
			_buy_booster(booster, buy_count))
		buttons.add_child(button)
	var saving: int = price_one * ShopLogicScript.BUNDLE_COUNT \
			- price_bundle
	var after_text: String
	if economy.coins >= price_bundle:
		after_text = "×3 saves %d coins · balance after: " \
				% saving \
				+ "×1 → %d, ×3 → %d" % [
				economy.coins - price_one,
				economy.coins - price_bundle]
	elif economy.coins >= price_one:
		after_text = "×3 saves %d coins · need %d more " \
				% [saving, price_bundle - economy.coins] \
				+ "for ×3 · balance after ×1: %d" \
				% (economy.coins - price_one)
	else:
		after_text = "Need %d more coins for ×1" \
				% (price_one - economy.coins)
	var after_label := _plain_label(after_text, 30,
			Color(0.78, 0.90, 1.0))
	box.add_child(after_label)
	return card


func _buy_booster(booster: String, count: int) -> void:
	var economy: RefCounted = ProgressStoreScript.economy()
	var result: Dictionary = \
			ShopLogicScript.buy_boosters_with_coins(
					economy, booster, count)
	if bool(result["ok"]):
		ProgressStoreScript.notify_economy_changed()
		_refresh_wallet()
		_refresh_shop()
	else:
		_show_message("Not enough coins",
				"That costs %d coins. You have %d coins.\n" \
				% [int(result["cost"]), economy.coins]
				+ "Win levels to earn more coins.")


## Consent (task 5.2): first-launch + Settings re-open.
## Three separate opt-ins; Accept all / Decline all / save
## toggles. Decline = non-personalized ads, no analytics,
## crash log stays local; game fully playable either way.
## Close X = Decline all (same choice, no silent opt-in).
func _open_consent_popup() -> void:
	_consent_draft = ProgressStoreScript.consent.duplicate()
	_refresh_consent_toggles()
	_show_popup(_consent_popup)


func _refresh_consent_toggles() -> void:
	var labels: Dictionary = {
		"personalized_ads": "Personalized ads",
		"analytics": "Analytics",
		"crash_reports": "Crash reports",
	}
	for key in _consent_toggles.keys():
		var button: Button = _consent_toggles[key]
		var on: bool = bool(_consent_draft.get(key, false))
		button.text = UiLogicScript.toggle_label(
				str(labels[key]), on)
		var skin: String = "play" if on else "grey"
		button.add_theme_stylebox_override("normal",
				UiKitScript.chunky_style(skin, false))
		button.add_theme_stylebox_override("hover",
				UiKitScript.chunky_style(skin, false))
		button.add_theme_stylebox_override("pressed",
				UiKitScript.chunky_style(skin, true))
		button.add_theme_stylebox_override("focus",
				UiKitScript.chunky_style(skin, false))


func _apply_consent(choices: Dictionary) -> void:
	ProgressStoreScript.set_consent(choices)
	UiKitScript.hide_popup(_consent_popup)


func _build_consent_popup() -> void:
	_consent_popup = UiKitScript.make_popup(
			Vector2(900.0, 1700.0))
	add_child(_consent_popup["root"])
	var box: VBoxContainer = _consent_popup["box"]
	box.add_theme_constant_override("separation", 18)
	box.add_child(UiKitScript.make_title_row(
			"Your privacy choices", func() -> void:
				_apply_consent(ConsentLogicScript.decline_all(
						ProgressStoreScript.now_unix())), 56))
	var intro := UiKitScript.make_label(
			"Bubble Sky plays fully offline and saves progress "
			+ "only on this device. These optional features "
			+ "are OFF unless you turn them on. Declining "
			+ "keeps the full game playable.",
			35, Color(0.16, 0.24, 0.40),
			HORIZONTAL_ALIGNMENT_LEFT)
	intro.custom_minimum_size.x = 780.0
	box.add_child(intro)
	var rows: Array = [
		["personalized_ads",
			"Ads matched to your interests. Off = "
			+ "non-personalized ads only."],
		["analytics",
			"Anonymous gameplay events (levels, boosters). "
			+ "No name, email or device id."],
		["crash_reports",
			"Send crash diagnostics to help fix bugs. "
			+ "Off = log stays on this device."],
	]
	for row in rows:
		var key: String = row[0]
		var toggle := UiKitScript.make_3d_button("", "grey",
				44, 108.0)
		toggle.pressed.connect(func() -> void:
			_consent_draft[key] = not bool(
					_consent_draft.get(key, false))
			_refresh_consent_toggles())
		_consent_toggles[key] = toggle
		box.add_child(toggle)
		var note := UiKitScript.make_label(
				str(row[1]), 32, Color(0.78, 0.90, 1.0),
				HORIZONTAL_ALIGNMENT_LEFT)
		note.custom_minimum_size.x = 780.0
		box.add_child(note)
	var policy := UiKitScript.make_quiet_button(
			"Read the privacy policy", 40, 100.0, null, false,
			Color(0.88, 0.93, 1.0))
	policy.pressed.connect(func() -> void:
		_show_popup(_privacy_popup))
	box.add_child(policy)
	box.add_child(_flex_spacer(1.0))
	var accept := UiKitScript.make_3d_button(
			"Accept all", "play", 48, 118.0, ICON_CHECK, true)
	accept.pressed.connect(func() -> void:
		_apply_consent(ConsentLogicScript.accept_all(
				ProgressStoreScript.now_unix())))
	box.add_child(accept)
	var save := UiKitScript.make_3d_button(
			"Save my choices", "blue", 48, 118.0)
	save.pressed.connect(func() -> void:
		_apply_consent(ConsentLogicScript.make_choice(
				bool(_consent_draft.get(
						"personalized_ads", false)),
				bool(_consent_draft.get("analytics", false)),
				bool(_consent_draft.get(
						"crash_reports", false)),
				ProgressStoreScript.now_unix())))
	box.add_child(save)
	var decline := UiKitScript.make_3d_button(
			"Decline all", "grey", 48, 118.0)
	decline.pressed.connect(func() -> void:
		_apply_consent(ConsentLogicScript.decline_all(
				ProgressStoreScript.now_unix())))
	box.add_child(decline)


## In-app privacy policy viewer (task 5.2): scrollable,
## offline, same text as docs/PRIVACY_POLICY.md.
func _build_privacy_popup() -> void:
	_privacy_popup = UiKitScript.make_popup(
			Vector2(920.0, 1680.0))
	add_child(_privacy_popup["root"])
	var box: VBoxContainer = _privacy_popup["box"]
	box.add_theme_constant_override("separation", 20)
	box.add_child(UiKitScript.make_title_row("Privacy policy",
			func() -> void:
				UiKitScript.hide_popup(_privacy_popup), 58))
	var scroll := UiKitScript.make_scroll(900.0)
	box.add_child(scroll)
	var text := UiKitScript.make_label(
			PrivacyPolicyTextScript.TEXT, 32,
			Color(0.16, 0.24, 0.40), HORIZONTAL_ALIGNMENT_LEFT)
	text.custom_minimum_size.x = 0.0
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(text)
	var close := UiKitScript.make_3d_button(
			"Close", "blue", 48, 116.0)
	close.custom_minimum_size.x = 460.0
	close.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	close.pressed.connect(func() -> void:
		UiKitScript.hide_popup(_privacy_popup))
	box.add_child(close)


## GitHub updater UI (owner add-on): popup on newer release,
## download with progress, then Android installer.
func _build_update_popup() -> void:
	_update_popup = UiKitScript.make_popup(Vector2(880.0, 940.0))
	add_child(_update_popup["root"])
	var box: VBoxContainer = _update_popup["box"]
	box.add_theme_constant_override("separation", 22)
	var title_row := HBoxContainer.new()
	title_row.add_theme_constant_override("separation", 12)
	box.add_child(title_row)
	var spacer := Control.new()
	spacer.custom_minimum_size = Vector2(92.0, 1.0)
	title_row.add_child(spacer)
	_update_title = UiKitScript.make_label("Update available", 54)
	_update_title.custom_minimum_size.x = 0.0
	_update_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_row.add_child(_update_title)
	title_row.add_child(UiKitScript.make_close_x(func() -> void:
		UiKitScript.hide_popup(_update_popup)))
	_update_body = UiKitScript.make_label("", 36,
			Color(0.16, 0.24, 0.40), HORIZONTAL_ALIGNMENT_LEFT)
	_update_body.custom_minimum_size.x = 680.0
	_update_body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	box.add_child(_update_body)
	_update_progress = ProgressBar.new()
	_update_progress.min_value = 0.0
	_update_progress.max_value = 100.0
	_update_progress.value = 0.0
	_update_progress.custom_minimum_size = Vector2(760.0, 64.0)
	_update_progress.visible = false
	var progress_bg := StyleBoxFlat.new()
	progress_bg.bg_color = Color(0.82, 0.90, 0.98)
	progress_bg.corner_radius_top_left = 32
	progress_bg.corner_radius_top_right = 32
	progress_bg.corner_radius_bottom_right = 32
	progress_bg.corner_radius_bottom_left = 32
	var progress_fill := progress_bg.duplicate() as StyleBoxFlat
	progress_fill.bg_color = Color(0.25, 0.78, 0.28)
	_update_progress.add_theme_stylebox_override(
			"background", progress_bg)
	_update_progress.add_theme_stylebox_override(
			"fill", progress_fill)
	box.add_child(UiKitScript.themed(_update_progress))
	_update_action = UiKitScript.make_3d_button(
			"Download & install", "play", 46, 122.0,
			ICON_CHEVRON, true)
	_update_action.pressed.connect(func() -> void:
		_update_action.disabled = true
		_update_progress.visible = true
		_update_progress.value = 0.0
		_update_body.text = "Downloading update..."
		_update_service.download_apk(
				String(_update_info.get("apk_url", "")),
				String(_update_info.get("apk_name", "Bubble-Sky.apk"))))
	box.add_child(_update_action)
	var later := UiKitScript.make_3d_button(
			"Later", "grey", 46, 110.0)
	later.custom_minimum_size.x = 440.0
	later.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	later.pressed.connect(func() -> void:
		UiKitScript.hide_popup(_update_popup))
	box.add_child(later)


func _on_update_checked(info: Dictionary) -> void:
	match String(info.get("status", "")):
		"throttled":
			return
		"error":
			if _update_status_label != null:
				_update_status_label.text = String(
						info.get("message", "Update check failed."))
			return
	if bool(info.get("update_available", false)):
		_update_info = info
		_update_title.text = "Update available: v%s" % String(
				info.get("version", ""))
		var size_mb: float = float(info.get("apk_size", 0)) / 1048576.0
		_update_body.text = "You have v%s. Download %.1f MB from GitHub, then Android will ask you to confirm the install.\n\n%s" % [
				ProgressStoreScript.APP_VERSION, size_mb,
				String(info.get("notes", ""))]
		_update_action.disabled = false
		_update_progress.visible = false
		_show_popup(_update_popup)
	elif _update_status_label != null:
		_update_status_label.text = "You are on the latest version (v%s)." % ProgressStoreScript.APP_VERSION


func _on_update_downloaded(ok: bool, path: String,
		message: String) -> void:
	_update_action.disabled = false
	if not ok:
		_update_body.text = message
		return
	_update_body.text = _update_service.install_apk(path)
