class_name HomeScreen
extends Control
## Home screen: Bubble Sky title, Play Level N, World Map /
## Shop / Settings buttons (task 3.4; v1.0.3 37-error fix),
## how-to-play popup, pre-level booster pick. Progress,
## economy and settings persist via ProgressStore + SaveSystem
## (user://save.json). Level select lives on the world map.
## Layout respects safe areas; every touch target is >= 96 px.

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
## Design 1 glossy 3D home, v1.0.3 layout fix: procedural art
## from tools/generate_home_3d.py + generate_home_v103.py -
## sky/hills background, centred extruded title, glossy skins
## for primary actions, quiet white secondary buttons.
const BACKGROUND_TEXTURE: Texture2D = preload(
		"res://assets/art/home/home_bg.png")
const TITLE_TEXTURE: Texture2D = preload(
		"res://assets/art/home/title.png")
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
const ICON_MAP: Texture2D = preload(
		"res://assets/art/home/icon_map.png")
const ICON_CART: Texture2D = preload(
		"res://assets/art/home/icon_cart.png")
const ICON_GEAR: Texture2D = preload(
		"res://assets/art/home/icon_gear.png")
const ICON_HELP: Texture2D = preload(
		"res://assets/art/home/icon_help.png")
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
var _prelevel_booster: String = ""
var _coins_label: Label
var _lives_label: Label
var _lives_badge: PanelContainer
var _lives_caption: Label
var _world_label: Label
var _level_label: Label
var _progress_label: Label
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


func _build() -> void:
	# v1.0.3: 37-error home fix. White labelled wallet pills,
	# centred title clear of decoration, one row of whole labelled
	# bubbles, real World/Level/progress card, single Play Level N
	# primary, World Map secondary, quiet Shop/Settings/How to
	# Play, booster tiles with counts, no version footer, hills
	# filling the bottom. Background art is never cropped.
	var background := TextureRect.new()
	background.texture = BACKGROUND_TEXTURE
	background.set_anchors_preset(Control.PRESET_FULL_RECT)
	background.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	background.stretch_mode = TextureRect.STRETCH_SCALE
	background.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(background)
	_build_drifting_clouds()

	var insets: Vector4 = UiKitScript.safe_insets(
			get_viewport_rect().size)
	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override(
			"margin_left", int(maxf(insets.x, 56.0)))
	margin.add_theme_constant_override(
			"margin_right", int(maxf(insets.z, 56.0)))
	margin.add_theme_constant_override(
			"margin_top", int(maxf(insets.y, 56.0)))
	margin.add_theme_constant_override(
			"margin_bottom", int(maxf(insets.w, 40.0)))
	add_child(margin)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 20)
	margin.add_child(box)

	# Wallet pills: icon + value + name. Coins keeps a big plus
	# (opens Shop); lives shows a FULL badge instead of a plus
	# when full, and the refill countdown in its caption.
	var pills := HBoxContainer.new()
	pills.add_theme_constant_override("separation", 28)
	box.add_child(pills)
	_coins_label = _make_wallet_pill(pills, ICON_COIN, "Coins",
			true, func() -> void:
				_refresh_shop()
				UiKitScript.show_popup(_shop_popup,
						_reduced_motion()))
	_lives_label = _make_wallet_pill(pills, ICON_HEART, "Lives",
			false, func() -> void:
				var economy: RefCounted = \
						ProgressStoreScript.economy()
				_show_message("Lives", "%s\nStarting a level "
						% economy.lives_text(
								ProgressStoreScript.now_unix())
						+ "uses 1 life; winning refunds it. "
						+ "Lives refill over time."))

	var title := TextureRect.new()
	title.texture = TITLE_TEXTURE
	title.custom_minimum_size = Vector2(0.0, 400.0)
	title.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	title.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(title)
	_bob(title, 10.0, 2.6, 0.0)

	box.add_child(_build_bubble_row())
	var mid_spacer := Control.new()
	mid_spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	mid_spacer.size_flags_stretch_ratio = 0.45
	mid_spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(mid_spacer)
	box.add_child(_build_level_card())

	var target: int = ProgressStoreScript.play_target()
	var play := UiKitScript.make_3d_button(
			"Play Level %d" % target, "play", 66, 186.0, ICON_PLAY,
			true)
	_play_button = play
	play.pressed.connect(func() -> void:
		_start_level(ProgressStoreScript.play_target()))
	box.add_child(play)
	_pulse_glow(play)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 26)
	box.add_child(row)
	var map_button := UiKitScript.make_3d_button(
			"World Map", "blue", 50, 142.0, ICON_MAP, true)
	map_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	map_button.pressed.connect(func() -> void:
		_go_to_scene(MAP_SCENE))
	row.add_child(map_button)
	var shop_button := UiKitScript.make_quiet_button(
			"Shop", 50, 142.0, ICON_CART, true)
	shop_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	shop_button.pressed.connect(func() -> void:
		_refresh_shop()
		UiKitScript.show_popup(_shop_popup, _reduced_motion()))
	row.add_child(shop_button)

	var row2 := HBoxContainer.new()
	row2.add_theme_constant_override("separation", 26)
	box.add_child(row2)
	var settings_button := UiKitScript.make_quiet_button(
			"Settings", 46, 130.0, ICON_GEAR, true)
	settings_button.size_flags_horizontal = \
			Control.SIZE_EXPAND_FILL
	settings_button.pressed.connect(func() -> void:
		UiKitScript.show_popup(_settings_popup, _reduced_motion()))
	row2.add_child(settings_button)
	var howto := UiKitScript.make_quiet_button(
			"How to Play", 44, 130.0, ICON_HELP, true)
	howto.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	howto.pressed.connect(func() -> void:
		UiKitScript.show_popup(_howto_popup, _reduced_motion()))
	row2.add_child(howto)

	box.add_child(_build_booster_card())
	_refresh_wallet()

	# Tall phones: spare height goes above the hills, so the
	# composition never ends in dead sky.
	var spacer := Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(spacer)

	_stagger_pop_in([play, row, row2])

	_build_howto_popup()
	_build_prelevel_popup()
	_build_confirm_popup()
	_build_settings_popup()
	_build_shop_popup()
	_build_consent_popup()
	_build_privacy_popup()
	_build_update_popup()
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


