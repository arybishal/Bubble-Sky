class_name GameBoard
extends Node2D
## Playable Phase 1 prototype (tasks 1.3-1.5): drag to aim, release
## to shoot, wall bounce, snap, match 3+ to pop, floating bubbles
## drop, limited shots, score/combo/stars, win/lose, current+next
## queue with tap-to-swap. Level select lives on the Home screen
## (task 2.4). Task 2.1 art: glossy symbol bubble textures, sky festival
## background, launcher base and the Bubble Sky theme (Fredoka /
## Nunito). Task 2.2 feel: pooled pop particles (cap 300),
## squash-stretch + ring flash, floating score popups, landing
## squash + neighbour wobble, launcher recoil, aim stretch, swap
## animation, spinning falling bubbles, win confetti + star pop-in,
## lose panel shake, button press scale, subtle micro-shake, and a
## Goal overlays/HUD counter (task 3.1): rescue face, balloon and
## boss crown+HP pips drawn procedurally over marked bubbles; goal
## rules live in core GoalTracker. Special overlays + descending
## ceiling bar/warning (task 3.2): stone/ice/chain/hidden/bomb
## timer/changer/portal drawn procedurally; rules live in core
## SpecialBubbles. Reduced-motion flag (config
## accessibility.reduced_motion) that
## disables shake/heavy particles. Task 2.3 audio/vibration via
## the AudioManager autoload (Music/SFX buses, pooled pops, aim
## stretch, ducking, Android haptics). HUD polish is 2.4.
##
## All rules live in core GameSession; this layer only draws, takes
## input and animates. Aim guide and real shot both call
## Trajectory.simulate() — guide max 2 bounces, shot unlimited.

signal shot_fired(angle: float, color: int)
signal bubble_landed(cell: Vector2i, color: int)
signal bubbles_popped(cells: Array)
signal bubbles_dropped(cells: Array)

const LevelLoaderScript := preload("res://scripts/core/level_loader.gd")
const TrajectoryScript := preload("res://scripts/core/trajectory.gd")
const BubbleTypesScript := preload("res://scripts/core/bubble_types.gd")
const MatchResolverScript := preload(
		"res://scripts/core/match_resolver.gd")
const GameSessionScript := preload("res://scripts/core/game_session.gd")
const FxLogicScript := preload("res://scripts/core/fx_logic.gd")
const UiLogicScript := preload("res://scripts/core/ui_logic.gd")
const ProgressStoreScript := preload(
		"res://scripts/game/progress_store.gd")
const UiKitScript := preload("res://scripts/ui/ui_kit.gd")
const EconomyScript := preload("res://scripts/core/economy.gd")
const AdsLogicScript := preload("res://scripts/core/ads_logic.gd")

# v1.0.4 responsive geometry: width stays 1080 (keep_width),
# height grows on tall phones. HUD space is reserved first, the
# board sits below it, and the shooter + booster bar anchor to
# the real viewport bottom, so no empty band is left over.
# Positions come from _hud_rect()/_board_origin()/_launcher_pos()/
# _next_pos()/_booster_y(), never from fixed 1920 constants.
const DESIGN_W: float = 1080.0
const DESIGN_H: float = 1920.0
const POP_ANIM_SEC: float = 0.34
const SWAP_ANIM_SEC: float = 0.22
const RECOIL_SEC: float = 0.18
const LAND_WOBBLE_SEC: float = 0.38
const POPUP_SEC: float = 0.85
const POPUP_POOL_SIZE: int = 48
const BUBBLE_COLORS: Dictionary = {
	0: Color(0.94, 0.27, 0.31), 1: Color(0.18, 0.50, 0.93),
	2: Color(0.15, 0.68, 0.38), 3: Color(0.95, 0.79, 0.30),
	4: Color(0.61, 0.32, 0.88), 5: Color(0.95, 0.60, 0.29),
}
const FALL_GRAVITY_PX_PER_SEC2: float = 4200.0

# Task 2.1 art (original, tools/generate_art.py). Symbols: red heart,
# blue drop, green leaf, yellow star, purple moon, orange sun.
const BUBBLE_TEXTURES: Dictionary = {
	0: preload("res://assets/art/bubbles/bubble_red.png"),
	1: preload("res://assets/art/bubbles/bubble_blue.png"),
	2: preload("res://assets/art/bubbles/bubble_green.png"),
	3: preload("res://assets/art/bubbles/bubble_yellow.png"),
	4: preload("res://assets/art/bubbles/bubble_purple.png"),
	5: preload("res://assets/art/bubbles/bubble_orange.png"),
}
# v1.0.4: the sky_festival background (bunting, clipped clouds,
# balloon deco that read as target balloons) is no longer drawn
# in gameplay; _draw_sky() paints a clean procedural sky instead.
# R1: the launcher cloud platform is gone too (reference look):
# the shooter bubble floats on the plain sky.
const COIN_TEXTURE: Texture2D = preload(
		"res://assets/art/home/icon_coin.png")
const STAR_TEXTURE: Texture2D = preload(
		"res://assets/art/home/icon_star.png")
const STAR_GREY_TEXTURE: Texture2D = preload(
		"res://assets/art/home/icon_star_grey.png")
const BOOSTER_TEXTURES: Dictionary = {
	"rainbow": preload("res://assets/art/home/icon_rainbow.png"),
	"bomb": preload("res://assets/art/home/icon_bomb.png"),
	"fireball": preload("res://assets/art/home/icon_flame.png"),
	"extra_5_shots": preload("res://assets/art/home/icon_shots.png"),
}
const BOOSTER_SKINS: Dictionary = {
	"rainbow": "purple", "bomb": "red",
	"fireball": "orange", "extra_5_shots": "teal",
}
const UI_THEME: Theme = preload(
		"res://assets/art/ui/bubble_sky_theme.tres")
const INK := Color(0.11, 0.18, 0.34)
# R1 reference-style HUD palette (sampled from the reference
# capture): dark navy header band + score pill, light
# periwinkle aim arrow, indigo shots pill.
const HUD_BAND := Color(0.17, 0.22, 0.36, 0.97)
const HUD_PILL_DARK := Color(0.11, 0.15, 0.27)
const HUD_PILL_EDGE := Color(0.35, 0.42, 0.60)
const AIM_ARROW := Color(0.71, 0.79, 1.0, 0.95)
const SHOTS_PILL := Color(0.30, 0.30, 0.80)

var _session: RefCounted
var _stylebox_cache: Dictionary = {} # task 5.3: no per-frame StyleBoxFlat allocs
var _level_id: int = 1
var _aiming: bool = false
var _aim_angle: float = 0.0 # smoothed, displayed + fired angle
var _aim_target_angle: float = 0.0 # raw pointer angle
var _aim_cancelled: bool = false
var _flying: bool = false
var _flight_points := PackedVector2Array()
var _flight_distance: float = 0.0
var _flight_total: float = 0.0
var _flight_snap_cell := Vector2i(-1, -1)
var _flight_teleports: Array[int] = [] # point indices ending a jump
var _flight_color: int = BubbleTypesScript.BubbleColor.EMPTY
var _status_text: String = "Drag to aim, release to shoot"
# Pop/fall animation state (task 1.4).
var _pop_anims: Array[Dictionary] = []
var _falling: Array[Dictionary] = []
var _resolving: bool = false # input locked while pop/fall animates
# HUD/popups (task 2.4). Popup dicts from UiKit.make_popup.
# R3 pause (owner order 30 Dec 2026): reference style — a strip
# of five icon buttons under the hamburger instead of a centred
# Paused title card; settings/how-to open from the strip.
var _pause_strip: VBoxContainer
var _strip_grabber: ColorRect # transparent tap-catcher under it
var _strip_buttons: Dictionary = {} # name -> Button
var _settings_popup: Dictionary
var _quit_popup: Dictionary
var _aim_tiles: Dictionary = {}
var _colorblind_tile: Button
var _colorblind_state: Label
var _shots_button: Button
var _shots_badge: Label
var _touch_aim_start_x: float = 0.0
var _touch_aim_start_angle: float = 0.0
const BAR_BOOSTERS: Array[String] = ["bomb", "rainbow",
		"fireball"]
var _howto_popup: Dictionary
var _win_popup: Dictionary
var _lose_popup: Dictionary
var _win_title: Label
var _win_score_label: Label
var _win_bonus_label: Label
var _next_level_button: Button
var _lose_title: Label
var _lose_reason_label: Label
var _lose_tip_label: Label
var _lose_score_label: Label
var _paused: bool = false
var _fade: ColorRect
var _transitioning: bool = false
var _hud_font: Font # Fredoka, for drawn HUD numbers/titles
var _body_font: Font # Nunito, for drawn status text
# Task 2.2 effects state. Particles/popups are preallocated pools:
# no per-frame allocation, total particles capped (FxLogic).
var reduced_motion: bool = false
var _particle_cap: int = FxLogicScript.PARTICLE_CAP
var _particles: Array[Dictionary] = []
var _particle_cursor: int = 0
var _popups: Array[Dictionary] = []
var _popup_cursor: int = 0
var _fx_rng := RandomNumberGenerator.new()
var _fx_time: float = 0.0
var _recoil_age: float = 99.0
var _recoil_dir := Vector2.UP
var _swap_age: float = 99.0
var _swap_from_current: int = -1
var _swap_from_next: int = -1
var _land_cell := Vector2i(-1, -1)
var _land_age: float = 99.0
var _wobble: Dictionary = {} # cell -> age
var _shake_strength: float = 0.0
var _shake_age: float = 99.0
var _combo_before_shot: int = 0
# AudioManager autoload node, looked up (not the global identifier)
# so tool/test scripts that load this scene without autoload
# registration still compile and run silently.
var _audio: Node
var _flight_cumulative: Array[float] = [] # distance at each vertex
var _next_bounce_vertex: int = 1
var _panel_base_pos := Vector2.ZERO # lose panel rest position
var _panel_age: float = 99.0
var _panel_won: bool = false
var _star_icons: Array[TextureRect] = []
var _pause_button: Button
var _booster_badges: Dictionary = {} # booster -> badge Label
var _booster_badge_coins: Dictionary = {} # booster -> TextureRect
# Boosters/coins/lives (task 3.3). Economy state lives in
# ProgressStore (in-memory until 3.4); effects in GameSession.
var _booster_buttons: Dictionary = {} # booster -> Button
var _confirm_popup: Dictionary
var _confirm_title: Label
var _confirm_body: Label
var _confirm_ok: Button
var _confirm_action: Callable
var _bomb_targeting: bool = false
var _bomb_hover := Vector2i(-1, -1)
var _flight_booster: String = ""
var _win_coins_label: Label
var _lose_extra_button: Button
var _lose_ad_button: Button
var _rewarded_revive_used: bool = false
var _ad_counter_recorded: bool = false
var _lose_retry_button: Button
var _win_recorded: bool = false
var _hud_tick: float = 0.0
# R2 level-start objective card (owner order 30 Dec 2026):
# white sunburst card with the goal title, shown once a level
# loads and dismissed by the first tap (reference style).
var _objective_card: bool = false
var _objective_title: String = ""
var _objective_age: float = 0.0
var _title_font: FontVariation # Fredoka, emboldened (card title)


func _ready() -> void:
	_hud_font = UI_THEME.get_font("font", "Button")
	_body_font = UI_THEME.get_font("font", "Label")
	# R2 card title: Fredoka at display weight, same recipe as
	# UiKit titles, built here so _draw can use draw_string().
	_title_font = FontVariation.new()
	_title_font.base_font = preload("res://assets/fonts/Fredoka.ttf")
	_title_font.variation_opentype = {"wght": 650.0}
	_title_font.variation_embolden = 1.0
	_load_fx_config()
	_init_pools()
	_session = GameSessionScript.new()
	_audio = get_node_or_null("/root/AudioManager")
	# Load persisted progress/settings once (3.4), then honour
	# the player's reduced-motion choice over the config default.
	ProgressStoreScript.ensure_loaded(_audio)
	reduced_motion = ProgressStoreScript.get_setting("reduced_motion")
	if _audio != null: _audio.set_reduced_motion(reduced_motion)
	if _audio != null: _audio.play_music()
	_build_ui()
	get_viewport().size_changed.connect(_relayout)
	call_deferred("_relayout")
	_load_level(clampi(ProgressStoreScript.selected_level, 1,
			ProgressStoreScript.total_levels()))
	_fade = UiKitScript.make_fade_overlay(true)
	var fade_layer := CanvasLayer.new()
	fade_layer.layer = 10
	add_child(fade_layer)
	fade_layer.add_child(_fade)
	UiKitScript.fade_in(_fade, reduced_motion)


## Reduced-motion + particle cap from data/config.json. Settings UI
## (3.4) will flip reduced_motion via set_reduced_motion().
func _load_fx_config() -> void:
	var text: String = FileAccess.get_file_as_string(
			"res://data/config.json")
	var parsed: Variant = JSON.parse_string(text)
	if parsed is Dictionary:
		reduced_motion = FxLogicScript.reduced_motion_from_config(
				parsed)
		_particle_cap = FxLogicScript.particle_cap_from_config(parsed)


func set_reduced_motion(enabled: bool) -> void:
	reduced_motion = enabled
	ProgressStoreScript.set_setting("reduced_motion", enabled)
	if _audio != null: _audio.set_reduced_motion(enabled)
	if enabled:
		_shake_strength = 0.0
	queue_redraw()


func _init_pools() -> void:
	_particles.clear()
	for i in range(FxLogicScript.PARTICLE_CAP):
		_particles.append({"active": false, "pos": Vector2.ZERO,
				"vel": Vector2.ZERO, "age": 0.0, "life": 1.0,
				"size": 6.0, "color": Color.WHITE, "kind": 0,
				"rot": 0.0, "spin": 0.0, "gravity": 0.0})
	_popups.clear()
	for i in range(POPUP_POOL_SIZE):
		_popups.append({"active": false, "pos": Vector2.ZERO,
				"text": "", "age": 0.0, "delay": 0.0,
				"color": Color.WHITE})


## --- v1.0.4 responsive layout -----------------------------------
## keep_width stretch: design width is always 1080, viewport
## height is 1920 on short phones and ~2400 on tall ones. Every
## gameplay position derives from the real height: HUD reserved
## at the top, board directly below it, shooter + booster bar
## anchored to the bottom. Extra height goes to a taller HUD and
## a roomier shooter/aim zone inside the playfield frame.
func _view_h() -> float:
	var h: float = get_viewport_rect().size.y
	return h if h > 600.0 else DESIGN_H


func _extra_h() -> float:
	return maxf(0.0, _view_h() - DESIGN_H)


func _safe_top() -> float:
	var insets: Vector4 = UiKitScript.safe_insets(
			Vector2(DESIGN_W, _view_h()))
	return clampf(insets.y, 18.0, 96.0)


func _safe_bottom() -> float:
	var insets: Vector4 = UiKitScript.safe_insets(
			Vector2(DESIGN_W, _view_h()))
	return clampf(insets.w, 24.0, 64.0)


func _hud_rect() -> Rect2:
	var hud_h: float = 140.0 + minf(_extra_h() * 0.03, 20.0)
	return Rect2(24.0, _safe_top(), DESIGN_W - 48.0, hud_h)


func _board_origin() -> Vector2:
	var hud: Rect2 = _hud_rect()
	# Board top row starts clear below the HUD (never covered);
	# a slice of tall-screen height becomes breathing room here.
	return Vector2(12.0, hud.position.y + hud.size.y + 14.0
			+ minf(_extra_h() * 0.04, 24.0))


func _booster_h() -> float:
	return 176.0


## Reserved banner-ad strip at the very bottom (reference
## layout). No fake install ad: a plain reserved area until
## a real banner unit is wired; test ads stay in popups.
func _banner_h() -> float:
	return 148.0


func _booster_y() -> float:
	return _view_h() - _safe_bottom() - _banner_h() \
			- _booster_h() - 14.0


func _launcher_pos() -> Vector2:
	return Vector2(500.0, _booster_y() - 148.0)


func _next_pos() -> Vector2:
	return Vector2(856.0, _booster_y() - 148.0)


## Re-anchor controls (and the grid, preserving ceiling drops)
## when the viewport height changes, e.g. rotation/foldable.
func _relayout() -> void:
	var hud: Rect2 = _hud_rect()
	if _pause_button != null:
		# R1 reference layout: hamburger menu top-left, not a
		# pause button on the right.
		_pause_button.position = Vector2(
				hud.position.x + 4.0, hud.position.y + 6.0)
		_pause_button.size = Vector2(108.0, 104.0)
	if _pause_strip != null:
		# R3: icon strip hangs under the hamburger on the left
		# edge, over the live board (no dim, like the reference).
		_pause_strip.position = Vector2(
				hud.position.x + 4.0, hud.position.y + 124.0)
	var margin: float = 28.0
	var gap: float = 16.0
	var btn_w: float = (DESIGN_W - margin * 2.0 - gap * 2.0) / 3.0
	for i in range(BAR_BOOSTERS.size()):
		var booster: String = BAR_BOOSTERS[i]
		if _booster_buttons.has(booster):
			var button: Button = _booster_buttons[booster]
			button.position = Vector2(
					margin + float(i) * (btn_w + gap), _booster_y())
			button.size = Vector2(btn_w, _booster_h())
	if _shots_button != null:
		var launcher := _launcher_pos()
		_shots_button.position = Vector2(launcher.x - 208.0,
				launcher.y + 32.0)
		_shots_button.size = Vector2(140.0, 92.0)
		if _shots_badge != null:
			_shots_badge.position = Vector2(96.0, -20.0)
			_shots_badge.size = Vector2(64.0, 56.0)
	for popup in [_settings_popup, _quit_popup, _howto_popup,
			_win_popup, _lose_popup, _confirm_popup]:
		if popup != null and not popup.is_empty() \
				and popup.has("_panel_size"):
			_centre_popup(popup, popup["_panel_size"])
	if _session != null and _session.grid != null \
			and not _flying and not _resolving:
		_session.board_origin = _board_origin()
		_session.grid.origin = _session.board_origin + Vector2(
				0.0, float(_session.grid.ceiling_drops)
				* _session.grid.row_height())
	queue_redraw()


