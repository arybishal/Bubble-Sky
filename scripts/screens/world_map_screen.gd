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
		"res://assets/art/home/home_bg.png")
const CLOUD_TEXTURE: Texture2D = preload(
		"res://assets/art/home/cloud.png")
const COIN_ICON: Texture2D = preload(
		"res://assets/art/home/icon_coin.png")
const HEART_ICON: Texture2D = preload(
		"res://assets/art/home/icon_heart.png")
const STAR_ICON: Texture2D = preload(
		"res://assets/art/home/icon_star.png")
const STAR_GREY_ICON: Texture2D = preload(
		"res://assets/art/home/icon_star_grey.png")
const BUBBLE_TEXTURES: Array[Texture2D] = [
	preload("res://assets/art/bubbles/bubble_blue.png"),
	preload("res://assets/art/bubbles/bubble_green.png"),
	preload("res://assets/art/bubbles/bubble_orange.png"),
	preload("res://assets/art/bubbles/bubble_purple.png"),
	preload("res://assets/art/bubbles/bubble_red.png"),
	preload("res://assets/art/bubbles/bubble_yellow.png"),
]
const HOME_SCENE: String = "res://scenes/screens/home.tscn"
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


func _ready() -> void:
	_audio = get_node_or_null("/root/AudioManager")
	ProgressStoreScript.ensure_loaded(_audio)
	if _audio != null:
		_audio.play_music()
	_build()
	# Layout needs a frame before the scroll range is known.
	_scroll_to_play_target.call_deferred()
	_scroll_chips_to_current.call_deferred()
	_fade = UiKitScript.make_fade_overlay(true)
	add_child(_fade)
	UiKitScript.fade_in(_fade, _reduced_motion())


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

	box.add_child(_make_header())
	box.add_child(_make_wallet_row())

	var existing_ids: Array = \
			LevelLoaderScript.new().existing_level_ids()
	var worlds: Array = MapLogicScript.load_worlds()
	box.add_child(_make_world_chips(worlds, existing_ids))

	_scroll = UiKitScript.make_scroll(600.0)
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
	UiKitScript.wire_button_press(self, _reduced_motion(),
			func(_button: Button) -> void:
				if _audio != null:
					_audio.play_click())


## Home button top-left; title centred across the whole screen,
## independent of the button (v1.0.4 fix: title was off-centre).
func _make_header() -> Control:
	var header := Control.new()
	header.custom_minimum_size = Vector2(0.0, 118.0)
	var title := UiKitScript.make_label("World Map", 80,
			Color.WHITE)
	title.autowrap_mode = TextServer.AUTOWRAP_OFF
	title.custom_minimum_size = Vector2.ZERO
	title.anchor_right = 1.0
	title.anchor_bottom = 1.0
	title.offset_left = 0.0
	title.offset_top = 0.0
	title.offset_right = 0.0
	title.offset_bottom = 0.0
	title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	title.add_theme_color_override("font_outline_color",
			Color(0.03, 0.28, 0.62))
	title.add_theme_constant_override("outline_size", 14)
	title.add_theme_color_override("font_shadow_color",
			Color(0.02, 0.18, 0.45, 0.6))
	title.add_theme_constant_override("shadow_offset_y", 7)
	header.add_child(title)
	var back := UiKitScript.make_3d_button("< Home", "orange",
			46, 112.0)
	back.custom_minimum_size = Vector2(252.0, 112.0)
	back.size = Vector2(252.0, 112.0)
	back.pressed.connect(func() -> void: _go_to_scene(HOME_SCENE))
	header.add_child(back)
	return header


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
		compact: bool = false) -> PanelContainer:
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
	var icon_px: float = 48.0 if compact else 62.0
	icon_rect.custom_minimum_size = Vector2(icon_px, icon_px)
	icon_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(icon_rect)
	var label := UiKitScript.make_label(text,
			38 if compact else 46, UiKitScript.INK)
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