## One white wallet pill: icon, value over its name, then either
## a big plus button (coins -> Shop) or a FULL badge (lives).
## The whole pill is tappable too. Returns the value label.
func _make_wallet_pill(parent: HBoxContainer, icon: Texture2D,
		caption: String, show_plus: bool,
		on_tap: Callable) -> Label:
	var pill := PanelContainer.new()
	pill.add_theme_stylebox_override("panel",
			UiKitScript.card_style(Color.WHITE, 60))
	pill.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pill.custom_minimum_size = Vector2(0.0, 116.0)
	pill.mouse_filter = Control.MOUSE_FILTER_STOP
	pill.gui_input.connect(func(event: InputEvent) -> void:
		if event is InputEventMouseButton \
				and event.pressed \
				and event.button_index == MOUSE_BUTTON_LEFT:
			on_tap.call())
	parent.add_child(pill)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pill.add_child(row)
	var icon_rect := TextureRect.new()
	icon_rect.texture = icon
	icon_rect.custom_minimum_size = Vector2(88.0, 88.0)
	icon_rect.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	icon_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(icon_rect)
	var texts := VBoxContainer.new()
	texts.add_theme_constant_override("separation", 0)
	texts.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	texts.alignment = BoxContainer.ALIGNMENT_CENTER
	texts.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(texts)
	var label := _plain_label("", 52, UiKitScript.INK,
			HORIZONTAL_ALIGNMENT_LEFT)
	label.custom_minimum_size.x = 0.0
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	texts.add_child(label)
	var caption_label := _plain_label(caption, 30,
			Color(0.36, 0.47, 0.60), HORIZONTAL_ALIGNMENT_LEFT)
	caption_label.custom_minimum_size.x = 0.0
	caption_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	texts.add_child(caption_label)
	if show_plus:
		var plus := Button.new()
		plus.icon = ICON_PLUS
		plus.expand_icon = true
		plus.add_theme_constant_override("icon_max_width", 92)
		plus.flat = true
		plus.focus_mode = Control.FOCUS_NONE
		plus.custom_minimum_size = Vector2(104.0, 104.0)
		plus.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		plus.pressed.connect(on_tap)
		row.add_child(plus)
	else:
		_lives_caption = caption_label
		_lives_badge = PanelContainer.new()
		_lives_badge.add_theme_stylebox_override("panel",
				UiKitScript.card_style(
						Color(0.87, 0.96, 0.89), 30))
		_lives_badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_lives_badge.size_flags_vertical = \
				Control.SIZE_SHRINK_CENTER
		var badge_label := _plain_label("FULL", 30,
				Color(0.10, 0.50, 0.26))
		badge_label.custom_minimum_size.x = 0.0
		badge_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_lives_badge.add_child(badge_label)
		row.add_child(_lives_badge)
	return label


## Five whole game bubbles in one centred row under the title,
## each labelled with its symbol name, bobbing in stagger.
## (Purple moon stays in game; home row is daytime symbols.)
func _build_bubble_row() -> HBoxContainer:
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 28)
	var specs: Array = [
		[0, "Heart"], [1, "Star"], [2, "Leaf"],
		[3, "Drop"], [5, "Sun"],
	]
	for i in range(specs.size()):
		var cell := VBoxContainer.new()
		cell.add_theme_constant_override("separation", 2)
		cell.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(cell)
		var holder := Control.new()
		holder.custom_minimum_size = Vector2(156.0, 156.0)
		holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cell.add_child(holder)
		var icon := TextureRect.new()
		icon.texture = BUBBLE_TEXTURES[int(specs[i][0])]
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.custom_minimum_size = Vector2(144.0, 144.0)
		icon.position = Vector2(3.0, 3.0)
		icon.size = Vector2(144.0, 144.0)
		icon.stretch_mode = \
				TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		holder.add_child(icon)
		_bob(icon, 9.0, 2.2 + 0.23 * i, 0.31 * i, 4.0)
		var name_label := _plain_label(
				str(specs[i][1]), 28, Color.WHITE)
		name_label.custom_minimum_size.x = 156.0
		name_label.add_theme_color_override(
				"font_outline_color", Color(0.05, 0.25, 0.55, 0.85))
		name_label.add_theme_constant_override("outline_size", 6)
		name_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cell.add_child(name_label)
	return row