## UiKit labels autowrap with a 640px minimum width; title-row /
## switch-row labels get minimum width 0, which makes their
## minimum HEIGHT explode and stretches the whole popup panel
## past the screen. Turn autowrap off inside popups (body text
## re-enables it in its builder).
func _fix_popup_labels(node: Node) -> void:
	for child in node.get_children():
		if child is Label:
			var label := child as Label
			# Wide-minimum labels are body text: keep wrapping.
			if label.custom_minimum_size.x < 600.0:
				label.autowrap_mode = TextServer.AUTOWRAP_OFF
			# Labels with custom_minimum_size.x == 0 (UiKit
			# title/switch rows) report a huge minimum height
			# while the popup is hidden; a sane floor fixes it.
			if label.text.length() > 2 \
					and label.custom_minimum_size.x < 240.0:
				label.custom_minimum_size.x = 240.0
		_fix_popup_labels(child)


## Centre a UiKit popup in the real viewport. UiKit.make_popup
## anchor-centres the panel but assigns position = -size/2;
## Control.position is absolute in parent space, so the panel
## lands half off-screen (seen in v1.0.4 screenshots). Until
## UiKit is fixed, force top-left anchors + an absolute centred
## rest_pos here; show/hide tweens then target the right place
## on both 1920 and tall (2400+) viewports.
func _centre_popup(popup: Dictionary, panel_size: Vector2) -> void:
	popup["_panel_size"] = panel_size
	_fix_popup_labels(popup["box"])
	var rest := Vector2((DESIGN_W - panel_size.x) * 0.5,
			(_view_h() - panel_size.y) * 0.5)
	popup["rest_pos"] = rest
	# Explicit offsets: size/position setters interact with the
	# anchor preset + container minimum size and let the panel
	# balloon to its pre-fix minimum height.
	var panel: PanelContainer = popup["panel"]
	panel.anchor_left = 0.0
	panel.anchor_top = 0.0
	panel.anchor_right = 0.0
	panel.anchor_bottom = 0.0
	panel.offset_left = rest.x
	panel.offset_top = rest.y
	panel.offset_right = rest.x + panel_size.x
	panel.offset_bottom = rest.y + panel_size.y
	var depth: Panel = popup["depth"]
	depth.anchor_left = 0.0
	depth.anchor_top = 0.0
	depth.anchor_right = 0.0
	depth.anchor_bottom = 0.0
	depth.offset_left = rest.x
	depth.offset_top = rest.y + 20.0
	depth.offset_right = rest.x + panel_size.x
	depth.offset_bottom = rest.y + 20.0 + panel_size.y
	var bunting: TextureRect = popup["bunting"]
	bunting.anchor_left = 0.0
	bunting.anchor_top = 0.0
	bunting.anchor_right = 0.0
	bunting.anchor_bottom = 0.0
	bunting.offset_left = rest.x - 24.0
	bunting.offset_top = rest.y - 34.0
	bunting.offset_right = rest.x - 24.0 + panel_size.x + 48.0
	bunting.offset_bottom = rest.y - 34.0 \
			+ (panel_size.x + 48.0) * 80.0 / 920.0


## HUD controls + popups (task 2.4). The HUD numbers themselves
## are drawn in _draw(); Controls here are the pause button and
## the pause / win / lose popups. Level select is on Home.
func _build_ui() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	# R1: blue hamburger menu button top-left (reference layout);
	# it opens the R3 pause strip (five icons down the left
	# edge). The three-bar icon is drawn procedurally so no
	# font glyph is needed.
	_pause_button = UiKitScript.make_3d_button("", "blue",
			44, 104.0, _hamburger_icon(), true)
	_pause_button.pressed.connect(_open_pause)
	layer.add_child(_pause_button)
	_build_booster_bar(layer)
	_build_pause_strip(layer)
	_build_win_popup(layer)
	_build_lose_popup(layer)
	_build_confirm_popup(layer)
	_build_quit_popup(layer)
	_relayout()
	UiKitScript.wire_button_press(layer, reduced_motion,
			func(_button: Button) -> void:
				if _audio != null:
					_audio.play_click())


## Pause strip icons: Google Material Symbols Rounded (filled),
## owner order 30 Dec 2026 — this option only, other screens
## keep their own icons. White glyphs on the chunky buttons;
## source/licence in assets/CREDITS.md (Apache 2.0).
const MATERIAL_MENU: Texture2D = preload(
		"res://assets/art/ui/material/menu.svg")
const MATERIAL_RESTART: Texture2D = preload(
		"res://assets/art/ui/material/restart_alt.svg")
const MATERIAL_SETTINGS: Texture2D = preload(
		"res://assets/art/ui/material/settings.svg")
const MATERIAL_MUSIC: Texture2D = preload(
		"res://assets/art/ui/material/music_note.svg")
const MATERIAL_HELP: Texture2D = preload(
		"res://assets/art/ui/material/help.svg")
const MATERIAL_CLOSE: Texture2D = preload(
		"res://assets/art/ui/material/close.svg")
const MATERIAL_EYE: Texture2D = preload(
		"res://assets/art/ui/material/visibility.svg")
const MATERIAL_TOUCH: Texture2D = preload(
		"res://assets/art/ui/material/touch_app.svg")
const MATERIAL_CROSSHAIR: Texture2D = preload(
		"res://assets/art/ui/material/gps_fixed.svg")
const MATERIAL_DOTTED: Texture2D = preload(
		"res://assets/art/ui/material/aim_dotted.svg")
const MATERIAL_EXIT: Texture2D = preload(
		"res://assets/art/ui/material/exit_to_app.svg")


func _hamburger_icon() -> Texture2D:
	return MATERIAL_MENU


func _strip_icon(key: String) -> Texture2D:
	match key:
		"restart":
			return MATERIAL_RESTART
		"settings":
			return MATERIAL_SETTINGS
		"music":
			return MATERIAL_MUSIC
		"help":
			return MATERIAL_HELP
		_:
			return MATERIAL_EXIT


func _apply_setting(key: String, enabled: bool) -> void:
	match key:
		"music_on":
			if _audio != null: _audio.set_music_on(enabled)
		"sfx_on":
			if _audio != null: _audio.set_sfx_on(enabled)
		"vibration_on":
			if _audio != null: _audio.set_vibration_on(enabled)
		"reduced_motion":
			set_reduced_motion(enabled)


## R3 pause strip (owner order 30 Dec 2026): the reference has
## no dim and no centred Paused card — five icon buttons hang
## under the hamburger on the left edge over the live board. A
## transparent catcher resumes on any tap outside the strip
## (there is no Resume row; the hamburger toggles it too).
func _build_pause_strip(layer: CanvasLayer) -> void:
	_strip_grabber = ColorRect.new()
	_strip_grabber.color = Color(0, 0, 0, 0)
	_strip_grabber.set_anchors_preset(Control.PRESET_FULL_RECT)
	_strip_grabber.mouse_filter = Control.MOUSE_FILTER_STOP
	_strip_grabber.visible = false
	_strip_grabber.gui_input.connect(_on_strip_grabber_input)
	layer.add_child(_strip_grabber)
	_pause_strip = VBoxContainer.new()
	_pause_strip.add_theme_constant_override("separation", 30)
	_pause_strip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_pause_strip.visible = false
	layer.add_child(_pause_strip)
	for spec in [["restart", "play"], ["settings", "blue"],
			["music", "blue"], ["help", "blue"], ["home", "blue"]]:
		var key: String = spec[0]
		var skin: String = spec[1]
		var button := UiKitScript.make_3d_button("", skin, 44,
				104.0, _strip_icon(key), true)
		button.custom_minimum_size = Vector2(108.0, 104.0)
		# Reference tiles are square-ish, tighter than the
		# default chunky radius (which reads as a pill).
		for state in ["normal", "hover", "focus"]:
			button.add_theme_stylebox_override(state,
					UiKitScript.chunky_style(skin, false, 28))
		button.add_theme_stylebox_override("pressed",
				UiKitScript.chunky_style(skin, true, 28))
		button.pressed.connect(_on_strip_pressed.bind(key))
		_pause_strip.add_child(button)
		_strip_buttons[key] = button
	_build_settings_popup(layer)
	_build_howto_popup(layer)
	_refresh_music_icon()


## R3: settings panel behind the strip gear (the old pause card
## embedded this grid; the reference keeps the board clean and
## opens panels from the icons).
## Settings popup (v1.0.9, reference style): blue curved
## header SETTINGS + round X, light panel, CHOOSE AIMING
## tiles (dotted / crosshair / touch, purple = selected),
## COLOR BLIND orange eye tile, then music/sound/vibration/
## reduced-motion switches below. All persisted.
func _build_settings_popup(layer: CanvasLayer) -> void:
	_settings_popup = UiKitScript.make_popup(
			Vector2(880.0, 1480.0))
	_centre_popup(_settings_popup, Vector2(880.0, 1480.0))
	_style_light_panel(_settings_popup)
	var box: VBoxContainer = _settings_popup["box"]
	box.add_theme_constant_override("separation", 22)
	box.add_child(_popup_header("SETTINGS", func() -> void:
			UiKitScript.hide_popup(_settings_popup)))
	box.add_child(_section_label("CHOOSE AIMING:"))
	var tiles := HBoxContainer.new()
	tiles.add_theme_constant_override("separation", 18)
	box.add_child(tiles)
	for spec in [["dotted", "Dotted", MATERIAL_DOTTED],
			["crosshair", "Crosshair", MATERIAL_CROSSHAIR],
			["touch", "Touch", MATERIAL_TOUCH]]:
		var mode: String = spec[0]
		var tile := _option_tile(spec[2], spec[1])
		tile.pressed.connect(func() -> void:
				ProgressStoreScript.set_string_setting(
						"aiming_mode", mode)
				_refresh_settings_tiles()
				queue_redraw())
		tiles.add_child(tile)
		_aim_tiles[mode] = tile
	box.add_child(_section_label("COLOR BLIND:"))
	_colorblind_tile = _option_tile(MATERIAL_EYE,
			"Symbols on bubbles")
	_colorblind_tile.custom_minimum_size = Vector2(0.0, 168.0)
	_colorblind_state = _colorblind_tile.get_node("State") as Label
	_colorblind_tile.pressed.connect(func() -> void:
			ProgressStoreScript.set_setting("color_blind",
					not ProgressStoreScript.get_setting(
					"color_blind"))
			_refresh_settings_tiles()
			queue_redraw())
	box.add_child(_colorblind_tile)
	box.add_child(_section_label("SOUND & FEEL:"))
	box.add_child(UiKitScript.make_settings_grid(_apply_setting))
	layer.add_child(_settings_popup["root"])
	_refresh_settings_tiles()


func _section_label(text: String) -> Label:
	var label := UiKitScript.make_label(text, 46,
			Color(0.10, 0.30, 0.62), HORIZONTAL_ALIGNMENT_LEFT)
	label.autowrap_mode = TextServer.AUTOWRAP_OFF
	label.custom_minimum_size = Vector2.ZERO
	return label


## Blue curved header bar with white bold title + round X.
func _popup_header(title: String, on_close: Callable) -> Control:
	var header := PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.12, 0.48, 0.92)
	style.corner_radius_top_left = 44
	style.corner_radius_top_right = 44
	style.corner_radius_bottom_left = 44
	style.corner_radius_bottom_right = 44
	style.border_width_bottom = 10
	style.border_color = Color(0.06, 0.30, 0.66)
	style.content_margin_left = 36
	style.content_margin_right = 20
	style.content_margin_top = 16
	style.content_margin_bottom = 26
	header.add_theme_stylebox_override("panel", style)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)
	header.add_child(row)
	var label := UiKitScript.make_label(title, 64, Color.WHITE,
			HORIZONTAL_ALIGNMENT_LEFT)
	label.autowrap_mode = TextServer.AUTOWRAP_OFF
	label.custom_minimum_size = Vector2.ZERO
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(label)
	row.add_child(_round_icon_button(MATERIAL_CLOSE, on_close,
			Color(0.90, 0.20, 0.24)))
	return header


func _round_icon_button(icon: Texture2D, on_press: Callable,
		face_color: Color) -> Button:
	var button := Button.new()
	button.custom_minimum_size = Vector2(96.0, 96.0)
	button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	button.focus_mode = Control.FOCUS_NONE
	for state in ["normal", "hover", "pressed", "focus"]:
		var face := StyleBoxFlat.new()
		face.bg_color = face_color.darkened(0.12) \
				if state == "pressed" else face_color
		face.set_corner_radius_all(48)
		face.border_width_left = 5
		face.border_width_top = 5
		face.border_width_right = 5
		face.border_width_bottom = 9
		face.border_color = Color.WHITE
		button.add_theme_stylebox_override(state, face)
	var rect := TextureRect.new()
	rect.texture = icon
	rect.offset_left = 22.0
	rect.offset_top = 22.0
	rect.offset_right = 74.0
	rect.offset_bottom = 74.0
	rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	button.add_child(rect)
	button.pressed.connect(on_press)
	return button


## Option tile: big icon, label under, state badge top-right.
func _option_tile(icon: Texture2D, text: String) -> Button:
	var tile := Button.new()
	tile.custom_minimum_size = Vector2(0.0, 216.0)
	tile.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tile.focus_mode = Control.FOCUS_NONE
	var rect := TextureRect.new()
	rect.texture = icon
	rect.set_anchors_preset(Control.PRESET_CENTER_TOP)
	rect.offset_left = -52.0
	rect.offset_top = 22.0
	rect.offset_right = 52.0
	rect.offset_bottom = 126.0
	rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tile.add_child(rect)
	var label := UiKitScript.make_label(text, 40, UiKitScript.INK)
	label.name = "TileLabel"
	label.autowrap_mode = TextServer.AUTOWRAP_OFF
	label.custom_minimum_size = Vector2.ZERO
	label.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	label.offset_top = -66.0
	label.offset_bottom = -14.0
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tile.add_child(label)
	var state := Label.new()
	state.name = "State"
	state.add_theme_font_size_override("font_size", 34)
	state.add_theme_color_override("font_color", Color.WHITE)
	state.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	state.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	state.anchor_left = 1.0
	state.anchor_right = 1.0
	state.anchor_top = 0.0
	state.anchor_bottom = 0.0
	state.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	state.offset_left = -104.0
	state.offset_top = -14.0
	state.offset_right = 8.0
	state.offset_bottom = 42.0
	state.clip_text = true
	state.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tile.add_child(UiKitScript.themed(state))
	return tile


func _style_tile(tile: Button, selected: bool,
		selected_color: Color) -> void:
	for state in ["normal", "hover", "pressed", "focus"]:
		var face := StyleBoxFlat.new()
		face.bg_color = selected_color if selected \
				else Color.WHITE
		face.set_corner_radius_all(36)
		face.border_width_left = 6 if selected else 4
		face.border_width_top = 6 if selected else 4
		face.border_width_right = 6 if selected else 4
		face.border_width_bottom = 11 if selected else 8
		face.border_color = selected_color.darkened(0.35) \
				if selected else Color(0.72, 0.82, 0.96)
		face.shadow_color = Color(0.05, 0.20, 0.40, 0.25)
		face.shadow_size = 8
		face.shadow_offset = Vector2(0, 5)
		tile.add_theme_stylebox_override(state, face)
	var label := tile.get_node_or_null("TileLabel") as Label
	if label != null:
		label.add_theme_color_override("font_color",
				Color.WHITE if selected else UiKitScript.INK)
	var icon := tile.get_child(0) as TextureRect
	if icon != null:
		icon.modulate = Color.WHITE if selected \
				else Color(0.35, 0.30, 0.75)


func _refresh_settings_tiles() -> void:
	var mode: String = ProgressStoreScript.get_string_setting(
			"aiming_mode", "crosshair")
	for key in _aim_tiles.keys():
		_style_tile(_aim_tiles[key], key == mode,
				Color(0.52, 0.30, 0.92))
	if _colorblind_tile != null:
		var on: bool = ProgressStoreScript.get_setting(
				"color_blind")
		_style_tile(_colorblind_tile, on,
				Color(0.95, 0.52, 0.10))
		if _colorblind_state != null:
			_colorblind_state.text = "ON" if on else "OFF"
			var badge := StyleBoxFlat.new()
			badge.bg_color = Color(0.20, 0.72, 0.28) if on \
					else Color(0.55, 0.60, 0.68)
			badge.set_corner_radius_all(24)
			badge.content_margin_left = 4.0
			badge.content_margin_right = 4.0
			badge.content_margin_top = 2.0
			badge.content_margin_bottom = 2.0
			_colorblind_state.custom_minimum_size = \
					Vector2(112.0, 56.0)
			_colorblind_state.add_theme_stylebox_override(
					"normal", badge)


func _style_light_panel(popup: Dictionary) -> void:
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
	depth_style.bg_color = Color(0.20, 0.42, 0.85)
	depth_style.set_corner_radius_all(52)
	depth_style.shadow_color = Color(0.03, 0.14, 0.36, 0.45)
	depth_style.shadow_size = 26
	depth_style.shadow_offset = Vector2(0, 16)
	depth.add_theme_stylebox_override("panel", depth_style)
	(popup["bunting"] as Control).visible = false


