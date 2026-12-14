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
		"inside": [Vector3(0, h + 1.25, -1.9), Vector3(0, h + 0.9, -4)],
		"outside": [Vector3(4.5, 5.0, 12.5), Vector3(1.5, 3.5, 0)],
		"cat": [game.preview.position * 0.55 + Vector3(0, h * 0.45 + 0.9, 0), game.preview.position + Vector3(0, 0.55, 0)],
	}
	game._press("page", "MODE")
	views["city"] = [Vector3(-game.ARENA - 9.0, 1.7, 0), Vector3(-game.ARENA - 14.0, 1.0, 0)]
	views["tutorial"] = [Vector3(game.ARENA - 1.0, 2.6, 0), Vector3(game.ARENA + 10.0, 0.8, 0)]
	game._press("wear", "TOP HAT")
	game._press("wear", "BOW TIE")
	game._press("wear", "GLASSES")
	game._press("colour", "852")
	for title in views:
		camera.position = views[title][0]
		camera.look_at(views[title][1])
		camera.make_current()
		for i in 20:
			await process_frame
		root.get_texture().get_image().save_png("res://shots/%s.png" % title)
	quit()