## Real progress card: world name from data/worlds.json, next
## level, its earned stars, completed/total from the save.
func _build_level_card() -> PanelContainer:
	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel",
			UiKitScript.card_style(Color.WHITE, 38))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 20)
	card.add_child(row)
	var texts := VBoxContainer.new()
	texts.add_theme_constant_override("separation", 2)
	texts.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(texts)
	_world_label = _plain_label("", 31,
			Color(0.36, 0.47, 0.60), HORIZONTAL_ALIGNMENT_LEFT)
	_world_label.custom_minimum_size.x = 0.0
	texts.add_child(_world_label)
	_level_label = _plain_label("", 60, UiKitScript.INK,
			HORIZONTAL_ALIGNMENT_LEFT)
	_level_label.custom_minimum_size.x = 0.0
	texts.add_child(_level_label)
	var right := VBoxContainer.new()
	right.add_theme_constant_override("separation", 4)
	row.add_child(right)
	var stars := HBoxContainer.new()
	stars.alignment = BoxContainer.ALIGNMENT_END
	stars.add_theme_constant_override("separation", 6)
	right.add_child(stars)
	_star_icons.clear()
	for i in range(3):
		var star := TextureRect.new()
		star.texture = ICON_STAR
		star.custom_minimum_size = Vector2(54.0, 54.0)
		star.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		star.stretch_mode = \
				TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		star.mouse_filter = Control.MOUSE_FILTER_IGNORE
		stars.add_child(star)
		_star_icons.append(star)
	_progress_label = _plain_label("", 30,
			Color(0.36, 0.47, 0.60), HORIZONTAL_ALIGNMENT_RIGHT)
	_progress_label.custom_minimum_size.x = 0.0
	right.add_child(_progress_label)
	return card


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


## Booster inventory as tappable tiles (icon + name + count
## badge); tapping any tile opens the Shop to view/buy.
func _build_booster_card() -> PanelContainer:
	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel",
			UiKitScript.card_style(Color.WHITE, 38))
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 16)
	card.add_child(box)
	var header := HBoxContainer.new()
	box.add_child(header)
	var heading := _plain_label("Your Boosters", 40,
			UiKitScript.INK, HORIZONTAL_ALIGNMENT_LEFT)
	heading.custom_minimum_size.x = 0.0
	heading.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(heading)
	var hint := _plain_label("Tap to view", 30,
			Color(0.36, 0.47, 0.60), HORIZONTAL_ALIGNMENT_RIGHT)
	hint.custom_minimum_size.x = 0.0
	header.add_child(hint)
	var tiles := HBoxContainer.new()
	tiles.add_theme_constant_override("separation", 18)
	box.add_child(tiles)
	var specs: Array = [
		["rainbow", ICON_RAINBOW], ["bomb", ICON_BOMB],
		["fireball", ICON_FLAME], ["extra_5_shots", ICON_SHOTS],
	]
	for spec in specs:
		var booster: String = spec[0]
		var tile := Button.new()
		tile.focus_mode = Control.FOCUS_NONE
		tile.custom_minimum_size = Vector2(0.0, 196.0)
		tile.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tile.add_theme_stylebox_override("normal",
				UiKitScript.card_style(
						Color(0.91, 0.96, 1.0), 30))
		tile.add_theme_stylebox_override("hover",
				UiKitScript.card_style(
						Color(0.91, 0.96, 1.0), 30))
		tile.add_theme_stylebox_override("pressed",
				UiKitScript.card_style(
						Color(0.82, 0.91, 1.0), 30))
		tile.add_theme_stylebox_override("focus",
				UiKitScript.card_style(
						Color(0.91, 0.96, 1.0), 30))
		tile.pressed.connect(func() -> void:
			_refresh_shop()
			UiKitScript.show_popup(_shop_popup,
					_reduced_motion()))
		tiles.add_child(tile)
		var cell := VBoxContainer.new()
		cell.set_anchors_preset(Control.PRESET_FULL_RECT)
		cell.offset_right = -30.0
		cell.add_theme_constant_override("separation", 2)
		cell.mouse_filter = Control.MOUSE_FILTER_IGNORE
		tile.add_child(cell)
		var icon := TextureRect.new()
		icon.texture = spec[1]
		icon.custom_minimum_size = Vector2(0.0, 96.0)
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = \
				TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cell.add_child(icon)
		var name_label := _plain_label(
				EconomyScript.booster_label(booster), 31,
				UiKitScript.INK)
		name_label.custom_minimum_size.x = 0.0
		name_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cell.add_child(name_label)
		var badge := PanelContainer.new()
		badge.add_theme_stylebox_override("panel",
				UiKitScript.card_style(UiKitScript.INK, 24))
		badge.anchor_left = 1.0
		badge.anchor_right = 1.0
		badge.offset_left = -84.0
		badge.offset_right = -12.0
		badge.offset_top = 10.0
		badge.offset_bottom = 58.0
		badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
		tile.add_child(badge)
		var count_label := _plain_label("", 30,
				Color.WHITE)
		count_label.custom_minimum_size.x = 0.0
		count_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		badge.add_child(count_label)
		_booster_count_labels[booster] = count_label
	return card


## Two small soft clouds drifting in the background layer only
## (added before the UI, fully inside the frame, never over
## title or buttons).
func _build_drifting_clouds() -> void:
	for spec in [[Vector2(24, 232), 220.0, 12.0],
			[Vector2(836, 232), 220.0, -12.0]]:
		var cloud := TextureRect.new()
		cloud.texture = CLOUD_TEXTURE
		cloud.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		cloud.custom_minimum_size = Vector2(spec[1],
				spec[1] * 0.61)
		cloud.position = spec[0]
		cloud.size = Vector2(spec[1], spec[1] * 0.61)
		cloud.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		cloud.modulate.a = 0.45
		cloud.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(cloud)
		if _reduced_motion():
			continue
		var drift: float = spec[2]
		var tween := create_tween().set_loops()
		tween.tween_property(cloud, "position:x",
				cloud.position.x + drift * 4.0, 9.0) \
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


