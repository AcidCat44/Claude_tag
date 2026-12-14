extends Node3D
# Claude Tag: push off things with your hands, don't get tagged.

const GRAVITY := 9.8
const ARM_LENGTH := 1.4
const HAND_RADIUS := 0.08
const MAX_SPEED := 7.5
const LAUNCH := 1.15
const BOT_SPEED := 2.4
const ARENA := 24.0
const STUMP := 4.0          # inner radius of the clubhouse
const SAFE := 4.7           # no tagging closer to the middle than this
const HIGH := 5.0           # height of the stump floor
const PINK := Color(1.0, 0.55, 0.65)
const SCREEN := Color(0.06, 0.4, 0.11)
const WOOD_SHADER := """
shader_type spatial;
varying vec3 at;
varying vec3 facing;
void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	facing = (MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz;
}
void fragment() {
	float angle = atan(at.x, at.z);
	float grain = abs(normalize(facing).y) > 0.5 ? length(at.xz) : at.y + 0.18 * sin(angle * 3.0);
	grain += 0.05 * sin(angle * 9.0 + at.y * 4.0) + 0.025 * sin(angle * 23.0);
	float ring = smoothstep(0.15, 0.95, sin(grain * 17.0) * 0.5 + 0.5);
	float wide = 0.5 + 0.5 * sin(grain * 5.3 + 1.7);
	ALBEDO = mix(vec3(0.13, 0.055, 0.025), vec3(0.36, 0.19, 0.085), ring * 0.7 + wide * 0.3);
	EMISSION = ALBEDO * 0.45;
	ROUGHNESS = 1.0;
}
"""
const INFECTED := Color(1.0, 0.25, 0.05)
const COLOURS: Array[Color] = [Color(0.85, 0.47, 0.34), Color(0.9, 0.15, 0.15), Color(0.95, 0.8, 0.15),
	Color(0.2, 0.75, 0.3), Color(0.15, 0.45, 0.9), Color(0.6, 0.3, 0.85), Color(0.95, 0.95, 0.95), Color(0.12, 0.12, 0.12)]
const MODES := ["TAG", "INFECTION", "CASUAL"]
const ROUND_TIME := 90.0    # infection: last this long and the survivors win
const PAGES := ["ROOM", "NAME", "COLOUR", "MODE"]
const COLOUR_NAMES := ["CLAY", "RED", "YELLOW", "GREEN", "BLUE", "PURPLE", "WHITE", "BLACK"]

var player: CharacterBody3D
var chest: MeshInstance3D
var body_shape: CollisionShape3D
var camera: XRCamera3D
var controllers: Array[XRController3D] = []
var hands: Array[Node3D] = []
var planted: Array = [null, null]
var normals: Array = [Vector3.UP, Vector3.UP]
var recent: Array[Vector3] = []
var test_hands: Array = []      # only used by test.gd
var centred := false

var bots: Array[Node3D] = []
var bot_skins: Array[StandardMaterial3D] = []
var bot_it: Array[bool] = []
var player_it := false
var mode := 0
var cooldown := 0.0
var in_round := false
var time_left := 0.0
var result := ""            # shown between infection rounds
var result_time := 0.0
var page := "ROOM"
var typed := ""             # room code being typed
var menu_text: Label3D
var wander := 0.0
var trunks: Array = []          # [position, radius], so bots walk round trees

var player_name := "PLAYER"
var colour := 0
var private_lobby := false
var room_code := ""
var buttons: Array = []
var skin: StandardMaterial3D
var hud: Label3D
var screen_text: Label3D
var preview: Node3D
var sounds := {}
var materials := {}

func _ready() -> void:
	var xr := XRServer.find_interface("OpenXR")
	if xr and xr.is_initialized():
		get_viewport().use_xr = true
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
		Engine.physics_ticks_per_second = 72
	_load_settings()
	skin = StandardMaterial3D.new()
	_make_sounds()
	_build_world()
	_build_clubhouse()
	_build_player()
	_build_bots()
	_apply_settings()

# ---------- settings ----------

func _load_settings() -> void:
	var file := ConfigFile.new()
	if file.load("user://settings.cfg") == OK:
		player_name = str(file.get_value("player", "name", player_name))
		colour = clampi(int(file.get_value("player", "colour", 0)), 0, COLOURS.size() - 1)
		mode = clampi(int(file.get_value("player", "mode", 0)), 0, MODES.size() - 1)