## Fading "Scroll" chevron pill over the bottom edge; hides once
## the player has scrolled (they no longer need the hint).
func _build_scroll_hint() -> void:
	var holder := CenterContainer.new()
	holder.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	holder.offset_top = -150.0
	holder.offset_bottom = -34.0
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(holder)
	var pill := PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.04, 0.20, 0.48, 0.88)
	style.corner_radius_top_left = 40
	style.corner_radius_top_right = 40
	style.corner_radius_bottom_right = 40
	style.corner_radius_bottom_left = 40
	style.border_width_left = 4
	style.border_width_top = 4
	style.border_width_right = 4
	style.border_width_bottom = 4
	style.border_color = Color(1.0, 1.0, 1.0, 0.85)
	style.content_margin_left = 34
	style.content_margin_right = 34
	style.content_margin_top = 14
	style.content_margin_bottom = 16
	pill.add_theme_stylebox_override("panel", style)
	pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.add_child(pill)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pill.add_child(row)
	var label := UiKitScript.make_label("Scroll", 42, Color.WHITE)
	label.autowrap_mode = TextServer.AUTOWRAP_OFF
	label.custom_minimum_size = Vector2.ZERO
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(label)
	var chevron := _Chevron.new()
	chevron.custom_minimum_size = Vector2(44.0, 30.0)
	chevron.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(chevron)
	_scroll_hint = holder
	if not _reduced_motion():
		var tween := holder.create_tween().set_loops()
		tween.tween_property(holder, "modulate:a", 0.55, 0.7)
		tween.tween_property(holder, "modulate:a", 1.0, 0.7)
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


## Chunky coloured banner: world number bubble, name, readable
## subtitle (white on colour), real world star count pill.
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
			45, Color.WHITE, HORIZONTAL_ALIGNMENT_LEFT)
	_outline_label(title, face.darkened(0.45), 10)
	texts.add_child(title)
	var subtitle := UiKitScript.make_label(
			"%s  -  %s" % [MapLogicScript.level_range_label(world),
					MapLogicScript.mechanic_label(world)], 32,
			Color.WHITE, HORIZONTAL_ALIGNMENT_LEFT)
	_outline_label(subtitle, face.darkened(0.45), 8)
	texts.add_child(subtitle)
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
	var lock := _LockIcon.new()
	lock.custom_minimum_size = Vector2(76.0, 76.0)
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
		_pending_paths.append([path, level_ids])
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


func _populate_path(path: Control, level_ids: Array[int],
		wire: bool = true) -> void:
	var width: float = 992.0
	for index in range(level_ids.size()):
		var level_id: int = level_ids[index]
		var node := _make_level_node(level_id)
		var offset: Vector2 = MapLogicScript.node_offset(index)
		node.position = Vector2(
				width * 0.5 + offset.x - NODE_W * 0.5,
				offset.y * Y_SCALE + 14.0)
		path.add_child(node)
	if not wire:
		return # _build() wires the whole tree once
	UiKitScript.wire_button_press(path, _reduced_motion(),
			func(_button: Button) -> void:
				if _audio != null:
					_audio.play_click())


func _process(_delta: float) -> void:
	if _pending_paths.is_empty():
		set_process(false)
		return
	var entry: Array = _pending_paths.pop_front()
	_populate_path(entry[0], entry[1])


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

	var skin: String = "grey" if not unlocked else ("gold" \
			if is_current else NODE_SKINS[level_id \
			% NODE_SKINS.size()])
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
			star.texture = STAR_ICON if star_index < stars \
					else STAR_GREY_ICON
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
		button.add_child(_make_tag_pill(tag,
				UiKitScript.CORAL if tag == "Boss"
				else UiKitScript.INK))
		button.pressed.connect(
				func() -> void: _start_level(level_id))
	else:
		var lock := _LockIcon.new()
		lock.position = Vector2(NODE_W * 0.5 - 42.0,
				BUBBLE_Y + 76.0)
		lock.size = Vector2(84.0, 84.0)
		lock.mouse_filter = Control.MOUSE_FILTER_IGNORE
		button.add_child(lock)
		button.add_child(_make_tag_pill("LOCKED",
				Color(0.36, 0.42, 0.52)))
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
	holder.size = Vector2(NODE_W, 62.0)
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
	var label := UiKitScript.make_label("> PLAY", 40, Color.WHITE)
	label.autowrap_mode = TextServer.AUTOWRAP_OFF
	label.custom_minimum_size = Vector2.ZERO
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_outline_label(label, Color(0.08, 0.42, 0.14), 8)
	pill.add_child(label)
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
	holder.position = Vector2(0.0, NODE_H - 50.0)
	holder.size = Vector2(NODE_W, 48.0)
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
	pill.add_theme_stylebox_override("panel", style)
	pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.add_child(pill)
	var label := UiKitScript.make_label(text, 32, colour)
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