func _build_howto_popup() -> void:
	_howto_popup = UiKitScript.make_popup(Vector2(880.0, 1580.0))
	add_child(_howto_popup["root"])
	var box: VBoxContainer = _howto_popup["box"]
	box.add_child(UiKitScript.make_label("How to play", 64))
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(0.0, 1300.0)
	box.add_child(scroll)
	var lines_box := VBoxContainer.new()
	lines_box.add_theme_constant_override("separation", 26)
	lines_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(lines_box)
	var lines: Array[String] = [
		"Drag to aim — the dotted guide shows the path, "
				+ "including wall bounces.",
		"Release to shoot. Drag below the launcher "
				+ "to cancel a shot for free.",
		"Match 3 or more bubbles of one colour to pop them. "
				+ "Bubbles left hanging will drop for double points.",
		"Tap the NEXT bubble to swap colours, free any time.",
		"Clear every bubble before your shots run out — "
				+ "and keep bubbles above the red danger line.",
		"Goals: rescue marked friends and pop target balloons "
				+ "by popping or dropping their bubbles. The boss "
				+ "loses 1 HP when a bubble next to it pops or drops.",
		"Colours also carry symbols (heart, drop, leaf, star, "
				+ "moon, sun), so colour is never the only clue.",
	]
	lines.append_array(UiLogicScript.special_howto_lines())
	lines.append_array([
		"Boosters (never required to win): Rainbow is a wild "
				+ "bubble, Bomb explodes a tapped bubble and its "
				+ "neighbours, Fireball ploughs through bubbles, "
				+ "+5 Shots adds shots - even to continue after "
				+ "running out.",
		"Win coins for first completions and new stars. "
				+ "Boosters use your inventory first, then coins. "
				+ "You always confirm before spending.",
		"Starting a level uses 1 life; winning refunds it. "
				+ "Lives refill over time (see Home).",
	])
	for line in lines:
		var label := UiKitScript.make_label(line, 36, UiKitScript.INK,
				HORIZONTAL_ALIGNMENT_LEFT)
		lines_box.add_child(label)
	var close := UiKitScript.make_button("Got it!", 48, 120.0)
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
	UiKitScript.show_popup(_prelevel_popup, _reduced_motion())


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
		if _lives_caption != null:
			_lives_caption.text = "Lives" if full else \
					"Lives · +1 in %s" % \
					EconomyScript.format_countdown(
							economy.seconds_to_next_life(now))
	for booster in _booster_count_labels.keys():
		(_booster_count_labels[booster] as Label).text = \
				"×%d" % economy.count(booster)
	if _play_button != null:
		var play_label := _play_button.get_node_or_null(
				"CenterContainer/HBoxContainer/CenteredLabel") \
				as Label
		if play_label != null:
			play_label.text = "Play Level %d" % \
					ProgressStoreScript.play_target()
	if _level_label != null:
		var target: int = ProgressStoreScript.play_target()
		_world_label.text = _world_name(target)
		_level_label.text = "Level %d" % target
		_progress_label.text = "%d / %d levels" % [
				ProgressStoreScript.highest_completed,
				ProgressStoreScript.total_levels()]
		var earned: int = ProgressStoreScript.stars_for(target)
		for i in range(_star_icons.size()):
			(_star_icons[i] as TextureRect).texture = \
					ICON_STAR if i < earned else ICON_STAR_GREY