func _apply_settings() -> void:
	skin.albedo_color = COLOURS[colour]
	var menu := ""
	for title in PAGES:
		menu += ("> " if title == page else "  ") + title + "\n"
	menu_text.text = menu
	match page:
		"ROOM":
			var now := "PRIVATE %s" % room_code if private_lobby else "PUBLIC"
			screen_text.text = "ROOM: %s\n\nTYPE A 4 LETTER CODE\nCODE: %s\nENTER = PRIVATE ROOM\nOPTION 1 = PUBLIC\n\nONLINE COMING SOON" % [now, typed]
		"NAME":
			screen_text.text = "NAME: %s_\n\nTYPE YOUR NAME\nDEL = ERASE" % player_name
		"COLOUR":
			screen_text.text = "COLOUR: %s\n\nOPTION 1 = PREVIOUS\nOPTION 2 = NEXT" % COLOUR_NAMES[colour]
		"MODE":
			screen_text.text = "MODE: %s\n\nOPTION 1 = TAG\nOPTION 2 = INFECTION\nOPTION 3 = CASUAL\n\nWALK OUTSIDE TO START" % MODES[mode]
	preview.get_node("Tag").text = player_name
	var file := ConfigFile.new()
	file.set_value("player", "name", player_name)
	file.set_value("player", "colour", colour)
	file.set_value("player", "mode", mode)
	file.save("user://settings.cfg")

func _press(action: String, value: Variant) -> void:
	match action:
		"page":
			page = value
		"arrow":
			page = PAGES[posmod(PAGES.find(page) + value, PAGES.size())]
		"letter":
			if page == "NAME" and player_name.length() < 12:
				player_name += value
			elif page == "ROOM" and typed.length() < 4:
				typed += value
		"delete":
			if page == "NAME":
				player_name = player_name.left(-1)
			elif page == "ROOM":
				typed = typed.left(-1)
		"enter":
			if page == "ROOM" and typed.length() == 4:
				_press("lobby", typed)
		"lobby":             # an empty code means public
			room_code = value
			private_lobby = room_code != ""
			typed = ""
		"option":
			if page == "ROOM" and value == 0:
				_press("lobby", "")
			elif page == "COLOUR" and value < 2:
				_press("colour", posmod(colour + (1 if value == 1 else -1), COLOURS.size()))
			elif page == "MODE":
				_press("mode", value)
		"colour":
			colour = value
			if in_round:
				_paint()
		"mode":
			mode = value
			_reset_round()
	_apply_settings()

# ---------- sound and vibration ----------

func _make_sounds() -> void:
	sounds = {
		"grass": _noise(0.12, 0.12, 0.0),
		"wood": _noise(0.09, 0.3, 180.0),
		"click": _noise(0.04, 0.8, 900.0),
		"tag": _noise(0.35, 0.05, 440.0),
	}

# a short decaying burst of filtered noise, plus an optional tone
func _noise(seconds: float, brightness: float, tone: float) -> AudioStreamWAV:
	var rate := 22050
	var count := int(seconds * rate)
	var data := PackedByteArray()
	data.resize(count * 2)
	var low := 0.0
	for i in count:
		low = lerp(low, randf_range(-1.0, 1.0), brightness)
		var sample := low * 0.8
		if tone > 0.0:
			sample = sample * 0.4 + sin(TAU * tone * i / rate) * 0.5
		var fade := pow(1.0 - float(i) / count, 2.0)
		data.encode_s16(i * 2, int(clampf(sample * fade, -1.0, 1.0) * 30000))
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = rate
	wav.data = data
	return wav

func _play(sound: String, at: Vector3) -> void:
	var speaker := AudioStreamPlayer3D.new()
	speaker.stream = sounds[sound]
	speaker.pitch_scale = randf_range(0.85, 1.15)
	add_child(speaker)
	speaker.global_position = at
	speaker.finished.connect(speaker.queue_free)
	speaker.play()

func _buzz(hand: int, strength: float, seconds: float) -> void:
	controllers[hand].trigger_haptic_pulse("haptic", 0.0, strength, seconds, 0.0)

# ---------- world ----------

