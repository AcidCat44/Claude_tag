extends SceneTree
# Headless check run by the build: does the game start, and do the physics behave?

var failed := false

func expect(ok: bool, what: String) -> void:
	print(("ok   " if ok else "FAIL ") + what)
	failed = failed or not ok

func ticks(n: int) -> void:
	for i in n:
		await physics_frame

func _initialize() -> void:
	run()

func run() -> void:
	var game = load("res://main.tscn").instantiate()
	root.add_child(game)
	game.bots_on = false
	game.dev = false
	game._reset_round()
	await ticks(90)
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
	game.bots_on = false
	game._press("mode", 0)
	game.player.position = Vector3(0, 1, 9)
	await ticks(30)
	expect(not game.in_round and not game.music.playing, "no tag game without bots")
	game.bots_on = true
	game.bot_count = 4
	for mode in 3:
		game._press("mode", mode)
		game.player.position = Vector3(0, 1, 9)
		await ticks(600)
		expect(game.in_round, "mode %d runs a round" % mode)
		expect(game.music.playing == (mode != 2), "song plays only in tag and infection")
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
	var pressed := 0
	for b in game.buttons:
		game.hands[0].global_position = b.node.global_position
		game.hands[0].visible = true
		b.down = [false, false]
		game._check_buttons()
		pressed += 1 if b.down[0] else 0
	expect(pressed == game.buttons.size(), "all %d keys can be touched" % game.buttons.size())
	game.player.position = game.STUMP_AT + Vector3(0, game.HIGH + 0.75, 0)
	game._press("page", "COLOUR")
	game._press("option", 0)
	for digit in "149":
		game._press("letter", digit)
	expect(game._code() == "149", "typing 149 sets the colour code")
	game.worn = []
	game._press("wear", "TOP HAT")
	game._press("wear", "CROWN")
	game._press("wear", "GLASSES")
	expect(game.worn == ["CROWN", "GLASSES"] and game.mirrors[1].get_node("Gear").get_child_count() == 2, "one hat at a time, and it shows on the cat")

	await ticks(30)
	var head: Vector3 = game.camera.global_position
	game._turn(PI / 4.0)
	expect(head.distance_to(game.camera.global_position) < 0.01, "turning keeps your head in place")

	for spot in [Vector3(-34, game.HIGH + 1.5, 0), Vector3(30, 1.5, 0)]:
		game.player.position = spot
		game.player.velocity = Vector3.ZERO
		await ticks(90)
		var above: float = game.player.position.y - (spot.y - 1.5)
		expect(above > 0.5 and above < 1.2, "solid ground at x=%d" % spot.x)

	# push yourself from the stump through the back door into the city
	game.player.position = game.STUMP_AT + Vector3(0, game.HIGH + 0.75, 0)
	await ticks(30)
	for i in 120:
		game.player.velocity.x = -4.0
		await ticks(1)
	await ticks(30)
	expect(game.player.position.x < -game.ARENA - 1.0 and game.player.position.y > game.HIGH, "stump leads into the city (%s)" % game.player.position)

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

	game._press("page", "DEV")
	for letter in "WRONGCODE1":
		game._press("letter", letter)
	game._press("enter", null)
	game._press("option", 0)
	expect(not game.dev and game.player.position.y < 30.0, "wrong passcode stays out")
	game.dev = true
	game._press("option", 0)
	await ticks(60)
	expect(game.player.position.y > 40.0 and game.player.position.y < 41.5, "dev room has a floor")
	game._press("dev_exit", null)
	expect(game.player.position.y < 10.0, "dev room exit returns to the stump")
	quit(1 if failed else 0)
