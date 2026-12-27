extends SceneTree
# Headless check run by the build: does the game start, and do the physics behave?

var failed := false

func expect(ok: bool, what: String) -> void:
	print(("ok   " if ok else "FAIL ") + what)
	failed = failed or not ok

# real seconds: the network does not speed up with the test
func pause(seconds: float) -> void:
	var until := Time.get_ticks_msec() + int(seconds * 1000)
	while Time.get_ticks_msec() < until:
		await process_frame

func ticks(n: int) -> void:
	for i in n:
		await physics_frame

func _initialize() -> void:
	run()

func run() -> void:
	var game = load("res://main.tscn").instantiate()
	root.add_child(game)
	game.can_quit = false
	game.bot_count = 0
	game._reset_round()
	await ticks(30)
	expect(game.area == game.Area.MENU and game.track == "menu", "starts in the main menu with its song")
	game.vessel_done = false
	game.tutorial_done = false
	game._press("menu_vessel", null)
	await ticks(3)
	expect(game.track == "vessel" and game.menu_panels.name.visible, "the vessel button opens vessel creation")
	game.player_name = ""
	for letter in "ACID":
		game._press("vletter", letter)
	game._press("vnext", "colour")
	game._slide(0, 1, 0.42)
	expect(game.rgb[1] == 9, "sliding the laser changes the colour")
	game._press("vnext", "done")
	await ticks(5)
	expect(game.vessel_done and game.area == game.Area.MENU and game.menu_panels.title.visible and game.player_name == "ACID", "done goes back to the title")
	game._press("menu_play", null)
	await ticks(5)
	expect(game.area == game.Area.SKY_ROOM, "PLAY goes straight to the tutorial")
	game._teleport(game.SKY + Vector3(0, 0.75, 8))
	game.tutorial_done = false
	await ticks(60)
	expect(game.player.position.y > 40.0 and game.player.position.y < 41.5, "the tutorial room has a floor")
	game._press("finish_tutorial", null)
	await ticks(90)
	expect(game.tutorial_done and game.player.position.y < 10.0, "finishing the tutorial goes to the stump")
	var rest: float = game.player.position.y - game.HIGH
	expect(rest > 0.6 and rest < 0.85, "player rests on the floor (%.2f)" % rest)

	game.test_hands = [Vector3(-0.3, -0.9, -0.2), Vector3(0.3, -0.9, -0.2)]
	await ticks(5)
	expect(game.player.position.y > game.HIGH + rest + 0.15, "pushing down lifts you (%.2f)" % game.player.position.y)

	var high: float = game.player.position.y
	for i in 6:
		game.test_hands[0].y += 0.02
		game.test_hands[1].y += 0.02
		await ticks(1)
	expect(game.planted[0] == null and game.planted[1] == null, "lifting your hands lets go")
	expect(game.player.position.y > high - 0.12, "you are not dragged back down (%.2f)" % game.player.position.y)

	game.test_hands = []
	for b in game.buttons:
		game._press(b.action, b.value)
	game.bot_count = 0
	game._press("mode", 0)
	game.player.position = Vector3(0, 1, 9)
	await ticks(30)
	expect(not game.in_round, "no tag game without bots")
	game.bot_count = 4
	await ticks(5)
	for mode in 3:
		game._press("mode", mode)
		game.player.position = Vector3(0, 1, 9)
		await ticks(600)
		expect(game.in_round, "mode %d runs a round" % mode)
		expect(game.track == ("forest" if mode == 2 else "tag"), "right song for mode %d (%s)" % [mode, game.track])
	game._press("mode", 2)
	game._start_round()
	await ticks(400)
	expect(not game.player_it and not game.bot_it.has(true), "casual has nobody it")

	game._press("mode", 1)
	game.player.position = game.STUMP_AT + Vector3(0, game.HIGH + 0.75, 0)
	game._start_round()
	game.player_it = false
	game.bot_it.fill(false)
	game.bot_it[0] = true
	game.cooldown = 0.0
	game.bots[1].position = game.bots[0].position
	await ticks(2)
	expect(game.bot_it[0] and game.bot_it[1], "infection spreads and the first one stays infected")
	for i in game.bot_count:
		game.bot_it[i] = true
	game.player_it = true
	game.cooldown = 0.0
	game._finish_tag(true)
	expect(game.result_time > 0.0, "round ends when everyone is infected")
	await ticks(500)
	expect(game.result_time <= 0.0 and game._survivors() > 0, "a new round starts afterwards")

	# type on the keyboard the way a player would
	game._press("page", "NAME")
	game.player_name = ""
	for letter in "CAT":
		game._press("letter", letter)
	expect(game.player_name == "CAT", "typing changes your name")
	game._press("arrow", -1)
	for letter in "MEOW":
		game._press("letter", letter)
	game._press("enter", null)
	expect(game.private_lobby and game.room_code == "MEOW", "ENTER sets a private room code")
	game._press("page", "MODE")
	game._press("option", 1)
	expect(game.mode == 1, "OPTION 2 picks infection")

	# touch every key with a paw
	game.developer = true
	game.owned = game.ITEMS.duplicate()
	game.owned.append("ADMIN")
	game._apply_settings()
	game.developer = false      # keys that need a developer then do nothing while we touch them all
	var pressed := 0
	for panel in game.menu_panels.values():
		panel.visible = true
	game.mod_menu.visible = true
	for b in game.buttons:
		for panel in game.menu_panels.values():
			panel.visible = panel.is_ancestor_of(b.node)
		game.mod_menu.visible = true
		for page in game.mod_pages:
			page.visible = page.is_ancestor_of(b.node)
		if b.action in ["rmute", "rreport", "rgift", "devroom", "wear", "need"]:
			b.node.visible = true
		game.cam_node.visible = game.cam_node.is_ancestor_of(b.node)
		game.set_menu.visible = game.set_menu.is_ancestor_of(b.node)
		game.say_menu.visible = game.say_menu.is_ancestor_of(b.node)
		if (b.value is String and b.value == "ADMIN") or (b.action == "stab" and b.value == 5):
			b.node.visible = true       # only shown to developers, who we are not pretending to be
		game.hands[1].global_position = b.node.global_position
		game.hands[1].visible = true
		b.down = [false, false]
		game._check_buttons()
		pressed += 1 if b.down[1] else 0
		if not b.down[1]:
			print("FAIL untouched key: %s %s shown=%s" % [b.action, b.value, b.node.is_visible_in_tree()])
	expect(pressed == game.buttons.size(), "all %d keys can be touched" % game.buttons.size())
	if game.cam_rec:
		game._cam_stop()
	if game.cam_on:
		game._toggle_camera()
	game.cam_node.visible = false
	game.cam_view.render_target_update_mode = SubViewport.UPDATE_DISABLED
	game.set_menu.visible = false
	game.turn_mode = 0
	game.use_hands = true
	game.voice_on = true
	game.haptics_on = true
	game.music_level = 6
	game.master_level = 10
	game._audio_levels()
	# the settings menu
	game._toggle_settings()
	expect(game.set_menu.visible and not game.mod_menu.visible, "the left menu button opens the settings for everyone")
	game._setting("music+")
	game._setting("vol-")
	game._setting("haptics")
	expect(game.music_level == 7 and game.master_level == 9 and not game.haptics_on, "settings change")
	expect((game.set_labels["music"] as Label3D).text.contains("7") and (game.set_labels["haptics"] as Label3D).text.contains("OFF"), "the settings menu shows the values")
	game._setting("haptics")
	game._setting("music-")
	game._setting("vol+")
	game._toggle_settings()
	expect(not game.set_menu.visible, "the settings menu closes")
	game._toggle_settings()
	game._setting("mainmenu")
	await ticks(10)
	expect(game.area == game.Area.MENU and not game.set_menu.visible, "MAIN MENU returns to the title screen")
	game._toggle_settings()
	expect(not game.set_menu.visible, "the settings menu does not pop up on the main menu")
	game._teleport(game.STUMP_AT + Vector3(0, game.HIGH + 0.75, 0))
	await ticks(10)
	game.mod_menu.visible = false
	game._show_menu("title")
	game.player.position = game.STUMP_AT + Vector3(0, game.HIGH + 0.75, 0)
	game._press("page", "COLOUR")
	game._press("option", 0)
	for digit in "149":
		game._press("letter", digit)
	expect(game._code() == "149", "typing 149 sets the colour code")
	game.worn = []
	game.owned = []
	game._press("wear", "CROWN")
	expect(game.worn.is_empty(), "cannot wear what you have not claimed")
	for item in ["TOP HAT", "CROWN", "GLASSES"]:
		game.owned.append(item)
	game._press("wear", "TOP HAT")
	game._press("wear", "CROWN")
	game._press("wear", "GLASSES")
	expect(game.worn == ["CROWN", "GLASSES"] and game.mirrors[0].get_node("Gear").get_child_count() == 2, "one hat at a time, and it shows on the cat")

	await ticks(30)
	var head: Vector3 = game.camera.global_position
	game._turn(PI / 4.0)
	expect(head.distance_to(game.camera.global_position) < 0.01, "turning keeps your head in place")

	game.worn = []
	game.owned = []
	game.coins = 100
	game._buy("PARTY HAT")
	expect(game.owned == ["PARTY HAT"] and game.worn == ["PARTY HAT"] and game.coins == 85, "buying costs coins and wears the item")
	game.coins = 0
	game._buy("CROWN")
	expect(not "CROWN" in game.owned, "no coins, no crown")

	for outside in [Vector3(60, 3, 0), Vector3(0, 30, 0), Vector3(-36.0, game.HIGH + 1.0, 25)]:
		game._teleport(game.STUMP_AT + Vector3(0, game.HIGH + 0.75, 0))
		await ticks(5)
		var safe: Vector3 = game.player.position
		game.player.position = outside
		await ticks(2)
		expect(game.player.position.distance_to(safe) < 1.0, "out of bounds at %s puts you back" % outside)

	# hurl yourself at walls and the sky
	for push in [Vector3(60, 8, 0), Vector3(0, 60, 0), Vector3(-30, 5, 40)]:
		game._teleport(Vector3(20, 1, 0))
		await ticks(5)
		for i in 200:
			game.player.velocity = push
			await ticks(1)
		expect(game._in_bounds(game.camera.global_position), "cannot escape going %s" % push)

	expect(game.ITEMS.size() == 23, "23 cosmetics")
	game.last_daily = ""
	game.coins = 0
	game._daily()
	expect(game.coins == 100, "the daily reward is 100 coins")
	game._daily()
	expect(game.coins == 100, "only one reward per day")
	game.owned = game.ITEMS.duplicate()
	game._press("wear", "SUNGLASSES")
	game._press("wear", "EYE PATCH")
	game._press("wear", "WIZARD HAT")
	expect(game.worn.has("EYE PATCH") and not game.worn.has("SUNGLASSES") and game.worn.has("WIZARD HAT"), "one hat and one pair of eyewear at a time")
	game.hands[0].visible = true
	game.hands[0].global_position = game.stand_board.to_global(Vector3(0.4, game.stand_sliders[1].y, 0.0))
	game.rgb[1] = 0
	game._check_stand_sliders()
	expect(game.rgb[1] == 9, "paw on the stand's colour bar changes the colour")
	game._press("stab", 1)
	expect(game.stand_cells[0].item == "GLASSES" and game.stand_cells[0].button.action == "wear", "the stand's FACE tab shows glasses")
	expect(not game.stand_dev.node.visible, "the developer icon is hidden from everyone else")

	# push yourself from the stump through the back door into the city
	game.player.position = game.STUMP_AT + Vector3(0, game.HIGH + 0.75, 0)
	await ticks(30)
	for i in 120:
		game.player.velocity.x = -4.0
		await ticks(1)
	await ticks(30)
	expect(game.player.position.x < -game.ARENA - 1.0 and game.player.position.y > game.HIGH, "stump leads into the city (%s)" % game.player.position)
	game._press("mode", 1)
	await ticks(5)
	expect(game.area == game.Area.CITY and game._mode_now() == "CASUAL" and not game.in_round, "city is always casual")
	expect(game.bots[0].position.x < -game.ARENA and game.bots[0].visible, "bots follow you to the city")
	game._teleport(Vector3(game._u(13.0), game.HIGH + 0.75, -12.0))
	await ticks(5)
	game.owned = []
	game.worn = []
	game.coins = 100
	var tag: Dictionary = game.pull_tags[0]
	var tag_parent := (tag.node as Node3D).get_parent() as Node3D
	game.hands[1].visible = true
	game.grips[1] = 1.0
	game.hands[1].global_position = (tag.node as Node3D).global_position
	game._check_pulls()
	game.hands[1].global_position = tag_parent.to_global(tag.rest + Vector3(0, -0.4, 0))
	game._check_pulls()
	expect(game.owned == [tag.item] and game.coins == 100 - int(game.PRICES[tag.item]), "pulling a tag buys the item")
	var treat: Dictionary = game.mall_items.filter(func(f): return f.edible)[0]
	game._teleport((treat.node as Node3D).global_position + Vector3(0, 0.2, -2.5))
	await ticks(5)
	game.hands[1].visible = true
	game.grips[1] = 1.0
	game.hands[1].global_position = (treat.node as Node3D).global_position
	game._update_mall(0.016)
	expect(treat.held == 1, "a paw grabs free mall food")
	var eaten_before: int = game.foods_eaten
	game.hands[1].global_position = game.camera.global_position + game.camera.global_basis.y * -0.12 + game.camera.global_basis.z * -0.1
	game._update_mall(0.016)
	expect(game.foods_eaten == eaten_before + 1, "mall food can be eaten")
	game.grips[1] = 0.0
	game._teleport(Vector3(10, 1, 10))
	await ticks(5)
	expect(game.bots[0].position.x > -game.ARENA and game.in_round, "bots follow you back and the round starts")

	# the beach: walk in, swim and paddle
	game._press("goto", "beach")
	await ticks(60)
	expect(game.area == game.Area.SHORE and game._mode_now() == "CASUAL", "the beach is its own casual map")
	game.player.position = game.BEACH + Vector3(0, -1.5, 50)
	game.player.velocity = Vector3.ZERO
	await ticks(20)
	expect(game.swimming and game._in_bounds(game.camera.global_position), "deep water means swimming (%s)" % game.player.position)
	var depth: float = game.player.position.y
	game.test_hands = [Vector3(-0.3, 0.2, -0.3), Vector3(0.3, 0.2, -0.3)]
	await ticks(2)
	for i in 14:
		game.test_hands[0].y -= 0.05
		game.test_hands[1].y -= 0.05
		await ticks(1)
	expect(game.player.velocity.y > -0.2 or game.player.position.y > depth, "paddling down lifts you (%.2f -> %.2f)" % [depth, game.player.position.y])
	game.test_hands = []
	# pulling the paws back up (pads facing away) must not push you
	game.player.position = game.BEACH + Vector3(0, -1.5, 50)
	game.player.velocity = Vector3.ZERO
	await ticks(10)
	var before_up: float = game.player.position.y
	game.test_hands = [Vector3(-0.3, -0.5, -0.3), Vector3(0.3, -0.5, -0.3)]
	await ticks(2)
	for i in 14:
		game.test_hands[0].y += 0.04
		game.test_hands[1].y += 0.04
		await ticks(1)
	expect(game.player.velocity.y <= 0.0, "recovery strokes do not paddle (vy %.2f)" % game.player.velocity.y)
	game.test_hands = []
	game.player.position = game.BEACH + Vector3(0, 2.0, 80)
	await ticks(5)
	expect(game._in_bounds(game.camera.global_position), "no leaving the beach")
	game._press("goto", "forest")
	await ticks(60)
	expect(game.area == game.Area.FOREST, "back to the stump from the beach")

	# the stump hole, the caves, the mines and the monster
	game._teleport(game.portals[0].node.global_position + Vector3(0, 0.2, 0))
	game.portal_cool = 0.0
	game._check_portals(0.016)
	await ticks(5)
	expect(game.area == game.Area.CAVE and game.camera.global_position.y > -30.0 and game._in_bounds(game.camera.global_position), "the hole in the stump drops into the caves (area %s cam %s portal %s cool %s)" % [game.area, game.camera.global_position, game.portals[0].node.global_position, game.portal_cool])
	game._press("mine", 0)
	await ticks(30)
	expect(game.area == game.Area.CAVE and game.camera.global_position.y < -50.0 and game._in_bounds(game.camera.global_position), "a shaft leads down to the mines (%s)" % game.camera.global_position)
	expect(game.mine_links.size() == 25 and not game._maze_path(Vector2i(0, 0), Vector2i(4, 4)).is_empty() and not game._maze_path(Vector2i(4, 0), Vector2i(0, 4)).is_empty(), "the whole maze is connected")
	game.mon_grace = 0.0
	game.mon_stun = 0.0
	var spot: Vector3 = game.mine_root.to_local(game.player.global_position)
	game.monster.position = Vector3(spot.x + 0.5, 0, spot.z)
	for i in 10:
		game.mon_think = 0.0
		game._update_monster(0.05)
	expect(game.mon_scare > 0.0 and game.scare_face != null and game.camera.global_position.y < -30.0, "the monster's jumpscare starts where you were caught")
	for i in 40:
		game._update_monster(0.05)
	expect(game.scare_face == null and game.camera.global_position.y > -30.0 and game.mon_stun > 0.0, "after the scare the monster sends you back up")
	game._teleport(game.mine_root.to_global(Vector3(-12.0, 0.75, 30.0)))
	await ticks(10)
	game.mon_stun = 0.0
	game.mon_grace = 0.0
	for i in 300:
		game._update_monster(0.1)
	var beast: Vector3 = game.monster.position
	expect(absf(beast.x) < 17.5 and absf(beast.z) < 17.5 and beast.y == 0.0 and not game.mon_chase, "the monster stays in the maze and ignores the lake")
	game.player.position = game.mine_root.to_global(Vector3(0, -1.5, 30.0))
	game.player.velocity = Vector3.ZERO
	await ticks(20)
	expect(game.swimming, "the mine lake is swimmable")
	game._press("cave_hole", 0)
	await ticks(20)
	expect(game.area == game.Area.CAVE and game.camera.global_position.y > -30.0 and game._in_bounds(game.camera.global_position), "an UP ring returns to the caves")
	for spot_name in [Vector3(0, 0.75, -56), Vector3(-56, 0.75, 0), Vector3(56, 0.75, 20), Vector3(0, 0.75, 56), Vector3(0, 0.75, 0)]:
		expect(game._in_bounds(game.CAVE_AT + spot_name), "the cave chamber at %s is in bounds" % spot_name)
	game._teleport(game.CAVE_AT + Vector3(56, -1.5, 0))
	await ticks(20)
	expect(game.swimming, "the underground lake is swimmable")
	game._press("goto", "forest")
	await ticks(30)
	expect(game.area == game.Area.FOREST, "back above ground")

	# a pretend tracked hand
	var tracker := XRHandTracker.new()
	tracker.name = &"/user/hand_tracker/left"
	tracker.has_tracking_data = true
	tracker.hand_tracking_source = XRHandTracker.HAND_TRACKING_SOURCE_UNOBSTRUCTED
	var good := XRHandTracker.HAND_JOINT_FLAG_POSITION_VALID | XRHandTracker.HAND_JOINT_FLAG_POSITION_TRACKED
	for joint in [XRHandTracker.HAND_JOINT_PALM, XRHandTracker.HAND_JOINT_WRIST]:
		tracker.set_hand_joint_flags(joint, good)
		tracker.set_hand_joint_transform(joint, Transform3D(Basis(), Vector3(-0.3, 0.2, -0.3)))
	XRServer.add_tracker(tracker)
	game.use_hands = true
	await ticks(20)
	expect(game.hands[0].visible, "hand tracking moves your paw")
	tracker.set_hand_joint_flags(XRHandTracker.HAND_JOINT_PALM, 0)
	tracker.set_hand_joint_transform(XRHandTracker.HAND_JOINT_PALM, Transform3D())
	var before: Vector3 = game.player.position
	await ticks(20)
	expect(not game.hands[0].visible and game.player.position.distance_to(before) < 0.2, "a hand out of view does not fling you")
	tracker.set_hand_joint_flags(XRHandTracker.HAND_JOINT_PALM, good)
	tracker.set_hand_joint_transform(XRHandTracker.HAND_JOINT_PALM, Transform3D(Basis(), Vector3(-0.3, 0.2, -0.3)))
	await ticks(20)
	game._press("page", "MOVEMENT")
	game._press("enter", null)
	await ticks(2)
	expect(not game.use_hands and not game.hands[0].visible, "hand tracking can be switched off on the PC")

	# the command prompt, typed on the keyboard
	game._teleport(game.STUMP_AT + Vector3(0, game.HIGH + 0.75, 0))
	var run_command := func(line: String) -> void:
		game._press("page", "CMD")
		for letter in line:
			game._press("letter", letter)
		game._press("enter", null)
	run_command.call("BOT 30")
	await ticks(60)
	expect(game.bots.size() == 30 and game._active() == 30, "BOT 30 makes 30 bots")
	run_command.call("BOT 0")
	await ticks(5)
	expect(game.bots.is_empty(), "BOT 0 removes them")
	run_command.call("HELP")
	expect(not "\n".join(PackedStringArray(game.cmd_log)).contains("DEVELOPER"), "HELP hides the developer command")
	run_command.call("CREDITS")
	run_command.call("EXIT")
	run_command.call("DEVELOPER I AM A MINER")
	game.developer = false
	game._press("devroom", null)
	await ticks(5)
	expect(game.player.position.y < 20.0, "only whitelisted developers reach the dev room")
	game.developer = true
	game._apply_settings()
	expect(game.stand_dev.node.visible, "whitelisted developers get the DEV icon")
	game._press("devroom", null)
	await ticks(60)
	expect(game.player.position.y > 70.0 and game.player.position.y < 71.5, "developer phrase goes to the dev room")
	expect("ADMIN" in game.owned, "developers own the ADMIN cosmetic")
	expect(game._video_id("https://youtu.be/dQw4w9WgXcQ?t=5") == "dQw4w9WgXcQ" and game._video_id("https://www.youtube.com/watch?v=dQw4w9WgXcQ&x=1") == "dQw4w9WgXcQ" and game._video_id("hello") == "", "TV reads youtube links")
	# the TV remote and real video clips
	expect(game.tv_clips.size() >= 2, "the TV finds its clips (%d)" % game.tv_clips.size())
	game._press("tvplay", null)
	await ticks(60)
	expect(game.tv_player.stream != null and game.tv_player.is_playing() and not game.tv_player.paused, "PLAY starts a clip")
	var tv_before: float = game.tv_player.stream_position
	for i in 3:
		game._press("tvfast", null)
	for i in 60:
		game._tv_tick(0.016)
		await ticks(1)
	print("TV position %.2f -> %.2f at %sx" % [tv_before, game.tv_player.stream_position, game.TV_SPEEDS[game.tv_speed_at]])
	expect(game.TV_SPEEDS[game.tv_speed_at] == 3.0, "SPEED UP raises the speed")
	game._press("tvslow", null)
	expect(game.TV_SPEEDS[game.tv_speed_at] == 2.0, "SPEED DOWN lowers it")
	game._press("tvpause", null)
	expect(game.tv_player.paused, "PAUSE pauses")
	game._press("tvplay", null)
	expect(not game.tv_player.paused, "PLAY resumes")
	game._press("tvnext", null)
	expect(game.tv_at == 1, "NEXT CLIP changes the clip")
	# the server-side TV: the room's shared position is followed, by catching up
	DirAccess.make_dir_recursive_absolute("user://tvcache")
	DirAccess.copy_absolute("res://tv/Colour_Bars.ogv", "user://tvcache/TESTTESTTES.ogv")
	game._tv_remote({"status": "loading", "id": "TESTTESTTES"})
	expect(game.tv_online == "TESTTESTTES" and game.tv_player.stream == null, "TV waits while the server downloads")
	game._tv_remote({"status": "ready", "id": "TESTTESTTES", "url": "", "pos": 6.0, "paused": false, "speed": 1.0})
	expect(game.tv_loaded == "TESTTESTTES", "TV opens the downloaded video")
	for i in 150:
		game._tv_tick(0.016)
		await ticks(1)
	var shared: float = game.tv_player.stream_position
	print("TV shared position %.2f (target %.2f)" % [shared, game._tv_target()])
	expect(absf(shared - game._tv_target()) < 1.5, "TV catches up to the room's position")
	game._tv_remote({"status": "ready", "id": "TESTTESTTES", "url": "", "pos": shared, "paused": true, "speed": 1.0})
	game._tv_tick(0.016)
	expect(game.tv_player.paused, "server PAUSE pauses the TV")
	game._tv_remote({"status": "none"})
	expect(game.tv_online == "" and game.tv_player.stream == null, "server CLEAR empties the TV")
	game._press("tvclear", null)
	# the fridge and food
	game._press("fridge", null)
	await ticks(2)
	var apple: Dictionary = game.foods[0]
	expect(apple.node.visible, "food shows when the fridge is open")
	game.hands[0].visible = true
	game.hands[0].global_position = apple.node.global_position
	game.grips = [1.0, 0.0]
	var eaten_dev: int = game.foods_eaten
	game._update_foods(0.016)
	expect(apple.held == 0, "grip grabs food")
	game.hands[0].global_position = game.camera.global_position + Vector3(0, -0.1, -0.15)
	game._update_foods(0.016)
	expect(game.foods_eaten == eaten_dev + 1 and apple.home_now, "food at your mouth gets eaten")
	game.hands[0].global_position = apple.node.global_position
	game._update_foods(0.016)
	game.hands[0].global_position = game.dev_room.to_global(Vector3(0, 1.5, -1.0))
	game._update_foods(0.016)
	game.grips = [0.0, 0.0]
	game._update_foods(0.016)
	for i in 120:
		game._update_foods(0.03)
	var fell: float = apple.node.global_position.y - game.DEV_AT.y
	expect(apple.held == -1 and fell < 1.0 and fell > -0.2, "dropped food lands (%.2f)" % fell)
	game.hands[0].visible = false
	game._press("fridge", null)
	game._press("modtab", 2)
	expect(game.mod_tab == 2, "mod menu tabs switch pages")
	game._mod("pool")
	await ticks(30)
	expect(game._in_pool(game.camera.global_position + Vector3(3.0, 0, 0)) and game.player.position.x < game.POOL_X0, "GO POOL puts you beside the pool (%s)" % game.player.position)
	game.player.position = Vector3((game.POOL_X0 + game.POOL_X1) / 2.0, -1.5, (game.POOL_Z0 + game.POOL_Z1) / 2.0)
	game.player.velocity = Vector3.ZERO
	await ticks(20)
	expect(game.swimming and game._in_bounds(game.camera.global_position), "the forest pool is swimmable (%s)" % game.player.position)
	game.player.position = Vector3(game.GAZEBO_AT.x, 1.0, game.GAZEBO_AT.z)
	await ticks(30)
	expect(game.player.position.y > 0.2 and game.player.position.y < 1.5, "the gazebo floor holds you (%.2f)" % game.player.position.y)
	game.player.position = game.HILLS[3] + Vector3(0, 6, 0)
	game.player.velocity = Vector3.ZERO
	await ticks(40)
	expect(game.player.position.y > 1.3, "hills are solid (%.2f)" % game.player.position.y)
	game._roster()
	expect(game.roster_rows[0].name.text.contains("(YOU)") and game.roster_rows[0].name.visible, "the gazebo board lists you")
	var fake := Node3D.new()
	game.add_child(fake)
	game.remotes[777] = {"root": fake, "skin": null, "data": {"name": "PAL", "colour": "900"}, "to": [], "it": false, "playback": null}
	game._roster()
	expect(game.roster_rows[1].name.text == "PAL" and game.roster_rows[1].mute.visible, "other players get a row with mute and report")
	game._press("rmute", 1)
	expect(game.muted_ids.has(777), "MUTE mutes them")
	game._press("rreport", 1)
	expect(game.reported_ids.has(777), "REPORT reports them")
	game._press("rmute", 1)
	game.remotes.erase(777)
	fake.queue_free()
	game._roster()
	expect(not game.roster_rows[1].name.visible, "the row goes when they leave")
	game._teleport(game.DEV_AT + Vector3(0, 0.75, 0))
	await ticks(5)
	game._press("dev_exit", null)
	await ticks(5)

	# clicking with the mouse
	game._press("page", "ROOM")
	game._move_cursor(game._icon_pos(3))
	game._click()
	expect(game.page == "MODE", "clicking an icon opens its window")
	expect(game.win_open, "the window is open")
	game._move_cursor(game._close_at())
	game._click()
	expect(not game.win_open and not game.win.visible, "the red X closes the window")
	game._press("togglewin", null)
	var before_drag: Vector2 = game.win_at
	game.win_at += Vector2(0.1, 0.05)
	game._place_window()
	expect(game.win_at != before_drag and game.win.position.x == game.win_at.x, "the window can be moved")
	game.set_physics_process(false)
	game.hands[0].visible = true
	game.hands[0].global_position = game.pad.to_global(Vector3(-0.24, 0.19, 0.03))
	game.trigger = [1.0, 0.0]
	game.clicking = [false, false]
	game._check_mouse()
	expect(game.cursor_at.x < -0.7 and game.cursor_at.y > 1.55, "a paw on the pad moves the pointer (%s)" % game.cursor_at)

	game.set_physics_process(true)
	game.trigger = [0.0, 0.0]

	# reading GitHub's answer
	game.version = 99
	game.updating = true
	game._on_latest(HTTPRequest.RESULT_SUCCESS, 200, '{"tag_name": "build-99", "assets": []}')
	expect(str(game.cmd_log.back()).contains("latest") and not game.updating, "UPDATE knows when you are up to date")
	game._on_latest(HTTPRequest.RESULT_SUCCESS, 200, '{"tag_name": "build-100", "assets": [{"name": "x.apk", "browser_download_url": "https://example.com/x.apk"}]}')
	expect(str(game.cmd_log.back()).contains("No download"), "UPDATE only downloads from your repository")
	# credits song at the computer
	game._teleport(game.STUMP_AT + Vector3(0, game.HIGH + 0.75, 0))
	game._press("page", "CREDITS")
	await ticks(5)
	expect(game.track == "credits", "credits song plays with the credits")
	game._press("page", "ROOM")

	# a second player on a real server
	game.bot_count = 3
	game.server_url = "ws://127.0.0.1:8765"
	game.private_lobby = false     # an earlier check made a private room
	game._connect()
	var friend = load("res://net.gd").new()
	root.add_child(friend)
	var got := []
	friend.received.connect(func(m): got.append(m))
	var reasons := []
	friend.dropped.connect(func(r): reasons.append(r))
	for i in 600:
		await process_frame
		if game.online:
			break
	friend.start("ws://127.0.0.1:8765", {"t": "join", "room": "PUBLIC", "code": "FRIEND", "name": "PAL", "colour": "900"})
	for i in 600:
		await process_frame
		if game.remotes.size() == 1:
			break
	expect(game.online and game.remotes.size() == 1 and game._active() == 0, "a real player appears and bots step aside")
	friend.send({"t": "state", "p": [10, 1.5, 10, 0, 9.8, 1, 10, 0, 0, 0, 1, 10.2, 1, 10, 0, 0, 0, 1]})
	await pause(1.0)
	var pal: Dictionary = game.remotes.values()[0]
	expect(pal.root.position.distance_to(Vector3(10, 0.76, 10)) < 0.5, "their movements show up")
	expect(got.any(func(m): return m.t == "state"), "they receive your movements")

	# ---- the school and its Windows 11 style PCs
	game.test_hands = []
	game._press("goto", "school")
	await ticks(20)
	expect(game.area == game.Area.SCHOOL and game._in_bounds(game.camera.global_position), "the school map opens in bounds")
	expect(game.lab_pcs.size() == 17, "the lab has 17 PCs (%d)" % game.lab_pcs.size())
	var s_first: Dictionary = game.lab_pcs[0]
	game._teleport(game.SCHOOL_AT + Vector3(-34.0, 0.75, -20.6))
	await ticks(30)
	s_first.auto = true
	game._lab_frame(0.016)
	print("lab debug: area=%s built=%s phase=%s dist=%.2f auto=%s" % [game.area, s_first.desk.built, s_first.desk.phase, game.camera.global_position.distance_to(s_first.screen.global_position), s_first.auto])
	var s_desk = s_first.desk
	expect(s_desk.built and s_desk.phase != "off", "a PC wakes up when you walk up to it (%s)" % s_desk.phase)
	s_desk.tick(4.0)
	expect(s_desk.phase == "lock", "the PC boots to the lock screen (%s)" % s_desk.phase)
	s_desk.click_at(Vector2(640, 300))
	expect(s_desk.phase == "signin", "a click goes to sign in")
	s_desk.click_at(Vector2(640, 476))
	expect(s_desk.phase == "desktop", "signing in reaches the desktop (%s)" % s_desk.phase)
	for app in s_desk.APPS:
		s_desk.open_app(app)
	expect(s_desk.windows.size() == s_desk.APPS.size(), "every app opens (%d of %d)" % [s_desk.windows.size(), s_desk.APPS.size()])
	s_desk.tick(0.6)
	s_desk._toggle_start()
	expect(s_desk.start_panel.visible, "the start menu opens")
	s_desk._start_filter()
	s_desk.start_search.text = "calc"
	s_desk._start_filter()
	expect(s_desk.start_results.get_child_count() >= 1, "start menu search finds Calculator")
	s_desk._close_popups()
	# the calculator really calculates
	var s_calc: Dictionary = {}
	for w in s_desk.windows:
		if w.app == "calc":
			s_calc = w
	for k in ["1", "2", "x", "3", "="]:
		s_calc.state.press.call(k)
	expect(s_calc.state.entry == "36", "12 x 3 = 36 (got %s)" % s_calc.state.entry)
	s_desk._set_dark(true)
	s_desk._set_dark(false)
	s_desk._desktop_action("folder")
	expect((game.lab_fs["c"]["Desktop"]["c"] as Dictionary).has("New folder"), "right click New folder makes a folder on the desktop")
	# the laser: aiming at the screen moves the cursor, and the other PCs share the drive
	var s_head: Vector3 = game.camera.global_position
	var s_screen: Vector3 = s_first.screen.global_position
	var s_way := (s_screen - s_head).normalized()
	game.lab_ray = [{"from": s_head, "way": s_way, "pulled": false}, {"from": s_head, "way": Vector3.UP, "pulled": false}]
	await ticks(3)
	expect(game.lab_aim[0] == 0 and s_desk.cursor.visible, "the laser finds the monitor")
	game.lab_ray = []
	await ticks(3)
	var s_second = game.lab_pcs[1].desk
	s_second.build()
	expect((s_second._folder_at(["Desktop"])["c"] as Dictionary).has("New folder"), "the network drive is shared by every PC")
	s_desk.power_toggle()
	expect(s_desk.phase == "off", "the monitor power button turns it off")
	# ---- the sky and the wings
	game.developer = true
	game._press("goto", "sky")
	await ticks(20)
	expect(game.area == game.Area.SKYLANDS and game._in_bounds(game.camera.global_position), "The Sky opens for developers")
	game._press("goto", "sky")
	game._mod("wings")
	expect(game.wings_on and game.wings_root.visible, "the mod menu toggles wings on")
	game.wing_force = "spread"
	game.wing_spread = 1.0
	game._teleport(game.SKYLANDS_AT + Vector3(0, 60, 0))
	game.player.velocity = Vector3(0, 0, -12)
	var s_y0: float = game.camera.global_position.y
	var s_z0: float = game.camera.global_position.z
	await ticks(144)
	var s_drop: float = s_y0 - game.camera.global_position.y
	var s_flown: float = s_z0 - game.camera.global_position.z
	print("wings: dropped %.1f m while flying %.1f m in 2 s" % [s_drop, s_flown])
	expect(s_drop < 8.0 and s_flown > 15.0, "wings glide instead of falling")
	game._mod("wings")
	game._teleport(game.SKYLANDS_AT + Vector3(0, 60, 0))
	game.player.velocity = Vector3(0, 0, -12)
	s_y0 = game.camera.global_position.y
	await ticks(144)
	var s_drop2: float = s_y0 - game.camera.global_position.y
	expect(s_drop2 > s_drop * 2.0, "without wings you drop much faster (%.1f m)" % s_drop2)
	game._mod("wings")
	# flapping with no forward speed climbs: the hands go down, the cat goes up
	game.wing_force = "spread"
	game._teleport(game.SKYLANDS_AT + Vector3(0, 60, 0))
	game.player.velocity = Vector3.ZERO
	var s_up := -99.0
	for stroke in 3:
		for step in 12:
			var h := 0.35 - step * 0.05
			game.test_hands = [Vector3(-1.0, h, -0.2), Vector3(1.0, h, -0.2)]
			await ticks(1)
			s_up = maxf(s_up, game.player.velocity.y)
		for step in 8:
			var h2 := -0.25 + step * 0.075
			game.test_hands = [Vector3(-1.0, h2, -0.2), Vector3(1.0, h2, -0.2)]
			await ticks(1)
	game.test_hands = []
	print("flap: best upward speed %.1f m/s" % s_up)
	expect(s_up > 1.5, "flapping the wings lifts you (%.1f m/s up)" % s_up)
	game.test_hands = [Vector3(-1.0, 0.1, -0.2), Vector3(1.0, 0.1, -0.2)]
	game.wing_force = "spread"
	await ticks(40)
	var open_rig: Dictionary = game.wing_rigs[0]
	var open_reach: float = (open_rig.pose[0] as Vector3).distance_to(open_rig.pose[6])
	expect(open_rig.bones.size() == 6 and (open_rig.pose[2] as Vector3).distance_to(open_rig.pose[3]) > 0.1, "each wing has six bones")
	game.test_hands = []
	game.wing_force = "stow"
	await ticks(60)
	var s_stowed: float = (open_rig.pose[0] as Vector3).distance_to(open_rig.pose[6])
	game.wing_force = "wrap"
	await ticks(60)
	var s_high: float = (open_rig.pose[6] as Vector3).y - (open_rig.pose[0] as Vector3).y
	expect(s_stowed < open_reach * 0.7, "stowed wings fold in (%.2f against %.2f)" % [s_stowed, open_reach])
	expect(s_high > 0.9 and (open_rig.cloak[0] as Node3D).scale.y > 0.8, "wrapped wings rise behind you with feathers draped round the front (%.2f m up)" % s_high)
	game._mod("wingcolour")
	game._mod("wingtip")
	game._mod("wingglow")
	var d_first: StandardMaterial3D = (open_rig.feathers[0].node as MeshInstance3D).material_override
	var d_last: StandardMaterial3D = (open_rig.feathers[open_rig.feathers.size() - 1].node as MeshInstance3D).material_override
	expect(d_first.emission_energy_multiplier > 0.5 and d_first.albedo_color != d_last.albedo_color, "wing colour, tip colour and glow can be changed")
	game._mod("wingglow")
	game.wing_hue = 0
	game.wing_tip = 0
	game._wing_paint()
	game.wing_force = ""
	game._mod("wings")
	# the camera tablet
	game._teleport(game.SKYLANDS_AT + Vector3(0, 0.75, 3))
	await ticks(5)
	game._mod("camera")
	await ticks(10)
	expect(game.cam_on and game.cam_node.visible, "the mod menu brings out the camera")
	game._mod("camera")
	game.developer = false
	game._press("camtoggle", null)
	expect(game.cam_on, "everyone can take out the camera, not only developers")
	game.developer = true
	var c_head: Vector3 = game.camera.global_position
	game._press("camview", 0)
	await ticks(90)
	var c_eye: Vector3 = game.cam_eye.global_position
	var c_look: Vector3 = -game.cam_eye.global_basis.z
	expect(c_eye.distance_to(c_head) > 1.2 and c_look.dot((c_head - c_eye).normalized()) > 0.95, "selfie view looks back at you (%.1f m away)" % c_eye.distance_to(c_head))
	game._press("camview", 2)
	await ticks(120)
	c_eye = game.cam_eye.global_position
	c_look = -game.cam_eye.global_basis.z
	var c_fwd: Vector3 = -game.camera.global_basis.z
	expect((c_eye - c_head).dot(c_fwd) < -1.0 and c_look.dot(c_fwd) > 0.7, "third person view sits behind you")
	game._press("camflip", null)
	await ticks(150)
	c_eye = game.cam_eye.global_position
	expect((c_eye - c_head).dot(c_fwd) > 1.0, "flip puts the third person camera in front")
	game._press("camflip", null)
	game._press("camview", 1)
	await ticks(60)
	expect(game.cam_eye.global_position.distance_to(c_head) < 0.3, "first person view sits in your head")
	game._press("camfov", 5)
	game._press("camsmooth", -1)
	expect(game.cam_fov == 85 and game.cam_smooth == 3, "fov and smoothing change")
	game._press("camview", 0)
	await ticks(5)
	expect(game.cam_avatar.visible and game.cam_avatar.get_node("PawL") != null and game.cam_avatar.get_child_count() > 5, "the camera sees the full cat model")
	# recording writes a real .avi
	expect(game._cam_start(), "a video file can be started")
	var c_jpg: PackedByteArray = Image.create(640, 360, false, Image.FORMAT_RGB8).save_jpg_to_buffer(0.7)
	for k in 10:
		game._avi_frame(c_jpg)
	game._cam_stop()
	var c_file := FileAccess.open(game.cam_path, FileAccess.READ)
	var c_head_bytes: PackedByteArray = c_file.get_buffer(12)
	c_file.seek(48)
	var c_frames: int = c_file.get_32()
	expect(c_head_bytes.get_string_from_ascii() == "RIFF" or c_head_bytes.slice(0, 4).get_string_from_ascii() == "RIFF", "the video starts with a RIFF header")
	expect(c_frames == 10 and c_file.get_length() > 10 * c_jpg.size(), "the video holds all ten frames (%d)" % c_frames)
	c_file.close()
	game._press("camtoggle", null)
	expect(not game.cam_on and not game.cam_node.visible, "the camera puts away")
	game._teleport(game.SKYLANDS_AT + Vector3(0, -100, 0))
	await ticks(10)
	expect(game.camera.global_position.y > -10.0, "falling out of the sky puts you back on the island")
	game.developer = false
	game._press("goto", "forest")
	await ticks(30)

	game.developer = true
	game._command("MODKEY WRONGKEY99")
	await pause(0.5)
	expect(not game.moderator, "a wrong mod key is refused")
	game._command("MODKEY CITESTKEY123")
	await pause(0.5)
	expect(game.moderator, "the right mod key works")
	game._mod("ban")
	game._shoot(pal.root.position + Vector3(0, 0.6, 3), Vector3(0, 0, -1))
	await pause(1.0)
	# the goodbye note can be lost as the server hangs up, so either sign counts
	expect(game.remotes.is_empty() and (got.any(func(m): return m.t == "bye") or not reasons.is_empty()),
		"the ban gun removes them (left=%d, friend told=%s)" % [game.remotes.size(), reasons])
	game._mod("kick")
	await ticks(10)
	var before_bots: int = game._active()
	game._shoot(game.bots[0].global_position + Vector3(0, 0.6, 3), Vector3(0, 0, -1))
	expect(game._active() == before_bots - 1, "the kick gun removes a bot")
	game._toggle_mods()
	expect(game.mod_menu.visible, "developers can open the mod menu")
	game._mod_tab(0)
	game._mod_move(0, 1)
	game._mod_move(0, 1)
	expect(game.mod_row == 2, "the stick moves down the list")
	game._mod_move(0, -1)
	game._mod_move(0, -1)
	game._mod_move(0, -1)
	expect(game.mod_row == game.mod_data[0][1].size() - 1, "the list wraps round")
	game._mod_tab(0)
	var m_fly: bool = game.fly
	game._mod_select()
	expect(game.fly != m_fly and (game.mod_rows[0].state as Label3D).text == ("ON" if game.fly else "OFF"), "the trigger switches the chosen line")
	game._mod_select()
	game._mod_move(1, 0)
	expect(game.mod_tab == 1 and game.mod_row == 0, "the stick changes page")
	game._mod_frame(0.016)
	game.mod_menu.visible = false

	# horror mode, early test
	game._press("menu_warn", null)
	expect(game.menu_panels["warning"].visible, "a big warning comes before horror mode")
	game.mimic_enabled = false
	game._press("menu_horror", null)
	await ticks(10)
	expect(game.area == game.Area.HORROR and game.hearts == 3 and game.sanity == 100 and game.horror_hud.visible, "the main menu starts horror mode with 3 hearts and full sanity")
	var tallest := 0.0
	for gx in range(-240, 241, 20):
		for gz in range(-240, 241, 20):
			tallest = maxf(tallest, game._hill(gx, gz))
	expect(tallest > 6.0 and game._hill(0, 10) == 0.0, "the forest has hills (up to %.1f m) and flat ground at the start" % tallest)
	expect(game.horror_built and game.player.global_position.y < game.HORROR_AT.y + 2.0, "you stand on the ground")
	game.horror_zones = [
		{"key": "HEAL", "centre": game.HORROR_AT + Vector3(-8, 0, -6)},
		{"key": "HURT", "centre": game.HORROR_AT + Vector3(0, 0, -6)},
		{"key": "SANITY", "centre": game.HORROR_AT + Vector3(8, 0, -6)}]
	game._horror_frame(121.0)
	expect(game.sanity == 99, "sanity falls 1%% every 2 minutes (%d)" % game.sanity)
	game._horror_frame(100.0)
	expect(game.sanity == 99, "not before the 2 minutes are up")
	game._teleport(game.HORROR_AT + Vector3(0, 0.75, -6))
	await ticks(10)
	expect(game.hearts == 2, "the hurt box takes a heart (%d)" % game.hearts)
	expect(game.cam_avatar.get_node_or_null("Wounds") != null and game.cam_avatar.get_node("Wounds").get_child_count() > 3, "cuts and wounds show on the body after being hurt")
	await ticks(60)
	expect(game.hearts == 2, "and not another one straight away")
	await ticks(90)
	expect(game.hearts == 1, "the next heart goes after 1.5 seconds (%d)" % game.hearts)
	game._teleport(game.HORROR_AT + Vector3(-8, 0.75, -6))
	await ticks(200)
	expect(game.hearts == 3, "the heal box gives hearts back (%d)" % game.hearts)
	expect(game.cam_avatar.get_node_or_null("Wounds") == null, "and the wounds heal")
	game.sanity = 50
	game._teleport(game.HORROR_AT + Vector3(8, 0.75, -6))
	await ticks(144)
	expect(game.sanity >= 55 and game.sanity <= 65, "the sanity box gives sanity back (%d)" % game.sanity)
	game.hearts = 1
	game.horror_hurt = 0.0
	game._teleport(game.HORROR_AT + Vector3(0, 0.75, -6))
	await ticks(10)
	expect(game.hearts == 0 and game.horror_dead > 0.0, "no hearts left means you die")
	expect(game.gore_pieces.size() > 150, "dying to the hurt box bursts you into organs (%d pieces)" % game.gore_pieces.size())
	var d_spot: Vector3 = game.player.global_position
	for k in 40:
		game.player.velocity = Vector3(6.0, 0.0, 4.0)
		await ticks(1)
	expect(game.player.global_position.distance_to(d_spot) < 0.2, "a dead player does not move (%.2f m)" % game.player.global_position.distance_to(d_spot))
	await ticks(100)
	var g_rest := 0
	for g in game.gore_pieces:
		if g.rest:
			g_rest += 1
	expect(g_rest > game.gore_pieces.size() / 2 and game.gore_root.get_child_count() > game.gore_pieces.size(), "the pieces land and leave blood on the floor")
	await ticks(250)
	expect(game.hearts == 3 and game.player.global_position.distance_to(game.HORROR_AT + game.HORROR_SPAWN) < 2.0, "and you wake up at the start with 3 hearts")
	expect(game.gore_pieces.is_empty() and game.hands[0].scale.x == 1.0 and game.gore_screen.get_child_count() == 0, "the gore is cleaned away when you wake up")
	game.gore_on = false
	game.hearts = 1
	game.horror_hurt = 0.0
	game._teleport(game.HORROR_AT + Vector3(0, 0.75, -6))
	await ticks(10)
	expect(game.hearts == 0 and game.gore_pieces.is_empty(), "with gore switched off nothing bursts")
	await ticks(250)
	game.gore_on = true
	# the mimic
	game.horror_zones = []
	game.mimic_enabled = true
	game.sanity = 100
	game._teleport(game.HORROR_AT + game.HORROR_SPAWN)
	await ticks(5)
	var ahead: Vector3 = -game.camera.global_basis.z
	ahead.y = 0.0
	ahead = ahead.normalized()
	var eye: Vector3 = game.camera.global_position
	game.mimic.global_position = Vector3(eye.x, game.HORROR_AT.y, eye.z) + ahead * 6.0
	await ticks(3)
	expect(game.sanity == 40, "seeing the mimic costs 60%% sanity (%d)" % game.sanity)
	await ticks(20)
	expect(game.sanity == 40, "but only once per sighting")
	expect(game.mimic_cat.visible and not game.mimic_true.visible, "it looks like a normal player")
	game.mic_talk = 0.6
	game.mic_level = 0.5
	await ticks(60)
	expect(game.mimic_state == 1 and game.mimic_true.visible and not game.mimic_cat.visible, "speaking into the mic reveals its true form")
	var far: float = game.mimic.global_position.distance_to(game.player.global_position)
	await ticks(36)
	expect(game.mimic.global_position.distance_to(game.player.global_position) < far - 3.0, "and it chases you")
	game.mimic.global_position = game.player.global_position + Vector3(4, 0, 0)
	await ticks(20)
	expect(game.mimic_state == 2, "it grabs you first")
	await ticks(100)
	expect(game.mimic_black and game.hearts == 0 and game.horror_dead > 0.0 and game.horror_note.text.contains("Russian"), "when it catches you it kills you with the right message")
	game.mic_level = 0.0
	await ticks(250)
	expect(game.hearts == 3 and game.mimic_state == 0 and game.mimic_cat.visible and not game.mimic_true.visible, "it goes back to looking like a player when you wake up")
	game.mic_level = 0.0
	# looking at it for 10 seconds
	game._teleport(game.HORROR_AT + game.HORROR_SPAWN)
	await ticks(5)
	ahead = -game.camera.global_basis.z
	ahead.y = 0.0
	ahead = ahead.normalized()
	eye = game.camera.global_position
	game.mimic.global_position = Vector3(eye.x, game.HORROR_AT.y, eye.z) + ahead * 6.0
	game.mimic_gaze = 9.9
	await ticks(20)
	expect(game.mimic_state == 1 and game.mimic_true.visible, "staring at it for 10 seconds turns it into the monster")
	game._mimic_reset()
	# the final boss
	game._enter_boss()
	await ticks(15)
	expect(game.area == game.Area.BOSS and game.boss_hp == 10000 and game.boss_hud.visible, "the boss field opens from the dev menu")
	expect(game.track == "boss", "with the boss music")
	game.disaster_clock = 9999.0
	game._disaster_at("meteor", game.player.global_position)
	await ticks(130)
	expect(game.player_hp < 100.0 and game.disasters.is_empty(), "a meteor landing on you hurts (%d)" % game.player_hp)
	var hp_before: float = game.player_hp
	game._disaster_at("bolt", game.player.global_position)
	await ticks(90)
	expect(game.player_hp < hp_before, "lightning hurts")
	game._disaster_at("twister", game.BOSS_AT + Vector3(0, 0, 40))
	game._disaster_at("quake", Vector3.ZERO)
	await ticks(5)
	expect(game.disasters.size() == 2, "a tornado and an earthquake are running")
	# mini me: a developer cosmetic that follows you and reacts
	game.worn = ["MINI ME"]
	await ticks(10)
	expect(game.mini != null and game.mini.visible, "mini me appears when you wear him")
	expect(game.mini_talk != null, "and he can talk")
	game._mini_react("pat")
	expect(game.mini_talk.text != "", "patting him makes him react")
	game.mini_state = 2
	await ticks(5)
	expect(game.mini.global_position.y > game.player.global_position.y + 0.4, "on your shoulder he rides up high")
	game.mini_state = 0
	game.mini.global_position = game.player.global_position + Vector3(1.6, 0, 0.3)
	# he stands on the floor, not in the air
	game.mini_wander = 99.0
	await ticks(30)
	var floor_q := PhysicsRayQueryParameters3D.create(game.mini.global_position + Vector3.UP * 1.5, game.mini.global_position + Vector3.DOWN * 6.0, 1)
	floor_q.exclude = [game.player.get_rid()]
	var floor_hit: Dictionary = game.get_world_3d().direct_space_state.intersect_ray(floor_q)
	expect(not floor_hit.is_empty() and absf(game.mini.global_position.y - floor_hit.position.y) < 0.06, "mini me stands on the floor")
	# more reactions
	game._mini_react("spin")
	expect(game.mini_anim == "spin", "he spins when you spin")
	game._mini_react("sleep")
	expect(game.mini_pose == "sleep", "he falls asleep")
	game._mini_react("wake")
	expect(game.mini_pose == "", "and wakes up")
	game.mini_still = 30.0
	game.player.velocity = Vector3.ZERO
	await ticks(3)
	expect(game.mini_pose == "", "he never sits or sleeps: he always follows you")
	game.mini_wander = 99.0
	game.mini.global_position = game.player.global_position + Vector3(0.6, 0, 0.3)
	await ticks(5)
	var was: Vector3 = game.mini.global_position
	await ticks(60)
	await ticks(60)
	# a tree may stand in the way: he stops at it, so the bar is one metre
	expect(game.mini.global_position.distance_to(game.player.global_position) < 1.0, "and he trots back close to you (%.2f m)" % game.mini.global_position.distance_to(game.player.global_position))
	expect(game.CATEGORIES[5][0] == "PETS" and "MINI ME" in game.CATEGORIES[5][1] and not ("MINI ME" in game.CATEGORIES[3][1]), "mini me sits in his own PETS tab, not BACK")
	# hanging off your hand (the hand code hides empty hands each physics frame, so step the mini directly)
	game.grips[0] = 1.0
	game.hands[0].visible = true
	game.hands[0].global_position = game.mini.global_position + Vector3(0, 0.2, 0)
	game._mini_frame(1.0 / 72.0)
	expect(game.mini_held == 0, "grab him and he hangs on")
	for k in 40:
		game.hands[0].visible = true
		game.hands[0].global_position += Vector3(0.06, 0.01, 0)
		game._mini_frame(1.0 / 72.0)
	expect(game.mini.global_position.distance_to(game.hands[0].global_position) < 0.6, "he stays hanging off the hand while you move (%.2f m)" % game.mini.global_position.distance_to(game.hands[0].global_position))
	expect(absf(game.mini_ang) > 0.02, "and swings from it")
	game.grips[0] = 0.0
	game._mini_frame(1.0 / 72.0)
	expect(game.mini_held == -1, "let go and he drops")
	game.hands[0].visible = false
	# talking to him
	game._toggle_say()
	expect(not game.say_menu.visible, "the keyboard does not open unless you hold him")
	game._on_message({"t": "mini", "text": "hello there, friend"})
	expect(game.mini_talk.text == "hello there, friend", "his AI reply shows above his head")
	game._say_press("saykey", "h")
	game._say_press("saykey", "i")
	expect(game.say_text == "hi", "the keyboard types")
	game._say_press("saydel", null)
	expect(game.say_text == "h", "and deletes")
	game._say_press("saysend", null)
	expect(game.say_text == "", "SAY sends it and clears the box")
	game.worn = []
	await ticks(5)
	expect(not game.mini.visible, "take him off and he goes away")
	game._boss_clear()
	game.player_hp = 1.0
	game._boss_hurt(5.0)
	expect(game.boss_dead_p > 0.0 and game.boss_note.text == "YOU DIED", "you can die in the boss field")
	await ticks(250)
	expect(game.player_hp == 100.0 and game.boss_dead_p <= 0.0, "and you come back with full health")
	game.disaster_clock = 9999.0
	game.heart_clock = 9999.0
	game._boss_clear()
	game.player_hp = 30.0
	game._boss_heart_at(game.player.global_position + Vector3(0, 1.0, 0))
	await ticks(5)
	expect(game.player_hp == 70.0 and game.boss_hearts.is_empty(), "a heart heals 40%% (%d)" % game.player_hp)
	game.player_hp = 100.0
	game.boss_gun.global_position = game.BOSS_AT + Vector3(0, 6, 40)
	game.boss_gun.global_rotation = Vector3.ZERO
	await ticks(2)
	game._boss_shoot(1)
	expect(game.boss_hp == 9999, "one shot takes one health point (%d)" % game.boss_hp)
	game.boss_gun.global_position = game.BOSS_AT + Vector3(60, 6, 40)
	game._boss_shoot(1)
	expect(game.boss_hp == 9999, "shots that miss the tree do nothing")
	game.boss_hp = 5000
	await ticks(3)
	expect(game.boss_phase == 1, "the tree turns red at half health")
	game.boss_hp = 1
	game.boss_gun.global_position = game.BOSS_AT + Vector3(0, 6, 40)
	game._boss_shoot(1)
	await ticks(5)
	expect(game.boss_hp == 0 and game.boss_note.text.contains("FALLEN"), "it falls at zero")
	game._teleport(game.STUMP_AT + Vector3(0, game.HIGH + 0.75, 0))
	await ticks(5)
	expect(not game.boss_hud.visible, "the boss bar goes away outside the boss field")
	game._teleport(game.STUMP_AT + Vector3(0, game.HIGH + 0.75, 0))
	await ticks(10)
	expect(not game.horror_hud.visible, "the horror HUD goes away outside horror mode")

	quit(1 if failed else 0)