## Quit popup (v1.0.9, reference style): blue header
## QUIT GAME? + X, glossy bubble cluster, sure text, green
## restart tile + red EXIT. EXIT goes to the map; X resumes.
func _build_quit_popup(layer: CanvasLayer) -> void:
	_quit_popup = UiKitScript.make_popup(Vector2(880.0, 900.0))
	_centre_popup(_quit_popup, Vector2(880.0, 900.0))
	_style_light_panel(_quit_popup)
	var box: VBoxContainer = _quit_popup["box"]
	box.add_theme_constant_override("separation", 28)
	box.add_child(_popup_header("QUIT GAME?", func() -> void:
			UiKitScript.hide_popup(_quit_popup)
			_close_pause()))
	var cluster := HBoxContainer.new()
	cluster.alignment = BoxContainer.ALIGNMENT_CENTER
	cluster.add_theme_constant_override("separation", -36)
	box.add_child(cluster)
	for color in [1, 4, 5, 2]:
		var bubble := TextureRect.new()
		bubble.texture = BUBBLE_TEXTURES[color]
		bubble.custom_minimum_size = Vector2(190.0, 190.0)
		bubble.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		bubble.stretch_mode = \
				TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		bubble.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cluster.add_child(bubble)
	var sure := UiKitScript.make_label(
			"ARE YOU SURE YOU WANT TO QUIT?", 46,
			UiKitScript.INK)
	sure.autowrap_mode = TextServer.AUTOWRAP_OFF
	sure.custom_minimum_size = Vector2.ZERO
	box.add_child(sure)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 22)
	box.add_child(row)
	var restart := _option_tile(MATERIAL_RESTART, "Restart")
	restart.custom_minimum_size = Vector2(240.0, 216.0)
	restart.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	_style_tile(restart, true, Color(0.22, 0.72, 0.30))
	restart.pressed.connect(func() -> void:
			UiKitScript.hide_popup(_quit_popup)
			_close_pause()
			_try_load_level(_level_id))
	row.add_child(restart)
	var exit_button := UiKitScript.make_3d_button("EXIT", "red",
			72, 216.0, MATERIAL_EXIT, true)
	exit_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	exit_button.pressed.connect(func() -> void:
			UiKitScript.hide_popup(_quit_popup)
			_go_home())
	row.add_child(exit_button)
	layer.add_child(_quit_popup["root"])


func _show_quit() -> void:
	if _transitioning or not _session.is_playing():
		return
	_paused = true
	_aiming = false
	if _audio != null:
		_audio.stop_aim_stretch()
	_strip_grabber.visible = false
	_pause_strip.visible = false
	UiKitScript.show_popup(_quit_popup, reduced_motion)
	queue_redraw()


## R3: quick in-game how-to behind the strip "?" (Home keeps its
## illustrated version; this is the mid-level reference).
func _build_howto_popup(layer: CanvasLayer) -> void:
	_howto_popup = UiKitScript.make_popup(Vector2(880.0, 1300.0))
	_centre_popup(_howto_popup, Vector2(880.0, 1300.0))
	var box: VBoxContainer = _howto_popup["box"]
	box.add_theme_constant_override("separation", 20)
	box.add_child(UiKitScript.make_title_row("How to Play",
			func() -> void:
				UiKitScript.hide_popup(_howto_popup), 54))
	var scroll := UiKitScript.make_scroll(860.0)
	box.add_child(scroll)
	var lines := VBoxContainer.new()
	lines.add_theme_constant_override("separation", 22)
	lines.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(lines)
	var tips: Array[String] = [
			"Drag to aim — the guide shows the path, wall "
					+ "bounces included. Release to shoot.",
			"Match 3 or more bubbles of one colour to pop "
					+ "them. Hanging bubbles drop for bonus points.",
			"Tap the NEXT bubble to swap colours — free, any time.",
			"Clear the goal before your shots run out."]
	if _session != null and _session.level != null \
			and (_session.level.special_types().size() > 0 \
			or _session.level.ceiling_drop_every > 0):
		tips.append("Special bubbles on this level:")
		for special_line in UiLogicScript.special_howto_lines():
			tips.append(special_line)
	for tip in tips:
		lines.add_child(UiKitScript.make_label(tip, 36,
				UiKitScript.INK, HORIZONTAL_ALIGNMENT_LEFT))
	layer.add_child(_howto_popup["root"])


## Strip button actions (reference icon order: restart, settings,
## music, help, exit-to-home).
func _on_strip_pressed(key: String) -> void:
	match key:
		"restart":
			_close_pause()
			_try_load_level(_level_id)
		"settings":
			_refresh_settings_tiles()
			UiKitScript.show_popup(_settings_popup, reduced_motion)
		"music":
			var on: bool = \
					not ProgressStoreScript.get_setting("music_on")
			ProgressStoreScript.set_setting("music_on", on)
			_apply_setting("music_on", on)
			_refresh_music_icon()
		"help":
			UiKitScript.show_popup(_howto_popup, reduced_motion)
		"home":
			_show_quit()


## Tap outside the strip resumes (the strip has no Resume row).
func _on_strip_grabber_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed \
			and event.button_index == MOUSE_BUTTON_LEFT:
		_close_pause()


## Music icon dims while music is off — the strip's only
## visible feedback for that toggle.
func _refresh_music_icon() -> void:
	if _strip_buttons.has("music"):
		(_strip_buttons["music"] as Button).modulate = \
				Color.WHITE \
				if ProgressStoreScript.get_setting("music_on") \
				else Color(0.55, 0.60, 0.72)


## Win popup (v1.0.4): title row + Close X (goes Home), real star
## icons (gold earned / grey unearned), chunky buttons.
func _build_win_popup(layer: CanvasLayer) -> void:
	_win_popup = UiKitScript.make_popup(Vector2(840.0, 1010.0))
	_centre_popup(_win_popup, Vector2(840.0, 1010.0))
	var box: VBoxContainer = _win_popup["box"]
	var title_row := UiKitScript.make_title_row("Level Complete!",
			func() -> void: _leave_finished_level(_go_home), 60)
	_win_title = title_row.get_child(1)
	box.add_child(title_row)
	var stars_row := HBoxContainer.new()
	stars_row.alignment = BoxContainer.ALIGNMENT_CENTER
	stars_row.add_theme_constant_override("separation", 24)
	box.add_child(stars_row)
	for i in range(3):
		var star := TextureRect.new()
		star.texture = STAR_TEXTURE
		star.custom_minimum_size = Vector2(150.0, 150.0)
		star.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		star.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		star.mouse_filter = Control.MOUSE_FILTER_IGNORE
		stars_row.add_child(star)
		_star_icons.append(star)
	_win_score_label = UiKitScript.make_label("Score: 0", 58)
	box.add_child(_win_score_label)
	_win_bonus_label = UiKitScript.make_label("", 42)
	box.add_child(_win_bonus_label)
	_win_coins_label = UiKitScript.make_label("", 46,
			Color(0.62, 0.40, 0.02))
	box.add_child(_win_coins_label)
	_next_level_button = UiKitScript.make_3d_button(
			"Next Level  ▶", "play", 54, 132.0)
	_next_level_button.pressed.connect(_on_next_level_pressed)
	box.add_child(_next_level_button)
	var replay := UiKitScript.make_3d_button("Replay", "orange",
			48, 112.0)
	replay.pressed.connect(func() -> void:
		_leave_finished_level(func() -> void:
			_try_load_level(_level_id)))
	box.add_child(replay)
	var home := UiKitScript.make_3d_button("Home", "blue", 48, 112.0)
	home.pressed.connect(func() -> void:
		_leave_finished_level(_go_home))
	box.add_child(home)

## Lose popup (v1.0.4): title row + Close X (goes Home), chunky
## colour-coded continue/retry/home buttons.
	layer.add_child(_win_popup["root"])
	_fix_popup_labels(_win_popup["box"])
func _build_lose_popup(layer: CanvasLayer) -> void:
	_lose_popup = UiKitScript.make_popup(Vector2(840.0, 1140.0))
	_centre_popup(_lose_popup, Vector2(840.0, 1140.0))
	var box: VBoxContainer = _lose_popup["box"]
	var title_row := UiKitScript.make_title_row("Level Failed",
			func() -> void: _leave_finished_level(_go_home), 62)
	_lose_title = title_row.get_child(1)
	box.add_child(title_row)
	_lose_reason_label = UiKitScript.make_label("", 44)
	box.add_child(_lose_reason_label)
	_lose_score_label = UiKitScript.make_label("Score: 0", 54)
	box.add_child(_lose_score_label)
	_lose_tip_label = UiKitScript.make_label("", 40)
	box.add_child(_lose_tip_label)
	_lose_extra_button = UiKitScript.make_3d_button(
			"+5 Shots — continue", "gold", 48, 124.0)
	_lose_extra_button.pressed.connect(_on_lose_extra_pressed)
	box.add_child(_lose_extra_button)
	# Rewarded revive (5.1): player choice, hidden when no ad
	# is available or already used this attempt.
	_lose_ad_button = UiKitScript.make_3d_button("", "purple",
			48, 124.0)
	_lose_ad_button.pressed.connect(_on_lose_ad_pressed)
	box.add_child(_lose_ad_button)
	var retry := UiKitScript.make_3d_button("Try Again", "play",
			54, 132.0)
	_lose_retry_button = retry
	retry.pressed.connect(func() -> void:
		_leave_finished_level(func() -> void:
			_try_load_level(_level_id)))
	box.add_child(retry)
	var home := UiKitScript.make_3d_button("Home", "blue", 48, 112.0)
	home.pressed.connect(func() -> void:
		_leave_finished_level(_go_home))
	box.add_child(home)

## Booster bar (v1.0.4): four chunky colour-coded buttons with
## big icons, side margins, and a count/price badge pinned to
## the top-right corner (never a second text line).
	layer.add_child(_lose_popup["root"])
	_fix_popup_labels(_lose_popup["box"])
	_lose_reason_label.autowrap_mode = \
			TextServer.AUTOWRAP_WORD_SMART
	_lose_tip_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
## Booster tiles (v1.0.9, reference style): three big icon
## tiles (bomb / rainbow / fireball) with pink +/count
## badges. +5 Shots lives on the shots pill by the launcher
## (tap it), so all four boosters stay usable.
func _build_booster_bar(layer: CanvasLayer) -> void:
	for booster in BAR_BOOSTERS:
		var key: String = booster
		var button := Button.new()
		button.focus_mode = Control.FOCUS_NONE
		button.pressed.connect(
				func() -> void: _on_booster_pressed(key))
		layer.add_child(button)
		_booster_buttons[key] = button
		var icon := TextureRect.new()
		icon.texture = BOOSTER_TEXTURES[key]
		icon.set_anchors_preset(Control.PRESET_CENTER_TOP)
		icon.offset_left = -58.0
		icon.offset_top = 16.0
		icon.offset_right = 58.0
		icon.offset_bottom = 132.0
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		button.add_child(icon)
		var name_label := Label.new()
		name_label.text = EconomyScript.booster_label(key)
		name_label.add_theme_font_size_override("font_size", 36)
		name_label.add_theme_color_override("font_color",
				UiKitScript.INK)
		name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		name_label.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
		name_label.offset_top = -56.0
		name_label.offset_bottom = -10.0
		name_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		button.add_child(UiKitScript.themed(name_label))
		var badge := _pink_badge()
		button.add_child(badge)
		_booster_badges[key] = badge
	# Shots pill button (+5 Shots booster), drawn pill is in
	# _draw_hud; this transparent button sits over it.
	_shots_button = Button.new()
	_shots_button.focus_mode = Control.FOCUS_NONE
	var empty := StyleBoxEmpty.new()
	for state in ["normal", "hover", "pressed", "focus",
			"disabled"]:
		_shots_button.add_theme_stylebox_override(state, empty)
	_shots_button.pressed.connect(func() -> void:
			_on_booster_pressed("extra_5_shots"))
	layer.add_child(_shots_button)
	_shots_badge = _pink_badge()
	_shots_button.add_child(_shots_badge)
	_booster_buttons["extra_5_shots"] = _shots_button
	_booster_badges["extra_5_shots"] = _shots_badge
	_refresh_booster_bar()


func _pink_badge() -> Label:
	var badge := Label.new()
	badge.add_theme_font_size_override("font_size", 38)
	badge.add_theme_color_override("font_color", Color.WHITE)
	badge.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	badge.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.94, 0.24, 0.55)
	style.border_width_left = 4
	style.border_width_top = 4
	style.border_width_right = 4
	style.border_width_bottom = 4
	style.border_color = Color.WHITE
	style.set_corner_radius_all(30)
	badge.add_theme_stylebox_override("normal", style)
	badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return UiKitScript.themed(badge)


func _refresh_booster_bar() -> void:
	var economy: RefCounted = ProgressStoreScript.economy()
	for booster in _booster_buttons.keys():
		var button: Button = _booster_buttons[booster]
		var badge: Label = _booster_badges.get(booster)
		var count: int = economy.count(booster)
		var state_text: String = ""
		if _session != null and _session.armed_booster == booster:
			state_text = "ON"
		elif booster == EconomyScript.BOOSTER_BOMB \
				and _bomb_targeting:
			state_text = "TAP!"
		if badge != null:
			badge.text = state_text if state_text != "" else (
					"x%d" % count if count > 0 else "+")
			if booster != "extra_5_shots":
				var badge_w: float = maxf(
						badge.get_minimum_size().x, 68.0)
				badge.size = Vector2(badge_w, 58.0)
				badge.position = Vector2(
						button.size.x - badge_w + 12.0, -20.0)
		if booster != "extra_5_shots":
			for state in ["normal", "hover", "pressed", "focus",
					"disabled"]:
				var face := StyleBoxFlat.new()
				face.bg_color = Color(0.90, 0.84, 1.0) \
						if state_text != "" else Color.WHITE
				face.set_corner_radius_all(40)
				face.border_width_left = 7 if state_text != "" else 4
				face.border_width_top = 7 if state_text != "" else 4
				face.border_width_right = 7 if state_text != "" else 4
				face.border_width_bottom = 12 if state_text != "" else 9
				face.border_color = Color(0.48, 0.26, 0.92) \
						if state_text != "" \
						else Color(0.72, 0.82, 0.96)
				face.shadow_color = Color(0.05, 0.20, 0.40, 0.25)
				face.shadow_size = 8
				face.shadow_offset = Vector2(0, 5)
				button.add_theme_stylebox_override(state, face)
		button.disabled = _paused or _transitioning or _flying \
				or _resolving or _session == null \
				or not _session.is_playing()


## Confirm-before-spending popup (task 3.3), shared by booster
## use/buy and the lose-popup continue. Also used as a plain
## message popup (insufficient coins / out of lives).
## v1.0.4: title row + Close X (= Cancel), chunky buttons.
func _build_confirm_popup(layer: CanvasLayer) -> void:
	_confirm_popup = UiKitScript.make_popup(Vector2(840.0, 760.0))
	_centre_popup(_confirm_popup, Vector2(840.0, 760.0))
	var box: VBoxContainer = _confirm_popup["box"]
	var title_row := UiKitScript.make_title_row("",
			_cancel_confirm, 56)
	_confirm_title = title_row.get_child(1)
	box.add_child(title_row)
	_confirm_body = UiKitScript.make_label("", 42)
	box.add_child(_confirm_body)
	_confirm_ok = UiKitScript.make_3d_button("Confirm", "play",
			52, 128.0)
	_confirm_ok.pressed.connect(func() -> void:
		UiKitScript.hide_popup(_confirm_popup)
		var action: Callable = _confirm_action
		_confirm_action = Callable()
		if action.is_valid():
			action.call())
	box.add_child(_confirm_ok)
	var cancel := UiKitScript.make_3d_button("Cancel", "grey",
			48, 112.0)
	cancel.pressed.connect(_cancel_confirm)
	box.add_child(cancel)


	layer.add_child(_confirm_popup["root"])
	_fix_popup_labels(_confirm_popup["box"])
	_confirm_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
func _cancel_confirm() -> void:
	_confirm_action = Callable()
	UiKitScript.hide_popup(_confirm_popup)
	_status_text = "Cancelled — nothing spent"
	queue_redraw()

func _show_message(title: String, body: String) -> void:
	_confirm_title.text = title
	_confirm_body.text = body
	_confirm_ok.text = "OK"
	_confirm_action = Callable()
	UiKitScript.show_popup(_confirm_popup, reduced_motion)


## Ask, then spend (inventory first, else coins), then run
## `action`. Insufficient coins shows a message; nothing is
## spent and no ad is offered (ads are task 5.1).
func _confirm_spend(booster: String, action: Callable) -> void:
	var economy: RefCounted = ProgressStoreScript.economy()
	var label: String = EconomyScript.booster_label(booster)
	if not economy.can_acquire(booster):
		_show_message("Not enough coins",
				"%s costs %d coins. You have %d coins.\nWin levels to earn more coins." % [
						label, economy.price(booster),
						economy.coins])
		return
	_confirm_title.text = "%s %s" % [
			EconomyScript.booster_icon(booster), label]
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
		if bool(result.get("ok", false)):
			ProgressStoreScript.analytics_service()\
					.booster_used(booster, _level_id,
					str(result.get("source", "inventory")))
		ProgressStoreScript.notify_economy_changed()
		if bool(result["ok"]):
			action.call()
		_refresh_booster_bar()
		queue_redraw()
	UiKitScript.show_popup(_confirm_popup, reduced_motion)


