extends SceneTree
## Dev tool: render a screen and save a PNG (needs a display or
## Xvfb). Run:
##   xvfb-run godot --path . --script \
##     res://tools/capture_screenshot.gd -- /tmp/shot.png [mode]
## Modes: game (default), pop (deterministic mid-pop, task 2.2),
## home (Home screen, staged progress: levels 1-2 done, task 2.4),
## win (staged win popup), pause (staged pause popup),
## howto (Home + how-to-play popup), rescue (level 3), balloons
## (level 4), boss (level 5) goal boards (task 3.1), specials
## (level 10 mixed), portal (level 9), ceiling (level 10 staged
## two drops down with warning) (task 3.2), map (world map,
## staged progress), settings / shop (Home popups) (task 3.4),
## aim (R1: staged drag showing the solid aim arrow),
## card / play (R2: level-start objective card up / dismissed),
## card_rescue (R2: card on a rescue level, "RESCUE 3 FRIENDS"),
## pause / pause_settings / pause_help (R3: side icon strip and
## the panels behind its gear and question-mark icons).
## Staging uses ProgressStore.reset(), which disables
## persistence, so screenshots never touch the real save.

const ProgressStoreScript := preload(
		"res://scripts/game/progress_store.gd")
const ConsentLogicScript := preload(
		"res://scripts/core/consent_logic.gd")

var _frames: int = 0
var _mode: String = "game"
var _board: Node
var _out_path: String = "/tmp/bubble_sky_screenshot.png"
# R1: capture from a fixed 1080x1920 SubViewport so the layout
# math matches the phone design size even when the OS clamps the
# window to a small desktop screen.
var _capture_viewport: SubViewport


func _init() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	if args.size() > 0:
		_out_path = args[0]
	if args.size() > 1:
		_mode = args[1]
	var capture_h: int = 1920
	if args.size() > 2:
		capture_h = int(args[2])
	if _mode == "splash":
		ProgressStoreScript.reset()
		ProgressStoreScript.set_consent(
				ConsentLogicScript.decline_all(1000.0))
		var splash_scene: PackedScene = load(
				"res://scenes/screens/splash.tscn")
		_board = splash_scene.instantiate()
	elif _mode in ["home", "home_level7", "home_level123",
			"howto", "settings", "shop", "map", "map_prelevel",
			"map_world2", "map_world10", "consent", "privacy",
			"prelevel", "prelevel_full"]:
		# Stage progress so stars/unlocking are visible.
		ProgressStoreScript.reset()
		if _mode != "consent":
			# Staged screens: consent already decided so the
			# first-launch popup does not cover the shot.
			ProgressStoreScript.set_consent(
					ConsentLogicScript.decline_all(1000.0))
		if _mode == "map_world10":
			for level_id in range(1, 475):
				ProgressStoreScript.record_win(
						level_id, 1 + level_id % 3)
		elif _mode == "map_world2":
			for level_id in range(1, 75):
				ProgressStoreScript.record_win(
						level_id, 1 + level_id % 3)
		elif _mode == "home_level7":
			for level_id in range(1, 7):
				ProgressStoreScript.record_win(level_id, 2)
		elif _mode == "home_level123":
			for level_id in range(1, 123):
				ProgressStoreScript.record_win(level_id, 2)
		else:
			ProgressStoreScript.record_win(1, 3)
			ProgressStoreScript.record_win(2, 2)
			ProgressStoreScript.record_win(3, 3)
			ProgressStoreScript.record_win(4, 2)
			ProgressStoreScript.record_win(5, 1)
		var scene_path: String = \
				"res://scenes/screens/world_map.tscn" \
				if _mode in ["map", "map_prelevel",
				"map_world2", "map_world10"] \
				else "res://scenes/screens/home.tscn"
		var scene: PackedScene = load(scene_path)
		_board = scene.instantiate()
	else:
		match _mode:
			"card_rescue":
				ProgressStoreScript.selected_level = 3
			"rescue":
				ProgressStoreScript.selected_level = 3
			"balloons":
				ProgressStoreScript.selected_level = 4
			"boss":
				ProgressStoreScript.selected_level = 5
			"portal":
				ProgressStoreScript.selected_level = 9
			"specials", "ceiling":
				ProgressStoreScript.selected_level = 10
			"level75":
				ProgressStoreScript.selected_level = 75
			"level475":
				ProgressStoreScript.selected_level = 475
		var scene: PackedScene = load("res://scenes/game/game.tscn")
		_board = scene.instantiate()
	_capture_viewport = SubViewport.new()
	_capture_viewport.size = Vector2i(1080, capture_h)
	_capture_viewport.render_target_update_mode = \
			SubViewport.UPDATE_ALWAYS
	root.add_child(_capture_viewport)
	_capture_viewport.add_child(_board)


