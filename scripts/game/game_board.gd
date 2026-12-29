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

# Provisional geometry (tune after phone playtesting).
const BOARD_ORIGIN := Vector2(12.0, 236.0) # room for HUD + goal row (3.1)
const LAUNCHER_POS := Vector2(540.0, 1700.0) # bottom centre, 1080x1920
const NEXT_POS := Vector2(830.0, 1700.0) # tap to swap
const GUIDE_DOT_SPACING: float = 36.0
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
const BACKGROUND_TEXTURE: Texture2D = preload(
		"res://assets/art/backgrounds/sky_festival.png")
const LAUNCHER_TEXTURE: Texture2D = preload(
		"res://assets/art/ui/launcher_base.png")
const UI_THEME: Theme = preload(
		"res://assets/art/ui/bubble_sky_theme.tres")
const INK := Color(0.11, 0.18, 0.34)

var _session: RefCounted
var _stylebox_cache: Dictionary = {} # task 5.3: no per-frame StyleBoxFlat allocs
var _level_id: int = 1
var _aiming: bool = false
var _aim_angle: float = 0.0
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
var _pause_popup: Dictionary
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
var _star_labels: Array[Label] = []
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


func _ready() -> void:
	_hud_font = UI_THEME.get_font("font", "Button")
	_body_font = UI_THEME.get_font("font", "Label")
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


## HUD controls + popups (task 2.4). The HUD numbers themselves
## are drawn in _draw(); Controls here are the pause button and
## the pause / win / lose popups. Level select is on Home.
func _build_ui() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	var insets: Vector4 = UiKitScript.safe_insets(Vector2(1080, 1920))
	var pause := UiKitScript.make_button("❚❚", 40)
	pause.position = Vector2(1080.0 - maxf(insets.z, 24.0) - 96.0,
			maxf(insets.y, 24.0) + 10.0)
	pause.size = Vector2(96.0, 96.0)
	pause.pressed.connect(_open_pause)
	layer.add_child(pause)
	_build_booster_bar(layer)
	_build_pause_popup(layer)
	_build_win_popup(layer)
	_build_lose_popup(layer)
	_build_confirm_popup(layer)
	UiKitScript.wire_button_press(layer, reduced_motion,
			func(_button: Button) -> void:
				if _audio != null:
					_audio.play_click())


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


func _build_pause_popup(layer: CanvasLayer) -> void:
	_pause_popup = UiKitScript.make_popup(Vector2(840.0, 1020.0))
	layer.add_child(_pause_popup["root"])
	var box: VBoxContainer = _pause_popup["box"]
	box.add_child(UiKitScript.make_label("Paused", 72))
	var resume := UiKitScript.make_button("Resume", 52, 120.0)
	resume.pressed.connect(_close_pause)
	box.add_child(resume)
	var restart := UiKitScript.make_button("Restart level", 48, 110.0)
	restart.pressed.connect(func() -> void:
		_paused = false
		_try_load_level(_level_id))
	box.add_child(restart)
	var home := UiKitScript.make_button("Home", 48, 110.0)
	home.pressed.connect(_go_home)
	box.add_child(home)
	box.add_child(UiKitScript.make_label("Settings", 44))
	box.add_child(UiKitScript.make_settings_grid(_apply_setting))
	box.add_child(UiKitScript.make_label(
			"Settings are kept for this session only", 30,
			Color(0.11, 0.18, 0.34, 0.7)))


