class_name WorldMapScreen
extends Control
## World map (task 3.4, levels 1-100 in 4.3; v1.0.4 game-look
## pass): all 10 worlds from data/worlds.json in a scrollable
## list of glossy bubble nodes on a dotted trail. Worlds whose
## level files exist show playable nodes with real stars, goal
## tags and sequential locking; the rest are locked banners that
## open automatically as their level files ship (MapLogic.
## world_playable checks file existence, not a hard-coded flag).
## Opens scrolled to the next level to play. No bunting, no
## visible scrollbar; header title is centred independent of the
## Home button, wallet pills and a world-chip selector sit above
## the scroll area, and a fading scroll hint overlays the bottom.

const UiLogicScript := preload("res://scripts/core/ui_logic.gd")
const MapLogicScript := preload("res://scripts/core/map_logic.gd")
const ProgressStoreScript := preload(
		"res://scripts/game/progress_store.gd")
const UiKitScript := preload("res://scripts/ui/ui_kit.gd")
const LevelLoaderScript := preload(
		"res://scripts/core/level_loader.gd")
const EconomyScript := preload("res://scripts/core/economy.gd")
const BACKGROUND_TEXTURE: Texture2D = preload(
		"res://assets/art/map/map_bg.png")
const ShopLogicScript := preload(
		"res://scripts/core/shop_logic.gd")
# Direct-map icons: Google Material Symbols Rounded (filled),
# white SVG recoloured by modulate tint at each use site.
const GEAR_ICON: Texture2D = preload(
		"res://assets/art/ui/material/settings.svg")
const CART_ICON: Texture2D = preload(
		"res://assets/art/ui/material/shopping_cart.svg")
const HELP_ICON: Texture2D = preload(
		"res://assets/art/ui/material/help.svg")
const ADD_ICON: Texture2D = preload(
		"res://assets/art/ui/material/add.svg")
const LOCK_ICON: Texture2D = preload(
		"res://assets/art/ui/material/lock.svg")
const PLAY_ARROW_ICON: Texture2D = preload(
		"res://assets/art/ui/material/play_arrow.svg")
const SCROLL_ARROW_ICON: Texture2D = preload(
		"res://assets/art/ui/material/keyboard_arrow_down.svg")
const CLOUD_TEXTURE: Texture2D = preload(
		"res://assets/art/home/cloud.png")
const COIN_ICON: Texture2D = preload(
		"res://assets/art/home/icon_coin.png")
const HEART_ICON: Texture2D = preload(
		"res://assets/art/ui/material/favorite.svg")
const STAR_ICON: Texture2D = preload(
		"res://assets/art/ui/material/star.svg")
const CLOSE_ICON: Texture2D = preload(
		"res://assets/art/ui/material/close.svg")
const BOOSTER_ICONS: Dictionary = {
	"rainbow": preload("res://assets/art/home/icon_rainbow.png"),
	"bomb": preload("res://assets/art/home/icon_bomb.png"),
	"fireball": preload("res://assets/art/home/icon_flame.png"),
	"extra_5_shots": preload("res://assets/art/home/icon_shots.png"),
}
const BOOSTER_SKINS_MAP: Dictionary = {
	"rainbow": "pink", "bomb": "red",
	"fireball": "orange", "extra_5_shots": "teal",
}
const BUBBLE_TEXTURES: Array[Texture2D] = [
	preload("res://assets/art/bubbles/bubble_blue.png"),
	preload("res://assets/art/bubbles/bubble_green.png"),
	preload("res://assets/art/bubbles/bubble_orange.png"),
	preload("res://assets/art/bubbles/bubble_purple.png"),
	preload("res://assets/art/bubbles/bubble_red.png"),
	preload("res://assets/art/bubbles/bubble_yellow.png"),
]
const GAME_SCENE: String = "res://scenes/game/game.tscn"
## Node wrapper: PLAY marker space on top, bubble, stars on the
## bubble's bottom rim, goal tag pill below. Y_SCALE stretches
## MapLogic's 230 px spacing so wrappers never overlap.
const NODE_W: float = 260.0
const NODE_H: float = 284.0
const BUBBLE_D: float = 176.0
const BUBBLE_Y: float = 46.0
const Y_SCALE: float = 1.26
const NODE_SKINS: Array[String] = ["blue", "play", "orange",
		"purple", "red", "teal", "pink"]
const WORLD_SKINS: Array[String] = ["play", "pink", "blue",
		"teal", "orange", "purple", "red", "purple", "teal",
		"purple"]

static var _circle_styles: Dictionary = {}

var _audio: Node
var _fade: ColorRect
var _message_popup: Dictionary
var _message_title: Label
var _message_body: Label
var _transitioning: bool = false
var _scroll: ScrollContainer
var _scroll_hint: Control
var _world_sections: Array[Control] = []
var _chips_strip: ScrollContainer
var _current_chip_index: int = 0
var _loader: RefCounted = LevelLoaderScript.new()
# Deferred node population (task 5.3): the play-target world
# builds immediately, other worlds one per frame, so opening
# the 500-node map never blocks on all 500 buttons at once.
var _pending_paths: Array = [] # [path Control, level_ids]
var _coins_label: Label
var _lives_label: Label
var _lives_plus: Button
var _lives_full: Label
var _prelevel_popup: Dictionary
var _prelevel_title: Label
var _prelevel_number: Label
var _prelevel_goal: Label
var _prelevel_goal_icon: TextureRect
var _prelevel_stars: Array[TextureRect] = []
var _prelevel_tiles: Dictionary = {}
var _prelevel_badges: Dictionary = {}
var _prelevel_booster: String = ""
var _prelevel_level: int = 1
var _confirm_popup: Dictionary
var _confirm_title: Label
var _confirm_body: Label
var _confirm_action: Callable
# Custom map drag-scroll (v1.0.9): the path/banners/buttons
# cover the whole ScrollContainer and eat touch drags, so
# native drag-scroll never fired on the phone. We drive
# scroll_vertical ourselves from _input (before GUI), with a
# tap/drag threshold and inertia.
var _drag_active: bool = false
var _drag_scrolling: bool = false
var _drag_start: Vector2 = Vector2.ZERO
var _drag_last: Vector2 = Vector2.ZERO
var _drag_velocity: float = 0.0
var _drag_last_msec: int = 0
var _scroll_velocity: float = 0.0
var _suppress_open_until: int = 0
var _shop_popup: Dictionary
var _shop_body: Label
var _settings_popup: Dictionary
var _help_popup: Dictionary


func _ready() -> void:
	_audio = get_node_or_null("/root/AudioManager")
	ProgressStoreScript.ensure_loaded(_audio)
	if _audio != null:
		_audio.play_music()
	_build()
	_fade = UiKitScript.make_fade_overlay(true)
	add_child(_fade)
	# Position at the play target in ONE assignment while the
	# fade overlay is still opaque, then fade in. The old
	# deferred ensure-visible + second jump showed as a
	# two-step snap/jitter on open (owner report 2026-12-30).
	set_process(true)
	_position_at_play_target()


func _reduced_motion() -> bool:
	return ProgressStoreScript.get_setting("reduced_motion")


func _build() -> void:
	var background := TextureRect.new()
	background.texture = BACKGROUND_TEXTURE
	background.set_anchors_preset(Control.PRESET_FULL_RECT)
	background.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	background.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	add_child(background)

	var insets: Vector4 = UiKitScript.safe_insets(
			get_viewport_rect().size)
	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	# Clamp insets: a bogus safe-area report must never shrink
	# the scroll viewport to a strip (v1.0.4 map blank-below bug).
	margin.add_theme_constant_override("margin_left",
			int(clampf(insets.x, 24.0, 72.0)))
	margin.add_theme_constant_override("margin_right",
			int(clampf(insets.z, 24.0, 72.0)))
	margin.add_theme_constant_override("margin_top",
			int(clampf(insets.y, 44.0, 140.0)))
	margin.add_theme_constant_override("margin_bottom",
			int(clampf(insets.w, 24.0, 120.0)))
	add_child(margin)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 20)
	box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	margin.add_child(box)

	var spacer := Control.new()
	spacer.custom_minimum_size = Vector2(0.0, 150.0)
	spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(spacer)
	var existing_ids: Array = \
			LevelLoaderScript.new().existing_level_ids()
	var worlds: Array = MapLogicScript.load_worlds()

	_scroll = UiKitScript.make_scroll(600.0)
	# follow_focus would snap the map back whenever a child
	# grabs focus during/after a drag.
	_scroll.follow_focus = false
	# Custom drag-scroll in _input drives scroll_vertical;
	# IGNORE stops the container's own drag handling from
	# double-scrolling on the gaps it can reach. Children
	# (level nodes) still receive taps.
	_scroll.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(_scroll)
	var worlds_box := VBoxContainer.new()
	worlds_box.add_theme_constant_override("separation", 44)
	worlds_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_scroll.add_child(worlds_box)
	for world in worlds:
		var section := _make_world_section(world, existing_ids)
		_world_sections.append(section)
		worlds_box.add_child(section)

	_build_scroll_hint()
	_build_message_popup()
	_build_prelevel_popup()
	_build_shop_popup()
	_build_settings_popup()
	_build_help_popup()
	_build_top_bar()
	_build_side_buttons()
	_refresh_wallet()
	UiKitScript.wire_button_press(self, _reduced_motion(),
			func(_button: Button) -> void:
				if _audio != null:
					_audio.play_click())