func _material(c: Color) -> StandardMaterial3D:
	if not materials.has(c):
		var m := StandardMaterial3D.new()
		m.albedo_color = c
		m.roughness = 1.0
		if c == SCREEN:
			m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		materials[c] = m
	return materials[c]

func _mesh(mesh: Mesh, material: Material, pos: Vector3, parent: Node) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = material
	node.position = pos
	parent.add_child(node)
	return node

func _ball(radius: float, material: Material, pos: Vector3, parent: Node) -> MeshInstance3D:
	var mesh := SphereMesh.new()
	mesh.radius = radius
	mesh.height = radius * 2.0
	mesh.radial_segments = 16
	mesh.rings = 8
	return _mesh(mesh, material, pos, parent)

func _solid(shape: Shape3D, mesh: Mesh, c: Color, pos: Vector3, turn: float, surface: String) -> void:
	var body := StaticBody3D.new()
	body.position = pos
	body.rotation.y = turn
	body.set_meta("surface", surface)
	var collision := CollisionShape3D.new()
	collision.shape = shape
	body.add_child(collision)
	_mesh(mesh, _material(c), Vector3.ZERO, body)
	add_child(body)

func _block(pos: Vector3, size: Vector3, c: Color, turn := 0.0, surface := "wood") -> void:
	var shape := BoxShape3D.new()
	shape.size = size
	var mesh := BoxMesh.new()
	mesh.size = size
	_solid(shape, mesh, c, pos, turn, surface)

func _trunk(pos: Vector3, radius: float, height: float, c: Color) -> void:
	var shape := CylinderShape3D.new()
	shape.radius = radius
	shape.height = height
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = height
	mesh.radial_segments = 14
	_solid(shape, mesh, c, pos + Vector3.UP * height / 2.0, 0.0, "wood")

func _text(words: String, pos: Vector3, parent: Node, size := 0.0022) -> Label3D:
	var label := Label3D.new()
	label.text = words
	label.pixel_size = size
	label.position = pos
	parent.add_child(label)
	return label

func _build_world() -> void:
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-55, 30, 0)
	sun.light_energy = 0.9
	add_child(sun)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.32, 0.45, 0.55)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.55, 0.6, 0.62)
	env.fog_enabled = true
	env.fog_light_color = Color(0.32, 0.45, 0.55)
	env.fog_density = 0.015
	var world := WorldEnvironment.new()
	world.environment = env
	add_child(world)

	_block(Vector3(0, -0.5, 0), Vector3(ARENA * 2, 1, ARENA * 2), Color(0.2, 0.36, 0.16), 0.0, "grass")
	for side in [-1.0, 1.0]:
		_block(Vector3(side * ARENA, 5, 0), Vector3(1, 10, ARENA * 2), Color(0.16, 0.24, 0.15))
		_block(Vector3(0, 5, side * ARENA), Vector3(ARENA * 2, 10, 1), Color(0.16, 0.24, 0.15))

	var random := RandomNumberGenerator.new()
	random.seed = 2026
	var bark := Color(0.34, 0.23, 0.14)
	var placed: Array[Vector2] = []
	var tries := 0
	while placed.size() < 34 and tries < 2000:
		tries += 1
		var spot := Vector2(random.randf_range(-ARENA + 2, ARENA - 2), random.randf_range(-ARENA + 2, ARENA - 2))
		if spot.length() < 8.0 or placed.any(func(p): return p.distance_to(spot) < 4.5):
			continue
		placed.append(spot)
		var base := Vector3(spot.x, 0, spot.y)
		var radius := random.randf_range(0.35, 0.8)
		var height := random.randf_range(6.0, 9.0)
		_trunk(base, radius, height, bark)
		trunks.append([base, radius])
		# leaves, high enough to climb under
		for k in 3:
			var offset := Vector3(random.randf_range(-1, 1), height + k * 0.6, random.randf_range(-1, 1))
			_ball(random.randf_range(1.2, 2.0), _material(Color(0.12, 0.3 + k * 0.06, 0.12)), base + offset, self)
		if placed.size() % 2 == 0:
			var turn := random.randf_range(0, TAU)
			var out := Vector3(sin(turn), 0, cos(turn))
			var up := random.randf_range(1.6, 3.5)
			_block(base + out * (radius + 0.7) + Vector3.UP * up, Vector3(0.5, 0.25, 1.6), bark, turn)
	# rocks and fallen logs to jump off
	for i in 18:
		var angle := i * TAU / 18.0 + random.randf_range(-0.15, 0.15)
		var spot := Vector3(sin(angle), 0, cos(angle)) * random.randf_range(8.0, 20.0)
		if i % 2 == 0:
			_block(spot + Vector3.UP * 0.4, Vector3(1.6, 0.8, 1.3), Color(0.4, 0.42, 0.42), angle, "wood")
		else:
			_block(spot + Vector3.UP * 0.25, Vector3(3.0, 0.5, 0.5), bark, angle)