func _build_win_popup(layer: CanvasLayer) -> void:
	_win_popup = UiKitScript.make_popup(Vector2(820.0, 900.0))
	layer.add_child(_win_popup["root"])
	var box: VBoxContainer = _win_popup["box"]
	_win_title = UiKitScript.make_label("Level Complete!", 68)
	box.add_child(_win_title)
	var stars_row := HBoxContainer.new()
	stars_row.alignment = BoxContainer.ALIGNMENT_CENTER
	stars_row.add_theme_constant_override("separation", 28)
	box.add_child(stars_row)
	for i in range(3):
		var star := Label.new()
		star.text = "★"
		star.add_theme_font_size_override("font_size", 130)
		star.add_theme_color_override("font_color", UiKitScript.GOLD)
		stars_row.add_child(UiKitScript.themed(star))
		_star_labels.append(star)
	_win_score_label = UiKitScript.make_label("Score: 0", 56)
	box.add_child(_win_score_label)
	_win_bonus_label = UiKitScript.make_label("", 40)
	box.add_child(_win_bonus_label)
	_win_coins_label = UiKitScript.make_label("", 44,
			Color(0.72, 0.48, 0.05))
	box.add_child(_win_coins_label)
	_next_level_button = UiKitScript.make_button(
			"Next Level", 52, 130.0)
	_next_level_button.pressed.connect(_on_next_level_pressed)
	box.add_child(_next_level_button)
	var replay := UiKitScript.make_button("Replay", 48, 110.0)
	replay.pressed.connect(func() -> void:
		_leave_finished_level(func() -> void:
			_try_load_level(_level_id)))
	box.add_child(replay)
	var home := UiKitScript.make_button("Home", 48, 110.0)
	home.pressed.connect(func() -> void:
		_leave_finished_level(_go_home))
	box.add_child(home)


func _build_lose_popup(layer: CanvasLayer) -> void:
	_lose_popup = UiKitScript.make_popup(Vector2(820.0, 1120.0))
	layer.add_child(_lose_popup["root"])
	var box: VBoxContainer = _lose_popup["box"]
	_lose_title = UiKitScript.make_label("Level Failed", 68)
	box.add_child(_lose_title)
	_lose_reason_label = UiKitScript.make_label("", 44)
	box.add_child(_lose_reason_label)
	_lose_score_label = UiKitScript.make_label("Score: 0", 52)
	box.add_child(_lose_score_label)
	_lose_tip_label = UiKitScript.make_label("", 40)
	box.add_child(_lose_tip_label)
	_lose_extra_button = UiKitScript.make_button(
			"+5 Shots — continue", 48, 120.0)
	_lose_extra_button.pressed.connect(_on_lose_extra_pressed)
	box.add_child(_lose_extra_button)
	# Rewarded revive (5.1): player choice, hidden when no ad
	# is available or already used this attempt.
	_lose_ad_button = UiKitScript.make_button("", 48, 120.0)
	_lose_ad_button.pressed.connect(_on_lose_ad_pressed)
	box.add_child(_lose_ad_button)
	var retry := UiKitScript.make_button("Try Again", 52, 130.0)
	_lose_retry_button = retry
	retry.pressed.connect(func() -> void:
		_leave_finished_level(func() -> void:
			_try_load_level(_level_id)))
	box.add_child(retry)
	var home := UiKitScript.make_button("Home", 48, 110.0)
	home.pressed.connect(func() -> void:
		_leave_finished_level(_go_home))
	box.add_child(home)


## Booster bar (task 3.3): four big buttons along the bottom.
## Text shows inventory count, or the coin price when empty.
func _build_booster_bar(layer: CanvasLayer) -> void:
	var insets: Vector4 = UiKitScript.safe_insets(Vector2(1080, 1920))
	# Clamp: desktop safe areas can report nonsense; phones
	# report a small gesture-bar inset.
	var bar_y: float = 1920.0 - clampf(insets.w, 12.0, 48.0) \
			- 100.0
	for i in range(EconomyScript.BOOSTERS.size()):
		var booster: String = EconomyScript.BOOSTERS[i]
		var button := UiKitScript.make_button("", 30, 100.0)
		button.position = Vector2(24.0 + float(i) * 264.0, bar_y)
		button.size = Vector2(248.0, 100.0)
		button.pressed.connect(
				func() -> void: _on_booster_pressed(booster))
		layer.add_child(button)
		_booster_buttons[booster] = button
	_refresh_booster_bar()