## Reference-style top bar over the map: clean light pills,
## big icon overlapping the left edge, bold dark number,
## green round + with a small red dot; gear top-right.
## No Coins/Lives captions, number only, real data.
func _build_top_bar() -> void:
	var bar := HBoxContainer.new()
	bar.set_anchors_preset(Control.PRESET_TOP_WIDE)
	bar.offset_left = 28.0
	bar.offset_top = 44.0
	bar.offset_right = -28.0
	bar.offset_bottom = 168.0
	bar.add_theme_constant_override("separation", 22)
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bar)
	var coins := _wallet_pill(COIN_ICON, func() -> void:
			_open_shop())
	_coins_label = coins[1]
	bar.add_child(coins[0])
	var lives := _wallet_pill(HEART_ICON, func() -> void:
			_open_shop(), Color(0.92, 0.16, 0.24))
	_lives_label = lives[1]
	_lives_plus = lives[2]
	bar.add_child(lives[0])
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar.add_child(spacer)
	bar.add_child(_round_icon_button(GEAR_ICON,
			func() -> void: UiKitScript.show_popup(
					_settings_popup, _reduced_motion()),
			Color(0.23, 0.27, 0.35)))


func _wallet_pill(icon: Texture2D,
		on_plus: Callable,
		icon_tint: Color = Color.WHITE) -> Array:
	var holder := Control.new()
	holder.custom_minimum_size = Vector2(330.0, 124.0)
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var pill := Panel.new()
	pill.position = Vector2(44.0, 14.0)
	pill.size = Vector2(286.0, 96.0)
	var style := StyleBoxFlat.new()
	style.bg_color = Color(1.0, 0.99, 0.94, 0.97)
	style.corner_radius_top_left = 48
	style.corner_radius_top_right = 48
	style.corner_radius_bottom_right = 48
	style.corner_radius_bottom_left = 48
	style.border_width_left = 4
	style.border_width_top = 4
	style.border_width_right = 4
	style.border_width_bottom = 8
	style.border_color = Color(0.82, 0.78, 0.68)
	style.shadow_color = Color(0.05, 0.25, 0.20, 0.35)
	style.shadow_size = 10
	style.shadow_offset = Vector2(0, 6)
	for state in ["normal", "hover", "pressed", "focus"]:
		pill.add_theme_stylebox_override(state, style)
	holder.add_child(pill)
	var icon_rect := TextureRect.new()
	icon_rect.texture = icon
	icon_rect.set_anchors_preset(Control.PRESET_TOP_LEFT)
	icon_rect.offset_left = 0.0
	icon_rect.offset_top = 8.0
	icon_rect.offset_right = 108.0
	icon_rect.offset_bottom = 116.0
	icon_rect.custom_minimum_size = Vector2.ZERO
	icon_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon_rect.stretch_mode = \
			TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon_rect.modulate = icon_tint
	icon_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.add_child(icon_rect)
	var label := UiKitScript.make_label("0", 58,
			Color(0.16, 0.13, 0.10))
	label.autowrap_mode = TextServer.AUTOWRAP_OFF
	label.custom_minimum_size = Vector2.ZERO
	label.position = Vector2(112.0, 14.0)
	label.size = Vector2(122.0, 96.0)
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.add_child(label)
	var plus := Button.new()
	plus.text = ""
	plus.position = Vector2(240.0, 22.0)
	plus.size = Vector2(80.0, 80.0)
	plus.focus_mode = Control.FOCUS_NONE
	for state in ["normal", "hover", "pressed", "focus"]:
		var face := StyleBoxFlat.new()
		face.bg_color = Color(0.16, 0.72, 0.22) \
				if state != "pressed" \
				else Color(0.11, 0.56, 0.17)
		face.corner_radius_top_left = 40
		face.corner_radius_top_right = 40
		face.corner_radius_bottom_right = 40
		face.corner_radius_bottom_left = 40
		face.border_width_bottom = 7
		face.border_color = Color(0.07, 0.42, 0.12)
		plus.add_theme_stylebox_override(state, face)
	var plus_icon := TextureRect.new()
	plus_icon.texture = ADD_ICON
	plus_icon.set_anchors_preset(Control.PRESET_TOP_LEFT)
	plus_icon.offset_left = 14.0
	plus_icon.offset_top = 14.0
	plus_icon.offset_right = 66.0
	plus_icon.offset_bottom = 66.0
	plus_icon.custom_minimum_size = Vector2.ZERO
	plus_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	plus_icon.stretch_mode = \
			TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	plus_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	plus.add_child(plus_icon)
	plus.pressed.connect(on_plus)
	holder.add_child(plus)
	var dot := Panel.new()
	dot.position = Vector2(302.0, 12.0)
	dot.size = Vector2(26.0, 26.0)
	var dot_style := StyleBoxFlat.new()
	dot_style.bg_color = Color(0.94, 0.16, 0.20)
	dot_style.corner_radius_top_left = 13
	dot_style.corner_radius_top_right = 13
	dot_style.corner_radius_bottom_right = 13
	dot_style.corner_radius_bottom_left = 13
	dot_style.border_width_left = 4
	dot_style.border_width_top = 4
	dot_style.border_width_right = 4
	dot_style.border_width_bottom = 4
	dot_style.border_color = Color.WHITE
	dot.add_theme_stylebox_override("panel", dot_style)
	dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.add_child(dot)
	return [holder, label, plus]


func _round_icon_button(icon: Texture2D,
		on_press: Callable,
		icon_tint: Color = Color.WHITE) -> Button:
	var button := Button.new()
	button.custom_minimum_size = Vector2(112.0, 112.0)
	button.focus_mode = Control.FOCUS_NONE
	for state in ["normal", "hover", "pressed", "focus"]:
		var face := StyleBoxFlat.new()
		face.bg_color = Color(0.94, 0.97, 1.0) \
				if state == "pressed" else Color.WHITE
		face.corner_radius_top_left = 56
		face.corner_radius_top_right = 56
		face.corner_radius_bottom_right = 56
		face.corner_radius_bottom_left = 56
		face.border_width_left = 4
		face.border_width_top = 4
		face.border_width_right = 4
		face.border_width_bottom = 10
		face.border_color = Color(0.78, 0.84, 0.92)
		face.shadow_color = Color(0.05, 0.25, 0.20, 0.30)
		face.shadow_size = 8
		face.shadow_offset = Vector2(0, 5)
		button.add_theme_stylebox_override(state, face)
	var rect := TextureRect.new()
	rect.texture = icon
	rect.set_anchors_preset(Control.PRESET_TOP_LEFT)
	rect.offset_left = 22.0
	rect.offset_top = 22.0
	rect.offset_right = 90.0
	rect.offset_bottom = 90.0
	rect.custom_minimum_size = Vector2.ZERO
	rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	rect.modulate = icon_tint
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	button.add_child(rect)
	button.pressed.connect(on_press)
	return button


## Real side functions only: Shop and Help.
func _build_side_buttons() -> void:
	var column := VBoxContainer.new()
	column.position = Vector2(28.0, 470.0)
	column.add_theme_constant_override("separation", 22)
	add_child(column)
	column.add_child(_round_icon_button(CART_ICON,
			func() -> void: _open_shop(),
			Color(0.10, 0.32, 0.72)))
	column.add_child(_round_icon_button(HELP_ICON,
			func() -> void: UiKitScript.show_popup(
					_help_popup, _reduced_motion()),
			Color(0.48, 0.24, 0.78)))


func _refresh_wallet() -> void:
	var economy: RefCounted = ProgressStoreScript.economy()
	economy.refresh_lives(ProgressStoreScript.now_unix())
	if _coins_label != null:
		_coins_label.text = str(economy.coins)
	if _lives_label != null:
		_lives_label.text = "%d/%d" % [economy.lives,
				economy.max_lives] \
				if economy.lives_enabled else "MAX"
	if _lives_plus != null:
		_lives_plus.visible = economy.lives_enabled \
				and economy.lives < economy.max_lives


func _popup_title(box: VBoxContainer, text: String) -> void:
	var title := UiKitScript.make_label(text, 64,
			UiKitScript.INK)
	box.add_child(title)


