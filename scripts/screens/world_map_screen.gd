class_name WorldMapScreen
extends Control
## World map (task 3.4, levels 1-100 in 4.3): all 10 worlds
## from data/worlds.json in a scrollable list. Worlds whose
## level files exist (1-2 today, 50 nodes each) show a winding
## path of level nodes with stars, goal/special tags and
## sequential locking; the rest are locked cards that open
## automatically as Phase 4 ships their level files
## (MapLogic.world_playable checks file existence, not a
## hard-coded flag). Opens scrolled to the next level to play,
## so a 100-node map never starts at level 1 for a returning
## player.

const UiLogicScript := preload("res://scripts/core/ui_logic.gd")
const MapLogicScript := preload("res://scripts/core/map_logic.gd")
const ProgressStoreScript := preload(
		"res://scripts/game/progress_store.gd")
const UiKitScript := preload("res://scripts/ui/ui_kit.gd")
const LevelLoaderScript := preload(
		"res://scripts/core/level_loader.gd")
const EconomyScript := preload("res://scripts/core/economy.gd")
const BACKGROUND_TEXTURE: Texture2D = preload(
		"res://assets/art/backgrounds/sky_festival.png")
const HOME_SCENE: String = "res://scenes/screens/home.tscn"
const GAME_SCENE: String = "res://scenes/game/game.tscn"
const NODE_SIZE: float = 196.0

var _audio: Node
var _fade: ColorRect
var _message_popup: Dictionary
var _message_title: Label
var _message_body: Label
var _transitioning: bool = false
var _scroll: ScrollContainer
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
	margin.add_theme_constant_override(
			"margin_left", int(maxf(insets.x, 48.0)))
	margin.add_theme_constant_override(
			"margin_right", int(maxf(insets.z, 48.0)))
	margin.add_theme_constant_override(
			"margin_top", int(maxf(insets.y, 56.0)))
	margin.add_theme_constant_override(
			"margin_bottom", int(maxf(insets.w, 48.0)))
	add_child(margin)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 24)
	box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	margin.add_child(box)

	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 24)
	box.add_child(header)
	var back := UiKitScript.make_button("‹ Home", 44, 110.0)
	back.custom_minimum_size.x = 240.0
	back.pressed.connect(func() -> void: _go_to_scene(HOME_SCENE))
	header.add_child(back)
	var title := UiKitScript.make_label("World Map", 72)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(title)

	var economy: RefCounted = ProgressStoreScript.economy()
	box.add_child(UiKitScript.make_label(
			"%d coins    %s" % [economy.coins,
					economy.lives_text(
							ProgressStoreScript.now_unix())],
			42, Color(0.72, 0.48, 0.05)))

	var scroll := ScrollContainer.new()
	_scroll = scroll
	scroll.custom_minimum_size = Vector2(0.0, 1350.0)
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = \
			ScrollContainer.SCROLL_MODE_DISABLED
	box.add_child(scroll)
	var worlds_box := VBoxContainer.new()
	worlds_box.add_theme_constant_override("separation", 36)
	worlds_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(worlds_box)

	var existing_ids: Array = \
			LevelLoaderScript.new().existing_level_ids()
	for world in MapLogicScript.load_worlds():
		worlds_box.add_child(_make_world_section(
				world, existing_ids))

	_build_message_popup()
	UiKitScript.wire_button_press(self, _reduced_motion(),
			func(_button: Button) -> void:
				if _audio != null:
					_audio.play_click())


func _make_world_section(world: Dictionary,
		existing_ids: Array) -> VBoxContainer:
	var section := VBoxContainer.new()
	section.add_theme_constant_override("separation", 16)
	var playable: bool = MapLogicScript.world_playable(
			world, existing_ids)
	section.add_child(UiKitScript.make_label(
			"World %d · %s" % [int(world["id"]),
					str(world["name"])], 56))
	section.add_child(UiKitScript.make_label(
			"%s · %s" % [MapLogicScript.level_range_label(world),
					MapLogicScript.mechanic_label(world)], 38,
			Color(0.11, 0.18, 0.34, 0.8)))
	if not playable:
		var locked := UiKitScript.make_button(
				"Locked - levels coming soon", 42, 130.0)
		locked.disabled = true
		section.add_child(locked)
		return section
	var level_ids: Array[int] = \
			MapLogicScript.playable_levels_in_world(
					world, existing_ids)
	section.add_child(_make_path(level_ids))
	return section