func _build_prelevel_popup() -> void:
	# Owner-approved popup reference, same-to-same as Godot 2D
	# allows: tan chunky panel + bunting (UiKit), floating goal
	# bubble top-left, extruded-style "Level" + big green number,
	# blue goal pill, side-by-side booster cards with check badge,
	# purple watch-ad pill, huge green Start, grey Cancel.
	# Bounce pop-in/out via UiKit (off under reduced motion).
	_prelevel_popup = UiKitScript.make_popup(Vector2(880.0, 1360.0))
	add_child(_prelevel_popup["root"])
	var box: VBoxContainer = _prelevel_popup["box"]
	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 10)
	box.add_child(header)
	_prelevel_icon = TextureRect.new()
	_prelevel_icon.texture = BUBBLE_TEXTURES[0]
	_prelevel_icon.custom_minimum_size = Vector2(245.0, 245.0)
	_prelevel_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_prelevel_icon.stretch_mode = \
			TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_prelevel_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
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
			"Level", 104, Color(1.0, 0.72, 0.10))
	_prelevel_title.custom_minimum_size.x = 285.0
	_prelevel_title.add_theme_color_override("font_outline_color",
			Color(1.0, 0.72, 0.10))
	_prelevel_title.add_theme_constant_override("outline_size", 10)
	_prelevel_title.add_theme_color_override("font_shadow_color",
			Color(0.78, 0.42, 0.05, 0.9))
	_prelevel_title.add_theme_constant_override("shadow_offset_y", 7)
	title_row.add_child(_prelevel_title)
	_prelevel_number = UiKitScript.make_label(
			"3", 150, Color(0.35, 0.85, 0.25))
	_prelevel_number.custom_minimum_size.x = 130.0
	_prelevel_number.add_theme_color_override("font_outline_color",
			Color(0.35, 0.85, 0.25))
	_prelevel_number.add_theme_constant_override("outline_size", 11)
	_prelevel_number.add_theme_color_override("font_shadow_color",
			Color(0.12, 0.55, 0.18, 0.9))
	_prelevel_number.add_theme_constant_override("shadow_offset_y", 8)
	title_row.add_child(_prelevel_number)
	# Blue goal pill with lifebuoy.
	var goal_pill := PanelContainer.new()
	goal_pill.add_theme_stylebox_override("panel",
			UiKitScript.skin_style("pill", false))
	goal_pill.custom_minimum_size = Vector2(0.0, 104.0)
	header_text.add_child(goal_pill)
	var goal_row := HBoxContainer.new()
	goal_row.alignment = BoxContainer.ALIGNMENT_CENTER
	goal_row.add_theme_constant_override("separation", 16)
	goal_pill.add_child(goal_row)
	var buoy := TextureRect.new()
	buoy.texture = ICON_LIFEBUOY
	buoy.custom_minimum_size = Vector2(78.0, 78.0)
	buoy.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	buoy.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	buoy.mouse_filter = Control.MOUSE_FILTER_IGNORE
	goal_row.add_child(buoy)
	_prelevel_goal_label = UiKitScript.make_label(
			"Rescue", 56, Color.WHITE)
	_prelevel_goal_label.custom_minimum_size.x = 230.0
	_prelevel_goal_label.add_theme_color_override(
			"font_outline_color", Color.WHITE)
	_prelevel_goal_label.add_theme_constant_override("outline_size", 8)
	_prelevel_goal_label.add_theme_color_override("font_shadow_color",
			Color(0.05, 0.22, 0.48, 0.8))
	_prelevel_goal_label.add_theme_constant_override(
			"shadow_offset_y", 5)
	goal_row.add_child(_prelevel_goal_label)
	var star := TextureRect.new()
	star.texture = ICON_STAR
	star.custom_minimum_size = Vector2(72.0, 72.0)
	star.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	star.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	star.mouse_filter = Control.MOUSE_FILTER_IGNORE
	goal_row.add_child(star)

	box.add_child(UiKitScript.make_label(
			"Start with a booster?", 56, Color(0.08, 0.22, 0.48)))
	_prelevel_body = UiKitScript.make_label("", 40,
			Color(0.35, 0.42, 0.55))
	box.add_child(_prelevel_body)

	# Side-by-side booster cards (reference layout).
	var cards := HBoxContainer.new()
	cards.add_theme_constant_override("separation", 24)
	box.add_child(cards)
	var card_specs: Dictionary = {
		"rainbow": ["card_pink", ICON_RAINBOW],
		"fireball": ["card_orange", ICON_FLAME],
	}
	for booster in ["rainbow", "fireball"]:
		var spec: Array = card_specs[booster]
		var button := UiKitScript.make_3d_button(
				"", spec[0], 48, 235.0, spec[1])
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		for state in ["font_color", "font_hover_color",
				"font_pressed_color", "font_focus_color"]:
			button.add_theme_color_override(state,
					Color(0.10, 0.25, 0.55))
		button.add_theme_color_override("font_outline_color",
				Color(0.10, 0.25, 0.55))
		button.add_theme_constant_override("outline_size", 5)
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
	_prelevel_lives_ad_button = UiKitScript.make_3d_button(
			"", "purple", 50, 135.0, ICON_PLAY)
	_prelevel_lives_ad_button.pressed.connect(_on_lives_ad_pressed)
	box.add_child(_prelevel_lives_ad_button)
	var start := UiKitScript.make_3d_button(
			"Start", "play", 84, 195.0, ICON_PLAY)
	start.pressed.connect(_on_prelevel_start)
	box.add_child(start)
	_pulse_glow(start)
	var cancel := UiKitScript.make_3d_button(
			"Cancel", "grey", 52, 125.0)
	cancel.custom_minimum_size.x = 440.0
	cancel.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	cancel.pressed.connect(func() -> void:
		UiKitScript.hide_popup(_prelevel_popup))
	box.add_child(cancel)


func _refresh_prelevel_buttons() -> void:
	var economy: RefCounted = ProgressStoreScript.economy()
	if _prelevel_lives_ad_button != null:
		var ads: RefCounted = ProgressStoreScript.ads_service()
		var show_lives_ad: bool = AdsLogicScript.\
				rewarded_offer_visible(
				ads.is_rewarded_available(),
				AdsLogicScript.PLACEMENT_LIVES, false,
				ProgressStoreScript.config()) \
				and economy.lives_enabled \
				and economy.lives < economy.max_lives
		_prelevel_lives_ad_button.visible = show_lives_ad
		_resize_prelevel_panel(show_lives_ad)
		_prelevel_lives_ad_button.text = \
				"Watch ad - refill lives%s" % \
				(" (Test)" if ads.is_fake_backend() else "")
	for booster in _prelevel_booster_buttons.keys():
		var button: Button = _prelevel_booster_buttons[booster]
		var count: int = economy.count(booster)
		var cost: String = "(x%d)" % count if count > 0 \
				else "(%d coins)" % economy.price(booster)
		var selected: bool = _prelevel_booster == booster
		button.text = "%s\n%s" % [
				EconomyScript.booster_label(booster), cost]
		button.modulate = Color(1.08, 1.05, 1.0) \
				if selected else Color.WHITE
		if _prelevel_checks.has(booster):
			(_prelevel_checks[booster] as TextureRect).texture = \
					ICON_CHECK if selected else ICON_BOX


## Panel hugs content: shorter when the watch-ad row is hidden
## (lives full / no ad), like the reference ending after Cancel.
func _resize_prelevel_panel(show_ad: bool) -> void:
	var height: float = 1360.0 if show_ad else 1215.0
	var panel: PanelContainer = _prelevel_popup["panel"]
	var depth: Panel = _prelevel_popup["depth"]
	var bunting: TextureRect = _prelevel_popup["bunting"]
	var rest: Vector2 = (Vector2(1080.0, 1920.0)
			- Vector2(880.0, height)) * 0.5
	_prelevel_popup["rest_pos"] = rest
	panel.size = Vector2(880.0, height)
	panel.position = rest
	depth.size = Vector2(880.0, height)
	depth.position = rest + Vector2(0.0, 20.0)
	bunting.position = rest + Vector2(-24.0, -34.0)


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
	_confirm_popup = UiKitScript.make_popup(Vector2(820.0, 720.0))
	add_child(_confirm_popup["root"])
	var box: VBoxContainer = _confirm_popup["box"]
	_confirm_title = UiKitScript.make_label("", 60)
	box.add_child(_confirm_title)
	_confirm_body = UiKitScript.make_label("", 42)
	box.add_child(_confirm_body)
	_confirm_ok = UiKitScript.make_button("Confirm", 52, 130.0)
	_confirm_ok.pressed.connect(func() -> void:
		UiKitScript.hide_popup(_confirm_popup)
		var action: Callable = _confirm_action
		_confirm_action = Callable()
		if action.is_valid():
			action.call())
	box.add_child(_confirm_ok)
	var cancel := UiKitScript.make_button("Cancel", 48, 110.0)
	cancel.pressed.connect(func() -> void:
		_confirm_action = Callable()
		UiKitScript.hide_popup(_confirm_popup))
	box.add_child(cancel)