## Pre-level popup (v1.0.9 redesign, reference style):
## chunky LEVEL + dynamic number, goal pill with icon, three
## big star slots, selectable booster tiles (icon + pink
## count badge), glossy START, round Material X. No text dump.
func _build_prelevel_popup() -> void:
	_prelevel_popup = UiKitScript.make_popup(
			Vector2(880.0, 1140.0))
	_style_game_popup(_prelevel_popup)
	add_child(_prelevel_popup["root"])
	var box: VBoxContainer = _prelevel_popup["box"]
	box.add_theme_constant_override("separation", 24)
	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 8)
	box.add_child(header)
	var title_row := HBoxContainer.new()
	title_row.alignment = BoxContainer.ALIGNMENT_CENTER
	title_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_row.add_theme_constant_override("separation", 18)
	header.add_child(title_row)
	_prelevel_title = UiKitScript.make_label("LEVEL", 92,
			Color(0.10, 0.48, 0.95))
	_prelevel_title.autowrap_mode = TextServer.AUTOWRAP_OFF
	_prelevel_title.custom_minimum_size = Vector2.ZERO
	_outline_label(_prelevel_title, Color(0.05, 0.22, 0.55), 12)
	title_row.add_child(_prelevel_title)
	_prelevel_number = UiKitScript.make_label("1", 118,
			Color(0.98, 0.52, 0.06))
	_prelevel_number.autowrap_mode = TextServer.AUTOWRAP_OFF
	_prelevel_number.custom_minimum_size = Vector2.ZERO
	_outline_label(_prelevel_number, Color(0.62, 0.28, 0.02), 12)
	title_row.add_child(_prelevel_number)
	header.add_child(_round_material_button(CLOSE_ICON,
			func() -> void:
				UiKitScript.hide_popup(_prelevel_popup),
			Color(0.90, 0.20, 0.24)))
	# Goal pill: bubble icon + goal words.
	var goal_pill := PanelContainer.new()
	var goal_style := UiKitScript.chunky_style("purple", false, 48)
	goal_style.content_margin_left = 28
	goal_style.content_margin_right = 28
	goal_style.content_margin_top = 12
	goal_style.content_margin_bottom = 24
	goal_pill.add_theme_stylebox_override("panel", goal_style)
	box.add_child(goal_pill)
	var goal_row := HBoxContainer.new()
	goal_row.alignment = BoxContainer.ALIGNMENT_CENTER
	goal_row.add_theme_constant_override("separation", 18)
	goal_pill.add_child(goal_row)
	_prelevel_goal_icon = TextureRect.new()
	_prelevel_goal_icon.texture = BUBBLE_TEXTURES[3]
	_prelevel_goal_icon.custom_minimum_size = Vector2(84.0, 84.0)
	_prelevel_goal_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_prelevel_goal_icon.stretch_mode = \
			TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_prelevel_goal_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	goal_row.add_child(_prelevel_goal_icon)
	_prelevel_goal = UiKitScript.make_label("Clear", 56,
			Color.WHITE)
	_prelevel_goal.autowrap_mode = TextServer.AUTOWRAP_OFF
	_prelevel_goal.custom_minimum_size = Vector2.ZERO
	_prelevel_goal.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_outline_label(_prelevel_goal, Color(0.30, 0.12, 0.55), 9)
	goal_row.add_child(_prelevel_goal)
	# Three big star slots.
	var stars_row := HBoxContainer.new()
	stars_row.alignment = BoxContainer.ALIGNMENT_CENTER
	stars_row.add_theme_constant_override("separation", 30)
	box.add_child(stars_row)
	for i in range(3):
		var star := TextureRect.new()
		star.texture = STAR_ICON
		star.custom_minimum_size = Vector2(132.0, 132.0)
		star.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		star.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		star.mouse_filter = Control.MOUSE_FILTER_IGNORE
		stars_row.add_child(star)
		_prelevel_stars.append(star)
	box.add_child(UiKitScript.make_label(
			"Start with a booster?", 50, UiKitScript.INK))
	var tiles := HBoxContainer.new()
	tiles.add_theme_constant_override("separation", 18)
	box.add_child(tiles)
	for booster in ["rainbow", "bomb", "fireball",
			"extra_5_shots"]:
		var key: String = booster
		var tile := Button.new()
		tile.custom_minimum_size = Vector2(0.0, 228.0)
		tile.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tile.focus_mode = Control.FOCUS_NONE
		tile.pressed.connect(func() -> void:
				_prelevel_booster = "" \
						if _prelevel_booster == key else key
				_refresh_prelevel_tiles())
		tiles.add_child(tile)
		_prelevel_tiles[key] = tile
		var icon := TextureRect.new()
		icon.texture = BOOSTER_ICONS[key]
		icon.set_anchors_preset(Control.PRESET_TOP_LEFT)
		icon.offset_left = 34.0
		icon.offset_top = 18.0
		icon.offset_right = 140.0
		icon.offset_bottom = 124.0
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		tile.add_child(icon)
		var name_label := UiKitScript.make_label(
				EconomyScript.booster_label(key), 34,
				UiKitScript.INK)
		name_label.autowrap_mode = TextServer.AUTOWRAP_OFF
		name_label.custom_minimum_size = Vector2.ZERO
		name_label.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
		name_label.offset_top = -64.0
		name_label.offset_bottom = -14.0
		name_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		tile.add_child(name_label)
		var badge := Label.new()
		badge.add_theme_font_size_override("font_size", 36)
		badge.add_theme_color_override("font_color", Color.WHITE)
		badge.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		badge.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		var badge_style := StyleBoxFlat.new()
		badge_style.bg_color = Color(0.94, 0.24, 0.55)
		badge_style.border_width_left = 4
		badge_style.border_width_top = 4
		badge_style.border_width_right = 4
		badge_style.border_width_bottom = 4
		badge_style.border_color = Color.WHITE
		badge_style.set_corner_radius_all(30)
		badge.add_theme_stylebox_override("normal", badge_style)
		badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
		badge.position = Vector2(118.0, -16.0)
		badge.size = Vector2(72.0, 60.0)
		tile.add_child(UiKitScript.themed(badge))
		_prelevel_badges[key] = badge
	var start := UiKitScript.make_3d_button("START", "play",
			76, 176.0, PLAY_ARROW_ICON, true)
	start.pressed.connect(_on_prelevel_start)
	box.add_child(start)
	_build_confirm_popup()


## Light game panel face (reference): pale blue-white card,
## purple depth slab, no bunting.
func _style_game_popup(popup: Dictionary) -> void:
	var panel: PanelContainer = popup["panel"]
	var face := StyleBoxFlat.new()
	face.bg_color = Color(0.93, 0.97, 1.0, 0.99)
	face.border_width_left = 8
	face.border_width_top = 8
	face.border_width_right = 8
	face.border_width_bottom = 8
	face.border_color = Color(0.45, 0.62, 0.98)
	face.set_corner_radius_all(52)
	face.shadow_color = Color(0.03, 0.14, 0.36, 0.30)
	face.shadow_size = 18
	face.shadow_offset = Vector2(0, 8)
	panel.add_theme_stylebox_override("panel", face)
	var depth: Panel = popup["depth"]
	var depth_style := StyleBoxFlat.new()
	depth_style.bg_color = Color(0.42, 0.30, 0.85)
	depth_style.set_corner_radius_all(52)
	depth_style.shadow_color = Color(0.03, 0.14, 0.36, 0.45)
	depth_style.shadow_size = 26
	depth_style.shadow_offset = Vector2(0, 16)
	depth.add_theme_stylebox_override("panel", depth_style)
	(popup["bunting"] as Control).visible = false


## Round coloured button with a centred Material glyph.
func _round_material_button(icon: Texture2D,
		on_press: Callable, face_color: Color) -> Button:
	var button := Button.new()
	button.custom_minimum_size = Vector2(104.0, 104.0)
	button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	button.focus_mode = Control.FOCUS_NONE
	for state in ["normal", "hover", "pressed", "focus"]:
		var face := StyleBoxFlat.new()
		face.bg_color = face_color.darkened(0.12) \
				if state == "pressed" else face_color
		face.set_corner_radius_all(52)
		face.border_width_left = 5
		face.border_width_top = 5
		face.border_width_right = 5
		face.border_width_bottom = 10
		face.border_color = Color.WHITE
		face.shadow_color = Color(0.05, 0.20, 0.40, 0.35)
		face.shadow_size = 8
		face.shadow_offset = Vector2(0, 5)
		button.add_theme_stylebox_override(state, face)
	var rect := TextureRect.new()
	rect.texture = icon
	rect.offset_left = 24.0
	rect.offset_top = 24.0
	rect.offset_right = 80.0
	rect.offset_bottom = 80.0
	rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	button.add_child(rect)
	button.pressed.connect(on_press)
	return button


func _refresh_prelevel_tiles() -> void:
	var economy: RefCounted = ProgressStoreScript.economy()
	for booster in _prelevel_tiles.keys():
		var tile: Button = _prelevel_tiles[booster]
		var badge: Label = _prelevel_badges[booster]
		var count: int = economy.count(booster)
		var selected: bool = _prelevel_booster == booster
		badge.text = "x%d" % count if count > 0 else "+"
		for state in ["normal", "hover", "pressed", "focus"]:
			var face := StyleBoxFlat.new()
			face.bg_color = Color(0.90, 0.84, 1.0) if selected \
					else Color.WHITE
			face.set_corner_radius_all(36)
			face.border_width_left = 8 if selected else 4
			face.border_width_top = 8 if selected else 4
			face.border_width_right = 8 if selected else 4
			face.border_width_bottom = 12 if selected else 8
			face.border_color = Color(0.48, 0.26, 0.92) \
					if selected else Color(0.72, 0.82, 0.96)
			face.shadow_color = Color(0.05, 0.20, 0.40, 0.25)
			face.shadow_size = 8
			face.shadow_offset = Vector2(0, 5)
			tile.add_theme_stylebox_override(state, face)
		tile.modulate = Color.WHITE if economy.can_acquire(booster) \
				else Color(0.72, 0.74, 0.80)