# ---------- stump clubhouse ----------

func _wood(pos: Vector3, size: Vector3, turn: float, material: Material) -> void:
	_block(pos, size, Color.BLACK, turn)
	var body := get_child(get_child_count() - 1)
	(body.get_child(1) as MeshInstance3D).material_override = material

func _build_clubhouse() -> void:
	var shader := Shader.new()
	shader.code = WOOD_SHADER
	var wood := ShaderMaterial.new()
	wood.shader = shader
	var bark := Color(0.3, 0.19, 0.11)
	# giant trunk holding the room up; its top is the floor
	_trunk(Vector3.ZERO, STUMP + 0.4, HIGH, bark)
	var disc := CylinderMesh.new()
	disc.top_radius = STUMP + 0.3
	disc.bottom_radius = STUMP + 0.3
	disc.height = 0.02
	_mesh(disc, wood, Vector3(0, HIGH + 0.005, 0), self)
	# ceiling
	var roof := CylinderShape3D.new()
	roof.radius = STUMP + 0.5
	roof.height = 0.4
	var lid := CylinderMesh.new()
	lid.top_radius = roof.radius
	lid.bottom_radius = roof.radius
	lid.height = roof.height
	_solid(roof, lid, bark, Vector3(0, HIGH + 3.0, 0), 0.0, "wood")
	(get_child(get_child_count() - 1).get_child(1) as MeshInstance3D).material_override = wood
	var width := 2.0 * (STUMP + 0.4) * tan(PI / 10.0)
	for i in range(1, 10):     # segment 0 is left open as the door
		var a := i * TAU / 10.0
		var out := Vector3(sin(a), 0, cos(a))
		_wood(out * (STUMP + 0.2) + Vector3.UP * (HIGH + 1.4), Vector3(width, 2.8, 0.4), a, wood)
	_wood(Vector3(0, HIGH + 2.4, STUMP + 0.2), Vector3(width, 0.8, 0.4), 0.0, wood)
	# porch, then little platforms spiralling down to the ground
	_block(Vector3(0, HIGH - 0.125, STUMP + 1.2), Vector3(2.0, 0.25, 1.8), bark)
	for k in range(1, 9):
		var a := k * 0.34
		var out := Vector3(sin(a), 0, cos(a))
		_block(out * (STUMP + 1.1) + Vector3.UP * (HIGH - k * 0.58 - 0.125), Vector3(1.2, 0.25, 1.3), Color(0.55, 0.38, 0.2), a)
	preview = _critter(skin)
	preview.position = Vector3(sin(TAU * 0.2) * 3.0, HIGH, cos(TAU * 0.2) * 3.0)
	preview.rotation.y = TAU * 0.2 + PI
	add_child(preview)
	_build_computer()

func _screen_label(pos: Vector3, parent: Node, size: float) -> Label3D:
	var label := _text("", pos, parent, size)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	label.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	label.modulate = Color(0.6, 1.0, 0.55)
	return label