func _on_booster_pressed(booster: String) -> void:
	if _paused or _flying or _resolving \
			or not _session.is_playing():
		return
	match booster:
		EconomyScript.BOOSTER_RAINBOW, \
				EconomyScript.BOOSTER_FIREBALL:
			if _session.armed_booster == booster:
				# Disarm before firing: refund to inventory.
				_session.disarm_booster()
				ProgressStoreScript.economy() \
						.refund_to_inventory(booster)
				ProgressStoreScript.notify_economy_changed()
				_status_text = "%s disarmed (refunded)" \
						% EconomyScript.booster_label(booster)
				_refresh_booster_bar()
				queue_redraw()
				return
			if _session.armed_booster != "":
				_status_text = "Disarm %s first" % \
						EconomyScript.booster_label(
								_session.armed_booster)
				queue_redraw()
				return
			_confirm_spend(booster, func() -> void:
				if _session.arm_booster(booster):
					_status_text = "%s armed — drag to aim" \
							% EconomyScript.booster_label(booster)
				else:
					ProgressStoreScript.economy() \
							.refund_to_inventory(booster)
					ProgressStoreScript.notify_economy_changed())
		EconomyScript.BOOSTER_BOMB:
			_bomb_targeting = not _bomb_targeting
			_bomb_hover = Vector2i(-1, -1)
			_status_text = "Tap a bubble to explode it" \
					if _bomb_targeting else "Bomb cancelled"
			_refresh_booster_bar()
			queue_redraw()
		EconomyScript.BOOSTER_EXTRA_SHOTS:
			_confirm_spend(booster, func() -> void:
				if _session.add_extra_shots(
						EconomyScript.EXTRA_SHOTS_AMOUNT):
					_status_text = "+5 shots!"
					if _audio != null: _audio.play_swap())


func _on_lose_extra_pressed() -> void:
	_confirm_spend(EconomyScript.BOOSTER_EXTRA_SHOTS, func() -> void:
		if _session.add_extra_shots(
				EconomyScript.EXTRA_SHOTS_AMOUNT):
			UiKitScript.hide_popup(_lose_popup)
			_status_text = "+5 shots — keep going!"
			if _audio != null: _audio.play_swap()
			_refresh_booster_bar()
			queue_redraw())


## Rewarded revive (5.1): +5 shots ONLY if the ad reward is
## earned; skipped/failed grants nothing. Once per attempt.
func _on_lose_ad_pressed() -> void:
	var ads: RefCounted = ProgressStoreScript.ads_service()
	ProgressStoreScript.analytics_service().ad_event(
			"ad_shown", AdsLogicScript.PLACEMENT_EXTRA_SHOTS,
			{"ad_type": "rewarded",
			"test_mode": ads.is_fake_backend()})
	ads.show_rewarded(AdsLogicScript.PLACEMENT_EXTRA_SHOTS,
			func(result: Dictionary) -> void:
				if bool(result.get("earned", false)) \
						and _session.add_extra_shots(
							AdsLogicScript.reward_amount(
								ProgressStoreScript.config(),
								AdsLogicScript\
										.PLACEMENT_EXTRA_SHOTS)):
					_rewarded_revive_used = true
					# Same attempt continues; a later loss may
					# count for interstitial frequency again.
					_ad_counter_recorded = false
					ProgressStoreScript.record_rewarded_earned()
					ProgressStoreScript.analytics_service()\
							.ad_event("ad_reward_earned",
							AdsLogicScript\
									.PLACEMENT_EXTRA_SHOTS)
					UiKitScript.hide_popup(_lose_popup)
					_status_text = "+5 shots — keep going!"
					if _audio != null: _audio.play_swap()
					_refresh_booster_bar()
				else:
					_show_message("No reward",
							"The ad did not finish, so no "
							+ "extra shots were added.")
				queue_redraw())


## Bomb targeting tap: choose target first, confirm spend
## second, so cancelling never costs anything.
func _on_bomb_target_tapped(pos: Vector2) -> void:
	var cell: Vector2i = _session.grid.pixel_to_cell(pos)
	if not _session.grid.is_occupied(cell) \
			or _session.goal_tracker.is_boss(cell) \
			or _session.specials.type_at(cell) == "portal":
		_bomb_targeting = false
		_status_text = "Bomb cancelled — tap a bubble next time"
		_refresh_booster_bar()
		queue_redraw()
		return
	_confirm_spend(EconomyScript.BOOSTER_BOMB, func() -> void:
		_bomb_targeting = false
		_combo_before_shot = _session.combo
		var result: Dictionary = _session.apply_bomb_booster(cell)
		if bool(result.get("ok", false)):
			_start_resolution_anims(result)
		else:
			ProgressStoreScript.economy().refund_to_inventory(
					EconomyScript.BOOSTER_BOMB)
			ProgressStoreScript.notify_economy_changed()
		_refresh_booster_bar()
		queue_redraw())


func _open_pause() -> void:
	if _transitioning or not _session.is_playing():
		return
	if _paused:
		_close_pause()
		return
	_paused = true
	_aiming = false
	if _audio != null: _audio.stop_aim_stretch()
	# R3: reference strip — no dim, no title card, the board
	# stays live-looking under five icon buttons.
	_refresh_music_icon()
	_strip_grabber.visible = true
	_pause_strip.visible = true
	queue_redraw()


func _close_pause() -> void:
	_paused = false
	if not _settings_popup.is_empty():
		UiKitScript.hide_popup(_settings_popup)
	if not _howto_popup.is_empty():
		UiKitScript.hide_popup(_howto_popup)
	if not _quit_popup.is_empty():
		UiKitScript.hide_popup(_quit_popup)
	_strip_grabber.visible = false
	_pause_strip.visible = false
	queue_redraw()


func _go_home() -> void:
	if _transitioning:
		return
	_transitioning = true
	_paused = false
	if _audio != null: _audio.stop_aim_stretch()
	UiKitScript.fade_out_then(_fade, reduced_motion, func() -> void:
		get_tree().change_scene_to_file(
				"res://scenes/screens/world_map.tscn"))


## Load guarded by lives (task 3.3): a new attempt consumes
## one life; out of lives shows the refill countdown instead.
func _try_load_level(level_id: int) -> void:
	if not ProgressStoreScript.can_start_level():
		var economy: RefCounted = ProgressStoreScript.economy()
		_show_message("Out of lives",
				"Next life in %s.\nWinning a level refunds its life." % EconomyScript.format_countdown(
						economy.seconds_to_next_life(
								ProgressStoreScript.now_unix())))
		return
	_load_level(level_id)


func _load_level(level_id: int) -> void:
	# Consume the attempt's life (refunded on win). Callers
	# that can be refused go through _try_load_level; the
	# initial load was already checked on Home.
	ProgressStoreScript.try_consume_life()
	_win_recorded = false
	_rewarded_revive_used = false
	_ad_counter_recorded = false
	_bomb_targeting = false
	_level_id = level_id
	_flying = false
	_resolving = false
	_aiming = false
	_pop_anims.clear()
	_falling.clear()
	_wobble.clear()
	_land_age = 99.0
	_swap_age = 99.0
	_shake_strength = 0.0
	for particle in _particles:
		particle["active"] = false
	for popup in _popups:
		popup["active"] = false
	_paused = false
	for popup in [_settings_popup, _howto_popup, _win_popup,
			_lose_popup]:
		if not popup.is_empty():
			UiKitScript.hide_popup(popup)
	if _pause_strip != null:
		_pause_strip.visible = false
	if _strip_grabber != null:
		_strip_grabber.visible = false
	var loader: RefCounted = LevelLoaderScript.new()
	var level: RefCounted = loader.load_level_by_id(level_id)
	if level == null:
		_status_text = "Level %d failed to load: %s" \
				% [level_id, str(loader.last_errors)]
		queue_redraw()
		return
	_session.start(level, _board_origin())
	ProgressStoreScript.analytics_service().level_start(
			_level_id, level.world, level.goal)
	# Pre-level booster pick from Home (already paid for).
	if ProgressStoreScript.pending_booster != "":
		_session.arm_booster(ProgressStoreScript.pending_booster)
		ProgressStoreScript.pending_booster = ""
	_refresh_booster_bar()
	_fx_rng.seed = int(level.seed_value) * 7919 + 17
	var goal_progress: Array[int] = _session.goal_tracker.progress(
			_session.grid)
	# R2: the level-start objective card carries the goal line;
	# the status pill stays clear until there is a real message
	# (special notes below still get through once the card goes).
	_status_text = ""
	_objective_title = UiLogicScript.goal_card_title(
			level.goal, goal_progress[1])
	_objective_card = true
	_objective_age = 0.0
	var special_text: String = UiLogicScript.special_instruction(
			level.special_types(), level.ceiling_drop_every)
	if special_text != "":
		# Bottom status is one line: long mixed-special instructions
		# shorten to the mechanic list (how-to has the details).
		if special_text.length() > 72:
			var names: Array[String] = []
			for type in level.special_types():
				names.append(UiLogicScript.special_label(type))
			if level.ceiling_drop_every > 0:
				names.append("Ceiling")
			special_text = " • ".join(names)
			if special_text.length() <= 48:
				special_text = "New: " + special_text \
						+ " — see How to play"
		_status_text = special_text
	queue_redraw()


func _on_next_level_pressed() -> void:
	_leave_finished_level(func() -> void:
		if _level_id < ProgressStoreScript.total_levels():
			_try_load_level(_level_id + 1)
		else:
			_go_home())


## Interstitial gate (5.1): only when LEAVING a finished level
## (never during play), per AdsLogic rules. The action always
## runs afterwards, ad shown or not.
func _leave_finished_level(action: Callable) -> void:
	var finished: bool = _session != null and _session.state \
			in [GameSessionScript.STATE_WON,
					GameSessionScript.STATE_LOST]
	if not finished:
		action.call()
		return
	var ads: RefCounted = ProgressStoreScript.ads_service()
	ads.maybe_show_interstitial({
		"level_id": _level_id,
		"in_level": false,
		"remove_ads": ProgressStoreScript.remove_ads,
		"levels_since_interstitial": int(
				ProgressStoreScript.ad_state.get(
						"levels_since_interstitial", 0)),
	}, func(result: Dictionary) -> void:
		if bool(result.get("shown", false)):
			ProgressStoreScript.record_level_completed_for_ads(
					_level_id, true)
			_status_text = "Test ad shown" \
					if bool(result.get("test_mode", false)) \
					else _status_text
		action.call())


func _on_swap_pressed() -> void:
	if _flying or _resolving or _swap_age < SWAP_ANIM_SEC:
		return
	_swap_from_current = _session.current_color
	_swap_from_next = _session.next_color
	if _session.swap():
		if _audio != null: _audio.play_swap()
		_swap_age = 0.0
		_status_text = "Swapped"
		queue_redraw()


func _process(delta: float) -> void:
	if _paused:
		return # pause popup freezes flight, fx and timers
	_hud_tick += delta
	if _hud_tick >= 0.5:
		_hud_tick = 0.0
		_refresh_booster_bar()
		if _lose_popup != null and not _lose_popup.is_empty() \
				and (_lose_popup["root"] as Control).visible:
			_refresh_lose_buttons()
		queue_redraw() # lives refill countdown stays fresh
	if _aiming:
		var aim_diff: float = _aim_target_angle - _aim_angle
		if absf(aim_diff) < 0.0005:
			_aim_angle = _aim_target_angle
		else:
			_aim_angle += aim_diff \
					* (1.0 - exp(-delta * 22.0))
	_fx_time += delta
	_recoil_age += delta
	_swap_age += delta
	_land_age += delta
	_shake_age += delta
	_panel_age += delta
	if _objective_card:
		_objective_age += delta
		if _objective_age < 0.3:
			queue_redraw() # entrance pop keeps running
	var fx_active: bool = _update_fx(delta)
	if _flying:
		_flight_distance += TrajectoryScript.SHOT_SPEED_PX_PER_SEC * delta
		# Interior polyline vertices are wall bounces: soft tick.
		while _next_bounce_vertex < _flight_cumulative.size() - 1 \
				and _flight_distance \
				>= _flight_cumulative[_next_bounce_vertex]:
			if _audio != null \
					and not _flight_teleports.has(
							_next_bounce_vertex):
				_audio.play_bounce()
			_next_bounce_vertex += 1
		if _flight_distance >= _flight_total:
			_land()
	if _resolving:
		_update_resolution_anims(delta)
	if (_win_popup["root"] as Control).visible \
			or (_lose_popup["root"] as Control).visible:
		_update_panel_anim()
	if _flying or _resolving or fx_active \
			or _swap_age < SWAP_ANIM_SEC \
			or _land_age < LAND_WOBBLE_SEC \
			or _recoil_age < RECOIL_SEC or _aiming:
		queue_redraw()


## Advance pooled particles/popups and wobble timers. Returns true
## while anything is still animating.
func _update_fx(delta: float) -> bool:
	var active: bool = false
	for particle in _particles:
		if not bool(particle["active"]):
			continue
		active = true
		particle["age"] = float(particle["age"]) + delta
		if float(particle["age"]) >= float(particle["life"]):
			particle["active"] = false
			continue
		var vel: Vector2 = particle["vel"]
		vel.y += float(particle["gravity"]) * delta
		vel *= pow(0.35, delta) # soft drag, frame-rate independent
		particle["vel"] = vel
		particle["pos"] = (particle["pos"] as Vector2) + vel * delta
		particle["rot"] = float(particle["rot"]) \
				+ float(particle["spin"]) * delta
	for popup in _popups:
		if not bool(popup["active"]):
			continue
		active = true
		popup["age"] = float(popup["age"]) + delta
		if float(popup["age"]) > float(popup["delay"]) + POPUP_SEC:
			popup["active"] = false
	if not _wobble.is_empty():
		active = true
		var done: Array = []
		for cell in _wobble.keys():
			_wobble[cell] = float(_wobble[cell]) + delta
			if float(_wobble[cell]) >= LAND_WOBBLE_SEC:
				done.append(cell)
		for cell in done:
			_wobble.erase(cell)
	return active


func _active_particle_count() -> int:
	var count: int = 0
	for particle in _particles:
		if bool(particle["active"]):
			count += 1
	return count


## Spawn up to `count` pooled particles; FxLogic enforces the cap.
## kind: 0 droplet, 1 sparkle, 2 confetti.
func _spawn_particles(pos: Vector2, color: Color, count: int,
		speed: float, kind: int, gravity: float) -> void:
	var allowed: int = FxLogicScript.particles_allowed(
			count, _active_particle_count(), _particle_cap)
	for n in range(allowed):
		var particle: Dictionary = _particles[_particle_cursor]
		_particle_cursor = (_particle_cursor + 1) \
				% FxLogicScript.PARTICLE_CAP
		var angle: float = _fx_rng.randf() * TAU
		var magnitude: float = speed * _fx_rng.randf_range(0.25, 1.0)
		particle["active"] = true
		particle["pos"] = pos
		particle["vel"] = Vector2(cos(angle), sin(angle)) * magnitude
		particle["age"] = 0.0
		particle["life"] = _fx_rng.randf_range(0.35, 0.75) \
				if kind != 2 else _fx_rng.randf_range(1.1, 1.9)
		particle["size"] = _fx_rng.randf_range(8.0, 18.0)
		particle["color"] = color
		particle["kind"] = kind
		particle["rot"] = _fx_rng.randf() * TAU
		particle["spin"] = _fx_rng.randf_range(-9.0, 9.0)
		particle["gravity"] = gravity


func _spawn_popup(pos: Vector2, text: String, color: Color,
		delay: float) -> void:
	var popup: Dictionary = _popups[_popup_cursor]
	_popup_cursor = (_popup_cursor + 1) % POPUP_POOL_SIZE
	popup["active"] = true
	popup["pos"] = pos
	popup["text"] = text
	popup["color"] = color
	popup["age"] = 0.0
	popup["delay"] = delay


func _update_resolution_anims(delta: float) -> void:
	var pops_left: Array[Dictionary] = []
	for anim in _pop_anims:
		anim["age"] = float(anim["age"]) + delta
		# Burst particles + ring the moment this bubble's chain
		# delay (40 ms per docs) elapses.
		if not bool(anim.get("burst", false)) \
				and float(anim["age"]) >= float(anim["delay"]):
			anim["burst"] = true
			var color: Color = BUBBLE_COLORS.get(
					int(anim["color"]), Color.WHITE)
			var per_bubble: int = \
					FxLogicScript.particles_per_pop(reduced_motion)
			var droplets: int = per_bubble if reduced_motion \
					else FxLogicScript.POP_DROPLETS_PER_BUBBLE
			_spawn_particles(anim["pos"], color, droplets,
					430.0, 0, 900.0)
			if not reduced_motion:
				_spawn_particles(anim["pos"], Color(1, 1, 1, 0.95),
						FxLogicScript.POP_SPARKLES_PER_BUBBLE,
						300.0, 1, 120.0)
		if float(anim["age"]) < float(anim["delay"]) + POP_ANIM_SEC:
			pops_left.append(anim)
	_pop_anims = pops_left
	var falling_left: Array[Dictionary] = []
	for bubble in _falling:
		bubble["velocity"] = float(bubble["velocity"]) \
				+ FALL_GRAVITY_PX_PER_SEC2 * delta
		var pos: Vector2 = bubble["pos"]
		pos.y += float(bubble["velocity"]) * delta
		pos.x += float(bubble.get("drift", 0.0)) * delta
		bubble["pos"] = pos
		if not reduced_motion:
			bubble["rot"] = float(bubble.get("rot", 0.0)) \
					+ float(bubble.get("spin", 0.0)) * delta
		if pos.y < 1920.0 + 80.0:
			falling_left.append(bubble)
	_falling = falling_left
	if _pop_anims.is_empty() and _falling.is_empty():
		_resolving = false
		_after_resolution()


func _after_resolution() -> void:
	_refresh_booster_bar()
	if _session.state == GameSessionScript.STATE_WON:
		_show_panel(true)
	elif _session.state == GameSessionScript.STATE_LOST:
		_show_panel(false)
	else:
		var progress: Array[int] = _session.goal_tracker.progress(
				_session.grid)
		_status_text = UiLogicScript.goal_hud_text(
				_session.level.goal, progress[0], progress[1],
				_session.grid.bubble_count()) \
				+ " — drag to aim"
	queue_redraw()