func _build_confirm_popup() -> void:
	_confirm_popup = UiKitScript.make_popup(Vector2(820.0, 700.0))
	_style_game_popup(_confirm_popup)
	add_child(_confirm_popup["root"])
	var box: VBoxContainer = _confirm_popup["box"]
	box.add_theme_constant_override("separation", 24)
	_confirm_title = UiKitScript.make_label("", 60,
			UiKitScript.INK)
	box.add_child(_confirm_title)
	_confirm_body = UiKitScript.make_label("", 44,
			UiKitScript.INK)
	box.add_child(_confirm_body)
	var ok := UiKitScript.make_3d_button("Use it", "play",
			54, 132.0)
	ok.pressed.connect(func() -> void:
			UiKitScript.hide_popup(_confirm_popup)
			var action: Callable = _confirm_action
			_confirm_action = Callable()
			if action.is_valid():
				action.call())
	box.add_child(ok)
	var cancel := UiKitScript.make_3d_button("Cancel", "grey",
			48, 112.0)
	cancel.pressed.connect(func() -> void:
			_confirm_action = Callable()
			UiKitScript.hide_popup(_confirm_popup))
	box.add_child(cancel)


func _on_prelevel_start() -> void:
	if _transitioning:
		return
	if not ProgressStoreScript.can_start_level():
		UiKitScript.hide_popup(_prelevel_popup)
		_start_level(_prelevel_level) # shows out-of-lives
		return
	if _prelevel_booster == "":
		UiKitScript.hide_popup(_prelevel_popup)
		_start_level(_prelevel_level)
		return
	var booster: String = _prelevel_booster
	var economy: RefCounted = ProgressStoreScript.economy()
	if not economy.can_acquire(booster):
		_show_message("Not enough coins",
				"%s costs %d coins. You have %d coins."
				% [EconomyScript.booster_label(booster),
				economy.price(booster), economy.coins])
		return
	_confirm_title.text = EconomyScript.booster_label(booster)
	_confirm_body.text = "Use 1 from your inventory? (%d left after)" \
			% (economy.count(booster) - 1) \
			if economy.count(booster) > 0 else \
			"Buy for %d coins? (balance %d coins)" \
			% [economy.price(booster), economy.coins]
	_confirm_action = func() -> void:
			var result: Dictionary = economy.acquire(booster)
			if bool(result.get("ok", false)):
				ProgressStoreScript.pending_booster = booster
				ProgressStoreScript.save_now()
			UiKitScript.hide_popup(_prelevel_popup)
			_start_level(_prelevel_level)
	UiKitScript.show_popup(_confirm_popup, _reduced_motion())


func _open_prelevel(level_id: int) -> void:
	# A drag that ends on a node must not open it.
	if Time.get_ticks_msec() < _suppress_open_until:
		return
	_prelevel_level = level_id
	_prelevel_booster = ""
	var level: RefCounted = _loader.load_level_by_id(level_id)
	var goal: String = level.goal if level != null else "clear"
	var tag: String = UiLogicScript.level_tag(
			level.special_types() if level != null else [],
			level.ceiling_drop_every if level != null else 0,
			goal)
	_prelevel_number.text = str(level_id)
	_prelevel_goal.text = "%s - %s" % [
			UiLogicScript.goal_label(goal), tag] \
			if tag != UiLogicScript.goal_label(goal) \
			else UiLogicScript.goal_label(goal)
	_prelevel_goal_icon.texture = BUBBLE_TEXTURES[
			{"rescue": 0, "balloons": 1, "boss": 4}.get(goal, 3)]
	var stars: int = ProgressStoreScript.stars_for(level_id)
	for i in range(_prelevel_stars.size()):
		_prelevel_stars[i].modulate = Color(0.98, 0.72, 0.08) \
				if i < stars else Color(0.78, 0.83, 0.90)
	_refresh_prelevel_tiles()
	UiKitScript.show_popup(_prelevel_popup, _reduced_motion())


func _build_shop_popup() -> void:
	_shop_popup = UiKitScript.make_popup(Vector2(860.0, 1080.0))
	add_child(_shop_popup["root"])
	var box: VBoxContainer = _shop_popup["box"]
	box.add_theme_constant_override("separation", 22)
	_popup_title(box, "Shop")
	_shop_body = UiKitScript.make_label("", 42,
			UiKitScript.INK)
	box.add_child(_shop_body)
	for booster in ["rainbow", "bomb", "fireball",
			"extra_5_shots"]:
		var name_text: String = booster.replace("_", " ") \
				.capitalize()
		var buy := UiKitScript.make_3d_button(
				"Buy " + name_text, "blue", 46, 116.0)
		var key: String = booster
		buy.pressed.connect(func() -> void:
				_buy_booster(key))
		box.add_child(buy)
	var close := UiKitScript.make_3d_button("Close", "grey",
			48, 116.0)
	close.pressed.connect(func() -> void:
			UiKitScript.hide_popup(_shop_popup))
	box.add_child(close)


func _open_shop() -> void:
	_refresh_shop()
	UiKitScript.show_popup(_shop_popup, _reduced_motion())


func _refresh_shop() -> void:
	if _shop_body == null:
		return
	var economy: RefCounted = ProgressStoreScript.economy()
	_shop_body.text = "Coins: %d\nRainbow x%d (%d)  Bomb x%d (%d)\nFireball x%d (%d)  +5 Shots x%d (%d)" % [
			economy.coins,
			economy.count("rainbow"),
			economy.price("rainbow"),
			economy.count("bomb"), economy.price("bomb"),
			economy.count("fireball"),
			economy.price("fireball"),
			economy.count("extra_5_shots"),
			economy.price("extra_5_shots")]


func _buy_booster(booster: String) -> void:
	var economy: RefCounted = ProgressStoreScript.economy()
	var result: Dictionary = \
			ShopLogicScript.buy_boosters_with_coins(
					economy, booster, 1)
	if bool(result.get("ok", false)):
		ProgressStoreScript.save_now()
	_refresh_wallet()
	_refresh_shop()


func _build_settings_popup() -> void:
	_settings_popup = UiKitScript.make_popup(
			Vector2(840.0, 980.0))
	add_child(_settings_popup["root"])
	var box: VBoxContainer = _settings_popup["box"]
	box.add_theme_constant_override("separation", 24)
	_popup_title(box, "Settings")
	for entry in [["music_on", "Music"], ["sfx_on", "Sound"],
			["vibration_on", "Vibration"],
			["reduced_motion", "Reduced motion"]]:
		var key: String = entry[0]
		var toggle := UiKitScript.make_3d_button(
				"%s: %s" % [entry[1], "On" if
				ProgressStoreScript.get_setting(key)
				else "Off"], "blue", 48, 120.0)
		toggle.pressed.connect(func() -> void:
				var enabled: bool = not \
						ProgressStoreScript.get_setting(key)
				ProgressStoreScript.set_setting(key, enabled)
				if _audio != null:
					match key:
						"music_on":
							_audio.set_music_on(enabled)
						"sfx_on":
							_audio.set_sfx_on(enabled)
						"vibration_on":
							_audio.set_vibration_on(enabled)
						"reduced_motion":
							_audio.set_reduced_motion(
									enabled)
				toggle.text = "%s: %s" % [entry[1],
						"On" if enabled else "Off"])
		box.add_child(toggle)
	var close := UiKitScript.make_3d_button("Close", "grey",
			48, 116.0)
	close.pressed.connect(func() -> void:
			UiKitScript.hide_popup(_settings_popup))
	box.add_child(close)


func _build_help_popup() -> void:
	_help_popup = UiKitScript.make_popup(Vector2(860.0, 900.0))
	add_child(_help_popup["root"])
	var box: VBoxContainer = _help_popup["box"]
	box.add_theme_constant_override("separation", 26)
	_popup_title(box, "How to Play")
	var body := UiKitScript.make_label(
			"Tap a level on the path.\nAim and shoot bubbles.\nMatch 3 or more of a colour to pop them.\nFinish the goal before shots run out.\nUse boosters inside the level.", 44,
			UiKitScript.INK)
	box.add_child(body)
	var close := UiKitScript.make_3d_button("Close", "grey",
			48, 116.0)
	close.pressed.connect(func() -> void:
			UiKitScript.hide_popup(_help_popup))
	box.add_child(close)


## Back: close an open popup first (one step), else exit
## from the root map.
func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		for popup in [_confirm_popup, _prelevel_popup, _shop_popup,
				_settings_popup, _help_popup,
				_message_popup]:
			if not popup.is_empty() and \
					(popup["root"] as Control).visible:
				UiKitScript.hide_popup(popup)
				get_viewport().set_input_as_handled()
				return
		get_tree().quit()