func _build_computer() -> void:
	var pc := Node3D.new()
	pc.position = Vector3(0, HIGH, -(STUMP - 0.15))      # straight ahead when you spawn
	add_child(pc)
	var beige := Color(0.66, 0.62, 0.5)
	var shade := Color(0.45, 0.42, 0.34)
	var dark := Color(0.09, 0.09, 0.08)
	# chunky monitor, neck and desk
	_panel(pc, Vector3(0, 1.22, -0.09), Vector3(1.9, 1.1, 0.12), beige)
	_panel(pc, Vector3(0, 1.24, -0.025), Vector3(1.68, 0.9, 0.02), dark)
	_panel(pc, Vector3(0, 1.24, -0.012), Vector3(1.6, 0.82, 0.01), Color(0.02, 0.12, 0.04))
	_panel(pc, Vector3(0.72, 0.73, -0.02), Vector3(0.06, 0.04, 0.02), Color(0.3, 1.0, 0.3))
	_panel(pc, Vector3(0, 0.62, -0.09), Vector3(0.55, 0.14, 0.1), shade)
	_panel(pc, Vector3(0, 0.1, 0.15), Vector3(0.9, 0.2, 0.45), shade)
	menu_text = _screen_label(Vector3(-0.74, 1.6, 0), pc, 0.0024)
	screen_text = _screen_label(Vector3(-0.26, 1.6, 0), pc, 0.0021)

	var board := Node3D.new()
	board.position = Vector3(0, 0.43, 0.3)
	board.rotation.x = deg_to_rad(-55)
	pc.add_child(board)
	_panel(board, Vector3(0.07, 0, -0.08), Vector3(2.16, 0.7, 0.08), beige)
	var rows := ["1234567890", "QWERTYUIOP", "ASDFGHJKL", "ZXCVBNM"]
	for r in rows.size():
		for i in rows[r].length():
			var key: String = rows[r][i]
			_button(board, Vector3(-0.9 + i * 0.16 + r * 0.03, 0.23 - r * 0.155, 0), key, dark, "letter", key, 0.135)
	_button(board, Vector3(0.6, -0.08, 0), "DEL", Color(0.55, 0.12, 0.1), "delete", null, 0.18)
	_button(board, Vector3(0.5, -0.235, 0), "ENTER", Color(0.1, 0.4, 0.15), "enter", null, 0.3)
	for i in 3:
		_button(board, Vector3(0.83, 0.23 - i * 0.155, 0), "OPT %d" % (i + 1), Color(0.75, 0.42, 0.1), "option", i, 0.2)
	_button(board, Vector3(1.04, 0.23, 0), "UP", shade, "arrow", -1, 0.17)
	_button(board, Vector3(1.04, 0.075, 0), "DOWN", shade, "arrow", 1, 0.17)

func _panel(parent: Node, pos: Vector3, size: Vector3, c: Color) -> void:
	var mesh := BoxMesh.new()
	mesh.size = size
	_mesh(mesh, _material(c), pos, parent)

func _button(board: Node3D, pos: Vector3, words: String, c: Color, action: String, value: Variant, width := 0.17) -> void:
	var mesh := BoxMesh.new()
	mesh.size = Vector3(width, 0.13, 0.08)
	var node := _mesh(mesh, _material(c), pos, board)
	if words != "":
		_text(words, Vector3(0, 0, 0.045), node, 0.0021)
	buttons.append({"node": node, "half": mesh.size / 2.0, "action": action, "value": value, "down": [false, false]})

func _check_buttons() -> void:
	for b in buttons:
		var node: Node3D = b.node
		if not node.is_visible_in_tree():
			b.down = [false, false]
			continue
		for i in 2:
			var local: Vector3 = node.to_local(hands[i].global_position)
			var half: Vector3 = b.half
			var touching := hands[i].visible and absf(local.x) < half.x and absf(local.y) < half.y and absf(local.z) < 0.13
			if touching and not b.down[i]:
				_press(b.action, b.value)
				_play("click", node.global_position)
				_buzz(i, 0.5, 0.04)
			b.down[i] = touching

# ---------- player ----------

func _build_player() -> void:
	player = CharacterBody3D.new()
	player.position = Vector3(0, HIGH + 0.75, 0)
	player.collision_layer = 2
	player.collision_mask = 1
	player.floor_snap_length = 0.0      # never glue the body to the ground
	add_child(player)
	body_shape = CollisionShape3D.new()
	var sphere := SphereShape3D.new()
	sphere.radius = 0.25
	body_shape.shape = sphere
	body_shape.position = Vector3.DOWN * 0.45
	player.add_child(body_shape)
	var origin := XROrigin3D.new()
	player.add_child(origin)
	camera = XRCamera3D.new()
	origin.add_child(camera)
	hud = _text("", Vector3(0, -0.28, -1.2), camera, 0.0016)
	hud.no_depth_test = true
	chest = _ball(0.17, skin, Vector3.ZERO, player)
	chest.top_level = true
	for tracker in ["left_hand", "right_hand"]:
		var c := XRController3D.new()
		c.tracker = tracker
		c.pose = "grip"
		origin.add_child(c)
		controllers.append(c)
		var hand := _paw(skin)
		player.add_child(hand)
		hand.top_level = true
		hand.visible = false
		hands.append(hand)

