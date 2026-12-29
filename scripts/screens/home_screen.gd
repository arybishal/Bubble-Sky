class_name HomeScreen
extends Control
## Home screen: Bubble Sky title, big Play
## (continue), World Map / Shop / Settings buttons (task 3.4),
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
const BACKGROUND_TEXTURE: Texture2D = preload(
		"res://assets/art/backgrounds/sky_festival.png")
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
var _wallet_label: Label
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
			"margin_left", int(maxf(insets.x, 56.0)))
	margin.add_theme_constant_override(
			"margin_right", int(maxf(insets.z, 56.0)))
	margin.add_theme_constant_override(
			"margin_top", int(maxf(insets.y, 72.0)))
	margin.add_theme_constant_override(
			"margin_bottom", int(maxf(insets.w, 64.0)))
	add_child(margin)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 34)
	margin.add_child(box)

	var title := UiKitScript.make_label("Bubble Sky", 128)
	box.add_child(title)
	box.add_child(UiKitScript.make_label(
			"Pop bubbles. Drop clusters. Clear the sky.", 40))
	_wallet_label = UiKitScript.make_label("", 44,
			Color(0.72, 0.48, 0.05))
	box.add_child(_wallet_label)
	_refresh_wallet()

	# Decorative bubble row (the six symbol colours).
	var bubbles := HBoxContainer.new()
	bubbles.alignment = BoxContainer.ALIGNMENT_CENTER
	bubbles.add_theme_constant_override("separation", 18)
	for texture in BUBBLE_TEXTURES:
		var icon := TextureRect.new()
		icon.texture = texture
		icon.custom_minimum_size = Vector2(118.0, 118.0)
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		bubbles.add_child(icon)
	box.add_child(bubbles)

	var spacer := Control.new()
	spacer.custom_minimum_size = Vector2(0.0, 30.0)
	box.add_child(spacer)

	var play := UiKitScript.make_button("▶  Play", 64, 150.0)
	play.pressed.connect(func() -> void:
		_start_level(ProgressStoreScript.play_target()))
	box.add_child(play)
	var play_hint := UiKitScript.make_label(
			"Continue at Level %d" % ProgressStoreScript.play_target(),
			36)
	box.add_child(play_hint)

	var map_button := UiKitScript.make_button(
			"🗺  World Map", 52, 130.0)
	map_button.pressed.connect(func() -> void:
		_go_to_scene(MAP_SCENE))
	box.add_child(map_button)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 24)
	box.add_child(row)
	var shop_button := UiKitScript.make_button("🛒  Shop", 48, 120.0)
	shop_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	shop_button.pressed.connect(func() -> void:
		_refresh_shop()
		UiKitScript.show_popup(_shop_popup, _reduced_motion()))
	row.add_child(shop_button)
	var settings_button := UiKitScript.make_button(
			"⚙  Settings", 48, 120.0)
	settings_button.size_flags_horizontal = \
			Control.SIZE_EXPAND_FILL
	settings_button.pressed.connect(func() -> void:
		UiKitScript.show_popup(_settings_popup, _reduced_motion()))
	row.add_child(settings_button)

	var howto := UiKitScript.make_button("How to play", 44)
	howto.pressed.connect(func() -> void:
		UiKitScript.show_popup(_howto_popup, _reduced_motion()))
	box.add_child(howto)

	var footer := UiKitScript.make_label(
			"v%s · progress saved on this device"
			% ProgressStoreScript.APP_VERSION,
			30, Color(0.11, 0.18, 0.34, 0.7))
	box.add_child(footer)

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
		"Boosters (never required to win): 🌈 Rainbow is a wild "
				+ "bubble, 💣 Bomb explodes a tapped bubble and its "
				+ "neighbours, 🔥 Fireball ploughs through bubbles, "
				+ "🎯 +5 Shots adds shots — even to continue after "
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
	_prelevel_title.text = "Level %d" % level_id
	_prelevel_body.text = "%s %s\n🪙%d   %s\nStart with a booster?" % [
			UiLogicScript.goal_icon(goal),
			UiLogicScript.goal_label(goal), economy.coins,
			economy.lives_text(ProgressStoreScript.now_unix())]
	_refresh_prelevel_buttons()
	UiKitScript.show_popup(_prelevel_popup, _reduced_motion())