func _show_message(title: String, body: String) -> void:
	_confirm_title.text = title
	_confirm_body.text = body
	_confirm_ok.text = "OK"
	_confirm_action = Callable()
	UiKitScript.show_popup(_confirm_popup, _reduced_motion())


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
	_confirm_ok.text = "Use it"
	_confirm_action = func() -> void:
		var result: Dictionary = economy.acquire(booster)
		ProgressStoreScript.notify_economy_changed()
		if bool(result["ok"]):
			action.call()
		_refresh_wallet()
	UiKitScript.show_popup(_confirm_popup, _reduced_motion())


func _go_to_scene(scene_path: String) -> void:
	if _transitioning:
		return
	_transitioning = true
	UiKitScript.fade_out_then(_fade, _reduced_motion(), func() -> void:
		get_tree().change_scene_to_file(scene_path))


## Full settings (task 3.4): toggles, volume sliders, reset
## progress (confirm), credits, privacy placeholder, version.
## Every change persists immediately via ProgressStore.
func _build_settings_popup() -> void:
	_settings_popup = UiKitScript.make_popup(Vector2(880.0, 1640.0))
	add_child(_settings_popup["root"])
	var box: VBoxContainer = _settings_popup["box"]
	box.add_child(UiKitScript.make_label("Settings", 64))
	box.add_child(UiKitScript.make_settings_grid(_apply_setting))
	box.add_child(_make_volume_row("Music volume",
			"music_volume_db"))
	box.add_child(_make_volume_row("SFX volume",
			"sfx_volume_db"))
	var reset := UiKitScript.make_button(
			"Reset progress", 44, 110.0)
	reset.pressed.connect(func() -> void:
		_confirm_title.text = "Reset progress?"
		_confirm_body.text = "Stars, coins, boosters and lives " \
				+ "go back to a fresh start.\n" \
				+ "Settings are kept. This cannot be undone."
		_confirm_ok.text = "Reset"
		_confirm_action = func() -> void:
			ProgressStoreScript.reset_progress()
			_refresh_wallet()
			_show_message("Done",
					"Progress reset. Fresh sky, fresh start!")
		UiKitScript.show_popup(_confirm_popup, _reduced_motion()))
	box.add_child(reset)
	var credits := UiKitScript.make_label(
			"Credits: original art, music and code made for " \
			+ "Bubble Sky. Fonts Fredoka + Nunito (SIL OFL). " \
			+ "Sound effects from the owner's SFX pack.",
			32, UiKitScript.INK, HORIZONTAL_ALIGNMENT_LEFT)
	box.add_child(credits)
	var privacy := UiKitScript.make_label(
			"Privacy: progress is saved only on this device. "
					+ "Personalized ads, analytics and crash "
					+ "reports are optional and off unless you "
					+ "opt in (policy v%d)."
					% ConsentLogicScript.POLICY_VERSION,
			32, UiKitScript.INK, HORIZONTAL_ALIGNMENT_LEFT)
	box.add_child(privacy)
	var consent_button := UiKitScript.make_button(
			"Privacy & consent choices", 40, 104.0)
	consent_button.pressed.connect(func() -> void:
		UiKitScript.hide_popup(_settings_popup)
		_open_consent_popup())
	box.add_child(consent_button)
	var policy_button := UiKitScript.make_button(
			"View privacy policy", 40, 104.0)
	policy_button.pressed.connect(func() -> void:
		UiKitScript.show_popup(_privacy_popup,
				_reduced_motion()))
	box.add_child(policy_button)
	var update_button := UiKitScript.make_button(
			"Check for updates", 40, 104.0)
	update_button.pressed.connect(func() -> void:
		_update_status_label.text = "Checking for updates..."
		_update_service.check_for_updates(
				ProgressStoreScript.APP_VERSION, true))
	box.add_child(update_button)
	_update_status_label = UiKitScript.make_label(
			"Updates come from GitHub Releases.", 30,
			Color(0.11, 0.18, 0.34, 0.7))
	box.add_child(_update_status_label)
	box.add_child(UiKitScript.make_label(
			"Bubble Sky v%s"
			% ProgressStoreScript.APP_VERSION, 32,
			Color(0.11, 0.18, 0.34, 0.7)))
	var close := UiKitScript.make_button("Close", 48, 120.0)
	close.pressed.connect(func() -> void:
		UiKitScript.hide_popup(_settings_popup))
	box.add_child(close)


func _make_volume_row(label_text: String, key: String) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 20)
	var label := UiKitScript.make_label(label_text, 38,
			UiKitScript.INK, HORIZONTAL_ALIGNMENT_LEFT)
	label.custom_minimum_size.x = 300.0
	row.add_child(label)
	var slider := HSlider.new()
	slider.min_value = -30.0
	slider.max_value = 0.0
	slider.step = 1.0
	slider.value = ProgressStoreScript.get_volume(key)
	slider.custom_minimum_size = Vector2(380.0, 96.0)
	slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	slider.value_changed.connect(func(value: float) -> void:
		ProgressStoreScript.set_volume(key, value)
		if _audio != null:
			if key == "music_volume_db":
				_audio.set_music_volume_db(value)
			else:
				_audio.set_sfx_volume_db(value)
				_audio.play_click())
	row.add_child(UiKitScript.themed(slider))
	return row