func _physics_process(delta: float) -> void:
	if not centred and camera.position.y > 0.2:
		# start in the middle of the stump wherever you stand in your room
		player.position -= Vector3(camera.position.x, 0, camera.position.z)
		centred = true
	_move_player(delta)
	_check_buttons()
	_move_bots(delta)
	_check_tags(delta)

func _move_player(delta: float) -> void:
	var head := camera.global_position
	body_shape.global_position = head + Vector3.DOWN * 0.45
	var back := camera.global_basis.z
	back.y = 0
	chest.global_position = head + Vector3.DOWN * 0.48 + back.normalized() * 0.12
	var space := get_world_3d().direct_space_state
	var push := Vector3.ZERO
	var touching := 0
	for i in 2:
		var tracked := controllers[i].get_has_tracking_data() or not test_hands.is_empty()
		hands[i].visible = tracked
		if not tracked:
			planted[i] = null
			continue
		hands[i].global_basis = controllers[i].global_basis
		var offset: Vector3 = test_hands[i] if not test_hands.is_empty() else controllers[i].global_position - head
		var target := head + offset * (ARM_LENGTH if test_hands.is_empty() else 1.0)
		# pulling away from the surface lets go straight away
		if planted[i] != null:
			var away: float = (target - planted[i]).dot(normals[i])
			if away > 0.012 or planted[i].distance_to(target) > 0.6:
				planted[i] = null
		var reach := target + (target - head).normalized() * HAND_RADIUS
		var query := PhysicsRayQueryParameters3D.create(head, reach, 1)
		var hit := space.intersect_ray(query)
		if planted[i] == null:
			if hit.is_empty():
				hands[i].global_position = target
				continue
			planted[i] = hit.position + hit.normal * HAND_RADIUS
			normals[i] = hit.normal
			var surface: String = hit.collider.get_meta("surface", "wood")
			_play(surface, hit.position)
			_buzz(i, clampf(0.25 + player.velocity.length() * 0.1, 0.25, 0.9), 0.05)
		push += planted[i] - target
		touching += 1
		hands[i].global_position = planted[i]

	if touching > 0:
		var wanted := (push / touching / delta).limit_length(MAX_SPEED)
		player.velocity = wanted
		player.move_and_slide()
		recent.append(wanted)
		if recent.size() > 6:
			recent.pop_front()
	else:
		if not recent.is_empty():
			# launch with the speed of your push, averaged over the last few frames
			var total := Vector3.ZERO
			for v in recent:
				total += v
			var launch := total / recent.size()
			if launch.length() > 1.0:
				player.velocity = (launch * LAUNCH).limit_length(MAX_SPEED)
			recent.clear()
		player.velocity.y -= GRAVITY * delta
		if player.is_on_floor():
			player.velocity.x = move_toward(player.velocity.x, 0, 6 * delta)
			player.velocity.z = move_toward(player.velocity.z, 0, 6 * delta)
		player.move_and_slide()
	if player.global_position.y < -10:
		player.global_position = Vector3(0, HIGH + 1.0, 0)
		player.velocity = Vector3.ZERO

# ---------- bots and game modes ----------

func _stretched(radius: float, material: Material, pos: Vector3, parent: Node, stretch: Vector3) -> void:
	_ball(radius, material, pos, parent).scale = stretch

func _paw(material: Material) -> Node3D:
	var root := Node3D.new()
	_stretched(HAND_RADIUS, material, Vector3.ZERO, root, Vector3(1.0, 0.75, 1.1))
	for x in [-0.048, 0.0, 0.048]:
		_ball(0.032, material, Vector3(x, 0, -0.08), root)
		_ball(0.015, _material(PINK), Vector3(x, -0.027, -0.09), root)
	_stretched(0.035, _material(PINK), Vector3(0, -0.052, 0.01), root, Vector3(1.1, 0.5, 1.0))
	return root

