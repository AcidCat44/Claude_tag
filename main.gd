extends Node3D
# Claude Tag: push off things with your hands, don't get tagged.

const GRAVITY := 9.8
const ARM_LENGTH := 1.4
const HAND_RADIUS := 0.08
const MAX_SPEED := 7.5
const LAUNCH := 1.15
const BOT_SPEED := 2.4
const ARENA := 36.0
const CITY_LONG := 34.0
const CITY_HALF := 16.0
const CEILING := 16.0
const SKY := Vector3(0, 40, 0)     # the tutorial room, above everything
enum Area { FOREST, CITY, SKY_ROOM }
const STUMP := 4.0          # inner radius of the clubhouse
const SAFE := 4.7           # no tagging closer to the middle than this
const HIGH := 5.0           # height of the stump floor
const PINK := Color(1.0, 0.55, 0.65)
const SCREEN := Color(0.06, 0.4, 0.11)
const WOOD_SHADER := """
shader_type spatial;
uniform vec3 centre;
varying vec3 at;
varying vec3 facing;
void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz - centre;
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
const PAGES := ["ROOM", "NAME", "COLOUR", "MODE", "TURN", "MOVEMENT", "CMD"]
const ICONS := ["My Room", "Name", "Colour", "Modes", "Turning", "Hands", "Command"]
const WINDOWS := ["Room", "Your Name", "Colour Settings", "Game Modes", "Turning", "Hand Tracking", "Command Prompt"]
const DEV_AT := Vector3(0, 70, 0)
const DEV_PHRASE := "i am a miner"
const REPO := "AcidCat44/Claude_tag"
const TURNS := ["SNAP", "SMOOTH", "OFF"]
const ITEMS := ["TOP HAT", "PARTY HAT", "CROWN", "GLASSES", "BOW TIE", "HEADPHONES"]
const HATS := ["TOP HAT", "PARTY HAT", "CROWN"]
const CODES := [["ORANGE", "852"], ["BLACK", "111"], ["WHITE", "999"], ["PINK", "967"], ["BLUE", "148"], ["GREEN", "274"]]
const STUMP_AT := Vector3(-ARENA + STUMP + 0.4, 0, 0)    # against the city-side wall
const BOT_NAMES := ["MITTENS", "MOSS", "BEAN", "BISCUIT", "PEPPER", "SOCKS", "WAFFLES", "PUDDING", "NOODLE"]
const HAND_TRACKERS: Array[StringName] = [&"/user/hand_tracker/left", &"/user/hand_tracker/right"]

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
var wander := 0.0
var trunks: Array = []          # [position, radius], so bots walk round trees

var player_name := "PLAYER"
var rgb := [8, 5, 3]        # each 0-9, like a colour code
var channel := 0
var turn_mode := 0
var use_hands := true
var worn: Array = []
var stick_used := false
var origin: XROrigin3D
var textures := {}
var build_root: Node
var mirrors: Array[Node3D] = []
var code_texts: Array[Label3D] = []
var bot_count := 0
var fly := false
var super_speed := false
var version := 0
var cmd_line := ""
var cmd_log: Array = ["Claude Tag command prompt", "Type HELP then press ENTER"]
var can_quit := true          # test.gd turns this off
var updating := false
var download: HTTPRequest
var pc: Node3D
var pad: Node3D
var mouse: Node3D
var cursor: Node3D
var cursor_at := Vector2(0, 1.2)
var clicking := [false, false]
var trigger := [0.0, 0.0]
var hot: Array = []           # clickable areas on the screen
var window_back: MeshInstance3D
var window_title: Label3D
var owned: Array = []        # claimed at the store
var trying: Array = []       # tried on, not claimed yet
var tutorial_done := false
var area := Area.FOREST
var last_good := Vector3.ZERO
var fitting: Node3D          # the store's try-on cat
var wardrobe: Array = []     # [item, button] pairs inside the stump
var music: AudioStreamPlayer
var hand_mode := [false, false]
var last_rel: Array = [null, null]
var settle := [0, 0]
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
	if FileAccess.file_exists("res://version.txt"):
		version = int(FileAccess.get_file_as_string("res://version.txt").strip_edges())
	skin = _textured(StandardMaterial3D.new(), "fur", 2.5, false)
	_make_sounds()
	build_root = self
	music = AudioStreamPlayer.new()
	var song: AudioStreamOggVorbis = load("res://music.ogg")
	song.loop = true
	music.stream = song
	music.volume_db = -8.0
	add_child(music)
	_build_world()
	_build_stump()
	_build_dev_room()
	_build_player()
	_build_bots()
	_apply_settings()

# ---------- settings ----------

func _load_settings() -> void:
	var file := ConfigFile.new()
	if file.load("user://settings.cfg") == OK:
		player_name = str(file.get_value("player", "name", player_name))
		_set_code(str(file.get_value("player", "code", _code())))
		mode = clampi(int(file.get_value("player", "mode", 0)), 0, MODES.size() - 1)
		turn_mode = clampi(int(file.get_value("player", "turn", 0)), 0, TURNS.size() - 1)
		use_hands = bool(file.get_value("player", "hands", true))
		worn = Array(file.get_value("player", "worn", []))
		bot_count = maxi(int(file.get_value("player", "bot_command", 0)), 0)
		owned = Array(file.get_value("player", "owned", worn.duplicate()))
		tutorial_done = bool(file.get_value("player", "tutorial_done", false))

func _code() -> String:
	return "%d%d%d" % rgb

func _set_code(code: String) -> void:
	if code.length() == 3 and code.is_valid_int():
		for i in 3:
			rgb[i] = int(code[i])

func _my_colour() -> Color:
	return Color(rgb[0] / 9.0, rgb[1] / 9.0, rgb[2] / 9.0)

func _apply_settings() -> void:
	skin.albedo_color = INFECTED if player_it else _my_colour()
	var index := PAGES.find(page)
	window_title.text = WINDOWS[index]
	var console := page == "CMD"
	window_back.material_override = _flat(Color(0.02, 0.02, 0.02) if console else Color(0.93, 0.92, 0.86))
	screen_text.modulate = Color(0.85, 0.9, 0.85) if console else Color(0.05, 0.05, 0.08)
	match page:
		"ROOM":
			var now := "PRIVATE %s" % room_code if private_lobby else "PUBLIC"
			screen_text.text = "ROOM: %s\n\nTYPE A 4 LETTER CODE\nCODE: %s\nENTER = PRIVATE ROOM\nOPTION 1 = PUBLIC\n\nONLINE COMING SOON" % [now, typed]
		"NAME":
			screen_text.text = "NAME: %s_\n\nTYPE YOUR NAME\nDEL = ERASE" % player_name
		"COLOUR":
			screen_text.text = "RED %d   GREEN %d   BLUE %d\n\nOPTION 1 / 2 / 3 PICKS\nRED / GREEN / BLUE\nTHEN PRESS 0 TO 9\n\nCHANGING: %s" % [rgb[0], rgb[1], rgb[2], ["RED", "GREEN", "BLUE"][channel]]
		"MODE":
			screen_text.text = "MODE: %s\n\nOPTION 1 = TAG\nOPTION 2 = INFECTION\nOPTION 3 = CASUAL\n\nWALK OUTSIDE TO START" % MODES[mode]
		"TURN":
			screen_text.text = "TURNING: %s\n\nRIGHT THUMBSTICK\nOPTION 1 = SNAP\nOPTION 2 = SMOOTH\nOPTION 3 = OFF" % TURNS[turn_mode]
		"MOVEMENT":
			screen_text.text = "HAND TRACKING: %s\n\nOPTION 1 = ON\nOPTION 2 = OFF\nENTER = SWITCH\n\nOFF NEEDS CONTROLLERS" % ("ON" if use_hands else "OFF")
	if page == "CMD":
		screen_text.text = "\n".join(PackedStringArray(cmd_log.slice(maxi(cmd_log.size() - 7, 0)))) + "\nC:\\> " + cmd_line + "_"
	for label in code_texts:
		label.text = "YOUR CODE: %s" % _code()
	for cat in [preview] + mirrors:
		cat.get_node("Tag").text = player_name
		_dress(cat, worn)
	var shown := worn.duplicate()
	for item in trying:
		if item in HATS:
			for hat in HATS:
				shown.erase(hat)
		shown.append(item)
	fitting.get_node("Tag").text = "TRYING ON" if not trying.is_empty() else player_name
	_dress(fitting, shown)
	for pair in wardrobe:
		pair[1].visible = pair[0] in owned
	var file := ConfigFile.new()
	file.set_value("player", "name", player_name)
	file.set_value("player", "code", _code())
	file.set_value("player", "mode", mode)
	file.set_value("player", "turn", turn_mode)
	file.set_value("player", "hands", use_hands)
	file.set_value("player", "worn", worn)
	file.set_value("player", "bot_command", mini(bot_count, 20))     # huge numbers are not reloaded
	file.set_value("player", "owned", owned)
	file.set_value("player", "tutorial_done", tutorial_done)
	file.save("user://settings.cfg")

func _press(action: String, value: Variant) -> void:
	match action:
		"page":
			page = value
		"arrow":
			page = PAGES[posmod(PAGES.find(page) + value, PAGES.size())]
		"wear":
			if not value in owned:
				return
			if value in worn:
				worn.erase(value)
			else:
				if value in HATS:
					for hat in HATS:
						worn.erase(hat)
				worn.append(value)
		"letter":
			if page == "COLOUR" and value.is_valid_int():
				rgb[channel] = int(value)
				channel = (channel + 1) % 3
			elif page == "CMD" and cmd_line.length() < 34:
				cmd_line += value
			elif page == "NAME" and player_name.length() < 12:
				player_name += value
			elif page == "ROOM" and typed.length() < 4:
				typed += value
		"delete":
			if page == "CMD":
				cmd_line = cmd_line.left(-1)
			if page == "NAME":
				player_name = player_name.left(-1)
			elif page == "ROOM":
				typed = typed.left(-1)
		"try":
			if value in trying:
				trying.erase(value)
			else:
				if value in HATS:
					for hat in HATS:
						trying.erase(hat)
				trying.append(value)
		"claim":
			for item in trying:
				if not item in owned:
					owned.append(item)
				if not item in worn:
					_press("wear", item)
			trying.clear()
		"clear_try":
			trying.clear()
		"finish_tutorial":
			tutorial_done = true
			_teleport(STUMP_AT + Vector3(0, HIGH + 0.75, 0))
		"dev_exit":
			_teleport(STUMP_AT + Vector3(0, HIGH + 0.75, 0))
		"dev_fly":
			fly = not fly
		"dev_speed":
			super_speed = not super_speed
		"enter":
			if page == "CMD":
				var line := cmd_line
				cmd_line = ""
				_command(line)
			if page == "MOVEMENT":
				use_hands = not use_hands
			if page == "ROOM" and typed.length() == 4:
				_press("lobby", typed)
		"lobby":             # an empty code means public
			room_code = value
			private_lobby = room_code != ""
			typed = ""
		"option":
			if page == "ROOM" and value == 0:
				_press("lobby", "")
			elif page == "COLOUR":
				channel = value
			elif page == "TURN":
				turn_mode = value
			elif page == "MOVEMENT" and value < 2:
				use_hands = value == 0
			elif page == "MODE":
				_press("mode", value)


		"colour":
			_set_code(value)
		"mode":
			mode = value
			_reset_round()
	_apply_settings()

# ---------- sound and vibration ----------

# ---------- command prompt ----------

func _say(words: String) -> void:
	cmd_log.append(words)
	while cmd_log.size() > 30:
		cmd_log.pop_front()

func _command(line: String) -> void:
	_say("C:\\> " + line)
	var words := line.strip_edges().to_lower().split(" ", false)
	if words.is_empty():
		return
	var rest := " ".join(words.slice(1))
	match words[0]:
		"help":
			_say("EXIT - quit the game")
			_say("BOT [number] - set how many bots")
			_say("CREDITS - credits and version")
			_say("UPDATE - get the latest version")
			_say("HELP - show this list")
		"exit":
			_say("Goodbye!")
			if can_quit:
				get_tree().quit()
		"developer":
			if rest == DEV_PHRASE:
				_say("Welcome, miner.")
				_teleport(DEV_AT + Vector3(0, 0.75, 0))
			else:
				_say("Access denied.")
		"bot":
			if words.size() == 2 and words[1].is_valid_int() and int(words[1]) >= 0:
				bot_count = int(words[1])
				_reset_round()
				_say("Bots: %d" % bot_count)
				if bot_count > 20:
					_say("Warning: lots of bots will lag.")
					_say("BOT 0 removes them.")
			else:
				_say("Use: BOT 5")
		"update":
			_update()
		"credits":
			_say("CLAUDE TAG  version %d" % version)
			_say("Game made by Claude (Anthropic)")
			_say("for AcidCat44. Song: AcidCat44.")
			_say("Made with Godot. Unofficial fan")
			_say("game, not tied to Gorilla Tag.")
		_:
			_say("Unknown command. Type HELP")

# ---------- updating from GitHub ----------

func _update() -> void:
	if updating:
		_say("Already working on it...")
		return
	updating = true
	_say("Checking GitHub...")
	var check := HTTPRequest.new()
	check.timeout = 20.0
	add_child(check)
	check.request_completed.connect(func(result: int, status: int, _headers, body: PackedByteArray):
		check.queue_free()
		_on_latest(result, status, body.get_string_from_utf8()))
	if check.request("https://api.github.com/repos/%s/releases/latest" % REPO) != OK:
		check.queue_free()
		_finish_update("Could not connect.")

func _finish_update(words: String) -> void:
	updating = false
	_say(words)
	_apply_settings()

func _on_latest(result: int, status: int, body: String) -> void:
	var data: Variant = JSON.parse_string(body) if result == HTTPRequest.RESULT_SUCCESS and status == 200 else null
	if not data is Dictionary:
		_finish_update("Could not check. Is Wi-Fi on?")
		return
	var latest := int(str(data.get("tag_name", "")).trim_prefix("build-"))
	if latest <= version:
		_finish_update("You have the latest version (%d)." % version)
		return
	var url := ""
	for asset in data.get("assets", []):
		if str(asset.get("name", "")).ends_with(".apk"):
			url = str(asset.get("browser_download_url", ""))
	if not url.begins_with("https://github.com/%s/" % REPO):
		_finish_update("No download found.")
		return
	_say("Downloading version %d..." % latest)
	_apply_settings()
	download = HTTPRequest.new()
	download.download_file = "user://ClaudeTag-update.apk"
	add_child(download)
	download.request_completed.connect(func(done: int, code: int, _headers, _body):
		download.queue_free()
		if done != HTTPRequest.RESULT_SUCCESS or code != 200:
			_finish_update("Download failed. Try again.")
		elif OS.shell_open(ProjectSettings.globalize_path("user://ClaudeTag-update.apk")) != OK:
			_finish_update("Could not open the installer.")
		else:
			_finish_update("Allow the install when asked."))
	if download.request(url) != OK:
		download.queue_free()
		_finish_update("Download failed. Try again.")

# ---------- mouse ----------

func _move_cursor(to: Vector2) -> void:
	cursor_at = Vector2(clampf(to.x, -0.79, 0.79), clampf(to.y, 0.84, 1.64))
	cursor.position = Vector3(cursor_at.x, cursor_at.y, 0.035)

func _click() -> void:
	for area_box in hot:
		if area_box.rect.has_point(cursor_at):
			_press(area_box.action, area_box.value)
			_play("click", cursor.global_position)
			return

# rest a paw on the mouse pad to steer, trigger (or pinch) to click
func _check_mouse() -> void:
	for i in 2:
		var local := pad.to_local(hands[i].global_position)
		var on_pad: bool = hands[i].visible and absf(local.x) < 0.3 and absf(local.y) < 0.25 and absf(local.z) < 0.16
		var pressed: bool = on_pad and trigger[i] > 0.6
		if on_pad:
			var x := clampf(local.x / 0.24, -1.0, 1.0)
			var y := clampf(local.y / 0.19, -1.0, 1.0)
			mouse.position = Vector3(x * 0.19, y * 0.14, 0.035)
			_move_cursor(Vector2(x * 0.8, 1.24 + y * 0.41))
			if pressed and not clicking[i]:
				_buzz(i, 0.5, 0.04)
				_click()
		clicking[i] = pressed

func _make_sounds() -> void:
	sounds = {
		"grass": _noise(0.12, 0.12, 0.0),
		"wood": _noise(0.09, 0.3, 180.0),
		"click": _noise(0.04, 0.8, 900.0),
		"tag": _noise(0.35, 0.05, 440.0),
		"rock": _noise(0.07, 0.6, 320.0),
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

# greyscale patterns made in code; the material colour tints them
func _texture(kind: String) -> ImageTexture:
	if textures.has(kind):
		return textures[kind]
	var size := 128
	var image := Image.create(size, size, false, Image.FORMAT_RGB8)
	var random := RandomNumberGenerator.new()
	random.seed = kind.hash()
	if kind == "rock":
		var noise := FastNoiseLite.new()
		noise.frequency = 0.06
		var source := noise.get_seamless_image(size, size)
		for x in size:
			for y in size:
				var v := 0.6 + source.get_pixel(x, y).r * 0.55
				image.set_pixel(x, y, Color(v, v, v))
	else:
		# [number of strokes, length, width, darkest]
		var style: Array = {"fur": [2600, 7, 1, 0.62], "bark": [500, 34, 2, 0.5], "grass": [2400, 6, 1, 0.55],
			"leaves": [700, 5, 4, 0.5], "brick": [0, 0, 0, 0.6]}[kind]
		image.fill(Color(0.85, 0.85, 0.85))
		for n in int(style[0]):
			var x := random.randi_range(0, size - 1)
			var y := random.randi_range(0, size - 1)
			var v := random.randf_range(style[3], 1.0)
			for dy in int(style[1]):
				for dx in int(style[2]):
					image.set_pixel((x + dx) % size, (y + dy) % size, Color(v, v, v))
		if kind == "brick":
			for x in size:
				for y in size:
					var shifted := (x + (16 if (y / 16) % 2 == 1 else 0)) % 32
					var v := 0.55 if y % 16 < 2 or shifted < 2 else random.randf_range(0.85, 1.0)
					image.set_pixel(x, y, Color(v, v, v))
	image.generate_mipmaps()
	textures[kind] = ImageTexture.create_from_image(image)
	return textures[kind]

func _textured(m: StandardMaterial3D, kind: String, scale: float, in_world: bool) -> StandardMaterial3D:
	m.albedo_texture = _texture(kind)
	m.uv1_triplanar = true
	m.uv1_world_triplanar = in_world
	m.uv1_scale = Vector3.ONE * scale
	return m

func _material(c: Color, kind := "", scale := 0.6, in_world := true) -> StandardMaterial3D:
	var key := [c, kind]
	if not materials.has(key):
		var m := StandardMaterial3D.new()
		m.albedo_color = c
		m.roughness = 1.0
		if c == SCREEN:
			m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		if kind != "":
			_textured(m, kind, scale, in_world)
		materials[key] = m
	return materials[key]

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
	_mesh(mesh, _material(c, {"grass": "grass", "rock": "rock", "brick": "brick"}.get(surface, "bark")), Vector3.ZERO, body)
	build_root.add_child(body)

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
	var hedge := Color(0.16, 0.24, 0.15)
	for side in [-1.0, 1.0]:
		_block(Vector3(0, CEILING / 2.0, side * (ARENA + 0.5)), Vector3(ARENA * 2 + 4, CEILING, 2), hedge)
		# -x is open where the stump meets the city
		_block(Vector3(-ARENA, CEILING / 2.0, side * (ARENA + 4.4) / 2.0), Vector3(1, CEILING, ARENA - 4.4), hedge)
		# closes the gaps either side of the city door
		_block(Vector3(-ARENA, HIGH + 0.9, side * 2.95), Vector3(0.5, 3.8, 3.2), hedge)
	_block(Vector3(ARENA + 0.5, CEILING / 2.0, 0), Vector3(2, CEILING, ARENA * 2 + 4), hedge)
	_block(Vector3(-ARENA - 0.5, (HIGH - 1.0) / 2.0, 0), Vector3(1, HIGH - 1.0, 9), hedge)
	_block(Vector3(-ARENA, (HIGH + 2.8 + CEILING) / 2.0, 0), Vector3(0.6, CEILING - HIGH - 2.8, 9.2), hedge)
	_barrier(Vector3(0, CEILING + 0.5, 0), Vector3(ARENA * 2, 1, ARENA * 2))

	var random := RandomNumberGenerator.new()
	random.seed = 2026
	var bark := Color(0.34, 0.23, 0.14)
	var placed: Array[Vector2] = []
	var tries := 0
	while placed.size() < 70 and tries < 5000:
		tries += 1
		var spot := Vector2(random.randf_range(-ARENA + 2, ARENA - 2), random.randf_range(-ARENA + 2, ARENA - 2))
		if spot.distance_to(Vector2(STUMP_AT.x, 0)) < 8.0 or spot.length() < 3.0 or absf(spot.y) < 3.5 or placed.any(func(p): return p.distance_to(spot) < 4.5):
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
			_ball(random.randf_range(1.2, 2.0), _material(Color(0.14, 0.36 + k * 0.06, 0.14), "leaves", 0.7), base + offset, self)
		if placed.size() % 2 == 0:
			var turn := random.randf_range(0, TAU)
			var out := Vector3(sin(turn), 0, cos(turn))
			var up := random.randf_range(1.6, 3.5)
			_block(base + out * (radius + 0.7) + Vector3.UP * up, Vector3(0.5, 0.25, 1.6), bark, turn)
	# rocks and fallen logs to jump off
	for i in 40:
		var angle := i * TAU / 40.0 + random.randf_range(-0.15, 0.15)
		var spot := Vector3(sin(angle), 0, cos(angle)) * random.randf_range(8.0, ARENA - 3.0)
		if spot.distance_to(STUMP_AT) < 7.5:
			continue
		if i % 2 == 0:
			_block(spot + Vector3.UP * 0.4, Vector3(1.6, 0.8, 1.3), Color(0.45, 0.47, 0.47), angle, "rock")
		else:
			_block(spot + Vector3.UP * 0.25, Vector3(3.0, 0.5, 0.5), bark, angle)

# ---------- stump clubhouse ----------

func _wood(pos: Vector3, size: Vector3, turn: float, material: Material) -> void:
	_block(pos, size, Color.BLACK, turn)
	var body := build_root.get_child(build_root.get_child_count() - 1)
	(body.get_child(1) as MeshInstance3D).material_override = material

func _sign(words: String, pos: Vector3, turn: float, size := 0.0035) -> Label3D:
	var board := Node3D.new()
	board.position = pos
	board.rotation.y = turn
	build_root.add_child(board)
	var label := _text(words, Vector3(0, 0, 0.04), board, size)
	var box := label.get_aabb().size
	var lines := words.split("\n")
	var longest := 0
	for line in lines:
		longest = maxi(longest, line.length())
	box = Vector3(longest * 19.0 * size + 0.2, lines.size() * 40.0 * size + 0.15, 0.05)
	_panel(board, Vector3.ZERO, box, Color(0.16, 0.11, 0.07))
	_panel(board, Vector3(0, -pos.y / 2.0, -0.05), Vector3(0.1, pos.y, 0.08), Color(0.3, 0.2, 0.12))
	return label

# solid but invisible
func _barrier(pos: Vector3, size: Vector3) -> void:
	_block(pos, size, Color.BLACK)
	var body := build_root.get_child(build_root.get_child_count() - 1)
	(body.get_child(1) as MeshInstance3D).visible = false

func _build_city() -> void:
	var west := -ARENA - CITY_LONG
	var centre := -ARENA - CITY_LONG / 2.0
	var wall := Color(0.24, 0.22, 0.32)
	_block(Vector3(centre, -0.5, 0), Vector3(CITY_LONG, 1, CITY_HALF * 2), Color(0.5, 0.5, 0.52), 0.0, "rock")
	_block(Vector3(west - 0.5, 7, 0), Vector3(2, 14, CITY_HALF * 2 + 2), wall, 0.0, "brick")
	for side in [-1.0, 1.0]:
		_block(Vector3(centre, 7, side * (CITY_HALF + 0.5)), Vector3(CITY_LONG + 2, 14, 2), wall, 0.0, "brick")
	_barrier(Vector3(centre, 12.5, 0), Vector3(CITY_LONG, 1, CITY_HALF * 2))

	# buildings to climb, with ledges and lit windows
	var colours := [Color(0.62, 0.27, 0.22), Color(0.27, 0.4, 0.58), Color(0.72, 0.58, 0.32), Color(0.36, 0.5, 0.38), Color(0.5, 0.36, 0.55)]
	for side in [-1.0, 1.0]:
		for i in 4:
			var x := -ARENA - 4.5 - i * 5.4
			var height := 4.0 + ((i * 3 + int(side > 0) * 2) % 5)
			_block(Vector3(x, height / 2.0, side * 13.5), Vector3(4.4, height, 4.0), colours[(i + int(side > 0)) % 5], 0.0, "brick")
			_block(Vector3(x, 2.1, side * 11.2), Vector3(3.6, 0.2, 0.9), Color(0.8, 0.25, 0.25) if i % 2 == 0 else Color(0.2, 0.5, 0.55))
			_block(Vector3(x, height + 0.1, side * 13.3), Vector3(4.8, 0.25, 4.4), Color(0.2, 0.2, 0.22), 0.0, "rock")
			for row in int((height - 2.0) / 1.4):
				for column in 3:
					_panel(build_root, Vector3(x - 1.2 + column * 1.2, 3.0 + row * 1.4, side * 11.48), Vector3(0.7, 0.8, 0.04), Color(1.0, 0.88, 0.5))
		for i in 3:
			var post := Vector3(-ARENA - 4.0 - i * 7.0, 0, side * 6.0)
			_trunk(post, 0.1, 3.2, Color(0.12, 0.12, 0.14))
			_ball(0.25, _material(Color(1.0, 0.93, 0.65)), post + Vector3.UP * 3.35, build_root)

	# fountain in the middle of the square
	var middle := Vector3(-ARENA - 11.0, 0, 0)
	for i in 8:
		var a := i * TAU / 8.0
		_block(middle + Vector3(sin(a) * 2.2, 0.25, cos(a) * 2.2), Vector3(1.75, 0.5, 0.35), Color(0.65, 0.65, 0.68), a, "rock")
	_panel(build_root, middle + Vector3.UP * 0.15, Vector3(3.6, 0.1, 3.6), Color(0.25, 0.55, 0.85))
	_trunk(middle, 0.35, 2.6, Color(0.6, 0.6, 0.64))
	_ball(0.6, _material(Color(0.35, 0.65, 0.95)), middle + Vector3.UP * 2.9, build_root)
	for spot in [Vector3(-6, 0, -8), Vector3(-7.2, 0, -8), Vector3(-6.6, 1, -8), Vector3(-17, 0, 8), Vector3(-18.2, 0, 8.4)]:
		_block(Vector3(-ARENA, 0.5, 0) + spot, Vector3(1.1, 1.0, 1.1), Color(0.6, 0.42, 0.22))
	_build_store()

func _build_store() -> void:
	var front := -ARENA - 22.0
	var back := -ARENA - CITY_LONG + 0.5
	var inside := (front + back) / 2.0
	var deep := front - back
	var brick := Color(0.45, 0.2, 0.18)
	for side in [-1.0, 1.0]:
		_block(Vector3(inside, 2.25, side * 8.0), Vector3(deep, 4.5, 0.5), brick, 0.0, "brick")
		_block(Vector3(front, 2.25, side * 5.0), Vector3(0.5, 4.5, 6.0), brick, 0.0, "brick")
	_block(Vector3(front, 3.6, 0), Vector3(0.5, 1.8, 4.0), brick, 0.0, "brick")
	_block(Vector3(inside, 4.7, 0), Vector3(deep + 0.5, 0.4, 16.5), Color(0.3, 0.2, 0.14))
	_panel(build_root, Vector3(inside, 0.01, 0), Vector3(deep, 0.02, 15.5), Color(0.5, 0.33, 0.2))

	var name_board := Node3D.new()
	name_board.position = Vector3(front + 0.32, 3.7, 0)
	name_board.rotation.y = PI / 2.0
	build_root.add_child(name_board)
	_panel(name_board, Vector3.ZERO, Vector3(7.4, 1.25, 0.08), Color(0.95, 0.8, 0.25))
	_panel(name_board, Vector3(0, 0, 0.03), Vector3(7.1, 1.0, 0.06), Color(0.12, 0.08, 0.2))
	_text("NICE KITTEN STORE", Vector3(0, 0, 0.08), name_board, 0.0115)

	# items on stands along both walls
	for i in ITEMS.size():
		var side := -1.0 if i < 3 else 1.0
		var stand := Node3D.new()
		stand.position = Vector3(front - 2.0 - (i % 3) * 3.0, 0, side * 6.8)
		stand.rotation.y = 0.0 if side < 0 else PI
		build_root.add_child(stand)
		_panel(stand, Vector3(0, 0.22, 0), Vector3(0.9, 0.44, 0.7), Color(0.22, 0.14, 0.1))
		_panel(stand, Vector3(0, 0.46, 0), Vector3(1.0, 0.04, 0.8), Color(0.75, 0.6, 0.2))
		var model := _item(ITEMS[i])
		var offset: Vector3 = model.get_meta("middle")
		model.scale = Vector3.ONE * 1.5
		model.position = Vector3(0, 0.95, 0) - offset * 1.5
		stand.add_child(model)
		_text(ITEMS[i] + "\nFREE", Vector3(0, 1.45, 0), stand, 0.004)
		_button(stand, Vector3(0, 0.55, 0.55), "TRY ON", Color(0.2, 0.3, 0.55), "try", ITEMS[i], 0.45)

	# checkout: claim what you're trying on
	var counter := Node3D.new()
	counter.position = Vector3(back + 1.6, 0, 0)
	counter.rotation.y = PI / 2.0
	build_root.add_child(counter)
	_panel(counter, Vector3(0, 0.3, -0.25), Vector3(3.6, 0.6, 0.4), Color(0.28, 0.17, 0.1))
	_panel(counter, Vector3(1.2, 0.85, -0.3), Vector3(0.6, 0.45, 0.35), Color(0.66, 0.62, 0.5))
	_text("CHECKOUT\ntry things on, then CLAIM", Vector3(0, 1.9, -0.5), counter, 0.005)
	_button(counter, Vector3(-0.5, 0.75, 0), "CLAIM", Color(0.1, 0.5, 0.18), "claim", null, 0.7)
	_button(counter, Vector3(0.35, 0.75, 0), "CLEAR", Color(0.55, 0.15, 0.12), "clear_try", null, 0.55)
	code_texts.append(_text("", Vector3(0, 1.55, -0.5), counter, 0.004))
	for i in CODES.size():
		var code: String = CODES[i][1]
		var shade := Color(int(code[0]) / 9.0, int(code[1]) / 9.0, int(code[2]) / 9.0)
		_button(counter, Vector3(-1.25 + i * 0.5, 1.15, -0.3), "%s\n%s" % CODES[i], shade.darkened(0.25), "colour", code, 0.4)
	fitting = _critter(skin)
	fitting.position = Vector3(back + 2.2, 0, 3.4)
	fitting.rotation.y = PI / 2.0
	fitting.scale = Vector3.ONE * 1.3
	build_root.add_child(fitting)
	_text("MIRROR CAT", Vector3(back + 2.2, 2.3, 3.4), build_root, 0.004).rotation.y = PI / 2.0

# inside the stump: put on what you've claimed
func _build_wardrobe(pos: Vector3, turn: float) -> void:
	var stand := Node3D.new()
	stand.position = pos
	stand.rotation.y = turn
	build_root.add_child(stand)
	_panel(stand, Vector3(0, 0.95, -0.2), Vector3(3.3, 1.5, 0.1), Color(0.25, 0.15, 0.3))
	_text("WARDROBE\nclaim items at the Nice Kitten Store", Vector3(0, 1.45, -0.1), stand, 0.0032)
	code_texts.append(_text("", Vector3(0, 1.12, -0.1), stand, 0.0032))
	for i in ITEMS.size():
		_button(stand, Vector3(-1.25 + i * 0.5, 0.7, 0), ITEMS[i].replace(" ", "\n"), Color(0.2, 0.3, 0.5), "wear", ITEMS[i], 0.4)
		wardrobe.append([ITEMS[i], buttons.back().node])
	var mirror := _critter(skin)
	mirror.position = Vector3(2.0, 0, 0.6)
	stand.add_child(mirror)
	mirrors.append(mirror)

func _build_dev_room() -> void:
	var room := Node3D.new()
	room.position = DEV_AT
	add_child(room)
	build_root = room
	var wall := Color(0.2, 0.12, 0.32)
	_block(Vector3(0, -0.5, 0), Vector3(14, 1, 14), Color(0.3, 0.3, 0.36), 0.0, "rock")
	_block(Vector3(0, 6.5, 0), Vector3(14, 1, 14), wall, 0.0, "brick")
	for side in [-1.0, 1.0]:
		_block(Vector3(side * 7.0, 3, 0), Vector3(1, 6, 14), wall, 0.0, "brick")
		_block(Vector3(0, 3, side * 7.0), Vector3(14, 6, 1), wall, 0.0, "brick")
	_text("DEV ROOM\n\nFLY: hold the right trigger", Vector3(0, 2.0, -4.0), room, 0.006)
	var actions := [["BACK TO\nSTUMP", "dev_exit", Color(0.6, 0.15, 0.15)], ["FLY\nON / OFF", "dev_fly", Color(0.15, 0.4, 0.6)],
		["SPEED\nON / OFF", "dev_speed", Color(0.2, 0.5, 0.2)]]
	for i in actions.size():
		_button(room, Vector3(-0.7 + i * 0.7, 0.7, -1.2), actions[i][0], actions[i][2], actions[i][1], null, 0.5)
	build_root = self

# shown once, high above the map
func _build_tutorial() -> void:
	var room := Node3D.new()
	room.position = SKY
	add_child(room)
	build_root = room
	var wall := Color(0.25, 0.4, 0.55)
	_block(Vector3(0, -0.5, 0), Vector3(12, 1, 22), Color(0.3, 0.48, 0.25), 0.0, "grass")
	for side in [-1.0, 1.0]:
		_block(Vector3(side * 6.5, 4, 0), Vector3(1, 8, 22), wall, 0.0, "brick")
		_block(Vector3(0, 4, side * 11.5), Vector3(14, 8, 1), wall, 0.0, "brick")
	_barrier(Vector3(0, 8.5, 0), Vector3(12, 1, 22))
	_text("WELCOME TO CLAUDE TAG", Vector3(0, 2.2, -10.9), room, 0.008)
	var lessons := [
		"1. MOVE\nPut your paws on the ground\nand push yourself along",
		"2. JUMP\nPush down hard and fast,\nthen lift your paws",
		"3. CLIMB\nPress a paw on a wall\nand pull yourself up",
		"4. TURN\nUse the right thumbstick.\nChange it on the computer",
		"5. TAG\nType BOT 5 in the computer's\ncommand prompt. Orange is it",
		"6. STYLE\nClaim hats at the\nNice Kitten Store",
	]
	for i in lessons.size():
		var side := -1.0 if i % 2 == 0 else 1.0
		_sign(lessons[i], Vector3(side * 3.8, 1.1, 6.0 - i * 2.2), PI / 2.0 if side < 0 else -PI / 2.0, 0.0028)
	for i in 3:
		_block(Vector3(0, 0.15 + i * 0.2, -3.0 - i * 1.4), Vector3(2.0, 0.3 + i * 0.4, 0.9), Color(0.55, 0.38, 0.2))
	_text("Touch FINISH to start playing", Vector3(0, 1.35, -9.0), room, 0.005)
	_button(room, Vector3(0, 0.75, -9.0), "FINISH", Color(0.1, 0.5, 0.18), "finish_tutorial", null, 0.8)
	build_root = self

func _build_stump() -> void:
	var stump := Node3D.new()
	stump.position = STUMP_AT
	stump.rotation.y = PI / 2.0
	add_child(stump)
	build_root = stump
	var shader := Shader.new()
	shader.code = WOOD_SHADER
	var wood := ShaderMaterial.new()
	wood.shader = shader
	wood.set_shader_parameter("centre", STUMP_AT)
	var bark := Color(0.3, 0.19, 0.11)
	# giant trunk holding the room up; its top is the floor
	_trunk(Vector3.ZERO, STUMP + 0.4, HIGH, bark)
	var disc := CylinderMesh.new()
	disc.top_radius = STUMP + 0.3
	disc.bottom_radius = STUMP + 0.3
	disc.height = 0.02
	_mesh(disc, wood, Vector3(0, HIGH + 0.005, 0), build_root)
	# ceiling
	var roof := CylinderShape3D.new()
	roof.radius = STUMP + 0.5
	roof.height = 0.4
	var lid := CylinderMesh.new()
	lid.top_radius = roof.radius
	lid.bottom_radius = roof.radius
	lid.height = roof.height
	_solid(roof, lid, bark, Vector3(0, HIGH + 3.0, 0), 0.0, "wood")
	(build_root.get_child(build_root.get_child_count() - 1).get_child(1) as MeshInstance3D).material_override = wood
	var width := 2.0 * (STUMP + 0.4) * tan(PI / 10.0)
	for i in range(1, 10):     # segment 0 opens to the forest, segment 5 to the city
		if i == 5:
			continue
		var a := i * TAU / 10.0
		var out := Vector3(sin(a), 0, cos(a))
		_wood(out * (STUMP + 0.2) + Vector3.UP * (HIGH + 1.4), Vector3(width, 2.8, 0.4), a, wood)
	for end in [-1.0, 1.0]:
		_wood(Vector3(0, HIGH + 2.4, end * (STUMP + 0.2)), Vector3(width, 0.8, 0.4), 0.0, wood)
	# porch, then little platforms spiralling down to the ground
	_block(Vector3(0, HIGH - 0.125, STUMP + 1.2), Vector3(2.0, 0.25, 1.8), bark)
	for k in range(1, 9):
		var a := k * 0.34
		var out := Vector3(sin(a), 0, cos(a))
		_block(out * (STUMP + 1.1) + Vector3.UP * (HIGH - k * 0.58 - 0.125), Vector3(1.2, 0.25, 1.3), Color(0.55, 0.38, 0.2), a)
	preview = _critter(skin)
	preview.position = Vector3(2.4, HIGH, -2.2)
	preview.rotation.y = atan2(-2.4, 2.2)
	build_root.add_child(preview)
	_build_computer()
	_build_wardrobe(Vector3(-3.45, HIGH, 0), PI / 2.0)
	_text("CITY", Vector3(0, HIGH + 2.4, -(STUMP - 0.05)), build_root, 0.006)
	_text("FOREST", Vector3(0, HIGH + 2.4, STUMP - 0.05), build_root, 0.006).rotation.y = PI

	# the city sits level with the stump floor, straight out of its back door
	var city := Node3D.new()
	city.position.y = HIGH
	add_child(city)
	build_root = city
	_build_city()
	build_root = self
	_build_tutorial()

func _screen_label(pos: Vector3, parent: Node, size: float, ink := Color.WHITE) -> Label3D:
	var label := _text("", pos, parent, size)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	label.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	label.modulate = ink
	label.outline_size = 0
	return label

# an unshaded colour, for things on the screen
func _flat(c: Color) -> StandardMaterial3D:
	var key := [c, "flat"]
	if not materials.has(key):
		var m := StandardMaterial3D.new()
		m.albedo_color = c
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		materials[key] = m
	return materials[key]

func _rect(x: float, y: float, w: float, h: float, z: float, c: Color) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = Vector3(w, h, 0.004)
	return _mesh(mesh, _flat(c), Vector3(x, y, z), pc)

func _clickable(x: float, y: float, w: float, h: float, action: String, value: Variant) -> void:
	hot.append({"rect": Rect2(x - w / 2.0, y - h / 2.0, w, h), "action": action, "value": value})

func _build_computer() -> void:
	pc = Node3D.new()
	pc.position = Vector3(STUMP - 0.15, HIGH, 0)          # straight ahead when you spawn
	pc.rotation.y = -PI / 2.0
	build_root.add_child(pc)
	var beige := Color(0.82, 0.8, 0.72)
	var shade := Color(0.55, 0.53, 0.46)
	var dark := Color(0.09, 0.09, 0.08)
	_panel(pc, Vector3(0, 1.22, -0.09), Vector3(1.82, 1.04, 0.12), beige)
	_panel(pc, Vector3(0, 0.66, -0.09), Vector3(0.5, 0.14, 0.1), shade)
	_panel(pc, Vector3(0, 0.1, 0.15), Vector3(0.9, 0.2, 0.45), shade)

	# desktop: blue sky, green hill
	_rect(0, 1.24, 1.62, 0.84, -0.024, Color(0.36, 0.6, 0.93))
	_rect(0, 0.98, 1.62, 0.3, -0.02, Color(0.33, 0.66, 0.22))
	# taskbar with a start button
	_rect(0, 0.855, 1.62, 0.07, -0.012, Color(0.13, 0.36, 0.85))
	_rect(-0.69, 0.855, 0.22, 0.07, -0.006, Color(0.23, 0.62, 0.2))
	_text("start", Vector3(-0.69, 0.855, 0.004), pc, 0.0017)
	_clickable(-0.69, 0.855, 0.22, 0.07, "page", "CMD")
	# icons down the left
	var icon_colours := [Color(0.95, 0.8, 0.3), Color(0.9, 0.95, 1.0), Color(0.9, 0.3, 0.6), Color(0.3, 0.8, 0.4),
		Color(0.9, 0.55, 0.2), Color(0.95, 0.75, 0.6), Color(0.08, 0.08, 0.08)]
	for i in PAGES.size():
		var y := 1.6 - i * 0.104
		_rect(-0.745, y, 0.055, 0.055, -0.006, icon_colours[i])
		var label := _screen_label(Vector3(-0.71, y + 0.02, 0.004), pc, 0.00112)
		label.text = ICONS[i]
		label.outline_size = 6
		_clickable(-0.65, y, 0.3, 0.095, "page", PAGES[i])
	# the open window
	_rect(0.15, 1.265, 1.27, 0.73, -0.008, Color(0.05, 0.3, 0.86))
	window_back = _rect(0.15, 1.228, 1.24, 0.64, -0.002, Color(0.93, 0.92, 0.86))
	window_title = _screen_label(Vector3(-0.46, 1.622, 0.006), pc, 0.0017)
	_rect(0.735, 1.59, 0.07, 0.06, 0.0, Color(0.86, 0.26, 0.17))
	_text("X", Vector3(0.735, 1.59, 0.008), pc, 0.0016)
	_clickable(0.735, 1.59, 0.08, 0.07, "page", "ROOM")
	screen_text = _screen_label(Vector3(-0.45, 1.53, 0.006), pc, 0.00155, Color.BLACK)
	# mouse pointer
	cursor = Node3D.new()
	pc.add_child(cursor)
	var arrow := PrismMesh.new()
	arrow.size = Vector3(0.045, 0.065, 0.004)
	var tip := _mesh(arrow, _flat(Color.WHITE), Vector3(0.012, -0.028, 0), cursor)
	tip.rotation.z = 0.6
	_move_cursor(cursor_at)

	var board := Node3D.new()
	board.position = Vector3(0, 0.43, 0.3)
	board.rotation.x = deg_to_rad(-55)
	pc.add_child(board)
	_panel(board, Vector3(0.07, -0.07, -0.08), Vector3(2.16, 0.84, 0.08), beige)
	var rows := ["1234567890", "QWERTYUIOP", "ASDFGHJKL", "ZXCVBNM"]
	for r in rows.size():
		for i in rows[r].length():
			var key: String = rows[r][i]
			_button(board, Vector3(-0.9 + i * 0.16 + r * 0.03, 0.23 - r * 0.155, 0), key, dark, "letter", key, 0.135)
	_button(board, Vector3(-0.25, -0.39, 0), "SPACE", dark, "letter", " ", 0.8)
	_button(board, Vector3(0.6, -0.08, 0), "DEL", Color(0.55, 0.12, 0.1), "delete", null, 0.18)
	_button(board, Vector3(0.5, -0.235, 0), "ENTER", Color(0.1, 0.4, 0.15), "enter", null, 0.3)
	for i in 3:
		_button(board, Vector3(0.83, 0.23 - i * 0.155, 0), "OPT %d" % (i + 1), Color(0.75, 0.42, 0.1), "option", i, 0.2)
	_button(board, Vector3(1.04, 0.23, 0), "UP", shade, "arrow", -1, 0.17)
	_button(board, Vector3(1.04, 0.075, 0), "DOWN", shade, "arrow", 1, 0.17)

	# mouse and mouse pad
	pad = Node3D.new()
	pad.position = Vector3(1.45, 0.45, 0.3)
	pad.rotation.x = deg_to_rad(-55)
	pc.add_child(pad)
	_panel(pad, Vector3(0, 0, -0.04), Vector3(0.55, 0.45, 0.03), Color(0.1, 0.25, 0.65))
	_text("paw here\ntrigger = click", Vector3(0, -0.29, 0), pad, 0.0015)
	mouse = Node3D.new()
	mouse.position = Vector3(0, 0, 0.035)
	pad.add_child(mouse)
	_ball(0.06, _material(beige), Vector3.ZERO, mouse).scale = Vector3(0.8, 1.2, 0.55)
	_panel(mouse, Vector3(0, 0.035, 0.033), Vector3(0.006, 0.055, 0.006), dark)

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
	player.position = STUMP_AT + Vector3(0, HIGH + 0.75, 0) if tutorial_done else SKY + Vector3(0, 0.75, 8)
	last_good = player.position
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
	origin = XROrigin3D.new()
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
		var hand := _paw(skin, 2 if tracker == "left_hand" else 0)
		player.add_child(hand)
		hand.top_level = true
		hand.visible = false
		hands.append(hand)

func _physics_process(delta: float) -> void:
	if not centred and camera.position.y > 0.2:
		# start in the middle of the stump wherever you stand in your room
		player.position -= Vector3(camera.position.x, 0, camera.position.z)
		centred = true
	_turning(delta)
	_move_player(delta)
	_change_area()
	_check_buttons()
	_check_mouse()
	_sync_bots()
	_move_bots(delta)
	_check_tags(delta)
	var game_on: bool = in_round and _mode_now() != "CASUAL"
	if game_on != music.playing:
		if game_on:
			music.play()
		else:
			music.stop()

func _teleport(to: Vector3) -> void:
	var offset := camera.global_position - player.global_position
	player.global_position = to - Vector3(offset.x, 0, offset.z)
	last_good = player.global_position
	player.velocity = Vector3.ZERO
	planted = [null, null]
	recent.clear()

func _turn(angle: float) -> void:
	var turn := Basis(Vector3.UP, angle)
	var pivot := camera.global_position
	var now := player.global_transform
	player.global_transform = Transform3D(turn * now.basis, pivot + turn * (now.origin - pivot))
	player.velocity = turn * player.velocity
	planted = [null, null]
	recent.clear()

func _turning(delta: float) -> void:
	var x := controllers[1].get_vector2("primary").x
	if TURNS[turn_mode] == "SNAP":
		if absf(x) > 0.7 and not stick_used:
			_turn(-signf(x) * PI / 4.0)
			stick_used = true
		elif absf(x) < 0.3:
			stick_used = false
	elif TURNS[turn_mode] == "SMOOTH" and absf(x) > 0.2:
		_turn(-x * 2.2 * delta)

# where your real hand is, when the headset is tracking it without a controller
# Where a paw should be. Empty means "no paw": never guess, a wrong guess flings you.
func _hand_input(i: int) -> Dictionary:
	var controller := controllers[i]
	var tracker := XRServer.get_tracker(HAND_TRACKERS[i]) as XRHandTracker
	var bare := false
	if tracker != null and tracker.has_tracking_data:
		var source := tracker.hand_tracking_source
		if source == XRHandTracker.HAND_TRACKING_SOURCE_CONTROLLER:
			hand_mode[i] = false
		else:
			bare = source == XRHandTracker.HAND_TRACKING_SOURCE_UNOBSTRUCTED or not controller.get_has_tracking_data()
	if bare:
		hand_mode[i] = true
		return _bare_hand(i, tracker) if use_hands else {}
	if hand_mode[i]:
		# the hand left the headset's view; wait for it, or for a controller button
		if controller.get_float("trigger") < 0.5 and controller.get_float("grip") < 0.5:
			return {}
		hand_mode[i] = false
	if not controller.get_has_tracking_data():
		return {}
	return {"pos": controller.global_position, "basis": controller.global_basis,
		"trigger": controller.get_float("trigger"), "grip": controller.get_float("grip")}

func _bare_hand(i: int, tracker: XRHandTracker) -> Dictionary:
	var needed := XRHandTracker.HAND_JOINT_FLAG_POSITION_VALID | XRHandTracker.HAND_JOINT_FLAG_POSITION_TRACKED
	for id in [XRHandTracker.HAND_JOINT_PALM, XRHandTracker.HAND_JOINT_WRIST]:
		if (int(tracker.get_hand_joint_flags(id)) & needed) != needed:
			return {}
	var joint := func(id: int) -> Vector3:
		return origin.global_transform * tracker.get_hand_joint_transform(id).origin
	var palm: Vector3 = joint.call(XRHandTracker.HAND_JOINT_PALM)
	var forward: Vector3 = joint.call(XRHandTracker.HAND_JOINT_MIDDLE_FINGER_PHALANX_PROXIMAL) - joint.call(XRHandTracker.HAND_JOINT_WRIST)
	var across: Vector3 = joint.call(XRHandTracker.HAND_JOINT_INDEX_FINGER_PHALANX_PROXIMAL) - joint.call(XRHandTracker.HAND_JOINT_PINKY_FINGER_PHALANX_PROXIMAL)
	var up := across.cross(forward) if i == 0 else forward.cross(across)
	var facing := Basis.IDENTITY
	if forward.length() > 0.01 and up.length() > 0.001:
		facing = Basis.looking_at(forward.normalized(), up.normalized())
	var tip: Vector3 = joint.call(XRHandTracker.HAND_JOINT_INDEX_FINGER_TIP)
	var middle: Vector3 = joint.call(XRHandTracker.HAND_JOINT_MIDDLE_FINGER_TIP)
	return {"pos": palm, "basis": facing,
		"trigger": clampf(inverse_lerp(0.095, 0.045, tip.distance_to(palm)), 0.0, 1.0),
		"grip": clampf(inverse_lerp(0.095, 0.045, middle.distance_to(palm)), 0.0, 1.0)}

# trigger curls the pointing toe, grip curls the other two
func _curl(hand: Node3D, trigger: float, grip: float) -> void:
	var toes: Array = hand.get_meta("toes")
	var index: int = hand.get_meta("index")
	for k in 3:
		toes[k].rotation.x = -1.4 * (trigger if k == index else grip)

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
		var input := {}
		var offset := Vector3.ZERO
		var reach_scale := ARM_LENGTH
		if not test_hands.is_empty():
			offset = test_hands[i]
			reach_scale = 1.0
		else:
			input = _hand_input(i)
			if not input.is_empty():
				offset = input.pos - head
		var usable := not test_hands.is_empty() or (not input.is_empty() and offset.length() < 1.3)
		if usable and test_hands.is_empty():
			# a hand can't really jump this far in one frame: wait for tracking to settle
			var here := origin.global_basis.inverse() * offset
			if last_rel[i] != null and here.distance_to(last_rel[i]) > 0.35:
				settle[i] = 8
			last_rel[i] = here
			if settle[i] > 0:
				settle[i] -= 1
				usable = false
		if not usable:
			if planted[i] != null:       # lost mid-push: don't keep that speed
				player.velocity *= 0.3
				recent.clear()
			if input.is_empty():
				last_rel[i] = null
				settle[i] = 8
			planted[i] = null
			hands[i].visible = false
			continue
		hands[i].visible = true
		if not input.is_empty():
			hands[i].global_basis = input.basis
			_curl(hands[i], input.trigger, input.grip)
			trigger[i] = input.trigger
		var target := head + offset * reach_scale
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
			_play("rock" if surface == "brick" else surface, hit.position)
			_buzz(i, clampf(0.25 + player.velocity.length() * 0.1, 0.25, 0.9), 0.05)
		push += planted[i] - target
		touching += 1
		hands[i].global_position = planted[i]

	if touching > 0:
		var wanted := (push / touching / delta).limit_length(MAX_SPEED * (1.8 if super_speed else 1.0))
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
				player.velocity = (launch * LAUNCH * (1.3 if super_speed else 1.0)).limit_length(MAX_SPEED * (1.8 if super_speed else 1.0))
			recent.clear()
		if fly and controllers[1].get_float("trigger") > 0.5:
			player.velocity = -camera.global_basis.z * 8.0
		else:
			player.velocity.y -= GRAVITY * delta
		if player.is_on_floor():
			player.velocity.x = move_toward(player.velocity.x, 0, 6 * delta)
			player.velocity.z = move_toward(player.velocity.z, 0, 6 * delta)
		player.move_and_slide()
	# anything that gets outside the map is put back where it last was
	if _in_bounds(camera.global_position):
		last_good = player.global_position
	else:
		player.global_position = last_good
		player.velocity = Vector3.ZERO
		planted = [null, null]
		recent.clear()

func _in_bounds(p: Vector3) -> bool:
	if p.y > 55.0:
		return absf(p.x) < 6.6 and absf(p.z) < 6.6 and p.y > DEV_AT.y - 1.0 and p.y < DEV_AT.y + 6.1
	if p.y > 25.0:
		return absf(p.x) < 6.1 and absf(p.z) < 11.1 and p.y > SKY.y - 1.0 and p.y < SKY.y + 8.1
	if p.x < -ARENA + 0.6 and p.y > HIGH - 1.0:
		return p.x > -ARENA - CITY_LONG + 0.4 and absf(p.z) < CITY_HALF - 0.4 and p.y < HIGH + 12.1
	return absf(p.x) < ARENA - 0.4 and absf(p.z) < ARENA - 0.4 and p.y > -1.0 and p.y < CEILING + 0.1

func _area() -> Area:
	var p := camera.global_position
	if p.y > 25.0:
		return Area.SKY_ROOM
	return Area.CITY if p.x < -ARENA - 0.3 else Area.FOREST

# the city is always casual
func _mode_now() -> String:
	return "CASUAL" if area == Area.CITY else MODES[mode]

# ---------- bots and game modes ----------

func _stretched(radius: float, material: Material, pos: Vector3, parent: Node, stretch: Vector3) -> void:
	_ball(radius, material, pos, parent).scale = stretch

func _paw(material: Material, index: int) -> Node3D:
	var root := Node3D.new()
	_stretched(HAND_RADIUS, material, Vector3.ZERO, root, Vector3(1.0, 0.75, 1.1))
	var toes := []
	for x in [-0.048, 0.0, 0.048]:
		var toe := Node3D.new()
		toe.position = Vector3(x, 0, -0.045)
		root.add_child(toe)
		_ball(0.032, material, Vector3(0, 0, -0.04), toe)
		_ball(0.015, _material(PINK), Vector3(0, -0.027, -0.05), toe)
		toes.append(toe)
	_stretched(0.035, _material(PINK), Vector3(0, -0.052, 0.01), root, Vector3(1.1, 0.5, 1.0))
	root.set_meta("toes", toes)
	root.set_meta("index", index)
	return root

func _cone(bottom: float, top: float, height: float, material: Material, pos: Vector3, parent: Node) -> MeshInstance3D:
	var mesh := CylinderMesh.new()
	mesh.bottom_radius = bottom
	mesh.top_radius = top
	mesh.height = height
	mesh.radial_segments = 16
	return _mesh(mesh, material, pos, parent)

# a cosmetic, placed where it sits on a cat
func _item(title: String) -> Node3D:
	var root := Node3D.new()
	var black := _material(Color(0.07, 0.07, 0.08))
	var gold := _material(Color(1.0, 0.78, 0.15))
	var middle := Vector3(0, 1.05, 0.03)
	match title:
		"TOP HAT":
			_cone(0.19, 0.19, 0.025, black, Vector3(0, 0.99, 0.03), root)
			_cone(0.12, 0.13, 0.2, black, Vector3(0, 1.09, 0.03), root)
			_cone(0.128, 0.128, 0.04, _material(Color(0.8, 0.1, 0.15)), Vector3(0, 1.03, 0.03), root)
		"PARTY HAT":
			_cone(0.12, 0.0, 0.26, _material(Color(0.2, 0.7, 0.95)), Vector3(0, 1.09, 0.03), root)
			_ball(0.035, _material(Color(1.0, 0.3, 0.6)), Vector3(0, 1.23, 0.03), root)
		"CROWN":
			_cone(0.13, 0.14, 0.07, gold, Vector3(0, 1.0, 0.03), root)
			for i in 6:
				var a := i * TAU / 6.0
				_cone(0.035, 0.0, 0.09, gold, Vector3(sin(a) * 0.12, 1.07, 0.03 + cos(a) * 0.12), root)
		"GLASSES":
			middle = Vector3(0, 0.79, 0.29)
			for side in [-1.0, 1.0]:
				var ring := TorusMesh.new()
				ring.inner_radius = 0.058
				ring.outer_radius = 0.075
				_mesh(ring, black, Vector3(side * 0.1, 0.79, 0.29), root).rotation.x = PI / 2.0
			_panel(root, Vector3(0, 0.8, 0.29), Vector3(0.06, 0.014, 0.014), Color(0.07, 0.07, 0.08))
		"BOW TIE":
			middle = Vector3(0, 0.54, 0.24)
			var red := _material(Color(0.85, 0.08, 0.12))
			for side in [-1.0, 1.0]:
				_cone(0.065, 0.0, 0.12, red, Vector3(side * 0.065, 0.54, 0.24), root).rotation.z = side * PI / 2.0
			_ball(0.028, red, Vector3(0, 0.54, 0.25), root)
		"HEADPHONES":
			middle = Vector3(0, 0.88, 0.02)
			for side in [-1.0, 1.0]:
				_stretched(0.09, _material(Color(0.6, 0.3, 0.9)), Vector3(side * 0.27, 0.76, 0.02), root, Vector3(0.6, 1.0, 1.0))
				_panel(root, Vector3(side * 0.26, 0.9, 0.02), Vector3(0.04, 0.2, 0.05), Color(0.07, 0.07, 0.08))
			_panel(root, Vector3(0, 1.0, 0.02), Vector3(0.54, 0.04, 0.05), Color(0.07, 0.07, 0.08))
	root.set_meta("middle", middle)
	return root

func _dress(cat: Node3D, items: Array) -> void:
	var old := cat.get_node_or_null("Gear")
	if old:
		cat.remove_child(old)
		old.queue_free()
	var gear := Node3D.new()
	gear.name = "Gear"
	cat.add_child(gear)
	for title in items:
		if title in ITEMS:
			gear.add_child(_item(title))

func _critter(material: Material) -> Node3D:
	var root := Node3D.new()
	var pink := _material(PINK)
	var white := _material(Color(0.95, 0.93, 0.88), "fur", 2.5, false)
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
	var tag := _text("", Vector3(0, 1.4, 0), root, 0.003)
	tag.name = "Tag"
	tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	return root

func _active() -> int:
	return mini(bot_count, bots.size())

func _build_bots() -> void:
	_sync_bots()
	_reset_round()

# adds a couple of bots per frame so a big number never freezes the game
func _sync_bots() -> void:
	while bots.size() > bot_count:
		bots.pop_back().queue_free()
		bot_skins.pop_back()
		bot_it.pop_back()
	for n in mini(2, bot_count - bots.size()):
		var i := bots.size()
		var material := _textured(StandardMaterial3D.new(), "fur", 2.5, false)
		material.albedo_color = COLOURS[(i + 2) % COLOURS.size()]
		var bot := _critter(material)
		bot.get_node("Tag").text = BOT_NAMES[i % BOT_NAMES.size()] + (str(i / BOT_NAMES.size() + 1) if i >= BOT_NAMES.size() else "")
		add_child(bot)
		bots.append(bot)
		bot_skins.append(material)
		bot_it.append(false)
		_place_bot(i)

func _place_bot(i: int) -> void:
	var a := PI + (i % 9 - 4) * 0.3
	bots[i].position = Vector3(sin(a), 0, cos(a)) * (11.0 + (i / 9) % 8 * 1.5)
	if area == Area.CITY:
		bots[i].position = Vector3(-ARENA - 6.0 - (i % 3) * 5.0, HIGH, ((i / 3) % 3 - 1) * 5.0 + 1.5)
	bots[i].visible = area != Area.SKY_ROOM

func _reset_round() -> void:
	in_round = false
	player_it = false
	cooldown = 0.0
	result_time = 0.0
	for i in bots.size():
		_place_bot(i)
		bot_it[i] = false
	if not bots.is_empty():
		_paint()

func _change_area() -> void:
	var now := _area()
	if now != area:
		area = now
		_reset_round()

func _start_round() -> void:
	in_round = true
	cooldown = 5.0
	time_left = ROUND_TIME
	result_time = 0.0
	player_it = false
	bot_it.fill(false)
	if _mode_now() != "CASUAL" and _active() > 0:
		# anyone can start as it, including you
		var first := randi_range(0, _active())
		if first == _active():
			player_it = true
		else:
			bot_it[first] = true
	_paint()

func _paint() -> void:
	skin.albedo_color = INFECTED if player_it else _my_colour()
	for i in bots.size():
		bot_skins[i].albedo_color = INFECTED if bot_it[i] else COLOURS[(i + 2) % COLOURS.size()]

func _outside(pos: Vector3) -> bool:
	return Vector2(pos.x - STUMP_AT.x, pos.z).length() > SAFE and absf(pos.x) < ARENA and pos.y < 20.0

func _move_bots(delta: float) -> void:
	wander += delta
	var me := camera.global_position
	for i in _active():
		var bot := bots[i]
		var dir := Vector3.ZERO
		var playing: bool = in_round and _mode_now() != "CASUAL" and result_time <= 0.0
		if playing and bot_it[i]:
			if cooldown > 0:
				continue
			# chase the closest one who is not it
			var best := 1000.0
			if not player_it and _outside(me):
				best = bot.position.distance_to(me)
				dir = me - bot.position
			for j in _active():
				if not bot_it[j] and bot.position.distance_to(bots[j].position) < best:
					best = bot.position.distance_to(bots[j].position)
					dir = bots[j].position - bot.position
		elif playing:
			for j in _active() + 1:
				var chaser_is_it: bool = player_it if j == _active() else bot_it[j]
				var chaser: Vector3 = me if j == _active() else bots[j].position
				var gap := bot.position - chaser
				gap.y = 0
				if chaser_is_it and gap.length() < 8.0:
					dir += gap.normalized() * (8.0 - gap.length())
		if dir.length() < 0.1:
			dir = Vector3(sin(wander * 0.3 + i * 2.0), 0, cos(wander * 0.23 + i)) * 0.5
		dir.y = 0
		var pos := bot.position + dir.limit_length(1.0) * BOT_SPEED * delta
		if area == Area.CITY:
			pos.x = clampf(pos.x, -ARENA - 20.0, -ARENA - 2.0)
			pos.z = clampf(pos.z, -9.0, 9.0)
			var fountain := Vector3(-ARENA - 11.0, HIGH, 0)
			if pos.distance_to(fountain) < 3.0:
				pos = fountain + (pos - fountain).normalized() * 3.0
		else:
			pos.x = clampf(pos.x, -ARENA + 1.5, ARENA - 1.5)
			pos.z = clampf(pos.z, -ARENA + 1.5, ARENA - 1.5)
			for trunk in trunks:
				var from: Vector3 = pos - trunk[0]
				var room: float = trunk[1] + 0.4
				if from.length() < room:
					pos = trunk[0] + from.normalized() * room
			var from_stump := pos - STUMP_AT
			if from_stump.length() < SAFE + 0.8:
				pos = STUMP_AT + from_stump.normalized() * (SAFE + 0.8)
				pos.x = maxf(pos.x, -ARENA + 1.5)
		bot.position = pos
		bot.rotation.y = atan2(dir.x, dir.z)

func _tagged() -> void:
	_play("tag", camera.global_position)
	_buzz(0, 1.0, 0.3)
	_buzz(1, 1.0, 0.3)
	_paint()

func _survivors() -> int:
	return bot_it.slice(0, _active()).count(false) + (0 if player_it else 1)

func _end_round(words: String) -> void:
	result = words
	result_time = 6.0

func _check_tags(delta: float) -> void:
	var me := camera.global_position + Vector3.DOWN * 0.4
	if area != Area.FOREST:
		hud.text = "CITY: casual only" if area == Area.CITY else ""
		return
	if not in_round:
		hud.text = ""
		if _outside(me):
			if _mode_now() != "CASUAL" and _active() == 0:
				hud.text = "No players yet: type BOT 5 in the\ncomputer's command prompt"
			else:
				_start_round()
		return
	if _mode_now() == "CASUAL":
		hud.text = "CASUAL: no tagging, just explore"
		return
	var infection: bool = _mode_now() == "INFECTION"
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
	for i in _active():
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
			for j in _active():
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
