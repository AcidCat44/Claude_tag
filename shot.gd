extends SceneTree
# Takes pictures of the game during the build, to check how it looks.

func _initialize() -> void:
	run()

func run() -> void:
	var game = load("res://main.tscn").instantiate()
	root.add_child(game)
	await physics_frame
	await physics_frame
	var camera := Camera3D.new()
	camera.fov = 90
	root.add_child(camera)
	DirAccess.make_dir_absolute("res://shots")
	var h: float = game.HIGH
	var views := {
		"inside": [game.STUMP_AT + Vector3(0, h + 1.5, 2.6), game.STUMP_AT + Vector3(0, h + 0.9, -3)],
		"outside": [Vector3(-14, 9.0, 14), Vector3(-32, 5.0, 0)],
		"cat": [game.preview.global_position + game.preview.global_basis.z * 1.5 + Vector3(0, 0.8, 0), game.preview.global_position + Vector3(0, 0.6, 0)],
	}
	game._press("page", "CMD")
	game._command("HELP")
	game._apply_settings()
	views["city"] = [Vector3(-game.ARENA - 1.5, h + 3.2, 1.0), Vector3(-game.ARENA - 20.0, h + 1.8, 0)]
	views["tutorial"] = [game.SKY + Vector3(0, 2.0, 10), game.SKY + Vector3(0, 0.8, -6)]
	for item in ["TOP HAT", "BOW TIE", "GLASSES"]:
		game._press("try", item)
	game._press("claim", null)
	game._press("colour", "852")
	views["stand"] = [game.STUMP_AT + Vector3(0, h + 1.5, -1.0), game.STUMP_AT + Vector3(0, h + 0.9, 3.5)]
	views["computer"] = [game.STUMP_AT + Vector3(0, h + 1.35, -1.9), game.STUMP_AT + Vector3(0, h + 0.9, -4)]
	views["wardrobe"] = [game.stand_node.global_position + game.stand_node.global_basis.z * 2.2 + Vector3(0, 1.0, 0), game.stand_node.global_position + Vector3(0, 0.95, 0)]
	views["beach"] = [game.BEACH + Vector3(0, 5.0, -25.0), game.BEACH + Vector3(0, 0.0, 30.0)]
	views["pc"] = [game.STUMP_AT + Vector3(0.3, h + 1.5, -1.3), game.STUMP_AT + Vector3(0, h + 1.2, -3.85)]
	views["lounge"] = [game.DEV_AT + Vector3(0, 2.2, 5.0), game.DEV_AT + Vector3(1.0, 1.4, -4.0)]
	views["kitchen"] = [game.DEV_AT + Vector3(2.5, 1.8, 0.5), game.DEV_AT + Vector3(6.0, 1.0, -0.5)]
	views["gazebo"] = [game.GAZEBO_AT + Vector3(0, 2.0, 9.0), game.GAZEBO_AT + Vector3(0, 1.5, -2.0)]
	views["pool"] = [Vector3(10, 4.0, -14), Vector3(22, -1.0, -22)]
	views["hills"] = [Vector3(0, 3.0, 8), Vector3(10, 2.0, 24)]
	views["pcclose"] = [game.STUMP_AT + Vector3(0.0, h + 1.35, -2.6), game.STUMP_AT + Vector3(0, h + 1.15, -3.85)]
	views["street"] = [Vector3(-game.ARENA - 2.0, h + 2.5, 0.0), Vector3(-game.ARENA - 25.0, h + 2.0, -3.0)]
	views["board"] = [game.GAZEBO_AT + Vector3(0, 1.8, 1.5), game.GAZEBO_AT + Vector3(0, 1.8, -2.4)]
	views["mall"] = [Vector3(-game.ARENA - 3.0, h + 2.5, 0.0), Vector3(-game.ARENA - 40.0, h + 3.0, 0.0)]
	views["mall2"] = [Vector3(-game.ARENA - 50.0, h + 4.0, 0.0), Vector3(-game.ARENA - 10.0, h + 3.0, 0.0)]
	views["store"] = [Vector3(game._u(13.0), h + 2.0, -9.5), Vector3(game._u(13.0), h + 1.2, -20.0)]
	views["storefront"] = [Vector3(game._u(13.0), h + 2.0, 3.0), Vector3(game._u(13.0), h + 3.0, -10.0)]
	views["upper"] = [Vector3(game._u(20.0), h + 7.0, 1.0), Vector3(game._u(40.0), h + 8.0, -4.0)]
	views["park"] = [game.BEACH + Vector3(14.0, 4.0, 12.0), game.BEACH + Vector3(0.0, 8.0, -30.0)]
	views["slides"] = [game.BEACH + Vector3(0.0, 8.0, 22.0), game.BEACH + Vector3(0.0, 8.0, -30.0)]
	views["lagoon"] = [game.BEACH + Vector3(-20.0, 5.0, 26.0), game.BEACH + Vector3(10.0, 0.0, 55.0)]
	views["arcade"] = [game.BEACH + Vector3(33.0, 2.2, 8.0), game.BEACH + Vector3(42.0, 1.0, -8.0)]
	game.monster.position = Vector3(-12.0, 0, 26.0)
	views["cavern"] = [game.CAVE_AT + Vector3(0, 3.0, 16.0), game.CAVE_AT + Vector3(0, 4.0, 0.0)]
	views["crystals"] = [game.CAVE_AT + Vector3(0, 3.0, -38.0), game.CAVE_AT + Vector3(0, 3.0, -56.0)]
	views["pond"] = [game.CAVE_AT + Vector3(36.0, 4.0, 4.0), game.CAVE_AT + Vector3(56.0, 0.0, 0.0)]
	views["grove"] = [game.CAVE_AT + Vector3(-38.0, 4.0, 6.0), game.CAVE_AT + Vector3(-56.0, 3.0, 0.0)]
	views["shafts"] = [game.CAVE_AT + Vector3(0, 3.0, 36.0), game.CAVE_AT + Vector3(0, 0.5, 56.0)]
	views["maze"] = [Vector3(game.CAVE_AT.x, game.MINE_Y + 2.0, -13.0), Vector3(game.CAVE_AT.x, game.MINE_Y + 1.5, 0.0)]
	views["lake"] = [Vector3(game.CAVE_AT.x - 6.0, game.MINE_Y + 2.5, 20.0), Vector3(game.CAVE_AT.x, game.MINE_Y, 32.0)]
	views["monster"] = [Vector3(game.CAVE_AT.x - 12.0, game.MINE_Y + 2.2, 38.0), Vector3(game.CAVE_AT.x - 12.0, game.MINE_Y + 2.5, 26.0)]
	views["menu"] = [game.MENU_AT + Vector3(0, 1.0, 0.2), game.MENU_AT + Vector3(0, 0.95, -1.1)]
	views["colour"] = [game.MENU_AT + Vector3(0, 1.0, 0.2), game.MENU_AT + Vector3(0, 0.95, -1.1)]
	for title in views:
		game._show_menu("colour" if title == "colour" else "title")
		camera.position = views[title][0]
		camera.look_at(views[title][1])
		camera.make_current()
		for i in 20:
			await process_frame
		root.get_texture().get_image().save_png("res://shots/%s.png" % title)
	quit()