## Coins / lives / total-stars pills: white face, icon, dark
## readable text (real values only).
func _make_wallet_row() -> HBoxContainer:
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 18)
	var economy: RefCounted = ProgressStoreScript.economy()
	economy.refresh_lives(ProgressStoreScript.now_unix())
	row.add_child(_make_pill(COIN_ICON, str(economy.coins)))
	var lives_text: String = "%d/%d" % [economy.lives,
			economy.max_lives] if economy.lives_enabled else "MAX"
	row.add_child(_make_pill(HEART_ICON, lives_text))
	var total_stars: int = 0
	for value in ProgressStoreScript.stars_by_level.values():
		total_stars += int(value)
	row.add_child(_make_pill(STAR_ICON, "%d/%d" % [total_stars,
			ProgressStoreScript.total_levels() * 3]))
	return row


func _make_pill(icon: Texture2D, text: String,
		compact: bool = false,
		icon_tint: Color = Color(0.98, 0.72, 0.08)) -> PanelContainer:
	var pill := PanelContainer.new()
	var style := UiKitScript.card_style(
			Color(1.0, 1.0, 1.0, 0.96), 52)
	style.content_margin_left = 24
	style.content_margin_right = 30
	style.content_margin_top = 12
	style.content_margin_bottom = 14
	pill.add_theme_stylebox_override("panel", style)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	pill.add_child(row)
	var icon_rect := TextureRect.new()
	icon_rect.texture = icon
	var icon_px: float = 56.0 if compact else 62.0
	icon_rect.custom_minimum_size = Vector2(icon_px, icon_px)
	icon_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon_rect.modulate = icon_tint
	icon_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(icon_rect)
	# 46 = Fredoka display weight; 38 was thin Nunito and
	# unreadable at phone size (owner report 2026-12-30).
	var label := UiKitScript.make_label(text,
			46, UiKitScript.INK)
	label.autowrap_mode = TextServer.AUTOWRAP_OFF
	label.custom_minimum_size = Vector2.ZERO
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(label)
	return pill


## World selector chips (W1..W10) in an invisible-scrollbar
## strip; tapping one scrolls that world section to the top.
func _make_world_chips(worlds: Array,
		existing_ids: Array) -> ScrollContainer:
	var strip := ScrollContainer.new()
	strip.custom_minimum_size = Vector2(0.0, 100.0)
	_chips_strip = strip
	strip.horizontal_scroll_mode = \
			ScrollContainer.SCROLL_MODE_SHOW_NEVER
	strip.vertical_scroll_mode = \
			ScrollContainer.SCROLL_MODE_DISABLED
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	strip.add_child(row)
	var target_world: int = _world_id_for_level(
			ProgressStoreScript.play_target(), worlds)
	for index in range(worlds.size()):
		var world: Dictionary = worlds[index]
		var playable: bool = MapLogicScript.world_playable(
				world, existing_ids)
		if int(world["id"]) == target_world:
			_current_chip_index = index
		var skin: String = "play" if int(world["id"]) \
				== target_world else ("blue" if playable \
				else "grey")
		var chip := UiKitScript.make_3d_button(
				"W%d" % int(world["id"]), skin, 42, 96.0)
		chip.custom_minimum_size = Vector2(132.0, 96.0)
		var section_index: int = index
		chip.pressed.connect(func() -> void:
			_scroll_to_world(section_index))
		row.add_child(chip)
	return strip


func _world_id_for_level(level_id: int, worlds: Array) -> int:
	for world in worlds:
		if level_id >= int(world["level_start"]) \
				and level_id <= int(world["level_end"]):
			return int(world["id"])
	return 1


func _scroll_chips_to_current() -> void:
	if _chips_strip == null:
		return
	await get_tree().process_frame
	var bar: HScrollBar = _chips_strip.get_h_scroll_bar()
	var max_scroll: int = maxi(0, int(bar.max_value - bar.page))
	_chips_strip.scroll_horizontal = clampi(
			_current_chip_index * 146 - 320, 0, max_scroll)


func _scroll_to_world(index: int) -> void:
	if _scroll == null or index < 0 \
			or index >= _world_sections.size():
		return
	var section: Control = _world_sections[index]
	var target: float = _scroll.scroll_vertical \
			+ section.global_position.y \
			- _scroll.global_position.y - 8.0
	var bar: VScrollBar = _scroll.get_v_scroll_bar()
	target = clampf(target, 0.0,
			maxf(bar.max_value - bar.page, 0.0))
	if _reduced_motion():
		_scroll.scroll_vertical = int(target)
		return
	var tween := create_tween()
	tween.tween_property(_scroll, "scroll_vertical",
			int(target), 0.55).set_trans(Tween.TRANS_CUBIC) \
			.set_ease(Tween.EASE_OUT)


## White "Scroll" pill, black bold text + Material arrow;
## hides once
## the player has scrolled (they no longer need the hint).
func _build_scroll_hint() -> void:
	var holder := CenterContainer.new()
	holder.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	holder.offset_top = -150.0
	holder.offset_bottom = -34.0
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(holder)
	var pill := Button.new()
	pill.focus_mode = Control.FOCUS_NONE
	pill.pressed.connect(_scroll_page_down)
	var style := StyleBoxFlat.new()
	style.bg_color = Color.WHITE
	style.corner_radius_top_left = 40
	style.corner_radius_top_right = 40
	style.corner_radius_bottom_right = 40
	style.corner_radius_bottom_left = 40
	style.border_width_left = 4
	style.border_width_top = 4
	style.border_width_right = 4
	style.border_width_bottom = 4
	style.border_color = Color(0.10, 0.10, 0.12)
	style.content_margin_left = 34
	style.content_margin_right = 34
	style.content_margin_top = 14
	style.content_margin_bottom = 16
	for state in ["normal", "hover", "pressed", "focus"]:
		pill.add_theme_stylebox_override(state, style)
	holder.add_child(pill)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pill.add_child(row)
	# 48 = Fredoka bold; black on white per owner correction.
	var label := UiKitScript.make_label("Scroll", 48,
			Color(0.05, 0.05, 0.07))
	label.autowrap_mode = TextServer.AUTOWRAP_OFF
	label.custom_minimum_size = Vector2.ZERO
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(label)
	var chevron := TextureRect.new()
	chevron.texture = SCROLL_ARROW_ICON
	chevron.custom_minimum_size = Vector2(52.0, 52.0)
	chevron.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	chevron.stretch_mode = \
			TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	chevron.modulate = Color(0.05, 0.05, 0.07)
	chevron.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(chevron)
	_scroll_hint = holder
	# No fade loop: the hint text stays fully visible until
	# the player has scrolled.
	_scroll.get_v_scroll_bar().value_changed.connect(
			func(value: float) -> void:
				if value > 320.0 and _scroll_hint.visible:
					_scroll_hint.visible = false)


func _make_world_section(world: Dictionary,
		existing_ids: Array) -> VBoxContainer:
	var section := VBoxContainer.new()
	section.add_theme_constant_override("separation", 18)
	var playable: bool = MapLogicScript.world_playable(
			world, existing_ids)
	section.add_child(_make_world_banner(world, playable))
	if not playable:
		section.add_child(_make_locked_card())
		return section
	var level_ids: Array[int] = \
			MapLogicScript.playable_levels_in_world(
					world, existing_ids)
	section.add_child(_make_path(level_ids))
	return section


## Chunky coloured banner: world number bubble, big bold name,
## real world star count pill. No subtitle: the thin line was
## unreadable on the colour (owner report 2026-12-30).
func _make_world_banner(world: Dictionary,
		playable: bool) -> PanelContainer:
	var world_id: int = int(world["id"])
	var skin: String = WORLD_SKINS[(world_id - 1) \
			% WORLD_SKINS.size()] if playable else "grey"
	var banner := PanelContainer.new()
	var style := UiKitScript.chunky_style(skin, false, 40)
	style.content_margin_left = 24
	style.content_margin_right = 24
	style.content_margin_top = 22
	style.content_margin_bottom = 34
	banner.add_theme_stylebox_override("panel", style)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 18)
	banner.add_child(row)
	var number_bubble := Panel.new()
	number_bubble.custom_minimum_size = Vector2(88.0, 88.0)
	number_bubble.add_theme_stylebox_override("panel",
			_circle_style("white"))
	row.add_child(number_bubble)
	var number_label := UiKitScript.make_label(str(world_id), 56,
			UiKitScript.INK)
	number_label.set_anchors_preset(Control.PRESET_FULL_RECT)
	number_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	number_label.autowrap_mode = TextServer.AUTOWRAP_OFF
	number_label.custom_minimum_size = Vector2.ZERO
	number_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	number_bubble.add_child(number_label)
	var texts := VBoxContainer.new()
	texts.add_theme_constant_override("separation", 2)
	texts.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	texts.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(texts)
	var face: Color = UiKitScript.SKIN_COLORS.get(skin,
			UiKitScript.SKIN_COLORS["blue"])
	var title := UiKitScript.make_label(
			"World %d - %s" % [world_id, str(world["name"])],
			54, Color.WHITE, HORIZONTAL_ALIGNMENT_LEFT)
	_outline_label(title, face.darkened(0.45), 12)
	texts.add_child(title)
	var world_stars: int = 0
	for level_id in range(int(world["level_start"]),
			int(world["level_end"]) + 1):
		world_stars += ProgressStoreScript.stars_for(level_id)
	var pill := _make_pill(STAR_ICON, "%d/%d" % [world_stars,
			(int(world["level_end"])
					- int(world["level_start"]) + 1) * 3], true)
	pill.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(pill)
	return banner


