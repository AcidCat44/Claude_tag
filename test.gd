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
	for mode in 3:
		game._press("mode", mode)
		game.player.position = Vector3(0, 1, 9)
		await ticks(600)
		expect(game.in_round, "mode %d runs a round" % mode)
	quit(1 if failed else 0)
