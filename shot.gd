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
	# wake up some lab PCs, sign in and open a few apps
	game.developer = true
	game._teleport(game.SCHOOL_AT + Vector3(-31.0, 0.75, -19.5))
	for i in 40:
		await physics_frame
	for k in [0, 1, 4, 5]:
		var d = game.lab_pcs[k].desk
		d.build()
		d.power_on()
		d.tick(4.0)
		d.click_at(Vector2(640, 300))
		d.click_at(Vector2(640, 476))
	var d0 = game.lab_pcs[0].desk
	d0.open_app("explorer", ["Documents"])
	d0.open_app("calc")
	var d1 = game.lab_pcs[1].desk
	d1.open_app("paint")
	d1._toggle_start()
	var d4 = game.lab_pcs[4].desk
	d4.open_app("edge")
	d4.open_app("settings")
	d4._set_dark(true)
	var d5 = game.lab_pcs[5].desk
	d5.open_app("mines")
	d5.open_app("terminal")
	var lab: Vector3 = game.SCHOOL_AT
	var scenes := {
		"school_lab": [lab + Vector3(-38.0, 2.4, -5.0), lab + Vector3(-22.0, 1.2, -18.0)],
		"school_screen": [lab + Vector3(-34.0, 1.2, -21.0), lab + Vector3(-34.0, 1.12, -22.0)],
		"school_screen2": [lab + Vector3(-28.0, 1.2, -21.0), lab + Vector3(-28.0, 1.12, -22.0)],
		"school_screen3": [lab + Vector3(-34.0, 1.2, -17.0), lab + Vector3(-34.0, 1.12, -18.0)],
		"school_screen4": [lab + Vector3(-28.0, 1.2, -17.0), lab + Vector3(-28.0, 1.12, -18.0)],
		"school_hall": [lab + Vector3(-36.0, 1.7, 0.0), lab + Vector3(10.0, 1.6, 0.0)],
		"school_gym": [lab + Vector3(14.0, 2.5, 5.0), lab + Vector3(34.0, 1.8, 16.0)],
		"school_cafe": [lab + Vector3(-16.0, 2.2, 5.0), lab + Vector3(-30.0, 1.2, 16.0)],
		"school_library": [lab + Vector3(-12.0, 2.2, 5.0), lab + Vector3(0.0, 1.2, 16.0)],
	}
	var sky: Vector3 = game.SKYLANDS_AT
	scenes["sky_spawn"] = [sky + Vector3(0, 3.0, 12.0), sky + Vector3(-20.0, 8.0, -40.0)]
	scenes["sky_islands"] = [sky + Vector3(0, 30.0, 40.0), sky + Vector3(0, 25.0, -90.0)]
	scenes["sky_summit"] = [sky + Vector3(0, 75.0, -110.0), sky + Vector3(0, 58.0, -150.0)]
	game._mod("wings")
	game.wing_force = "spread"
	scenes["sky_wings"] = [Vector3.ZERO, Vector3.ZERO]
	for title in scenes:
		if title == "sky_wings":
			continue
		var p0: Vector3 = scenes[title][0]
		game._teleport(p0 + Vector3(0, -1.0, 0) if p0.y < 2.0 else p0)
		for i in 4:
			await physics_frame
		camera.position = scenes[title][0]
		camera.look_at(scenes[title][1])
		camera.make_current()
		for i in 25:
			await process_frame
		root.get_texture().get_image().save_png("res://shots/%s.png" % title)
	# the wings seen from behind and from the side, open, stowed and wrapped
	game._teleport(sky + Vector3(0, 0.75, 0))
	for i in 10:
		await physics_frame
	for mode in ["spread", "stow", "wrap"]:
		game.wing_force = mode
		for i in 50:
			await physics_frame
		var body: Vector3 = game.chest.global_position
		camera.position = body + Vector3(0, 0.5, 2.4)
		camera.look_at(body + Vector3(0, 0.1, 0))
		camera.make_current()
		for i in 10:
			await process_frame
		root.get_texture().get_image().save_png("res://shots/wings_%s.png" % mode)
	game.wing_force = ""
	game.wing_force = "spread"
	game._mod("camera")
	game._press("camview", 2)
	for i in 80:
		await physics_frame
	var body2: Vector3 = game.chest.global_position
	camera.position = game.cam_node.global_position + game.cam_node.global_basis.z * 0.9
	camera.look_at(game.cam_node.global_position)
	camera.make_current()
	for i in 10:
		await process_frame
	root.get_texture().get_image().save_png("res://shots/camera_tablet.png")
	for m in [0, 2]:
		game._press("camview", m)
		for i in 90:
			await physics_frame
		for i in 5:
			await process_frame
		var shot = game.cam_view.get_texture().get_image()
		if shot != null:
			shot.save_png("res://shots/camera_view_%d.png" % m)
	game._mod("camera")
	game.wing_force = ""
	game._mod("wings")
	game._toggle_mods()
	game._mod_move(0, 2)
	for i in 40:
		await physics_frame
	camera.position = game.mod_menu.global_position + game.mod_menu.global_basis.z * 0.85
	camera.look_at(game.mod_menu.global_position)
	camera.make_current()
	for i in 10:
		await process_frame
	root.get_texture().get_image().save_png("res://shots/dev_menu.png")
	game._toggle_mods()
	game._press("menu_horror", null)
	game.mimic_enabled = false
	for i in 30:
		await physics_frame
	game._sky()
	camera.position = game.HORROR_AT + Vector3(0, 1.6, 14)
	camera.look_at(game.HORROR_AT + Vector3(0, 3.0, -60))
	camera.make_current()
	for i in 10:
		await process_frame
	root.get_texture().get_image().save_png("res://shots/horror_forest.png")
	camera.position = game.HORROR_AT + Vector3(0, 70, 150)
	camera.look_at(game.HORROR_AT + Vector3(0, 0, -40))
	for i in 10:
		await process_frame
	root.get_texture().get_image().save_png("res://shots/horror_hills.png")
	camera.position = game.HORROR_AT + Vector3(0, 1.6, -488)
	camera.look_at(game.HORROR_AT + Vector3(0, 2.4, -499))
	for i in 10:
		await process_frame
	root.get_texture().get_image().save_png("res://shots/horror_sign.png")
	game.mimic.global_position = game.HORROR_AT + Vector3(0, 0, -2)
	game.mimic.rotation.y = PI
	game.mimic_cat.visible = false
	game.mimic_true.visible = true
	game.mimic.rotation.y = PI
	camera.position = game.HORROR_AT + Vector3(0, 1.4, -4.2)
	camera.look_at(game.HORROR_AT + Vector3(0, 1.9, -2))
	for i in 10:
		await process_frame
	root.get_texture().get_image().save_png("res://shots/horror_mimic.png")
	game._teleport(game.STUMP_AT + Vector3(0, game.HIGH + 0.75, 0))
	for i in 20:
		await physics_frame
	for title in views:
		game._show_menu("colour" if title == "colour" else "title")
		camera.position = views[title][0]
		camera.look_at(views[title][1])
		camera.make_current()
		for i in 20:
			await process_frame
		root.get_texture().get_image().save_png("res://shots/%s.png" % title)
	quit()