func _make_locked_card() -> PanelContainer:
	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel",
			UiKitScript.card_style(Color(1.0, 1.0, 1.0, 0.94), 36))
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 22)
	card.add_child(row)
	var lock := TextureRect.new()
	lock.texture = LOCK_ICON
	lock.custom_minimum_size = Vector2(76.0, 76.0)
	lock.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	lock.stretch_mode = \
			TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	lock.modulate = Color(0.30, 0.36, 0.46)
	lock.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(lock)
	var label := UiKitScript.make_label(
			"Locked - levels coming soon", 44, UiKitScript.INK)
	label.autowrap_mode = TextServer.AUTOWRAP_OFF
	label.custom_minimum_size = Vector2.ZERO
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(label)
	return card


func _outline_label(label: Label, colour: Color, size: int) -> void:
	label.autowrap_mode = TextServer.AUTOWRAP_OFF
	label.custom_minimum_size = Vector2.ZERO
	label.add_theme_color_override("font_outline_color", colour)
	label.add_theme_constant_override("outline_size", size)
	label.add_theme_color_override("font_shadow_color",
			Color(0.02, 0.16, 0.40, 0.45))
	label.add_theme_constant_override("shadow_offset_y", 5)


## Winding path of bubble nodes over a dotted trail, with soft
## clouds/bubbles fully inside the edges and hills at the foot
## of the world section (all behind the nodes).
func _make_path(level_ids: Array[int]) -> Control:
	var path := Control.new()
	var width: float = 992.0
	path.custom_minimum_size = Vector2(width,
			MapLogicScript.path_height(level_ids.size()) * Y_SCALE
			+ NODE_H + 36.0)
	path.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	path.clip_contents = true
	_add_path_decor(path, level_ids.size(), width)
	var trail := _Trail.new()
	trail.node_count = level_ids.size()
	trail.centre_x = width * 0.5
	# Explicit full-path size: an anchor-sized trail gets its
	# draw commands culled beyond the first screenful, so deep
	# worlds lost their dotted path.
	trail.size = path.custom_minimum_size
	path.add_child(trail)
	if level_ids.has(ProgressStoreScript.play_target()):
		_populate_path(path, level_ids, false)
	else:
		_pending_paths.append([path, level_ids, 0])
	return path


func _add_path_decor(path: Control, node_count: int,
		width: float) -> void:
	var path_h: float = MapLogicScript.path_height(node_count) \
			* Y_SCALE + NODE_H + 36.0
	# Hills at the foot of the section.
	for hill in [[-120.0, 0.30], [width - 560.0, 0.42]]:
		var panel := Panel.new()
		panel.position = Vector2(hill[0], path_h - 170.0)
		panel.size = Vector2(680.0, 280.0)
		var style := StyleBoxFlat.new()
		style.bg_color = Color(0.22, 0.72, 0.34, 0.85) \
				.darkened(hill[1] * 0.35)
		style.corner_radius_top_left = 170
		style.corner_radius_top_right = 170
		style.corner_radius_bottom_right = 170
		style.corner_radius_bottom_left = 170
		panel.add_theme_stylebox_override("panel", style)
		panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
		path.add_child(panel)
	# Clouds and floating bubbles, kept fully inside the edges.
	for index in range(node_count):
		var y: float = float(index) * 230.0 * Y_SCALE
		if index % 5 == 2:
			var cloud := TextureRect.new()
			cloud.texture = CLOUD_TEXTURE
			var cloud_w: float = 250.0
			var left: bool = (index / 5) % 2 == 0
			cloud.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			cloud.custom_minimum_size = Vector2(cloud_w,
					cloud_w * 340.0 / 560.0)
			cloud.position = Vector2(10.0 if left \
					else width - cloud_w - 10.0, y + 30.0)
			cloud.size = cloud.custom_minimum_size
			cloud.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			cloud.modulate.a = 0.82
			cloud.mouse_filter = Control.MOUSE_FILTER_IGNORE
			path.add_child(cloud)
		if index % 4 == 1:
			var bubble := TextureRect.new()
			bubble.texture = BUBBLE_TEXTURES[index \
					% BUBBLE_TEXTURES.size()]
			var d: float = 84.0 + float(index % 3) * 22.0
			var left_side: bool = (index / 4) % 2 == 1
			bubble.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			bubble.custom_minimum_size = Vector2(d, d)
			bubble.position = Vector2(18.0 if left_side \
					else width - d - 18.0, y + 150.0)
			bubble.size = Vector2(d, d)
			bubble.stretch_mode = \
					TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			bubble.modulate.a = 0.72
			bubble.mouse_filter = Control.MOUSE_FILTER_IGNORE
			path.add_child(bubble)


## Nodes created per frame while filling other worlds.
## A whole 50-node world in one frame (level file load +
	## ~6 controls each) was a visible hitch right after open
## and while scrolling into a new world.
const POPULATE_PER_FRAME: int = 8


func _populate_path(path: Control, level_ids: Array[int],
		wire: bool = true, start_index: int = 0,
		count: int = -1) -> int:
	var width: float = 992.0
	var end_index: int = level_ids.size() if count < 0 \
			else mini(level_ids.size(), start_index + count)
	for index in range(start_index, end_index):
		var level_id: int = level_ids[index]
		var node := _make_level_node(level_id)
		var offset: Vector2 = MapLogicScript.node_offset(index)
		node.position = Vector2(
				width * 0.5 + offset.x - NODE_W * 0.5,
				offset.y * Y_SCALE + 14.0)
		path.add_child(node)
		if wire:
			UiKitScript.wire_button_press(node,
					_reduced_motion(),
					func(_button: Button) -> void:
						if _audio != null:
							_audio.play_click())
	return end_index


## Tap vs drag threshold (design px): below this a touch is
## a tap on a level node; above it the map scrolls.
const DRAG_THRESHOLD: float = 24.0


func _any_popup_open() -> bool:
	for popup in [_confirm_popup, _prelevel_popup, _shop_popup,
			_settings_popup, _help_popup, _message_popup]:
		if not popup.is_empty() \
				and (popup["root"] as Control).visible:
			return true
	return false


## Custom drag-scroll. _input runs before GUI, so drags that
## start on the path, banners or level nodes (which eat the
## event before the ScrollContainer sees it) still scroll.
## Only screen touch/drag is handled: emulate-mouse-from-touch
## would double every gesture if mouse events counted too,
## and desktop mouse is emulated INTO touch events.
func _input(event: InputEvent) -> void:
	if _scroll == null or _any_popup_open():
		return
	if event is InputEventMouseButton and event.pressed \
			and event.button_index in [MOUSE_BUTTON_WHEEL_UP,
			MOUSE_BUTTON_WHEEL_DOWN]:
		var step: float = 140.0 if event.button_index \
				== MOUSE_BUTTON_WHEEL_DOWN else -140.0
		_scroll.scroll_vertical = clampi(
				_scroll.scroll_vertical + int(step), 0,
				_max_scroll())
		return
	if event is InputEventScreenTouch:
		if event.pressed:
			var rect := Rect2(_scroll.global_position,
					_scroll.size)
			if rect.has_point(event.position) \
					and not (_scroll_hint != null
					and _scroll_hint.visible
					and Rect2(_scroll_hint.global_position,
					_scroll_hint.size).has_point(
					event.position)):
				_drag_active = true
				_drag_scrolling = false
				_drag_start = event.position
				_drag_last = event.position
				_drag_velocity = 0.0
				_drag_last_msec = Time.get_ticks_msec()
				_scroll_velocity = 0.0
		else:
			if _drag_active and _drag_scrolling:
				_scroll_velocity = _drag_velocity
				set_process(true)
				_suppress_open_until = \
						Time.get_ticks_msec() + 350
			_drag_active = false
			_drag_scrolling = false
	elif event is InputEventScreenDrag and _drag_active:
		var now: int = Time.get_ticks_msec()
		var dt: float = maxf(float(now - _drag_last_msec)
				/ 1000.0, 0.001)
		if not _drag_scrolling and event.position.distance_to(
				_drag_start) > DRAG_THRESHOLD:
			_drag_scrolling = true
		if _drag_scrolling:
			var dy: float = event.position.y - _drag_last.y
			_scroll.scroll_vertical = clampi(
					_scroll.scroll_vertical - int(dy), 0,
					_max_scroll())
			_drag_velocity = lerpf(_drag_velocity,
					-dy / dt, 0.65)
		_drag_last = event.position
		_drag_last_msec = now


func _max_scroll() -> int:
	var bar: VScrollBar = _scroll.get_v_scroll_bar()
	return maxi(0, int(bar.max_value - bar.page))