## Shop (3.4 + 5.1): boosters with earned coins; coin packs /
## remove ads via BillingService (labelled Test fake while
## billing.test_mode is on, "Coming soon" when unavailable);
## rewarded-coins offer only when an ad is available.
func _build_shop_popup() -> void:
	_shop_popup = UiKitScript.make_popup(Vector2(880.0, 1640.0))
	add_child(_shop_popup["root"])
	var box: VBoxContainer = _shop_popup["box"]
	box.add_child(UiKitScript.make_label("Shop", 64))
	_shop_balance_label = UiKitScript.make_label("", 44,
			Color(0.72, 0.48, 0.05))
	box.add_child(_shop_balance_label)
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(0.0, 1240.0)
	box.add_child(scroll)
	_shop_rows = VBoxContainer.new()
	_shop_rows.add_theme_constant_override("separation", 22)
	_shop_rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(_shop_rows)
	var close := UiKitScript.make_button("Close", 48, 120.0)
	close.pressed.connect(func() -> void:
		UiKitScript.hide_popup(_shop_popup))
	box.add_child(close)


func _refresh_shop() -> void:
	var economy: RefCounted = ProgressStoreScript.economy()
	var billing: RefCounted = ProgressStoreScript.billing_service()
	var ads: RefCounted = ProgressStoreScript.ads_service()
	var test_suffix: String = " (Test)" \
			if billing.is_fake_backend() else ""
	_shop_balance_label.text = "%d coins%s" % [economy.coins,
			"\nTEST MODE — no real money" \
			if billing.is_fake_backend() \
			or ads.is_fake_backend() else ""]
	for child in _shop_rows.get_children():
		child.queue_free()
	# Rewarded coins (5.1): hidden unless an ad is available.
	if AdsLogicScript.rewarded_offer_visible(
			ads.is_rewarded_available(),
			AdsLogicScript.PLACEMENT_COINS, false,
			ProgressStoreScript.config()):
		var coins_ad := UiKitScript.make_button(
				"Watch ad — +%d coins%s" % [
				AdsLogicScript.reward_amount(
						ProgressStoreScript.config(),
						AdsLogicScript.PLACEMENT_COINS),
				" (Test)" if ads.is_fake_backend() else ""],
				44, 120.0)
		coins_ad.pressed.connect(_on_coins_ad_pressed)
		_shop_rows.add_child(coins_ad)
	_shop_rows.add_child(UiKitScript.make_label(
			"Boosters — buy with coins", 42))
	for booster in EconomyScript.BOOSTERS:
		_shop_rows.add_child(_make_booster_shop_row(booster))
	_shop_rows.add_child(UiKitScript.make_label(
			"Coin packs", 42))
	for pack in ShopLogicScript.COIN_PACKS:
		var pack_id: String = str(pack["id"])
		var available: bool = billing.is_available(pack_id)
		var button := UiKitScript.make_button(
				"%s   %s%s" % [
					ShopLogicScript.coin_pack_label(pack),
					str(pack["price_label"]),
					test_suffix if available \
						else "\nComing soon"], 40, 120.0)
		button.disabled = not available
		if available:
			button.pressed.connect(func() -> void:
				_confirm_purchase(pack_id,
						ShopLogicScript.coin_pack_label(pack)))
		_shop_rows.add_child(button)
	_shop_rows.add_child(UiKitScript.make_label(
			"Remove ads", 42))
	var remove_available: bool = billing.is_available("remove_ads") \
			and not ProgressStoreScript.remove_ads
	var remove_ads_text: String = "Remove ads — owned ✓" \
			if ProgressStoreScript.remove_ads else \
			"Remove ads   %s%s" % [
				str(ShopLogicScript.REMOVE_ADS["price_label"]),
				test_suffix if remove_available \
						else "\nComing soon"]
	var remove_ads_button := UiKitScript.make_button(
			remove_ads_text, 40, 120.0)
	remove_ads_button.disabled = not remove_available
	if remove_available:
		remove_ads_button.pressed.connect(func() -> void:
			_confirm_purchase("remove_ads", "Remove ads"))
	_shop_rows.add_child(remove_ads_button)
	var restore := UiKitScript.make_button(
			"Restore purchases%s" % test_suffix, 40, 110.0)
	restore.disabled = not (billing.has_plugin() \
			or billing.is_test_mode())
	restore.pressed.connect(_on_restore_pressed)
	_shop_rows.add_child(restore)
	UiKitScript.wire_button_press(_shop_rows, _reduced_motion(),
			func(_button: Button) -> void:
				if _audio != null:
					_audio.play_click())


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
	_confirm_ok.text = "Buy (Test)" \
			if billing.is_fake_backend() else "Buy"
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
	UiKitScript.show_popup(_confirm_popup, _reduced_motion())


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


func _make_booster_shop_row(booster: String) -> VBoxContainer:
	var economy: RefCounted = ProgressStoreScript.economy()
	var row_box := VBoxContainer.new()
	row_box.add_theme_constant_override("separation", 10)
	row_box.add_child(UiKitScript.make_label(
			"%s x%d - %s" % [
					EconomyScript.booster_label(booster),
					economy.count(booster),
					EconomyScript.booster_description(booster)],
			34, UiKitScript.INK, HORIZONTAL_ALIGNMENT_LEFT))
	var buttons := HBoxContainer.new()
	buttons.add_theme_constant_override("separation", 18)
	row_box.add_child(buttons)
	for count in [1, ShopLogicScript.BUNDLE_COUNT]:
		var price: int = ShopLogicScript.booster_pack_price(
				economy.price(booster), count)
		var button := UiKitScript.make_button(
				"Buy ×%d  %d coins" % [count, price], 40, 110.0)
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.disabled = economy.coins < price
		var buy_count: int = count
		button.pressed.connect(func() -> void:
			_buy_booster(booster, buy_count))
		buttons.add_child(button)
	return row_box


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
func _open_consent_popup() -> void:
	_consent_draft = ProgressStoreScript.consent.duplicate()
	_refresh_consent_toggles()
	UiKitScript.show_popup(_consent_popup, _reduced_motion())