func _critter(material: Material) -> Node3D:
	var root := Node3D.new()
	var pink := _material(PINK)
	var white := _material(Color(0.95, 0.93, 0.88))
	_stretched(0.25, material, Vector3(0, 0.33, -0.02), root, Vector3(1.0, 1.15, 0.95))
	_stretched(0.17, white, Vector3(0, 0.3, 0.12), root, Vector3(0.9, 1.15, 0.7))
	_stretched(0.24, material, Vector3(0, 0.74, 0.03), root, Vector3(1.1, 0.92, 0.95))
	_stretched(0.09, white, Vector3(0, 0.68, 0.22), root, Vector3(1.3, 0.8, 0.8))
	_ball(0.025, pink, Vector3(0, 0.715, 0.295), root)
	for side in [-1.0, 1.0]:
		# ears
		for ear in [[0.11, 0.2, material, 0.0], [0.065, 0.13, pink, 0.045]]:
			var cone := CylinderMesh.new()
			cone.top_radius = 0.0
			cone.bottom_radius = ear[0]
			cone.height = ear[1]
			var node := _mesh(cone, ear[2], Vector3(side * 0.16, 0.97 - ear[3] * 0.3, 0.02 + ear[3]), root)
			node.rotation.z = -side * 0.35
		_ball(0.055, _material(Color(0.55, 0.85, 0.2)), Vector3(side * 0.1, 0.79, 0.215), root)
		_stretched(0.03, _material(Color.BLACK), Vector3(side * 0.1, 0.79, 0.262), root, Vector3(0.45, 1.3, 0.5))
		for k in [-1.0, 0.0, 1.0]:
			var whisker := BoxMesh.new()
			whisker.size = Vector3(0.2, 0.006, 0.006)
			var hair := _mesh(whisker, white, Vector3(side * 0.2, 0.69 + k * 0.025, 0.26), root)
			hair.rotation = Vector3(0, side * 0.3, side * k * 0.18)
		# arms and feet
		_stretched(0.08, material, Vector3(side * 0.25, 0.3, 0.07), root, Vector3(0.9, 1.8, 0.9))
		_ball(0.085, white, Vector3(side * 0.27, 0.15, 0.1), root)
		_stretched(0.1, material, Vector3(side * 0.14, 0.08, 0.08), root, Vector3(1.0, 0.75, 1.35))
	# curly tail
	for k in 12:
		var t := k / 11.0
		_ball(0.065 - t * 0.015, white if k > 9 else material, Vector3(sin(t * 2.5) * 0.12, 0.18 + t * t * 0.7, -0.24 - sin(t * PI) * 0.25), root)
	var tag := _text("", Vector3(0, 1.25, 0), root, 0.003)
	tag.name = "Tag"
	tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	return root

func _build_bots() -> void:
	var names := ["MITTENS", "MOSS", "BEAN", "BISCUIT"]
	for i in names.size():
		var material := StandardMaterial3D.new()
		var bot := _critter(material)
		bot.get_node("Tag").text = names[i]
		add_child(bot)
		bots.append(bot)
		bot_skins.append(material)
		bot_it.append(false)
	_reset_round()

func _reset_round() -> void:
	in_round = false
	player_it = false
	cooldown = 0.0
	result_time = 0.0
	for i in bots.size():
		var a := PI + (i - 1.5) * 0.5
		bots[i].position = Vector3(sin(a), 0, cos(a)) * 11.0
		bot_it[i] = false
	if not bots.is_empty():
		_paint()

func _start_round() -> void:
	in_round = true
	cooldown = 5.0
	time_left = ROUND_TIME
	result_time = 0.0
	player_it = false
	bot_it.fill(false)
	if MODES[mode] != "CASUAL":
		# anyone can start as it, including you
		var first := randi_range(0, bots.size())
		if first == bots.size():
			player_it = true
		else:
			bot_it[first] = true
	_paint()

func _paint() -> void:
	skin.albedo_color = INFECTED if player_it else COLOURS[colour]
	for i in bots.size():
		bot_skins[i].albedo_color = INFECTED if bot_it[i] else COLOURS[(i + 2) % COLOURS.size()]

func _outside(pos: Vector3) -> bool:
	return Vector2(pos.x, pos.z).length() > SAFE