func _scroll_page_down() -> void:
	if _scroll == null:
		return
	var target: int = clampi(_scroll.scroll_vertical
			+ int(_scroll.size.y * 0.7), 0, _max_scroll())
	if _reduced_motion():
		_scroll.scroll_vertical = target
		return
	var tween := create_tween()
	tween.tween_property(_scroll, "scroll_vertical", target,
			0.45).set_trans(Tween.TRANS_CUBIC) \
			.set_ease(Tween.EASE_OUT)


func _process(delta: float) -> void:
	# Inertia after a flick; decays fast, stops at the ends.
	if absf(_scroll_velocity) > 12.0 and not _drag_active:
		var before: int = _scroll.scroll_vertical
		_scroll.scroll_vertical = clampi(before
				+ int(_scroll_velocity * delta), 0,
				_max_scroll())
		if _scroll.scroll_vertical == before:
			_scroll_velocity = 0.0
		_scroll_velocity = lerpf(_scroll_velocity, 0.0,
				clampf(delta * 5.5, 0.0, 1.0))
	if _pending_paths.is_empty():
		if absf(_scroll_velocity) <= 12.0:
			set_process(false)
		return
	# Fill the world nearest the current viewport first, a
	# few nodes per frame: no hitch, and fast scrolling
	# meets finished nodes instead of pop-in.
	var view_centre_y: float = get_viewport_rect().size.y * 0.5
	var best: int = 0
	var best_dist: float = INF
	for i in range(_pending_paths.size()):
		var path: Control = _pending_paths[i][0]
		var dist: float = absf(path.global_position.y
				+ path.size.y * 0.5 - view_centre_y)
		if dist < best_dist:
			best_dist = dist
			best = i
	var entry: Array = _pending_paths[best]
	var next_index: int = _populate_path(entry[0], entry[1],
			true, int(entry[2]), POPULATE_PER_FRAME)
	if next_index >= (entry[1] as Array).size():
		_pending_paths.remove_at(best)
	else:
		entry[2] = next_index
		_pending_paths[best] = entry


## Glossy round bubble node: coloured circle with white rim and
## gloss highlight, big number, star icons on the bottom rim,
## goal tag pill below. Current level gets a gold bubble, a
## pulsing ring and a bobbing PLAY pill; locked levels are grey
## with a drawn padlock. Text stays ASCII (task 5.3: symbol
## glyphs are missing from Fredoka and cost a font-fallback
## scan per node).
func _make_level_node(level_id: int) -> Button:
	var unlocked: bool = ProgressStoreScript.is_unlocked(level_id)
	var stars: int = ProgressStoreScript.stars_for(level_id)
	var is_current: bool = unlocked \
			and level_id == ProgressStoreScript.play_target()
	var level: RefCounted = _loader.load_level_by_id(level_id)
	var goal: String = level.goal if level != null else "clear"
	var tag: String = UiLogicScript.level_tag(
			level.special_types() if level != null else [],
			level.ceiling_drop_every if level != null else 0, goal)
	var button := Button.new()
	button.name = "LevelNode%d" % level_id
	button.custom_minimum_size = Vector2(NODE_W, NODE_H)
	button.size = Vector2(NODE_W, NODE_H)
	button.focus_mode = Control.FOCUS_NONE
	button.disabled = not unlocked
	button.tooltip_text = "Level %d %s" % [level_id,
			UiLogicScript.star_row_ascii(stars)]
	var empty := StyleBoxEmpty.new()
	for state in ["normal", "hover", "pressed", "focus",
			"disabled"]:
		button.add_theme_stylebox_override(state, empty)
	UiKitScript.themed(button)

	var skin: String = "grey" if not unlocked else "purple"
	if is_current:
		button.add_child(_make_current_marker())
	var bubble := Panel.new()
	bubble.position = Vector2((NODE_W - BUBBLE_D) * 0.5, BUBBLE_Y)
	bubble.size = Vector2(BUBBLE_D, BUBBLE_D)
	bubble.add_theme_stylebox_override("panel",
			_circle_style(skin))
	bubble.mouse_filter = Control.MOUSE_FILTER_IGNORE
	button.add_child(bubble)
	var gloss := Panel.new()
	gloss.position = bubble.position + Vector2(30.0, 20.0)
	gloss.size = Vector2(66.0, 36.0)
	gloss.pivot_offset = gloss.size * 0.5
	gloss.rotation_degrees = -18.0
	var gloss_style := StyleBoxFlat.new()
	gloss_style.bg_color = Color(1.0, 1.0, 1.0,
			0.38 if unlocked else 0.22)
	gloss_style.corner_radius_top_left = 18
	gloss_style.corner_radius_top_right = 18
	gloss_style.corner_radius_bottom_right = 18
	gloss_style.corner_radius_bottom_left = 18
	gloss.add_theme_stylebox_override("panel", gloss_style)
	gloss.mouse_filter = Control.MOUSE_FILTER_IGNORE
	button.add_child(gloss)

	var number := UiKitScript.make_label(str(level_id),
			68 if unlocked else 56,
			UiKitScript.INK if is_current else Color.WHITE)
	number.autowrap_mode = TextServer.AUTOWRAP_OFF
	number.custom_minimum_size = Vector2.ZERO
	number.position = Vector2(0.0, BUBBLE_Y + (0.0 if unlocked
			else -6.0))
	number.size = Vector2(NODE_W, 96.0 if not unlocked
			else BUBBLE_D)
	number.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	number.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if not is_current:
		var face: Color = UiKitScript.SKIN_COLORS.get(skin,
				UiKitScript.SKIN_COLORS["blue"])
		_outline_label(number, face.darkened(0.45), 10)
	button.add_child(number)

	if unlocked:
		for star_index in range(3):
			var star := TextureRect.new()
			star.texture = STAR_ICON
			star.modulate = Color(0.98, 0.72, 0.08) \
					if star_index < stars \
					else Color(0.82, 0.86, 0.92)
			star.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			star.custom_minimum_size = Vector2(60.0, 60.0)
			star.position = Vector2(
					NODE_W * 0.5 - 90.0 + float(star_index) * 60.0,
					BUBBLE_Y + BUBBLE_D - 42.0
					+ (0.0 if star_index == 1 else 10.0))
			star.size = Vector2(60.0, 60.0)
			star.stretch_mode = \
					TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			star.mouse_filter = Control.MOUSE_FILTER_IGNORE
			button.add_child(star)
		if tag == "Boss":
			button.add_child(_make_tag_pill(tag,
					UiKitScript.CORAL))
		button.pressed.connect(
				func() -> void: _open_prelevel(level_id))
	else:
		var lock := TextureRect.new()
		lock.texture = LOCK_ICON
		lock.set_anchors_preset(Control.PRESET_TOP_LEFT)
		lock.offset_left = NODE_W * 0.5 - 42.0
		lock.offset_top = BUBBLE_Y + 76.0
		lock.offset_right = NODE_W * 0.5 + 42.0
		lock.offset_bottom = BUBBLE_Y + 160.0
		lock.custom_minimum_size = Vector2.ZERO
		lock.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		lock.stretch_mode = \
				TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		lock.modulate = Color(0.30, 0.36, 0.46)
		lock.mouse_filter = Control.MOUSE_FILTER_IGNORE
		button.add_child(lock)
	return button