## Win/lose popups (task 2.4). Win records in-memory progress
## (unlocks next level, keeps best stars; save is 3.4), confetti
## + star pop-in; lose shows reason + tip with gentle shake and
## desaturated tint. Reduced motion skips confetti/shake.
func _show_panel(won: bool) -> void:
	if not _ad_counter_recorded:
		_ad_counter_recorded = true
		ProgressStoreScript.record_level_completed_for_ads(
				_level_id, false)
		var analytics: RefCounted = \
				ProgressStoreScript.analytics_service()
		if won:
			analytics.level_win(_level_id,
					_session.level.world, _session.level.goal,
					_session.score, _session.stars,
					_session.shots_fired, _session.level.shots)
		else:
			analytics.level_lose(_level_id,
					_session.level.world, _session.level.goal,
					_session.score, _session.lose_reason,
					_session.shots_fired)
	_panel_won = won
	_panel_age = 0.0
	if won:
		var coins_earned: int = 0
		if not _win_recorded:
			_win_recorded = true
			coins_earned = ProgressStoreScript.record_win(
					_level_id, _session.stars)
			ProgressStoreScript.refund_life()
		_win_coins_label.text = "+%d coins  (%d coins)" % [
				coins_earned,
				ProgressStoreScript.economy().coins] \
				if coins_earned > 0 else "%d coins" % \
				ProgressStoreScript.economy().coins
		_win_title.text = UiLogicScript.goal_win_title(
				_session.level.goal, _level_id)
		_win_score_label.text = "Score: %d" % _session.score
		_win_bonus_label.text = "+%d unused-shot bonus" \
				% _session.unused_shot_bonus \
				if _session.unused_shot_bonus > 0 else ""
		_next_level_button.text = "Next Level" \
				if _level_id < ProgressStoreScript.total_levels() \
				else "Home"
		_status_text = "You win!"
		if _audio != null: _audio.play_win()
		for i in range(_star_icons.size()):
			# Earned stars gold, unearned grey — all three slots
			# visible so the goal reads at a glance.
			_star_icons[i].visible = true
			_star_icons[i].texture = STAR_TEXTURE \
					if i < _session.stars else STAR_GREY_TEXTURE
			_star_icons[i].scale = Vector2.ONE
		UiKitScript.show_popup(_win_popup, reduced_motion)
		var palette: Array[Color] = [Color(0.94, 0.27, 0.31),
				Color(0.18, 0.50, 0.93), Color(0.15, 0.68, 0.38),
				Color(0.95, 0.79, 0.30), Color(0.61, 0.32, 0.88)]
		var total: int = FxLogicScript.confetti_count(reduced_motion)
		for n in range(total):
			_spawn_particles(
					Vector2(_fx_rng.randf_range(80.0, 1000.0), -30.0),
					palette[n % palette.size()], 1, 60.0, 2, 520.0)
			# Confetti falls from the top, not bursts outward.
			var particle: Dictionary = _particles[
					(_particle_cursor - 1
					+ FxLogicScript.PARTICLE_CAP)
					% FxLogicScript.PARTICLE_CAP]
			particle["vel"] = Vector2(
					_fx_rng.randf_range(-70.0, 70.0),
					_fx_rng.randf_range(60.0, 220.0))
			particle["size"] = _fx_rng.randf_range(8.0, 15.0)
	else:
		_lose_title.text = UiLogicScript.lose_title(
				_session.lose_reason)
		_lose_reason_label.text = "Level %d — %s" % [_level_id,
				"no shots left" if _session.lose_reason
				== GameSessionScript.LOSE_SHOTS_OUT
				else "a bubble crossed the red line"]
		_lose_score_label.text = "Score: %d" % _session.score
		_lose_tip_label.text = UiLogicScript.goal_lose_tip(
				_session.level.goal, _session.lose_reason)
		_refresh_lose_buttons()
		_status_text = "You lose"
		if _audio != null: _audio.play_lose()
		var panel: PanelContainer = _lose_popup["panel"]
		panel.modulate = Color(0.88, 0.91, 0.97)
		_panel_base_pos = panel.position
		UiKitScript.show_popup(_lose_popup, reduced_motion)
		# show_popup slides from below; shake around the rest pos.
		_panel_base_pos = _lose_popup["rest_pos"]
	queue_redraw()


## Lose popup buttons (task 3.3): +5-shots continue only for
## shots-out losses; Try Again needs a life for the new attempt.
func _refresh_lose_buttons() -> void:
	if _lose_extra_button == null:
		return
	var economy: RefCounted = ProgressStoreScript.economy()
	var shots_out: bool = _session.lose_reason \
			== GameSessionScript.LOSE_SHOTS_OUT
	_lose_extra_button.visible = shots_out
	if shots_out:
		var count: int = economy.count(
				EconomyScript.BOOSTER_EXTRA_SHOTS)
		_lose_extra_button.text = "+5 Shots — continue (%s)" % (
				"×%d" % count if count > 0 else "%d coins" % economy.price(
						EconomyScript.BOOSTER_EXTRA_SHOTS))
		_lose_extra_button.disabled = \
				not economy.can_acquire(
						EconomyScript.BOOSTER_EXTRA_SHOTS)
	if _lose_ad_button != null:
		var ads: RefCounted = ProgressStoreScript.ads_service()
		_lose_ad_button.visible = shots_out \
				and AdsLogicScript.rewarded_offer_visible(
					ads.is_rewarded_available(),
					AdsLogicScript.PLACEMENT_EXTRA_SHOTS,
					_rewarded_revive_used,
					ProgressStoreScript.config())
		_lose_ad_button.text = \
				"Watch ad — +%d shots%s" % [
				AdsLogicScript.reward_amount(
						ProgressStoreScript.config(),
						AdsLogicScript.PLACEMENT_EXTRA_SHOTS),
				" (Test)" if ads.is_fake_backend() else ""]
	var can_retry: bool = ProgressStoreScript.can_start_level()
	_lose_retry_button.disabled = not can_retry
	_lose_retry_button.text = "Try Again" if can_retry else \
			"No lives — next in %s" % EconomyScript.format_countdown(
					economy.seconds_to_next_life(
							ProgressStoreScript.now_unix()))


func _update_panel_anim() -> void:
	if _panel_won:
		for i in range(_star_icons.size()):
			var star: TextureRect = _star_icons[i]
			if not star.visible or i >= _session.stars:
				continue
			star.pivot_offset = star.size * 0.5
			if reduced_motion:
				star.scale = Vector2.ONE
			else:
				var t: float = clampf(
						(_panel_age - 0.15 - float(i) * 0.18) / 0.35,
						0.0, 1.0)
				var s: float = maxf(
						FxLogicScript.ease_out_back(t), 0.001)
				star.scale = Vector2(s, s)
	elif not reduced_motion and _panel_age < 0.45 \
			and _panel_age > UiLogicScript.TRANSITION_SEC:
		var decay: float = 1.0 - _panel_age / 0.45
		(_lose_popup["panel"] as PanelContainer).position = \
				_panel_base_pos + Vector2(
				sin(_panel_age * 55.0) * 10.0 * decay, 0.0)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		if not _quit_popup.is_empty() \
				and (_quit_popup["root"] as Control).visible:
			UiKitScript.hide_popup(_quit_popup)
			_close_pause()
		elif not _settings_popup.is_empty() \
				and (_settings_popup["root"] as Control).visible:
			UiKitScript.hide_popup(_settings_popup)
		elif not _howto_popup.is_empty() \
				and (_howto_popup["root"] as Control).visible:
			UiKitScript.hide_popup(_howto_popup)
		elif _paused:
			_close_pause()
		else:
			_show_quit()
		get_viewport().set_input_as_handled()
		return
	if _paused or _transitioning or _flying or _resolving \
			or not _session.is_playing():
		return
	# Touch reaches here as mouse events (emulate mouse from touch is
	# on by default; emulate touch from mouse is set for desktop).
	if event is InputEventMouseButton \
			and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed and _bomb_targeting:
			_on_bomb_target_tapped(event.position)
			return
		if event.pressed:
			# R2: the first tap hides the objective card and
			# flows straight into the gesture, like the
			# reference (no separate "tap to start" step).
			_dismiss_objective()
			# Tap the next bubble to swap (free, unlimited).
			if event.position.distance_to(_next_pos()) <= 104.0:
				_on_swap_pressed()
				return
			_aim_angle = TrajectoryScript.angle_from_points(
					_launcher_pos(), event.position)
			_touch_aim_start_x = event.position.x
			_touch_aim_start_angle = _aim_angle
			_aiming = true
			_update_aim(event.position)
			if _audio != null: _audio.start_aim_stretch(_aim_angle)
		elif _aiming:
			_aiming = false
			if _audio != null: _audio.stop_aim_stretch()
			if TrajectoryScript.is_cancelled(
					event.position, _launcher_pos()):
				# Cancelled drag spends no shot (session untouched).
				_status_text = "Shot cancelled"
			else:
				_fire()
			queue_redraw()
	elif event is InputEventMouseMotion and _bomb_targeting:
		_bomb_hover = _session.grid.pixel_to_cell(event.position)
		queue_redraw()
	elif event is InputEventMouseMotion and _aiming:
		if ProgressStoreScript.get_string_setting(
				"aiming_mode", "crosshair") == "touch":
			# Touch aiming: horizontal drag steers the angle
			# relative to where the finger started, so the
			# finger never covers the guide.
			_aim_target_angle = clampf(
					_touch_aim_start_angle
					+ (event.position.x - _touch_aim_start_x)
					* 0.0035, -1.31, 1.31)
			_aim_cancelled = TrajectoryScript.is_cancelled(
					event.position, _launcher_pos())
		else:
			_update_aim(event.position)
		if _audio != null: _audio.update_aim_stretch(_aim_angle)
		queue_redraw()


func _update_aim(pointer_pos: Vector2) -> void:
	# Raw pointer angle is the target; _process eases the shown
	# angle toward it (fast, no laggy feel) so the dot line is
	# smooth instead of jittering with finger noise. The shot
	# fires at the smoothed angle the player actually sees.
	_aim_target_angle = TrajectoryScript.angle_from_points(
			_launcher_pos(), pointer_pos)
	if not _aiming:
		_aim_angle = _aim_target_angle
	_aim_cancelled = TrajectoryScript.is_cancelled(
			pointer_pos, _launcher_pos())


func _fire() -> void:
	_combo_before_shot = _session.combo
	_flight_booster = _session.armed_booster
	var color: int = _session.begin_shot()
	if color == BubbleTypesScript.BubbleColor.EMPTY:
		_flight_booster = ""
		return
	var result: Dictionary = TrajectoryScript.simulate_piercing(
			_session.grid, _launcher_pos(), _aim_angle, -1,
			_session.specials) if _flight_booster == "fireball" \
			else TrajectoryScript.simulate(
			_session.grid, _launcher_pos(), _aim_angle, -1,
			_session.specials)
	_refresh_booster_bar()
	_flight_points = result["points"]
	_flight_teleports = result["teleport_segments"]
	_flight_snap_cell = result["snap_cell"]
	_flight_color = color
	_flight_distance = 0.0
	_flight_total = _polyline_length(_flight_points,
			_flight_teleports)
	_flight_cumulative.clear()
	var travelled: float = 0.0
	for i in range(_flight_points.size()):
		if i > 0 and not _flight_teleports.has(i):
			travelled += _flight_points[i - 1].distance_to(
					_flight_points[i])
		_flight_cumulative.append(travelled)
	_next_bounce_vertex = 1
	if _audio != null: _audio.play_shoot()
	_flying = true
	_recoil_age = 0.0
	_recoil_dir = Vector2(sin(_aim_angle), -cos(_aim_angle))
	_status_text = ""
	shot_fired.emit(_aim_angle, _flight_color)
	queue_redraw()


func _land() -> void:
	_flying = false
	if _audio != null: _audio.play_land()
	if _flight_booster == "fireball":
		var fire_result: Dictionary = _session.apply_fireball(
				_flight_points, _flight_teleports)
		_flight_booster = ""
		_start_resolution_anims(fire_result)
		_refresh_booster_bar()
		queue_redraw()
		return
	if _flight_snap_cell == Vector2i(-1, -1):
		# Should not happen; treat as a wasted shot, keep playing.
		_after_resolution()
		return
	bubble_landed.emit(_flight_snap_cell, _flight_color)
	_land_cell = _flight_snap_cell
	_land_age = 0.0
	for neighbour in _session.grid.neighbours(_flight_snap_cell):
		if _session.grid.get_cell(neighbour) \
				!= BubbleTypesScript.BubbleColor.EMPTY:
			_wobble[neighbour] = 0.0
	var goal_kinds: Dictionary = {}
	for target in _session.goal_tracker.remaining_targets():
		goal_kinds[target] = _session.level.goal
	if _session.goal_tracker.is_boss(
			_session.goal_tracker.boss_cell):
		goal_kinds[_session.goal_tracker.boss_cell] = "boss"
	var result: Dictionary = _session.land_bubble(_flight_snap_cell)
	result["goal_kinds"] = goal_kinds
	if bool(result["matched"]) or not result["exploded"].is_empty() \
			or not result["dropped"].is_empty():
		_start_resolution_anims(result)
	else:
		_after_resolution()
		if bool(result.get("ceiling_dropped", false)):
			_status_text = "⬇ The ceiling dropped!"
		elif int(result.get("shots_until_ceiling_drop", -1)) == 1:
			_status_text = UiLogicScript.ceiling_hud_text(1)
	queue_redraw()


## Juicy pop (task 2.2): squash-stretch + ring flash + pooled
## droplets/sparkles staggered by the docs' 40 ms chain delay,
## floating +10/+20 score popups (combo-scaled), spinning fading
## falls, micro-shake on big resolutions. Input stays locked until
## pop/fall finish, then win/lose panel or next shot.
func _start_resolution_anims(result: Dictionary) -> void:
	var grid: RefCounted = _session.grid
	var popped: Array = result["popped"]
	var popped_colors: Array = result["popped_colors"]
	var special_kinds: Dictionary = result.get("special_kinds", {})
	for i in range(popped.size()):
		_pop_anims.append({
			"pos": grid.cell_center(popped[i]),
			"goal_kind": String(result.get("goal_kinds", {}).get(
					popped[i], "")),
			"special_kind": String(special_kinds.get(popped[i], "")),
			"color": int(popped_colors[i]),
			"delay": float(i * MatchResolverScript.POP_CHAIN_DELAY_MS)
					/ 1000.0,
			"age": 0.0,
		})
	# Bomb blast cells animate like pops, with their special overlay.
	var exploded: Array = result.get("exploded", [])
	var exploded_colors: Array = result.get("exploded_colors", [])
	for i in range(exploded.size()):
		_pop_anims.append({
			"pos": grid.cell_center(exploded[i]),
			"goal_kind": String(result.get("goal_kinds", {}).get(
					exploded[i], "")),
			"special_kind": String(special_kinds.get(exploded[i], "")),
			"color": int(exploded_colors[i]),
			"delay": float((popped.size() + i)
					* MatchResolverScript.POP_CHAIN_DELAY_MS) / 1000.0,
			"age": 0.0,
		})
	bubbles_popped.emit(popped)
	if _audio != null:
		_audio.play_pops(popped.size() + exploded.size(),
				_combo_before_shot)
	var dropped: Array = result["dropped"]
	var dropped_colors: Array = result["dropped_colors"]
	for i in range(dropped.size()):
		_falling.append({
			"pos": grid.cell_center(dropped[i]),
			"goal_kind": String(result.get("goal_kinds", {}).get(
					dropped[i], "")),
			"special_kind": String(special_kinds.get(dropped[i], "")),
			"color": int(dropped_colors[i]),
			"velocity": _fx_rng.randf_range(-60.0, 40.0),
			"drift": _fx_rng.randf_range(-70.0, 70.0),
			"rot": 0.0,
			"spin": _fx_rng.randf_range(-4.5, 4.5),
		})
	# Floating score popups: +10 per pop, +20 per drop, combo-scaled.
	var popups: Array[Dictionary] = FxLogicScript.score_popups(
			popped.size() + exploded.size(), dropped.size(),
			_combo_before_shot)
	var popup_index: int = 0
	for i in range(popped.size()):
		_spawn_popup(grid.cell_center(popped[i]) + Vector2(0, -30),
				"+%d" % int(popups[popup_index]["value"]),
				Color(0.08, 0.35, 0.75),
				float(i * MatchResolverScript.POP_CHAIN_DELAY_MS)
						/ 1000.0)
		popup_index += 1
	for i in range(exploded.size()):
		_spawn_popup(grid.cell_center(exploded[i]) + Vector2(0, -30),
				"+%d" % int(popups[popup_index]["value"]),
				Color(0.85, 0.30, 0.05), 0.05 + float(i) * 0.03)
		popup_index += 1
	for i in range(dropped.size()):
		_spawn_popup(grid.cell_center(dropped[i]) + Vector2(0, -30),
				"+%d" % int(popups[popup_index]["value"]),
				Color(0.75, 0.35, 0.05), 0.08 + float(i) * 0.03)
		popup_index += 1
	for cell in result.get("goal_collected", []):
		_spawn_popup(grid.cell_center(cell) + Vector2(0, -70),
				"Rescued!" if _session.level.goal == "rescue"
						else "Balloon!",
				Color(0.10, 0.55, 0.25), 0.15)
	if int(result.get("boss_damage", 0)) > 0:
		_spawn_popup(
				grid.cell_center(_session.goal_tracker.boss_cell)
						+ Vector2(0, -90),
				"Boss -1 HP (%d left)" % int(result["boss_hp_left"]),
				Color(0.80, 0.15, 0.20), 0.15)
	for cell in result.get("thawed", []):
		_spawn_popup(grid.cell_center(cell) + Vector2(0, -70),
				"Thawed!", Color(0.10, 0.45, 0.80), 0.15)
	for cell in result.get("unlocked", []):
		_spawn_popup(grid.cell_center(cell) + Vector2(0, -70),
				"Unlocked!", Color(0.45, 0.30, 0.05), 0.15)
	for cell in result.get("revealed", []):
		_spawn_popup(grid.cell_center(cell) + Vector2(0, -70),
				"Revealed!", Color(0.45, 0.15, 0.65), 0.15)
	if not exploded.is_empty():
		_spawn_popup(Vector2(540, _view_h() * 0.42), "💣 Boom!",
				Color(0.85, 0.25, 0.05), 0.1)
	_shake_strength = FxLogicScript.shake_strength(
			popped.size() + exploded.size(), dropped.size(),
			reduced_motion)
	_shake_age = 0.0
	if not dropped.is_empty():
		bubbles_dropped.emit(dropped)
		if _audio != null: _audio.play_drop(dropped.size())
	_resolving = true
	_status_text = "Pop! %d bubbles +%d" \
			% [popped.size() + exploded.size(),
				int(result["score_delta"])] \
			+ ("  Drop! %d" % dropped.size()
					if not dropped.is_empty() else "") \
			+ ("  ⬇ Ceiling dropped!"
					if bool(result.get("ceiling_dropped", false))
					else "")