func _move_bots(delta: float) -> void:
	wander += delta
	var me := camera.global_position
	for i in bots.size():
		var bot := bots[i]
		var dir := Vector3.ZERO
		var playing: bool = in_round and MODES[mode] != "CASUAL" and result_time <= 0.0
		if playing and bot_it[i]:
			if cooldown > 0:
				continue
			# chase the closest one who is not it
			var best := 1000.0
			if not player_it and _outside(me):
				best = bot.position.distance_to(me)
				dir = me - bot.position
			for j in bots.size():
				if not bot_it[j] and bot.position.distance_to(bots[j].position) < best:
					best = bot.position.distance_to(bots[j].position)
					dir = bots[j].position - bot.position
		elif playing:
			for j in bots.size() + 1:
				var chaser_is_it: bool = player_it if j == bots.size() else bot_it[j]
				var chaser: Vector3 = me if j == bots.size() else bots[j].position
				var gap := bot.position - chaser
				gap.y = 0
				if chaser_is_it and gap.length() < 8.0:
					dir += gap.normalized() * (8.0 - gap.length())
		if dir.length() < 0.1:
			dir = Vector3(sin(wander * 0.3 + i * 2.0), 0, cos(wander * 0.23 + i)) * 0.5
		dir.y = 0
		var pos := bot.position + dir.limit_length(1.0) * BOT_SPEED * delta
		pos.x = clampf(pos.x, -ARENA + 1.5, ARENA - 1.5)
		pos.z = clampf(pos.z, -ARENA + 1.5, ARENA - 1.5)
		for trunk in trunks:
			var from: Vector3 = pos - trunk[0]
			var room: float = trunk[1] + 0.4
			if from.length() < room:
				pos = trunk[0] + from.normalized() * room
		if Vector2(pos.x, pos.z).length() < SAFE + 0.8:
			pos = pos.normalized() * (SAFE + 0.8)
		bot.position = pos
		bot.rotation.y = atan2(dir.x, dir.z)

func _tagged() -> void:
	_play("tag", camera.global_position)
	_buzz(0, 1.0, 0.3)
	_buzz(1, 1.0, 0.3)
	_paint()

func _survivors() -> int:
	return bot_it.count(false) + (0 if player_it else 1)

func _end_round(words: String) -> void:
	result = words
	result_time = 6.0

func _check_tags(delta: float) -> void:
	var me := camera.global_position + Vector3.DOWN * 0.4
	if not in_round:
		hud.text = ""
		if _outside(me):
			_start_round()
		return
	if MODES[mode] == "CASUAL":
		hud.text = "CASUAL: no tagging, just explore"
		return
	var infection: bool = MODES[mode] == "INFECTION"
	if result_time > 0.0:
		hud.text = result
		result_time -= delta
		if result_time <= 0.0:
			_start_round()
		return
	cooldown = maxf(cooldown - delta, 0.0)
	if infection:
		hud.text = "%s\nSurvivors: %d   Time: %d" % ["YOU'RE INFECTED! Tag them" if player_it else "SURVIVE!", _survivors(), ceili(time_left)]
	else:
		hud.text = "YOU'RE IT!" if player_it else "RUN from the glowing orange one!"
	if cooldown > 0:
		hud.text += "\nstarts in %d" % ceili(cooldown)
		return
	if infection:
		time_left -= delta
		if time_left <= 0.0:
			_end_round("SURVIVORS WIN!")
			return
	for i in bots.size():
		var near := bots[i].position + Vector3.UP * 0.5
		# your hands can tag them
		if player_it and not bot_it[i]:
			for hand in hands:
				if hand.visible and near.distance_to(hand.global_position) < 0.5:
					bot_it[i] = true
					player_it = infection
					_finish_tag(infection)
					return
		if bot_it[i]:
			if not player_it and _outside(me) and near.distance_to(me) < 0.8:
				player_it = true
				bot_it[i] = infection
				_finish_tag(infection)
				return
			for j in bots.size():
				if not bot_it[j] and bots[i].position.distance_to(bots[j].position) < 0.7:
					bot_it[j] = true
					bot_it[i] = infection
					_finish_tag(infection)
					return

func _finish_tag(infection: bool) -> void:
	cooldown = 1.0 if infection else 3.0
	_tagged()
	if infection and _survivors() == 0:
		_end_round("EVERYONE IS INFECTED!")