## Pulsing ring + bobbing PLAY pill for the next level.
func _make_current_marker() -> Control:
	var marker := Control.new()
	marker.set_anchors_preset(Control.PRESET_FULL_RECT)
	marker.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var ring := Panel.new()
	ring.position = Vector2(NODE_W * 0.5 - 104.0,
			BUBBLE_Y + BUBBLE_D * 0.5 - 104.0)
	ring.size = Vector2(208.0, 208.0)
	ring.pivot_offset = ring.size * 0.5
	var ring_style := StyleBoxFlat.new()
	ring_style.bg_color = Color(0.0, 0.0, 0.0, 0.0)
	ring_style.border_width_left = 11
	ring_style.border_width_top = 11
	ring_style.border_width_right = 11
	ring_style.border_width_bottom = 11
	ring_style.border_color = Color(0.16, 0.78, 0.30)
	ring_style.corner_radius_top_left = 104
	ring_style.corner_radius_top_right = 104
	ring_style.corner_radius_bottom_right = 104
	ring_style.corner_radius_bottom_left = 104
	ring_style.shadow_color = Color(0.03, 0.35, 0.12, 0.45)
	ring_style.shadow_size = 12
	ring_style.shadow_offset = Vector2(0, 5)
	ring.add_theme_stylebox_override("panel", ring_style)
	ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
	marker.add_child(ring)
	var holder := CenterContainer.new()
	holder.position = Vector2(0.0, 0.0)
	holder.size = Vector2(NODE_W, 72.0)
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	marker.add_child(holder)
	var pill := PanelContainer.new()
	var pill_style := UiKitScript.chunky_style("play", false, 31)
	pill_style.content_margin_left = 30
	pill_style.content_margin_right = 30
	pill_style.content_margin_top = 8
	pill_style.content_margin_bottom = 16
	pill.add_theme_stylebox_override("panel", pill_style)
	pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.add_child(pill)
	var marker_row := HBoxContainer.new()
	marker_row.add_theme_constant_override("separation", 6)
	marker_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pill.add_child(marker_row)
	var arrow := TextureRect.new()
	arrow.texture = PLAY_ARROW_ICON
	arrow.custom_minimum_size = Vector2(48.0, 48.0)
	arrow.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	arrow.stretch_mode = \
			TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	arrow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	marker_row.add_child(arrow)
	var label := UiKitScript.make_label("PLAY", 46, Color.WHITE)
	label.autowrap_mode = TextServer.AUTOWRAP_OFF
	label.custom_minimum_size = Vector2.ZERO
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_outline_label(label, Color(0.08, 0.42, 0.14), 8)
	marker_row.add_child(label)
	if not _reduced_motion():
		var ring_tween := ring.create_tween().set_loops()
		ring_tween.set_parallel(true)
		ring_tween.tween_property(ring, "scale",
				Vector2(1.13, 1.13), 0.65) \
				.set_trans(Tween.TRANS_SINE) \
				.set_ease(Tween.EASE_IN_OUT)
		ring_tween.tween_property(ring, "modulate:a", 0.45, 0.65)
		ring_tween.chain().set_parallel(true)
		ring_tween.tween_property(ring, "scale", Vector2.ONE,
				0.65).set_trans(Tween.TRANS_SINE) \
				.set_ease(Tween.EASE_IN_OUT)
		ring_tween.tween_property(ring, "modulate:a", 1.0, 0.65)
		var bob := holder.create_tween().set_loops()
		bob.tween_property(holder, "position:y", -12.0, 0.55) \
				.set_trans(Tween.TRANS_SINE) \
				.set_ease(Tween.EASE_IN_OUT)
		bob.tween_property(holder, "position:y", 0.0, 0.55) \
				.set_trans(Tween.TRANS_SINE) \
				.set_ease(Tween.EASE_IN_OUT)
	return marker


func _make_tag_pill(text: String, colour: Color) -> Control:
	var holder := CenterContainer.new()
	holder.position = Vector2(0.0, NODE_H - 56.0)
	holder.size = Vector2(NODE_W, 56.0)
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var pill := PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = Color(1.0, 1.0, 1.0, 0.95)
	style.border_width_left = 3
	style.border_width_top = 3
	style.border_width_right = 3
	style.border_width_bottom = 3
	style.border_color = Color(0.72, 0.84, 0.96)
	style.corner_radius_top_left = 24
	style.corner_radius_top_right = 24
	style.corner_radius_bottom_right = 24
	style.corner_radius_bottom_left = 24
	style.shadow_color = Color(0.03, 0.20, 0.45, 0.30)
	style.shadow_size = 8
	style.shadow_offset = Vector2(0, 4)
	style.content_margin_left = 22
	style.content_margin_right = 22
	style.content_margin_top = 6
	style.content_margin_bottom = 8
	for state in ["normal", "hover", "pressed", "focus"]:
		pill.add_theme_stylebox_override(state, style)
	holder.add_child(pill)
	var label := UiKitScript.make_label(text, 44, colour)
	label.autowrap_mode = TextServer.AUTOWRAP_OFF
	label.custom_minimum_size = Vector2.ZERO
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pill.add_child(label)
	return holder


## Cached glossy circle faces (500 nodes share ~9 styleboxes).
static func _circle_style(skin: String) -> StyleBoxFlat:
	if _circle_styles.has(skin):
		return _circle_styles[skin]
	var face: Color = Color.WHITE if skin == "white" \
			else UiKitScript.SKIN_COLORS.get(skin,
			UiKitScript.SKIN_COLORS["blue"])
	var style := StyleBoxFlat.new()
	style.bg_color = face
	style.border_width_left = 7
	style.border_width_top = 7
	style.border_width_right = 7
	style.border_width_bottom = 7
	style.border_color = Color.WHITE
	style.corner_radius_top_left = 120
	style.corner_radius_top_right = 120
	style.corner_radius_bottom_right = 120
	style.corner_radius_bottom_left = 120
	style.shadow_color = face.darkened(0.42)
	style.shadow_color.a = 0.55
	style.shadow_size = 6
	style.shadow_offset = Vector2(0, 11)
	style.anti_aliasing = true
	_circle_styles[skin] = style
	return style


## Centre the next level to play in ONE scroll assignment,
## before the fade-in, so opening the map never snaps.
func _position_at_play_target() -> void:
	if _scroll == null:
		UiKitScript.fade_in(_fade, _reduced_motion())
		return
	# Layout needs frames before global positions/scroll
	# range are known; the opaque fade covers the wait.
	await get_tree().process_frame
	await get_tree().process_frame
	if not is_inside_tree():
		return
	var node: Node = find_child(
			"LevelNode%d" % ProgressStoreScript.play_target(),
			true, false)
	if node is Control:
		var view_h: float = get_viewport_rect().size.y
		var node_centre_y: float = node.global_position.y \
				+ node.size.y * 0.5
		var bar: VScrollBar = _scroll.get_v_scroll_bar()
		_scroll.scroll_vertical = int(clampf(
				_scroll.scroll_vertical + node_centre_y
					- view_h * 0.62,
				0.0, maxf(bar.max_value - bar.page, 0.0)))
	UiKitScript.fade_in(_fade, _reduced_motion())

func _start_level(level_id: int) -> void:
	if _transitioning:
		return
	if not ProgressStoreScript.can_start_level():
		var economy: RefCounted = ProgressStoreScript.economy()
		_show_message("Out of lives",
				"Next life in %s.\nWinning a level refunds its life."
				% EconomyScript.format_countdown(
						economy.seconds_to_next_life(
								ProgressStoreScript.now_unix())))
		return
	ProgressStoreScript.selected_level = level_id
	_go_to_scene(GAME_SCENE)


func _go_to_scene(scene_path: String) -> void:
	if _transitioning:
		return
	_transitioning = true
	UiKitScript.fade_out_then(_fade, _reduced_motion(), func() -> void:
		get_tree().change_scene_to_file(scene_path))


func _build_message_popup() -> void:
	_message_popup = UiKitScript.make_popup(Vector2(820.0, 640.0))
	add_child(_message_popup["root"])
	var box: VBoxContainer = _message_popup["box"]
	_message_title = UiKitScript.make_label("", 60)
	box.add_child(_message_title)
	_message_body = UiKitScript.make_label("", 42)
	box.add_child(_message_body)
	var ok := UiKitScript.make_3d_button("OK", "play", 52, 130.0)
	ok.pressed.connect(func() -> void:
		UiKitScript.hide_popup(_message_popup))
	box.add_child(ok)


func _show_message(title: String, body: String) -> void:
	_message_title.text = title
	_message_body.text = body
	UiKitScript.show_popup(_message_popup, _reduced_motion())


## Dotted trail behind the nodes, drawn through bubble centres:
## white dots with a soft navy halo so the path stays visible
## against sky, clouds and hills alike.
class _Trail:
	extends Control
	var node_count: int = 0
	var centre_x: float = 496.0

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _point_at(t: float) -> Vector2:
		var offset: Vector2 = MapLogicScript.curve_offset(t)
		return Vector2(centre_x + offset.x,
				offset.y * Y_SCALE + 14.0 + BUBBLE_Y
				+ BUBBLE_D * 0.5)

	func _draw() -> void:
		if node_count <= 0:
			return
		# Sample the continuous sine curve densely (every
		# 1/12 node) so the ribbon bends smoothly through
		# the nodes in a winding S, never straight diagonals.
		# The curve runs half a node past both ends so the
		# road flows into and out of the world section.
		var points := PackedVector2Array()
		var steps_per_node: int = 12
		var total_steps: int = (node_count - 1) \
				* steps_per_node + steps_per_node
		for step in range(total_steps + 1):
			var t: float = -0.5 + float(step) \
					/ float(steps_per_node)
			points.append(_point_at(t))
		# Thick winding purple path (reference): dark edge,
		# purple body, soft inner sheen, light centre dashes.
		draw_polyline(points, Color(0.30, 0.12, 0.62),
				118.0, true)
		draw_circle(points[0], 59.0, Color(0.30, 0.12, 0.62))
		draw_circle(points[points.size() - 1], 59.0,
				Color(0.30, 0.12, 0.62))
		draw_polyline(points, Color(0.55, 0.30, 0.95),
				100.0, true)
		draw_circle(points[0], 50.0, Color(0.55, 0.30, 0.95))
		draw_circle(points[points.size() - 1], 50.0,
				Color(0.55, 0.30, 0.95))
		draw_polyline(points, Color(0.66, 0.44, 1.0, 0.55),
				62.0, true)
		# Light dashes along the centre line, spaced by arc
		# length so they stay even through the bends.
		var travelled: float = 0.0
		var next_dash: float = 46.0
		for index in range(1, points.size()):
			travelled += points[index].distance_to(
					points[index - 1])
			if travelled >= next_dash:
				draw_circle(points[index], 10.0,
						Color(1.0, 1.0, 1.0, 0.55))
				next_dash += 92.0