## Length of a shot/guide polyline. Teleport segments (portal
## jumps, task 3.2) count as zero: the bubble does not travel
## across the jump, it vanishes and reappears.
func _polyline_length(points: PackedVector2Array,
		teleports: Array[int] = []) -> float:
	var total: float = 0.0
	for i in range(1, points.size()):
		if teleports.has(i):
			continue
		total += points[i - 1].distance_to(points[i])
	return total


func _point_along(points: PackedVector2Array, distance: float,
		teleports: Array[int] = []) -> Vector2:
	var remaining: float = distance
	for i in range(1, points.size()):
		if teleports.has(i):
			continue
		var segment: float = points[i - 1].distance_to(points[i])
		if remaining <= segment:
			var t: float = 0.0 if segment <= 0.0 else remaining / segment
			return points[i - 1].lerp(points[i], t)
		remaining -= segment
	return points[points.size() - 1]


func _shake_offset() -> Vector2:
	if _shake_strength <= 0.0 or _shake_age >= 0.30:
		return Vector2.ZERO
	var decay: float = 1.0 - _shake_age / 0.30
	return Vector2(sin(_fx_time * 90.0),
			cos(_fx_time * 77.0)) * _shake_strength * decay


## Cached StyleBoxFlat by colour/radius/border/shadow (task 5.3):
## _draw() runs every frame while aiming/animating and used
## to allocate several styleboxes per frame.
func _stylebox(color: Color, radius: int,
		shadow: bool = false,
		border_color: Color = Color(0, 0, 0, 0),
		border_w: int = 0, bottom_w: int = -1) -> StyleBoxFlat:
	var key: String = "%s|%d|%s|%s|%d|%d" % [str(color), radius,
			str(shadow), str(border_color), border_w, bottom_w]
	if not _stylebox_cache.has(key):
		var box := StyleBoxFlat.new()
		box.bg_color = color
		box.set_corner_radius_all(radius)
		if border_w > 0:
			box.border_width_left = border_w
			box.border_width_top = border_w
			box.border_width_right = border_w
			box.border_width_bottom = bottom_w \
					if bottom_w >= 0 else border_w
			box.border_color = border_color
		if shadow:
			box.shadow_color = Color(0.08, 0.22, 0.42, 0.28)
			box.shadow_size = 10
			box.shadow_offset = Vector2(0.0, 5.0)
		_stylebox_cache[key] = box
	return _stylebox_cache[key]


## Chunky game pill/panel: solid face, darker thick bottom edge.
func _draw_pill(rect: Rect2, face: Color, radius: int = 32) -> void:
	draw_style_box(_stylebox(face, radius, true,
			face.darkened(0.35), 4, 10), rect)