func _refresh_booster_bar() -> void:
	var economy: RefCounted = ProgressStoreScript.economy()
	for booster in _booster_buttons.keys():
		var button: Button = _booster_buttons[booster]
		var count: int = economy.count(booster)
		var cost_text: String = "×%d" % count if count > 0 \
				else "%d coins" % economy.price(booster)
		var state_text: String = ""
		if _session != null and _session.armed_booster == booster:
			state_text = "ARMED"
		elif booster == EconomyScript.BOOSTER_BOMB \
				and _bomb_targeting:
			state_text = "TAP TARGET"
		button.text = "%s %s\n%s" % [
				EconomyScript.booster_icon(booster),
				EconomyScript.booster_label(booster),
				state_text if state_text != "" else cost_text]
		button.modulate = Color(1.15, 1.05, 0.75) \
				if state_text != "" else Color.WHITE
		button.disabled = _paused or _transitioning or _flying \
				or _resolving or _session == null \
				or not _session.is_playing()


## Confirm-before-spending popup (task 3.3), shared by booster
## use/buy and the lose-popup continue. Also used as a plain
## message popup (insufficient coins / out of lives).
func _build_confirm_popup(layer: CanvasLayer) -> void:
	_confirm_popup = UiKitScript.make_popup(Vector2(820.0, 720.0))
	layer.add_child(_confirm_popup["root"])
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
		UiKitScript.hide_popup(_confirm_popup)
		_status_text = "Cancelled — nothing spent"
		queue_redraw())
	box.add_child(cancel)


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
	if _paused or _transitioning or not _session.is_playing():
		return
	_paused = true
	_aiming = false
	if _audio != null: _audio.stop_aim_stretch()
	UiKitScript.show_popup(_pause_popup, reduced_motion)
	queue_redraw()


func _close_pause() -> void:
	_paused = false
	UiKitScript.hide_popup(_pause_popup)
	queue_redraw()


func _go_home() -> void:
	if _transitioning:
		return
	_transitioning = true
	_paused = false
	if _audio != null: _audio.stop_aim_stretch()
	UiKitScript.fade_out_then(_fade, reduced_motion, func() -> void:
		get_tree().change_scene_to_file(
				"res://scenes/screens/home.tscn"))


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
	for popup in [_pause_popup, _win_popup, _lose_popup]:
		if not popup.is_empty():
			UiKitScript.hide_popup(popup)
	var loader: RefCounted = LevelLoaderScript.new()
	var level: RefCounted = loader.load_level_by_id(level_id)
	if level == null:
		_status_text = "Level %d failed to load: %s" \
				% [level_id, str(loader.last_errors)]
		queue_redraw()
		return
	_session.start(level, BOARD_ORIGIN)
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
	_status_text = UiLogicScript.goal_instruction(
			level.goal, goal_progress[1])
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
	_fx_time += delta
	_recoil_age += delta
	_swap_age += delta
	_land_age += delta
	_shake_age += delta
	_panel_age += delta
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
		for i in range(_star_labels.size()):
			# Earned stars gold, unearned pale — all three slots
			# visible so the goal reads at a glance.
			_star_labels[i].visible = true
			_star_labels[i].add_theme_color_override("font_color",
					UiKitScript.GOLD if i < _session.stars
					else Color(0.78, 0.82, 0.88))
			_star_labels[i].scale = Vector2.ONE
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
		_panel_base_pos = (Vector2(1080.0, 1920.0) - panel.size) * 0.5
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
		for i in range(_star_labels.size()):
			var star: Label = _star_labels[i]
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
			# Tap the next bubble to swap (free, unlimited).
			if event.position.distance_to(NEXT_POS) <= 84.0:
				_on_swap_pressed()
				return
			_aiming = true
			_update_aim(event.position)
			if _audio != null: _audio.start_aim_stretch(_aim_angle)
		elif _aiming:
			_aiming = false
			if _audio != null: _audio.stop_aim_stretch()
			if TrajectoryScript.is_cancelled(
					event.position, LAUNCHER_POS):
				# Cancelled drag spends no shot (session untouched).
				_status_text = "Shot cancelled"
			else:
				_fire()
			queue_redraw()
	elif event is InputEventMouseMotion and _bomb_targeting:
		_bomb_hover = _session.grid.pixel_to_cell(event.position)
		queue_redraw()
	elif event is InputEventMouseMotion and _aiming:
		_update_aim(event.position)
		if _audio != null: _audio.update_aim_stretch(_aim_angle)
		queue_redraw()


