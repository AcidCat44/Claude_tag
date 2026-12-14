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
		"outside": [Vector3(-4, 7.0, 10), Vector3(-19, 5.0, 0)],
		"cat": [game.preview.global_position + game.preview.global_basis.z * 1.5 + Vector3(0, 0.8, 0), game.preview.global_position + Vector3(0, 0.6, 0)],
	}
	game._press("page", "MODE")
	views["city"] = [Vector3(-game.ARENA - 5.0, h + 1.9, 0), Vector3(-game.ARENA - 14.0, h + 1.0, 0)]
	views["tutorial"] = [Vector3(game.ARENA - 1.0, 2.6, 0), Vector3(game.ARENA + 10.0, 0.8, 0)]
	game._press("wear", "TOP HAT")
	game._press("wear", "BOW TIE")
	game._press("wear", "GLASSES")
	game._press("colour", "852")
	views["stand"] = [game.STUMP_AT + Vector3(0, h + 1.5, -1.0), game.STUMP_AT + Vector3(0, h + 0.9, 3.5)]
	for title in views:
		camera.position = views[title][0]
		camera.look_at(views[title][1])
		camera.make_current()
		for i in 20:
			await process_frame
		root.get_texture().get_image().save_png("res://shots/%s.png" % title)
	quit()