func _draw_centered(text: String, rect: Rect2, font_size: int,
		color: Color, font: Font = null) -> void:
	var use_font: Font = font if font != null else _hud_font
	var w: float = use_font.get_string_size(text,
			HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	draw_string(use_font, Vector2(rect.position.x
			+ (rect.size.x - w) * 0.5,
			rect.position.y + rect.size.y * 0.5
			+ float(font_size) * 0.36), text,
			HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, color)


## Soft background cloud, always fully inside the screen and
## clearly behind the playfield (v1.0.4: no clipped deco, no
## background balloons that look like targets).
func _draw_cloud(center: Vector2, scale_factor: float,
		alpha: float) -> void:
	var col := Color(1, 1, 1, alpha)
	draw_set_transform(_shake_offset() + center, 0.0,
			Vector2(scale_factor, scale_factor * 0.62))
	draw_circle(Vector2(-70, 14), 52.0, col)
	draw_circle(Vector2(0, -12), 68.0, col)
	draw_circle(Vector2(74, 16), 50.0, col)
	draw_circle(Vector2(0, 22), 62.0, col)
	draw_set_transform(_shake_offset(), 0.0, Vector2.ONE)


## R5 theme (owner order 30 Dec 2026): light-blue, airy, clean
## like the reference — no frame panel, no in-field clouds/dots,
## soft gradient only. The playfield stays readable via wall
## guides and (when close) the danger line.
func _draw_sky() -> void:
	# Plain light-blue field (reference): one flat colour,
	# very slight per-world tint, no gradient bands/deco.
	var world: int = _session.level.world \
			if _session != null and _session.level != null else 1
	var tints: Array[Color] = [
		Color(0.74, 0.88, 0.99), Color(0.72, 0.90, 0.97),
		Color(0.76, 0.88, 0.98), Color(0.78, 0.86, 0.99),
		Color(0.74, 0.90, 0.94), Color(0.82, 0.86, 0.99),
		Color(0.76, 0.88, 0.97), Color(0.78, 0.90, 0.96),
		Color(0.80, 0.86, 0.98), Color(0.76, 0.88, 0.96),
	]
	draw_rect(Rect2(-20, -20, DESIGN_W + 40, _view_h() + 40),
			tints[clampi(world - 1, 0, tints.size() - 1)])


func _draw() -> void:
	# Micro-shake moves the world, never the HUD/panel.
	draw_set_transform(_shake_offset(), 0.0, Vector2.ONE)
	_draw_sky()
	if _session == null or _session.grid == null:
		return
	var grid: RefCounted = _session.grid
	var hud: Rect2 = _hud_rect()
	var launcher: Vector2 = _launcher_pos()
	var next_pos: Vector2 = _next_pos()
	# R5: no heavy frame / in-field clouds / dots (reference is
	# a clean light-blue field). Wall guides below keep edges
	# readable. (Playfield bounds unchanged.)
	# Ceiling beam + side wall guides. On descending-ceiling
	# levels the beam is a solid bar that visibly moves down
	# each drop, with red chevrons when the next shot drops it.
	var left_x: float = grid.origin.x
	var right_x: float = grid.origin.x + grid.board_width()
	if _session.level != null \
			and _session.level.ceiling_drop_every > 0:
		var warn: bool = _session.shots_until_ceiling_drop() == 1
		var bar_face: Color = Color(0.88, 0.24, 0.20) if warn \
				else Color(0.30, 0.42, 0.68)
		draw_style_box(_stylebox(bar_face, 12, true,
				bar_face.darkened(0.35), 4, 8),
				Rect2(left_x + 6.0, grid.origin.y - 30.0,
				right_x - left_x - 12.0, 24.0))
		for chevron_x in range(int(left_x) + 60, int(right_x), 120):
			draw_polyline(PackedVector2Array([
					Vector2(chevron_x - 15, grid.origin.y - 22),
					Vector2(chevron_x, grid.origin.y - 7),
					Vector2(chevron_x + 15, grid.origin.y - 22)]),
					Color.WHITE, 5.0)
	else:
		# R5: subtle ceiling line (reference shows no heavy
		# orange bar on normal levels).
		draw_line(Vector2(left_x + 10.0, grid.origin.y - 10.0),
				Vector2(right_x - 10.0, grid.origin.y - 10.0),
				Color(1, 1, 1, 0.55), 6.0)
	draw_line(Vector2(left_x, grid.origin.y),
			Vector2(left_x, launcher.y), Color(1, 1, 1, 0.40), 5.0)
	draw_line(Vector2(right_x, grid.origin.y),
			Vector2(right_x, launcher.y), Color(1, 1, 1, 0.40), 5.0)
	# Danger line with a readable DANGER tag (item 16). Shown
	# only when a ceiling drop is close (R1): clean board in
	# normal play, same warning when it matters.
	if _session.level != null and _session.level.ceiling_drop_every > 0 \
			and _session.shots_until_ceiling_drop() <= 2:
		var danger_y: float = _session.danger_line_y()
		var dash_x: float = left_x
		while dash_x < right_x:
			draw_line(Vector2(dash_x, danger_y),
					Vector2(minf(dash_x + 38.0, right_x), danger_y),
					Color(0.92, 0.14, 0.20, 0.95), 7.0)
			dash_x += 62.0
		var danger_tag := Rect2(26.0, danger_y - 58.0, 176.0, 50.0)
		_draw_pill(danger_tag, Color(0.88, 0.18, 0.24), 25)
		_draw_centered("⚠ DANGER", danger_tag, 31, Color.WHITE)
	# Board bubbles, with landing squash + neighbour wobble (2.2).
	for cell in grid.occupied_cells():
		var center: Vector2 = grid.cell_center(cell)
		var scale_xy := Vector2.ONE
		if cell == _land_cell and _land_age < LAND_WOBBLE_SEC \
				and not reduced_motion:
			var k: float = sin(_land_age / LAND_WOBBLE_SEC * PI)
			scale_xy = Vector2(1.0 + 0.16 * k, 1.0 - 0.14 * k)
		elif _wobble.has(cell) and not reduced_motion:
			var wobble_age: float = float(_wobble[cell])
			var phase: float = wobble_age / LAND_WOBBLE_SEC
			var sway: float = sin(phase * PI * 2.0) \
					* (1.0 - phase) * 0.07
			scale_xy = Vector2(1.0 + sway, 1.0 - sway)
			center.x += sway * 60.0
		var special_type: String = _session.specials.type_at(cell)
		if special_type == "hidden":
			_draw_hidden_bubble(center, scale_xy, 1.0)
		elif special_type in ["stone", "bomb_timer", "portal"]:
			_draw_special_base(center, special_type, 1.0,
					_session.specials.timer_at(cell))
		else:
			_draw_bubble_xy(center, grid.get_cell(cell), scale_xy, 1.0)
			if special_type != "":
				_draw_special_overlay(center, special_type, 1.0, 0)
		if _session.goal_tracker.is_target(cell):
			_draw_goal_overlay(center, _session.level.goal, 1.0)
		elif _session.goal_tracker.is_boss(cell):
			_draw_goal_overlay(center, "boss", 1.0)
	# Popping bubbles: squash-stretch, ring flash, fade (2.2).
	for anim in _pop_anims:
		var t: float = clampf(
				(float(anim["age"]) - float(anim["delay"]))
				/ POP_ANIM_SEC, 0.0, 1.0)
		if float(anim["age"]) < float(anim["delay"]):
			_draw_anim_bubble(anim["pos"], int(anim["color"]),
					String(anim.get("special_kind", "")), 1.0)
			continue
		var ring_color: Color = BUBBLE_COLORS.get(
				int(anim["color"]), Color.WHITE)
		ring_color.a = 0.75 * (1.0 - t)
		draw_arc(anim["pos"], 44.0 + 58.0 * t, 0.0, TAU, 40,
				ring_color, 7.0 * (1.0 - t) + 1.0)
		_draw_anim_bubble(anim["pos"], int(anim["color"]),
				String(anim.get("special_kind", "")), 1.0 - t * t)
		if String(anim.get("goal_kind", "")) != "":
			_draw_goal_overlay(anim["pos"],
					String(anim["goal_kind"]), 1.0 - t)
	# Dropped bubbles: spin, drift and fade as they fall (2.2).
	for bubble in _falling:
		var pos: Vector2 = bubble["pos"]
		var fade: float = clampf(
				(_view_h() - pos.y) / 320.0, 0.0, 1.0)
		_draw_anim_bubble(pos, int(bubble["color"]),
				String(bubble.get("special_kind", "")), fade,
				float(bubble.get("rot", 0.0)))
		if String(bubble.get("goal_kind", "")) != "":
			_draw_goal_overlay(pos, String(bubble["goal_kind"]), fade)
	if _bomb_targeting and grid.is_occupied(_bomb_hover):
		var blast_cells: Array[Vector2i] = [_bomb_hover]
		for neighbour in grid.neighbours(_bomb_hover):
			if grid.is_occupied(neighbour):
				blast_cells.append(neighbour)
		for blast_cell in blast_cells:
			draw_arc(grid.cell_center(blast_cell), 50.0, 0.0, TAU,
					40, Color(0.92, 0.20, 0.12, 0.95), 6.0)
	_draw_particles()
	_draw_popups()
	# Aim guide (R1, reference style): one solid light-periwinkle
	# arrow through the exact simulate() path the real shot
	# takes — same simulation as the shot, only the look changed
	# (dots → solid line + V tip). No landing ghost bubble
	# (v1.0.5 owner order).
	if _aiming and not _aim_cancelled:
		var guide: Dictionary = TrajectoryScript.simulate_piercing(
				grid, launcher, _aim_angle,
				TrajectoryScript.GUIDE_MAX_BOUNCES,
				_session.specials) \
				if _session.armed_booster == "fireball" \
				else TrajectoryScript.simulate(
				grid, launcher, _aim_angle,
				TrajectoryScript.GUIDE_MAX_BOUNCES, _session.specials)
		var guide_points: PackedVector2Array = guide["points"]
		var guide_teleports: Array[int] = guide["teleport_segments"]
		var last_from := Vector2.ZERO
		var last_to := Vector2.ZERO
		var aim_mode: String = \
				ProgressStoreScript.get_string_setting(
				"aiming_mode", "crosshair")
		for i in range(1, guide_points.size()):
			if guide_teleports.has(i):
				continue # portal jumps are not a drawn segment
			if aim_mode == "dotted":
				# Dotted guide: evenly spaced dots along the
				# exact same simulated path.
				var seg_from: Vector2 = guide_points[i - 1]
				var seg_to: Vector2 = guide_points[i]
				var seg_len: float = seg_from.distance_to(seg_to)
				var travelled: float = 30.0
				while travelled < seg_len:
					draw_circle(seg_from.lerp(seg_to,
							travelled / seg_len), 13.0,
							Color(1, 1, 1, 0.95))
					draw_circle(seg_from.lerp(seg_to,
							travelled / seg_len), 9.0,
							Color(0.55, 0.35, 0.95, 0.95))
					travelled += 52.0
			else:
				# Solid arrow (crosshair/touch modes).
				draw_line(guide_points[i - 1], guide_points[i],
						Color(1, 1, 1, 0.95), 17.0)
				draw_line(guide_points[i - 1], guide_points[i],
						AIM_ARROW, 11.0)
			last_from = guide_points[i - 1]
			last_to = guide_points[i]
		if last_to != Vector2.ZERO and aim_mode != "dotted":
			var aim_dir: Vector2 = (last_to - last_from).normalized()
			var aim_side: Vector2 = aim_dir.orthogonal() * 30.0
			draw_line(last_to, last_to - aim_dir * 46.0 + aim_side,
					Color(1, 1, 1, 0.95), 15.0)
			draw_line(last_to, last_to - aim_dir * 46.0 - aim_side,
					Color(1, 1, 1, 0.95), 15.0)
			if aim_mode == "crosshair":
				# Crosshair ring at the landing point.
				draw_arc(last_to, 44.0, 0.0, TAU, 40,
						Color(0.94, 0.24, 0.55, 0.95), 8.0)
				for tick in [Vector2.UP, Vector2.DOWN,
						Vector2.LEFT, Vector2.RIGHT]:
					draw_line(last_to + tick * 30.0,
							last_to + tick * 62.0,
							Color(0.94, 0.24, 0.55, 0.95), 8.0)
				draw_circle(last_to, 8.0,
						Color(0.94, 0.24, 0.55, 0.95))
	# Shooter zone (R1, reference style): no cloud platform, no
	# seat ring, no tap ring, no slingshot bands — the current
	# bubble simply floats at the launcher and the NEXT bubble
	# sits to its right between two curved swap arrows. Recoil
	# still kicks on the shot; swap animates both bubbles along
	# an arc.
	var recoil := Vector2.ZERO
	if _recoil_age < RECOIL_SEC and not reduced_motion:
		recoil = -_recoil_dir * 16.0 \
				* sin(_recoil_age / RECOIL_SEC * PI)
	var swapping: bool = _swap_age < SWAP_ANIM_SEC \
			and not reduced_motion
	if _flying:
		_draw_bubble(_point_along(_flight_points, _flight_distance,
					_flight_teleports), _flight_color)
	elif swapping:
		var t: float = clampf(_swap_age / SWAP_ANIM_SEC, 0.0, 1.0)
		var ease: float = t * t * (3.0 - 2.0 * t)
		var arc: float = sin(t * PI) * 90.0
		_draw_bubble(launcher.lerp(next_pos, ease)
				+ Vector2(0, -arc), _swap_from_current,
				lerpf(1.5, 1.05, ease))
		_draw_bubble(next_pos.lerp(launcher, ease)
				+ Vector2(0, arc * 0.6), _swap_from_next,
				lerpf(1.05, 1.5, ease))
	elif _session.current_color != BubbleTypesScript.BubbleColor.EMPTY:
		if _session.armed_booster != "":
			_draw_booster_bubble(launcher + recoil,
					_session.armed_booster, 1.5)
		else:
			_draw_bubble(launcher + recoil,
					_session.current_color, 1.5)
	if not swapping \
			and _session.next_color \
			!= BubbleTypesScript.BubbleColor.EMPTY:
		_draw_bubble(next_pos, _session.next_color, 1.05)
		_draw_swap_arrows(next_pos)
	# World done: HUD draws unshaken.
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	_draw_hud(hud)
	# Reserved banner area: plain strip, honest "Ad" label,
	# never a fake install creative.
	var banner_y: float = _view_h() - _safe_bottom() - _banner_h()
	draw_rect(Rect2(0.0, banner_y, DESIGN_W,
			_banner_h() + _safe_bottom()), Color.WHITE)
	draw_line(Vector2(0.0, banner_y), Vector2(DESIGN_W, banner_y),
			Color(0.78, 0.84, 0.92), 3.0)
	draw_string(_body_font, Vector2(28.0, banner_y + 52.0), "Ad",
			HORIZONTAL_ALIGNMENT_LEFT, -1, 36,
			Color(0.55, 0.60, 0.68))
	# Status/goal pill, one row above the shooter (R1: the old
	# NEXT ⇅ TAP label is gone — the curved swap arrows around
	# the NEXT bubble carry that affordance now). Hidden while
	# the R2 objective card is up so level start reads clean.
	var pill_y: float = clampf(maxf(launcher.y - 208.0,
			_session.danger_line_y() + 22.0), 0.0,
			launcher.y - 150.0)
	if _status_text != "" and not _objective_card:
		# On short screens the pill row sits on the danger line;
		# shift right so the DANGER tag stays readable.
		var status_rect := Rect2(28.0, pill_y, 656.0, 66.0)
		if pill_y < _session.danger_line_y() + 10.0:
			status_rect = Rect2(216.0, pill_y, 468.0, 66.0)
		_draw_pill(status_rect, Color(1, 1, 1, 0.94), 33)
		var status_size: int = 35
		while status_size > 24 and _body_font.get_string_size(
				_status_text, HORIZONTAL_ALIGNMENT_LEFT, -1,
				status_size).x > status_rect.size.x - 44.0:
			status_size -= 2
		_draw_centered(_status_text, status_rect, status_size,
				INK, _body_font)
	# R2 objective card sits over the playfield at level start
	# (reference: white sunburst card, magenta title, bubbles
	# overlapping the rim); the first tap dismisses it.
	if _objective_card:
		_draw_objective_card()


## R2 dismiss: first tap hides the card (aim keeps flowing in
## the same gesture — see _unhandled_input).
func _dismiss_objective() -> void:
	if _objective_card:
		_objective_card = false
		queue_redraw()


## R1 swap affordance (reference style): two curved white
## arrows cycling around the NEXT bubble instead of a tap ring.
func _draw_swap_arrows(center: Vector2) -> void:
	var radius: float = 96.0
	for span in [Vector2(-2.1, 0.55), Vector2(1.04, 2.69)]:
		# Soft lavender under-stroke gives the arrows the
		# reference's purple edge.
		draw_arc(center, radius, span.x, span.y, 24,
				Color(0.55, 0.52, 0.85, 0.45), 26.0)
		draw_arc(center, radius, span.x, span.y, 24,
				Color(1, 1, 1, 0.90), 18.0)
		# Arrowhead at the end of the sweep, tangent to the arc.
		var end_angle: float = span.y
		var tip_base := center + Vector2(cos(end_angle),
				sin(end_angle)) * radius
		var tangent := Vector2(-sin(end_angle), cos(end_angle))
		var tip: Vector2 = tip_base + tangent * 30.0
		var back: Vector2 = tip_base - tangent * 4.0
		var side: Vector2 = tangent.orthogonal() * 24.0
		draw_colored_polygon(PackedVector2Array([
				tip, back + side, back - side]),
				Color(1, 1, 1, 0.90))


## R2 level-start objective card (owner order 30 Dec 2026):
## reference style — white sunburst card with a bold magenta
## one-line title and glossy bubbles overlapping the rim.
## Geometry sampled from screenshots/ref-2-gameplay.png
## (card x85-995, y765-1240, border rgb(159,186,255), title
## rgb(193,0,216)).
func _draw_objective_card() -> void:
	var card := Rect2(85.0, 765.0, 910.0, 475.0)
	# Entrance pop (skipped for reduced motion).
	var t: float = clampf(_objective_age / 0.26, 0.0, 1.0)
	var s: float = 1.0
	if not reduced_motion and t < 1.0:
		var ease: float = 1.0 - (1.0 - t) * (1.0 - t)
		s = lerpf(0.88, 1.0, ease)
	# Scale around the card centre: p' = C + s * (p - C).
	draw_set_transform(card.get_center() * (1.0 - s), 0.0,
			Vector2(s, s))
	draw_style_box(_stylebox(Color(0.973, 0.978, 1.0), 44, true,
			Color(0.62, 0.73, 1.0), 6), card)
	_draw_card_sunburst(card)
	# Title: bold uppercase magenta, shrunk to fit one line.
	var title_size: int = 78
	while title_size > 40 and _title_font.get_string_size(
			_objective_title, HORIZONTAL_ALIGNMENT_LEFT, -1,
			title_size).x > card.size.x - 90.0:
		title_size -= 2
	var baseline: float = card.position.y + card.size.y * 0.5 \
			+ float(title_size) * 0.36
	draw_string(_title_font,
			Vector2(card.position.x + 45.0, baseline),
			_objective_title, HORIZONTAL_ALIGNMENT_LEFT,
			card.size.x - 90.0, title_size,
			Color(0.757, 0.0, 0.847))
	# Decorative bubbles straddle the rim (our own bubble art).
	var deco_pos: Array[Vector2] = [
			Vector2(130.0, 840.0), Vector2(196.0, 930.0),
			Vector2(795.0, 812.0), Vector2(900.0, 800.0),
			Vector2(112.0, 1135.0), Vector2(968.0, 1128.0),
			Vector2(215.0, 1238.0)]
	var deco_color: Array[int] = [0, 5, 2, 1, 3, 2, 4]
	var deco_scale: Array[float] = [1.45, 0.72, 0.85, 1.35,
			1.0, 1.2, 1.7]
	for i in range(deco_pos.size()):
		_draw_bubble(deco_pos[i], deco_color[i], deco_scale[i])
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## Faint radial rays + sparkle dots inside the objective card
## (the reference's light sunburst). Rays stop on an inset
## ellipse so none of them cross the rounded rim; sparkles are
## fixed offsets, never runtime randomness.
func _draw_card_sunburst(card: Rect2) -> void:
	var center := card.get_center()
	var rx: float = card.size.x * 0.5 - 8.0
	var ry: float = card.size.y * 0.5 - 8.0
	var rays: int = 14
	for i in range(rays):
		var base: float = TAU * float(i) / float(rays)
		var half: float = TAU / float(rays) * 0.32
		var p1 := center + Vector2(cos(base - half) * rx,
				sin(base - half) * ry)
		var p2 := center + Vector2(cos(base + half) * rx,
				sin(base + half) * ry)
		draw_colored_polygon(PackedVector2Array([center, p1, p2]),
				Color(0.87, 0.90, 0.985, 0.75))
	# White bloom where the rays converge.
	draw_circle(center, 132.0, Color(1, 1, 1, 0.85))
	var sparkles: Array[Vector2] = [
			Vector2(0.24, 0.30), Vector2(0.72, 0.24),
			Vector2(0.86, 0.55), Vector2(0.16, 0.68),
			Vector2(0.62, 0.78), Vector2(0.40, 0.86)]
	for i in range(sparkles.size()):
		var p := card.position + card.size * sparkles[i]
		draw_circle(p, 6.0, Color(1, 1, 1, 0.95))
		if i % 2 == 0:
			draw_circle(p + Vector2(14.0, 10.0), 4.0,
					Color(1.0, 0.78, 0.95, 0.7))


## R1 reference-style HUD (owner order 2026-12-30): no card and
## no pill rows. A dark header band spans the top; the hamburger
## menu button (Control, placed by _relayout) sits top-left, a
## rounded star pill (level star progress) centres the bar, and
## a navy score pill sits right. Level/coins left the gameplay
## screen (Home + pre-level show them); the shots count moved to
## a small indigo pill left of the launcher. Goal + transient
## messages keep their own white status pill above the shooter.
func _draw_hud(hud: Rect2) -> void:
	var top_y: float = hud.position.y + 6.0
	var top_h: float = 96.0
	# Dark header band behind the whole top bar.
	draw_rect(Rect2(0.0, 0.0, DESIGN_W, top_y + top_h + 10.0),
			HUD_BAND)
	# Star pill (centre): gold star when earned, grey pending.
	var star_rect := Rect2(232.0, top_y, 616.0, top_h)
	draw_style_box(_stylebox(Color(0.12, 0.16, 0.28, 0.60), 44,
			true, Color(0.74, 0.78, 0.90, 0.85), 4), star_rect)
	var thresholds: Array = _session.level.star_thresholds \
			if _session.level != null else []
	var earned: int = GameSessionScript.stars_for_score(
			_session.score, thresholds)
	for i in range(3):
		var star_cx: float = star_rect.get_center().x \
				+ float(i - 1) * 130.0
		draw_texture_rect(STAR_TEXTURE if i < earned
				else STAR_GREY_TEXTURE,
				Rect2(star_cx - 30.0, top_y + 18.0, 60.0, 60.0),
				false, Color.WHITE if i < earned
						else Color(0.86, 0.90, 0.98))
	# Score pill (right): dark navy, light edge, white number.
	var score_rect := Rect2(872.0, top_y, 172.0, top_h)
	draw_style_box(_stylebox(Color(0.14, 0.18, 0.31), 44, true,
			HUD_PILL_EDGE, 4), score_rect)
	_draw_centered("%d" % _session.score, score_rect, 52,
			Color.WHITE)
	# Shots pill left of the launcher (reference: small indigo
	# pill with just the remaining count); urgency colours kept.
	var launcher := _launcher_pos()
	var urgency: String = UiLogicScript.shots_urgency(
			_session.shots_left)
	var shots_face: Color = SHOTS_PILL
	if urgency == "critical":
		shots_face = Color(0.86, 0.22, 0.28)
	elif urgency == "low":
		shots_face = Color(0.93, 0.55, 0.13)
	var shots_rect := Rect2(launcher.x - 200.0, launcher.y + 40.0,
			124.0, 76.0)
	# +5 badge is the button's pink badge (drawn by Control).
	_draw_pill(shots_rect, shots_face, 38)
	_draw_centered("%d" % _session.shots_left, shots_rect, 50,
			Color.WHITE)

func _draw_goal_overlay(center: Vector2, kind: String,
		alpha: float) -> void:
	match kind:
		"rescue":
			draw_arc(center, 36.0, 0.0, TAU, 40,
					Color(1, 1, 1, 0.95 * alpha), 6.0)
			draw_circle(center, 27.0, Color(1.0, 0.85, 0.65, alpha))
			draw_circle(center + Vector2(-10, -4), 4.0,
					Color(0.11, 0.18, 0.34, alpha))
			draw_circle(center + Vector2(10, -4), 4.0,
					Color(0.11, 0.18, 0.34, alpha))
			draw_arc(center + Vector2(0, 4), 11.0, 0.15 * PI,
					0.85 * PI, 16, Color(0.11, 0.18, 0.34, alpha), 4.0)
			draw_circle(center + Vector2(-17, 7), 6.0,
					Color(0.98, 0.55, 0.55, 0.8 * alpha))
			draw_circle(center + Vector2(17, 7), 6.0,
					Color(0.98, 0.55, 0.55, 0.8 * alpha))
		"balloons":
			draw_set_transform(_shake_offset() + center, 0.0,
					Vector2(0.78, 1.0))
			draw_circle(Vector2(0, -6), 30.0,
					Color(0.92, 0.25, 0.45, alpha))
			draw_circle(Vector2(-11, -18), 8.0,
					Color(1, 1, 1, 0.75 * alpha))
			draw_set_transform(_shake_offset(), 0.0, Vector2.ONE)
			draw_colored_polygon(PackedVector2Array([
				center + Vector2(-7, 22), center + Vector2(7, 22),
				center + Vector2(0, 32)]),
					Color(0.72, 0.16, 0.34, alpha))
			draw_line(center + Vector2(0, 32), center + Vector2(-6, 44),
					Color(1, 1, 1, 0.9 * alpha), 3.0)
			draw_arc(center, 40.0, 0.0, TAU, 40,
					Color(1, 1, 1, 0.85 * alpha), 4.0)
		"boss":
			var crown := PackedVector2Array([
				center + Vector2(-34, -34), center + Vector2(-34, -62),
				center + Vector2(-17, -44), center + Vector2(0, -68),
				center + Vector2(17, -44), center + Vector2(34, -62),
				center + Vector2(34, -34)])
			draw_colored_polygon(crown, Color(0.98, 0.76, 0.18, alpha))
			draw_polyline(crown + PackedVector2Array([crown[0]]),
					Color(0.72, 0.48, 0.05, alpha), 4.0)
			draw_line(center + Vector2(-20, -14),
					center + Vector2(-6, -6),
					Color(0.11, 0.18, 0.34, alpha), 6.0)
			draw_line(center + Vector2(20, -14),
					center + Vector2(6, -6),
					Color(0.11, 0.18, 0.34, alpha), 6.0)
			draw_circle(center + Vector2(-13, 2), 5.0,
					Color(0.11, 0.18, 0.34, alpha))
			draw_circle(center + Vector2(13, 2), 5.0,
					Color(0.11, 0.18, 0.34, alpha))
			draw_arc(center + Vector2(0, 26), 13.0, 1.15 * PI,
					1.85 * PI, 16, Color(0.11, 0.18, 0.34, alpha), 5.0)
			# HP pips inside the lower bubble (a bar would overlap
			# the packed row above); HUD shows the exact HP count.
			var total: int = maxi(_session.goal_tracker.boss_hp_total, 1)
			var pip_gap: float = minf(18.0, 72.0 / float(total))
			var pip_x: float = center.x \
					- pip_gap * float(total - 1) * 0.5
			for i in range(total):
				var pip := Vector2(pip_x + pip_gap * float(i),
						center.y + 32.0)
				draw_circle(pip, 7.5, Color(0.11, 0.18, 0.34, alpha))
				draw_circle(pip, 5.5,
						Color(0.95, 0.25, 0.30, alpha) \
							if i < _session.goal_tracker.boss_hp_left \
							else Color(0.85, 0.88, 0.92, alpha))


## Procedural booster bubbles (task 3.3): rainbow = colour
## segments + white star, fireball = flame ball. No new assets.
func _draw_booster_bubble(center: Vector2, booster: String,
		scale_factor: float) -> void:
	var r: float = 46.0 * scale_factor
	if booster == "rainbow":
		var rainbow: Array[Color] = [Color(0.94, 0.27, 0.31),
				Color(0.95, 0.60, 0.29), Color(0.95, 0.79, 0.30),
				Color(0.15, 0.68, 0.38), Color(0.18, 0.50, 0.93),
				Color(0.61, 0.32, 0.88)]
		for seg in range(6):
			draw_arc(center, r * 0.82,
					TAU * float(seg) / 6.0,
					TAU * float(seg + 1) / 6.0, 16,
					rainbow[seg], r * 0.36)
		draw_circle(center, r * 0.62, Color(1, 1, 1, 0.92))
		var star := PackedVector2Array()
		for i in range(10):
			var a: float = -PI * 0.5 + TAU * float(i) / 10.0
			var rad: float = r * 0.52 if i % 2 == 0 else r * 0.24
			star.append(center + Vector2(cos(a), sin(a)) * rad)
		draw_colored_polygon(star, Color(0.98, 0.76, 0.18))
		draw_circle(center + Vector2(-r * 0.35, -r * 0.45),
				r * 0.18, Color(1, 1, 1, 0.8))
	elif booster == "fireball":
		for i in range(7):
			var a: float = TAU * float(i) / 7.0 + _fx_time * 3.0
			var tip: Vector2 = center \
					+ Vector2(cos(a), sin(a)) * r * 1.25
			var side: Vector2 = Vector2(-sin(a), cos(a)) * r * 0.28
			draw_colored_polygon(PackedVector2Array([
					center + side, tip, center - side]),
					Color(0.95, 0.45, 0.08, 0.9))
		draw_circle(center, r, Color(0.92, 0.30, 0.08))
		draw_circle(center, r * 0.72, Color(0.98, 0.58, 0.10))
		draw_circle(center, r * 0.44, Color(1.0, 0.85, 0.25))
		draw_circle(center + Vector2(-r * 0.3, -r * 0.35),
				r * 0.16, Color(1, 1, 1, 0.85))


func _world_bubble_tint() -> Color:
	# R5: very subtle per-world tint on plain glossy bubbles
	# (keeps color identity/readability).
	var world: int = _session.level.world \
			if _session != null and _session.level != null else 1
	var tints: Array[Color] = [
		Color(1.00, 1.00, 1.00),
		Color(0.97, 1.00, 1.00),
		Color(1.00, 0.99, 0.96),
		Color(0.97, 0.98, 1.00),
		Color(0.96, 1.00, 0.97),
		Color(0.98, 0.97, 1.00),
		Color(1.00, 1.00, 0.97),
		Color(0.96, 0.99, 1.00),
		Color(0.99, 0.97, 1.00),
		Color(0.97, 0.99, 1.00),
	]
	return tints[clampi(world - 1, 0, tints.size() - 1)]


## Colour-blind mode: a distinct white symbol per colour
## (circle/triangle/square/diamond/star/heart-ish drop), so
## colours are never the only clue. Persisted setting.
func _draw_color_symbol(center: Vector2, color: int,
		r: float, alpha: float) -> void:
	if not ProgressStoreScript.get_setting("color_blind"):
		return
	if color < 0 or color > 5:
		return
	var ink := Color(1, 1, 1, 0.92 * alpha)
	var edge := Color(0.10, 0.16, 0.34, 0.55 * alpha)
	match color:
		0: # red: circle ring
			draw_arc(center, r, 0.0, TAU, 32, edge, 11.0)
			draw_arc(center, r, 0.0, TAU, 32, ink, 7.0)
		1: # blue: triangle
			var tri := PackedVector2Array([
					center + Vector2(0, -r * 1.15),
					center + Vector2(r * 1.05, r * 0.85),
					center + Vector2(-r * 1.05, r * 0.85),
					center + Vector2(0, -r * 1.15)])
			draw_polyline(tri, edge, 11.0)
			draw_polyline(tri, ink, 7.0)
		2: # green: square
			var sq := Rect2(center - Vector2(r, r) * 0.92,
					Vector2(r, r) * 1.84)
			draw_rect(sq, edge, false, 11.0)
			draw_rect(sq, ink, false, 7.0)
		3: # yellow: diamond
			var dia := PackedVector2Array([
					center + Vector2(0, -r * 1.2),
					center + Vector2(r * 0.9, 0),
					center + Vector2(0, r * 1.2),
					center + Vector2(-r * 0.9, 0),
					center + Vector2(0, -r * 1.2)])
			draw_polyline(dia, edge, 11.0)
			draw_polyline(dia, ink, 7.0)
		4: # purple: star
			var star := PackedVector2Array()
			for i in range(11):
				var a: float = -PI * 0.5 + TAU * float(i) / 10.0
				var rad: float = r * 1.25 if i % 2 == 0 else r * 0.55
				star.append(center + Vector2(cos(a), sin(a)) * rad)
			draw_polyline(star, edge, 10.0)
			draw_polyline(star, ink, 6.0)
		5: # orange: plus
			draw_line(center + Vector2(-r, 0),
					center + Vector2(r, 0), edge, 15.0)
			draw_line(center + Vector2(0, -r),
					center + Vector2(0, r), edge, 15.0)
			draw_line(center + Vector2(-r, 0),
					center + Vector2(r, 0), ink, 9.0)
			draw_line(center + Vector2(0, -r),
					center + Vector2(0, r), ink, 9.0)


func _draw_bubble(center: Vector2, color: int, scale_factor: float = 1.0,
		alpha: float = 1.0) -> void:
	var diameter: float = (_session.grid.radius() - 2.0) * 2.0 \
			* scale_factor
	var texture: Texture2D = BUBBLE_TEXTURES.get(color)
	if texture == null:
		return
	var tint: Color = _world_bubble_tint()
	draw_texture_rect(texture,
			Rect2(center - Vector2(diameter, diameter) * 0.5,
					Vector2(diameter, diameter)),
			false, Color(tint.r, tint.g, tint.b, alpha))
	_draw_color_symbol(center, color, diameter * 0.30, alpha)


func _draw_particles() -> void:
	for particle in _particles:
		if not bool(particle["active"]):
			continue
		var pos: Vector2 = particle["pos"]
		var life_t: float = clampf(float(particle["age"])
				/ float(particle["life"]), 0.0, 1.0)
		var color: Color = particle["color"]
		color.a *= 1.0 - life_t * life_t
		var size: float = float(particle["size"]) * (1.0 - life_t * 0.5)
		match int(particle["kind"]):
			0: # droplet
				draw_circle(pos, size, color)
				draw_circle(pos + Vector2(-size * 0.3, -size * 0.3),
						size * 0.38, Color(1, 1, 1, color.a * 0.8))
			1: # sparkle diamond
				var rot: float = float(particle["rot"])
				var points := PackedVector2Array()
				for i in range(4):
					var a: float = rot + float(i) * PI * 0.5
					var r: float = size * 1.7 if i % 2 == 0 else size * 0.55
					points.append(pos + Vector2(cos(a), sin(a)) * r)
				draw_colored_polygon(points, color)
			2: # confetti rectangle
				draw_set_transform(_shake_offset() + pos,
						float(particle["rot"]), Vector2.ONE)
				draw_rect(Rect2(-size * 0.6, -size * 0.35,
						size * 1.2, size * 0.7), color)
				draw_set_transform(_shake_offset(), 0.0, Vector2.ONE)


func _draw_popups() -> void:
	for popup in _popups:
		if not bool(popup["active"]):
			continue
		var age: float = float(popup["age"]) - float(popup["delay"])
		if age < 0.0:
			continue
		var t: float = clampf(age / POPUP_SEC, 0.0, 1.0)
		var pos: Vector2 = popup["pos"] + Vector2(0, -95.0 * t)
		var color: Color = popup["color"]
		color.a = 1.0 - t * t
		var text: String = popup["text"]
		var font_size: int = 44
		var width: float = _hud_font.get_string_size(
				text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
		draw_string_outline(_hud_font, pos - Vector2(width * 0.5, 0),
				text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, 10,
				Color(1, 1, 1, color.a))
		draw_string(_hud_font, pos - Vector2(width * 0.5, 0), text,
				HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, color)


## Non-uniform-scale / rotated bubble draw for squash, stretch,
## falling spin and aim stretch.
func _draw_bubble_xy(center: Vector2, color: int,
		scale_xy: Vector2, alpha: float, rotation: float = 0.0) -> void:
	var diameter: float = (_session.grid.radius() - 2.0) * 2.0
	var texture: Texture2D = BUBBLE_TEXTURES.get(color)
	if texture == null:
		return
	draw_set_transform(_shake_offset() + center, rotation, scale_xy)
	var tint: Color = _world_bubble_tint()
	draw_texture_rect(texture,
			Rect2(Vector2(-diameter, -diameter) * 0.5,
					Vector2(diameter, diameter)),
			false, Color(tint.r, tint.g, tint.b, alpha))
	_draw_color_symbol(Vector2.ZERO, color,
			diameter * 0.30, alpha)
	draw_set_transform(_shake_offset(), 0.0, Vector2.ONE)


## Dev/screenshot only: deterministically stage a mid-pop frame
## (fixed seed, fixed effect age) without playing a shot. Used by
## tools/capture_screenshot.gd -- pop. Never called in normal play.
func debug_trigger_pop_effect() -> void:
	_fx_rng.seed = 424242
	var grid: RefCounted = _session.grid
	var cells: Array = []
	for cell in grid.occupied_cells():
		if cell.y >= 2 and cell.y <= 3 and cells.size() < 6:
			cells.append(cell)
	var result: Dictionary = {
		"popped": cells,
		"popped_colors": [],
		"dropped": [],
		"dropped_colors": [],
		"score_delta": 132,
	}
	for cell in cells:
		result["popped_colors"].append(grid.get_cell(cell))
	# A couple of falling bubbles for the spin/fade look.
	var falling_cells: Array = []
	for cell in grid.occupied_cells():
		if cell.y == 4 and falling_cells.size() < 3 \
				and not cells.has(cell):
			falling_cells.append(cell)
	for cell in falling_cells:
		result["dropped"].append(cell)
		result["dropped_colors"].append(grid.get_cell(cell))
	for cell in cells:
		grid.set_cell(cell, BubbleTypesScript.BubbleColor.EMPTY)
	for cell in falling_cells:
		grid.set_cell(cell, BubbleTypesScript.BubbleColor.EMPTY)
	_combo_before_shot = 1
	_start_resolution_anims(result)
	# Advance effects to a fixed mid-pop moment.
	for step in range(14):
		_update_fx(1.0 / 60.0)
		_update_resolution_anims(1.0 / 60.0)
	queue_redraw()


## Dev/screenshot only: stage the win popup deterministically
## (fixed score/stars/bonus, confetti advanced to a fixed age).
## Used by tools/capture_screenshot.gd -- win. Never in play.
func debug_show_win_popup() -> void:
	_fx_rng.seed = 777
	_session.score = 1250
	_session.stars = 2
	_session.unused_shot_bonus = 300
	_session.state = GameSessionScript.STATE_WON
	_show_panel(true)
	_panel_age = 0.9 # stars fully popped in
	for step in range(40):
		_update_fx(1.0 / 60.0)
	_update_panel_anim()
	queue_redraw()


## Dev/screenshot only: arm rainbow + show booster bar state.
func debug_stage_boosters() -> void:
	_session.arm_booster("rainbow")
	_status_text = "Rainbow armed — wild bubble!"
	_refresh_booster_bar()
	queue_redraw()


## Dev/screenshot only: stage a shots-out lose popup with the
## +5-shots continue button (task 3.3).
func debug_show_lose_extra() -> void:
	_session.score = 640
	_session.state = GameSessionScript.STATE_LOST
	_session.lose_reason = GameSessionScript.LOSE_SHOTS_OUT
	_session.shots_left = 0
	_show_panel(false)
	_panel_age = 0.9
	queue_redraw()


## Dev/screenshot only: stage the R3 pause strip.
func debug_show_pause() -> void:
	_open_pause()


## Dev/screenshot only: stage the R3 strip with one of its
## panels open ("settings" / "help").
func debug_show_pause_panel(panel: String) -> void:
	_open_pause()
	if panel == "settings":
		_refresh_settings_tiles()
		UiKitScript.show_popup(_settings_popup, reduced_motion)
	elif panel == "help":
		UiKitScript.show_popup(_howto_popup, reduced_motion)


## Dev/screenshot only: stage a drag so the R1 solid aim arrow
## renders. Used by tools/capture_screenshot.gd -- aim.
func debug_stage_aim() -> void:
	_dismiss_objective() # aiming means play already started
	_aiming = true
	_aim_angle = -0.16
	_aim_target_angle = -0.16
	_aim_cancelled = false
	queue_redraw()


## Dev/screenshot only: stage the R2 objective card (settled,
## no entrance pop). Used by tools/capture_screenshot.gd.
func debug_stage_objective() -> void:
	_objective_card = true
	_objective_age = 1.0
	queue_redraw()


## Dev/screenshot only: hide the R2 objective card.
func debug_dismiss_objective() -> void:
	_dismiss_objective()


## Procedural special-bubble art (task 3.2, no new assets):
## stone = grey rock, bomb = black ball + fuse + timer number,
## portal = violet swirl rings. Drawn instead of a colour texture.
func _draw_special_base(center: Vector2, type: String,
		alpha: float, timer: int) -> void:
	match type:
		"stone":
			var rock := PackedVector2Array()
			for i in range(9):
				var a: float = TAU * float(i) / 9.0
				var r: float = 44.0 if i % 2 == 0 else 38.0
				rock.append(center + Vector2(cos(a), sin(a)) * r)
			draw_colored_polygon(rock, Color(0.45, 0.48, 0.55, alpha))
			draw_polyline(rock + PackedVector2Array([rock[0]]),
					Color(0.25, 0.28, 0.35, alpha), 5.0)
			draw_line(center + Vector2(-22, -14),
					center + Vector2(-4, 2),
					Color(0.30, 0.33, 0.40, alpha), 5.0)
			draw_line(center + Vector2(-4, 2),
					center + Vector2(14, -10),
					Color(0.30, 0.33, 0.40, alpha), 5.0)
			draw_circle(center + Vector2(-16, -22), 9.0,
					Color(1, 1, 1, 0.35 * alpha))
		"bomb_timer":
			draw_circle(center, 44.0, Color(0.13, 0.13, 0.18, alpha))
			draw_arc(center, 44.0, 0.0, TAU, 40,
					Color(0.02, 0.02, 0.05, alpha), 5.0)
			draw_circle(center + Vector2(-15, -17), 11.0,
					Color(1, 1, 1, 0.55 * alpha))
			draw_line(center + Vector2(0, -44),
					center + Vector2(14, -58),
					Color(0.55, 0.35, 0.15, alpha), 6.0)
			draw_circle(center + Vector2(17, -60), 8.0,
					Color(1.0, 0.65, 0.10, alpha))
			var text: String = str(timer)
			var w: float = _hud_font.get_string_size(text,
					HORIZONTAL_ALIGNMENT_LEFT, -1, 52).x
			draw_string(_hud_font,
					center + Vector2(-w * 0.5, 19), text,
					HORIZONTAL_ALIGNMENT_LEFT, -1, 52,
					Color(1.0, 0.85, 0.25, alpha))
		"portal":
			draw_circle(center, 45.0, Color(0.16, 0.05, 0.35, alpha))
			var spin: float = 0.0 if reduced_motion else _fx_time * 2.2
			for ring in range(3):
				var radius: float = 40.0 - float(ring) * 11.0
				var col: Color = [Color(0.65, 0.35, 1.0),
						Color(0.35, 0.80, 1.0),
						Color(1.0, 0.55, 0.90)][ring]
				col.a = alpha
				draw_arc(center, radius, spin + float(ring) * 1.1,
						spin + float(ring) * 1.1 + PI * 1.45, 32,
						col, 8.0)
			draw_circle(center, 8.0, Color(1, 1, 1, alpha))


## Hidden bubble: colour fully covered by a dark "?" bubble.
func _draw_hidden_bubble(center: Vector2, scale_xy: Vector2,
		alpha: float) -> void:
	draw_set_transform(_shake_offset() + center, 0.0, scale_xy)
	draw_circle(Vector2.ZERO, 45.0, Color(0.22, 0.20, 0.38, alpha))
	draw_arc(Vector2.ZERO, 45.0, 0.0, TAU, 40,
			Color(0.55, 0.50, 0.85, alpha), 5.0)
	draw_circle(Vector2(-15, -17), 11.0,
			Color(1, 1, 1, 0.35 * alpha))
	var w: float = _hud_font.get_string_size("?",
			HORIZONTAL_ALIGNMENT_LEFT, -1, 58).x
	draw_string(_hud_font, Vector2(-w * 0.5, 21), "?",
			HORIZONTAL_ALIGNMENT_LEFT, -1, 58,
			Color(1, 1, 1, alpha))
	draw_set_transform(_shake_offset(), 0.0, Vector2.ONE)


## Overlays on coloured specials: ice frost + cracks, chain links
## + padlock, changer rainbow ring + cycle arrows.
func _draw_special_overlay(center: Vector2, type: String,
		alpha: float, _timer: int) -> void:
	match type:
		"ice":
			draw_circle(center, 45.0,
					Color(0.75, 0.92, 1.0, 0.55 * alpha))
			draw_arc(center, 44.0, 0.0, TAU, 40,
					Color(0.55, 0.85, 1.0, 0.95 * alpha), 6.0)
			for spoke in range(6):
				var a: float = TAU * float(spoke) / 6.0 + 0.3
				draw_line(center + Vector2(cos(a), sin(a)) * 12.0,
						center + Vector2(cos(a), sin(a)) * 34.0,
						Color(1, 1, 1, 0.9 * alpha), 4.0)
			draw_string(_hud_font, center + Vector2(-17, -24), "❄",
					HORIZONTAL_ALIGNMENT_LEFT, -1, 34,
					Color(0.15, 0.45, 0.80, alpha))
		"chain":
			draw_arc(center, 40.0, 0.0, TAU, 40,
					Color(0.25, 0.25, 0.30, 0.95 * alpha), 9.0)
			for link in range(8):
				var a: float = TAU * float(link) / 8.0
				draw_circle(center + Vector2(cos(a), sin(a)) * 40.0,
						8.0, Color(0.55, 0.58, 0.65, alpha))
			var lock := StyleBoxFlat.new()
			lock.bg_color = Color(0.98, 0.76, 0.18, alpha)
			lock.set_corner_radius_all(8)
			draw_style_box(lock, Rect2(center + Vector2(-16, -2),
					Vector2(32, 28)))
			draw_arc(center + Vector2(0, -4), 13.0, PI, TAU, 20,
					Color(0.35, 0.35, 0.40, alpha), 6.0)
			draw_circle(center + Vector2(0, 12), 5.0,
					Color(0.11, 0.18, 0.34, alpha))
		"changer":
			var rainbow: Array[Color] = [Color(0.94, 0.27, 0.31),
					Color(0.95, 0.60, 0.29), Color(0.95, 0.79, 0.30),
					Color(0.15, 0.68, 0.38), Color(0.18, 0.50, 0.93),
					Color(0.61, 0.32, 0.88)]
			for seg in range(6):
				var col: Color = rainbow[seg]
				col.a = alpha
				draw_arc(center, 43.0, TAU * float(seg) / 6.0,
						TAU * float(seg + 1) / 6.0, 16, col, 8.0)
			var w: float = _hud_font.get_string_size("↻",
					HORIZONTAL_ALIGNMENT_LEFT, -1, 54).x
			draw_string_outline(_hud_font,
					center + Vector2(-w * 0.5, 20), "↻",
					HORIZONTAL_ALIGNMENT_LEFT, -1, 54, 8,
					Color(0.11, 0.18, 0.34, alpha))
			draw_string(_hud_font, center + Vector2(-w * 0.5, 20),
					"↻", HORIZONTAL_ALIGNMENT_LEFT, -1, 54,
					Color(1, 1, 1, alpha))


## Bubble draw for pop/fall animation, honouring special kind
## (pseudo-colours have no texture; hidden stays covered).
func _draw_anim_bubble(pos: Vector2, color: int, special_kind: String,
		alpha: float, rotation: float = 0.0) -> void:
	if special_kind == "hidden":
		_draw_hidden_bubble(pos, Vector2.ONE, alpha)
	elif special_kind in ["stone", "bomb_timer", "portal"]:
		_draw_special_base(pos, special_kind, alpha, 0)
	else:
		_draw_bubble_xy(pos, color, Vector2.ONE, alpha, rotation)
		if special_kind != "":
			_draw_special_overlay(pos, special_kind, alpha, 0)


## Dev/screenshot only: stage the descending ceiling mid-level
## (two drops done, warning showing). Used by
## tools/capture_screenshot.gd -- ceiling. Never in play.
func debug_stage_ceiling() -> void:
	_session.grid.drop_ceiling()
	_session.grid.drop_ceiling()
	_session.shots_fired = _session.level.ceiling_drop_every * 2 - 1
	_status_text = UiLogicScript.ceiling_hud_text(1)
	queue_redraw()