## Centre the next level to play in the scroll view (task 4.3:
## 100 nodes is a long scroll back to level 1 otherwise).
func _scroll_to_play_target() -> void:
	if _scroll == null:
		return
	var node: Node = find_child(
			"LevelNode%d" % ProgressStoreScript.play_target(),
			true, false)
	if node is Control:
		_scroll.ensure_control_visible(node)
		await get_tree().process_frame
		var view_h: float = get_viewport_rect().size.y
		var node_bottom: float = node.global_position.y \
				+ node.size.y
		if node_bottom > view_h - 190.0:
			var bar: VScrollBar = _scroll.get_v_scroll_bar()
			_scroll.scroll_vertical = int(clampf(
					_scroll.scroll_vertical
					+ node_bottom - (view_h - 190.0) + 30.0,
					0.0, maxf(bar.max_value - bar.page, 0.0)))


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

	func _draw() -> void:
		var previous := Vector2.ZERO
		for index in range(node_count):
			var offset: Vector2 = MapLogicScript.node_offset(index)
			var centre := Vector2(centre_x + offset.x,
					offset.y * Y_SCALE + 14.0 + BUBBLE_Y
					+ BUBBLE_D * 0.5)
			if index > 0:
				var distance: float = previous.distance_to(centre)
				var steps: int = maxi(2, int(distance / 48.0))
				for step in range(1, steps):
					var point: Vector2 = previous.lerp(
							centre, float(step) / float(steps))
					draw_circle(point, 16.0,
							Color(0.05, 0.30, 0.62, 0.38))
					draw_circle(point, 11.0,
							Color(1.0, 1.0, 1.0, 0.95))
			previous = centre


## Drawn padlock (no emoji/lock glyph: Fredoka has none and a
## fallback scan per node is exactly what task 5.3 removed).
class _LockIcon:
	extends Control

	func _draw() -> void:
		var s: float = minf(size.x, size.y)
		var cx: float = size.x * 0.5
		var body := Rect2(cx - s * 0.34, size.y * 0.42,
				s * 0.68, s * 0.52)
		# Shackle.
		draw_arc(Vector2(cx, size.y * 0.44), s * 0.24, PI, TAU,
				24, Color(0.30, 0.36, 0.46), s * 0.11, true)
		# Body with a darker bottom edge.
		draw_rect(Rect2(body.position + Vector2(0, s * 0.05),
				body.size), Color(0.30, 0.36, 0.46))
		draw_rect(body, Color(0.45, 0.52, 0.63))
		draw_rect(Rect2(body.position, Vector2(body.size.x,
				s * 0.10)), Color(0.62, 0.69, 0.79))
		# Keyhole.
		draw_circle(Vector2(cx, size.y * 0.62), s * 0.09,
				Color(0.16, 0.20, 0.28))
		draw_rect(Rect2(cx - s * 0.035, size.y * 0.62,
				s * 0.07, s * 0.16), Color(0.16, 0.20, 0.28))


## Drawn down-chevron for the scroll hint (no glyph needed).
class _Chevron:
	extends Control

	func _draw() -> void:
		var points := PackedVector2Array([
			Vector2(size.x * 0.08, size.y * 0.18),
			Vector2(size.x * 0.5, size.y * 0.72),
			Vector2(size.x * 0.92, size.y * 0.18)])
		draw_polyline(points, Color.WHITE, 10.0, true)