func _refresh_consent_toggles() -> void:
	var labels: Dictionary = {
		"personalized_ads": "Personalized ads",
		"analytics": "Analytics",
		"crash_reports": "Crash reports",
	}
	for key in _consent_toggles.keys():
		var button: Button = _consent_toggles[key]
		button.text = UiLogicScript.toggle_label(
				str(labels[key]),
				bool(_consent_draft.get(key, false)))


func _apply_consent(choices: Dictionary) -> void:
	ProgressStoreScript.set_consent(choices)
	UiKitScript.hide_popup(_consent_popup)


func _build_consent_popup() -> void:
	_consent_popup = UiKitScript.make_popup(
			Vector2(900.0, 1560.0))
	add_child(_consent_popup["root"])
	var box: VBoxContainer = _consent_popup["box"]
	box.add_child(UiKitScript.make_label(
			"Your privacy choices", 58))
	var intro := UiKitScript.make_label(
			"Bubble Sky plays fully offline and saves progress "
			+ "only on this device. These optional features "
			+ "are OFF unless you turn them on. Declining "
			+ "keeps the full game playable.",
			36, UiKitScript.INK, HORIZONTAL_ALIGNMENT_LEFT)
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
		var toggle := UiKitScript.make_button("", 42, 104.0)
		toggle.pressed.connect(func() -> void:
			_consent_draft[key] = not bool(
					_consent_draft.get(key, false))
			_refresh_consent_toggles())
		_consent_toggles[key] = toggle
		box.add_child(toggle)
		box.add_child(UiKitScript.make_label(
				str(row[1]), 32, UiKitScript.INK,
				HORIZONTAL_ALIGNMENT_LEFT))
	var policy := UiKitScript.make_button(
			"Read the privacy policy", 40, 100.0)
	policy.pressed.connect(func() -> void:
		UiKitScript.show_popup(_privacy_popup,
				_reduced_motion()))
	box.add_child(policy)
	var accept := UiKitScript.make_button(
			"Accept all", 46, 116.0)
	accept.pressed.connect(func() -> void:
		_apply_consent(ConsentLogicScript.accept_all(
				ProgressStoreScript.now_unix())))
	box.add_child(accept)
	var save := UiKitScript.make_button(
			"Save my choices", 46, 116.0)
	save.pressed.connect(func() -> void:
		_apply_consent(ConsentLogicScript.make_choice(
				bool(_consent_draft.get(
						"personalized_ads", false)),
				bool(_consent_draft.get("analytics", false)),
				bool(_consent_draft.get(
						"crash_reports", false)),
				ProgressStoreScript.now_unix())))
	box.add_child(save)
	var decline := UiKitScript.make_button(
			"Decline all", 46, 116.0)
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
	box.add_child(UiKitScript.make_label(
			"Privacy policy", 56))
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(0.0, 1280.0)
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = \
			ScrollContainer.SCROLL_MODE_DISABLED
	var text := UiKitScript.make_label(
			PrivacyPolicyTextScript.TEXT, 32,
			UiKitScript.INK, HORIZONTAL_ALIGNMENT_LEFT)
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(text)
	box.add_child(scroll)
	var close := UiKitScript.make_button("Close", 46, 116.0)
	close.pressed.connect(func() -> void:
		UiKitScript.hide_popup(_privacy_popup))
	box.add_child(close)


## GitHub updater UI (owner add-on): popup on newer release,
## download with progress, then Android installer.
func _build_update_popup() -> void:
	_update_popup = UiKitScript.make_popup(Vector2(880.0, 980.0))
	add_child(_update_popup["root"])
	var box: VBoxContainer = _update_popup["box"]
	_update_title = UiKitScript.make_label("Update available", 56)
	box.add_child(_update_title)
	_update_body = UiKitScript.make_label("", 36,
			UiKitScript.INK, HORIZONTAL_ALIGNMENT_LEFT)
	box.add_child(_update_body)
	_update_progress = ProgressBar.new()
	_update_progress.min_value = 0.0
	_update_progress.max_value = 100.0
	_update_progress.value = 0.0
	_update_progress.custom_minimum_size = Vector2(760.0, 64.0)
	_update_progress.visible = false
	box.add_child(UiKitScript.themed(_update_progress))
	_update_action = UiKitScript.make_button(
			"Download & install", 44, 120.0)
	_update_action.pressed.connect(func() -> void:
		_update_action.disabled = true
		_update_progress.visible = true
		_update_progress.value = 0.0
		_update_body.text = "Downloading update..."
		_update_service.download_apk(
				String(_update_info.get("apk_url", "")),
				String(_update_info.get("apk_name", "Bubble-Sky.apk"))))
	box.add_child(_update_action)
	var later := UiKitScript.make_button("Later", 44, 110.0)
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
		UiKitScript.show_popup(_update_popup, _reduced_motion())
	elif _update_status_label != null:
		_update_status_label.text = "You are on the latest version (v%s)." % ProgressStoreScript.APP_VERSION


func _on_update_downloaded(ok: bool, path: String,
		message: String) -> void:
	_update_action.disabled = false
	if not ok:
		_update_body.text = message
		return
	_update_body.text = _update_service.install_apk(path)