## Winding path of level nodes over a dotted trail.
func _make_path(level_ids: Array[int]) -> Control:
	var path := Control.new()
	var width: float = 984.0
	path.custom_minimum_size = Vector2(width,
			MapLogicScript.path_height(level_ids.size())
			+ NODE_SIZE + 40.0)
	path.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var trail := _Trail.new()
	trail.node_count = level_ids.size()
	trail.centre_x = width * 0.5
	path.add_child(trail)
	if level_ids.has(ProgressStoreScript.play_target()):
		_populate_path(path, level_ids, false)
	else:
		_pending_paths.append([path, level_ids])
	return path


func _populate_path(path: Control, level_ids: Array[int],
		wire: bool = true) -> void:
	var width: float = 984.0
	for index in range(level_ids.size()):
		var level_id: int = level_ids[index]
		var node := _make_level_node(level_id)
		var offset: Vector2 = MapLogicScript.node_offset(index)
		node.position = Vector2(
				width * 0.5 + offset.x - NODE_SIZE * 0.5,
				offset.y + 20.0)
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


func _make_level_node(level_id: int) -> Button:
	var unlocked: bool = ProgressStoreScript.is_unlocked(level_id)
	var stars: int = ProgressStoreScript.stars_for(level_id)
	var level: RefCounted = _loader.load_level_by_id(level_id)
	var goal: String = level.goal if level != null else "clear"
	var tag: String = UiLogicScript.level_tag(
			level.special_types() if level != null else [],
			level.ceiling_drop_every if level != null else 0, goal)
	# ASCII only (task 5.3): symbol/emoji glyphs are missing
	# from Fredoka, so every node paid a system-font fallback
	# scan (~20 ms x 500 nodes = ~10 s map build in the VM).
	var text: String = "%d\n%s\n%s" % [level_id, tag,
			UiLogicScript.star_row_ascii(stars)] if unlocked \
			else "%d\nLocked" % level_id
	var button := UiKitScript.make_button(text, 30, NODE_SIZE)
	button.name = "LevelNode%d" % level_id
	button.custom_minimum_size = Vector2(NODE_SIZE, NODE_SIZE)
	button.size = Vector2(NODE_SIZE, NODE_SIZE)
	button.clip_text = true
	button.disabled = not unlocked
	# Highlight the next level to play.
	if unlocked and level_id == ProgressStoreScript.play_target():
		button.modulate = Color(1.18, 1.08, 0.72)
	if unlocked:
		button.pressed.connect(
				func() -> void: _start_level(level_id))
	return button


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
	var ok := UiKitScript.make_button("OK", 52, 130.0)
	ok.pressed.connect(func() -> void:
		UiKitScript.hide_popup(_message_popup))
	box.add_child(ok)


func _show_message(title: String, body: String) -> void:
	_message_title.text = title
	_message_body.text = body
	UiKitScript.show_popup(_message_popup, _reduced_motion())


## Dotted trail behind the nodes, drawn through node centres.
class _Trail:
	extends Control
	var node_count: int = 0
	var centre_x: float = 492.0

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		set_anchors_preset(Control.PRESET_FULL_RECT)

	func _draw() -> void:
		var previous := Vector2.ZERO
		for index in range(node_count):
			var offset: Vector2 = MapLogicScript.node_offset(index)
			var centre := Vector2(centre_x + offset.x,
					offset.y + 20.0 + NODE_SIZE * 0.5)
			if index > 0:
				var steps: int = 14
				for step in range(steps + 1):
					var point: Vector2 = previous.lerp(
							centre, float(step) / float(steps))
					draw_circle(point, 9.0,
							Color(1.0, 1.0, 1.0, 0.75))
			previous = centre