func _refresh_wallet() -> void:
	if _wallet_label == null:
		return
	var economy: RefCounted = ProgressStoreScript.economy()
	var now: float = ProgressStoreScript.now_unix()
	var refill: String = ""
	if economy.lives_enabled \
			and economy.lives < economy.max_lives:
		refill = "  (+1 in %s)" % EconomyScript.format_countdown(
				economy.seconds_to_next_life(now))
	_wallet_label.text = "🪙 %d    %s%s\n🌈×%d  💣×%d  🔥×%d  🎯×%d" % [
			economy.coins, economy.lives_text(now), refill,
			economy.count("rainbow"), economy.count("bomb"),
			economy.count("fireball"),
			economy.count("extra_5_shots")]


func _build_prelevel_popup() -> void:
	_prelevel_popup = UiKitScript.make_popup(Vector2(840.0, 1120.0))
	add_child(_prelevel_popup["root"])
	var box: VBoxContainer = _prelevel_popup["box"]
	_prelevel_title = UiKitScript.make_label("Level 1", 72)
	box.add_child(_prelevel_title)
	_prelevel_body = UiKitScript.make_label("", 44)
	box.add_child(_prelevel_body)
	for booster in ["rainbow", "fireball"]:
		var button := UiKitScript.make_button("", 44, 120.0)
		button.pressed.connect(func() -> void:
			_prelevel_booster = "" \
					if _prelevel_booster == booster else booster
			_refresh_prelevel_buttons())
		box.add_child(button)
		_prelevel_booster_buttons[booster] = button
	# Rewarded lives refill (5.1): visible only when an ad is
	# actually available and lives are not full. Player choice.
	_prelevel_lives_ad_button = UiKitScript.make_button("", 44, 120.0)
	_prelevel_lives_ad_button.pressed.connect(_on_lives_ad_pressed)
	box.add_child(_prelevel_lives_ad_button)
	var start := UiKitScript.make_button("▶  Start", 56, 140.0)
	start.pressed.connect(_on_prelevel_start)
	box.add_child(start)
	var cancel := UiKitScript.make_button("Cancel", 48, 110.0)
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
		_prelevel_lives_ad_button.text = \
				"📺 Watch ad — refill lives%s" % \
				(" (Test)" if ads.is_fake_backend() else "")
	for booster in _prelevel_booster_buttons.keys():
		var button: Button = _prelevel_booster_buttons[booster]
		var count: int = economy.count(booster)
		var cost: String = "×%d" % count if count > 0 \
				else "🪙%d" % economy.price(booster)
		var selected: bool = _prelevel_booster == booster
		button.text = "%s %s (%s)%s" % [
				EconomyScript.booster_icon(booster),
				EconomyScript.booster_label(booster), cost,
				"  ✓" if selected else ""]
		button.modulate = Color(1.15, 1.05, 0.75) \
				if selected else Color.WHITE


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
				"%s costs 🪙%d. You have 🪙%d.\nWin levels to earn more coins." % [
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
		spend_text = "Buy for 🪙%d? (balance 🪙%d)" % [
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
	_shop_balance_label.text = "🪙 %d%s" % [economy.coins,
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
				"📺 Watch ad — +%d coins%s" % [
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
	var remove_ads_text: String = "🚫 Remove ads — owned ✓" \
			if ProgressStoreScript.remove_ads else \
			"🚫 Remove ads   %s%s" % [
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
							"Balance 🪙%d" % ProgressStoreScript\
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
								"+%d coins — balance 🪙%d" % [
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
			"%s %s ×%d — %s" % [
					EconomyScript.booster_icon(booster),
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
				"Buy ×%d  🪙%d" % [count, price], 40, 110.0)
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
				"That costs 🪙%d. You have 🪙%d.\n" \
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