func _update_aim(pointer_pos: Vector2) -> void:
	_aim_angle = TrajectoryScript.angle_from_points(
			LAUNCHER_POS, pointer_pos)
	_aim_cancelled = TrajectoryScript.is_cancelled(
			pointer_pos, LAUNCHER_POS)


func _fire() -> void:
	_combo_before_shot = _session.combo
	_flight_booster = _session.armed_booster
	var color: int = _session.begin_shot()
	if color == BubbleTypesScript.BubbleColor.EMPTY:
		_flight_booster = ""
		return
	var result: Dictionary = TrajectoryScript.simulate_piercing(
			_session.grid, LAUNCHER_POS, _aim_angle, -1,
			_session.specials) if _flight_booster == "fireball" \
			else TrajectoryScript.simulate(
			_session.grid, LAUNCHER_POS, _aim_angle, -1,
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
		_spawn_popup(Vector2(540, 760), "💣 Boom!",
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


## Cached StyleBoxFlat by colour/radius/shadow (task 5.3):
## _draw() runs every frame while aiming/animating and used
## to allocate several styleboxes per frame.
func _stylebox(color: Color, radius: int,
		shadow: bool = false) -> StyleBoxFlat:
	var key: String = "%s|%d|%s" % [str(color), radius, str(shadow)]
	if not _stylebox_cache.has(key):
		var box := StyleBoxFlat.new()
		box.bg_color = color
		box.set_corner_radius_all(radius)
		if shadow:
			box.shadow_color = Color(0.08, 0.22, 0.42, 0.22)
			box.shadow_size = 8
			box.shadow_offset = Vector2(0.0, 4.0)
		_stylebox_cache[key] = box
	return _stylebox_cache[key]


func _draw() -> void:
	# Micro-shake moves the world, never the HUD/panel.
	draw_set_transform(_shake_offset(), 0.0, Vector2.ONE)
	draw_texture_rect(BACKGROUND_TEXTURE, Rect2(-16, -16, 1112, 1952),
			false)
	if _session == null or _session.grid == null:
		return
	var grid: RefCounted = _session.grid
	# Ceiling and side walls. On descending-ceiling levels the
	# ceiling is a solid bar that visibly moves down each drop,
	# with red chevrons when the next shot drops it (task 3.2).
	var left_x: float = grid.origin.x
	var right_x: float = grid.origin.x + grid.board_width()
	if _session.level != null \
			and _session.level.ceiling_drop_every > 0:
		var warn: bool = _session.shots_until_ceiling_drop() == 1
		var bar: StyleBoxFlat = _stylebox(
				Color(0.85, 0.25, 0.20, 0.95) if warn
				else Color(0.35, 0.45, 0.65, 0.95), 10)
		draw_style_box(bar, Rect2(left_x, grid.origin.y - 16.0,
				right_x - left_x, 16.0))
		for chevron_x in range(int(left_x) + 60, int(right_x), 120):
			draw_polyline(PackedVector2Array([
					Vector2(chevron_x - 14, grid.origin.y - 13),
					Vector2(chevron_x, grid.origin.y - 3),
					Vector2(chevron_x + 14, grid.origin.y - 13)]),
					Color.WHITE, 4.0)
	else:
		draw_line(Vector2(left_x, grid.origin.y),
				Vector2(right_x, grid.origin.y), Color.WHITE, 6.0)
	draw_line(Vector2(left_x, grid.origin.y),
			Vector2(left_x, LAUNCHER_POS.y), Color(1, 1, 1, 0.5), 4.0)
	draw_line(Vector2(right_x, grid.origin.y),
			Vector2(right_x, LAUNCHER_POS.y), Color(1, 1, 1, 0.5), 4.0)
	# Danger line (provisional row, see GameSession.DANGER_ROW).
	var danger_y: float = _session.danger_line_y()
	var dash_x: float = left_x
	while dash_x < right_x:
		draw_line(Vector2(dash_x, danger_y),
				Vector2(minf(dash_x + 36.0, right_x), danger_y),
				Color(0.9, 0.15, 0.2, 0.9), 5.0)
		dash_x += 60.0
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
				(1980.0 - pos.y) / 320.0, 0.0, 1.0)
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
	# Aim guide: same simulation as the shot, capped at 2 bounces.
	if _aiming and not _aim_cancelled:
		var guide: Dictionary = TrajectoryScript.simulate_piercing(
				grid, LAUNCHER_POS, _aim_angle,
				TrajectoryScript.GUIDE_MAX_BOUNCES,
				_session.specials) \
				if _session.armed_booster == "fireball" \
				else TrajectoryScript.simulate(
				grid, LAUNCHER_POS, _aim_angle,
				TrajectoryScript.GUIDE_MAX_BOUNCES, _session.specials)
		var guide_points: PackedVector2Array = guide["points"]
		var guide_teleports: Array[int] = guide["teleport_segments"]
		var length: float = _polyline_length(guide_points,
				guide_teleports)
		var d: float = GUIDE_DOT_SPACING
		while d < length:
			var dot := _point_along(guide_points, d, guide_teleports)
			draw_circle(dot, 11.0, Color(0.11, 0.30, 0.55, 0.45))
			draw_circle(dot, 8.0, Color(1, 1, 1, 0.95))
			d += GUIDE_DOT_SPACING
	# Launcher base art (ring centre sits at the launcher position),
	# current/next bubbles. Recoil kicks the base opposite the shot;
	# aiming stretches the bubble toward the aim with elastic bands;
	# swap animates both bubbles along an arc (task 2.2).
	var recoil := Vector2.ZERO
	if _recoil_age < RECOIL_SEC and not reduced_motion:
		recoil = -_recoil_dir * 16.0 \
				* sin(_recoil_age / RECOIL_SEC * PI)
	draw_texture_rect(LAUNCHER_TEXTURE,
			Rect2(LAUNCHER_POS + recoil - Vector2(180.0, 125.0),
					Vector2(360.0, 240.0)), false)
	draw_texture_rect(LAUNCHER_TEXTURE,
			Rect2(NEXT_POS - Vector2(99.0, 69.0),
					Vector2(198.0, 132.0)), false)
	var swapping: bool = _swap_age < SWAP_ANIM_SEC \
			and not reduced_motion
	if _flying:
		_draw_bubble(_point_along(_flight_points, _flight_distance,
					_flight_teleports), _flight_color)
	elif swapping:
		var t: float = clampf(_swap_age / SWAP_ANIM_SEC, 0.0, 1.0)
		var ease: float = t * t * (3.0 - 2.0 * t)
		var arc: float = sin(t * PI) * 90.0
		_draw_bubble(LAUNCHER_POS.lerp(NEXT_POS, ease)
				+ Vector2(0, -arc), _swap_from_current,
				lerpf(1.0, 0.72, ease))
		_draw_bubble(NEXT_POS.lerp(LAUNCHER_POS, ease)
				+ Vector2(0, arc * 0.6), _swap_from_next,
				lerpf(0.72, 1.0, ease))
	elif _session.current_color != BubbleTypesScript.BubbleColor.EMPTY:
		if _aiming and not _aim_cancelled and not reduced_motion:
			var aim_dir := Vector2(sin(_aim_angle), -cos(_aim_angle))
			var pulled: Vector2 = LAUNCHER_POS - aim_dir * 14.0
			draw_line(LAUNCHER_POS + Vector2(-72, 26), pulled,
					Color(0.75, 0.25, 0.20, 0.9), 7.0)
			draw_line(LAUNCHER_POS + Vector2(72, 26), pulled,
					Color(0.75, 0.25, 0.20, 0.9), 7.0)
			if _session.armed_booster != "":
				_draw_booster_bubble(pulled,
						_session.armed_booster, 1.0)
			else:
				_draw_bubble_xy(pulled, _session.current_color,
						Vector2(0.92, 1.10), 1.0, _aim_angle)
		elif _session.armed_booster != "":
			_draw_booster_bubble(LAUNCHER_POS + recoil,
					_session.armed_booster, 1.0)
		else:
			_draw_bubble(LAUNCHER_POS + recoil,
					_session.current_color)
	if not swapping \
			and _session.next_color \
			!= BubbleTypesScript.BubbleColor.EMPTY:
		_draw_bubble(NEXT_POS, _session.next_color, 0.72)
	# World done: HUD draws unshaken.
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	# HUD (task 2.4): level, score + star progress bar, prominent
	# shots counter, combo pill. Pause button is a Control (96 px)
	# at top-right; HUD strip leaves room for it. Safe-area aware.
	var insets: Vector4 = UiKitScript.safe_insets(Vector2(1080, 1920))
	var hud_x: float = maxf(insets.x, 24.0)
	var hud_y: float = maxf(insets.y, 24.0)
	var hud_w: float = 1080.0 - hud_x - maxf(insets.z, 24.0)
	var hud_box: StyleBoxFlat = _stylebox(
			Color(1.0, 0.985, 0.94, 0.92), 32, true)
	draw_style_box(hud_box, Rect2(hud_x, hud_y, hud_w, 196))
	var font: Font = _hud_font
	var ink := INK
	draw_string(font, Vector2(hud_x + 36, hud_y + 72),
			"Level %d" % _level_id,
			HORIZONTAL_ALIGNMENT_LEFT, -1, 52, ink)
	var score_text: String = "Score %d" % _session.score
	var score_w: float = font.get_string_size(score_text,
			HORIZONTAL_ALIGNMENT_LEFT, -1, 52).x
	draw_string(font, Vector2(540.0 - score_w * 0.5, hud_y + 72),
			score_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 52, ink)
	# Shots: big number, urgency colour (UiLogic thresholds).
	var urgency: String = UiLogicScript.shots_urgency(
			_session.shots_left)
	var shots_color: Color = ink
	if urgency == "critical":
		shots_color = Color(0.85, 0.12, 0.16)
	elif urgency == "low":
		shots_color = Color(0.88, 0.45, 0.05)
	var shots_text: String = "%d" % _session.shots_left
	var shots_w: float = font.get_string_size(shots_text,
			HORIZONTAL_ALIGNMENT_LEFT, -1, 84).x
	var shots_right: float = hud_x + hud_w - 140.0 # pause button zone
	draw_string(font, Vector2(shots_right - shots_w, hud_y + 88),
			shots_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 84, shots_color)
	var shots_label_w: float = font.get_string_size("SHOTS",
			HORIZONTAL_ALIGNMENT_LEFT, -1, 30).x
	draw_string(font,
			Vector2(shots_right - shots_w * 0.5 - shots_label_w * 0.5,
					hud_y + 128),
			"SHOTS", HORIZONTAL_ALIGNMENT_LEFT, -1, 30, shots_color)
	# Star progress bar with threshold markers.
	var thresholds: Array = _session.level.star_thresholds \
			if _session.level != null else []
	var bar_rect := Rect2(hud_x + 36, hud_y + 102, 560.0, 24.0)
	var bar_bg: StyleBoxFlat = _stylebox(Color(0.82, 0.88, 0.95), 12)
	draw_style_box(bar_bg, bar_rect)
	var progress: float = UiLogicScript.star_progress(
			_session.score, thresholds)
	if progress > 0.0:
		var bar_fill: StyleBoxFlat = _stylebox(UiKitScript.GOLD, 12)
		draw_style_box(bar_fill, Rect2(bar_rect.position,
				Vector2(maxf(bar_rect.size.x * progress, 24.0),
						bar_rect.size.y)))
	var earned: int = GameSessionScript.stars_for_score(
			_session.score, thresholds)
	var markers: Array[float] = \
			UiLogicScript.star_marker_fractions(thresholds)
	for i in range(markers.size()):
		var marker_x: float = bar_rect.position.x \
				+ bar_rect.size.x * markers[i]
		var star_color: Color = UiKitScript.GOLD if i < earned \
				else Color(0.62, 0.70, 0.80)
		draw_string(font, Vector2(marker_x - 17.0, hud_y + 124),
				"★", HORIZONTAL_ALIGNMENT_LEFT, -1, 40, star_color)
	# Combo pill inside the HUD strip, right of the star bar
	# (below the strip would cover the top bubble row).
	if _session.combo > 0:
		var combo_text: String = "Combo x%.1f" \
				% GameSessionScript.combo_multiplier(_session.combo)
		var combo_w: float = font.get_string_size(combo_text,
				HORIZONTAL_ALIGNMENT_LEFT, -1, 36).x + 48.0
		var pill: StyleBoxFlat = _stylebox(UiKitScript.CORAL, 26)
		draw_style_box(pill, Rect2(bar_rect.position.x
				+ bar_rect.size.x + 24.0, hud_y + 88, combo_w, 52))
		draw_string(font, Vector2(bar_rect.position.x
				+ bar_rect.size.x + 48.0, hud_y + 124),
				combo_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 36,
				Color.WHITE)
	# Goal progress counter (task 3.1), bottom row of the HUD strip.
	var goal_progress: Array[int] = _session.goal_tracker.progress(grid)
	var goal_text: String = UiLogicScript.goal_hud_text(
			_session.level.goal, goal_progress[0], goal_progress[1],
			grid.bubble_count())
	var ceiling_text: String = UiLogicScript.ceiling_hud_text(
			_session.shots_until_ceiling_drop())
	if ceiling_text != "":
		var ceiling_w: float = font.get_string_size(ceiling_text,
				HORIZONTAL_ALIGNMENT_LEFT, -1, 42).x
		draw_string(font,
				Vector2(hud_x + hud_w - 36 - ceiling_w, hud_y + 172),
				ceiling_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 42,
				Color(0.85, 0.12, 0.16)
				if _session.shots_until_ceiling_drop() == 1
				else Color(0.35, 0.45, 0.65))
	var economy: RefCounted = ProgressStoreScript.economy()
	var wallet_text: String = "%d coins  %s" % [economy.coins,
			economy.lives_text(ProgressStoreScript.now_unix())]
	var wallet_w: float = font.get_string_size(wallet_text,
			HORIZONTAL_ALIGNMENT_LEFT, -1, 42).x
	draw_string(font, Vector2(540.0 - wallet_w * 0.5, hud_y + 172),
			wallet_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 42,
			Color(0.72, 0.48, 0.05))
	draw_string(font, Vector2(hud_x + 36, hud_y + 172), goal_text,
			HORIZONTAL_ALIGNMENT_LEFT, -1, 42,
			Color(0.08, 0.42, 0.30) if _session.level.goal != "boss"
					else Color(0.72, 0.16, 0.20))
	# Status hint + NEXT label (no dev footer, task 2.4).
	if _status_text != "":
		var status_w: float = _body_font.get_string_size(_status_text,
				HORIZONTAL_ALIGNMENT_LEFT, -1, 36).x
		draw_string(_body_font,
				Vector2(540.0 - status_w * 0.5, 1540.0),
				_status_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 36, ink)
	draw_string(font, Vector2(NEXT_POS.x - 70.0, NEXT_POS.y - 96.0),
			"NEXT (tap)", HORIZONTAL_ALIGNMENT_LEFT, -1, 30, ink)


## Procedural goal overlays (task 3.1), drawn over marked bubbles:
## rescue = character face in a white ring, balloons = balloon icon,
## boss = gold crown, angry face and HP bar. No new art assets.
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


func _draw_bubble(center: Vector2, color: int, scale_factor: float = 1.0,
		alpha: float = 1.0) -> void:
	var diameter: float = (_session.grid.radius() - 2.0) * 2.0 \
			* scale_factor
	var texture: Texture2D = BUBBLE_TEXTURES.get(color)
	if texture == null:
		return
	draw_texture_rect(texture,
			Rect2(center - Vector2(diameter, diameter) * 0.5,
					Vector2(diameter, diameter)),
			false, Color(1, 1, 1, alpha))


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
	draw_texture_rect(texture,
			Rect2(Vector2(-diameter, -diameter) * 0.5,
					Vector2(diameter, diameter)),
			false, Color(1, 1, 1, alpha))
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


## Dev/screenshot only: stage the pause popup.
func debug_show_pause() -> void:
	_open_pause()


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