func _process(_delta: float) -> bool:
	_frames += 1
	if _frames == 5:
		# R2: the objective card shows at level start ("game" /
		# "card"); every staged mid-game mode dismisses it first
		# so only the level-start shot carries the card.
		if _mode in ["game", "card"]:
			_board.debug_stage_objective()
		elif _mode == "card_rescue":
			_board.debug_stage_objective()
		elif _mode not in ["splash", "home", "home_level7",
				"home_level123", "howto", "settings",
				"shop", "map", "map_prelevel", "map_world2",
				"map_world10",
				"consent", "privacy", "prelevel", "prelevel_full"]:
			_board.debug_dismiss_objective()
		match _mode:
			"pop":
				_board.debug_trigger_pop_effect()
			"win":
				_board.debug_show_win_popup()
			"pause":
				_board.debug_show_pause()
			"pause_settings":
				_board.debug_show_pause_panel("settings")
			"pause_help":
				_board.debug_show_pause_panel("help")
			"quit":
				_board._show_quit()
			"aim_dotted":
				ProgressStoreScript.set_string_setting(
						"aiming_mode", "dotted")
				_board.debug_stage_aim()
			"colorblind":
				ProgressStoreScript.set_setting(
						"color_blind", true)
				_board.debug_stage_aim()
			"howto":
				_board._howto_popup["root"].visible = true
			"map_prelevel":
				_board._open_prelevel(6)
			"settings":
				_board._settings_popup["root"].visible = true
			"shop":
				_board._refresh_shop()
				_board._shop_popup["root"].visible = true
			"prelevel":
				# R4: drain one life so the watch-ad lives row is
				# visible (the reported "unlabeled purple heart
				# row" case) when ads are available.
				ProgressStoreScript.economy().lives = \
						ProgressStoreScript.economy().max_lives - 1
				_board._start_level(3)
			"prelevel_full":
				_board._start_level(3)
			"consent":
				_board._consent_popup["root"].visible = true
			"privacy":
				_board._privacy_popup["root"].visible = true
			"ceiling":
				_board.debug_stage_ceiling()
			"boosters":
				_board.debug_stage_boosters()
			"aim":
				_board.debug_stage_aim()
			"lose_extra":
				_board.debug_show_lose_extra()
	# Home/popup modes: wait out stagger pop-in + popup bounce
	# (~1 s) so shots show the settled Design-1 layout.
	var target_frames: int = 5 if _mode == "splash" else \
			85 if _mode in ["home", "home_level7",
			"home_level123", "howto",
			"settings", "shop", "consent", "privacy", "map",
			"map_prelevel", "map_prelevel",
			"map_world2", "map_world10", "prelevel",
			"prelevel_full", "pause_settings", "quit"] else 14
	if _frames < target_frames:
		return false
	var image: Image = _capture_viewport.get_texture().get_image()
	var error: Error = image.save_png(_out_path)
	print("screenshot saved to %s (error %d, size %s, mode %s)"
			% [_out_path, error, str(image.get_size()), _mode])
	quit(0 if error == OK else 1)
	return true
