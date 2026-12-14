extends Node3D
# Claude Tag: swing your arms to move, don't get tagged.

const GRAVITY := 9.8
const ARM_LENGTH := 1.4    # how far virtual arms reach compared to real ones
const HAND_RADIUS := 0.08
const JUMP_BOOST := 1.1
const MAX_SPEED := 7.0
const BOT_SPEED := 2.4
const ARENA := 14.0
const ORANGE := Color(0.85, 0.47, 0.34)
const BLUE := Color(0.3, 0.55, 0.9)

var player: CharacterBody3D
var body_shape: CollisionShape3D
var camera: XRCamera3D
var controllers: Array[XRController3D] = []
var hands: Array[MeshInstance3D] = []
var planted: Array = [null, null]
var bots: Array[MeshInstance3D] = []
var it := 0                # -1 means the player is "it", otherwise a bot number
var cooldown := 5.0        # head start
var label: Label3D

func _ready() -> void:
	var xr := XRServer.find_interface("OpenXR")
	if xr and xr.is_initialized():
		get_viewport().use_xr = true
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
		Engine.physics_ticks_per_second = 72
	_build_world()
	_build_player()
	for i in 3:
		var bot := _ball(0.35, BLUE)
		bot.position = Vector3(-6 + i * 6, 0.35, -9)
		add_child(bot)
		bots.append(bot)
	_update_colours()

func _material(colour: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = colour
	return m

func _ball(radius: float, colour: Color) -> MeshInstance3D:
	var mesh := SphereMesh.new()
	mesh.radius = radius
	mesh.height = radius * 2.0
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = _material(colour)
	return node

func _block(pos: Vector3, size: Vector3, colour: Color) -> void:
	var body := StaticBody3D.new()
	body.position = pos
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	shape.shape = box
	body.add_child(shape)
	var mesh := MeshInstance3D.new()
	var cube := BoxMesh.new()
	cube.size = size
	mesh.mesh = cube
	mesh.material_override = _material(colour)
	body.add_child(mesh)
	add_child(body)

func _build_world() -> void:
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-55, 30, 0)
	add_child(sun)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.55, 0.75, 0.95)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.6, 0.6, 0.65)
	var world := WorldEnvironment.new()
	world.environment = env
	add_child(world)
	_block(Vector3(0, -0.5, 0), Vector3(ARENA * 2, 1, ARENA * 2), Color(0.3, 0.55, 0.3))
	for side in [-1.0, 1.0]:
		_block(Vector3(side * ARENA, 3, 0), Vector3(1, 6, ARENA * 2), Color(0.45, 0.35, 0.28))
		_block(Vector3(0, 3, side * ARENA), Vector3(ARENA * 2, 6, 1), Color(0.45, 0.35, 0.28))
	for p in [Vector3(-5, 0, -4), Vector3(5, 0, -3), Vector3(-4, 0, 6), Vector3(6, 0, 5)]:
		_block(p + Vector3(0, 0.5, 0), Vector3(2.5, 1, 2.5), Color(0.6, 0.45, 0.3))
		_block(p + Vector3(0, 2, 0), Vector3(0.7, 4, 0.7), Color(0.4, 0.28, 0.18))

func _build_player() -> void:
	player = CharacterBody3D.new()
	player.collision_layer = 2
	player.collision_mask = 1
	add_child(player)
	body_shape = CollisionShape3D.new()
	var sphere := SphereShape3D.new()
	sphere.radius = 0.25
	body_shape.shape = sphere
	player.add_child(body_shape)
	var origin := XROrigin3D.new()
	player.add_child(origin)
	camera = XRCamera3D.new()
	origin.add_child(camera)
	label = Label3D.new()
	label.position = Vector3(0, -0.25, -1.2)
	label.pixel_size = 0.002
	label.no_depth_test = true
	camera.add_child(label)
	for tracker in ["left_hand", "right_hand"]:
		var c := XRController3D.new()
		c.tracker = tracker
		c.pose = "grip"
		origin.add_child(c)
		controllers.append(c)
		var hand := _ball(HAND_RADIUS, ORANGE)
		hand.top_level = true
		player.add_child(hand)
		hands.append(hand)

func _physics_process(delta: float) -> void:
	_move_player(delta)
	_move_bots(delta)
	_check_tags(delta)

func _move_player(delta: float) -> void:
	var head := camera.global_position
	body_shape.global_position = head + Vector3.DOWN * 0.45
	var push := Vector3.ZERO
	var touching := 0
	var space := get_world_3d().direct_space_state
	for i in 2:
		if not controllers[i].get_has_tracking_data():
			planted[i] = null
			continue
		var target: Vector3 = head + (controllers[i].global_position - head) * ARM_LENGTH
		var reach := target + (target - head).normalized() * (HAND_RADIUS + 0.02)
		var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(head, reach, 1))
		if hit.is_empty():
			planted[i] = null
			hands[i].global_position = target
			continue
		if planted[i] == null or planted[i].distance_to(target) > 1.0:
			planted[i] = hit.position + hit.normal * HAND_RADIUS
		push += planted[i] - target
		touching += 1
		hands[i].global_position = planted[i]
	if touching > 0:
		player.velocity = (push / touching / delta).limit_length(MAX_SPEED)
		player.move_and_slide()
		# keep some momentum so a hard push launches you
		player.velocity *= JUMP_BOOST
	else:
		player.velocity.y -= GRAVITY * delta
		if player.is_on_floor():
			player.velocity.x = move_toward(player.velocity.x, 0, 8 * delta)
			player.velocity.z = move_toward(player.velocity.z, 0, 8 * delta)
		player.move_and_slide()
	if player.global_position.y < -10:
		player.global_position = Vector3.ZERO
		player.velocity = Vector3.ZERO

func _move_bots(delta: float) -> void:
	var me := camera.global_position
	for i in bots.size():
		var bot := bots[i]
		var dir := Vector3.ZERO
		if i == it:
			if cooldown > 0:
				continue
			dir = me - bot.position
		else:
			var chaser := me if it == -1 else bots[it].position
			if bot.position.distance_to(chaser) < 7:
				dir = bot.position - chaser
				# slide towards the middle when backed into a wall
				dir -= bot.position * (bot.position.length() / ARENA)
		dir.y = 0
		bot.position += dir.normalized() * BOT_SPEED * delta
		bot.position.x = clamp(bot.position.x, -ARENA + 1, ARENA - 1)
		bot.position.z = clamp(bot.position.z, -ARENA + 1, ARENA - 1)

func _check_tags(delta: float) -> void:
	cooldown = max(cooldown - delta, 0.0)
	var role := "YOU'RE IT! Catch a blue one" if it == -1 else "RUN from the orange one!"
	label.text = role if cooldown == 0 else "%s\n%d" % [role, ceil(cooldown)]
	if cooldown > 0:
		return
	var me := camera.global_position + Vector3.DOWN * 0.4
	for i in bots.size():
		var touched := bots[i].position.distance_to(me) < 0.8
		if it == -1:
			for hand in hands:
				touched = touched or bots[i].position.distance_to(hand.global_position) < 0.45
		if touched and (it == -1 or it == i):
			it = i if it == -1 else -1
			cooldown = 3.0
			_update_colours()
			return

func _update_colours() -> void:
	for i in bots.size():
		bots[i].material_override = _material(ORANGE if i == it else BLUE)
