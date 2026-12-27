extends Node3D
const Net := preload("res://net.gd")
# Claude Tag: push off things with your hands, don't get tagged.

const GRAVITY := 9.8
const ARM_LENGTH := 1.4
const HAND_RADIUS := 0.08
const MAX_SPEED := 7.5
const LAUNCH := 1.15
const BOT_CHASE := 4.8
const BOT_FLEE := 4.3
const BOT_CLIMB := 3.6
const BOT_JUMP := 8.5
const ARENA := 36.0
const CITY_LONG := 64.0
const CITY_HALF := 22.0
const CEILING := 16.0
const SKY := Vector3(0, 40, 0)     # the tutorial room, above everything
enum Area { FOREST, CITY, SKY_ROOM, MENU, SHORE, CAVE, SCHOOL, SKYLANDS, HORROR, BOSS }
const MENU_AT := Vector3(0, 100, 0)
const LAVENDER := Color(0.68, 0.68, 0.82)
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
const Cats = preload("res://cats.gd")
const Win11 = preload("res://win11.gd")
const INFECTED := Color(1.0, 0.25, 0.05)
const COLOURS: Array[Color] = [Color(0.85, 0.47, 0.34), Color(0.9, 0.15, 0.15), Color(0.95, 0.8, 0.15),
	Color(0.2, 0.75, 0.3), Color(0.15, 0.45, 0.9), Color(0.6, 0.3, 0.85), Color(0.95, 0.95, 0.95), Color(0.12, 0.12, 0.12)]
const MODES := ["TAG", "INFECTION", "CASUAL"]
const ROUND_TIME := 90.0    # infection: last this long and the survivors win
const PAGES := ["ROOM", "NAME", "COLOUR", "MODE", "TURN", "MOVEMENT", "CMD", "CREDITS"]
const ICONS := ["My Room", "Name", "Colour", "Modes", "Turning", "Hands", "Command", "Credits"]
const WINDOWS := ["Room", "Your Name", "Colour Settings", "Game Modes", "Turning", "Hand Tracking", "Command Prompt", "Credits"]
const DEV_AT := Vector3(0, 70, 0)
const DEV_PHRASE := "i am a miner"
const REPO := "AcidCat44/Claude_tag"
const DEFAULT_SERVER := "wss://claude-tag-server.onrender.com"
const TURNS := ["SNAP", "SMOOTH", "OFF"]
const ITEMS := ["TOP HAT", "PARTY HAT", "CROWN", "WIZARD HAT", "PROPELLER CAP", "HALO", "GLASSES", "SUNGLASSES", "EYE PATCH", "SNORKEL", "BOW TIE", "SCARF", "HEADPHONES", "FLOWER", "CAPE", "BACKPACK",
	"BOXING GLOVES", "GOLD PAWS", "STAR SPARKS", "ICE MITTS", "SLIME PAWS", "FLAME PAWS", "MINI ME"]
const HANDGEAR := ["BOXING GLOVES", "GOLD PAWS", "STAR SPARKS", "ICE MITTS", "SLIME PAWS", "FLAME PAWS"]
const PRICES := {"TOP HAT": 30, "PARTY HAT": 15, "CROWN": 60, "WIZARD HAT": 40, "PROPELLER CAP": 25, "HALO": 50, "GLASSES": 15,
	"SUNGLASSES": 20, "EYE PATCH": 10, "SNORKEL": 25, "BOW TIE": 15, "SCARF": 20, "HEADPHONES": 35, "FLOWER": 10, "CAPE": 45, "BACKPACK": 30,
	"BOXING GLOVES": 40, "GOLD PAWS": 80, "STAR SPARKS": 60, "ICE MITTS": 35, "SLIME PAWS": 30, "FLAME PAWS": 70, "MINI ME": 0}
const CATEGORIES := [["HATS", ["TOP HAT", "PARTY HAT", "CROWN", "WIZARD HAT", "PROPELLER CAP", "HALO"]],
	["FACE", ["GLASSES", "SUNGLASSES", "EYE PATCH", "SNORKEL"]],
	["NECK", ["BOW TIE", "SCARF", "HEADPHONES", "FLOWER"]],
	["BACK", ["CAPE", "BACKPACK", "ADMIN"]],
	["HANDS", ["BOXING GLOVES", "GOLD PAWS", "STAR SPARKS", "ICE MITTS", "SLIME PAWS", "FLAME PAWS"]],
	["PETS", ["MINI ME"]]]
const HATS := ["TOP HAT", "PARTY HAT", "CROWN", "WIZARD HAT", "PROPELLER CAP", "HALO"]
const EYEWEAR := ["GLASSES", "SUNGLASSES", "EYE PATCH", "SNORKEL"]
const BEACH := Vector3(0, 0, 300)
const WATER_Y := -0.35
const CAVE_AT := Vector3(500, 0, 0)
const SCHOOL_AT := Vector3(-600, 0, 0)
const SCHOOL_SPAWN := Vector3(-33.0, 0.75, 0.0)
const SKYLANDS_AT := Vector3(0, 0, -600)
const HORROR_AT := Vector3(0, 0, 2000)
const HORROR_SPAWN := Vector3(0, 0.75, 10)
const BOSS_AT := Vector3(0, 0, 4000)
const BOSS_SPAWN := Vector3(0, 0.75, 70)
const BOSS_HP := 10000
const SKYLANDS_SPAWN := Vector3(0, 0.75, 3.0)
const MINE_Y := -60.0
const MINE_N := 5
const CHAMBER := 56.0
const CAVE_SPAWN := Vector3(0, 0.75, 14.0)
const MINE_P := 7.0
const MINE_CELLS := [Vector2i(0, 0), Vector2i(4, 0), Vector2i(0, 4)]
const PARK_POOLS := [[-30.0, 30.0, 30.0, 62.0], [-48.0, -34.0, 22.0, 38.0], [34.0, 48.0, 22.0, 38.0]]
const SWIM_PUSH := 5.5
const POOL_X0 := 16.0
const POOL_X1 := 28.0
const POOL_Z0 := -28.0
const POOL_Z1 := -16.0
const POOL_Y := -0.5
const POOL_FLOOR := -3.0
const GAZEBO_AT := Vector3(10, 0, -4)
const HILLS := [Vector3(-12, 0, -22), Vector3(-10, 0, 20), Vector3(8, 0, 26), Vector3(24, 0, 16)]
const HILL_R := 20.0
const HILL_H := 2.5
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
var brains: Array[Dictionary] = []      # how each bot is moving
var my_speed := Vector3.ZERO
var my_last := Vector3.ZERO
var player_it := false
var arm_length := ARM_LENGTH
var jump_boost := false
var rainbow := false
var bots_frozen := false
var swimming := false
var swim_last: Array = [null, null]
var tint: MeshInstance3D
var sky: Environment
var stand_board: Node3D
var tv_clips: Array = []
var tv_at := -1
var tv_player: VideoStreamPlayer
var tv_view: SubViewport
var tv_status: Label3D
var tv_speed_at := 2
var tv_extra := 0.0
var tv_cycle := 0.0
var tv_online := ""          # id of the video the server is showing to the whole room
var tv_loaded := ""          # id of the video file the player has open
var tv_sync_pos := 0.0
var tv_sync_at := 0
var tv_sync_paused := true
var tv_sync_speed := 1.0
var tv_download: HTTPRequest
var tv_wait := ""            # what the screen says while the server works
const TV_SPEEDS := [0.25, 0.5, 1.0, 1.5, 2.0, 3.0]
var portals: Array = []
var portal_cool := 0.0
var mine_root: Node3D
var monster: Node3D
var monster_eyes: Node3D
var mine_links := {}
var cave_holes: Array = []
var lamps_made := 0
var mon_cell := Vector2i(3, 3)
var mon_goal := Vector2i(1, 1)
var mon_next := Vector2i(3, 3)
var mon_chase := false
var mon_wait := 0.0
var mon_stun := 0.0
var mon_scare := 0.0
var scare_face: Node3D
var scare_voice: AudioStreamPlayer
var mon_think := 0.0
var mon_grace := 0.0
var mon_beat := 0.0
var mall_items: Array = []
var slide_segs: Array = []
var mole_table: Node3D
var mole_nodes: Array = []
var mole_up: Array = []
var mole_label: Label3D
var mole_time := 0.0
var mole_next := 0.0
var mole_score := 0
var hoop_ring := Vector3.ZERO
var hoop_label: Label3D
var hoop_balls: Array = []
var hoop_score := 0
var stand_coins: Label3D
var stand_dev: Dictionary
var stand_tabs: Array = []
var stand_sliders: Array = []
var mod_buttons := {}
var mod_pages: Array = []
var swim_fast := false
var coins := 0
var last_daily := ""
var daily_note := false
var tv_clip := ""
var tv_poll := 0.0
var hands_dressed := false
var developer_codes: Array = []
var stand_tab := 0
var stand_cells: Array = []
var pull_tags: Array = []
var sun_light: DirectionalLight3D
var dev_room: Node3D
var tv_screen: MeshInstance3D
var tv_label: Label3D
var fridge_door: Node3D
var fridge_open := false
var foods: Array = []
var grips := [0.0, 0.0]
var foods_eaten := 0
var food_note := 0.0
var food_text := ""
const VOICE_RATE := 12000.0
var roster_rows: Array = []
var roster_ids: Array = []
var roster_mic: Label3D
var muted_ids := {}
var reported_ids := {}
var speaking := {}
var voice_on := true
var mic_capture: AudioEffectCapture
var mic_player: AudioStreamPlayer
var mic_granted := false
var voice_sum := 0.0
var voice_count := 0
var voice_phase := 0.0
var voice_out := PackedFloat32Array()
var voice_hang := 0.0
var board_clock := 0.0
var tags_total := 0
var rounds_won := 0
var rounds_played := 0
var stand_swatch: MeshInstance3D
var stand_node: Node3D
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
var rgb := [6, 1, 0]        # each 0-9, like a colour code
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
# the school lab and the sky map
var lab_pcs: Array = []
var lab_fs: Dictionary = {}
var lab_ray: Array = []              # only used by test.gd
var lab_aim := [-1, -1]
var lab_pull := [false, false]
var lab_beam := [false, false]
var thermals: Array = []
var sky_rings: Array = []
var ring_cool := 0.0
var flap_cool := 0.0
var flap_dist := 0.0
var wing_g := false
var wing_t := false
var wing_prev := "off"
const WING_BONES := 6
const WING_BASES := [["WHITE", Color(0.98, 0.96, 0.9)], ["GOLD", Color(1.0, 0.82, 0.35)], ["BLACK", Color(0.1, 0.1, 0.13)], ["RED", Color(0.9, 0.12, 0.12)],
	["BLUE", Color(0.3, 0.55, 1.0)], ["PINK", Color(1.0, 0.6, 0.8)], ["GREEN", Color(0.35, 0.85, 0.4)], ["RAINBOW", Color.WHITE]]
const WING_TIPS := [["SAME", Color.WHITE], ["WHITE", Color(0.98, 0.96, 0.9)], ["GOLD", Color(1.0, 0.8, 0.2)], ["BLACK", Color(0.08, 0.08, 0.1)],
	["RED", Color(0.9, 0.1, 0.1)], ["BLUE", Color(0.3, 0.6, 1.0)], ["PINK", Color(1.0, 0.45, 0.75)], ["RAINBOW", Color.WHITE]]
var wing_hue := 0
var wing_tip := 0
var wing_glow := false
const CAM_MODES := ["SELFIE", "FIRST PERSON", "THIRD PERSON"]
var cam_on := false
var cam_node: Node3D
var cam_view: SubViewport
var cam_eye: Camera3D
var cam_avatar: Node3D
var cam_held := -1
var cam_mode := 0
var cam_fov := 80
var cam_smooth := 4
var cam_flip := false
var cam_yaw := 0.0
var cam_tabs: Array = []
var cam_fov_label: Label3D
var cam_smooth_label: Label3D
var cam_status: Label3D
var cam_rec_key: MeshInstance3D
var cam_rec := false
var cam_file: FileAccess
var cam_sizes: Array = []
var cam_clock := 0.0
var cam_started := 0
var cam_path := ""
var cam_note := ""
var cam_gap := 0.0
var cam_off := Transform3D.IDENTITY
var cam_shown := -1
var cam_shown_rec := false
var cam_note_time := 0.0
var cam_worn_key := ""
# wings
var wings_on := false
var wings_root: Node3D
var wing_rigs: Array = []
var wing_stroke := 0.0
var wing_mode := "off"
var wing_force := ""                 # only used by test.gd
var wing_flap := 0.0
var wing_spread := 0.6
var wing_bank := 0.0
var wing_last_rel: Array = [null, null]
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
var win: Node3D
var win_at := Vector2(0.2, 1.35)
var win_open := true
var dragging := -1
var drag_grab := Vector2.ZERO
var caps := false
var task_button: MeshInstance3D
var task_label: Label3D
var clock_label: Label3D
var win_min := false
var start_menu: Node3D
var start_open := false
var start_items: Array = []
var start_avatar: MeshInstance3D
var start_name: Label3D
var tv_title := ""
var tv_id := ""
var clicking := [false, false]
var trigger := [0.0, 0.0]
var hot: Array = []           # clickable areas on the screen
var window_back: MeshInstance3D
var window_title: Label3D
var owned: Array = []        # claimed at the store
var tutorial_done := false
var area := Area.FOREST
var last_good := Vector3.ZERO
var music: AudioStreamPlayer
var tracks := {}
var track := ""
var vessel_done := false
var menu_panels := {}
var menu_board: Node3D        # every menu panel hangs off this
var menu_placed := false
var aims: Array[XRController3D] = []
var beams: Array[Node3D] = []
var dots: Array[Node3D] = []
var pulls := [true, true]     # trigger state last frame, for the laser
var hovered := [null, null]
var sliders: Array = []
var swatch: MeshInstance3D
var menu_name: Label3D
var player_code := ""
var net: Node
var server_url := ""
var online := false           # joined a room
var my_id := 0
var host_id := 0
var remotes := {}             # id -> {root, skin, hands, data, to}
var sent_at := 0
var net_note := ""
var woke := false
var retry := 0.0             # seconds until we try the server again
var moderator := false        # the server accepted the mod key
var developer := false        # typed the developer phrase
var mod_menu: Node3D
var mod_status: Label3D
var set_menu: Node3D
var hearts := 3
var sanity := 100
var sanity_clock := 0.0
var sanity_acc := 0.0
var horror_hurt := 0.0
var horror_heal := 0.0
var horror_dead := 0.0
var horror_lock := Vector3.ZERO
var gore_on := true
var gore_root: Node3D
var gore_pieces: Array = []
var mimic: Node3D
var mimic_cat: Node3D
var mimic_true: Node3D
var mimic_head: Node3D
var mimic_state := 0
var horror_built := false
var mic_talk := 0.0
var mic_level := 0.0
var mic_state := ""
var horror_noise: FastNoiseLite
var mimic_gaze := 0.0
var mimic_kill := 0.0
var mimic_black := false
var boss_built := false
var boss_tree: Node3D
var boss_mat: StandardMaterial3D
var boss_body: StaticBody3D
var boss_gun: Node3D
var boss_muzzle: Node3D
var boss_held := -1
var boss_fire := 0.0
var boss_hp := BOSS_HP
var boss_phase := 0
var boss_flash := 0.0
var boss_dead_t := 0.0
var boss_hud: Node3D
var boss_fill: MeshInstance3D
var boss_label: Label3D
var boss_note: Label3D
var boss_hp_fill: MeshInstance3D
var boss_hp_label: Label3D
var boss_note_t := 0.0
var boss_dead_p := 0.0
var player_hp := 100.0
var hp_clock := 0.0
var disaster_clock := 6.0
var disasters: Array = []
var boss_hearts: Array = []
var mini: Node3D
var mini_talk: Label3D
var mini_state := 0
var mini_held := -1
var mini_side := 1.0
var mini_say_t := 0.0
var mini_idle_t := 10.0
var mini_cool := 0.0
var mini_spot := Vector3(0.35, 0.0, 0.15)
var mini_wander := 1.0
var mini_step := 0.0
var mini_last_vy := 0.0
var mini_hand_last: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]
var mini_anim := ""
var mini_anim_t := 0.0
var mini_anim_len := 0.5
var mini_pose := ""
var mini_still := 0.0
var mini_greet_t := 0.0
var mini_turn_acc := 0.0
var mini_last_yaw := 0.0
var mini_swing := 0.0
var mini_halo: Node3D
var mini_ang := 0.0
var mini_ang_v := 0.0
var mini_pivot_last := Vector3.ZERO
var mini_fall := 0.0
var mini_last_pos := Vector3.ZERO
var mini_trail_t := 0.0
var say_menu: Node3D
var say_label: Label3D
var say_text := ""
var say_a_down := [false, false]
var heart_clock := 8.0
var mimic_chase_clock := 0.0
var mimic_goal := Vector3.ZERO
var mimic_wait := 0.0
var mimic_unseen := 99.0
var mimic_enabled := true
var gore_splats := 0
var gore_wave: MeshInstance3D
var gore_wave_t := 0.0
var gore_pool: MeshInstance3D
var gore_pool_t := 0.0
var gore_screen: Node3D
var wound_level := 0
var warn_gore: Label3D
var horror_flash := 0.0
var horror_zones: Array = []
var horror_hud: Node3D
var horror_hearts: Array = []
var horror_fill: MeshInstance3D
var horror_text: Label3D
var horror_flash_quad: MeshInstance3D
var horror_note: Label3D
var mod_tab := 0
var mod_row := 0
var mod_data: Array = []
var mod_rows: Array = []
var mod_tabs: Array = []
var mod_bar: MeshInstance3D
var mod_telemetry: Label3D
var mod_scan: MeshInstance3D
var mod_ring: Node3D
var mod_fps_bar: MeshInstance3D
var mod_hold := 0.0
var mod_first := true
var mod_trig := false
var mod_clock := 0.0
var mod_yaw := 0.0
var set_labels := {}
var music_level := 6
var master_level := 10
var haptics_on := true
var gun := ""
var low_gravity := false
var held := [false, false, false, false]    # Y button, trigger, left menu button, X button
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
	skin = Cats.fur_material(_my_colour())
	_make_sounds()
	build_root = self
	music = AudioStreamPlayer.new()
	for title in ["menu", "vessel", "forest", "city", "tag", "credits", "boss"]:
		var song: AudioStreamOggVorbis = load("res://music/%s.ogg" % title)
		song.loop = true
		tracks[title] = song
	_audio_levels()
	add_child(music)
	_build_world()
	_build_stump()
	_build_dev_room()
	_build_player()
	_build_bots()
	_build_menu()
	_build_mod_menu()
	_build_set_menu()
	_build_say_menu()
	net = Net.new()
	add_child(net)
	net.received.connect(_on_message)
	net.dropped.connect(_on_dropped)
	_find_server()
	_apply_settings()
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
		music_level = clampi(int(file.get_value("player", "music", 6)), 0, 10)
		master_level = clampi(int(file.get_value("player", "volume", 10)), 0, 10)
		haptics_on = bool(file.get_value("player", "haptics", true))
		gore_on = bool(file.get_value("player", "gore", true))
		worn = Array(file.get_value("player", "worn", []))
		bot_count = maxi(int(file.get_value("player", "bot_command", 0)), 0)
		owned = Array(file.get_value("player", "owned", worn.duplicate()))
		tutorial_done = bool(file.get_value("player", "tutorial_done", false))
		tags_total = int(file.get_value("player", "tags_total", 0))
		rounds_won = int(file.get_value("player", "rounds_won", 0))
		rounds_played = int(file.get_value("player", "rounds_played", 0))
		vessel_done = bool(file.get_value("player", "vessel_done", false))
		player_code = str(file.get_value("player", "player_code", ""))
		coins = int(file.get_value("player", "coins", 0))
		last_daily = str(file.get_value("player", "last_daily", ""))
	if player_code.length() != 6:
		player_code = ""
		for i in 6:
			player_code += "ABCDEFGHJKLMNPQRSTUVWXYZ23456789"[randi_range(0, 31)]
	_whitelist()
	_daily()

# developers are whoever is listed in developers.txt: there is no command to become one
func _whitelist() -> void:
	developer_codes.clear()
	if FileAccess.file_exists("res://developers.txt"):
		for line in FileAccess.get_file_as_string("res://developers.txt").split("\n"):
			var entry := line.strip_edges().to_upper()
			if entry != "" and not entry.begins_with("#"):
				developer_codes.append(entry.split(" ")[0])
	developer = player_code.to_upper() in developer_codes
	if developer and not "ADMIN" in owned:
		owned.append("ADMIN")
	if developer and not "MINI ME" in owned:
		owned.append("MINI ME")

# 100 free coins once a day: the only way to earn them
func _daily() -> void:
	var today := Time.get_date_string_from_system()
	if last_daily != today:
		last_daily = today
		coins += 100
		daily_note = true

func _coins_text() -> String:
	return "INFINITE" if developer else str(coins)

func _buy(item: String) -> void:
	if item in owned:
		_say("You already own the %s." % item)
		return
	var price: int = PRICES.get(item, 0)
	if developer or coins >= price:
		if not developer:
			coins -= price
		owned.append(item)
		_say("Bought the %s!" % item)
		_play("click", camera.global_position)
		_buzz(0, 0.8, 0.12)
		_buzz(1, 0.8, 0.12)
		_press("wear", item)
	else:
		_say("Not enough coins for the %s (%d needed)." % [item, price])
		_buzz(0, 0.4, 0.2)
	_apply_settings()

func _code() -> String:
	return "%d%d%d" % rgb

func _set_code(code: String) -> void:
	if code.length() == 3 and code.is_valid_int():
		for i in 3:
			rgb[i] = int(code[i])

func _my_colour() -> Color:
	return Color(rgb[0] / 9.0, rgb[1] / 9.0, rgb[2] / 9.0)

# things that cannot be worn together
func _group(item: String) -> Array:
	if item in HATS:
		return HATS
	if item in EYEWEAR:
		return EYEWEAR
	if item in HANDGEAR:
		return HANDGEAR
	return []

func _apply_settings() -> void:
	if not developer:
		owned.erase("ADMIN")
		worn.erase("ADMIN")
		owned.erase("MINI ME")
		worn.erase("MINI ME")
	elif not "ADMIN" in owned:
		owned.append("ADMIN")
	skin.albedo_color = INFECTED if player_it else _my_colour()
	var index := PAGES.find(page)
	window_title.text = WINDOWS[index]
	win.visible = win_open and not win_min
	start_menu.visible = start_open
	start_name.text = player_name
	start_avatar.material_override = _flat(_my_colour())
	task_button.visible = win_open
	task_label.text = WINDOWS[index] if win_open else ""
	clock_label.text = "%02d:%02d" % [Time.get_time_dict_from_system().hour, Time.get_time_dict_from_system().minute]
	var console := page == "CMD"
	window_back.material_override = _flat(Color(0.02, 0.02, 0.02) if console else Color(0.93, 0.92, 0.86))
	screen_text.modulate = Color(0.85, 0.9, 0.85) if console else Color(0.05, 0.05, 0.08)
	match page:
		"ROOM":
			var now := "PRIVATE %s" % room_code if private_lobby else "PUBLIC"
			screen_text.text = "ROOM: %s\n\nTYPE A 4 LETTER CODE\nCODE: %s\nENTER = PRIVATE ROOM\nOPTION 1 = PUBLIC\n\nYOUR PLAYER CODE: %s\n%s\nCOINS: %s (100 FREE EVERY DAY)" % [now, typed, player_code, _room_status(), _coins_text()]
		"NAME":
			screen_text.text = "NAME: %s_\n\nTYPE YOUR NAME\nDEL = ERASE" % player_name
		"COLOUR":
			screen_text.text = "RED %d   GREEN %d   BLUE %d\n\nOPTION 1 / 2 / 3 PICKS\nRED / GREEN / BLUE\nTHEN PRESS 0 TO 9\n\nCHANGING: %s" % [rgb[0], rgb[1], rgb[2], ["RED", "GREEN", "BLUE"][channel]]
		"MODE":
			screen_text.text = "MODE: %s\n\nOPTION 1 = TAG\nOPTION 2 = INFECTION\nOPTION 3 = CASUAL\n\nWALK OUTSIDE TO START\nWATER PARK: type MAP PARK\nin the command prompt" % MODES[mode]
		"TURN":
			screen_text.text = "TURNING: %s\n\nRIGHT THUMBSTICK\nOPTION 1 = SNAP\nOPTION 2 = SMOOTH\nOPTION 3 = OFF" % TURNS[turn_mode]
		"MOVEMENT":
			screen_text.text = "HAND TRACKING: %s\n\nOPTION 1 = ON\nOPTION 2 = OFF\nENTER = SWITCH\n\nOFF NEEDS CONTROLLERS" % ("ON" if use_hands else "OFF")
	if page == "CMD":
		screen_text.text = "\n".join(PackedStringArray(cmd_log.slice(maxi(cmd_log.size() - 7, 0)))) + "\nC:\\> " + (cmd_line if cmd_line.length() < 30 else "…" + cmd_line.right(28)) + "_"
	if page == "CREDITS":
		screen_text.text = "CLAUDE TAG  version %d\n\nGame made by Claude (Anthropic)\nfor AcidCat44\nMusic and mockups: AcidCat44\n\nMade with Godot. Unofficial fan\ngame, not tied to Gorilla Tag." % version
	if menu_name:
		menu_name.text = player_name
		swatch.material_override = _flat(_my_colour())
		for k in 3:
			sliders[k].handle.position.x = -0.2 + rgb[k] / 9.0 * 0.62
	if stand_node:
		stand_swatch.material_override = _flat(_my_colour())
		for k in 3:
			stand_sliders[k].handle.position.x = -0.4 + rgb[k] / 9.0 * 0.8
	_stand_refresh()
	if online:
		net.send({"t": "look", "name": player_name, "colour": _code(), "worn": worn})
	for label in code_texts:
		label.text = "YOUR CODE: %s" % _code()
	for cat in [preview] + mirrors:
		cat.get_node("Tag").text = player_name
		_dress(cat, worn)
	for h in hands:
		_dress_paw(h, worn)
	var file := ConfigFile.new()
	file.set_value("player", "name", player_name)
	file.set_value("player", "code", _code())
	file.set_value("player", "mode", mode)
	file.set_value("player", "turn", turn_mode)
	file.set_value("player", "hands", use_hands)
	file.set_value("player", "music", music_level)
	file.set_value("player", "volume", master_level)
	file.set_value("player", "haptics", haptics_on)
	file.set_value("player", "gore", gore_on)
	file.set_value("player", "worn", worn)
	file.set_value("player", "bot_command", mini(bot_count, 20))     # huge numbers are not reloaded
	file.set_value("player", "owned", owned)
	file.set_value("player", "coins", coins)
	file.set_value("player", "last_daily", last_daily)
	file.set_value("player", "tutorial_done", tutorial_done)
	file.set_value("player", "tags_total", tags_total)
	file.set_value("player", "rounds_won", rounds_won)
	file.set_value("player", "rounds_played", rounds_played)
	file.set_value("player", "vessel_done", vessel_done)
	file.set_value("player", "player_code", player_code)
	file.save("user://settings.cfg")

func _press(action: String, value: Variant) -> void:
	if action.begins_with("say"):
		_say_press(action, value)
		return
	match action:
		"camtoggle": _toggle_camera()
		"cambring":
			if cam_on:
				_camera_bring()
			else:
				_toggle_camera()
		"set": _setting(str(value))
		"camview": cam_mode = int(value)
		"camfov": cam_fov = clampi(cam_fov + int(value), 40, 110)
		"camsmooth": cam_smooth = clampi(cam_smooth + int(value), 0, 10)
		"camflip": cam_flip = not cam_flip
		"camrec": _cam_record_toggle()
		"camphoto": _cam_photo()
		"page":
			page = value
			win_open = true
			win_min = false
			start_open = false
		"startmenu":
			start_open = not start_open
		"togglewin":
			if not win_open:
				win_open = true
				win_min = false
			else:
				win_min = not win_min
		"logoff":
			win_open = false
			win_min = false
		"poweroff":
			_command("exit")
		"caps":
			caps = not caps
		"arrow":
			win_open = true
			page = PAGES[posmod(PAGES.find(page) + value, PAGES.size())]
		"mole":
			mole_time = 30.0
			mole_score = 0
			mole_next = 0.5
		"caves":
			_say("You climb down the hole into the caves...")
			_teleport(CAVE_AT + CAVE_SPAWN)
		"gostump":
			_teleport(STUMP_AT + Vector3(0, HIGH + 0.75, 0))
		"labpower":
			_lab_press(int(value))
		"goskystart":
			_teleport(SKYLANDS_AT + SKYLANDS_SPAWN)
		"mine":
			_say("You slide down a shaft into the mines...")
			_teleport(Vector3(CAVE_AT.x, MINE_Y + 0.75, 0) + _cell_centre(MINE_CELLS[int(value)]) + Vector3(0, 0, 2.4))
			mon_grace = 6.0
		"cave_hole":
			var hole: Vector3 = cave_holes[int(value)]
			_teleport(CAVE_AT + hole - hole.normalized() * 3.2 + Vector3(0, 0.75, 0))
		"cave_exit":
			_teleport(CAVE_AT + CAVE_SPAWN)
		"need":
			_say("Buy the %s at the Nice Kitten Store in the mall: pull its tag (%d coins)." % [value, PRICES.get(value, 0)])
		"wear":
			if not value in owned:
				return
			if value in worn:
				worn.erase(value)
			else:
				for other in _group(value):
					worn.erase(other)
				worn.append(value)
		"letter":
			if page == "COLOUR" and value.is_valid_int():
				rgb[channel] = int(value)
				channel = (channel + 1) % 3
			elif page == "CMD" and cmd_line.length() < 120:
				cmd_line += value if caps else value.to_lower()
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
		"buy":
			_buy(value)
		"stab":
			stand_tab = value
		"devroom":
			if developer:
				_enter_dev()
		"finish_tutorial":
			tutorial_done = true
			_enter_game()
		"menu_play":
			_ensure_name()
			_after_menu()
		"menu_vessel":
			_show_menu("name")
		"menu_warn":
			_show_menu("warning")
			_set_text()
		"menu_horror":
			_ensure_name()
			_show_menu("title")
			_hide_lasers()
			_horror_build_once()
			_teleport(HORROR_AT + HORROR_SPAWN)
			_horror_start()
		"vletter":
			if player_name.length() < 12:
				player_name += value
		"vdelete":
			player_name = player_name.left(-1)
		"vnext":
			_ensure_name()
			if value == "colour":
				_show_menu("colour")
			else:
				vessel_done = true
				_show_menu("title")
		"vback":
			_show_menu("title")
		"mod":
			_mod(value)
		"modtab":
			_mod_tab(value)
			_mod_text()
		"dev_mods":
			_toggle_mods()
		"mic":
			voice_on = not voice_on
			_roster()
		"rmute":
			if value >= 1 and value <= roster_ids.size():
				_mute_id(roster_ids[value - 1])
		"rgift":
			if value >= 1 and value <= roster_ids.size():
				_gift_id(roster_ids[value - 1])
		"rreport":
			if value >= 1 and value <= roster_ids.size():
				_report_id(roster_ids[value - 1])
		"fridge":
			fridge_open = not fridge_open
			fridge_door.rotation.y = deg_to_rad(105.0) if fridge_open else 0.0
		"tvopen":
			if tv_id != "":
				OS.shell_open("https://www.youtube.com/watch?v=" + tv_id)
		"tvpaste":
			_tv_paste(true)
		"tvplay":
			if tv_online != "":
				net.send({"t": "tvctl", "a": "play"})
			else:
				_tv_play()
		"tvpause":
			if tv_online != "":
				net.send({"t": "tvctl", "a": "pause"})
			elif tv_player.stream != null:
				tv_player.paused = true
				_tv_status()
		"tvfast":
			tv_speed_at = mini(tv_speed_at + 1, TV_SPEEDS.size() - 1)
			if tv_online != "":
				net.send({"t": "tvctl", "a": "speed", "v": TV_SPEEDS[tv_speed_at]})
			_tv_status()
		"tvslow":
			tv_speed_at = maxi(tv_speed_at - 1, 0)
			if tv_online != "":
				net.send({"t": "tvctl", "a": "speed", "v": TV_SPEEDS[tv_speed_at]})
			_tv_status()
		"tvnext":
			if tv_online != "":
				net.send({"t": "tvctl", "a": "seek", "v": _tv_target() + 30.0})
			elif not tv_clips.is_empty():
				_tv_load(tv_at + 1)
		"tvprev":
			if tv_online != "":
				net.send({"t": "tvctl", "a": "seek", "v": 0.0})
			elif not tv_clips.is_empty():
				_tv_load(tv_at - 1)
		"tvclear":
			if tv_online != "":
				net.send({"t": "tvctl", "a": "clear"})
			tv_online = ""
			tv_loaded = ""
			tv_wait = ""
			tv_player.stop()
			tv_player.stream = null
			tv_view.render_target_update_mode = SubViewport.UPDATE_DISABLED
			tv_id = ""
			tv_screen.material_override = _flat(Color(0.03, 0.03, 0.08))
			tv_label.text = "TV\n\nCOPY A YOUTUBE LINK\nit loads here by itself\n(or press PASTE)"
			_tv_status()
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
			_connect()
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
		"goto":
			match value:
				"beach": _teleport(BEACH + Vector3(14, 0.75, 12))
				"city": _teleport(Vector3(-ARENA - 6.0, HIGH + 0.75, 0))
				"caves": _teleport(CAVE_AT + CAVE_SPAWN)
				"school": _teleport(SCHOOL_AT + SCHOOL_SPAWN)
				"sky":
					if developer:
						_teleport(SKYLANDS_AT + SKYLANDS_SPAWN)
					else:
						_say("The Sky is a developer map.")
				_: _teleport(STUMP_AT + Vector3(0, HIGH + 0.75, 0))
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
			_say("MAP [park/forest/mall/caves] - travel")
			_say("VOICE [on/off] - microphone for voice chat")
			_say("MUTE / UNMUTE / REPORT [name] - for players")
			_say("TV [youtube link] - show a video on the dev room TV")
			_say("CAMERA - take out the camera tablet (photos and videos)")
			_say("HELP - show this list")
		"exit":
			_say("Goodbye!")
			if can_quit:
				get_tree().quit()
		"voice":
			voice_on = rest != "off"
			_say("Voice chat: %s" % ("on" if voice_on else "off"))
			_roster()
		"mute", "unmute":
			var target := _find_remote(rest)
			if target == 0:
				_say("No player with that name. Use: %s NAME" % words[0].to_upper())
			elif (words[0] == "mute") != muted_ids.has(target):
				_mute_id(target)
				_say("%s: %s" % [words[0].to_upper(), rest])
		"report":
			var target := _find_remote(rest)
			if target == 0:
				_say("No player with that name. Use: REPORT NAME")
			else:
				_report_id(target)
		"camera", "cam":
			_toggle_camera()
			_say("Camera: %s" % ("out" if cam_on else "away"))
		"tv":
			var id := _video_id(line.strip_edges().substr(2).strip_edges())
			if id == "":
				_say("Use: TV <youtube link>")
			else:
				_load_tv(id)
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
		"map":
			var places := {"caves": "caves", "cave": "caves", "mines": "caves", "park": "beach", "beach": "beach", "forest": "forest", "mall": "city", "city": "city", "school": "school", "lab": "school", "sky": "sky"}
			if words.size() == 2 and places.has(words[1]):
				_press("goto", places[words[1]])
				_say("Going to the %s." % words[1])
			else:
				_say("Use: MAP PARK, FOREST, MALL, CAVES or SCHOOL")
		"modkey":
			if online and words.size() == 2:
				net.send({"t": "modkey", "key": words[1]})
				_say("Checking...")
				cmd_log[-2] = "C:\\> MODKEY ********"
			else:
				_say("Join a server first.")
		"credits":
			page = "CREDITS"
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
	check.timeout = 25.0
	add_child(check)
	check.request_completed.connect(func(result: int, status: int, _headers, body: PackedByteArray):
		check.queue_free()
		if result != HTTPRequest.RESULT_SUCCESS:
			_finish_update("Could not reach GitHub (error %d). Is Wi-Fi on?" % result)
		elif status != 200:
			_finish_update("GitHub said %d. Try again soon." % status)
		else:
			_on_latest(result, status, body.get_string_from_utf8()))
	var asking := check.request("https://api.github.com/repos/%s/releases/latest" % REPO, ["Accept: application/vnd.github+json", "User-Agent: ClaudeTag"])
	if asking != OK:
		check.queue_free()
		_finish_update("Could not connect (%d)." % asking)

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
	var path := ProjectSettings.globalize_path("user://ClaudeTag-update.apk")
	DirAccess.remove_absolute(path)
	download = HTTPRequest.new()
	download.download_file = "user://ClaudeTag-update.apk"
	download.timeout = 600.0
	add_child(download)
	download.request_completed.connect(func(done: int, code: int, _headers, _body):
		download.queue_free()
		_downloaded(done, code, url, path))
	var asking := download.request(url, ["User-Agent: ClaudeTag"])
	if asking != OK:
		download.queue_free()
		_finish_update("Download failed (%d). Try again." % asking)

# the file is a real APK (they start with "PK"), so open the installer on it
func _downloaded(done: int, code: int, url: String, path: String) -> void:
	if done != HTTPRequest.RESULT_SUCCESS or code != 200:
		_finish_update("Download failed (error %d, HTTP %d). Try again." % [done, code])
		return
	var file := FileAccess.open(path, FileAccess.READ)
	var size := file.get_length() if file else 0
	var magic := file.get_buffer(2).get_string_from_ascii() if file and size > 2 else ""
	if size < 1000000 or magic != "PK":
		_finish_update("The download was not a game file. Try again.")
		return
	_say("Downloaded %d MB." % (size / 1000000))
	if can_quit and OS.shell_open("file://" + path) == OK:
		_finish_update("Allow the install when asked.\nNothing? Open the Quest browser\nand go to the GitHub releases page.")
	elif can_quit and OS.shell_open(url) == OK:
		_finish_update("Opened the download in your browser.\nInstall it from your Downloads.")
	else:
		_finish_update("Saved. Could not open the installer.")

# ---------- mouse ----------

func _move_cursor(to: Vector2) -> void:
	cursor_at = Vector2(clampf(to.x, -SCREEN_W / 2.0 + 0.01, SCREEN_W / 2.0 - 0.01), clampf(to.y, SCREEN_Y - SCREEN_H / 2.0 + 0.09, SCREEN_Y + SCREEN_H / 2.0 - 0.01))
	cursor.position = Vector3(cursor_at.x, cursor_at.y, 0.035)

func _click() -> void:
	if start_open:
		for entry in start_items:
			if entry.rect.has_point(cursor_at):
				start_open = false
				_press(entry.action, entry.value)
				_play("click", cursor.global_position)
				return
		var menu_rect := Rect2(start_menu.position.x - 0.5, start_menu.position.y - 0.45, 1.0, 0.9)
		if menu_rect.has_point(cursor_at):
			return
		start_open = false
		_apply_settings()
	if win_open and not win_min and Rect2(win_at - Vector2(WIN_W, WIN_H) / 2.0, Vector2(WIN_W, WIN_H)).has_point(cursor_at):
		if cursor_at.distance_to(_close_at()) < 0.03:
			win_open = false
			win_min = false
			_apply_settings()
			_play("click", cursor.global_position)
		elif cursor_at.distance_to(_close_at() - Vector2(0.11, 0)) < 0.03:
			win_min = true
			_apply_settings()
			_play("click", cursor.global_position)
		return                      # clicks on the window do not reach the desktop
	for area_box in hot:
		if area_box.rect.has_point(cursor_at):
			_press(area_box.action, area_box.value)
			_play("click", cursor.global_position)
			return

func _place_window() -> void:
	win_at = Vector2(clampf(win_at.x, -SCREEN_W / 2.0 + WIN_W / 2.0, SCREEN_W / 2.0 - WIN_W / 2.0),
		clampf(win_at.y, SCREEN_Y - SCREEN_H / 2.0 + 0.09 + WIN_H / 2.0, SCREEN_Y + SCREEN_H / 2.0 - WIN_H / 2.0))
	win.position = Vector3(win_at.x, win_at.y, 0.0)

# rest a paw on the mouse pad to steer, trigger (or pinch) to click; hold it on a title bar to drag
func _check_mouse() -> void:
	for i in 2:
		var local := pad.to_local(hands[i].global_position)
		var on_pad: bool = hands[i].visible and absf(local.x) < 0.3 and absf(local.y) < 0.25 and absf(local.z) < 0.16
		var pressed: bool = on_pad and trigger[i] > 0.6
		if on_pad:
			var x := clampf(local.x / 0.24, -1.0, 1.0)
			var y := clampf(local.y / 0.19, -1.0, 1.0)
			mouse.position = Vector3(x * 0.19, y * 0.14, 0.035)
			_move_cursor(Vector2(x * (SCREEN_W / 2.0 - 0.02), SCREEN_Y + y * (SCREEN_H / 2.0 - 0.05)))
			if pressed and not clicking[i]:
				_buzz(i, 0.5, 0.04)
				if win_open and not win_min and not start_open and _title_rect().has_point(cursor_at):
					dragging = i
					drag_grab = win_at - cursor_at
				else:
					_click()
		if dragging == i:
			if pressed:
				win_at = cursor_at + drag_grab
				_place_window()
			else:
				dragging = -1
		clicking[i] = pressed

func _make_sounds() -> void:
	sounds = {
		"grass": _noise(0.12, 0.12, 0.0),
		"wood": _noise(0.09, 0.3, 180.0),
		"click": _noise(0.04, 0.8, 900.0),
		"tag": _noise(0.35, 0.05, 440.0),
		"rock": _noise(0.07, 0.6, 320.0),
		"splash": _noise(0.4, 0.15, 0.0),
		"munch": _noise(0.18, 0.35, 140.0),
		"scream": _scream(),
		"startup": _chime(),
		"flap": _flap(),
		"gore": _gore(),
		"brick": _noise(0.08, 0.5, 260.0),
	}

# a harsh rising screech with a deep boom underneath, for the monster
func _scream() -> AudioStreamWAV:
	var rate := 22050
	var seconds := 1.7
	var count := int(seconds * rate)
	var data := PackedByteArray()
	data.resize(count * 2)
	var phase_a := 0.0
	var phase_b := 0.0
	var grit := 0.0
	for i in count:
		var s := float(i) / rate
		var pitch := 520.0 + 700.0 * minf(s / 0.5, 1.0) + sin(s * 38.0) * 90.0
		phase_a += TAU * pitch / rate
		phase_b += TAU * pitch * 1.507 / rate
		grit = lerp(grit, randf_range(-1.0, 1.0), 0.5)
		var voice := sin(phase_a) + 0.8 * sin(phase_b) + grit * 0.9
		voice = clampf(voice * 2.6, -1.0, 1.0)
		var boom := sin(TAU * (60.0 - 25.0 * minf(s, 1.0)) * s) * exp(-s * 2.5) * 1.2
		var envelope := 1.0 if s < 1.1 else pow(1.0 - (s - 1.1) / 0.6, 1.5)
		var sample := clampf((voice * 0.75 * envelope + boom) * 0.9, -1.0, 1.0)
		data.encode_s16(i * 2, int(sample * 32000))
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = rate
	wav.data = data
	return wav

# a feathery whoosh with a soft thump: the sound of one wing beat
func _flap() -> AudioStreamWAV:
	var rate := 22050
	var count := int(0.38 * rate)
	var data := PackedByteArray()
	data.resize(count * 2)
	var low := 0.0
	for i in count:
		var t := float(i) / rate
		var open := 0.04 + 0.28 * clampf(t / 0.2, 0.0, 1.0)
		low = lerpf(low, randf_range(-1.0, 1.0), open)
		var air := low * sin(PI * clampf(t / 0.34, 0.0, 1.0)) * 1.3
		var thump := sin(TAU * (95.0 - t * 90.0) * t) * exp(-t * 18.0) * 0.55
		var flutter := 0.75 + 0.25 * sin(TAU * 38.0 * t)
		data.encode_s16(i * 2, int(clampf(air * flutter + thump, -1.0, 1.0) * 28000))
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = rate
	wav.data = data
	return wav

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
	if not haptics_on:
		return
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

func _sky() -> void:
	var colour := Color(0.32, 0.45, 0.55)
	var density := 0.015
	var ambient := Color(0.55, 0.6, 0.62)
	if area == Area.SHORE:
		colour = Color(0.78, 0.88, 0.97)
		density = 0.002
		ambient = Color(0.95, 0.95, 1.0)
	if swimming:
		colour = Color(0.08, 0.38, 0.55)
		density = 0.09
	if area == Area.CITY:
		# the city is a night-time atrium under a glass roof full of stars
		colour = Color(0.55, 0.75, 0.95)
		density = 0.003
		ambient = Color(0.85, 0.85, 0.92)
	if area == Area.SCHOOL:
		colour = Color(0.85, 0.88, 0.92)
		density = 0.001
		ambient = Color(1.0, 1.0, 1.0)
	if area == Area.HORROR:
		colour = Color(0.5, 0.76, 1.0)
		density = 0.005
		ambient = Color(1.0, 1.0, 1.0)
	if area == Area.BOSS:
		colour = Color(0.55, 0.76, 1.0) if boss_phase == 0 else Color(1.0, 0.38, 0.34)
		density = 0.0008
		ambient = Color(1.0, 1.0, 1.0) if boss_phase == 0 else Color(1.0, 0.7, 0.7)
	if area == Area.SKYLANDS:
		colour = Color(0.45, 0.7, 1.0)
		density = 0.0012
		ambient = Color(0.9, 0.93, 1.0)
	if area == Area.CAVE and not swimming:
		colour = Color(0.01, 0.01, 0.03)
		density = 0.018
		ambient = Color(0.2, 0.2, 0.3)
	if sun_light:
		sun_light.light_energy = 0.0 if area == Area.CAVE else (0.5 if area == Area.CITY or area == Area.SCHOOL else 0.9)
	sky.background_color = colour
	sky.fog_light_color = colour
	sky.fog_density = density
	sky.ambient_light_color = ambient

func _build_world() -> void:
	var sun := DirectionalLight3D.new()
	sun_light = sun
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
	sky = env
	var world := WorldEnvironment.new()
	world.environment = env
	add_child(world)

	var grass_colour := Color(0.2, 0.36, 0.16)
	# the ground is thick on every side of the pool, so the pool can be a deep hole
	var cx := (POOL_X0 + POOL_X1) / 2.0
	_block(Vector3((-ARENA + POOL_X0) / 2.0, -2.0, 0), Vector3(POOL_X0 + ARENA, 4, ARENA * 2), grass_colour, 0.0, "grass")
	_block(Vector3((POOL_X1 + ARENA) / 2.0, -2.0, 0), Vector3(ARENA - POOL_X1, 4, ARENA * 2), grass_colour, 0.0, "grass")
	_block(Vector3(cx, -2.0, (-ARENA + POOL_Z0) / 2.0), Vector3(POOL_X1 - POOL_X0, 4, POOL_Z0 + ARENA), grass_colour, 0.0, "grass")
	_block(Vector3(cx, -2.0, (POOL_Z1 + ARENA) / 2.0), Vector3(POOL_X1 - POOL_X0, 4, ARENA - POOL_Z1), grass_colour, 0.0, "grass")
	_build_pool()
	for hill in HILLS:
		var shape := SphereShape3D.new()
		shape.radius = HILL_R
		var mesh := SphereMesh.new()
		mesh.radius = HILL_R
		mesh.height = HILL_R * 2.0
		mesh.radial_segments = 32
		mesh.rings = 16
		_solid(shape, mesh, Color(0.22, 0.4, 0.18), hill + Vector3(0, HILL_H - HILL_R, 0), 0.0, "grass")
	_build_gazebo()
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
		if _clear_of_features(spot) or spot.distance_to(Vector2(STUMP_AT.x, 0)) < 8.0 or spot.length() < 3.0 or absf(spot.y) < 3.5 or placed.any(func(p): return p.distance_to(spot) < 4.5):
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
		if spot.distance_to(STUMP_AT) < 7.5 or _clear_of_features(Vector2(spot.x, spot.z)):
			continue
		if i % 2 == 0:
			_block(spot + Vector3.UP * 0.4, Vector3(1.6, 0.8, 1.3), Color(0.45, 0.47, 0.47), angle, "rock")
		else:
			_block(spot + Vector3.UP * 0.25, Vector3(3.0, 0.5, 0.5), bark, angle)

# true where a tree or rock would land in the pool or the gazebo
func _clear_of_features(spot: Vector2) -> bool:
	if spot.x > POOL_X0 - 3.0 and spot.x < POOL_X1 + 3.0 and spot.y > POOL_Z0 - 3.0 and spot.y < POOL_Z1 + 3.0:
		return true
	return spot.distance_to(Vector2(GAZEBO_AT.x, GAZEBO_AT.z)) < 6.0

func _build_pool() -> void:
	var cx := (POOL_X0 + POOL_X1) / 2.0
	var cz := (POOL_Z0 + POOL_Z1) / 2.0
	var depth := -POOL_FLOOR
	_block(Vector3(cx, POOL_FLOOR - 0.5, cz), Vector3(POOL_X1 - POOL_X0, 1, POOL_Z1 - POOL_Z0), Color(0.55, 0.6, 0.62), 0.0, "rock")
	# a slope down into the water along the north side
	var run := 6.0
	var tilt := -atan2(depth, run)
	var length := sqrt(run * run + depth * depth)
	var normal := Vector3(0, cos(tilt), sin(tilt))
	var top_middle := Vector3(cx, -depth / 2.0, POOL_Z1 - run / 2.0)
	_ramp(top_middle - normal * 0.2, Vector3(4.0, 0.4, length), tilt, Color(0.8, 0.74, 0.55))
	# stones round the edge
	for k in 9:
		var a := POOL_X0 + 0.7 + k * (POOL_X1 - POOL_X0 - 1.4) / 8.0
		for z in [POOL_Z0 + 0.15, POOL_Z1 - 0.15]:
			if z == POOL_Z1 - 0.15 and absf(a - cx) < 2.4:
				continue
			_block(Vector3(a, 0.12, z), Vector3(1.1, 0.24, 0.5), Color(0.5, 0.5, 0.5), 0.0, "rock")
	var surface := PlaneMesh.new()
	surface.size = Vector2(POOL_X1 - POOL_X0, POOL_Z1 - POOL_Z0)
	var wet := StandardMaterial3D.new()
	wet.albedo_color = Color(0.1, 0.5, 0.8, 0.55)
	wet.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	wet.cull_mode = BaseMaterial3D.CULL_DISABLED
	_mesh(surface, wet, Vector3(cx, POOL_Y, cz), self)
	_text("POOL", Vector3(POOL_X0 - 0.6, 1.4, cz), self, 0.01).rotation.y = -PI / 2.0

# a little shelter with the leaderboard between two of its posts
func _build_gazebo() -> void:
	var g := GAZEBO_AT
	var white := Color(0.88, 0.84, 0.74)
	var red := Color(0.55, 0.2, 0.18)
	_trunk(g, 3.5, 0.25, white)
	for k in 8:
		var a := (k + 0.5) * TAU / 8.0
		_trunk(g + Vector3(sin(a) * 3.1, 0.25, cos(a) * 3.1), 0.12, 3.2, white)
	_trunk(g + Vector3(0, 3.45, 0), 3.7, 0.2, red)
	_cone(3.7, 0.0, 1.5, _material(red), g + Vector3(0, 4.4, 0), self)
	_block(g + Vector3(0, 0.5, 2.2), Vector3(2.4, 0.5, 0.5), Color(0.45, 0.3, 0.18))
	_block(g + Vector3(2.3, 0.5, 0.4), Vector3(0.5, 0.5, 2.0), Color(0.45, 0.3, 0.18))
	_build_roster(g + Vector3(0, 0, -2.45))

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

# distance west of the stump wall, as a world x
func _u(u: float) -> float:
	return -ARENA - u

# a solid sloped plank: its top surface runs from a to b
func _slab(a: Vector3, b: Vector3, width: float, thick: float, c: Color) -> void:
	var dir := (b - a).normalized()
	var body := StaticBody3D.new()
	var tilt := Basis.looking_at(dir, Vector3.UP)
	body.transform = Transform3D(tilt, (a + b) / 2.0 - tilt.y * thick / 2.0)
	body.set_meta("surface", "rock")
	var size := Vector3(width, thick, a.distance_to(b))
	var shape := BoxShape3D.new()
	shape.size = size
	var collision := CollisionShape3D.new()
	collision.shape = shape
	body.add_child(collision)
	var mesh := BoxMesh.new()
	mesh.size = size
	_mesh(mesh, _material(c), Vector3.ZERO, body)
	build_root.add_child(body)

# a glass rail along the edge of an upper floor, with gaps where ramps and bridges join
func _rail(fy: float, side: float, gaps: Array) -> void:
	var from := 1.0
	for gap in gaps + [[CITY_LONG - 1.0, CITY_LONG - 1.0]]:
		if gap[0] > from + 0.2:
			_block(Vector3(_u((from + gap[0]) / 2.0), fy + 0.55, side * 8.15), Vector3(gap[0] - from, 1.1, 0.12), Color(0.55, 0.85, 1.0))
		from = gap[1]

func _shop_sign(words: String, pos: Vector3, turn: float, c: Color, width: float, size := 0.008) -> void:
	var board := Node3D.new()
	board.position = pos
	board.rotation.y = turn
	build_root.add_child(board)
	_panel(board, Vector3.ZERO, Vector3(width, 0.9, 0.08), Color(0.05, 0.03, 0.08))
	for edge in [0.43, -0.43]:
		var strip := BoxMesh.new()
		strip.size = Vector3(width, 0.05, 0.04)
		_mesh(strip, _glow(c), Vector3(0, edge, 0.05), board)
	var label := _text(words, Vector3(0, 0, 0.06), board, size)
	label.modulate = c.lightened(0.45)
	label.outline_modulate = c.darkened(0.5)
	label.outline_size = 10

# one ground-floor shop: partitions, a bright floor, a counter, shelves and a neon name
func _shop(u0: float, side: float, words: String, c: Color) -> void:
	var w := 14.0
	var mid := _u(u0 + w / 2.0)
	var cream := Color(0.9, 0.88, 0.82)
	for edge in [u0, u0 + w]:
		_block(Vector3(_u(edge), 2.4, side * 15.0), Vector3(0.3, 4.8, 14.0), cream, 0.0, "brick")
	_panel(build_root, Vector3(mid, 0.03, side * 15.0), Vector3(w - 0.4, 0.02, 13.8), c.lightened(0.55))
	_block(Vector3(mid, 0.55, side * 11.0), Vector3(w * 0.45, 1.1, 0.7), c.darkened(0.3))
	for k in 3:
		_block(Vector3(mid - 4.0 + k * 4.0, 1.2, side * 21.6), Vector3(3.0, 2.4, 0.6), c.darkened(0.45))
		for row in 3:
			_panel(build_root, Vector3(mid - 4.0 + k * 4.0, 0.6 + row * 0.7, side * 21.2), Vector3(2.6, 0.3, 0.1), c.lightened(0.25 * row))
	_block(Vector3(mid, 4.4, side * 8.0), Vector3(w, 0.8, 0.3), cream, 0.0, "brick")
	_shop_sign(words, Vector3(mid, 4.3, side * 7.75), PI if side > 0 else 0.0, c, 5.0)
	var menu: Array = MENUS.get(words, [])
	for k in menu.size():
		_stock(menu[k], Vector3(mid - 2.4 + k * 1.6, 1.18, side * 11.0))
	var note := _text("ALL FREE\ngrab with GRIP, eat at your mouth", Vector3(mid, 1.75, side * 11.0), build_root, 0.0035)
	note.rotation.y = PI if side > 0 else 0.0

func _build_city() -> void:
	var west := -ARENA - CITY_LONG
	var centre := -ARENA - CITY_LONG / 2.0
	var cream := Color(0.92, 0.9, 0.84)
	var steel := Color(0.35, 0.37, 0.45)
	# floor, outer walls and the invisible lid
	_block(Vector3(centre, -0.5, 0), Vector3(CITY_LONG, 1, CITY_HALF * 2), Color(0.8, 0.78, 0.82), 0.0, "rock")
	_panel(build_root, Vector3(centre, 0.015, 0), Vector3(CITY_LONG - 0.6, 0.02, CITY_HALF * 2 - 0.6), Color(0.86, 0.84, 0.88))
	_block(Vector3(west - 0.5, 8, 0), Vector3(2, 16, CITY_HALF * 2 + 2), cream, 0.0, "brick")
	for side in [-1.0, 1.0]:
		_block(Vector3(centre, 8, side * (CITY_HALF + 0.5)), Vector3(CITY_LONG + 2, 16, 2), cream, 0.0, "brick")
	_barrier(Vector3(centre, 16.8, 0), Vector3(CITY_LONG, 1, CITY_HALF * 2))
	# glass roof on steel trusses
	for k in 12:
		_panel(build_root, Vector3(_u(2.0 + k * 5.5), 15.6, 0), Vector3(0.3, 0.4, CITY_HALF * 2.0), steel)
	for z in [-14.0, -7.0, 0.0, 7.0, 14.0]:
		_panel(build_root, Vector3(centre, 15.6, z), Vector3(CITY_LONG, 0.3, 0.3), steel)
	var glass := StandardMaterial3D.new()
	glass.albedo_color = Color(0.5, 0.75, 1.0, 0.18)
	glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	var pane := BoxMesh.new()
	pane.size = Vector3(CITY_LONG - 1.0, 0.05, CITY_HALF * 2.0)
	_mesh(pane, glass, Vector3(centre, 15.85, 0), build_root)

	# upper floors run along both sides, the concourse stays open in the middle
	for fy in [5.0, 10.0]:
		for side in [-1.0, 1.0]:
			_block(Vector3(centre, fy - 0.2, side * 15.0), Vector3(CITY_LONG, 0.4, 14.0), Color(0.75, 0.74, 0.8), 0.0, "rock")
			_panel(build_root, Vector3(centre, fy + 0.01, side * 15.0), Vector3(CITY_LONG - 0.6, 0.02, 13.4), Color(0.88, 0.86, 0.9))
			_neon(Vector3(centre, fy + 0.05, side * 8.0), Vector3(CITY_LONG - 2.0, 0.05, 0.08), Color(0.2, 0.9, 1.0) if side < 0 else Color(1.0, 0.25, 0.65))
		var names := ["SHOES", "MUSIC", "TOYS", "SPORTS"] if fy < 6.0 else ["BOOKS", "GAMES", "PETS", "CANDY"]
		for k in 4:
			for side in [-1.0, 1.0]:
				var tint := Color.from_hsv(fmod(k * 0.2 + (0.5 if side > 0 else 0.0) + fy * 0.03, 1.0), 0.6, 1.0)
				_shop_sign(names[(k + (2 if side > 0 else 0)) % 4], Vector3(_u(13.0 + k * 14.0), fy + 2.6, side * (CITY_HALF - 0.1)), PI if side > 0 else 0.0, tint, 4.6)
				_panel(build_root, Vector3(_u(13.0 + k * 14.0), fy + 1.0, side * (CITY_HALF - 0.1)), Vector3(8.0, 2.0, 0.1), tint.darkened(0.5))
				_sofa(Vector3(_u(13.0 + k * 14.0), fy, side * 17.0), 0.0 if side > 0 else PI, tint.darkened(0.2))
				var spot := Vector3(_u(13.0 + k * 14.0), fy, side * 19.8)
				_block(spot + Vector3(0, 0.5, 0), Vector3(3.6, 1.0, 0.9), tint.darkened(0.3))
				var goods: Array = MENUS.get(names[(k + (2 if side > 0 else 0)) % 4], [])
				for g in goods.size():
					_stock(goods[g], spot + Vector3(-1.1 + g * 1.1, 1.12, 0))
				var tag := _text("FREE", spot + Vector3(0, 1.6, 0), build_root, 0.005)
				tag.rotation.y = PI if side > 0 else 0.0
	# ramps and bridges between the floors
	_rail(5.0, 1.0, [[26.0, 36.0]])
	_rail(5.0, -1.0, [[32.0, 36.0]])
	_rail(10.0, 1.0, [[52.0, 58.0]])
	_rail(10.0, -1.0, [[52.0, 58.0]])
	_slab(Vector3(_u(10.0), 0.0, 5.0), Vector3(_u(26.0), 5.0, 5.0), 5.0, 0.5, Color(0.55, 0.6, 0.75))
	_block(Vector3(_u(29.0), 4.8, 5.5), Vector3(6.0, 0.4, 5.0), Color(0.75, 0.74, 0.8), 0.0, "rock")
	_block(Vector3(_u(34.0), 4.8, 0), Vector3(4.0, 0.4, 16.0), Color(0.75, 0.74, 0.8), 0.0, "rock")
	_slab(Vector3(_u(36.0), 5.0, -5.0), Vector3(_u(52.0), 10.0, -5.0), 5.0, 0.5, Color(0.75, 0.55, 0.65))
	_block(Vector3(_u(55.0), 9.8, 0), Vector3(6.0, 0.4, 16.0), Color(0.75, 0.74, 0.8), 0.0, "rock")
	for fy in [5.0, 10.0]:
		_neon(Vector3(_u(34.0) if fy < 6.0 else _u(55.0), fy + 0.05, 0), Vector3(0.06, 0.04, 15.0), Color(1.0, 0.85, 0.2))

	# ground floor shops: the first on the left is the Nice Kitten Store
	var shops := [["CAFE", Color(0.85, 0.5, 0.25)], ["PIZZA", Color(0.9, 0.25, 0.2)], ["BAKERY", Color(0.95, 0.7, 0.3)], ["FOOD COURT", Color(0.3, 0.7, 0.4)]]
	for k in 4:
		_shop(6.0 + k * 14.0, 1.0, shops[k][0], shops[k][1])
	var left := [["ARCADE", Color(0.5, 0.35, 0.9)], ["ICE CREAM", Color(0.3, 0.55, 0.85)], ["CINEMA", Color(0.8, 0.25, 0.5)]]
	for k in 3:
		_shop(20.0 + k * 14.0, -1.0, left[k][0], left[k][1])
	_build_store()
	# fountain, planters, directory
	var middle := Vector3(_u(30.0), 0, -5.0)
	for i in 8:
		var a := i * TAU / 8.0
		_block(middle + Vector3(sin(a) * 2.2, 0.25, cos(a) * 2.2), Vector3(1.75, 0.5, 0.35), Color(0.7, 0.7, 0.75), a, "rock")
	_panel(build_root, middle + Vector3.UP * 0.15, Vector3(3.6, 0.1, 3.6), Color(0.25, 0.6, 0.9))
	_trunk(middle, 0.35, 2.6, Color(0.7, 0.7, 0.75))
	_ball(0.6, _material(Color(0.4, 0.7, 1.0)), middle + Vector3.UP * 2.9, build_root)
	for k in 6:
		var at := Vector3(_u(40.0 + k * 4.0), 0, 3.0 if k % 2 == 0 else 6.0)
		_block(at + Vector3(0, 0.4, 0), Vector3(1.2, 0.8, 1.2), Color(0.6, 0.42, 0.22))
		_trunk(at + Vector3(0, 0.8, 0), 0.1, 1.6, Color(0.4, 0.28, 0.15))
		_ball(0.7, _material(Color(0.2, 0.6, 0.3)), at + Vector3(0, 2.7, 0), build_root)
	_sign("WELCOME TO THE MALL\nNICE KITTEN STORE: first shop on the left\nFloors 2 and 3: take the ramps", Vector3(_u(3.0), 2.4, 3.0), PI / 2.0, 0.004)
	_shop_sign("MALL", Vector3(_u(2.0), 6.8, 0), PI / 2.0, Color(1.0, 0.8, 0.2), 4.0, 0.012)

# the Nice Kitten Store: sixteen pedestals, each with a hanging tag you pull down to buy
func _build_store() -> void:
	var u0 := 6.0
	var w := 14.0
	var mid := _u(u0 + w / 2.0)
	var brick := Color(0.45, 0.2, 0.18)
	var pink := Color(1.0, 0.15, 0.65)
	for edge in [u0, u0 + w]:
		_block(Vector3(_u(edge), 2.4, -15.0), Vector3(0.3, 4.8, 14.0), brick, 0.0, "brick")
	for side in [-1.0, 1.0]:
		_block(Vector3(mid + side * 5.0, 2.4, -8.0), Vector3(4.0, 4.8, 0.3), brick, 0.0, "brick")
	_block(Vector3(mid, 4.2, -8.0), Vector3(6.0, 1.2, 0.3), brick, 0.0, "brick")
	_panel(build_root, Vector3(mid, 0.03, -15.0), Vector3(w - 0.4, 0.02, 13.8), Color(0.5, 0.33, 0.2))
	_shop_sign("NICE KITTEN STORE", Vector3(mid, 4.3, -7.75), 0.0, pink, 6.0, 0.011)
	for k in 6:
		_ball(0.28, _glow([Color(1.0, 0.3, 0.3), Color(1.0, 0.8, 0.2), Color(0.3, 0.9, 0.4), Color(0.3, 0.6, 1.0), Color(0.8, 0.3, 1.0)][k % 5]), Vector3(mid + (3.6 if k < 3 else -3.6), 0.4 + (k % 3) * 0.4, -7.4), build_root)
	pull_tags.clear()
	for i in ITEMS.size():
		var item: String = ITEMS[i]
		var stand := Node3D.new()
		stand.position = Vector3(_u(u0 + 0.9 + (i % 8) * 1.75), 0, -20.6 + (i / 8) * 4.6)
		build_root.add_child(stand)
		_block(stand.position + Vector3(0, 0.3, 0), Vector3(0.9, 0.6, 0.7), Color(0.22, 0.14, 0.1))
		_panel(stand, Vector3(0, 0.62, 0), Vector3(1.0, 0.04, 0.8), Color(0.75, 0.6, 0.2))
		var cat := _critter(skin)
		cat.scale = Vector3.ONE * 0.55
		cat.position = Vector3(0, 0.64, 0)
		cat.get_node("Tag").text = ""
		stand.add_child(cat)
		_dress(cat, [item])
		_text(item, Vector3(0, 1.55, 0), stand, 0.0038)
		# the hanging tag: grab it with a grip and pull it down
		_panel(stand, Vector3(0.62, 1.64, 0.15), Vector3(0.05, 0.04, 0.3), Color(0.6, 0.6, 0.65))
		var tag := Node3D.new()
		var rest := Vector3(0.62, 1.1, 0.3)
		tag.position = rest
		stand.add_child(tag)
		var rope := _panel(tag, Vector3.ZERO, Vector3(0.015, 1.0, 0.015), Color(0.9, 0.9, 0.9))
		_panel(tag, Vector3.ZERO, Vector3(0.3, 0.22, 0.03), Color(0.95, 0.75, 0.15))
		var label := _text("", Vector3(0, 0, 0.02), tag, 0.0026)
		label.modulate = Color(0.1, 0.05, 0.0)
		label.outline_size = 0
		pull_tags.append({"node": tag, "rope": rope, "label": label, "item": item, "rest": rest, "grab": -1, "cool": 0.0})
	# colour codes
	var counter := Node3D.new()
	counter.position = Vector3(_u(19.7), 0, -11.5)
	counter.rotation.y = PI / 2.0
	build_root.add_child(counter)
	_panel(counter, Vector3(0, 1.25, -0.05), Vector3(3.4, 0.95, 0.06), Color(0.25, 0.15, 0.3))
	_text("COLOUR CODES", Vector3(0, 1.62, 0), counter, 0.004)
	code_texts.append(_text("", Vector3(0, 1.46, 0), counter, 0.0035))
	for i in CODES.size():
		var code: String = CODES[i][1]
		var shade := Color(int(code[0]) / 9.0, int(code[1]) / 9.0, int(code[2]) / 9.0)
		_button(counter, Vector3(-1.4 + i * 0.56, 1.1, 0), "%s\n%s" % CODES[i], shade.darkened(0.25), "colour", code, 0.5)
	_text("PULL A TAG DOWN\nWITH GRIP TO BUY\nCOINS: 100 free every day", Vector3(mid, 2.9, -7.5), build_root, 0.0035)

func _in_store() -> bool:
	var p := player.global_position
	return area == Area.CITY and p.x < _u(4.0) and p.x > _u(22.0) and p.z < -5.0 and p.y < HIGH + 3.0

func _check_pulls() -> void:
	if pull_tags.is_empty() or not _in_store():
		return
	var now := Time.get_ticks_msec() / 1000.0
	for t in pull_tags:
		var node: Node3D = t.node
		var parent := node.get_parent() as Node3D
		var rest: Vector3 = t.rest
		var holder := -1
		if now > t.cool:
			for i in 2:
				if hands[i].visible and grips[i] > 0.6 and (t.grab == i or (t.grab == -1 and hands[i].global_position.distance_to(node.global_position) < 0.2)):
					holder = i
		if holder == -1:
			t.grab = -1
			node.position = node.position.lerp(rest, 0.3)
		else:
			if t.grab == -1:
				_buzz(holder, 0.3, 0.03)
			t.grab = holder
			node.position.y = clampf(parent.to_local(hands[holder].global_position).y, rest.y - 0.45, rest.y)
			if rest.y - node.position.y > 0.28:
				t.cool = now + 1.2
				t.grab = -1
				node.position = rest
				_buy(t.item)
		var drop: float = 1.64 - node.position.y
		var rope := node.get_child(0) as Node3D
		rope.scale.y = drop
		rope.position.y = drop / 2.0

func _tag_labels() -> void:
	for t in pull_tags:
		var price: int = PRICES.get(t.item, 0)
		(t.label as Label3D).text = "OWNED" if t.item in owned else "PULL\n%d" % price

func _build_wardrobe(pos: Vector3, turn: float) -> void:
	var stand := Node3D.new()
	stand.position = pos
	stand.rotation.y = turn
	build_root.add_child(stand)
	stand_node = stand
	var plum := Color(0.25, 0.15, 0.3)
	_panel(stand, Vector3(0, 1.0, -0.12), Vector3(1.6, 1.9, 0.08), plum)
	_text("WARDROBE", Vector3(-0.38, 1.88, -0.05), stand, 0.003)
	stand_coins = _text("", Vector3(0.14, 1.88, -0.05), stand, 0.0024)
	stand_tabs.clear()
	for i in CATEGORIES.size():
		_button(stand, Vector3(-0.625 + i * 0.25, 1.74, 0), CATEGORIES[i][0], Color(0.3, 0.25, 0.5), "stab", i, 0.22)
		stand_tabs.append(buttons.back())
	_button(stand, Vector3(0.66, 1.88, 0), "DEV", Color(0.85, 0.65, 0.1), "devroom", null, 0.2)
	stand_dev = buttons.back()
	stand_cells.clear()
	for k in 6:
		var x := -0.5 + (k % 3) * 0.5
		var base := 1.2 - (k / 3) * 0.58
		var cat := _critter(skin)
		cat.scale = Vector3.ONE * 0.28
		cat.position = Vector3(x, base, 0.02)
		cat.get_node("Tag").text = ""
		stand.add_child(cat)
		var label := _text("", Vector3(x, base + 0.38, 0), stand, 0.0021)
		_button(stand, Vector3(x, base - 0.07, 0), "WEAR", Color(0.2, 0.45, 0.25), "wear", "", 0.42)
		stand_cells.append({"cat": cat, "label": label, "button": buttons.back(), "item": ""})
	# colour bars on their own little board
	var board := Node3D.new()
	board.position = Vector3(1.35, 0, 0)
	stand.add_child(board)
	stand_board = board
	_panel(board, Vector3(0, 1.0, -0.12), Vector3(1.0, 1.0, 0.08), plum)
	_text("COLOUR", Vector3(0, 1.42, -0.05), board, 0.003)
	code_texts.append(_text("", Vector3(0, 1.31, -0.05), board, 0.002))
	stand_swatch = _ball(0.001, _flat(Color.WHITE), Vector3(0, 1.14, 0.0), board)
	var square := BoxMesh.new()
	square.size = Vector3(0.4, 0.18, 0.03)
	stand_swatch.mesh = square
	var inks := [Color(1, 0, 0), Color(0.3, 1, 0), Color(0, 0.2, 1)]
	stand_sliders.clear()
	for k in 3:
		var y := 0.92 - k * 0.14
		_panel(board, Vector3(0, y, -0.04), Vector3(0.84, 0.03, 0.02), Color(0.12, 0.09, 0.09))
		var handle := _ball(0.001, _flat(inks[k]), Vector3(-0.4, y, 0.0), board)
		var knob := BoxMesh.new()
		knob.size = Vector3(0.07, 0.1, 0.04)
		handle.mesh = knob
		stand_sliders.append({"handle": handle, "y": y})
	var mirror := _critter(skin)
	mirror.position = Vector3(2.2, 0, 0.4)
	stand.add_child(mirror)
	mirrors.append(mirror)

func _stand_refresh() -> void:
	if stand_node == null or stand_cells.is_empty():
		return
	stand_coins.text = "COINS: %s" % _coins_text()
	stand_dev.node.visible = developer
	# the pets tab is for developers only
	if stand_tabs.size() > 5:
		(stand_tabs[5].node as Node3D).visible = developer
	for i in stand_tabs.size():
		(stand_tabs[i].node as MeshInstance3D).material_override = _material(Color(0.6, 0.45, 0.9) if i == stand_tab else Color(0.3, 0.25, 0.5))
	var items: Array = CATEGORIES[stand_tab][1].duplicate()
	if not developer:
		items.erase("ADMIN")
		items.erase("MINI ME")
	for k in stand_cells.size():
		var cell: Dictionary = stand_cells[k]
		var shown := k < items.size()
		(cell.cat as Node3D).visible = shown
		(cell.label as Label3D).visible = shown
		var b: Dictionary = cell.button
		(b.node as Node3D).visible = shown
		if not shown:
			continue
		var item: String = items[k]
		if cell.item != item:
			cell.item = item
			_dress(cell.cat, [item])
			(cell.label as Label3D).text = item
		b.value = item
		var words := ""
		var shade := Color.WHITE
		if item in owned:
			b.action = "wear"
			words = "REMOVE" if item in worn else "WEAR"
			shade = Color(0.5, 0.2, 0.2) if item in worn else Color(0.2, 0.45, 0.25)
		else:
			b.action = "need"
			words = "%d COINS" % PRICES.get(item, 0)
			shade = Color(0.45, 0.4, 0.15)
		((b.node as Node3D).get_child(0) as Label3D).text = words
		(b.node as MeshInstance3D).material_override = _material(shade)
	_tag_labels()

func _check_stand_sliders() -> void:
	if stand_board == null:
		return
	for i in 2:
		if not hands[i].visible:
			continue
		var at: Vector3 = stand_board.to_local(hands[i].global_position)
		for k in 3:
			if absf(at.y - stand_sliders[k].y) < 0.06 and at.x > -0.5 and at.x < 0.5 and absf(at.z) < 0.18:
				var value := clampi(roundi((at.x + 0.4) / 0.8 * 9.0), 0, 9)
				if value != rgb[k]:
					rgb[k] = value
					_buzz(i, 0.3, 0.02)
					_apply_settings()

# a sofa that faces local -Z
func _sofa(pos: Vector3, turn: float, c: Color) -> void:
	var turned := Basis(Vector3.UP, turn)
	for part in [[Vector3(0, 0.25, 0), Vector3(2.4, 0.5, 0.9)], [Vector3(0, 0.75, 0.4), Vector3(2.4, 0.6, 0.2)],
			[Vector3(-1.2, 0.45, 0), Vector3(0.2, 0.7, 0.9)], [Vector3(1.2, 0.45, 0), Vector3(0.2, 0.7, 0.9)]]:
		_block(pos + turned * part[0], part[1], c, turn, "wood")

func _neon(pos: Vector3, size: Vector3, c: Color) -> void:
	var box := BoxMesh.new()
	box.size = size
	_mesh(box, _glow(c), pos, build_root)

func _beanbag(pos: Vector3, c: Color) -> void:
	var shape := SphereShape3D.new()
	shape.radius = 0.4
	var mesh := SphereMesh.new()
	mesh.radius = 0.55
	mesh.height = 0.8
	_solid(shape, mesh, c, pos + Vector3(0, 0.3, 0), 0.0, "grass")

func _food_model(kind: String) -> Node3D:
	var root := Node3D.new()
	match kind:
		"APPLE":
			_ball(0.065, _material(Color(0.85, 0.1, 0.1)), Vector3.ZERO, root)
			_cone(0.012, 0.012, 0.04, _material(Color(0.3, 0.2, 0.1)), Vector3(0, 0.07, 0), root)
			_ball(0.02, _material(Color(0.2, 0.6, 0.2)), Vector3(0.03, 0.08, 0), root)
		"PIZZA":
			_cone(0.14, 0.14, 0.02, _material(Color(0.95, 0.7, 0.3)), Vector3.ZERO, root)
			for k in 5:
				_ball(0.02, _material(Color(0.8, 0.15, 0.1)), Vector3(sin(k * 1.3) * 0.07, 0.012, cos(k * 1.3) * 0.07), root)
		"BURGER":
			_cone(0.08, 0.08, 0.03, _material(Color(0.85, 0.6, 0.3)), Vector3(0, -0.04, 0), root)
			_cone(0.085, 0.085, 0.02, _material(Color(0.3, 0.7, 0.2)), Vector3(0, -0.015, 0), root)
			_cone(0.08, 0.08, 0.03, _material(Color(0.4, 0.22, 0.12)), Vector3(0, 0.01, 0), root)
			_ball(0.08, _material(Color(0.85, 0.6, 0.3)), Vector3(0, 0.03, 0), root).scale = Vector3(1, 0.5, 1)
		"CAKE":
			_cone(0.1, 0.1, 0.1, _material(Color(0.97, 0.7, 0.8)), Vector3.ZERO, root)
			_ball(0.025, _material(Color(0.85, 0.1, 0.15)), Vector3(0, 0.07, 0), root)
		"DONUT":
			var ring := TorusMesh.new()
			ring.inner_radius = 0.03
			ring.outer_radius = 0.08
			_mesh(ring, _material(Color(0.95, 0.55, 0.75)), Vector3.ZERO, root)
		"CHEESE":
			var wedge := PrismMesh.new()
			wedge.size = Vector3(0.15, 0.08, 0.1)
			_mesh(wedge, _material(Color(1.0, 0.85, 0.2)), Vector3.ZERO, root)
	return root

func _build_dev_room() -> void:
	var room := Node3D.new()
	room.position = DEV_AT
	add_child(room)
	build_root = room
	dev_room = room
	var wall := Color(0.16, 0.12, 0.28)
	_block(Vector3(0, -0.5, 0), Vector3(14, 1, 14), Color(0.42, 0.28, 0.17), 0.0, "wood")
	_block(Vector3(0, 6.5, 0), Vector3(14, 1, 14), Color(0.12, 0.09, 0.2), 0.0, "brick")
	for side in [-1.0, 1.0]:
		_block(Vector3(side * 7.0, 3, 0), Vector3(1, 6, 14), wall, 0.0, "brick")
		_block(Vector3(0, 3, side * 7.0), Vector3(14, 6, 1), wall, 0.0, "brick")
	_panel(room, Vector3(0, 0.012, 0.3), Vector3(6, 0.02, 4.5), Color(0.55, 0.2, 0.3))
	_panel(room, Vector3(0, 0.02, 0.3), Vector3(5.2, 0.02, 3.7), Color(0.85, 0.7, 0.45))
	# neon strips and string lights
	_neon(Vector3(0, 5.6, -6.45), Vector3(12.6, 0.07, 0.04), Color(1.0, 0.2, 0.6))
	_neon(Vector3(0, 5.6, 6.45), Vector3(12.6, 0.07, 0.04), Color(0.3, 1.0, 0.5))
	_neon(Vector3(-6.45, 5.6, 0), Vector3(0.04, 0.07, 12.6), Color(0.2, 0.9, 1.0))
	_neon(Vector3(6.45, 5.6, 0), Vector3(0.04, 0.07, 12.6), Color(0.7, 0.3, 1.0))
	for k in 15:
		var tint := Color.from_hsv(k / 15.0, 0.6, 1.0)
		_ball(0.07, _glow(tint), Vector3(-6.0 + k * 0.86, 5.3 - 0.25 * sin(k * PI / 14.0 * 3.0), 6.3), room)
		_ball(0.07, _glow(tint), Vector3(-6.3, 5.3 - 0.25 * sin(k * PI / 14.0 * 3.0), -6.0 + k * 0.86), room)
	_panel(room, Vector3(0, 5.7, 0), Vector3(0.02, 1.2, 0.02), Color(0.3, 0.3, 0.3))
	_ball(0.4, _glow(Color(0.75, 0.85, 1.0)), Vector3(0, 5.0, 0), room)
	# the TV wall
	_block(Vector3(0, 0.3, -6.05), Vector3(3.6, 0.6, 0.7), Color(0.25, 0.17, 0.1), 0.0, "wood")
	_panel(room, Vector3(0, 2.1, -6.4), Vector3(3.7, 2.1, 0.1), Color(0.05, 0.05, 0.06))
	var glass := BoxMesh.new()
	glass.size = Vector3(3.5, 1.9, 0.02)
	tv_screen = _mesh(glass, _flat(Color(0.03, 0.03, 0.08)), Vector3(0, 2.1, -6.33), room)
	tv_label = _text("TV\n\nCOPY A YOUTUBE LINK\nit loads here by itself\n(or press PASTE)", Vector3(0, 2.1, -6.31), room, 0.008)
	tv_label.outline_size = 12
	_neon(Vector3(0, 3.2, -6.4), Vector3(3.9, 0.06, 0.04), Color(0.2, 0.9, 1.0))
	_neon(Vector3(0, 1.0, -6.4), Vector3(3.9, 0.06, 0.04), Color(1.0, 0.2, 0.6))
	_text("DEV LOUNGE", Vector3(0, 4.0, -6.4), room, 0.012).modulate = Color(1.0, 0.7, 0.9)
	_button(room, Vector3(-0.6, 0.72, -5.65), "OPEN IN\nBROWSER", Color(0.7, 0.15, 0.15), "tvopen", null, 0.55)
	_button(room, Vector3(0.1, 0.72, -5.65), "CLEAR", Color(0.3, 0.3, 0.4), "tvclear", null, 0.4)
	_button(room, Vector3(0.75, 0.72, -5.65), "PASTE\nLINK", Color(0.15, 0.5, 0.25), "tvpaste", null, 0.5)
	_build_tv_remote(room)
	# seating
	_sofa(Vector3(0, 0, 2.7), 0.0, Color(0.2, 0.35, 0.5))
	_sofa(Vector3(-4.6, 0, -0.4), -PI / 2.0, Color(0.5, 0.25, 0.3))
	_block(Vector3(0, 0.2, 1.4), Vector3(1.5, 0.4, 0.7), Color(0.3, 0.2, 0.12), 0.0, "wood")
	_beanbag(Vector3(-2.6, 0, -2.6), Color(0.9, 0.5, 0.2))
	_beanbag(Vector3(2.2, 0, -3.3), Color(0.3, 0.7, 0.5))
	_beanbag(Vector3(-3.7, 0, -4.0), Color(0.7, 0.3, 0.8))
	# plants, books and a lamp
	for spot in [Vector2(-5.8, -5.8), Vector2(-5.8, 5.8), Vector2(5.8, 5.8)]:
		_trunk(Vector3(spot.x, 0, spot.y), 0.25, 0.5, Color(0.6, 0.3, 0.2))
		for k in 4:
			_ball(0.28 + k * 0.02, _material(Color(0.15, 0.5 + k * 0.05, 0.2)), Vector3(spot.x + sin(k * 1.7) * 0.15, 0.8 + k * 0.2, spot.y + cos(k * 1.7) * 0.15), room)
	_block(Vector3(-6.3, 1.2, 3.8), Vector3(0.4, 2.4, 2.6), Color(0.35, 0.22, 0.12), 0.0, "wood")
	for shelf in 3:
		for k in 9:
			_panel(room, Vector3(-6.07, 0.55 + shelf * 0.7, 2.7 + k * 0.25), Vector3(0.1, 0.4, 0.15), Color.from_hsv(fmod(k * 0.13 + shelf * 0.3, 1.0), 0.6, 0.8))
	_trunk(Vector3(-5.2, 0, 5.6), 0.04, 1.7, Color(0.1, 0.1, 0.1))
	_ball(0.22, _glow(Color(1.0, 0.85, 0.5)), Vector3(-5.2, 1.85, 5.6), room)
	# the kitchen along the right wall
	var marble := Color(0.88, 0.88, 0.9)
	_block(Vector3(6.05, 0.475, -3.6), Vector3(0.8, 0.95, 4.2), Color(0.3, 0.3, 0.38), 0.0, "wood")
	_panel(room, Vector3(6.0, 0.97, -3.6), Vector3(0.9, 0.04, 4.3), marble)
	for spot in [Vector2(5.95, -4.7), Vector2(5.95, -4.1), Vector2(6.25, -4.7), Vector2(6.25, -4.1)]:
		_cone(0.12, 0.12, 0.02, _material(Color(0.05, 0.05, 0.05)), Vector3(spot.x, 1.0, spot.y), room)
	_panel(room, Vector3(6.0, 1.0, -2.5), Vector3(0.5, 0.03, 0.6), Color(0.35, 0.4, 0.45))
	_trunk(Vector3(6.35, 0.99, -2.5), 0.02, 0.3, Color(0.7, 0.7, 0.75))
	_text("KITCHEN", Vector3(6.4, 2.6, -2.0), room, 0.008).rotation.y = -PI / 2.0
	for rail in 3:
		_block(Vector3(6.3, 1.9 + rail * 0.0, -4.6 + rail * 1.2), Vector3(0.4, 0.7, 1.0), Color(0.3, 0.3, 0.38), 0.0, "wood")
	_block(Vector3(3.6, 0.45, -2.4), Vector3(1.1, 0.9, 2.4), Color(0.6, 0.45, 0.28), 0.0, "wood")
	_ball(0.2, _material(Color(0.8, 0.3, 0.2)), Vector3(3.6, 1.0, -3.0), room).scale = Vector3(1, 0.5, 1)
	for k in 3:
		_trunk(Vector3(2.7, 0, -3.3 + k * 1.2), 0.2, 0.6, Color(0.7, 0.2, 0.2))
	# the fridge, with a door that swings
	var steel := Color(0.85, 0.87, 0.9)
	var fz := 2.4
	_block(Vector3(6.46, 1.0, fz), Vector3(0.08, 2.0, 1.0), steel)
	_block(Vector3(6.0, 1.0, fz - 0.46), Vector3(0.9, 2.0, 0.08), steel)
	_block(Vector3(6.0, 1.0, fz + 0.46), Vector3(0.9, 2.0, 0.08), steel)
	_block(Vector3(6.0, 2.04, fz), Vector3(0.9, 0.08, 1.0), steel)
	_block(Vector3(6.0, 0.05, fz), Vector3(0.9, 0.1, 1.0), steel)
	for y in [0.75, 1.4]:
		_block(Vector3(6.0, y, fz), Vector3(0.8, 0.04, 0.84), Color(0.7, 0.85, 0.95))
	fridge_door = Node3D.new()
	fridge_door.position = Vector3(5.56, 0.0, fz + 0.5)
	room.add_child(fridge_door)
	_panel(fridge_door, Vector3(0, 1.02, -0.5), Vector3(0.06, 2.04, 1.0), steel)
	_panel(fridge_door, Vector3(-0.05, 1.1, -0.88), Vector3(0.04, 0.5, 0.04), Color(0.3, 0.3, 0.3))
	var fboard := Node3D.new()
	fboard.position = Vector3(5.3, 1.2, fz - 1.1)
	fboard.rotation.y = -PI / 2.0
	room.add_child(fboard)
	_button(fboard, Vector3.ZERO, "FRIDGE\nOPEN / CLOSE", Color(0.2, 0.45, 0.7), "fridge", null, 0.6)
	_text("GRAB FOOD WITH GRIP,\nHOLD IT TO YOUR MOUTH", Vector3(0, 0.25, 0), fboard, 0.0022)
	# food: shelves inside the fridge
	var menu := [["APPLE", 1.4, -0.2], ["CHEESE", 1.4, 0.2], ["BURGER", 0.75, -0.2], ["PIZZA", 0.75, 0.2], ["DONUT", 0.1, -0.2], ["CAKE", 0.1, 0.2]]
	for entry in menu:
		var item := _food_model(entry[0])
		var home := Vector3(6.0, entry[1] + 0.1, fz + entry[2])
		item.position = home
		room.add_child(item)
		item.visible = false
		foods.append({"node": item, "name": entry[0], "home": home, "held": -1, "home_now": true, "speed": Vector3.ZERO, "rest": 0.0})
	# the controls, on the wall behind the sofa
	var panel := Node3D.new()
	panel.position = Vector3(0, 1.3, 6.35)
	panel.rotation.y = PI
	room.add_child(panel)
	_text("DEV CONTROLS\nFLY: hold the right trigger", Vector3(0, 0.6, 0), panel, 0.005)
	var actions := [["BACK TO\nSTUMP", "dev_exit", Color(0.6, 0.15, 0.15)], ["FLY\nON / OFF", "dev_fly", Color(0.15, 0.4, 0.6)],
		["SPEED\nON / OFF", "dev_speed", Color(0.2, 0.5, 0.2)], ["MOD MENU\nON / OFF", "dev_mods", Color(0.4, 0.2, 0.6)]]
	for i in actions.size():
		_button(panel, Vector3(-1.05 + i * 0.7, 0.0, 0), actions[i][0], actions[i][2], actions[i][1], null, 0.6)
	build_root = self

# ---------- the beach ----------

# a flat slab tipped about X, for the sloping sea floor
func _ramp(pos: Vector3, size: Vector3, angle: float, c: Color) -> void:
	var body := StaticBody3D.new()
	body.position = pos
	body.rotation.x = angle
	body.set_meta("surface", "grass")
	var shape := BoxShape3D.new()
	shape.size = size
	var collision := CollisionShape3D.new()
	collision.shape = shape
	body.add_child(collision)
	var mesh := BoxMesh.new()
	mesh.size = size
	_mesh(mesh, _material(c, "grass"), Vector3.ZERO, body)
	build_root.add_child(body)

# a rope or beam between two points
func _rope(a: Vector3, b: Vector3, thick := 0.05, c := Color(0.55, 0.42, 0.25)) -> void:
	var beam := BoxMesh.new()
	beam.size = Vector3(thick, thick, a.distance_to(b))
	var node := _mesh(beam, _material(c), (a + b) / 2.0, build_root)
	var up := Vector3.UP if absf((b - a).normalized().y) < 0.95 else Vector3.RIGHT
	node.look_at_from_position((a + b) / 2.0, b, up)
	node.position = (a + b) / 2.0

# ---------- the water park ----------

# a floor with holes cut in it for pools. holes are [x0, x1, z0, z1]
func _deck(x0: float, x1: float, z0: float, z1: float, holes: Array, c: Color, surface := "rock") -> void:
	var cuts := [z0, z1]
	for h in holes:
		cuts.append(h[2])
		cuts.append(h[3])
	cuts.sort()
	for k in cuts.size() - 1:
		var za: float = cuts[k]
		var zb: float = cuts[k + 1]
		if zb - za < 0.01:
			continue
		var zm := (za + zb) / 2.0
		var gaps := []
		for h in holes:
			if zm > h[2] and zm < h[3]:
				gaps.append(h)
		gaps.sort_custom(func(a, b): return a[0] < b[0])
		var from := x0
		for g in gaps + [[x1, x1, 0.0, 0.0]]:
			if g[0] > from + 0.01:
				_block(Vector3((from + g[0]) / 2.0, -2.0, zm), Vector3(g[0] - from, 4.0, zb - za), c, 0.0, surface)
			from = g[1]

# a giant slide through a list of points: a chute with side walls, and a push zone for the player
# points wandering from a to b in sweeping S-bends
func _serpentine(a: Vector3, b: Vector3, amp: float, periods: float, steps: int, one_sided := false) -> Array:
	var pts := []
	var main := Vector3(b.x - a.x, 0, b.z - a.z)
	var side := main.cross(Vector3.UP).normalized()
	for k in steps + 1:
		var f := float(k) / steps
		var env := smoothstep(0.0, 0.15, f) * smoothstep(0.0, 0.15, 1.0 - f)
		var wave := sin(f * TAU * periods)
		if one_sided:
			wave = 0.5 - 0.5 * cos(f * TAU * periods)
		pts.append(a.lerp(b, f) + side * wave * amp * env)
	return pts

func _water_slide(points: Array, c: Color, posts := true) -> void:
	for k in points.size() - 1:
		var a: Vector3 = points[k]
		var b: Vector3 = points[k + 1]
		var d := (b - a).normalized()
		var side := d.cross(Vector3.UP).normalized()
		var more := b + d * 0.4
		_slab(a, more, 3.0, 0.4, c)
		for s in [-1.0, 1.0]:
			_slab(a + side * s * 1.5 + Vector3.UP * 0.5, more + side * s * 1.5 + Vector3.UP * 0.5, 0.2, 0.6, c.lightened(0.3))
		slide_segs.append([a + build_root.position, b + build_root.position])
		if posts and a.y > 4.0 and k % 3 == 0:
			var out := a + side * 2.4
			_trunk(Vector3(out.x, 0, out.z), 0.25, a.y - 0.3, Color(0.85, 0.85, 0.9))
			_rope(a + Vector3.DOWN * 0.3, Vector3(out.x, a.y - 0.3, out.z), 0.2, Color(0.8, 0.8, 0.85))

func _palm(at: Vector3) -> void:
	_trunk(at, 0.18, 4.5, Color(0.5, 0.36, 0.2))
	for k in 6:
		var a := k * TAU / 6.0
		var leaf := _ball(0.9, _material(Color(0.2, 0.6, 0.25)), at + Vector3(sin(a) * 0.9, 4.5, cos(a) * 0.9), build_root)
		leaf.scale = Vector3(1.0, 0.18, 1.0)

func _umbrella(at: Vector3, c: Color) -> void:
	_trunk(at, 0.05, 2.2, Color(0.9, 0.9, 0.9))
	_cone(1.4, 0.1, 0.5, _material(c), at + Vector3(0, 2.3, 0), build_root)
	_block(at + Vector3(1.2, 0.2, 0), Vector3(0.7, 0.4, 1.8), Color(0.95, 0.95, 0.9))

func _water_box(rect: Array) -> void:
	var sea := BoxMesh.new()
	sea.size = Vector3(rect[1] - rect[0], 2.0, rect[3] - rect[2])
	var wet := StandardMaterial3D.new()
	wet.albedo_color = Color(0.1, 0.6, 0.85, 0.55)
	wet.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_mesh(sea, wet, Vector3((rect[0] + rect[1]) / 2.0, WATER_Y - 1.0, (rect[2] + rect[3]) / 2.0), build_root)

func _build_beach() -> void:
	var room := Node3D.new()
	room.position = BEACH
	add_child(room)
	build_root = room
	slide_segs.clear()
	var tile := Color(0.95, 0.85, 0.65)
	var holes := []
	for p in PARK_POOLS:
		holes.append(p)
	_deck(-58.0, 58.0, -42.0, 74.0, holes, tile)
	_panel(room, Vector3(0, 0.012, 16.0), Vector3(114.0, 0.02, 56.0), Color(0.98, 0.9, 0.7))
	# pool floors and the beach-style entry to the lagoon
	_block(Vector3(0, -3.1, 46.0), Vector3(60, 1, 32), Color(0.4, 0.75, 0.85), 0.0, "rock")
	_slab(Vector3(0, 0.0, 30.0), Vector3(0, -2.6, 41.0), 18.0, 0.5, Color(0.95, 0.88, 0.7))
	for side in [-1.0, 1.0]:
		_block(Vector3(side * 41.0, -2.5, 30.0), Vector3(14, 1, 16), Color(0.4, 0.75, 0.85), 0.0, "rock")
	for p in PARK_POOLS:
		_water_box(p)
	# a huge indoor hall: walls, a roof with skylights and steel trusses
	var hall := Color(0.62, 0.78, 0.9)
	for side in [-1.0, 1.0]:
		_block(Vector3(side * 59.5, 14, 16), Vector3(1, 28, 120), hall, 0.0, "rock")
	_block(Vector3(0, 14, -43.5), Vector3(120, 28, 1), hall, 0.0, "rock")
	_block(Vector3(0, 14, 75.5), Vector3(120, 28, 1), hall, 0.0, "rock")
	_block(Vector3(0, 28.0, 16), Vector3(120, 1, 120), Color(0.85, 0.9, 0.95), 0.0, "rock")
	for k in 9:
		_panel(room, Vector3(-48.0 + k * 12.0, 27.3, 16), Vector3(0.5, 0.5, 117.0), Color(0.3, 0.33, 0.4))
		_neon(Vector3(-48.0 + k * 12.0, 27.4, 16), Vector3(3.0, 0.1, 100.0), Color(1.0, 0.98, 0.9))
	for k in 5:
		_panel(room, Vector3(0, 27.3, -36.0 + k * 27.0), Vector3(117.0, 0.5, 0.5), Color(0.3, 0.33, 0.4))
	for k in 6:
		_neon(Vector3(-58.8, 6.0, -36.0 + k * 22.0), Vector3(0.1, 0.5, 8.0), Color(0.2, 0.9, 1.0) if k % 2 == 0 else Color(1.0, 0.3, 0.7))
		_neon(Vector3(58.8, 6.0, -36.0 + k * 22.0), Vector3(0.1, 0.5, 8.0), Color(1.0, 0.3, 0.7) if k % 2 == 0 else Color(0.2, 0.9, 1.0))

	# the slide tower
	_block(Vector3(0, 14.8, -34.0), Vector3(12, 0.4, 12), Color(0.85, 0.85, 0.9), 0.0, "rock")
	for corner in [Vector2(-5.5, -39.5), Vector2(5.5, -39.5), Vector2(-5.5, -28.5), Vector2(5.5, -28.5)]:
		_trunk(Vector3(corner.x, 0, corner.y), 0.5, 14.6, Color(0.85, 0.85, 0.9))
	for side in [-1.0, 1.0]:
		_block(Vector3(side * 5.9, 15.6, -34.0), Vector3(0.2, 1.2, 12), Color(0.5, 0.8, 1.0))
	_block(Vector3(0, 15.6, -39.9), Vector3(12, 1.2, 0.2), Color(0.5, 0.8, 1.0))
	_block(Vector3(3.5, 15.6, -28.1), Vector3(5.0, 1.2, 0.2), Color(0.5, 0.8, 1.0))
	_slab(Vector3(-3.0, 0.0, 20.0), Vector3(-3.0, 15.0, -28.0), 3.4, 0.5, Color(0.55, 0.6, 0.8))
	_sign("CLIMB THE RAMP TO THE SLIDES", Vector3(-3.0, 2.2, 18.0), 0.0, 0.004)
	# red: long S-bends west. blue: a corkscrew east. green: zig-zags straight down into the lagoon
	var red := _serpentine(Vector3(-6.0, 15.0, -34.0), Vector3(-41.0, 2.5, 18.0), 7.0, 1.5, 30)
	red.append(Vector3(-41.0, 0.9, 27.0))
	_water_slide(red, Color(0.9, 0.25, 0.25))
	var blue := [Vector3(6.0, 15.0, -34.0)]
	var spin := Vector3(21.0, 0, -14.0)
	for k in 49:
		var f := k / 48.0
		var ang := PI - f * TAU * 2.0
		blue.append(spin + Vector3(cos(ang) * 7.5, 14.0 - f * 10.0, sin(ang) * 7.5))
	blue.append_array([Vector3(15.0, 3.4, -6.0), Vector3(22.0, 2.6, 6.0), Vector3(32.0, 1.6, 16.0), Vector3(41.0, 0.9, 27.0)])
	_water_slide(blue, Color(0.25, 0.45, 0.95), false)
	_trunk(spin, 1.0, 14.0, Color(0.85, 0.85, 0.9))
	for k in 8:
		var ang := k * TAU / 8.0
		_trunk(spin + Vector3(cos(ang) * 10.0, 0, sin(ang) * 10.0), 0.25, 14.0 - k * 0.6, Color(0.85, 0.85, 0.9))
	var green := _serpentine(Vector3(2.5, 15.0, -28.0), Vector3(2.5, 1.0, 34.0), -6.0, 3.0, 40, true)
	_water_slide(green, Color(0.25, 0.8, 0.4))
	_sign("RED SLIDE", Vector3(-8.5, 17.0, -34.0), PI / 2.0, 0.006)
	_sign("BLUE SLIDE", Vector3(8.5, 17.0, -34.0), -PI / 2.0, 0.006)
	_sign("GREEN SLIDE", Vector3(2.5, 17.0, -26.0), PI, 0.006)
	_sign("WATER PARK", Vector3(0, 19.5, -40.0), 0.0, 0.016)

	# the lagoon, palms, umbrellas and loungers
	for k in 14:
		_palm(Vector3(-52.0 + k * 8.0, 0, 70.0))
	for k in 6:
		_palm(Vector3(-54.0, 0, -36.0 + k * 10.0))
		_palm(Vector3(54.0, 0, -36.0 + k * 10.0))
	var shades := [Color(0.9, 0.25, 0.3), Color(0.25, 0.6, 0.9), Color(0.95, 0.75, 0.2), Color(0.3, 0.75, 0.45)]
	for k in 8:
		_umbrella(Vector3(-27.0 + k * 7.5, 0, 66.0), shades[k % 4])
	for k in 6:
		_umbrella(Vector3(-26.0 + k * 9.0, 0, 24.0), shades[(k + 1) % 4])
	for k in 5:
		_block(Vector3(-24.0 + k * 12.0, 0.2, 28.0), Vector3(0.8, 0.4, 2.0), Color(0.95, 0.95, 0.9))
	# snack bar
	_block(Vector3(-46.0, 0.55, 4.0), Vector3(2.0, 1.1, 8.0), Color(0.9, 0.5, 0.2))
	_block(Vector3(-46.0, 2.6, 4.0), Vector3(3.0, 0.2, 9.0), Color(0.9, 0.3, 0.3))
	_sign("SNACK BAR", Vector3(-44.4, 3.3, 4.0), -PI / 2.0, 0.006)
	_sign("LAGOON\nsweep your paws to swim", Vector3(0, 1.6, 27.0), PI, 0.005)
	_sign("PLUNGE POOLS", Vector3(-41.0, 2.6, 20.0), PI, 0.005)
	_sign("PLUNGE POOLS", Vector3(41.0, 2.6, 20.0), PI, 0.005)
	_build_arcade(room)

	_sign("CLAUDE TAG WATER PARK", Vector3(14.0, 3.0, 14.0), PI, 0.008)
	var board := Node3D.new()
	board.position = Vector3(14.0, 0, 8.0)
	board.rotation.y = PI
	room.add_child(board)
	_panel(board, Vector3(0, 0.55, -0.1), Vector3(1.8, 0.9, 0.06), Color(0.15, 0.3, 0.45))
	_button(board, Vector3(-0.45, 0.55, 0), "STUMP", Color(0.2, 0.45, 0.2), "goto", "forest", 0.6)
	_button(board, Vector3(0.45, 0.55, 0), "MALL", Color(0.3, 0.3, 0.55), "goto", "city", 0.6)
	build_root = self

# two arcade games on the east deck: whack-a-mole and hoops
func _build_arcade(room: Node3D) -> void:
	var neon := [Color(1.0, 0.2, 0.6), Color(0.2, 0.9, 1.0), Color(1.0, 0.85, 0.2), Color(0.5, 1.0, 0.4)]
	_block(Vector3(50.0, 2.0, -8.0), Vector3(0.3, 4.0, 30.0), Color(0.25, 0.2, 0.4))
	_block(Vector3(40.0, 4.2, -8.0), Vector3(20.0, 0.3, 30.0), Color(0.2, 0.15, 0.35))
	for corner in [Vector2(30.0, -22.0), Vector2(30.0, 6.0)]:
		_trunk(Vector3(corner.x, 0, corner.y), 0.25, 4.0, Color(0.7, 0.7, 0.8))
	_shop_sign("ARCADE", Vector3(30.2, 3.4, -8.0), -PI / 2.0, neon[1], 6.0, 0.014)
	for k in 7:
		var at := Vector3(48.5, 0, -20.0 + k * 2.0)
		_block(at + Vector3(0, 0.9, 0), Vector3(0.9, 1.8, 0.9), Color(0.15, 0.12, 0.3))
		var screen := BoxMesh.new()
		screen.size = Vector3(0.04, 0.6, 0.6)
		_mesh(screen, _glow(neon[k % 4]), at + Vector3(-0.47, 1.3, 0), room)
	# whack-a-mole
	var table := Node3D.new()
	table.position = Vector3(40.0, 0, 0)
	room.add_child(table)
	mole_table = table
	_block(Vector3(40.0, 0.45, 0), Vector3(2.0, 0.9, 1.4), Color(0.4, 0.25, 0.5))
	_panel(table, Vector3(0, 0.91, 0), Vector3(2.0, 0.04, 1.4), Color(0.2, 0.7, 0.3))
	mole_nodes.clear()
	mole_up.clear()
	for k in 6:
		var hole := Vector3(-0.6 + (k % 3) * 0.6, 0.93, -0.3 + (k / 3) * 0.6)
		_panel(table, hole, Vector3(0.3, 0.03, 0.3), Color(0.05, 0.03, 0.03))
		var mole := _ball(0.12, _material(Color(0.55, 0.35, 0.2)), hole - Vector3(0, 0.3, 0), table)
		mole_nodes.append(mole)
		mole_up.append(0.0)
	mole_label = _text("WHACK-A-MOLE\npress START", Vector3(0, 1.75, 0.7), table, 0.005)
	_button(table, Vector3(0, 1.1, 0.72), "START", Color(0.85, 0.25, 0.25), "mole", null, 0.5)
	_sign("Touch the moles with your paws!", Vector3(40.0, 2.3, -1.2), 0.0, 0.0035)
	# hoops
	hoop_ring = room.position + Vector3(40.0, 2.6, -16.0)
	var ring := TorusMesh.new()
	ring.inner_radius = 0.22
	ring.outer_radius = 0.27
	_mesh(ring, _glow(Color(1.0, 0.5, 0.1)), Vector3(40.0, 2.6, -16.0), room)
	_trunk(Vector3(40.0, 0, -17.0), 0.08, 2.5, Color(0.7, 0.7, 0.8))
	_block(Vector3(40.0, 3.1, -17.0), Vector3(1.4, 1.0, 0.1), Color(0.95, 0.95, 0.95))
	hoop_label = _text("HOOPS: 0", Vector3(40.0, 4.0, -16.5), room, 0.008)
	_block(Vector3(40.0, 0.45, -10.0), Vector3(2.0, 0.9, 0.8), Color(0.4, 0.25, 0.5))
	_sign("HOOPS: grab a ball with GRIP,\nthrow it through the ring", Vector3(40.0, 2.2, -9.0), 0.0, 0.0035)
	hoop_balls.clear()
	for k in 3:
		var home := room.position + Vector3(39.4 + k * 0.6, 1.02, -10.0)
		var ball := _ball(0.11, _material(Color(0.95, 0.5, 0.15)), Vector3(39.4 + k * 0.6, 1.02, -10.0), room)
		hoop_balls.append({"node": ball, "home": home, "vel": Vector3.ZERO, "state": 0, "hand": -1, "age": 0.0})

func _arcade_update(delta: float) -> void:
	if area != Area.SHORE or mole_table == null:
		return
	var here := player.global_position
	if here.distance_to(mole_table.global_position) > 30.0:
		return
	if mole_time > 0.0:
		mole_time -= delta
		mole_next -= delta
		if mole_next <= 0.0:
			var k := randi() % 6
			if mole_up[k] <= 0.0:
				mole_up[k] = 0.9
			mole_next = randf_range(0.3, 0.7)
		mole_label.text = "WHACK-A-MOLE\nSCORE %d   TIME %d" % [mole_score, ceili(maxf(mole_time, 0.0))]
		if mole_time <= 0.0:
			_say("Whack-a-mole: %d hits!" % mole_score)
			mole_label.text = "WHACK-A-MOLE\nLAST SCORE %d\npress START" % mole_score
			_apply_settings()
	for k in 6:
		var node: Node3D = mole_nodes[k]
		var up: bool = mole_up[k] > 0.0
		if up:
			mole_up[k] -= delta
		node.position.y = lerpf(node.position.y, 1.0 if up else 0.62, 0.3)
		if up and mole_time > 0.0:
			for i in 2:
				if hands[i].visible and hands[i].global_position.distance_to(node.global_position) < 0.17:
					mole_up[k] = 0.0
					mole_score += 1
					_buzz(i, 0.8, 0.08)
					_play("click", node.global_position)
					break
	for b in hoop_balls:
		var node: Node3D = b.node
		if b.state == 1:
			var h: int = b.hand
			if hands[h].visible and grips[h] > 0.5:
				var now := hands[h].global_position
				b.vel = b.vel.lerp((now - node.global_position) / maxf(delta, 0.001), 0.5)
				node.global_position = now
			else:
				b.state = 2
				b.age = 0.0
		elif b.state == 2:
			var before := node.global_position
			b.vel.y -= 9.8 * delta
			var after: Vector3 = before + b.vel * delta
			if after.y < 0.12:
				after.y = 0.12
				b.vel.y = -b.vel.y * 0.55
				b.vel.x *= 0.8
				b.vel.z *= 0.8
			node.global_position = after
			var flat := Vector2(after.x - hoop_ring.x, after.z - hoop_ring.z).length()
			if before.y > hoop_ring.y and after.y <= hoop_ring.y and flat < 0.22:
				hoop_score += 1
				hoop_label.text = "HOOPS: %d" % hoop_score
				_say("Basket!")
				_play("click", node.global_position)
				_buzz(0, 0.6, 0.1)
				_buzz(1, 0.6, 0.1)
				_apply_settings()
			b.age += delta
			if b.age > 6.0:
				node.global_position = b.home
				b.state = 0
				b.vel = Vector3.ZERO
		else:
			for i in 2:
				if hands[i].visible and grips[i] > 0.6 and hands[i].global_position.distance_to(node.global_position) < 0.2:
					b.state = 1
					b.hand = i
					break

# a slide carries you along it
func _chute(delta: float) -> void:
	if area != Area.SHORE:
		return
	var p := player.global_position
	for s in slide_segs:
		var a: Vector3 = s[0]
		var along: Vector3 = s[1] - a
		var span := along.length()
		var d := along / span
		var reach := (p - a).dot(d)
		if reach < -0.5 or reach > span + 0.5:
			continue
		var gap := p - (a + d * clampf(reach, 0.0, span))
		var side := d.cross(Vector3.UP).normalized()
		if absf(gap.dot(side)) < 1.4 and gap.y > -0.3 and gap.y < 1.1:
			player.velocity = player.velocity.lerp(d * 9.0, minf(1.0, 5.0 * delta))
			return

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
	# a gentle helix of overlapping steps on the side of the trunk, each a quarter metre up, ending at the porch; the door stays clear
	var steps := 20
	for k in range(0, steps + 1):
		var a := 2.4 * (1.0 - float(k) / float(steps))
		var out := Vector3(sin(a), 0, cos(a))
		var rise := HIGH * float(k) / float(steps)
		_block(out * (STUMP + 1.1) + Vector3.UP * (rise - 0.125), Vector3(1.6, 0.25, 1.6), Color(0.55, 0.38, 0.2), a)
	preview = _critter(skin)
	preview.position = Vector3(2.4, HIGH, -2.2)
	preview.rotation.y = atan2(-2.4, 2.2)
	build_root.add_child(preview)
	_build_computer()
	_build_wardrobe(Vector3(-3.45, HIGH, 0), PI / 2.0)
	_portal(Vector3(2.7, HIGH, 1.7), "CAVES", "caves", null, Color(0.7, 0.4, 1.0), 0.9)
	var travel := Node3D.new()
	travel.position = Vector3(-2.4, HIGH, -2.5)
	travel.rotation.y = PI / 4.0
	build_root.add_child(travel)
	_panel(travel, Vector3(0, 0.6, -0.1), Vector3(1.2, 1.1, 0.06), Color(0.15, 0.3, 0.45))
	_text("TRAVEL", Vector3(0, 1.17, -0.05), travel, 0.004)
	_button(travel, Vector3(0, 0.9, 0), "WATER PARK", Color(0.9, 0.7, 0.2), "goto", "beach", 0.6)
	_button(travel, Vector3(0, 0.72, 0), "MALL", Color(0.3, 0.3, 0.55), "goto", "city", 0.6)
	_button(travel, Vector3(0, 0.54, 0), "CAVES", Color(0.45, 0.3, 0.7), "goto", "caves", 0.6)
	_button(travel, Vector3(0, 0.36, 0), "SCHOOL", Color(0.8, 0.35, 0.3), "goto", "school", 0.6)
	_button(travel, Vector3(0, 0.18, 0), "CAMERA", Color(0.2, 0.55, 0.6), "camtoggle", null, 0.6)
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
	_build_beach()
	_build_caves()
	_build_mines()
	lab_fs = Win11.make_fs()
	_build_school()
	_build_skylands()
	_build_wings()
	_build_camera()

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

func _rect(x: float, y: float, w: float, h: float, z: float, c: Color, parent: Node = null) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = Vector3(w, h, 0.004)
	return _mesh(mesh, _flat(c), Vector3(x, y, z), parent if parent else pc)

func _clickable(x: float, y: float, w: float, h: float, action: String, value: Variant) -> void:
	hot.append({"rect": Rect2(x - w / 2.0, y - h / 2.0, w, h), "action": action, "value": value})

const SCREEN_W := 2.0
const SCREEN_Y := 1.3
const SCREEN_H := 1.1
const WIN_W := 1.1
const WIN_H := 0.66

func _icon_pos(i: int) -> Vector2:
	return Vector2(-0.9 + (i / 4) * 0.22, 1.72 - (i % 4) * 0.23)

func _close_at() -> Vector2:
	return win_at + Vector2(WIN_W / 2.0 - 0.035, WIN_H / 2.0 - 0.03)

func _title_rect() -> Rect2:
	return Rect2(win_at.x - WIN_W / 2.0, win_at.y + WIN_H / 2.0 - 0.055, WIN_W - 0.19, 0.055)

func _disc(parent: Node, pos: Vector3, radius: float, c: Color, squash := Vector2(1, 1)) -> void:
	var ball := _ball(radius, _flat(c), pos, parent)
	ball.scale = Vector3(squash.x, squash.y, 0.08)

# the small pictures on the desktop, drawn from flat shapes
func _draw_icon(i: int, at: Vector2) -> void:
	var z := -0.012
	var spot := Vector3(at.x, at.y, z)
	match i:
		0:      # house
			_rect(at.x, at.y - 0.015, 0.085, 0.06, z, Color(0.95, 0.85, 0.6))
			var roof := PrismMesh.new()
			roof.size = Vector3(0.115, 0.05, 0.004)
			_mesh(roof, _flat(Color(0.8, 0.2, 0.15)), spot + Vector3(0, 0.04, 0.002), pc)
			_rect(at.x, at.y - 0.03, 0.02, 0.03, z + 0.002, Color(0.4, 0.25, 0.12))
		1:      # person
			_disc(pc, spot + Vector3(0, 0.035, 0), 0.026, Color(0.98, 0.8, 0.62))
			_disc(pc, spot + Vector3(0, -0.035, 0), 0.05, Color(0.2, 0.45, 0.85), Vector2(1, 0.7))
		2:      # palette with paint
			_disc(pc, spot, 0.055, Color(0.75, 0.5, 0.25), Vector2(1.1, 0.85))
			for k in 4:
				_disc(pc, spot + Vector3(-0.03 + k * 0.02, 0.015 - (k % 2) * 0.03, 0.002), 0.011, [Color(0.9, 0.15, 0.15), Color(0.95, 0.85, 0.1), Color(0.2, 0.7, 0.25), Color(0.2, 0.4, 0.95)][k])
		3:      # game pad
			_rect(at.x, at.y, 0.12, 0.06, z, Color(0.45, 0.45, 0.5))
			_disc(pc, spot + Vector3(-0.035, 0, 0.002), 0.014, Color(0.1, 0.1, 0.12))
			_disc(pc, spot + Vector3(0.025, 0.012, 0.002), 0.01, Color(0.9, 0.2, 0.2))
			_disc(pc, spot + Vector3(0.045, -0.008, 0.002), 0.01, Color(0.2, 0.5, 0.95))
		4:      # turning arrow
			var ring := TorusMesh.new()
			ring.inner_radius = 0.03
			ring.outer_radius = 0.05
			var loop := _mesh(ring, _flat(Color(0.2, 0.55, 0.95)), spot, pc)
			loop.rotation.x = PI / 2.0
			loop.scale = Vector3(1, 1, 0.1)
			var head := PrismMesh.new()
			head.size = Vector3(0.05, 0.04, 0.004)
			_mesh(head, _flat(Color(0.2, 0.55, 0.95)), spot + Vector3(0.04, 0.04, 0.002), pc).rotation.z = -0.8
		5:      # hand
			_rect(at.x, at.y - 0.02, 0.07, 0.055, z, Color(0.98, 0.82, 0.3))
			for k in 4:
				_rect(at.x - 0.027 + k * 0.018, at.y + 0.027, 0.014, 0.05, z, Color(0.98, 0.82, 0.3))
			_rect(at.x - 0.05, at.y - 0.005, 0.03, 0.014, z, Color(0.98, 0.82, 0.3))
		6:      # black command box
			_rect(at.x, at.y, 0.12, 0.085, z, Color(0.05, 0.05, 0.06))
			_rect(at.x, at.y + 0.034, 0.12, 0.016, z + 0.001, Color(0.4, 0.4, 0.45))
			var prompt := _text(">_", spot + Vector3(0, -0.006, 0.004), pc, 0.0012)
			prompt.modulate = Color(0.3, 1.0, 0.4)
		7:      # info
			_disc(pc, spot, 0.055, Color(0.15, 0.4, 0.9))
			var mark := _text("i", spot + Vector3(0, 0, 0.004), pc, 0.0035)
			mark.modulate = Color.WHITE

func _build_computer() -> void:
	pc = Node3D.new()
	pc.position = Vector3(STUMP - 0.15, HIGH + 0.5, 0)       # on a table, straight ahead when you spawn
	pc.rotation.y = -PI / 2.0
	pc.scale = Vector3.ONE * 0.62
	build_root.add_child(pc)
	var beige := Color(0.82, 0.8, 0.72)
	var shade := Color(0.55, 0.53, 0.46)
	var dark := Color(0.09, 0.09, 0.08)
	# the table it stands on
	_block(Vector3(STUMP - 0.15 - 0.45, HIGH + 0.25, 0), Vector3(1.7, 0.5, 2.6), Color(0.5, 0.33, 0.18))
	_panel(pc, Vector3(0, SCREEN_Y, -0.09), Vector3(SCREEN_W + 0.2, SCREEN_H + 0.2, 0.12), beige)
	_panel(pc, Vector3(0, 0.45, -0.09), Vector3(0.3, 0.4, 0.1), shade)
	_panel(pc, Vector3(0.07, 0.11, 0.18), Vector3(2.2, 0.22, 0.55), shade)

	# desktop wallpaper: blue sky, white clouds and the green hill
	var bottom := SCREEN_Y - SCREEN_H / 2.0
	for k in 6:
		_rect(0, bottom + SCREEN_H * (1.0 - (k + 0.5) / 6.0), SCREEN_W, SCREEN_H / 6.0 + 0.001, -0.024, Color(0.12, 0.38, 0.88).lerp(Color(0.62, 0.82, 0.98), k / 5.0))
	for cloud in [Vector3(-0.5, 1.6, 1.0), Vector3(0.45, 1.72, 0.8), Vector3(0.8, 1.45, 0.6)]:
		for k in 4:
			_disc(pc, Vector3(cloud.x + (k - 1.5) * 0.07 * cloud.z, cloud.y + (k % 2) * 0.015, -0.02), 0.045 * cloud.z, Color(0.97, 0.98, 1.0), Vector2(1.2, 0.7))
	for strip in 10:
		var x := -SCREEN_W / 2.0 + 0.1 + strip * 0.2
		var far := 0.34 + 0.07 * sin(x * 2.2 + 1.0)
		_rect(x, bottom + far / 2.0, 0.2, far, -0.022, Color(0.22, 0.5, 0.15))
		var near := 0.24 + 0.1 * sin(x * 1.6 - 0.8)
		_rect(x, bottom + near / 2.0, 0.2, near, -0.02, Color(0.35, 0.7, 0.18))
		_rect(x, bottom + near - 0.004, 0.2, 0.012, -0.0195, Color(0.5, 0.82, 0.25))
	# taskbar: blue with a lighter top edge, the green start button, a tray with the clock
	var bar_y := bottom + 0.045
	_rect(0, bar_y, SCREEN_W, 0.09, -0.004, Color(0.12, 0.33, 0.8))
	_rect(0, bar_y + 0.04, SCREEN_W, 0.012, -0.003, Color(0.4, 0.62, 0.97))
	_rect(0, bar_y - 0.04, SCREEN_W, 0.012, -0.003, Color(0.08, 0.22, 0.6))
	_rect(-0.86, bar_y, 0.26, 0.09, -0.002, Color(0.22, 0.62, 0.2))
	_disc(pc, Vector3(-0.73, bar_y, -0.002), 0.045, Color(0.22, 0.62, 0.2))
	_rect(-0.86, bar_y + 0.034, 0.26, 0.016, -0.001, Color(0.45, 0.82, 0.4))
	for k in 4:
		_rect(-0.95 + (k % 2) * 0.022, bar_y + 0.012 - (k / 2) * 0.022, 0.019, 0.019, 0.0, [Color(0.95, 0.3, 0.1), Color(0.5, 0.85, 0.2), Color(0.2, 0.6, 0.95), Color(1.0, 0.8, 0.1)][k])
	var start := _text("start", Vector3(-0.83, bar_y - 0.004, 0.002), pc, 0.0021)
	start.modulate = Color.WHITE
	start.outline_modulate = Color(0.05, 0.3, 0.05)
	start.outline_size = 10
	_clickable(-0.86, bar_y, 0.3, 0.09, "startmenu", null)
	task_button = _rect(-0.42, bar_y, 0.5, 0.068, -0.002, Color(0.25, 0.5, 0.95))
	task_label = _screen_label(Vector3(-0.65, bar_y + 0.022, 0.003), pc, 0.0012)
	_clickable(-0.42, bar_y, 0.5, 0.068, "togglewin", null)
	_rect(0.87, bar_y, 0.26, 0.09, -0.002, Color(0.06, 0.52, 0.9))
	_rect(0.74, bar_y, 0.004, 0.085, -0.001, Color(0.04, 0.3, 0.7))
	_disc(pc, Vector3(0.78, bar_y, 0.0), 0.014, Color(0.9, 0.9, 0.2))
	_disc(pc, Vector3(0.82, bar_y, 0.0), 0.014, Color(0.3, 0.8, 0.3))
	clock_label = _text("", Vector3(0.915, bar_y, 0.002), pc, 0.0013)
	# icons in two columns, each with its name underneath
	for i in PAGES.size():
		var at := _icon_pos(i)
		_draw_icon(i, at)
		var label := _screen_label(Vector3(at.x, at.y - 0.065, -0.006), pc, 0.00105)
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.text = ICONS[i]
		label.outline_size = 8
		label.outline_modulate = Color(0.0, 0.05, 0.3)
		_clickable(at.x, at.y - 0.02, 0.2, 0.19, "page", PAGES[i])
	# the recycle bin, bottom right like the real thing
	_rect(0.9, bottom + 0.2, 0.07, 0.085, -0.012, Color(0.7, 0.74, 0.78))
	_rect(0.9, bottom + 0.25, 0.09, 0.012, -0.011, Color(0.55, 0.58, 0.62))
	_disc(pc, Vector3(0.9, bottom + 0.195, -0.01), 0.022, Color(0.2, 0.7, 0.3))
	var bin := _screen_label(Vector3(0.9, bottom + 0.13, -0.006), pc, 0.00105)
	bin.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	bin.text = "Recycle Bin"
	bin.outline_size = 8
	bin.outline_modulate = Color(0.0, 0.05, 0.3)
	# the window: Luna blue title bar, three buttons, a menu bar and a status bar
	win = Node3D.new()
	win.position = Vector3(win_at.x, win_at.y, 0.0)
	pc.add_child(win)
	_rect(0, 0, WIN_W, WIN_H, 0.0, Color(0.0, 0.2, 0.8), win)
	for k in 4:
		_rect(0, WIN_H / 2.0 - 0.0135 - k * 0.0135, WIN_W - 0.004, 0.0138, 0.002, Color(0.0, 0.33, 0.9).lerp(Color(0.25, 0.55, 1.0), 1.0 - abs(k - 1.2) / 2.5), win)
	_rect(0, WIN_H / 2.0 - 0.056, WIN_W - 0.02, 0.006, 0.003, Color(0.0, 0.25, 0.8), win)
	window_title = _screen_label(Vector3(-WIN_W / 2.0 + 0.04, WIN_H / 2.0 - 0.01, 0.006), win, 0.0016)
	window_title.outline_size = 6
	window_title.outline_modulate = Color(0.0, 0.1, 0.4)
	for k in 3:
		var bx := WIN_W / 2.0 - 0.035 - k * 0.055
		_rect(bx, WIN_H / 2.0 - 0.03, 0.047, 0.047, 0.004, Color.WHITE, win)
		_rect(bx, WIN_H / 2.0 - 0.03, 0.041, 0.041, 0.005, Color(0.85, 0.3, 0.15) if k == 0 else Color(0.2, 0.45, 0.95), win)
		_text(["X", "O", "_"][k], Vector3(bx, WIN_H / 2.0 - 0.03 - (0.008 if k == 2 else 0.0), 0.008), win, 0.0015)
	_rect(0, WIN_H / 2.0 - 0.081, WIN_W - 0.016, 0.04, 0.004, Color(0.93, 0.91, 0.84), win)
	var menu := _screen_label(Vector3(-WIN_W / 2.0 + 0.03, WIN_H / 2.0 - 0.066, 0.008), win, 0.0012, Color.BLACK)
	menu.text = "File    Edit    View    Favorites    Help"
	window_back = _rect(0, -0.024, WIN_W - 0.016, WIN_H - 0.14, 0.004, Color(0.93, 0.92, 0.86), win)
	_rect(0, -WIN_H / 2.0 + 0.021, WIN_W - 0.016, 0.026, 0.004, Color(0.93, 0.91, 0.84), win)
	var status := _screen_label(Vector3(-WIN_W / 2.0 + 0.03, -WIN_H / 2.0 + 0.032, 0.008), win, 0.00105, Color(0.2, 0.2, 0.2))
	status.text = "Claude Tag"
	screen_text = _screen_label(Vector3(-WIN_W / 2.0 + 0.035, WIN_H / 2.0 - 0.115, 0.008), win, 0.0013, Color.BLACK)
	# the start menu, hidden until you press start
	start_menu = Node3D.new()
	start_menu.position = Vector3(-SCREEN_W / 2.0 + 0.5, bottom + 0.09 + 0.45, 0.02)
	start_menu.visible = false
	pc.add_child(start_menu)
	_rect(0, 0, 1.0, 0.9, 0.0, Color(0.0, 0.25, 0.8), start_menu)
	_rect(0, 0.39, 0.98, 0.1, 0.002, Color(0.15, 0.4, 0.9), start_menu)
	_rect(-0.43, 0.39, 0.08, 0.08, 0.004, Color.WHITE, start_menu)
	start_avatar = _rect(-0.43, 0.39, 0.065, 0.065, 0.005, _my_colour(), start_menu)
	var who := _text(player_name, Vector3(-0.36, 0.39, 0.006), start_menu, 0.002)
	who.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	start_name = who
	_rect(-0.245, -0.06, 0.49, 0.74, 0.002, Color.WHITE, start_menu)
	_rect(0.245, -0.06, 0.49, 0.74, 0.002, Color(0.83, 0.89, 0.99), start_menu)
	_rect(0, -0.4, 0.98, 0.09, 0.002, Color(0.15, 0.4, 0.9), start_menu)
	var items := []
	for i in PAGES.size():
		var left := i < 4
		var ix := -0.245 if left else 0.245
		var iy := 0.22 - (i % 4) * 0.16
		_rect(ix - 0.19, iy, 0.09, 0.09, 0.004, [Color(0.95, 0.8, 0.3), Color(0.3, 0.55, 0.9), Color(0.9, 0.3, 0.6), Color(0.3, 0.75, 0.4), Color(0.2, 0.55, 0.95), Color(0.98, 0.82, 0.3), Color(0.08, 0.08, 0.08), Color(0.15, 0.4, 0.9)][i], start_menu)
		var entry := _text(WINDOWS[i], Vector3(ix - 0.125, iy, 0.006), start_menu, 0.0016)
		entry.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		entry.modulate = Color(0.1, 0.1, 0.25)
		items.append({"rect": Rect2(start_menu.position.x + ix - 0.24, start_menu.position.y + iy - 0.07, 0.48, 0.14), "action": "page", "value": PAGES[i]})
	var off := _text("Log Off", Vector3(0.1, -0.4, 0.006), start_menu, 0.0016)
	var shut := _text("Turn Off Computer", Vector3(0.33, -0.4, 0.006), start_menu, 0.0016)
	off.outline_size = 4
	shut.outline_size = 4
	items.append({"rect": Rect2(start_menu.position.x + 0.0, start_menu.position.y - 0.445, 0.24, 0.09), "action": "logoff", "value": null})
	items.append({"rect": Rect2(start_menu.position.x + 0.24, start_menu.position.y - 0.445, 0.26, 0.09), "action": "poweroff", "value": null})
	start_items = items
	# mouse pointer
	cursor = Node3D.new()
	pc.add_child(cursor)
	var arrow := PrismMesh.new()
	arrow.size = Vector3(0.045, 0.065, 0.004)
	var tip := _mesh(arrow, _flat(Color.WHITE), Vector3(0.012, -0.028, 0), cursor)
	tip.rotation.z = 0.6
	_move_cursor(cursor_at)

	var board := Node3D.new()
	board.position = Vector3(0, 0.45, 0.35)
	board.rotation.x = deg_to_rad(-55)
	pc.add_child(board)
	_panel(board, Vector3(0.07, -0.15, -0.08), Vector3(2.16, 1.0, 0.08), beige)
	var rows := ["1234567890", "QWERTYUIOP", "ASDFGHJKL", "ZXCVBNM", ".:/-_?=&%#"]
	for r in rows.size():
		for i in rows[r].length():
			var key: String = rows[r][i]
			_button(board, Vector3(-0.9 + i * 0.16 + (r % 4) * 0.03, 0.23 - r * 0.155, 0), key, dark, "letter", key, 0.135)
	_button(board, Vector3(-0.25, -0.545, 0), "SPACE", dark, "letter", " ", 0.8)
	_button(board, Vector3(-0.8, -0.545, 0), "CAPS", Color(0.3, 0.3, 0.45), "caps", null, 0.22)
	_button(board, Vector3(0.6, -0.08, 0), "DEL", Color(0.55, 0.12, 0.1), "delete", null, 0.18)
	_button(board, Vector3(0.5, -0.235, 0), "ENTER", Color(0.1, 0.4, 0.15), "enter", null, 0.3)
	for i in 3:
		_button(board, Vector3(0.83, 0.23 - i * 0.155, 0), "OPT %d" % (i + 1), Color(0.75, 0.42, 0.1), "option", i, 0.2)
	_button(board, Vector3(1.04, 0.23, 0), "UP", shade, "arrow", -1, 0.17)
	_button(board, Vector3(1.04, 0.075, 0), "DOWN", shade, "arrow", 1, 0.17)

	# mouse and mouse pad
	pad = Node3D.new()
	pad.position = Vector3(1.55, 0.45, 0.35)
	pad.rotation.x = deg_to_rad(-55)
	pc.add_child(pad)
	_panel(pad, Vector3(0, 0, -0.04), Vector3(0.55, 0.45, 0.03), Color(0.1, 0.25, 0.65))
	_text("paw here\ntrigger = click", Vector3(0, -0.29, 0), pad, 0.0015)
	mouse = Node3D.new()
	mouse.position = Vector3(0, 0, 0.035)
	pad.add_child(mouse)
	_ball(0.06, _material(beige), Vector3.ZERO, mouse).scale = Vector3(0.8, 1.2, 0.55)
	_panel(mouse, Vector3(0, 0.035, 0.033), Vector3(0.006, 0.055, 0.006), dark)

func _panel(parent: Node, pos: Vector3, size: Vector3, c: Color) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = size
	return _mesh(mesh, _material(c), pos, parent)

func _button(board: Node3D, pos: Vector3, words: String, c: Color, action: String, value: Variant, width := 0.17) -> void:
	var mesh := BoxMesh.new()
	mesh.size = Vector3(width, 0.13, 0.08)
	var node := _mesh(mesh, _material(c), pos, board)
	if words != "":
		_text(words, Vector3(0, 0, 0.045), node, 0.0021)
	buttons.append({"node": node, "half": mesh.size / 2.0, "action": action, "value": value, "down": [false, false]})

func _check_buttons() -> void:
	for i in 2:
		var best := -1
		var best_distance := 1e9
		if hands[i].visible:
			for k in buttons.size():
				var b: Dictionary = buttons[k]
				var node: Node3D = b.node
				if not node.is_visible_in_tree() or (i == 0 and (mod_menu.is_ancestor_of(node) or set_menu.is_ancestor_of(node))) or (i == cam_held and cam_node.is_ancestor_of(node)):
					continue          # the mod menu rides on the left hand
				var local: Vector3 = node.to_local(hands[i].global_position)
				var half: Vector3 = b.half
				# a paw is bigger than a key: the gaps between keys count too, and the nearest key wins
				if absf(local.x) < half.x + 0.014 and absf(local.y) < half.y + 0.014 and absf(local.z) < 0.14:
					var distance := (local.x / half.x) * (local.x / half.x) + (local.y / half.y) * (local.y / half.y) + absf(local.z)
					if distance < best_distance:
						best_distance = distance
						best = k
		for k in buttons.size():
			var b: Dictionary = buttons[k]
			var now := k == best
			if now and not b.down[i]:
				_press(b.action, b.value)
				_play("click", (b.node as Node3D).global_position)
				_buzz(i, 0.5, 0.04)
			b.down[i] = now

# ---------- player ----------

func _build_player() -> void:
	player = CharacterBody3D.new()
	player.position = MENU_AT + Vector3(0, 0.75, 0)
	area = Area.MENU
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
	var wash := QuadMesh.new()
	wash.size = Vector2(4, 4)
	var blue := StandardMaterial3D.new()
	blue.albedo_color = Color(0.1, 0.45, 0.7, 0.4)
	blue.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	blue.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	blue.no_depth_test = true
	blue.render_priority = 5
	tint = _mesh(wash, blue, Vector3(0, 0, -0.12), camera)
	tint.visible = false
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
		var aim := XRController3D.new()
		aim.tracker = tracker
		aim.pose = "aim"
		origin.add_child(aim)
		aims.append(aim)
		var line := BoxMesh.new()
		line.size = Vector3(0.006, 0.006, 1.0)
		var beam := _mesh(line, _glow(Color(1.0, 0.25, 0.3)), Vector3.ZERO, self)
		beam.visible = false
		beams.append(beam)
		var point := SphereMesh.new()
		point.radius = 0.014
		point.height = 0.028
		var dot := _mesh(point, _glow(Color(1.0, 0.85, 0.85)), Vector3.ZERO, self)
		dot.visible = false
		dots.append(dot)

func _physics_process(delta: float) -> void:
	if not centred and camera.position.y > 0.2:
		# start in the middle of the stump wherever you stand in your room
		player.position -= Vector3(camera.position.x, 0, camera.position.z)
		centred = true
	if area == Area.MENU and test_hands.is_empty():
		_menu_frame()
	else:
		chest.visible = true
		_turning(delta)
		_move_player(delta)
		_check_buttons()
		_check_mouse()
	_wings_frame(delta)
	_camera_frame(delta)
	_lab_frame(delta)
	_change_area()
	_sync_bots()
	_move_bots(delta)
	_check_tags(delta)
	_play_music()
	_online(delta)
	_check_mods()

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
	var stroke := Vector3.ZERO
	var touching := 0
	# in the water once your head is under; stay in it until you are well clear (treading water)
	var level := _water_level(head)
	var wet: bool = level > -500.0 and head.y < (level + 0.6 if swimming else level + 0.15)
	var wading: bool = level > -500.0 and not wet and head.y - 0.9 < level
	if wet != swimming:
		swimming = wet
		if swimming:
			_play("splash", camera.global_position)
			player.velocity *= 0.4
			recent.clear()
		_sky()
	tint.visible = level > -500.0 and head.y < level
	for i in 2:
		var input := {}
		var offset := Vector3.ZERO
		var reach_scale := arm_length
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
			swim_last[i] = null
			hands[i].visible = false
			continue
		hands[i].visible = true
		if not input.is_empty():
			hands[i].global_basis = input.basis
			_curl(hands[i], input.trigger, input.grip)
			trigger[i] = input.trigger
			grips[i] = input.grip
		var target := head + offset * reach_scale
		# paddling: a paw pulled through the water pushes you the other way
		if (swimming or wading) and target.y < level + 0.1:
			var rel := target - origin.global_position
			if swim_last[i] != null:
				# only the palm pushing the water counts: moving along the way the pad faces.
				# Pulling the paw back (recovery) or sweeping it sideways does nothing
				var sweep: Vector3 = rel - (swim_last[i] as Vector3)
				var pad: Vector3 = -hands[i].global_basis.y.normalized()
				var along := sweep.dot(pad)
				if along > 0.004 and sweep.length() / delta > 0.3:
					stroke -= pad * along
			swim_last[i] = rel
		else:
			swim_last[i] = null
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
				player.velocity = (launch * LAUNCH * (1.3 if super_speed else 1.0) * (1.7 if jump_boost else 1.0)).limit_length(MAX_SPEED * (1.8 if super_speed else 1.0) * (1.5 if jump_boost else 1.0))
			recent.clear()
		if swimming or wading:
			if stroke.length() < 0.6:
				player.velocity += stroke * SWIM_PUSH * (2.0 if swim_fast else 1.0)
			player.velocity *= exp(-(1.2 if swimming else 1.6) * delta)
			if swimming:
				# floats: sinks very slowly, and a paw sweep up or down moves you up or down
				player.velocity.y = move_toward(player.velocity.y, -0.15, 1.5 * delta)
			else:
				player.velocity.y -= GRAVITY * delta * 0.4
			player.velocity = player.velocity.limit_length(6.0)
			recent.clear()
		elif wings_on and wing_mode == "spread" and (not player.is_on_floor() or wing_flap > 1.0):
			_glide(delta)
		elif fly and controllers[1].get_float("trigger") > 0.5:
			player.velocity = -camera.global_basis.z * 8.0
		else:
			player.velocity.y -= GRAVITY * delta * (0.3 if low_gravity else 1.0)
		if player.is_on_floor():
			player.velocity.x = move_toward(player.velocity.x, 0, 6 * delta)
			player.velocity.z = move_toward(player.velocity.z, 0, 6 * delta)
		_chute(delta)
		player.move_and_slide()
	# anything that gets outside the map is put back where it last was
	if _in_bounds(camera.global_position):
		last_good = player.global_position
	elif camera.global_position.z < -300.0 and camera.global_position.y < -88.0:
		_say("You fell out of the sky!")
		_teleport(SKYLANDS_AT + SKYLANDS_SPAWN)
	else:
		player.global_position = last_good
		player.velocity = Vector3.ZERO
		planted = [null, null]
		recent.clear()

func _in_pool(p: Vector3) -> bool:
	return p.x > POOL_X0 and p.x < POOL_X1 and p.z > POOL_Z0 and p.z < POOL_Z1 and p.y < 40.0

# the height of the water under a point, or far below when there is none
func _water_level(p: Vector3) -> float:
	if p.x > 300.0:
		var q := p - Vector3(CAVE_AT.x, MINE_Y, 0)
		if p.y < -30.0 and q.x > -9.0 and q.x < 9.0 and q.z > 21.5 and q.z < 38.0:
			return MINE_Y + WATER_Y
		if p.y > -30.0 and p.x - CAVE_AT.x > CHAMBER - 10.0 and p.x - CAVE_AT.x < CHAMBER + 10.0 and absf(p.z) < 8.0:
			return WATER_Y
		return -1000.0
	if p.z > 200.0 and p.y < 40.0:
		for r in PARK_POOLS:
			if p.x > r[0] and p.x < r[1] and p.z > BEACH.z + r[2] and p.z < BEACH.z + r[3]:
				return WATER_Y
		return -1000.0
	if _in_pool(p):
		return POOL_Y
	return -1000.0

func _in_bounds(p: Vector3) -> bool:
	if p.z > 3000.0:
		return absf(p.x) < 119.0 and absf(p.z - BOSS_AT.z) < 119.0 and p.y > -5.0 and p.y < 80.0
	if p.z > 700.0:
		return absf(p.x) < HORROR_HALF and absf(p.z - HORROR_AT.z) < HORROR_HALF and p.y > -5.0 and p.y < 80.0
	if p.z < -300.0:
		return absf(p.x) < 200.0 and absf(p.z - SKYLANDS_AT.z) < 200.0 and p.y > -90.0 and p.y < 130.0
	if p.x < -300.0:
		return absf(p.x - SCHOOL_AT.x) < 39.7 and absf(p.z) < 25.7 and p.y > -1.0 and p.y < 4.9
	if p.x > 300.0:
		if p.y > -30.0:
			return absf(p.x - CAVE_AT.x) < 76.0 and absf(p.z) < 76.0 and p.y > -4.0 and p.y < 15.8
		return absf(p.x - CAVE_AT.x) < 24.0 and p.z > -19.0 and p.z < 42.0 and p.y > MINE_Y - 5.0 and p.y < MINE_Y + 6.0
	if p.z > 200.0 and p.y < 40.0:
		return absf(p.x) < 58.0 and p.z > BEACH.z - 42.0 and p.z < BEACH.z + 74.0 and p.y > -6.0 and p.y < 26.0
	if p.y > 85.0:
		return absf(p.x) < 2.6 and absf(p.z) < 2.6 and p.y < MENU_AT.y + 6.0
	if p.y > 55.0:
		return absf(p.x) < 6.6 and absf(p.z) < 6.6 and p.y > DEV_AT.y - 1.0 and p.y < DEV_AT.y + 6.1
	if p.y > 25.0:
		return absf(p.x) < 6.1 and absf(p.z) < 11.1 and p.y > SKY.y - 1.0 and p.y < SKY.y + 8.1
	if p.x < -ARENA + 0.6 and p.y > HIGH - 1.0:
		return p.x > -ARENA - CITY_LONG + 0.4 and absf(p.z) < CITY_HALF - 0.4 and p.y < HIGH + 16.1
	return absf(p.x) < ARENA - 0.4 and absf(p.z) < ARENA - 0.4 and p.y > (POOL_FLOOR - 1.0 if _in_pool(p) else -1.0) and p.y < CEILING + 0.1

func _area() -> Area:
	var p := camera.global_position
	if p.z < -300.0:
		return Area.SKYLANDS
	if p.z > 3000.0:
		return Area.BOSS
	if p.z > 700.0:
		return Area.HORROR
	if p.x < -300.0:
		return Area.SCHOOL
	if p.y > 85.0:
		return Area.MENU
	if p.y > 25.0:
		return Area.SKY_ROOM
	if p.x > 300.0:
		return Area.CAVE
	if p.z > 200.0:
		return Area.SHORE
	return Area.CITY if p.x < -ARENA - 0.3 else Area.FOREST

# the city is always casual
func _mode_now() -> String:
	return "CASUAL" if area == Area.CITY or area == Area.SHORE or area == Area.CAVE or area == Area.SCHOOL or area == Area.SKYLANDS or area == Area.HORROR or area == Area.BOSS else MODES[mode]

# ---------- bots and game modes ----------

func _stretched(radius: float, material: Material, pos: Vector3, parent: Node, stretch: Vector3) -> void:
	_ball(radius, material, pos, parent).scale = stretch

func _paw(material: Material, index: int) -> Node3D:
	return Cats.paw(material, index == 2)

func _cone(bottom: float, top: float, height: float, material: Material, pos: Vector3, parent: Node) -> MeshInstance3D:
	var mesh := CylinderMesh.new()
	mesh.bottom_radius = bottom
	mesh.top_radius = top
	mesh.height = height
	mesh.radial_segments = 16
	return _mesh(mesh, material, pos, parent)

func _item(title: String) -> Node3D:
	var root := Node3D.new()
	var black := _material(Color(0.07, 0.07, 0.08))
	var gold := _material(Color(1.0, 0.78, 0.15))
	var middle := Vector3(0, 1.05, 0.03)
	# the head is a ball of radius 0.25 at (0, 0.74, 0.02); the eyes sit on its front at y 0.70
	var eyes := 0.022
	match title:
		"TOP HAT":
			_cone(0.19, 0.19, 0.025, black, Vector3(0, 0.99, 0.02), root)
			_cone(0.12, 0.13, 0.2, black, Vector3(0, 1.09, 0.02), root)
			_cone(0.128, 0.128, 0.04, _material(Color(0.8, 0.1, 0.15)), Vector3(0, 1.03, 0.02), root)
		"PARTY HAT":
			_cone(0.12, 0.0, 0.26, _material(Color(0.2, 0.7, 0.95)), Vector3(0, 1.1, 0.02), root)
			_ball(0.035, _material(Color(1.0, 0.3, 0.6)), Vector3(0, 1.24, 0.02), root)
		"CROWN":
			_cone(0.13, 0.14, 0.07, gold, Vector3(0, 1.0, 0.02), root)
			for i in 6:
				var a := i * TAU / 6.0
				_cone(0.035, 0.0, 0.09, gold, Vector3(sin(a) * 0.12, 1.07, 0.02 + cos(a) * 0.12), root)
		"WIZARD HAT":
			var blue := _material(Color(0.25, 0.15, 0.6))
			_cone(0.32, 0.32, 0.02, blue, Vector3(0, 0.985, 0.02), root)
			_cone(0.18, 0.0, 0.5, blue, Vector3(0, 1.24, 0.02), root)
			_cone(0.185, 0.185, 0.04, gold, Vector3(0, 1.02, 0.02), root)
			_ball(0.03, gold, Vector3(0.0, 1.0, 0.2), root)
			middle = Vector3(0, 1.15, 0.02)
		"PROPELLER CAP":
			var red := _material(Color(0.85, 0.1, 0.12))
			_cone(0.2, 0.15, 0.09, red, Vector3(0, 1.0, 0.02), root)
			_cone(0.015, 0.015, 0.1, black, Vector3(0, 1.1, 0.02), root)
			_panel(root, Vector3(0, 1.15, 0.02), Vector3(0.4, 0.012, 0.06), Color(1.0, 0.85, 0.1))
			_panel(root, Vector3(0, 1.15, 0.02), Vector3(0.06, 0.012, 0.4), Color(0.2, 0.6, 0.95))
			middle = Vector3(0, 1.08, 0.02)
		"HALO":
			var ring := TorusMesh.new()
			ring.inner_radius = 0.12
			ring.outer_radius = 0.17
			_mesh(ring, _glow(Color(1.0, 0.9, 0.3)), Vector3(0, 1.22, 0.02), root)
			middle = Vector3(0, 1.22, 0.02)
		"GLASSES", "SUNGLASSES":
			middle = Vector3(eyes, 0.70, 0.27)
			for side in [-1.0, 1.0]:
				var at := Vector3(eyes + side * 0.122, 0.70, 0.268)
				if title == "GLASSES":
					var ring := TorusMesh.new()
					ring.inner_radius = 0.058
					ring.outer_radius = 0.076
					_mesh(ring, black, at, root).rotation.x = PI / 2.0
				else:
					_stretched(0.09, black, at, root, Vector3(1.0, 0.75, 0.25))
			_panel(root, Vector3(eyes, 0.71, 0.27), Vector3(0.07, 0.016, 0.016), Color(0.07, 0.07, 0.08))
		"EYE PATCH":
			middle = Vector3(eyes - 0.122, 0.70, 0.268)
			_stretched(0.085, black, Vector3(eyes - 0.122, 0.70, 0.266), root, Vector3(1.0, 0.9, 0.25))
			_panel(root, Vector3(eyes - 0.05, 0.76, 0.255), Vector3(0.2, 0.018, 0.018), Color(0.07, 0.07, 0.08)).rotation.z = 0.5
		"SNORKEL":
			middle = Vector3(eyes, 0.70, 0.27)
			var strap := _material(Color(0.1, 0.1, 0.12))
			_stretched(0.2, strap, Vector3(eyes, 0.70, 0.245), root, Vector3(1.0, 0.5, 0.3))
			_stretched(0.17, _material(Color(0.5, 0.9, 1.0)), Vector3(eyes, 0.70, 0.268), root, Vector3(1.0, 0.45, 0.2))
			_cone(0.018, 0.018, 0.32, _material(Color(1.0, 0.85, 0.1)), Vector3(eyes + 0.2, 0.88, 0.2), root)
			_cone(0.03, 0.03, 0.03, _material(Color(0.9, 0.2, 0.15)), Vector3(eyes + 0.2, 1.05, 0.2), root)
		"BOW TIE":
			middle = Vector3(0, 0.48, 0.19)
			var red := _material(Color(0.85, 0.08, 0.12))
			for side in [-1.0, 1.0]:
				_cone(0.065, 0.0, 0.12, red, Vector3(side * 0.065, 0.48, 0.19), root).rotation.z = side * PI / 2.0
			_ball(0.028, red, Vector3(0, 0.48, 0.2), root)
		"SCARF":
			middle = Vector3(0, 0.5, 0.05)
			var wool := _material(Color(0.9, 0.2, 0.3))
			var ring := TorusMesh.new()
			ring.inner_radius = 0.11
			ring.outer_radius = 0.235
			_mesh(ring, wool, Vector3(0, 0.5, 0.0), root)
			_panel(root, Vector3(0.1, 0.34, 0.175), Vector3(0.1, 0.3, 0.04), Color(0.95, 0.95, 0.95))
		"HEADPHONES":
			middle = Vector3(0, 0.88, 0.02)
			var band := _material(Color(0.07, 0.07, 0.08))
			for side in [-1.0, 1.0]:
				_stretched(0.1, _material(Color(0.6, 0.3, 0.9)), Vector3(side * 0.3, 0.76, 0.02), root, Vector3(0.55, 1.0, 1.0))
			for k in 11:
				var a := k * PI / 10.0
				_ball(0.016, band, Vector3(cos(a) * 0.3, 0.76 + sin(a) * 0.3, 0.02), root)
		"FLOWER":
			middle = Vector3(-0.12, 0.95, 0.14)
			for k in 5:
				var a := k * TAU / 5.0
				_ball(0.03, _material(Color(1.0, 0.45, 0.7)), Vector3(-0.12 + cos(a) * 0.045, 0.945 + sin(a) * 0.04, 0.15), root)
			_ball(0.028, _material(Color(1.0, 0.85, 0.1)), Vector3(-0.12, 0.945, 0.16), root)
		"CAPE":
			middle = Vector3(0, 0.3, -0.2)
			_panel(root, Vector3(0, 0.27, -0.19), Vector3(0.36, 0.46, 0.02), Color(0.75, 0.05, 0.15))
			_panel(root, Vector3(0, 0.5, -0.185), Vector3(0.38, 0.04, 0.03), Color(1.0, 0.78, 0.15))
		"BACKPACK":
			middle = Vector3(0, 0.28, -0.22)
			_panel(root, Vector3(0, 0.28, -0.22), Vector3(0.22, 0.28, 0.1), Color(0.2, 0.55, 0.3))
			_panel(root, Vector3(0, 0.37, -0.22), Vector3(0.23, 0.1, 0.11), Color(0.15, 0.4, 0.22))
		"ADMIN":
			# a gold crown-badge with a floating label that always faces you
			var gold_glow := _glow(Color(1.0, 0.8, 0.2))
			_cone(0.2, 0.2, 0.03, gold_glow, Vector3(0, 0.99, 0.02), root)
			for k in 5:
				var a := k * TAU / 5.0
				_cone(0.04, 0.0, 0.14, gold_glow, Vector3(sin(a) * 0.17, 1.08, 0.02 + cos(a) * 0.17), root)
			var tag := _text("ADMIN", Vector3(0, 1.28, 0.02), root, 0.0035)
			tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
			tag.modulate = Color(1.0, 0.75, 0.15)
			tag.outline_modulate = Color(0.5, 0.05, 0.05)
			tag.outline_size = 14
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
		if (title in ITEMS and not title in HANDGEAR and title != "MINI ME") or title == "ADMIN":
			gear.add_child(_item(title))
	for side in ["PawL", "PawR"]:
		var paw := cat.get_node_or_null(side)
		if paw:
			_dress_paw(paw, items)

func _dress_paw(paw: Node3D, items: Array) -> void:
	var old := paw.get_node_or_null("HandGear")
	if old:
		paw.remove_child(old)
		old.queue_free()
	var gear := Node3D.new()
	gear.name = "HandGear"
	paw.add_child(gear)
	for title in items:
		if title in HANDGEAR:
			gear.add_child(_hand_item(title))

# worn on the paws: round shapes, so they sit right whichever way a paw turns
func _hand_item(title: String) -> Node3D:
	var root := Node3D.new()
	match title:
		"BOXING GLOVES":
			_ball(0.1, _material(Color(0.85, 0.1, 0.12)), Vector3.ZERO, root)
			for s in [-1.0, 1.0]:
				_ball(0.04, _material(Color(0.95, 0.95, 0.95)), Vector3(0, s * 0.09, 0), root)
		"GOLD PAWS":
			_ball(0.092, _material(Color(1.0, 0.78, 0.15)), Vector3.ZERO, root)
			_ball(0.03, _glow(Color(1.0, 0.95, 0.6)), Vector3(0.05, 0.05, 0.05), root)
		"STAR SPARKS":
			var tints := [Color(1.0, 0.9, 0.3), Color(0.3, 0.9, 1.0), Color(1.0, 0.4, 0.8)]
			var axes := [Vector3.RIGHT, Vector3.UP, Vector3.BACK]
			for k in 3:
				for s in [-1.0, 1.0]:
					_ball(0.03, _glow(tints[k]), axes[k] * s * 0.12, root)
		"ICE MITTS":
			var ice := StandardMaterial3D.new()
			ice.albedo_color = Color(0.6, 0.85, 1.0, 0.6)
			ice.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			_ball(0.098, ice, Vector3.ZERO, root)
			for k in 4:
				_ball(0.02, _glow(Color(0.9, 0.97, 1.0)), Vector3(sin(k * 1.6) * 0.1, cos(k * 2.3) * 0.08, cos(k * 1.6) * 0.1), root)
		"SLIME PAWS":
			_ball(0.092, _material(Color(0.3, 0.9, 0.3)), Vector3.ZERO, root)
			for k in 3:
				_ball(0.025, _material(Color(0.3, 0.9, 0.3)), Vector3(sin(k * 2.1) * 0.06, -0.12 - k * 0.02, cos(k * 2.1) * 0.06), root)
		"FLAME PAWS":
			_ball(0.09, _glow(Color(1.0, 0.45, 0.1)), Vector3.ZERO, root)
			_ball(0.055, _glow(Color(1.0, 0.9, 0.3)), Vector3.ZERO, root)
			for k in 3:
				_cone(0.035, 0.0, 0.13, _glow(Color(1.0, 0.6, 0.1)), Vector3(sin(k * 2.1) * 0.05, 0.12, cos(k * 2.1) * 0.05), root)
	return root

func _critter(material: Material) -> Node3D:
	var root := Cats.body(material)
	# cats face +Z, so their left is +X and their paws are turned round
	for left in [true, false]:
		var paw := _paw(material, 2 if left else 0)
		paw.name = "PawL" if left else "PawR"
		paw.position = Vector3(0.3 if left else -0.3, 0.24, 0.1)
		paw.rotation.y = PI
		root.add_child(paw)
	var tag := _text("", Vector3(0, 1.4, 0), root, 0.003)
	tag.name = "Tag"
	tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	return root

func _active() -> int:
	return 0 if not remotes.is_empty() else mini(bot_count, bots.size())

func _build_bots() -> void:
	_sync_bots()
	_reset_round()

# adds a couple of bots per frame so a big number never freezes the game
func _sync_bots() -> void:
	while bots.size() > bot_count:
		bots.pop_back().queue_free()
		brains.pop_back()
		bot_skins.pop_back()
		bot_it.pop_back()
	for n in mini(2, bot_count - bots.size()):
		var i := bots.size()
		var material := Cats.fur_material(COLOURS[(i + 2) % COLOURS.size()])
		var bot := _critter(material)
		bot.get_node("Tag").text = BOT_NAMES[i % BOT_NAMES.size()] + (str(i / BOT_NAMES.size() + 1) if i >= BOT_NAMES.size() else "")
		add_child(bot)
		bots.append(bot)
		bot_skins.append(material)
		bot_it.append(false)
		brains.append({})
		_place_bot(i)

func _place_bot(i: int) -> void:
	var a := PI + (i % 9 - 4) * 0.3
	bots[i].position = Vector3(sin(a), 0, cos(a)) * (11.0 + (i / 9) % 8 * 1.5)
	if area == Area.CITY:
		bots[i].position = Vector3(-ARENA - 6.0 - (i % 3) * 5.0, HIGH, ((i / 3) % 3 - 1) * 5.0 + 1.5)
	elif area == Area.SHORE:
		bots[i].position = BEACH + Vector3(14.0 + ((i % 7) - 3) * 3.0, 0, 2.0 + (i / 7) % 5 * 3.0)
	bots[i].visible = area == Area.FOREST or area == Area.CITY or area == Area.SHORE
	brains[i] = {"fall": 0.0, "ground": true, "climb": false, "stuck": 0.0, "side": 1.0 if i % 2 == 0 else -1.0,
		"turn": 0.0, "step": float(i), "speed": randf_range(0.92, 1.08), "think": 0.0, "away": Vector3.ZERO}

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
		_sky()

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
	return Vector2(pos.x - STUMP_AT.x, pos.z).length() > SAFE and absf(pos.x) < ARENA and absf(pos.z) < ARENA and pos.y < 20.0

func _move_bots(delta: float) -> void:
	if bots_frozen:
		return
	wander += delta
	var me := camera.global_position + Vector3.DOWN * 0.9      # about where your feet are
	var shift := (me - my_last) / maxf(delta, 0.001)
	my_speed = my_speed.lerp(shift if shift.length() < 15.0 else Vector3.ZERO, 0.15)
	my_last = me
	var space := get_world_3d().direct_space_state
	for i in _active():
		var bot := bots[i]
		var brain := brains[i]
		var goal := Vector3.ZERO        # something to reach
		var has_goal := false
		var dir := Vector3.ZERO
		var speed := 1.6
		var playing: bool = in_round and _mode_now() != "CASUAL" and result_time <= 0.0
		if playing and bot_it[i]:
			# chase the closest one who is not it, aiming where they are going
			var best := 1000.0
			if not player_it and _outside(camera.global_position):
				best = bot.position.distance_to(me)
				goal = me + my_speed * clampf(best / 10.0, 0.0, 0.5)
				has_goal = true
			for j in _active():
				if not bot_it[j] and bot.position.distance_to(bots[j].position) < best:
					best = bot.position.distance_to(bots[j].position)
					goal = bots[j].position
					has_goal = true
			if has_goal:
				dir = goal - bot.position
				speed = BOT_CHASE
			if cooldown > 0:
				dir = Vector3.ZERO
				has_goal = false
		elif playing:
			var threats: Array[Vector3] = []
			for j in _active() + 1:
				var chaser_is_it: bool = player_it if j == _active() else bot_it[j]
				var chaser: Vector3 = me if j == _active() else bots[j].position
				if chaser_is_it and bot.position.distance_to(chaser) < 11.0:
					threats.append(chaser)
			if not threats.is_empty():
				brain.think -= delta
				if brain.think <= 0.0:
					brain.think = randf_range(0.2, 0.4)
					brain.away = _escape(bot.position, threats, space)
				dir = brain.away
				speed = BOT_FLEE
				# someone on top of you: hop
				if brain.ground and bot.position.distance_to(threats[0]) < 1.6 and randf() < delta * 3.0:
					brain.fall = BOT_JUMP * 0.7
					brain.ground = false
		if dir == Vector3.ZERO and not (playing and bot_it[i]):
			dir = Vector3(sin(wander * 0.3 + i * 2.0), 0, cos(wander * 0.23 + i))
		_step_bot(bot, brain, dir, speed * brain.speed, goal, has_goal, delta, space)
		_swing(bot, brain, delta)

func _ray(space: PhysicsDirectSpaceState3D, from: Vector3, to: Vector3) -> Dictionary:
	return space.intersect_ray(PhysicsRayQueryParameters3D.create(from, to, 1))

# the most open way that leads away from everyone chasing
func _escape(from: Vector3, threats: Array[Vector3], space: PhysicsDirectSpaceState3D) -> Vector3:
	var best := Vector3.ZERO
	var best_score := -1e9
	var eye := from + Vector3.UP * 0.5
	for k in 12:
		var a := k * TAU / 12.0 + randf() * 0.2
		var way := Vector3(sin(a), 0, cos(a))
		var hit := _ray(space, eye, eye + way * 7.0)
		var room := 7.0 if hit.is_empty() else eye.distance_to(hit.position)
		var there := from + way * minf(room, 4.0)
		var score := room * 0.7
		for threat in threats:
			score += minf(there.distance_to(threat), 12.0) * (2.0 if threat == threats[0] else 1.0)
		if score > best_score:
			best_score = score
			best = way
	return best

# walk, climb, jump and fall, like a player can
func _step_bot(bot: Node3D, brain: Dictionary, dir: Vector3, speed: float, goal: Vector3, has_goal: bool, delta: float, space: PhysicsDirectSpaceState3D) -> void:
	var pos := bot.position
	var flat := Vector3(dir.x, 0, dir.z)
	var near := flat.length()
	flat = flat.normalized()
	if brain.turn > 0.0:        # getting round whatever it was stuck on
		brain.turn -= delta
		flat = flat.rotated(Vector3.UP, brain.side * 1.4)
	var above: float = goal.y - pos.y if has_goal else 0.0

	brain.climb = false
	var move := flat * speed * delta
	if has_goal and near < 0.25:
		move = Vector3.ZERO
	if move != Vector3.ZERO:
		var chest_at := pos + Vector3.UP * 0.45
		var wall := _ray(space, chest_at, chest_at + flat * (move.length() + 0.35))
		if not wall.is_empty():
			# climb it if that helps, otherwise slide along it
			var normal: Vector3 = wall.normal
			brain.climb = above > -0.5 and brain.turn <= 0.0 and pos.y < _floor_height() + CEILING - 2.0
			move = move.slide(Vector3(normal.x, 0, normal.z).normalized())
			if brain.climb:
				move *= 0.2

	if brain.climb:
		brain.fall = BOT_CLIMB
		brain.ground = false
	else:
		brain.fall = maxf(brain.fall - GRAVITY * delta, -14.0)
		# leap at anyone who is higher up
		if brain.ground and above > 0.5 and near < 5.0:
			brain.fall = minf(sqrt(2.0 * GRAVITY * (above + 0.4)), BOT_JUMP)
			brain.ground = false
	pos += move
	var rise: float = brain.fall * delta
	if rise > 0.0:
		var head := pos + Vector3.UP * 0.9
		if _ray(space, head, head + Vector3.UP * rise).is_empty():
			pos.y += rise
		else:
			brain.fall = 0.0
		brain.ground = false
	else:
		var under := _ray(space, pos + Vector3.UP * 0.4, pos + Vector3.UP * (rise - 0.06))
		if under.is_empty():
			pos.y += rise
			brain.ground = false
		else:
			pos.y = under.position.y
			brain.fall = 0.0
			brain.ground = true

	# keep to the map, and out of the safe stump
	var floor_at := _floor_height()
	if area == Area.CITY:
		pos.x = clampf(pos.x, -ARENA - CITY_LONG + 1.0, -ARENA - 1.0)
		pos.z = clampf(pos.z, -CITY_HALF + 1.0, CITY_HALF - 1.0)
	elif area == Area.SHORE:
		pos.x = clampf(pos.x, -52.0, 52.0)
		pos.z = clampf(pos.z, BEACH.z - 25.0, BEACH.z + 18.0)
	else:
		pos.x = clampf(pos.x, -ARENA + 1.2, ARENA - 1.2)
		pos.z = clampf(pos.z, -ARENA + 1.2, ARENA - 1.2)
		var from_stump := Vector2(pos.x - STUMP_AT.x, pos.z)
		if from_stump.length() < SAFE + 0.5 and pos.y < HIGH + 3.5:
			var out := from_stump.normalized() * (SAFE + 0.5)
			pos.x = maxf(STUMP_AT.x + out.x, -ARENA + 1.2)
			pos.z = out.y
	if pos.y < floor_at:
		pos.y = floor_at
		brain.fall = 0.0
		brain.ground = true

	# not getting anywhere? try going round
	var moved := Vector2(pos.x - bot.position.x, pos.z - bot.position.z).length()
	if not brain.climb and flat != Vector3.ZERO and moved < speed * delta * 0.3:
		brain.stuck += delta
		if brain.stuck > 0.5:
			brain.stuck = 0.0
			brain.turn = randf_range(0.5, 1.0)
			brain.side = -brain.side if randf() < 0.3 else brain.side
	else:
		brain.stuck = 0.0
	bot.position = pos
	if flat != Vector3.ZERO:
		bot.rotation.y = lerp_angle(bot.rotation.y, atan2(flat.x, flat.z), minf(delta * 10.0, 1.0))
	brain.step += moved * 3.2 + (delta * 7.0 if brain.climb else 0.0)

func _floor_height() -> float:
	return HIGH if area == Area.CITY else (-9.0 if area == Area.SHORE else 0.0)

# run on all fours, reach up to climb, spread out in the air
func _swing(bot: Node3D, brain: Dictionary, delta: float) -> void:
	for k in 2:
		var name := "PawL" if k == 0 else "PawR"
		var paw: Node3D = bot.get_node(name)
		var side := 0.3 if k == 0 else -0.3
		var phase: float = brain.step + k * PI
		var to := Vector3(side, 0.24, 0.1)
		var tip := 0.0
		if brain.climb:
			to = Vector3(side, 0.7 + sin(phase) * 0.28, 0.3)
			tip = -1.2
		elif not brain.ground:
			to = Vector3(side * 1.35, 0.6, 0.2)
			tip = -0.5
		elif fposmod(brain.step, TAU) > 0.001 and brain.stuck == 0.0:
			to = Vector3(side, 0.14 + maxf(cos(phase), 0.0) * 0.2, 0.1 + sin(phase) * 0.3)
			tip = -maxf(cos(phase), 0.0) * 0.6
		var blend := minf(delta * 16.0, 1.0)
		paw.position = paw.position.lerp(to, blend)
		paw.rotation = Vector3(lerp_angle(paw.rotation.x, tip, blend), PI, 0)

func _tagged() -> void:
	_play("tag", camera.global_position)
	_buzz(0, 1.0, 0.3)
	_buzz(1, 1.0, 0.3)
	_paint()

func _survivors() -> int:
	return bot_it.slice(0, _active()).count(false) + (0 if player_it else 1)

func _score_tag() -> void:
	tags_total += 1
	_apply_settings()

func _end_round(words: String) -> void:
	rounds_played += 1
	if (words == "SURVIVORS WIN!" and not player_it) or (words == "EVERYONE IS INFECTED!" and player_it):
		rounds_won += 1
	_apply_settings()
	result = words
	result_time = 6.0

func _check_tags(delta: float) -> void:
	var me := camera.global_position + Vector3.DOWN * 0.4
	if not remotes.is_empty():
		_online_tags(delta)
		return
	if area != Area.FOREST:
		hud.text = "MALL: casual only" if area == Area.CITY else ""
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
					_score_tag()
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

# ---------- main menu and vessel creation ----------

func _panel_text(words: String, pos: Vector3, parent: Node, size: float, ink := Color.WHITE) -> Label3D:
	var label := _text(words, pos, parent, size)
	label.modulate = ink
	label.outline_size = 4
	return label

func _menu_panel(title: String, parent: Node) -> Node3D:
	var panel := Node3D.new()
	parent.add_child(panel)
	_panel(panel, Vector3(0, 0.95, -1.12), Vector3(1.7, 1.15, 0.03), LAVENDER)
	menu_panels[title] = panel
	return panel

func _ensure_name() -> void:
	player_name = player_name.strip_edges()
	if player_name == "" or player_name == "PLAYER":
		player_name = "KITTEN%d" % randi_range(10, 99)

# unlit and untouched by fog, so it looks the same in the dark
func _glow(c: Color) -> StandardMaterial3D:
	var key := [c, "glow"]
	if not materials.has(key):
		var m := StandardMaterial3D.new()
		m.albedo_color = c
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.disable_fog = true
		materials[key] = m
	return materials[key]

func _build_menu() -> void:
	var room := Node3D.new()
	room.position = MENU_AT
	add_child(room)
	build_root = room
	# darkness all around
	var dark := SphereMesh.new()
	dark.radius = 9.0
	dark.height = 18.0
	var black := StandardMaterial3D.new()
	black.albedo_color = Color(0.012, 0.01, 0.02)
	black.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	black.cull_mode = BaseMaterial3D.CULL_FRONT
	black.disable_fog = true
	_mesh(dark, black, Vector3.UP, room)
	menu_board = Node3D.new()
	room.add_child(menu_board)
	room = menu_board
	var title := _menu_panel("title", room)
	_panel_text("Claude", Vector3(-0.2, 1.2, -1.09), title, 0.0085, Color(1.0, 0.52, 0.32))
	_panel_text("Tag", Vector3(0.44, 1.2, -1.09), title, 0.0085, Color(0.82, 0.02, 1.0))
	_button(title, Vector3(-0.3, 0.7, -1.07), "PLAY", Color(0.45, 0.45, 0.5), "menu_play", null, 0.45)
	_button(title, Vector3(0.3, 0.7, -1.07), "VESSEL", Color(0.45, 0.45, 0.5), "menu_vessel", null, 0.45)
	_button(title, Vector3(0, 0.52, -1.07), "HORROR", Color(0.5, 0.1, 0.12), "menu_warn", null, 0.45)

	# the warning you must get past before horror mode
	var warning := _menu_panel("warning", room)
	_panel(warning, Vector3(0, 0.95, -1.1), Vector3(1.7, 1.15, 0.03), Color(0.3, 0.0, 0.02))
	for edge in [-1.0, 1.0]:
		_panel(warning, Vector3(0, 0.95 + edge * 0.56, -1.085), Vector3(1.7, 0.04, 0.03), Color(1.0, 0.1, 0.1))
		_panel(warning, Vector3(edge * 0.83, 0.95, -1.085), Vector3(0.04, 1.15, 0.03), Color(1.0, 0.1, 0.1))
	_panel_text("WARNING", Vector3(0, 1.36, -1.07), warning, 0.0105, Color(1.0, 0.2, 0.15))
	_panel_text("HORROR MODE CONTAINS GORE", Vector3(0, 1.17, -1.07), warning, 0.0026, Color(1.0, 0.9, 0.9))
	_panel_text("Blood, bodies bursting apart,", Vector3(0, 1.07, -1.07), warning, 0.0024)
	_panel_text("organs flying everywhere.", Vector3(0, 0.97, -1.07), warning, 0.0024)
	_panel_text("NOT FOR CHILDREN OR ANYONE", Vector3(0, 0.85, -1.07), warning, 0.0026, Color(1.0, 0.5, 0.4))
	_panel_text("SENSITIVE TO GRAPHIC CONTENT", Vector3(0, 0.75, -1.07), warning, 0.0026, Color(1.0, 0.5, 0.4))
	_panel_text("You can turn the gore off here or in Settings.", Vector3(0, 0.65, -1.07), warning, 0.002)
	_button(warning, Vector3(-0.62, 0.5, -1.06), "BACK", Color(0.35, 0.35, 0.4), "vback", null, 0.3)
	_button(warning, Vector3(-0.18, 0.5, -1.06), "GORE", Color(0.5, 0.25, 0.25), "set", "gore", 0.5)
	warn_gore = buttons.back().node.get_child(0) as Label3D
	_button(warning, Vector3(0.5, 0.5, -1.06), "ENTER HORROR", Color(0.8, 0.1, 0.1), "menu_horror", null, 0.62)

	var naming := _menu_panel("name", room)
	_panel_text("Name your vessle", Vector3(0, 1.43, -1.09), naming, 0.0036)
	_panel(naming, Vector3(0, 1.25, -1.09), Vector3(1.1, 0.16, 0.02), Color(0.6, 0.6, 0.6))
	menu_name = _panel_text("", Vector3(0, 1.25, -1.07), naming, 0.003)
	_panel(naming, Vector3(0, 0.79, -1.095), Vector3(1.5, 0.68, 0.02), Color(0.6, 0.6, 0.6))
	var rows := ["1234567890", "QWERTYUIOP", "ASDFGHJKL", "ZXCVBNM"]
	for r in rows.size():
		for i in rows[r].length():
			var key: String = rows[r][i]
			_button(naming, Vector3(-0.63 + i * 0.14 + r * 0.03, 1.05 - r * 0.15, -1.06), key, Color(0.3, 0.3, 0.35), "vletter", key, 0.12)
	_button(naming, Vector3(0.45, 0.6, -1.06), "DEL", Color(0.55, 0.15, 0.15), "vdelete", null, 0.2)
	_button(naming, Vector3(0.68, 0.45, -1.06), "Next", Color(0.45, 0.45, 0.62), "vnext", "colour", 0.26)

	var colouring := _menu_panel("colour", room)
	_panel_text("Choose your vessle's Colour", Vector3(0, 1.43, -1.09), colouring, 0.0032)
	swatch = MeshInstance3D.new()
	var square := BoxMesh.new()
	square.size = Vector3(0.4, 0.4, 0.02)
	swatch.mesh = square
	swatch.position = Vector3(-0.55, 1.05, -1.09)
	colouring.add_child(swatch)
	var inks := [Color(1, 0, 0), Color(0.3, 1, 0), Color(0, 0, 1)]
	for k in 3:
		var y := 1.18 - k * 0.22
		_panel(colouring, Vector3(0.11, y, -1.09), Vector3(0.68, 0.035, 0.015), Color(0.22, 0.17, 0.17))
		var handle := _ball(0.001, _flat(inks[k]), Vector3(-0.2, y, -1.07), colouring)
		var knob := BoxMesh.new()
		knob.size = Vector3(0.1, 0.13, 0.04)
		handle.mesh = knob
		sliders.append({"handle": handle, "y": y})
	_button(colouring, Vector3(0.68, 0.5, -1.06), "Done", Color(0.45, 0.45, 0.62), "vnext", "done", 0.26)
	_button(naming, Vector3(-0.68, 0.45, -1.06), "Back", Color(0.45, 0.45, 0.62), "vback", null, 0.26)
	_button(colouring, Vector3(-0.68, 0.5, -1.06), "Back", Color(0.45, 0.45, 0.62), "vback", null, 0.26)
	_unlit(menu_board)
	build_root = self
	_show_menu("title")

func _show_menu(which: String) -> void:
	for title in menu_panels:
		menu_panels[title].visible = title == which

# the menu looks the same whatever the lights outside are doing
func _unlit(node: Node) -> void:
	var mesh := node as MeshInstance3D
	if mesh and mesh.material_override is StandardMaterial3D:
		mesh.material_override = _glow(mesh.material_override.albedo_color)
	var label := node as Label3D
	if label:
		label.render_priority = 1
	for child in node.get_children():
		_unlit(child)

# hang the panel in front of wherever you are looking when the headset wakes up
func _place_menu() -> void:
	var ahead := -camera.global_basis.z
	var turn := Basis(Vector3.UP, atan2(-ahead.x, -ahead.z))
	menu_board.global_transform = Transform3D(turn, camera.global_position + turn * Vector3(0, -1.0, -0.35))

# one frame of the main menu: you stand still and point
func _menu_frame() -> void:
	if not menu_placed and camera.position.y > 0.2:
		menu_placed = true
		_place_menu()
	player.velocity = Vector3.ZERO
	chest.visible = false
	for i in 2:
		var input := _hand_input(i)
		hands[i].visible = not input.is_empty()
		if input.is_empty():
			_laser(i, Vector3.ZERO, Vector3.ZERO, false)
			continue
		hands[i].global_position = input.pos
		hands[i].global_basis = input.basis
		_curl(hands[i], input.trigger, input.grip)
		var pointer: Node3D = aims[i] if not hand_mode[i] and aims[i].get_has_tracking_data() else hands[i]
		_laser(i, pointer.global_position, -pointer.global_basis.z.normalized(), input.trigger > 0.6)

# where a ray meets the flat face at depth z of something, or nothing
func _meet(node: Node3D, from: Vector3, way: Vector3, z: float) -> Dictionary:
	var start := node.to_local(from)
	var step := node.global_basis.inverse() * way
	if absf(step.z) < 0.001:
		return {}
	var t := (z - start.z) / step.z
	if t <= 0.0:
		return {}
	return {"t": t, "at": start + step * t}

# point a hand's laser; squeezing the trigger presses what it is on
func _laser(i: int, from: Vector3, way: Vector3, pulled: bool) -> void:
	var on = null
	var length := 3.0
	if way != Vector3.ZERO:
		for b in buttons:
			var node: Node3D = b.node
			if not menu_board.is_ancestor_of(node) or not node.is_visible_in_tree():
				continue
			var hit := _meet(node, from, way, b.half.z)
			if not hit.is_empty() and hit.t < length and absf(hit.at.x) < b.half.x and absf(hit.at.y) < b.half.y:
				on = b
				length = hit.t
		var colouring: Node3D = menu_panels.colour
		if on == null and colouring.visible:
			var hit := _meet(colouring, from, way, -1.07)
			if not hit.is_empty() and hit.at.x > -0.32 and hit.at.x < 0.54:
				for k in 3:
					if absf(hit.at.y - sliders[k].y) < 0.1:
						length = hit.t
						if pulled:
							_slide(i, k, hit.at.x)
		if on == null and length == 3.0:
			var hit := _meet(menu_board, from, way, -1.1)
			if not hit.is_empty() and hit.t < length:
				length = hit.t
	if hovered[i] != null and hovered[i] != on:
		hovered[i].node.scale = Vector3.ONE
	hovered[i] = on
	beams[i].visible = way != Vector3.ZERO
	dots[i].visible = beams[i].visible
	if beams[i].visible:
		var up := Vector3.RIGHT if absf(way.dot(Vector3.UP)) > 0.99 else Vector3.UP
		beams[i].global_transform = Transform3D(Basis.looking_at(way, up), from + way * length / 2.0)
		beams[i].scale = Vector3(1, 1, length)
		dots[i].global_position = from + way * length
	if on != null:
		on.node.scale = Vector3.ONE * 1.12
		if pulled and not pulls[i]:
			on.node.scale = Vector3.ONE
			_press(on.action, on.value)
			_play("click", dots[i].global_position)
			_buzz(i, 0.5, 0.04)
	pulls[i] = pulled

func _slide(hand: int, k: int, x: float) -> void:
	var value := clampi(roundi((x + 0.2) / 0.62 * 9.0), 0, 9)
	if value != rgb[k]:
		rgb[k] = value
		_buzz(hand, 0.3, 0.02)
		_apply_settings()

func _hide_lasers() -> void:
	for i in 2:
		beams[i].visible = false
		dots[i].visible = false
		pulls[i] = true

func _after_menu() -> void:
	if not online and not (net and net.socket):
		_connect()
	if tutorial_done:
		_enter_game()
	else:
		_hide_lasers()
		_teleport(SKY + Vector3(0, 0.75, 8))

func _enter_game() -> void:
	_show_menu("title")
	_hide_lasers()
	_teleport(STUMP_AT + Vector3(0, HIGH + 0.75, 0))
	if not online and not (net and net.socket):
		_connect()

# ---------- gore (horror mode only, cartoon style, can be switched off) ----------
# Dying to something unknown, like the hurt box, bursts you into organs that fly about the room.

func _gore() -> AudioStreamWAV:
	var rate := 22050
	var count := int(0.8 * rate)
	var data := PackedByteArray()
	data.resize(count * 2)
	var low := 0.0
	for i in count:
		var t := float(i) / rate
		low = lerpf(low, randf_range(-1.0, 1.0), 0.12)
		var wet := low * exp(-t * 5.0) * 1.6
		var thump := sin(TAU * (70.0 - t * 40.0) * t) * exp(-t * 9.0) * 0.9
		var crackle := (randf_range(-1.0, 1.0) if randf() < 0.01 else 0.0) * exp(-t * 3.0)
		data.encode_s16(i * 2, int(clampf(wet + thump + crackle, -1.0, 1.0) * 28000))
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = rate
	wav.data = data
	return wav

func _organ(kind: String) -> Node3D:
	var root := Node3D.new()
	var red := _material(Color(0.75, 0.05, 0.08))
	var pink := _material(Color(0.95, 0.5, 0.55))
	var dark := _material(Color(0.4, 0.08, 0.1))
	match kind:
		"heart":
			_ball(0.07, red, Vector3.ZERO, root).scale = Vector3(1.0, 1.15, 0.9)
			_ball(0.04, red, Vector3(0.04, 0.07, 0), root)
			_ball(0.04, dark, Vector3(-0.03, 0.08, 0), root)
		"lung":
			_ball(0.09, pink, Vector3.ZERO, root).scale = Vector3(0.7, 1.3, 0.6)
		"liver":
			_ball(0.1, dark, Vector3.ZERO, root).scale = Vector3(1.5, 0.7, 1.0)
		"stomach":
			_ball(0.08, _material(Color(0.85, 0.4, 0.4)), Vector3.ZERO, root).scale = Vector3(1.3, 0.9, 0.9)
		"gut":
			for k in 8:
				_ball(0.035, pink, Vector3(k * 0.045 - 0.16, sin(k * 1.1) * 0.05, cos(k * 0.9) * 0.03), root)
		"eye":
			_ball(0.032, _material(Color(0.95, 0.95, 0.9)), Vector3.ZERO, root)
			_ball(0.014, _material(Color(0.05, 0.05, 0.05)), Vector3(0, 0, 0.026), root)
		"bone":
			var shaft := CylinderMesh.new()
			shaft.top_radius = 0.014
			shaft.bottom_radius = 0.014
			shaft.height = 0.25
			var bone := _material(Color(0.95, 0.93, 0.85))
			_mesh(shaft, bone, Vector3.ZERO, root)
			_ball(0.024, bone, Vector3(0, 0.125, 0), root)
			_ball(0.024, bone, Vector3(0, -0.125, 0), root)
		"strip":
			var ribbon := BoxMesh.new()
			ribbon.size = Vector3(0.22, 0.015, 0.05)
			_mesh(ribbon, _material(Color(0.8, 0.1, 0.15)), Vector3.ZERO, root)
		_:
			_ball(0.05, _material(Color(0.6, 0.12, 0.1)), Vector3.ZERO, root).scale = Vector3(1.0, 0.8, 1.2)
	return root

# ---- wounds on the body: more cuts the fewer hearts you have ----

func _wound_cat(cat: Node3D, level: int, min_size: float, cut_size: float) -> void:
	var old := cat.get_node_or_null("Wounds")
	if old:
		cat.remove_child(old)
		old.queue_free()
	if level <= 0:
		return
	var parts: Array = []
	for child in cat.get_children():
		if child is MeshInstance3D and (child as MeshInstance3D).mesh:
			var box: AABB = (child as MeshInstance3D).mesh.get_aabb()
			if maxf(box.size.x, maxf(box.size.y, box.size.z)) * (child as Node3D).scale.x >= min_size:
				parts.append(child)
	if parts.is_empty():
		return
	var holder := Node3D.new()
	holder.name = "Wounds"
	cat.add_child(holder)
	var rng := RandomNumberGenerator.new()
	rng.seed = 77 + level
	var gash := _material(Color(0.3, 0.0, 0.03))
	var flesh := _material(Color(0.95, 0.2, 0.25))
	var blood := _material(Color(0.55, 0.02, 0.05))
	for k in level * 4 + 1:
		var part: MeshInstance3D = parts[rng.randi() % parts.size()]
		var box: AABB = part.mesh.get_aabb()
		var half: Vector3 = (part.transform.basis * (box.size / 2.0)).abs()
		var centre: Vector3 = part.transform * (box.position + box.size / 2.0)
		var way := Vector3(rng.randf_range(-1.0, 1.0), rng.randf_range(-0.3, 1.0), rng.randf_range(-1.0, 1.0)).normalized()
		var at := centre + way * half
		var cut := Node3D.new()
		cut.position = at
		var up_hint := Vector3.FORWARD if absf(way.y) > 0.95 else Vector3.UP
		cut.basis = Basis.looking_at(-way, up_hint) * Basis(Vector3.BACK, rng.randf() * PI)
		holder.add_child(cut)
		var slash := BoxMesh.new()
		slash.size = Vector3(cut_size, cut_size * 0.12, cut_size * 0.08)
		_mesh(slash, gash, Vector3.ZERO, cut)
		var inner := BoxMesh.new()
		inner.size = Vector3(cut_size * 0.86, cut_size * 0.05, cut_size * 0.1)
		_mesh(inner, flesh, Vector3.ZERO, cut)
		# blood runs down from it
		var run := CylinderMesh.new()
		run.top_radius = cut_size * 0.04
		run.bottom_radius = cut_size * 0.02
		var length := cut_size * rng.randf_range(0.6, 1.8)
		run.height = length
		_mesh(run, blood, at + Vector3(0, -length / 2.0, 0), holder)
		if level >= 2 and k % 2 == 0:
			# a deep one: a dark open hole with bone showing
			_ball(cut_size * 0.28, gash, Vector3.ZERO, cut).scale = Vector3(1.0, 0.7, 0.25)
			var bone := BoxMesh.new()
			bone.size = Vector3(cut_size * 0.3, cut_size * 0.06, cut_size * 0.06)
			_mesh(bone, _material(Color(0.95, 0.93, 0.85)), Vector3(0, 0, cut_size * 0.05), cut)

func _wounds_apply(level: int) -> void:
	for h in hands:
		_wound_cat(h, level, 0.03, 0.045)
	_wound_cat(cam_avatar, level, 0.12, 0.16)
	wound_level = level

# ---- the explosion ----

func _gore_screen_splat() -> void:
	if gore_screen == null:
		gore_screen = Node3D.new()
		camera.add_child(gore_screen)
	var paint := _hud_mat(Color(0.5, 0.0, 0.03, 0.88))
	for i in 16:
		var blob := _ball(randf_range(0.04, 0.13), paint, Vector3(randf_range(-0.3, 0.3), randf_range(-0.2, 0.25), -0.4), gore_screen)
		blob.scale = Vector3(1.0, randf_range(1.0, 1.6), 0.05)
	_layers(gore_screen, 4)

func _gore_burst(at: Vector3) -> void:
	if not gore_on:
		return
	if gore_root == null:
		gore_root = Node3D.new()
		add_child(gore_root)
	var kinds := ["heart", "lung", "lung", "liver", "liver", "stomach", "stomach", "gut", "gut", "gut", "gut", "eye", "eye",
		"bone", "bone", "bone", "bone", "bone", "bone", "bone", "bone", "chunk", "chunk", "chunk", "chunk", "chunk", "chunk", "chunk",
		"chunk", "chunk", "chunk", "chunk", "chunk", "chunk", "strip", "strip", "strip", "strip", "strip", "strip"]
	for kind in kinds:
		var node := _organ(kind)
		node.position = at
		gore_root.add_child(node)
		_gore_launch(node, 0.06, false, randf_range(3.5, 9.0))
	# the cat itself comes apart: head, both paws, tufts of fur
	var head := Cats.body(skin)
	head.scale = Vector3.ONE * 0.55
	head.position = at
	gore_root.add_child(head)
	_gore_launch(head, 0.14, false, randf_range(3.0, 6.0))
	for left in [true, false]:
		var paw := _paw(skin, 2 if left else 0)
		paw.position = at
		gore_root.add_child(paw)
		_gore_launch(paw, 0.07, false, randf_range(4.0, 8.0))
	for i in 18:
		var tuft := _ball(0.04, skin, at, gore_root)
		tuft.scale = Vector3(1.0, 0.6, 1.4)
		_gore_launch(tuft, 0.03, false, randf_range(2.0, 8.0))
	for i in 130:
		var drop := _ball(randf_range(0.015, 0.03), _material(Color(0.6, 0.02, 0.04)), at, gore_root)
		_gore_launch(drop, 0.02, true, randf_range(2.0, 11.0))
	# a flash of red and a pool that spreads under you
	var shell := SphereMesh.new()
	shell.radius = 0.5
	shell.height = 1.0
	var glow := StandardMaterial3D.new()
	glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glow.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glow.albedo_color = Color(0.9, 0.05, 0.05, 0.5)
	glow.cull_mode = BaseMaterial3D.CULL_DISABLED
	gore_wave = _mesh(shell, glow, at, gore_root)
	gore_wave_t = 0.0
	var pool := CylinderMesh.new()
	pool.top_radius = 1.0
	pool.bottom_radius = 1.0
	pool.height = 0.004
	gore_pool = _mesh(pool, _material(Color(0.35, 0.0, 0.03)), Vector3(at.x, _horror_ground(at) + 0.006, at.z), gore_root)
	gore_pool.scale = Vector3(0.1, 1.0, 0.1)
	gore_pool_t = 0.0
	_gore_screen_splat()
	horror_flash = 2.0
	_play("gore", at)
	_play("gore", at)
	_buzz(0, 1.0, 0.6)
	_buzz(1, 1.0, 0.6)
	chest.visible = false
	for h in hands:
		h.scale = Vector3.ZERO
	cam_avatar.visible = false

func _gore_launch(node: Node3D, radius: float, drop: bool, speed: float) -> void:
	var way := Vector3(randf_range(-1.0, 1.0), randf_range(0.4, 1.7), randf_range(-1.0, 1.0)).normalized()
	gore_pieces.append({"node": node, "vel": way * speed, "spin": Vector3(randf_range(-10, 10), randf_range(-10, 10), randf_range(-10, 10)), "rest": false, "r": radius, "drop": drop})

func _gore_clear() -> void:
	gore_pieces.clear()
	gore_splats = 0
	gore_wave = null
	gore_pool = null
	if gore_root:
		for child in gore_root.get_children():
			child.queue_free()
	if gore_screen:
		for child in gore_screen.get_children():
			child.queue_free()
	chest.visible = true
	for h in hands:
		h.scale = Vector3.ONE
	cam_avatar.visible = cam_on

func _splat(pos: Vector3, tilt: Vector3, width: float) -> void:
	if gore_splats >= 140:
		return
	gore_splats += 1
	var pool := CylinderMesh.new()
	pool.top_radius = width
	pool.bottom_radius = width
	pool.height = 0.004
	var spot := _mesh(pool, _material(Color(0.4, 0.0, 0.03).lerp(Color(0.65, 0.02, 0.05), randf())), pos, gore_root)
	spot.rotation = tilt

func _gore_frame(delta: float) -> void:
	if gore_wave:
		gore_wave_t += delta
		gore_wave.scale = Vector3.ONE * (0.3 + gore_wave_t * 14.0)
		(gore_wave.material_override as StandardMaterial3D).albedo_color = Color(0.9, 0.05, 0.05, maxf(0.5 - gore_wave_t * 1.4, 0.0))
		if gore_wave_t > 0.4:
			gore_wave.queue_free()
			gore_wave = null
	if gore_pool:
		gore_pool_t += delta
		var spread := minf(0.1 + gore_pool_t * 0.7, 1.8)
		gore_pool.scale = Vector3(spread, 1.0, spread)
	if gore_screen:
		for blob in gore_screen.get_children():
			(blob as Node3D).position.y -= delta * 0.012
			(blob as Node3D).scale.y += delta * 0.12
	for piece in gore_pieces:
		if piece.rest:
			continue
		var node: Node3D = piece.node
		var vel: Vector3 = piece.vel
		vel.y -= 9.8 * delta
		node.position += vel * delta
		node.rotation += (piece.spin as Vector3) * delta
		# the room has walls, and they get splattered
		for axis in [0, 2]:
			var lo: float = (HORROR_AT.x if axis == 0 else HORROR_AT.z) - 249.3
			var hi: float = lo + 498.6
			if node.position[axis] < lo or node.position[axis] > hi:
				var past_low: bool = node.position[axis] < lo
				node.position[axis] = clampf(node.position[axis], lo, hi)
				vel[axis] *= -0.35
				if past_low:
					vel[axis] = absf(vel[axis])
		if node.position.y > 40.0:
			node.position.y = 40.0
			vel.y = -absf(vel.y) * 0.2
		var radius: float = piece.r
		var ground := _horror_ground(node.position)
		if node.position.y < ground + radius:
			node.position.y = ground + radius
			if absf(vel.y) > 1.2:
				vel.y = -vel.y * 0.3
				vel.x *= 0.7
				vel.z *= 0.7
				piece.spin = (piece.spin as Vector3) * 0.6
				if not piece.drop and randf() < 0.6:
					_splat(Vector3(node.position.x, ground + 0.008, node.position.z), Vector3.ZERO, randf_range(0.15, 0.4))
			else:
				piece.rest = true
				vel = Vector3.ZERO
				if not piece.drop or randf() < 0.5:
					_splat(Vector3(node.position.x, ground + 0.008, node.position.z), Vector3.ZERO, randf_range(0.06, 0.16) if piece.drop else randf_range(0.2, 0.5))
		piece.vel = vel



# ---------- HORROR MODE (very early test): hearts, sanity, and three boxes to try them on ----------
# A plain daytime forest with a HEAL pad, a HURT pad and a SANITY pad, and the mimic.
# Hearts: 3. Sanity: starts at 100% and falls by 1% every 2 minutes.

const HORROR_HALF := 249.4

# The forest is built the first time you enter it: it is big.
func _horror_build_once() -> void:
	if horror_built:
		return
	horror_built = true
	_build_horror()

# the height of the ground at a spot of the forest (x, z measured from its centre)
func _hill(x: float, z: float) -> float:
	if horror_noise == null:
		horror_noise = FastNoiseLite.new()
		horror_noise.seed = 4242
		horror_noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
		horror_noise.frequency = 0.007
		horror_noise.fractal_octaves = 3
	var h: float = horror_noise.get_noise_2d(x, z) * 13.0 + 9.0
	h += horror_noise.get_noise_2d(x * 4.0 + 100.0, z * 4.0) * 1.2
	h = maxf(h, 0.0)
	# flat ground where you start and at the sign
	var near_start := smoothstep(18.0, 50.0, Vector2(x, z).distance_to(Vector2(0, 10)))
	var near_sign := smoothstep(14.0, 36.0, Vector2(x, z).distance_to(Vector2(0, -246)))
	return h * minf(near_start, near_sign)

func _horror_ground(p: Vector3) -> float:
	return HORROR_AT.y + _hill(p.x - HORROR_AT.x, p.z - HORROR_AT.z)

func _build_horror() -> void:
	var room := Node3D.new()
	room.position = HORROR_AT
	add_child(room)
	build_root = room
	_horror_terrain(room)
	for side in [-1.0, 1.0]:
		_barrier(Vector3(side * 250.6, 40, 0), Vector3(1, 100, 502))
		_barrier(Vector3(0, 40, side * 250.6), Vector3(502, 100, 1))
	# the white sign at the far edge of the forest
	_panel(room, Vector3(0, 2.4, -246.0), Vector3(7.0, 3.4, 0.12), Color(1.0, 1.0, 1.0))
	_panel(room, Vector3(-3.0, 0.7, -246.0), Vector3(0.14, 1.4, 0.14), Color(0.35, 0.27, 0.2))
	_panel(room, Vector3(3.0, 0.7, -246.0), Vector3(0.14, 1.4, 0.14), Color(0.35, 0.27, 0.2))
	var writing := _cam_text("ТЫ НЕ ДОЛЖЕН БЫТЬ ЗДЕСЬ\nОН СЛЫШИТ КАЖДОЕ СЛОВО\nНЕ ОСКОРБЛЯЙ ЕГО", Vector3(0, 2.4, -245.92), room, 0.013)
	writing.modulate = Color(0.05, 0.05, 0.05)
	writing.outline_modulate = Color(0.05, 0.05, 0.05)
	_horror_trees(room)
	_horror_plants(room)
	horror_zones.clear()
	build_root = self
	_build_mimic()

# rolling hills: one mesh, with a solid copy to walk on
func _horror_terrain(room: Node3D) -> void:
	var cell := 4.0
	var count := 125
	var heights: Array = []
	for iz in count + 1:
		var row := PackedFloat32Array()
		for ix in count + 1:
			row.append(_hill(-250.0 + ix * cell, -250.0 + iz * cell))
		heights.append(row)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var corners := [[0, 0], [1, 0], [0, 1], [1, 0], [1, 1], [0, 1]]
	for iz in count:
		for ix in count:
			for c in corners:
				var gx: int = ix + c[0]
				var gz: int = iz + c[1]
				var h: float = heights[gz][gx]
				var left: float = heights[gz][maxi(gx - 1, 0)]
				var right: float = heights[gz][mini(gx + 1, count)]
				var back: float = heights[maxi(gz - 1, 0)][gx]
				var front: float = heights[mini(gz + 1, count)][gx]
				var normal := Vector3(left - right, 2.0 * cell, back - front).normalized()
				var steep := 1.0 - normal.y
				var paint := Color(0.24, 0.5, 0.17).lerp(Color(0.46, 0.68, 0.26), clampf(h / 18.0, 0.0, 1.0))
				paint = paint.lerp(Color(0.45, 0.35, 0.24), clampf((steep - 0.12) * 6.0, 0.0, 0.85))
				paint = paint.darkened(0.12 * sin(gx * 1.7) * sin(gz * 1.3))
				st.set_color(paint)
				st.set_normal(normal)
				st.set_uv(Vector2(gx, gz))
				st.add_vertex(Vector3(-250.0 + gx * cell, h, -250.0 + gz * cell))
	var mesh := st.commit()
	var look := StandardMaterial3D.new()
	_textured(look, "grass", 0.12, true)
	look.vertex_color_use_as_albedo = true
	look.roughness = 1.0
	var ground := StaticBody3D.new()
	ground.set_meta("surface", "grass")
	var shape := CollisionShape3D.new()
	shape.shape = mesh.create_trimesh_shape()
	ground.add_child(shape)
	var skin_mesh := MeshInstance3D.new()
	skin_mesh.mesh = mesh
	skin_mesh.material_override = look
	ground.add_child(skin_mesh)
	room.add_child(ground)

# thousands of trees: drawn in chunks with MultiMesh, and one solid body per chunk
func _horror_trees(room: Node3D) -> void:
	var random := RandomNumberGenerator.new()
	random.seed = 777
	var cells := {}
	for i in 1800:
		var spot := Vector2(random.randf_range(-244.0, 244.0), random.randf_range(-244.0, 244.0))
		if i >= 1500:
			# a thick edge to the forest, so the world seems to carry on
			var side := random.randi_range(0, 3)
			var along := random.randf_range(-244.0, 244.0)
			var depth := random.randf_range(2.0, 8.0)
			spot = [Vector2(along, -250.0 + depth), Vector2(along, 250.0 - depth), Vector2(-250.0 + depth, along), Vector2(250.0 - depth, along)][side]
		var radius := random.randf_range(0.3, 0.6)
		var height := random.randf_range(5.0, 8.0)
		if spot.distance_to(Vector2(0, 10)) < 18.0 or (absf(spot.x) < 9.0 and spot.y < -228.0):
			continue
		var key := Vector2i(floori((spot.x + 250.0) / 100.0), floori((spot.y + 250.0) / 100.0))
		if not cells.has(key):
			cells[key] = []
		cells[key].append([spot, radius, height])
	var trunk_mesh := CylinderMesh.new()
	trunk_mesh.top_radius = 0.4
	trunk_mesh.bottom_radius = 0.5
	trunk_mesh.height = 1.0
	trunk_mesh.radial_segments = 8
	trunk_mesh.rings = 1
	var leaf_mesh := SphereMesh.new()
	leaf_mesh.radius = 1.0
	leaf_mesh.height = 2.0
	leaf_mesh.radial_segments = 8
	leaf_mesh.rings = 4
	var bark := _material(Color(0.38, 0.27, 0.17), "bark", 0.5)
	var leaves := _material(Color(0.2, 0.55, 0.16), "leaves", 0.7)
	for key in cells.keys():
		var trees: Array = cells[key]
		var trunks_multi := MultiMesh.new()
		trunks_multi.transform_format = MultiMesh.TRANSFORM_3D
		trunks_multi.mesh = trunk_mesh
		trunks_multi.instance_count = trees.size()
		var leaves_multi := MultiMesh.new()
		leaves_multi.transform_format = MultiMesh.TRANSFORM_3D
		leaves_multi.mesh = leaf_mesh
		leaves_multi.instance_count = trees.size() * 2
		var body := StaticBody3D.new()
		body.set_meta("surface", "wood")
		room.add_child(body)
		for n in trees.size():
			var tree: Array = trees[n]
			var at: Vector2 = tree[0]
			var r: float = tree[1]
			var h: float = tree[2]
			var base := _hill(at.x, at.y) - 0.3
			trunks_multi.set_instance_transform(n, Transform3D(Basis.from_scale(Vector3(r * 2.0, h, r * 2.0)), Vector3(at.x, base + h / 2.0, at.y)))
			for k in 2:
				var s := random.randf_range(1.5, 2.2)
				var lift := base + h - 0.3 + k * 0.9
				leaves_multi.set_instance_transform(n * 2 + k, Transform3D(Basis.from_scale(Vector3(s, s * 0.9, s)), Vector3(at.x + random.randf_range(-0.6, 0.6), lift, at.y + random.randf_range(-0.6, 0.6))))
			var shape := CylinderShape3D.new()
			shape.radius = r
			shape.height = h
			var collision := CollisionShape3D.new()
			collision.shape = shape
			collision.position = Vector3(at.x, base + h / 2.0, at.y)
			body.add_child(collision)
		for pair in [[trunks_multi, bark], [leaves_multi, leaves]]:
			var node := MultiMeshInstance3D.new()
			node.multimesh = pair[0]
			node.material_override = pair[1]
			node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			node.visibility_range_end = 300.0
			room.add_child(node)

# grass, flowers, bushes and rocks
func _horror_plants(room: Node3D) -> void:
	var random := RandomNumberGenerator.new()
	random.seed = 99
	# a tuft of blades, crossed
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k in 7:
		var turn := k * 0.9
		var lean := Vector3(sin(turn), 0.0, cos(turn))
		var side := Vector3(cos(turn), 0.0, -sin(turn)) * 0.035
		var tall := 0.35 + 0.08 * (k % 3)
		var base := lean * 0.06
		var tip := base + lean * 0.08 + Vector3(0, tall, 0)
		st.set_normal(Vector3.UP)
		st.set_color(Color(0.15, 0.33, 0.1))
		st.add_vertex(base - side)
		st.set_color(Color(0.15, 0.33, 0.1))
		st.add_vertex(base + side)
		st.set_color(Color(0.55, 0.78, 0.3))
		st.add_vertex(tip)
	var tuft := st.commit()
	var grass_look := StandardMaterial3D.new()
	grass_look.vertex_color_use_as_albedo = true
	grass_look.cull_mode = BaseMaterial3D.CULL_DISABLED
	grass_look.roughness = 1.0
	var chunks := {}
	for i in 14000:
		var spot := Vector2(random.randf_range(-248.0, 248.0), random.randf_range(-248.0, 248.0))
		var key := Vector2i(floori((spot.x + 250.0) / 50.0), floori((spot.y + 250.0) / 50.0))
		if not chunks.has(key):
			chunks[key] = []
		chunks[key].append(spot)
	for key in chunks.keys():
		var spots: Array = chunks[key]
		var multi := MultiMesh.new()
		multi.transform_format = MultiMesh.TRANSFORM_3D
		multi.mesh = tuft
		multi.instance_count = spots.size()
		for n in spots.size():
			var at: Vector2 = spots[n]
			var scale_by := random.randf_range(0.8, 1.7)
			var basis := Basis(Vector3.UP, random.randf_range(0.0, TAU)).scaled(Vector3(scale_by, scale_by, scale_by))
			multi.set_instance_transform(n, Transform3D(basis, Vector3(at.x, _hill(at.x, at.y), at.y)))
		var node := MultiMeshInstance3D.new()
		node.multimesh = multi
		node.material_override = grass_look
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.visibility_range_end = 70.0
		room.add_child(node)
	# flowers
	var bloom := SphereMesh.new()
	bloom.radius = 0.07
	bloom.height = 0.14
	bloom.radial_segments = 6
	bloom.rings = 3
	var bloom_look := StandardMaterial3D.new()
	bloom_look.vertex_color_use_as_albedo = true
	var petals := [Color(1.0, 1.0, 1.0), Color(1.0, 0.85, 0.2), Color(0.95, 0.4, 0.6), Color(0.6, 0.4, 0.95), Color(1.0, 0.5, 0.2)]
	var flowers := MultiMesh.new()
	flowers.transform_format = MultiMesh.TRANSFORM_3D
	flowers.use_colors = true
	flowers.mesh = bloom
	flowers.instance_count = 700
	for n in 700:
		var at := Vector2(random.randf_range(-245.0, 245.0), random.randf_range(-245.0, 245.0))
		flowers.set_instance_transform(n, Transform3D(Basis.IDENTITY, Vector3(at.x, _hill(at.x, at.y) + 0.38, at.y)))
		flowers.set_instance_color(n, petals[random.randi_range(0, petals.size() - 1)])
	var flower_node := MultiMeshInstance3D.new()
	flower_node.multimesh = flowers
	flower_node.material_override = bloom_look
	flower_node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	flower_node.visibility_range_end = 90.0
	room.add_child(flower_node)
	# bushes
	var shrub := SphereMesh.new()
	shrub.radius = 1.0
	shrub.height = 2.0
	shrub.radial_segments = 8
	shrub.rings = 4
	var bushes := MultiMesh.new()
	bushes.transform_format = MultiMesh.TRANSFORM_3D
	bushes.mesh = shrub
	bushes.instance_count = 260
	for n in 260:
		var at := Vector2(random.randf_range(-245.0, 245.0), random.randf_range(-245.0, 245.0))
		if at.distance_to(Vector2(0, 10)) < 12.0:
			at += Vector2(40, 0)
		var s := random.randf_range(0.6, 1.3)
		bushes.set_instance_transform(n, Transform3D(Basis.from_scale(Vector3(s * 1.2, s * 0.8, s * 1.2)), Vector3(at.x, _hill(at.x, at.y) + 0.2, at.y)))
	var bush_node := MultiMeshInstance3D.new()
	bush_node.multimesh = bushes
	bush_node.material_override = _material(Color(0.14, 0.42, 0.14), "leaves", 0.9)
	bush_node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	bush_node.visibility_range_end = 200.0
	room.add_child(bush_node)
	# rocks, solid, to climb on
	var rock_mesh := SphereMesh.new()
	rock_mesh.radius = 1.0
	rock_mesh.height = 2.0
	rock_mesh.radial_segments = 8
	rock_mesh.rings = 4
	var rocks := MultiMesh.new()
	rocks.transform_format = MultiMesh.TRANSFORM_3D
	rocks.mesh = rock_mesh
	rocks.instance_count = 110
	var rock_body := StaticBody3D.new()
	rock_body.set_meta("surface", "rock")
	room.add_child(rock_body)
	for n in 110:
		var at := Vector2(random.randf_range(-245.0, 245.0), random.randf_range(-245.0, 245.0))
		if at.distance_to(Vector2(0, 10)) < 14.0:
			at += Vector2(0, -40)
		var s := random.randf_range(0.5, 2.0)
		var centre := Vector3(at.x, _hill(at.x, at.y) + s * 0.1, at.y)
		rocks.set_instance_transform(n, Transform3D(Basis(Vector3.UP, random.randf_range(0.0, TAU)).scaled(Vector3(s * 1.3, s * 0.8, s)), centre))
		var ball := SphereShape3D.new()
		ball.radius = s * 0.8
		var hit := CollisionShape3D.new()
		hit.shape = ball
		hit.position = centre
		rock_body.add_child(hit)
	var rock_node := MultiMeshInstance3D.new()
	rock_node.multimesh = rocks
	rock_node.material_override = _material(Color(0.5, 0.5, 0.52), "rock", 0.5)
	rock_node.visibility_range_end = 250.0
	room.add_child(rock_node)

# ---------- the mimic: looks like a player until you insult it ----------

func _build_mimic() -> void:
	mimic = Node3D.new()
	add_child(mimic)
	mimic_cat = _critter(Cats.fur_material(COLOURS[5 % COLOURS.size()]))
	mimic_cat.get_node("Tag").text = "PEPPER7"
	mimic.add_child(mimic_cat)
	mimic_true = Node3D.new()
	mimic_true.visible = false
	mimic.add_child(mimic_true)
	var black := _material(Color(0.02, 0.02, 0.025))
	var sclera := _glow(Color(0.95, 0.88, 0.85))
	var iris := _material(Color(0.04, 0.02, 0.02))
	var blood := _material(Color(0.55, 0.04, 0.05))
	for side in [-1.0, 1.0]:
		var leg := CylinderMesh.new()
		leg.top_radius = 0.035
		leg.bottom_radius = 0.028
		leg.height = 1.0
		_mesh(leg, black, Vector3(side * 0.07, 0.5, 0), mimic_true)
		var arm := CylinderMesh.new()
		arm.top_radius = 0.025
		arm.bottom_radius = 0.018
		arm.height = 1.3
		var limb := _mesh(arm, black, Vector3(side * 0.18, 1.15, 0.03), mimic_true)
		limb.rotation.z = side * 0.05
	var chest := BoxMesh.new()
	chest.size = Vector3(0.22, 0.9, 0.1)
	_mesh(chest, black, Vector3(0, 1.45, 0), mimic_true)
	var neck := CylinderMesh.new()
	neck.top_radius = 0.025
	neck.bottom_radius = 0.03
	neck.height = 0.35
	_mesh(neck, black, Vector3(0, 2.0, 0), mimic_true)
	mimic_head = Node3D.new()
	mimic_head.position = Vector3(0, 2.25, 0)
	mimic_true.add_child(mimic_head)
	_ball(0.14, black, Vector3.ZERO, mimic_head).scale = Vector3(0.8, 1.4, 0.85)
	# no mouth: just two bloodshot eyes
	for side in [-1.0, 1.0]:
		_ball(0.05, blood, Vector3(side * 0.065, 0.045, 0.092), mimic_head).scale = Vector3(1.0, 0.9, 0.6)
		_ball(0.046, sclera, Vector3(side * 0.065, 0.06, 0.1), mimic_head).scale = Vector3(1.0, 0.95, 0.6)
		_ball(0.03, iris, Vector3(side * 0.065, 0.058, 0.125), mimic_head).scale = Vector3(1.0, 1.0, 0.4)
		_ball(0.007, _glow(Color.WHITE), Vector3(side * 0.065 - 0.01, 0.07, 0.134), mimic_head)
	mimic_true.scale = Vector3.ONE * 1.2
	_mimic_reset()

func _mimic_ground() -> void:
	mimic.global_position.y = _horror_ground(mimic.global_position)

func _mimic_reset() -> void:
	if mimic == null:
		return
	mimic_state = 0
	mimic_cat.visible = true
	mimic_true.visible = false
	mimic_true.rotation = Vector3.ZERO
	mimic_head.rotation = Vector3.ZERO
	mimic_head.scale = Vector3.ONE
	mimic_black = false
	mimic_kill = 0.0
	mimic_unseen = 99.0
	mic_talk = 0.0
	mimic_gaze = 0.0
	var random := RandomNumberGenerator.new()
	random.randomize()
	mimic.position = HORROR_AT + Vector3(random.randf_range(-90, 90), 0, random.randf_range(-90, 20))
	mimic_goal = mimic.position
	mimic_wait = random.randf_range(1.0, 3.0)
	_mimic_ground()

# the words: anything that sounds like it wakes it up
func _horror_say(words: String) -> void:
	var low := words.to_lower()
	if area != Area.HORROR or mimic == null or mimic_state != 0 or horror_dead > 0.0:
		return
	for word in ["suka", "sooka", "sookah", "sukah", "сука"]:
		if low.contains(word):
			_mimic_reveal()
			return

# the game cannot tell words apart, so speaking into the microphone is what wakes it
func _horror_mic(delta: float) -> void:
	if mimic_state != 0 or horror_dead > 0.0:
		return
	var level := 0.0
	if mic_capture == null:
		_setup_mic()
	if (online and voice_on) or mic_capture == null:
		level = mic_level
	else:
		if OS.get_name() == "Android":
			var granted: bool = "android.permission.RECORD_AUDIO" in OS.get_granted_permissions()
			if granted and not mic_granted:
				mic_player.stop()
				mic_player.play()
			mic_granted = granted
		var count := mic_capture.get_frames_available()
		if count > 0:
			for frame in mic_capture.get_buffer(count):
				level = maxf(level, absf((frame.x + frame.y) * 1.5))
			level = minf(level * 2.0, 1.0)
	mic_state = "NO MIC" if mic_capture == null else ("HEARD YOU" if level > 0.06 else "LISTENING")
	if level > 0.06:
		mic_talk += delta
	else:
		mic_talk = maxf(mic_talk - delta * 2.0, 0.0)
	if mic_talk >= 0.3:
		mic_talk = 0.0
		_mimic_reveal()

func _mimic_reveal() -> void:
	mimic_state = 1
	_mini_react("alarm")
	var eye := camera.global_position
	var ahead := -camera.global_basis.z
	ahead.y = 0.0
	ahead = ahead.normalized() if ahead.length() > 0.01 else Vector3.FORWARD
	# it appears in front of you, out in the trees, and runs
	var turn := randf_range(-0.9, 0.9)
	var bearing := ahead.rotated(Vector3.UP, turn)
	mimic.global_position = Vector3(eye.x, HORROR_AT.y, eye.z) + bearing * 25.0
	_mimic_ground()
	mimic_cat.visible = false
	mimic_true.visible = true
	mimic_true.rotation.x = 0.3
	mimic_chase_clock = 0.0
	horror_flash = 1.0
	_play("scream", mimic.global_position)
	_play("scream", eye)
	_buzz(0, 1.0, 0.3)
	_buzz(1, 1.0, 0.3)

func _mimic_chase(delta: float) -> void:
	var eye := camera.global_position
	var flat := Vector3(eye.x - mimic.global_position.x, 0, eye.z - mimic.global_position.z)
	var gap := flat.length()
	mimic_chase_clock += delta
	if gap < 0.9:
		# it grabs you: it snaps right up to your face and its head swells and shakes
		mimic_state = 2
		mimic_kill = 0.9
		horror_lock = player.global_position
		mimic.global_position = Vector3(eye.x, mimic.global_position.y, eye.z) - flat.normalized() * 0.75
		mimic_true.rotation = Vector3(0.6, 0, 0)
		horror_flash = 1.0
		_play("scream", eye)
		_buzz(0, 1.0, 0.5)
		_buzz(1, 1.0, 0.5)
		return
	mimic.rotation.y = atan2(flat.x, flat.z)
	# Baldi-style: it freezes, then lunges, over and over, very fast, and its pose snaps
	var beat := fmod(mimic_chase_clock, 0.3)
	if beat < 0.14:
		var step := minf(28.0 * delta, maxf(gap - 0.5, 0.0))
		mimic.global_position += flat.normalized() * step
		_mimic_ground()
	if fmod(mimic_chase_clock, 0.3) < delta:
		mimic_true.rotation.z = randf_range(-0.12, 0.12)
		mimic_true.rotation.x = randf_range(0.15, 0.4)
		mimic_head.rotation = Vector3(randf_range(-0.3, 0.3), randf_range(-0.4, 0.4), randf_range(-0.5, 0.5))
		_play("tag", mimic.global_position)
	# a thudding in the controllers that gets stronger as it closes in
	if fmod(mimic_chase_clock, 0.35) < delta:
		var close := clampf(1.0 - gap / 25.0, 0.1, 1.0)
		_buzz(0, close, 0.08)
		_buzz(1, close, 0.08)
	if fmod(mimic_chase_clock, 2.5) < delta and mimic_chase_clock > 1.0:
		_play("scream", mimic.global_position)

func _mimic_kill_frame(delta: float) -> void:
	mimic_kill -= delta
	player.global_position = horror_lock
	player.velocity = Vector3.ZERO
	planted = [null, null]
	var eye := camera.global_position
	var flat := eye - mimic.global_position
	mimic.rotation.y = atan2(flat.x, flat.z)
	var t := Time.get_ticks_msec() / 1000.0
	mimic_head.rotation = Vector3(sin(t * 60.0) * 0.25, sin(t * 47.0) * 0.3, sin(t * 52.0) * 0.35)
	mimic_head.scale = Vector3.ONE * (1.0 + (0.9 - maxf(mimic_kill, 0.0)) * 1.2)
	horror_flash = maxf(horror_flash, 0.7)
	if mimic_kill <= 0.0:
		hearts = 0
		horror_dead = 3.0
		horror_note.text = "YOU DIED\nDon't call it a bitch\nin Russian"
		mimic_black = true
		horror_flash = 0.0
		_buzz(0, 1.0, 0.4)
		_buzz(1, 1.0, 0.4)

func _mimic_frame(delta: float) -> void:
	if mimic == null or not mimic_enabled:
		return
	if mimic_state == 1:
		_mimic_chase(delta)
		return
	if mimic_state == 2:
		_mimic_kill_frame(delta)
		return
	_horror_mic(delta)
	if mimic_state != 0:
		return
	var me := mimic.global_position
	var eye := camera.global_position
	var flat := Vector3(eye.x - me.x, 0, eye.z - me.z)
	if flat.length() < 12.0:
		# it just stands and watches you, like a player who has not said anything
		mimic.rotation.y = lerp_angle(mimic.rotation.y, atan2(flat.x, flat.z), minf(delta * 3.0, 1.0))
		mimic_cat.position.y = 0.0
	else:
		var to_goal := mimic_goal - me
		to_goal.y = 0.0
		if to_goal.length() < 0.5:
			mimic_wait -= delta
			mimic_cat.position.y = 0.0
			if mimic_wait <= 0.0:
				mimic_wait = randf_range(2.0, 5.0)
				mimic_goal = HORROR_AT + Vector3(randf_range(-150, 150), 0, randf_range(-150, 150))
		else:
			mimic.rotation.y = lerp_angle(mimic.rotation.y, atan2(to_goal.x, to_goal.z), minf(delta * 4.0, 1.0))
			mimic.global_position += to_goal.normalized() * 1.6 * delta
			_mimic_ground()
			mimic_cat.position.y = absf(sin(Time.get_ticks_msec() / 130.0)) * 0.03
	# seeing it costs 60% of your sanity
	var seen := false
	var to_it := me + Vector3(0, 0.6, 0) - eye
	if to_it.length() < 60.0 and (-camera.global_basis.z).dot(to_it.normalized()) > 0.85:
		var query := PhysicsRayQueryParameters3D.create(eye, me + Vector3(0, 0.6, 0), 1)
		seen = get_world_3d().direct_space_state.intersect_ray(query).is_empty()
	if seen:
		if mimic_unseen >= 15.0:
			sanity = maxi(sanity - 60, 0)
			horror_flash = maxf(horror_flash, 0.6)
			_play("tag", eye)
			_buzz(0, 0.6, 0.2)
			_buzz(1, 0.6, 0.2)
		mimic_unseen = 0.0
		# stare at it for 10 seconds and it stops pretending
		mimic_gaze += delta
		if mimic_gaze >= 10.0:
			mimic_gaze = 0.0
			_mimic_reveal()
			return
	else:
		mimic_unseen += delta
		mimic_gaze = 0.0

func _heart(parent: Node3D, pos: Vector3, size: float) -> Node3D:
	var root := Node3D.new()
	root.position = pos
	root.scale = Vector3.ONE * size
	parent.add_child(root)
	var paint := _hud_mat(Color(1.0, 0.15, 0.2))
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE
	var diamond := _mesh(quad, paint, Vector3.ZERO, root)
	diamond.rotation.z = PI / 4.0
	for side in [-1.0, 1.0]:
		var lobe := _ball(0.5, paint, Vector3(side * 0.354, 0.354, 0), root)
		lobe.scale.z = 0.02
	root.set_meta("paint", paint)
	return root

func _build_horror_hud() -> void:
	horror_hud = Node3D.new()
	horror_hud.position = Vector3(-0.34, 0, -0.9)
	horror_hud.visible = false
	camera.add_child(horror_hud)
	horror_hearts.clear()
	for i in 3:
		horror_hearts.append(_heart(horror_hud, Vector3(-0.14 + i * 0.14, -0.29, 0), 0.07))
	horror_text = _cam_text("SANITY 100%", Vector3(0, -0.365, 0), horror_hud, 0.0011)
	horror_text.no_depth_test = true
	horror_text.render_priority = 12
	_hud_bar(Vector3(0, -0.405, 0), Vector2(0.4, 0.03), Color(0.0, 0.0, 0.0, 0.6), horror_hud)
	horror_fill = _hud_bar(Vector3(0, -0.405, 0.001), Vector2(1.0, 0.022), Color(0.4, 0.65, 1.0), horror_hud)
	_layers(horror_hud, 4)
	horror_flash_quad = _hud_bar(Vector3(0, 0, -0.4), Vector2(3.0, 3.0), Color(1.0, 0.0, 0.0, 0.0), camera)
	horror_flash_quad.visible = false
	_layers(horror_flash_quad, 4)
	horror_note = _cam_text("", Vector3(0, 0.05, -0.9), camera, 0.003)
	horror_note.no_depth_test = true
	horror_note.render_priority = 12
	horror_note.modulate = Color(1.0, 0.25, 0.25)
	_layers(horror_note, 4)

func _horror_ensure() -> bool:
	if horror_hud == null:
		if camera == null:
			return false
		_build_horror_hud()
	return true

func _horror_start() -> void:
	_horror_ensure()
	hearts = 3
	sanity = 100
	sanity_clock = 0.0
	sanity_acc = 0.0
	horror_hurt = 0.0
	horror_heal = 0.0
	horror_dead = 0.0
	horror_flash = 0.0
	horror_note.text = ""
	_mimic_reset()
	_horror_show()

func _horror_zone() -> String:
	var head := camera.global_position
	var feet := player.global_position.y
	for zone in horror_zones:
		var c: Vector3 = zone.centre
		if absf(head.x - c.x) < 1.75 and absf(head.z - c.z) < 1.75 and feet < c.y + 2.6 and feet > c.y - 0.5:
			return zone.key
	return ""

func _horror_show() -> void:
	var wanted := clampi(3 - hearts, 0, 2) if horror_dead <= 0.0 else 0
	if wanted != wound_level:
		_wounds_apply(wanted)
	for i in 3:
		var paint: StandardMaterial3D = horror_hearts[i].get_meta("paint")
		paint.albedo_color = Color(1.0, 0.15, 0.2) if i < hearts else Color(0.25, 0.25, 0.3, 0.6)
	var words := "SANITY %d%%" % sanity
	if mimic != null and mimic_state == 0 and mic_state != "":
		words += "\nMIC: " + mic_state
	if horror_text.text != words:
		horror_text.text = words
	var share := sanity / 100.0
	horror_fill.scale.x = maxf(share, 0.001) * 0.4
	horror_fill.position.x = -0.2 + share * 0.2
	(horror_fill.material_override as StandardMaterial3D).albedo_color = Color(0.4, 0.65, 1.0).lerp(Color(0.9, 0.15, 0.2), 1.0 - share)

# ---------- FINAL BOSS: SPREAD (dev menu for now) ----------

func _enter_boss() -> void:
	_boss_build_once()
	_boss_start()
	_teleport(BOSS_AT + BOSS_SPAWN)

func _boss_build_once() -> void:
	if boss_built:
		return
	boss_built = true
	_build_boss()

func _boss_box(centre: Vector3, size: Vector3, tilt := 0.0, yaw := 0.0) -> void:
	var mesh := BoxMesh.new()
	mesh.size = size
	var shown := _mesh(mesh, boss_mat, centre, boss_tree)
	shown.rotation = Vector3(0, yaw, tilt)
	var shape := BoxShape3D.new()
	shape.size = size
	var solid := CollisionShape3D.new()
	solid.shape = shape
	solid.position = centre
	solid.rotation = Vector3(0, yaw, tilt)
	boss_body.add_child(solid)

func _build_boss() -> void:
	var room := Node3D.new()
	room.position = BOSS_AT
	add_child(room)
	build_root = room
	_deck(-120.0, 120.0, -120.0, 120.0, [], Color(0.28, 0.56, 0.2), "grass")
	for side in [-1.0, 1.0]:
		_barrier(Vector3(side * 120.6, 40, 0), Vector3(1, 80, 242))
		_barrier(Vector3(0, 40, side * 120.6), Vector3(242, 80, 1))
	boss_mat = StandardMaterial3D.new()
	boss_mat.albedo_color = Color(0.42, 0.28, 0.17)
	boss_mat.roughness = 1.0
	_textured(boss_mat, "bark", 0.15, true)
	boss_tree = Node3D.new()
	room.add_child(boss_tree)
	boss_body = StaticBody3D.new()
	boss_body.set_meta("boss", true)
	boss_body.set_meta("surface", "wood")
	boss_tree.add_child(boss_body)
	# roots, a stepped trunk, a fork and long arms: blocky, like the one in the video
	for k in 6:
		var ang := k * TAU / 6.0 + 0.3
		_boss_box(Vector3(cos(ang) * 8.0, 1.2, sin(ang) * 8.0), Vector3(16.0, 2.6, 3.6), 0.0, -ang)
	for i in 8:
		var width := 11.0 - i * 0.7
		_boss_box(Vector3(sin(i * 1.3) * 0.8, 2.0 + i * 5.0 + 2.6, 0), Vector3(width, 5.2, width))
	for i in 5:
		_boss_box(Vector3(-4.0 - i * 3.2, 45.0 + i * 6.5, 0), Vector3(6.5 - i * 0.7, 7.0, 6.5 - i * 0.7))
		_boss_box(Vector3(4.0 + i * 2.6, 45.0 + i * 5.5, 0.5), Vector3(6.0 - i * 0.6, 6.5, 6.0 - i * 0.6))
	_boss_box(Vector3(-17.0, 31.0, 0), Vector3(24.0, 3.4, 3.4), 0.2)
	_boss_box(Vector3(19.0, 36.0, 0), Vector3(28.0, 3.2, 3.2), -0.15)
	_boss_box(Vector3(-30.0, 36.0, 1.0), Vector3(12.0, 2.6, 2.6), 0.45)
	_boss_box(Vector3(34.0, 42.0, -1.0), Vector3(12.0, 2.6, 2.6), -0.5)
	_boss_box(Vector3(0, 28.0, 9.0), Vector3(3.0, 3.0, 16.0), 0.0, 0.0)
	# the gun lies on the floor near where you arrive
	boss_gun = Node3D.new()
	add_child(boss_gun)
	var steel := _material(Color(0.12, 0.12, 0.14))
	var orange := _glow(Color(1.0, 0.55, 0.1))
	var gun_body := BoxMesh.new()
	gun_body.size = Vector3(0.06, 0.09, 0.26)
	_mesh(gun_body, steel, Vector3.ZERO, boss_gun)
	var barrel := BoxMesh.new()
	barrel.size = Vector3(0.03, 0.03, 0.18)
	_mesh(barrel, steel, Vector3(0, 0.02, -0.21), boss_gun)
	var grip := BoxMesh.new()
	grip.size = Vector3(0.05, 0.12, 0.06)
	_mesh(grip, steel, Vector3(0, -0.09, 0.08), boss_gun).rotation.x = 0.25
	var tip := BoxMesh.new()
	tip.size = Vector3(0.034, 0.034, 0.02)
	_mesh(tip, orange, Vector3(0, 0.02, -0.31), boss_gun)
	boss_muzzle = Node3D.new()
	boss_muzzle.position = Vector3(0, 0.02, -0.33)
	boss_gun.add_child(boss_muzzle)
	boss_gun.global_position = BOSS_AT + Vector3(1.0, 0.1, BOSS_SPAWN.z - 3.0)
	build_root = self

func _boss_start() -> void:
	boss_hp = BOSS_HP
	boss_phase = 0
	boss_dead_t = 0.0
	boss_flash = 0.0
	boss_held = -1
	boss_fire = 0.0
	player_hp = 100.0
	boss_dead_p = 0.0
	hp_clock = 0.0
	disaster_clock = 6.0
	boss_note_t = 0.0
	_boss_clear()
	heart_clock = 6.0
	boss_tree.position = Vector3.ZERO
	boss_tree.rotation = Vector3.ZERO
	boss_mat.albedo_color = Color(0.42, 0.28, 0.17)
	boss_gun.global_position = BOSS_AT + Vector3(1.0, 0.1, BOSS_SPAWN.z - 3.0)
	boss_gun.global_rotation = Vector3(0, 0.4, 0)
	if _boss_ensure():
		boss_note.text = ""
	_sky()

func _boss_ensure() -> bool:
	if boss_hud == null:
		if camera == null:
			return false
		boss_hud = Node3D.new()
		boss_hud.position = Vector3(0, 0.3, -0.9)
		boss_hud.visible = false
		camera.add_child(boss_hud)
		boss_label = _cam_text("SPREAD", Vector3(0, 0.04, 0), boss_hud, 0.0016)
		boss_label.no_depth_test = true
		boss_label.render_priority = 12
		_hud_bar(Vector3(0, 0, 0), Vector2(0.62, 0.026), Color(0.0, 0.0, 0.0, 0.65), boss_hud)
		boss_fill = _hud_bar(Vector3(0, 0, 0.001), Vector2(1.0, 0.018), Color(0.85, 0.15, 0.15), boss_hud)
		_layers(boss_hud, 4)
		boss_hp_label = _cam_text("HEALTH 100", Vector3(-0.34, -0.65, 0), boss_hud, 0.0014)
		boss_hp_label.no_depth_test = true
		boss_hp_label.render_priority = 12
		_hud_bar(Vector3(-0.34, -0.69, 0), Vector2(0.4, 0.03), Color(0.0, 0.0, 0.0, 0.6), boss_hud)
		boss_hp_fill = _hud_bar(Vector3(-0.34, -0.69, 0.001), Vector2(1.0, 0.022), Color(0.3, 0.9, 0.4), boss_hud)
		_layers(boss_hud, 4)
		boss_note = _cam_text("", Vector3(0, 0.05, -0.9), camera, 0.003)
		boss_note.no_depth_test = true
		boss_note.render_priority = 12
		boss_note.modulate = Color(1.0, 0.85, 0.3)
		_layers(boss_note, 4)
	return true

func _boss_shoot(hand: int) -> void:
	var space := get_world_3d().direct_space_state
	var start := boss_muzzle.global_position
	var way := -boss_gun.global_basis.z.normalized()
	var finish := start + way * 400.0
	var hit := _ray(space, start, finish)
	if not hit.is_empty():
		finish = hit.position
		if hit.collider.get_meta("boss", false) and boss_hp > 0:
			boss_hp -= 1
			boss_flash = 0.12
	var length := start.distance_to(finish)
	if length > 0.05:
		var beam := BoxMesh.new()
		beam.size = Vector3(0.012, 0.012, length)
		var line := _mesh(beam, _glow(Color(1.0, 0.8, 0.3)), Vector3.ZERO, self)
		line.global_transform = Transform3D(Basis.looking_at(finish - start, Vector3.UP), (start + finish) / 2.0)
		get_tree().create_timer(0.06).timeout.connect(line.queue_free)
	if randf() < 0.2:
		_mini_react("pew")
	_play("click", start)
	_buzz(hand, 0.5, 0.04)

func _put(label: Label3D, words: String) -> void:
	if label.text != words:
		label.text = words

func _boss_say(words: String, seconds: float, colour := Color(1.0, 0.85, 0.3)) -> void:
	boss_note.modulate = colour
	_put(boss_note, words)
	boss_note_t = seconds

func _boss_hurt(amount: float, burst := true) -> void:
	if boss_dead_p > 0.0 or boss_hp <= 0:
		return
	player_hp -= amount
	_mini_react("ouch")
	hp_clock = 0.0
	if burst:
		horror_flash = maxf(horror_flash, 0.5)
	if player_hp <= 0.0:
		player_hp = 0.0
		boss_dead_p = 3.0
		boss_held = -1
		horror_lock = player.global_position
		_boss_clear()
		_boss_say("YOU DIED", 3.0, Color(1.0, 0.2, 0.2))
		horror_flash = 1.5

func _boss_clear() -> void:
	for d in disasters:
		for key in ["warn", "rock", "node"]:
			if d.has(key) and is_instance_valid(d[key]):
				(d[key] as Node).queue_free()
	disasters.clear()
	for h in boss_hearts:
		if is_instance_valid(h.node):
			(h.node as Node).queue_free()
	boss_hearts.clear()

# a 3D heart that floats above the grass: walk into it to heal 40%
func _boss_heart_at(spot: Vector3) -> void:
	var root := Node3D.new()
	add_child(root)
	root.global_position = spot
	var red := _glow(Color(1.0, 0.1, 0.2))
	var diamond := BoxMesh.new()
	diamond.size = Vector3(0.5, 0.5, 0.3)
	var body := _mesh(diamond, red, Vector3(0, 0.0, 0), root)
	body.rotation.z = PI / 4.0
	for side in [-1.0, 1.0]:
		_ball(0.27, red, Vector3(side * 0.18, 0.18, 0), root).scale.z = 0.6
	root.scale = Vector3.ONE * 1.4
	boss_hearts.append({"node": root, "t": 25.0, "base": spot.y})

func _boss_heart_frame(delta: float) -> void:
	heart_clock -= delta
	if heart_clock <= 0.0 and boss_hearts.size() < 3:
		heart_clock = randf_range(8.0, 14.0)
		var near := player.global_position + Vector3(randf_range(-25.0, 25.0), 0, randf_range(-25.0, 25.0))
		near.x = clampf(near.x, -110.0, 110.0)
		near.z = clampf(near.z, BOSS_AT.z - 110.0, BOSS_AT.z + 110.0)
		_boss_heart_at(Vector3(near.x, BOSS_AT.y + 1.1, near.z))
	var feet := player.global_position
	var i := boss_hearts.size() - 1
	while i >= 0:
		var h: Dictionary = boss_hearts[i]
		var node: Node3D = h.node
		h.t -= delta
		node.rotation.y += delta * 2.0
		node.position.y = h.base + sin(Time.get_ticks_msec() / 350.0) * 0.15
		var flat := Vector2(feet.x - node.global_position.x, feet.z - node.global_position.z).length()
		if flat < 1.4 and absf(feet.y + 0.5 - node.global_position.y) < 3.0:
			player_hp = minf(player_hp + 40.0, 100.0)
			_boss_say("+40% HEALTH", 1.5, Color(0.4, 1.0, 0.5))
			_mini_react("heal")
			_play("munch", node.global_position)
			_buzz(0, 0.7, 0.12)
			_buzz(1, 0.7, 0.12)
			node.queue_free()
			boss_hearts.remove_at(i)
		elif h.t <= 0.0:
			node.queue_free()
			boss_hearts.remove_at(i)
		i -= 1

func _alpha_mat(c: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return m

func _boss_ring(spot: Vector3, radius: float, c: Color) -> MeshInstance3D:
	var disc := CylinderMesh.new()
	disc.top_radius = radius
	disc.bottom_radius = radius
	disc.height = 0.04
	return _mesh(disc, _alpha_mat(c), spot + Vector3(0, 0.06, 0), self)

# a random place near the player, inside the field
func _boss_spot() -> Vector3:
	var p := player.global_position
	var x := clampf(p.x + randf_range(-14.0, 14.0), -110.0, 110.0)
	var z := clampf(p.z + randf_range(-14.0, 14.0), BOSS_AT.z - 110.0, BOSS_AT.z + 110.0)
	return Vector3(x, BOSS_AT.y, z)

func _disaster(kind: String) -> void:
	if kind == "meteor" or kind == "bolt":
		_mini_react("warn")
	var count := 1
	match kind:
		"meteor":
			count = 3 + boss_phase * 3
			_boss_say("SPREAD CALLS DOWN METEORS", 2.5)
		"bolt":
			count = 3 + boss_phase * 2
			_boss_say("SPREAD CALLS DOWN LIGHTNING", 2.5)
		"twister":
			_boss_say("SPREAD RAISES A TORNADO", 2.5)
		"quake":
			_boss_say("SPREAD SHAKES THE GROUND", 2.5)
	for i in count:
		_disaster_at(kind, _boss_spot())

func _disaster_at(kind: String, spot: Vector3) -> void:
	match kind:
		"meteor":
			var warn := _boss_ring(spot, 6.0, Color(1.0, 0.15, 0.05, 0.35))
			var rock := _ball(1.3, _glow(Color(1.0, 0.45, 0.1)), spot + Vector3(0, 90, 0), self)
			disasters.append({"kind": "meteor", "t": 1.6, "spot": spot, "warn": warn, "rock": rock})
		"bolt":
			var warn := _boss_ring(spot, 3.5, Color(1.0, 0.95, 0.3, 0.4))
			disasters.append({"kind": "bolt", "t": 1.1, "spot": spot, "warn": warn})
		"twister":
			var whirl := Node3D.new()
			add_child(whirl)
			var dust := _alpha_mat(Color(0.55, 0.5, 0.45, 0.5))
			for k in 7:
				var layer := CylinderMesh.new()
				layer.top_radius = 1.2 + k * 1.1
				layer.bottom_radius = 0.8 + k * 0.9
				layer.height = 3.0
				_mesh(layer, dust, Vector3(0, 1.5 + k * 3.0, 0), whirl)
			whirl.global_position = spot
			disasters.append({"kind": "twister", "t": 14.0, "node": whirl})
		"quake":
			disasters.append({"kind": "quake", "t": 5.0})

func _boss_disasters(delta: float) -> void:
	var feet := player.global_position
	var i := disasters.size() - 1
	while i >= 0:
		var d: Dictionary = disasters[i]
		d.t -= delta
		match d.kind:
			"meteor":
				var rock: Node3D = d.rock
				var spot: Vector3 = d.spot
				rock.global_position = spot + Vector3(0, 90.0 * maxf(d.t, 0.0) / 1.6, 0)
				if d.t <= 0.0:
					(d.warn as Node).queue_free()
					rock.queue_free()
					var boom := _ball(1.0, _glow(Color(1.0, 0.6, 0.15)), spot + Vector3(0, 1.0, 0), self)
					var grow := create_tween()
					grow.tween_property(boom, "scale", Vector3.ONE * 6.0, 0.3)
					grow.tween_callback(boom.queue_free)
					_play("rock", spot)
					if feet.distance_to(spot) < 7.0:
						_boss_hurt(35.0)
						_buzz(0, 1.0, 0.3)
						_buzz(1, 1.0, 0.3)
					disasters.remove_at(i)
			"bolt":
				if d.t <= 0.0:
					var spot: Vector3 = d.spot
					(d.warn as Node).queue_free()
					var beam := BoxMesh.new()
					beam.size = Vector3(0.5, 90.0, 0.5)
					var strike := _mesh(beam, _glow(Color(1.0, 1.0, 0.8)), spot + Vector3(0, 45, 0), self)
					get_tree().create_timer(0.18).timeout.connect(strike.queue_free)
					_play("tag", spot)
					if feet.distance_to(spot) < 4.0:
						_boss_hurt(40.0)
						_buzz(0, 1.0, 0.3)
						_buzz(1, 1.0, 0.3)
					disasters.remove_at(i)
			"twister":
				var whirl: Node3D = d.node
				if d.t <= 0.0:
					whirl.queue_free()
					disasters.remove_at(i)
				else:
					whirl.rotation.y += delta * 6.0
					var way := Vector3(feet.x - whirl.global_position.x, 0, feet.z - whirl.global_position.z)
					var gap := way.length()
					var step := minf(3.5 * delta, gap)
					if gap > 0.01:
						whirl.global_position += way.normalized() * step
					if gap < 9.0:
						var drag := -way.normalized() * 4.5 * delta
						player.global_position += drag
						_boss_hurt(10.0 * delta, false)
						_buzz(0, 0.5, 0.05)
						_buzz(1, 0.5, 0.05)
			"quake":
				boss_tree.position.x = sin(Time.get_ticks_msec() / 40.0) * 0.25 * minf(d.t, 1.0)
				_boss_hurt(3.0 * delta, false)
				_buzz(0, 0.35, 0.05)
				_buzz(1, 0.35, 0.05)
				if d.t <= 0.0:
					boss_tree.position.x = 0.0
					disasters.remove_at(i)
		i -= 1

func _boss_frame(delta: float) -> void:
	if boss_gun == null or not _boss_ensure():
		return
	var here := area == Area.BOSS
	boss_hud.visible = here
	if not here:
		boss_held = -1
		_put(boss_note, "")
		if not disasters.is_empty():
			_boss_clear()
		return
	# the red flash when you are hurt (the horror flash quad is shared)
	horror_flash = maxf(horror_flash - delta * 1.8, 0.0)
	horror_flash_quad.visible = horror_flash > 0.0
	if horror_flash > 0.0:
		(horror_flash_quad.material_override as StandardMaterial3D).albedo_color = Color(1.0, 0.0, 0.0, horror_flash * 0.35)
	if boss_note_t > 0.0:
		boss_note_t -= delta
		if boss_note_t <= 0.0 and boss_hp > 0 and boss_dead_p <= 0.0:
			_put(boss_note, "")
	if boss_dead_p > 0.0:
		boss_dead_p -= delta
		boss_held = -1
		if boss_dead_p <= 0.0:
			player_hp = 100.0
			disaster_clock = 6.0
			_put(boss_note, "")
			_teleport(BOSS_AT + BOSS_SPAWN)
		else:
			player.global_position = horror_lock
			player.velocity = Vector3.ZERO
			planted = [null, null]
	# pick the gun up with grip, drop it by letting go
	for i in 2:
		if not hands[i].visible:
			if boss_held == i:
				boss_held = -1
			continue
		if boss_held == -1 and boss_dead_p <= 0.0 and grips[i] > 0.6 and hands[i].global_position.distance_to(boss_gun.global_position) < 0.35:
			boss_held = i
			_buzz(i, 0.4, 0.06)
		elif boss_held == i and grips[i] < 0.4:
			boss_held = -1
	if boss_held >= 0:
		var hand := hands[boss_held]
		boss_gun.global_transform = Transform3D(hand.global_basis.orthonormalized(), hand.global_position + (-hand.global_basis.z) * 0.1)
		var pulled: bool = trigger[boss_held] > 0.6 and not mod_menu.visible and not set_menu.visible and boss_hp > 0
		if pulled:
			boss_fire -= delta
			while boss_fire <= 0.0 and boss_hp > 0:
				_boss_shoot(boss_held)
				boss_fire += 0.2
		else:
			boss_fire = 0.0
	else:
		var floor_y := BOSS_AT.y + 0.06
		var spot := boss_gun.global_position
		if spot.y > floor_y:
			spot.y = maxf(spot.y - 3.0 * delta, floor_y)
			boss_gun.global_position = spot
			var tilt := boss_gun.global_rotation
			boss_gun.global_rotation = Vector3(lerp_angle(tilt.x, 0.0, 6.0 * delta), tilt.y, lerp_angle(tilt.z, 0.0, 6.0 * delta))
	# the tree
	boss_flash = maxf(boss_flash - delta, 0.0)
	if boss_hp <= BOSS_HP / 2 and boss_phase == 0:
		boss_phase = 1
		boss_mat.albedo_color = Color(0.85, 0.05, 0.05)
		_boss_say("SPREAD IS ANGRY", 2.5)
		_sky()
		_play("scream", camera.global_position)
	boss_mat.emission_enabled = boss_flash > 0.0 or boss_phase > 0
	boss_mat.emission = Color.WHITE if boss_flash > 0.0 else Color(0.9, 0.0, 0.0)
	boss_mat.emission_energy_multiplier = 0.7 if boss_flash > 0.0 else 0.25
	if boss_hp <= 0:
		if boss_dead_t == 0.0:
			_boss_clear()
			_boss_say("SPREAD HAS FALLEN", 99.0)
			boss_mat.albedo_color = Color(0.05, 0.03, 0.03)
			_play("scream", BOSS_AT)
		boss_dead_t += delta
		boss_tree.position.y = -minf(boss_dead_t, 10.0) * 7.0
		boss_tree.rotation.z = sin(boss_dead_t * 30.0) * 0.01 * maxf(0.0, 4.0 - boss_dead_t)
	elif boss_dead_p <= 0.0:
		# natural disasters, faster and nastier once it is angry
		disaster_clock -= delta
		if disaster_clock <= 0.0:
			disaster_clock = randf_range(5.0, 9.0) / (1.0 + boss_phase)
			_disaster(["meteor", "bolt", "twister", "quake"][randi() % 4])
		_boss_disasters(delta)
		_boss_heart_frame(delta)
		hp_clock += delta
		if hp_clock > 6.0:
			player_hp = minf(player_hp + 3.0 * delta, 100.0)
	var share := float(boss_hp) / float(BOSS_HP)
	boss_fill.scale.x = maxf(share, 0.001) * 0.6
	boss_fill.position.x = -0.3 + share * 0.3
	_put(boss_label, "SPREAD   %d / %d" % [boss_hp, BOSS_HP])
	var mine := clampf(player_hp / 100.0, 0.0, 1.0)
	boss_hp_fill.scale.x = maxf(mine, 0.001) * 0.4
	boss_hp_fill.position.x = -0.2 + mine * 0.2
	(boss_hp_fill.material_override as StandardMaterial3D).albedo_color = Color(0.9, 0.2, 0.2).lerp(Color(0.3, 0.9, 0.4), mine)
	_put(boss_hp_label, "HEALTH %d" % ceili(player_hp))

# ---------- MINI ME: a little copy of you that reacts (developer cosmetic) ----------

const MINI_IDLE: Array[String] = ["hi!", "*yawn*", "*sniff*", "hehe", "boop", "what's up?", "*wags*", "la la la", "*hums*", "nice day!", "where are we going?", "*stretches*", "i'm hungry", "*tap tap*", "mrrp?", "booo!", "*looks around*", "is that a bug?"]
const MINI_PAT: Array[String] = ["<3", "purr~", "mrrp!", "*happy*", "<3 <3", "hehe that tickles", "more!", "*leans in*", "eeee!"]
const MINI_HEART: Array[String] = ["yum!", "+40%!", "nom nom", "heal!"]

func _mini_sync() -> void:
	var wanted := "MINI ME" in worn
	if wanted and mini == null:
		mini = _critter(skin)
		mini.scale = Vector3.ONE * 0.4
		mini.name = "MiniMe"
		var tag := mini.get_node("Tag") as Label3D
		tag.visible = false
		mini_talk = _text("", Vector3(0, 3.2, 0), mini, 0.009)
		mini_talk.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		mini_talk.outline_size = 12
		var ring := CylinderMesh.new()
		ring.top_radius = 0.3
		ring.bottom_radius = 0.3
		ring.height = 0.02
		mini_halo = _mesh(ring, _glow(Color(1.0, 0.85, 0.3)), Vector3(0, 1.25, 0), mini)
		add_child(mini)
		mini.global_position = player.global_position + Vector3(0.35, 0.0, 0.15)
	if mini != null:
		mini.visible = wanted

func _mini_say(words: String, seconds: float) -> void:
	if mini == null or not mini.visible:
		return
	_put(mini_talk, words)
	mini_say_t = seconds

func _mini_anim(kind: String, seconds: float) -> void:
	mini_anim = kind
	mini_anim_t = seconds
	mini_anim_len = seconds

func _mini_release(hand: int) -> void:
	var feet := player.global_position
	var flat := Basis(Vector3.UP, player.global_rotation.y)
	for side in [-1.0, 1.0]:
		var shoulder := feet + flat * Vector3(side * 0.3, 0.62, 0.0)
		if mini.global_position.distance_to(shoulder) < 0.55:
			mini_state = 2
			mini_side = side
			_mini_react("shoulder")
			_mini_anim("flip", 0.6)
			_buzz(hand, 0.3, 0.05)
			return
	mini_state = 0
	_mini_react("drop")

func _mini_react(kind: String) -> void:
	if mini == null or not mini.visible:
		return
	match kind:
		"wear":
			_mini_say("hi! i'm you!", 2.0)
			_mini_anim("hop", 0.4)
		"pat":
			_mini_say(MINI_PAT[randi() % MINI_PAT.size()], 1.6)
			_mini_anim("shake", 0.4)
			mini_cool = 1.2
			_play("munch", mini.global_position)
		"ouch":
			_mini_say("ouch!", 1.5)
			_mini_anim("shake", 0.5)
		"alarm":
			_mini_say("!!!", 1.5)
			_mini_anim("cower", 1.2)
		"warn":
			_mini_say("uh oh!", 1.8)
			_mini_anim("cower", 0.8)
		"jump":
			_mini_say("WHEEE!", 1.2)
			_mini_anim("hop", 0.5)
		"oof":
			_mini_say("oof!", 1.2)
			_mini_anim("squash", 0.3)
		"spin":
			_mini_say("wheee~", 1.4)
			_mini_anim("spin", 0.6)
		"heal":
			_mini_say(MINI_HEART[randi() % MINI_HEART.size()], 1.5)
			_mini_anim("spin", 0.6)
		"pew":
			_mini_say("pew pew!", 1.2)
			_mini_anim("hop", 0.3)
		"hi":
			_mini_say("hi!! *waves*", 2.0)
			_mini_anim("wave", 1.6)
		"wait":
			_mini_say("wait for me!", 1.5)
			_mini_anim("hop", 0.4)
		"eep":
			_mini_say("eep!", 1.2)
			_mini_anim("shake", 0.3)
		"drop":
			_mini_say("whee!", 1.2)
			_mini_anim("hop", 0.4)
		"shoulder":
			_mini_say("*sits on your shoulder*", 2.0)
			_mini_anim("hop", 0.4)
		"sit":
			_mini_say("*sits down*", 2.0)
			_mini_anim("squash", 0.4)
			mini_pose = "sit"
		"sleep":
			_mini_say("zzz...", 3.0)
			mini_pose = "sleep"
		"wake":
			_mini_say("huh?! oh, hi!", 2.0)
			_mini_anim("hop", 0.4)
			mini_pose = ""

# the floor under a point, found with a ray that ignores you, so he never floats above your head
func _mini_floor(at: Vector3) -> float:
	var query := PhysicsRayQueryParameters3D.create(Vector3(at.x, at.y + 1.5, at.z), Vector3(at.x, at.y - 40.0, at.z), 1)
	query.exclude = [player.get_rid()]
	var hit: Dictionary = get_world_3d().direct_space_state.intersect_ray(query)
	if hit.is_empty():
		return 0.0
	return hit.position.y

# the little animations, layered over his pose every frame
func _mini_pose_frame(delta: float) -> void:
	var lift := 0.0
	var tilt := 0.0
	var squash := 1.0
	var wave := false
	var cower := false
	var flip := false
	if mini_anim != "":
		mini_anim_t -= delta
		var p := clampf(1.0 - mini_anim_t / mini_anim_len, 0.0, 1.0)
		match mini_anim:
			"hop":
				lift = sin(p * PI) * 0.25
			"shake":
				tilt = sin(p * 80.0) * 0.25 * (1.0 - p)
			"squash":
				squash = 0.6 + absf(p - 0.5) * 0.8
			"spin":
				mini.rotation.y += delta * TAU / mini_anim_len
			"wave":
				wave = true
			"cower":
				cower = true
				squash = 0.6
			"flip":
				flip = true
				mini.rotation.x = p * TAU
		if mini_anim_t <= 0.0:
			mini_anim = ""
	if mini_pose == "sit":
		squash = minf(squash, 0.75)
	elif mini_pose == "sleep":
		squash = minf(squash, 0.7)
		tilt = 0.35
	mini.global_position.y += lift
	var arms_up := cower or mini_held >= 0
	if not flip:
		mini.rotation.x = 0.0
	mini.rotation.z = tilt + (mini_ang if mini_held >= 0 else 0.0)
	if mini_halo:
		mini_halo.rotation.y += delta * 2.0
		mini_halo.position.y = 1.25 + sin(Time.get_ticks_msec() / 300.0) * 0.03
	mini.scale = Vector3(0.4, 0.4 * squash, 0.4)
	var left := mini.get_node_or_null("PawL") as Node3D
	var right := mini.get_node_or_null("PawR") as Node3D
	if left:
		left.rotation = Vector3(-2.6 if arms_up else (mini_swing if not wave else 0.0), PI, 0)
	if right:
		right.rotation = Vector3(-2.6 if arms_up else (-2.4 if wave else -mini_swing), PI, 0)

func _mini_frame(delta: float) -> void:
	if mini == null or not mini.visible:
		return
	mini_cool -= delta
	mini_greet_t -= delta
	var feet := player.global_position
	var flat := Basis(Vector3.UP, player.global_rotation.y)
	var eye := camera.global_position
	# hands: pick him up, or pat him by sweeping a paw over his head
	for i in 2:
		if not hands[i].visible:
			if mini_held == i:
				mini_held = -1
				_mini_release(i)
			continue
		var hpos := hands[i].global_position
		if mini_held == -1 and grips[i] > 0.6 and hpos.distance_to(mini.global_position + Vector3(0, 0.15, 0)) < 0.35:
			mini_held = i
			mini_state = 1
			mini_pose = ""
			mini_ang = 0.0
			mini_ang_v = 0.0
			mini_fall = 0.0
			mini_pivot_last = hands[i].global_position + Vector3(0, -0.02, 0)
			_mini_react("eep")
			_buzz(i, 0.4, 0.06)
		elif mini_held == i and grips[i] < 0.4:
			mini_held = -1
			_mini_release(i)
		var speed := (hpos - mini_hand_last[i]).length() / maxf(delta, 0.001)
		if mini_held != i and mini_cool <= 0.0 and speed > 0.25 and hpos.distance_to(mini.global_position + Vector3(0, 0.3, 0)) < 0.22:
			_mini_react("pat")
			_buzz(i, 0.3, 0.06)
		mini_hand_last[i] = hpos
	# your body: jumps, hard landings and quick spins
	if player.velocity.y > 3.0 and mini_last_vy <= 3.0 and mini_held < 0:
		_mini_react("jump")
	if mini_last_vy < -4.0 and player.velocity.y > -0.5 and mini_held < 0:
		_mini_react("oof")
	mini_last_vy = player.velocity.y
	var yaw_now := camera.global_rotation.y
	mini_turn_acc += angle_difference(mini_last_yaw, yaw_now)
	mini_last_yaw = yaw_now
	mini_turn_acc = move_toward(mini_turn_acc, 0.0, delta * 1.5)
	if absf(mini_turn_acc) > 4.0:
		mini_turn_acc = 0.0
		_mini_react("spin")
	# he looks up at you when you stare at him
	if mini_greet_t <= 0.0 and mini_held < 0 and mini_state == 0:
		var to_mini := mini.global_position + Vector3(0, 0.4, 0) - eye
		if to_mini.length() < 3.0 and (-camera.global_basis.z).dot(to_mini.normalized()) > 0.9:
			mini_greet_t = 20.0
			_mini_react("hi")
	if mini_held >= 0:
		# hanging off your hand by his arms: a pendulum that swings with the hand's motion
		var hand := hands[mini_held]
		var pivot := hand.global_position + Vector3(0, -0.02, 0)
		var hand_vel := (pivot - mini_pivot_last) / maxf(delta, 0.001)
		mini_pivot_last = pivot
		mini_ang_v += (-mini_ang * 14.0 - mini_ang_v * 2.2 - hand_vel.x * 0.9) * delta
		mini_ang = clampf(mini_ang + mini_ang_v * delta, -1.2, 1.2)
		mini.global_position = pivot + Basis(Vector3(0, 0, 1), mini_ang) * Vector3(0, -0.42, 0)
		var facing := Vector3(eye.x - pivot.x, 0, eye.z - pivot.z)
		mini.rotation.y = atan2(facing.x, facing.z)
		mini_swing = 0.0
	elif mini_state == 2:
		# on your shoulder: rides along with you, turns when you turn
		var perch := feet + flat * Vector3(mini_side * 0.3, 0.62, 0.0)
		mini.global_position = perch
		mini.rotation.y = player.global_rotation.y
		mini_swing = 0.0
	else:
		# on the ground: wanders beside you, or sits and sleeps if you stay still a long time
		var moving := player.velocity.length() > 0.4
		mini_still = 0.0
		if mini_pose != "":
			mini_pose = ""
		var goal := feet + flat * mini_spot
		# walls stop him: cast from you to where he wants to be, and stay on your side
		var mini_wall_q := PhysicsRayQueryParameters3D.create(feet + Vector3(0, 0.4, 0), goal + Vector3(0, 0.4, 0), 1)
		mini_wall_q.exclude = [player.get_rid()]
		var mini_wall_hit: Dictionary = get_world_3d().direct_space_state.intersect_ray(mini_wall_q)
		if not mini_wall_hit.is_empty():
			var back: Vector3 = mini_wall_hit.normal * 0.18
			goal = Vector3(mini_wall_hit.position.x + back.x, feet.y, mini_wall_hit.position.z + back.z)
		goal.y = feet.y
		# walls and posts stop him: if the way to you is blocked, he stands at the wall instead
		var wall_q := PhysicsRayQueryParameters3D.create(feet + Vector3.UP * 0.3, goal + Vector3.UP * 0.3, 1)
		wall_q.exclude = [player.get_rid()]
		var mini_wall_hit: Dictionary = get_world_3d().direct_space_state.intersect_ray(wall_q)
		if not mini_wall_hit.is_empty():
			var back := (feet - goal).normalized()
			goal = (mini_wall_hit.position as Vector3) + back * 0.3
			goal.y = feet.y
		var away := goal - mini.global_position
		away.y = 0.0
		if away.length() > 4.0:
			mini.global_position = goal
			away = Vector3.ZERO
			_mini_react("wait")
		# always following: he stays right beside you, never wandering off
		mini_spot = Vector3(0.35, 0.0, 0.15)
		var walking := away.length() > 0.08 and mini_pose == ""
		if walking:
			var step := minf(1.4 * delta, away.length())
			mini.global_position += away.normalized() * step
			mini.rotation.y = lerp_angle(mini.rotation.y, atan2(away.x, away.z), minf(delta * 6.0, 1.0))
			mini_step += delta * 13.0
			mini_swing = sin(mini_step) * 0.7
		else:
			mini_swing = 0.0
			var toward := Vector3(eye.x - mini.global_position.x, 0, eye.z - mini.global_position.z)
			mini.rotation.y = lerp_angle(mini.rotation.y, atan2(toward.x, toward.z), minf(delta * 3.0, 1.0))
		var floor_y := _mini_floor(feet)
		if mini_fall != 0.0 or mini.global_position.y > floor_y + 0.02:
			# let go in the air: he falls, and lands with a squash
			mini_fall -= 9.8 * delta
			mini.global_position.y += mini_fall * delta
			if mini.global_position.y <= floor_y:
				mini.global_position.y = floor_y
				if mini_fall < -3.0:
					_mini_react("oof")
				mini_fall = 0.0
		else:
			mini.global_position.y = floor_y + (absf(sin(mini_step)) * 0.04 if walking else 0.0)
	_mini_pose_frame(delta)
	# sparkles stream off him when he moves fast
	var speed := mini.global_position.distance_to(mini_last_pos) / maxf(delta, 0.001)
	mini_last_pos = mini.global_position
	mini_trail_t -= delta
	if speed > 1.0 and mini_trail_t <= 0.0:
		mini_trail_t = 0.07
		var spark := _ball(0.025, _glow(Color(1.0, 0.85, 0.3)), mini.global_position + Vector3(randf_range(-0.12, 0.12), randf_range(0.1, 0.5), randf_range(-0.12, 0.12)), self)
		get_tree().create_timer(0.35).timeout.connect(spark.queue_free)
	# speech bubbles fade by themselves; now and then he says something on his own
	if mini_say_t > 0.0:
		mini_say_t -= delta
		if mini_say_t <= 0.0:
			_put(mini_talk, "")
	elif mini_pose == "":
		mini_idle_t -= delta
		if mini_idle_t <= 0.0:
			mini_idle_t = randf_range(8.0, 14.0)
			_mini_say(MINI_IDLE[randi() % MINI_IDLE.size()], 2.0)
	elif mini_pose == "sleep":
		mini_idle_t -= delta
		if mini_idle_t <= 0.0:
			mini_idle_t = 4.0
			_mini_say("zzz", 1.8)

# ---------- MINI ME talks back: type to him while holding him, and the server asks an AI ----------

func _build_say_menu() -> void:
	say_menu = Node3D.new()
	say_menu.visible = false
	say_menu.scale = Vector3.ONE * 0.5
	add_child(say_menu)
	_panel(say_menu, Vector3(0, -0.02, -0.06), Vector3(1.3, 0.85, 0.02), Color(0.08, 0.12, 0.16))
	say_label = _cam_text("_", Vector3(0, 0.27, -0.02), say_menu, 0.0026)
	var plain := Color(0.2, 0.28, 0.4)
	var rows := ["QWERTYUIOP", "ASDFGHJKL", "ZXCVBNM"]
	for r in 3:
		var row: String = rows[r]
		for k in row.length():
			var x := (k - (row.length() - 1) / 2.0) * 0.12
			_dev_key(say_menu, Vector3(x, 0.12 - r * 0.15, 0), row[k], plain, "saykey", row[k].to_lower(), 0.1)
	_dev_key(say_menu, Vector3(-0.45, -0.33, 0), "DEL", plain, "saydel", null, 0.28)
	_dev_key(say_menu, Vector3(-0.15, -0.33, 0), "SPACE", plain, "saykey", " ", 0.28)
	_dev_key(say_menu, Vector3(0.15, -0.33, 0), "SAY", Color(0.2, 0.5, 0.3), "saysend", null, 0.28)
	_dev_key(say_menu, Vector3(0.45, -0.33, 0), "CLOSE", Color(0.5, 0.15, 0.15), "sayclose", null, 0.28)

# A opens the keyboard, but only while you are holding him
func _toggle_say() -> void:
	if mini == null or not mini.visible or mini_held < 0:
		say_menu.visible = false
		return
	say_menu.visible = not say_menu.visible
	if say_menu.visible:
		set_menu.visible = false
		mod_menu.visible = false
		var ahead := -camera.global_basis.z
		ahead.y = 0.0
		ahead = ahead.normalized() if ahead.length() > 0.01 else Vector3.FORWARD
		say_menu.global_position = camera.global_position + ahead * 0.6 + Vector3.DOWN * 0.1
		say_menu.rotation.y = atan2(-ahead.x, -ahead.z)
		say_label.text = say_text + "_"

func _say_press(action: String, value: Variant) -> void:
	match action:
		"saykey":
			if say_text.length() < 120:
				say_text += str(value)
		"saydel":
			say_text = say_text.left(-1)
		"saysend":
			var words := say_text.strip_edges()
			say_text = ""
			say_menu.visible = false
			if words == "":
				return
			if not online:
				_mini_say("(join a room to talk to me)", 3.0)
				return
			_mini_say("...", 20.0)
			net.send({"t": "ask", "text": words})
			return
		"sayclose":
			say_menu.visible = false
	say_label.text = say_text + "_"

# the AI's answer comes back from the server
func _mini_reply(words: String) -> void:
	var clean := words.strip_edges()
	if clean == "":
		clean = "..."
	_mini_say(clean, clampf(clean.length() * 0.07 + 3.0, 4.0, 12.0))
	_mini_anim("hop", 0.4)
	_play("munch", mini.global_position if mini != null else camera.global_position)

func _horror_frame(delta: float) -> void:
	if not _horror_ensure():
		return
	var here := area == Area.HORROR
	horror_hud.visible = here
	if not here:
		horror_flash_quad.visible = false
		_put(horror_note, "")
		if not gore_pieces.is_empty():
			_gore_clear()
		if wound_level != 0:
			_wounds_apply(0)
		return
	_gore_frame(delta)
	horror_flash = maxf(horror_flash - delta * 1.8, 0.0)
	horror_flash_quad.visible = horror_flash > 0.0
	if horror_flash > 0.0:
		(horror_flash_quad.material_override as StandardMaterial3D).albedo_color = Color(1.0, 0.0, 0.0, horror_flash * 0.35)
	if mimic_black:
		horror_flash_quad.visible = true
		(horror_flash_quad.material_override as StandardMaterial3D).albedo_color = Color(0.0, 0.0, 0.0, 0.9)
	if horror_dead > 0.0:
		horror_dead -= delta
		if horror_dead <= 0.0:
			hearts = 3
			horror_note.text = ""
			_gore_clear()
			_mimic_reset()
			_teleport(HORROR_AT + HORROR_SPAWN)
		else:
			# a dead cat does not move: pushes, wings and gravity all do nothing
			player.global_position = horror_lock
			player.velocity = Vector3.ZERO
			planted = [null, null]
		_horror_show()
		return
	_mimic_frame(delta)
	# sanity slips away: 1% every 2 minutes
	sanity_clock += delta
	while sanity_clock >= 120.0:
		sanity_clock -= 120.0
		sanity = maxi(sanity - 1, 0)
	horror_hurt -= delta
	horror_heal -= delta
	match _horror_zone():
		"HURT":
			if horror_hurt <= 0.0:
				horror_hurt = 1.5
				hearts -= 1
				horror_flash = 1.0
				_play("tag", camera.global_position)
				_buzz(0, 0.8, 0.15)
				_buzz(1, 0.8, 0.15)
				if hearts <= 0:
					horror_dead = 3.0
					horror_lock = player.global_position
					horror_note.text = "YOU DIED\ncause unknown"
					_gore_burst(camera.global_position + Vector3.DOWN * 0.4)
		"HEAL":
			if hearts < 3 and horror_heal <= 0.0:
				horror_heal = 1.0
				hearts += 1
				_play("click", camera.global_position)
				_buzz(0, 0.4, 0.08)
				_buzz(1, 0.4, 0.08)
		"SANITY":
			sanity_acc += delta * 5.0
			var whole := int(sanity_acc)
			if whole > 0:
				sanity_acc -= whole
				sanity = mini(sanity + whole, 100)
	_horror_show()

# ---------- music ----------

func _wanted_track() -> String:
	if area == Area.MENU:
		return "menu" if menu_panels.title.visible else "vessel"
	if area == Area.SKY_ROOM or camera.global_position.y > 55.0:
		return ""
	if page == "CREDITS" and camera.global_position.distance_to(pc.global_position) < 5.0:
		return "credits"
	if area == Area.CITY:
		return "city"
	if area == Area.SHORE:
		return "forest"
	if area == Area.BOSS:
		return "boss"
	if area == Area.CAVE or area == Area.SCHOOL or area == Area.SKYLANDS or area == Area.HORROR:
		return ""
	if in_round and _mode_now() != "CASUAL":
		return "tag"
	return "forest" if MODES[mode] == "CASUAL" else ""

func _play_music() -> void:
	var wanted := _wanted_track()
	if wanted == track:
		return
	track = wanted
	music.stop()
	if track != "":
		music.stream = tracks[track]
		music.play()

# ---------- online ----------

# the address lives in server.txt on GitHub, so changing it needs no new build
func _address(words: String) -> String:
	for line in words.split("\n"):
		var url := line.strip_edges()
		if url.begins_with("wss://") or url.begins_with("ws://127.0.0.1"):
			return url
	return ""

func _find_server() -> void:
	if not can_quit or DisplayServer.get_name() == "headless":
		return
	server_url = DEFAULT_SERVER
	if FileAccess.file_exists("res://server.txt"):
		var baked := _address(FileAccess.get_file_as_string("res://server.txt"))
		if baked != "":
			server_url = baked
	_wake()
	var request := HTTPRequest.new()
	request.timeout = 20.0
	add_child(request)
	request.request_completed.connect(func(result: int, status: int, _headers, body: PackedByteArray):
		request.queue_free()
		if result == HTTPRequest.RESULT_SUCCESS and status == 200:
			var found := _address(body.get_string_from_utf8())
			if found != "" and found != server_url:
				server_url = found
				woke = false
				_wake()
				if area != Area.MENU:
					_connect())
	request.request("https://raw.githubusercontent.com/%s/main/server.txt" % REPO, ["User-Agent: ClaudeTag"])

# free servers sleep: a plain web request wakes it while you are still in the menu
func _wake() -> void:
	if server_url == "" or woke:
		return
	woke = true
	net_note = "Waking the server..."
	var ping := HTTPRequest.new()
	ping.timeout = 90.0
	add_child(ping)
	ping.request_completed.connect(func(result: int, status: int, _headers, _body):
		ping.queue_free()
		if result == HTTPRequest.RESULT_SUCCESS and status == 200:
			net_note = "Server is awake."
		else:
			net_note = "Cannot reach the server\n(error %d, HTTP %d)" % [result, status]
		_apply_settings())
	ping.request(server_url.replace("wss://", "https://").replace("ws://", "http://"), ["User-Agent: ClaudeTag"])

func _connect() -> void:
	_leave_room()
	if server_url == "" or not net:
		return
	net_note = "Connecting..."
	net.start(server_url, {"t": "join", "room": room_code if private_lobby else "PUBLIC", "code": player_code,
		"name": player_name, "colour": _code(), "worn": worn})

func _room_status() -> String:
	if server_url == "":
		return "NO SERVER SET UP YET"
	if not online:
		return "CONNECTING...\n" + net_note
	var names := PackedStringArray()
	for id in remotes:
		names.append("%s %s" % [remotes[id].data.name, remotes[id].data.code])
	return "ONLINE: %d PLAYER(S)\n%s" % [remotes.size() + 1, "\n".join(names.slice(0, 3))]

func _add_remote(data: Dictionary) -> void:
	var id := int(data.get("id", 0))
	if not remotes.has(id):
		var material := Cats.fur_material(Color.WHITE)
		var root := _critter(material)
		add_child(root)
		root.get_node("PawL").top_level = true
		root.get_node("PawR").top_level = true
		var voice := AudioStreamPlayer3D.new()
		var generator := AudioStreamGenerator.new()
		generator.mix_rate = VOICE_RATE
		generator.buffer_length = 0.8
		voice.stream = generator
		voice.unit_size = 5.0
		voice.max_distance = 60.0
		voice.position = Vector3(0, 0.74, 0)
		root.add_child(voice)
		voice.play()
		remotes[id] = {"root": root, "skin": material, "data": data, "to": [], "it": false, "playback": voice.get_stream_playback()}
		_reset_round()
	var other: Dictionary = remotes[id]
	other.data = data
	var code := str(data.get("colour", "853"))
	if code.length() == 3 and code.is_valid_int():
		other.skin.albedo_color = INFECTED if other.it else Color(int(code[0]) / 9.0, int(code[1]) / 9.0, int(code[2]) / 9.0)
	other.root.get_node("Tag").text = str(data.get("name", "PLAYER"))
	_dress(other.root, data.get("worn", []))

func _remove_remote(id: int) -> void:
	if remotes.has(id):
		remotes[id].root.queue_free()
		remotes.erase(id)
		muted_ids.erase(id)
		reported_ids.erase(id)
		speaking.erase(id)
		_reset_round()

func _leave_room() -> void:
	if net:
		net.stop()
	online = false
	moderator = false
	for id in remotes.keys():
		_remove_remote(id)

func _on_dropped(reason: String) -> void:
	_leave_room()
	net_note = reason
	# kicked and banned players stay out; anyone else gets reconnected
	retry = 0.0 if "kicked" in reason or "banned" in reason or "full" in reason else 8.0
	_say(reason)
	_apply_settings()

func _on_message(m: Dictionary) -> void:
	match str(m.get("t", "")):
		"welcome":
			online = true
			net_note = ""
			my_id = int(m.id)
			host_id = int(m.host)
			for peer in m.peers:
				_add_remote(peer)
			net.send({"t": "tvsync"})
			_apply_settings()
		"join":
			_add_remote(m.peer)
		"leave":
			_remove_remote(int(m.id))
		"host":
			host_id = int(m.id)
		"state":
			if remotes.has(int(m.id)):
				remotes[int(m.id)].to = m.p
		"game":
			in_round = bool(m.on)
			var chosen: Array = m.it.map(func(v): return int(v))
			_set_it(chosen)
		"tv":
			_tv_remote(m)
		"gift":
			coins += clampi(int(m.get("n", 0)), 0, 1000)
			_say("%s gifted you %d coins!" % [str(m.get("from", "A developer")), int(m.get("n", 0))])
			_apply_settings()
		"voice":
			_hear(int(m.get("id", 0)), str(m.get("d", "")))
		"mini":
			_mini_reply(str(m.get("text", "")))
		"reported":
			_say("REPORT: %s was reported (%d)" % [str(m.get("name", "?")), int(m.get("count", 1))])
		"mod":
			moderator = bool(m.ok)
			_say("Moderator: yes" if moderator else "Wrong key.")
			_apply_settings()
		"bye":
			net.stop()
			_on_dropped(str(m.get("reason", "Removed.")))

func _online(delta: float) -> void:
	for id in remotes:
		var other: Dictionary = remotes[id]
		var p: Array = other.to
		if p.size() != 18:
			continue
		var blend := minf(delta * 14.0, 1.0)
		var root: Node3D = other.root
		root.position = root.position.lerp(Vector3(p[0], p[1] - 0.74, p[2]), blend)
		root.rotation.y = lerp_angle(root.rotation.y, p[3], blend)
		for k in 2:
			var paw: Node3D = root.get_node("PawL" if k == 0 else "PawR")
			var at := 4 + k * 7
			paw.global_position = paw.global_position.lerp(Vector3(p[at], p[at + 1], p[at + 2]), blend)
			var to := Quaternion(p[at + 3], p[at + 4], p[at + 5], p[at + 6]).normalized()
			paw.global_basis = Basis(paw.global_basis.get_rotation_quaternion().slerp(to, blend))
	# lost the connection without being removed: try again
	if retry > 0.0:
		retry -= delta
		if retry <= 0.0 and area != Area.MENU and not online:
			_connect()
	# about 15 updates a second in real time; the server drops floods
	if online and Time.get_ticks_msec() - sent_at >= 66:
		sent_at = Time.get_ticks_msec()
		var head := camera.global_position
		var ahead := -camera.global_basis.z
		var p: Array = [head.x, head.y, head.z, atan2(ahead.x, ahead.z)]
		for k in 2:
			var at: Vector3 = hands[k].global_position if hands[k].visible else head + Vector3(-0.25 + k * 0.5, -0.5, 0)
			var q := hands[k].global_basis.get_rotation_quaternion()
			p.append_array([at.x, at.y, at.z, q.x, q.y, q.z, q.w])
		net.send({"t": "state", "p": p})

func _set_it(chosen: Array) -> void:
	var mine := my_id in chosen
	if mine != player_it:
		player_it = mine
		_tagged()
	skin.albedo_color = INFECTED if player_it else _my_colour()
	for id in remotes:
		var was: bool = remotes[id].it
		remotes[id].it = id in chosen
		if was != remotes[id].it:
			_add_remote(remotes[id].data)

func _it_ids() -> Array:
	var ids := [my_id] if player_it else []
	for id in remotes:
		if remotes[id].it:
			ids.append(id)
	return ids

# with real players, the longest-connected one referees for everybody
func _online_tags(delta: float) -> void:
	var casual := _mode_now() == "CASUAL"
	hud.text = "" if casual or not in_round else ("YOU'RE IT!" if player_it else "RUN!")
	if my_id != host_id:
		return
	cooldown = maxf(cooldown - delta, 0.0)
	var people := {my_id: [camera.global_position, hands[0].global_position, hands[1].global_position]}
	for id in remotes:
		var p: Array = remotes[id].to
		if p.size() == 18:
			people[id] = [Vector3(p[0], p[1], p[2]), Vector3(p[4], p[5], p[6]), Vector3(p[11], p[12], p[13])]
	var chosen: Array = _it_ids()
	var playing := people.keys().filter(func(id): return _outside(people[id][0]))
	if MODES[mode] == "CASUAL":
		in_round = false
		chosen = []
	elif not in_round or chosen.is_empty() or (MODES[mode] == "INFECTION" and chosen.size() >= people.size()):
		in_round = playing.size() >= 2
		chosen = [playing.pick_random()] if in_round else []
		cooldown = 5.0
	elif cooldown <= 0.0:
		for hunter in chosen.duplicate():
			for prey in playing:
				if prey in chosen or not people.has(hunter) or not _outside(people[hunter][0]):
					continue
				var body: Vector3 = people[prey][0] + Vector3.DOWN * 0.3
				if people[hunter].any(func(at): return at.distance_to(body) < 0.6):
					chosen.append(prey)
					if hunter == my_id:
						_score_tag()
					if MODES[mode] == "TAG":
						chosen.erase(hunter)
					cooldown = 1.0 if MODES[mode] == "INFECTION" else 3.0
					break
			if cooldown > 0.0:
				break
	_set_it(chosen)
	if Time.get_ticks_msec() - sent_at >= 66:
		net.send({"t": "game", "it": chosen, "on": in_round})

# ---------- settings menu: the left menu button, for everyone ----------

func _dev_key(parent: Node3D, pos: Vector3, words: String, c: Color, action: String, value: Variant, width: float) -> Label3D:
	var mesh := BoxMesh.new()
	mesh.size = Vector3(width, 0.13, 0.05)
	var node := _mesh(mesh, _material(c), pos, parent)
	var label := _cam_text(words, Vector3(0, 0, 0.03), node, 0.0016)
	buttons.append({"node": node, "half": mesh.size / 2.0, "action": action, "value": value, "down": [false, false]})
	return label

func _build_set_menu() -> void:
	set_menu = Node3D.new()
	set_menu.visible = false
	set_menu.scale = Vector3.ONE * 0.5
	add_child(set_menu)
	_panel(set_menu, Vector3(0, -0.075, -0.06), Vector3(1.3, 1.6, 0.02), Color(0.08, 0.12, 0.16))
	_panel(set_menu, Vector3(0, 0.62, -0.045), Vector3(1.3, 0.2, 0.02), Color(0.15, 0.4, 0.55))
	_cam_text("SETTINGS", Vector3(0, 0.62, -0.02), set_menu, 0.0028)
	var plain := Color(0.2, 0.28, 0.4)
	set_labels["turn"] = _dev_key(set_menu, Vector3(-0.31, 0.4, 0), "TURN", plain, "set", "turn", 0.58)
	set_labels["hands"] = _dev_key(set_menu, Vector3(0.31, 0.4, 0), "HANDS", plain, "set", "hands", 0.58)
	_dev_key(set_menu, Vector3(-0.5, 0.23, 0), "-", plain, "set", "music-", 0.2)
	set_labels["music"] = _cam_text("MUSIC", Vector3(0, 0.23, 0.0), set_menu, 0.0016)
	_dev_key(set_menu, Vector3(0.5, 0.23, 0), "+", plain, "set", "music+", 0.2)
	_dev_key(set_menu, Vector3(-0.5, 0.06, 0), "-", plain, "set", "vol-", 0.2)
	set_labels["vol"] = _cam_text("VOLUME", Vector3(0, 0.06, 0.0), set_menu, 0.0016)
	_dev_key(set_menu, Vector3(0.5, 0.06, 0), "+", plain, "set", "vol+", 0.2)
	set_labels["voice"] = _dev_key(set_menu, Vector3(-0.31, -0.11, 0), "VOICE", plain, "set", "voice", 0.58)
	set_labels["haptics"] = _dev_key(set_menu, Vector3(0.31, -0.11, 0), "HAPTICS", plain, "set", "haptics", 0.58)
	set_labels["camera"] = _dev_key(set_menu, Vector3(-0.31, -0.28, 0), "CAMERA", plain, "set", "camera", 0.58)
	_dev_key(set_menu, Vector3(0.31, -0.28, 0), "BRING CAMERA", plain, "set", "bring", 0.58)
	_dev_key(set_menu, Vector3(-0.31, -0.45, 0), "BACK TO STUMP", Color(0.2, 0.45, 0.3), "set", "stump", 0.58)
	_dev_key(set_menu, Vector3(0.31, -0.45, 0), "MAIN MENU", Color(0.45, 0.3, 0.6), "set", "mainmenu", 0.58)
	set_labels["gore"] = _dev_key(set_menu, Vector3(0, -0.62, 0), "GORE", Color(0.5, 0.2, 0.2), "set", "gore", 1.2)
	_dev_key(set_menu, Vector3(0, -0.79, 0), "CLOSE", Color(0.5, 0.15, 0.15), "set", "close", 1.2)

func _set_text() -> void:
	(set_labels["turn"] as Label3D).text = "TURN: %s" % TURNS[turn_mode]
	(set_labels["hands"] as Label3D).text = "HANDS: %s" % ("ON" if use_hands else "OFF")
	(set_labels["music"] as Label3D).text = "MUSIC  %d / 10" % music_level
	(set_labels["vol"] as Label3D).text = "VOLUME  %d / 10" % master_level
	(set_labels["voice"] as Label3D).text = "VOICE: %s" % ("ON" if voice_on else "OFF")
	(set_labels["haptics"] as Label3D).text = "HAPTICS: %s" % ("ON" if haptics_on else "OFF")
	(set_labels["camera"] as Label3D).text = "CAMERA: %s" % ("OUT" if cam_on else "AWAY")
	(set_labels["gore"] as Label3D).text = "HORROR GORE: %s" % ("ON" if gore_on else "OFF")
	if warn_gore:
		warn_gore.text = "GORE: %s" % ("ON" if gore_on else "OFF")

func _audio_levels() -> void:
	music.volume_db = linear_to_db(music_level / 10.0 * 0.67) if music_level > 0 else -80.0
	AudioServer.set_bus_volume_db(0, linear_to_db(master_level / 10.0) if master_level > 0 else -80.0)

func _setting(what: String) -> void:
	match what:
		"turn": turn_mode = (turn_mode + 1) % TURNS.size()
		"hands": use_hands = not use_hands
		"music-": music_level = maxi(music_level - 1, 0)
		"music+": music_level = mini(music_level + 1, 10)
		"vol-": master_level = maxi(master_level - 1, 0)
		"vol+": master_level = mini(master_level + 1, 10)
		"voice": voice_on = not voice_on
		"haptics":
			haptics_on = not haptics_on
			if haptics_on:
				_buzz(1, 0.5, 0.1)
		"camera": _toggle_camera()
		"gore": gore_on = not gore_on
		"bring": _press("cambring", null)
		"stump": _press("gostump", null)
		"mainmenu":
			# back to the title screen, from anywhere
			set_menu.visible = false
			mod_menu.visible = false
			if cam_rec:
				_cam_stop()
			_show_menu("title")
			_hide_lasers()
			menu_placed = false
			_teleport(MENU_AT + Vector3(0, 0.75, 0))
		"close": set_menu.visible = false
	_audio_levels()
	_set_text()
	_apply_settings()

func _toggle_settings() -> void:
	if area == Area.MENU:
		set_menu.visible = false      # the main menu has its own buttons: no pop-up settings there
		return
	set_menu.visible = not set_menu.visible
	if set_menu.visible:
		mod_menu.visible = false
		var ahead := -camera.global_basis.z
		ahead.y = 0
		ahead = ahead.normalized() if ahead.length() > 0.01 else Vector3.FORWARD
		set_menu.global_position = camera.global_position + ahead * 0.6 + Vector3.DOWN * 0.1
		set_menu.rotation.y = atan2(-ahead.x, -ahead.z)
		_set_text()

# ---------- mod menu ----------

# ---------- the dev menu: a mech cockpit console ----------
# Left stick up / down picks a line, left / right changes the page, trigger switches it. Y closes.

func _hud_mat(c: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color = c
	m.no_depth_test = true
	m.render_priority = 10
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return m

func _hud_bar(pos: Vector3, size: Vector2, c: Color, parent: Node3D = null) -> MeshInstance3D:
	var quad := QuadMesh.new()
	quad.size = size
	return _mesh(quad, _hud_mat(c), pos, parent if parent else mod_menu)

func _hud_text(words: String, pos: Vector3, size: float, c: Color, align := HORIZONTAL_ALIGNMENT_LEFT) -> Label3D:
	var label := _cam_text(words, pos, mod_menu, size)
	label.modulate = c
	label.no_depth_test = true
	label.render_priority = 12
	label.outline_render_priority = 11
	label.horizontal_alignment = align
	return label

func _build_mod_menu() -> void:
	mod_menu = Node3D.new()
	mod_menu.visible = false
	add_child(mod_menu)
	var cyan := Color(0.25, 0.95, 1.0)
	var amber := Color(1.0, 0.55, 0.12)
	var plate := _hud_bar(Vector3(0, 0, -0.01), Vector2(0.98, 0.62), Color(0.01, 0.04, 0.08, 0.84))
	(plate.material_override as StandardMaterial3D).render_priority = 5      # always drawn first, everything else sits on top
	_hud_bar(Vector3(0, 0.265, 0.0), Vector2(0.98, 0.07), Color(cyan.r, cyan.g, cyan.b, 0.16))
	for edge in [-1.0, 1.0]:
		_hud_bar(Vector3(0, edge * 0.31, 0.002), Vector2(0.98, 0.004), Color(cyan.r, cyan.g, cyan.b, 0.8))
		# amber corner brackets
		_hud_bar(Vector3(edge * 0.43, 0.3, 0.003), Vector2(0.1, 0.014), amber)
		_hud_bar(Vector3(edge * 0.485, 0.265, 0.003), Vector2(0.014, 0.07), amber)
		_hud_bar(Vector3(edge * 0.43, -0.3, 0.003), Vector2(0.1, 0.014), amber)
		_hud_bar(Vector3(edge * 0.485, -0.265, 0.003), Vector2(0.014, 0.07), amber)
	_hud_text("// MECH-OS   DEV CONSOLE", Vector3(-0.46, 0.265, 0.01), 0.0014, cyan)
	mod_status = _hud_text("", Vector3(0.46, 0.265, 0.01), 0.001, amber, HORIZONTAL_ALIGNMENT_RIGHT)
	mod_data = [
		["SELF", [["FLY", "fly"], ["SPEED", "speed"], ["LOW GRAVITY", "gravity"], ["LONG ARMS", "arms"], ["JUMP BOOST", "jump"], ["SWIM FAST", "swimfast"]]],
		["WINGS", [["WINGS", "wings"], ["WING COLOUR", "wingcolour"], ["WING TIP", "wingtip"], ["WING GLOW", "wingglow"]]],
		["WORLD", [["GO FOREST", "forest"], ["GO MALL", "city"], ["GO PARK", "beach"], ["DEV ROOM", "room"], ["GO GAZEBO", "gazebo"], ["GO POOL", "pool"], ["GO SCHOOL", "school"], ["GO SKY", "sky"]]],
		["PLAYERS", [["KICK GUN", "kick"], ["BAN GUN", "ban"], ["NO GUN", "nogun"], ["TAG ME", "tagme"], ["UNTAG ME", "untag"], ["ALL CATS", "cats"]]],
		["FUN", [["RAINBOW", "rainbow"], ["BOTS +5", "bots"], ["CLEAR BOTS", "nobots"], ["FREEZE BOTS", "freeze"], ["CAMERA", "camera"], ["SETTINGS", "settings"], ["BOSS: SPREAD", "boss"]]]]
	mod_tabs.clear()
	for t in mod_data.size():
		var bar := _hud_bar(Vector3(-0.37, 0.16 - t * 0.075, 0.002), Vector2(0.2, 0.06), Color(cyan.r, cyan.g, cyan.b, 0.12))
		var label := _hud_text("%02d %s" % [t + 1, mod_data[t][0]], Vector3(-0.465, 0.16 - t * 0.075, 0.01), 0.0011, cyan)
		mod_tabs.append({"bar": bar, "label": label})
	_hud_bar(Vector3(-0.255, -0.02, 0.002), Vector2(0.003, 0.5), Color(cyan.r, cyan.g, cyan.b, 0.5))
	_hud_bar(Vector3(0.225, -0.02, 0.002), Vector2(0.003, 0.5), Color(cyan.r, cyan.g, cyan.b, 0.5))
	mod_bar = _hud_bar(Vector3(-0.02, 0.16, 0.003), Vector2(0.46, 0.048), Color(amber.r, amber.g, amber.b, 0.28))
	_hud_bar(Vector3(-0.2, 0.0, 0.001), Vector2(0.01, 0.048), amber, mod_bar)
	mod_rows.clear()
	for r in 8:
		var name_label := _hud_text("", Vector3(-0.24, 0.16 - r * 0.052, 0.01), 0.0011, Color(0.85, 1.0, 1.0))
		var state_label := _hud_text("", Vector3(0.21, 0.16 - r * 0.052, 0.01), 0.0011, cyan, HORIZONTAL_ALIGNMENT_RIGHT)
		mod_rows.append({"name": name_label, "state": state_label})
	mod_telemetry = _hud_text("", Vector3(0.238, 0.095, 0.01), 0.0008, cyan)
	mod_ring = Node3D.new()
	mod_ring.position = Vector3(0.35, -0.185, 0.0)
	mod_menu.add_child(mod_ring)
	for k in 16:
		var spoke := _hud_bar(Vector3(cos(k * TAU / 16.0), sin(k * TAU / 16.0), 0.0) * 0.045, Vector2(0.012 if k % 2 == 0 else 0.026, 0.008), amber if k % 4 == 0 else cyan, mod_ring)
		spoke.rotation.z = k * TAU / 16.0
	_hud_text("SYS", Vector3(0.245, -0.06, 0.01), 0.0008, cyan)
	_hud_bar(Vector3(0.35, -0.09, 0.002), Vector2(0.2, 0.014), Color(cyan.r, cyan.g, cyan.b, 0.2))
	mod_fps_bar = _hud_bar(Vector3(0.35, -0.09, 0.003), Vector2(1.0, 0.014), amber)
	_hud_bar(Vector3(0, -0.255, 0.002), Vector2(0.98, 0.003), Color(cyan.r, cyan.g, cyan.b, 0.5))
	_hud_text("STICK < >  PAGE      STICK ^ v  SELECT      TRIGGER  SWITCH      Y  CLOSE", Vector3(0, -0.285, 0.01), 0.0008, Color(cyan.r, cyan.g, cyan.b, 0.8), HORIZONTAL_ALIGNMENT_CENTER)
	mod_scan = _hud_bar(Vector3(0, 0, 0.004), Vector2(0.98, 0.008), Color(cyan.r, cyan.g, cyan.b, 0.12))
	_layers(mod_menu, 4)       # a cockpit display: the camera tablet never films it
	_mod_text()

func _mod_tab(t: int) -> void:
	mod_tab = clampi(t, 0, mod_data.size() - 1)
	mod_row = 0
	_mod_text()

func _mod_state(key: String) -> String:
	match key:
		"fly": return "ON" if fly else "OFF"
		"speed": return "ON" if super_speed else "OFF"
		"gravity": return "ON" if low_gravity else "OFF"
		"arms": return "ON" if arm_length > ARM_LENGTH else "OFF"
		"jump": return "ON" if jump_boost else "OFF"
		"swimfast": return "ON" if swim_fast else "OFF"
		"wings": return "ON" if wings_on else "OFF"
		"wingglow": return "ON" if wing_glow else "OFF"
		"rainbow": return "ON" if rainbow else "OFF"
		"freeze": return "ON" if bots_frozen else "OFF"
		"camera": return "OUT" if cam_on else "AWAY"
		"wingcolour": return WING_BASES[wing_hue][0]
		"wingtip": return WING_TIPS[wing_tip][0]
		"bots": return "%d" % bot_count
		"kick", "ban": return "ARMED" if gun == key else "-"
		"nogun": return "ACTIVE" if gun == "" else "-"
	return ">>"

func _mod_text() -> void:
	if mod_rows.is_empty():
		return
	var items: Array = mod_data[mod_tab][1]
	mod_row = clampi(mod_row, 0, items.size() - 1)
	var cyan := Color(0.25, 0.95, 1.0)
	for t in mod_tabs.size():
		var active := t == mod_tab
		var bar: MeshInstance3D = mod_tabs[t].bar
		(bar.material_override as StandardMaterial3D).albedo_color = Color(1.0, 0.55, 0.12, 0.5) if active else Color(cyan.r, cyan.g, cyan.b, 0.1)
		(mod_tabs[t].label as Label3D).modulate = Color(1, 1, 1) if active else Color(cyan.r, cyan.g, cyan.b, 0.8)
	for r in mod_rows.size():
		var shown := r < items.size()
		var name_label: Label3D = mod_rows[r].name
		var state_label: Label3D = mod_rows[r].state
		name_label.visible = shown
		state_label.visible = shown
		if not shown:
			continue
		name_label.text = items[r][0]
		name_label.modulate = Color(1, 1, 1) if r == mod_row else Color(0.7, 0.9, 0.95)
		var state := _mod_state(items[r][1])
		state_label.text = state
		if state in ["ON", "ARMED", "ACTIVE", "OUT"]:
			state_label.modulate = Color(0.35, 1.0, 0.5)
		elif state in ["OFF", "-", "AWAY"]:
			state_label.modulate = Color(0.4, 0.55, 0.6)
		elif state == ">>":
			state_label.modulate = Color(1.0, 0.55, 0.12)
		else:
			state_label.modulate = cyan
	mod_bar.position.y = 0.16 - mod_row * 0.052
	var flags := PackedStringArray()
	for pair in [["FLY", fly], ["SPD", super_speed], ["LOWG", low_gravity], ["ARMS", arm_length > ARM_LENGTH], ["JUMP", jump_boost], ["WING", wings_on], ["CAM", cam_on]]:
		if pair[1]:
			flags.append(pair[0])
	mod_status.text = "ACTIVE: %s" % (" ".join(flags) if not flags.is_empty() else "NONE")

func _toggle_mods() -> void:
	mod_menu.visible = developer and not mod_menu.visible
	if mod_menu.visible:
		set_menu.visible = false
		var ahead := -camera.global_basis.z
		ahead.y = 0
		ahead = ahead.normalized() if ahead.length() > 0.01 else Vector3.FORWARD
		mod_yaw = atan2(-ahead.x, -ahead.z)
		mod_menu.global_position = camera.global_position + ahead * 0.9 + Vector3.DOWN * 0.1
		mod_menu.rotation.y = mod_yaw
		mod_trig = true          # a trigger still held from before does not switch anything
		_mod_text()

func _mod_move(dx: int, dy: int) -> void:
	if dx != 0:
		mod_tab = posmod(mod_tab + dx, mod_data.size())
		mod_row = 0
	if dy != 0:
		mod_row = posmod(mod_row + dy, (mod_data[mod_tab][1] as Array).size())
	_buzz(0, 0.2, 0.02)
	_mod_text()

func _mod_select() -> void:
	var items: Array = mod_data[mod_tab][1]
	_buzz(0, 0.5, 0.05)
	_buzz(1, 0.5, 0.05)
	_mod(items[mod_row][1])

func _mod_frame(delta: float) -> void:
	mod_clock += delta
	# it hangs in front of your face and trails your gaze a little
	var ahead := -camera.global_basis.z
	ahead.y = 0
	ahead = ahead.normalized() if ahead.length() > 0.01 else Vector3.FORWARD
	mod_yaw = lerp_angle(mod_yaw, atan2(-ahead.x, -ahead.z), 1.0 - exp(-5.0 * delta))
	var flat := Vector3(-sin(mod_yaw), 0.0, -cos(mod_yaw))
	mod_menu.global_position = mod_menu.global_position.lerp(camera.global_position + flat * 0.9 + Vector3(0, -0.1, 0), 1.0 - exp(-9.0 * delta))
	mod_menu.rotation.y = mod_yaw
	mod_scan.position.y = fposmod(mod_clock * 0.3, 1.0) * 0.6 - 0.3
	mod_ring.rotation.z += delta * 1.3
	var fill := clampf(Engine.get_frames_per_second() / 72.0, 0.02, 1.0)
	mod_fps_bar.scale.x = fill * 0.2
	mod_fps_bar.position.x = 0.25 + fill * 0.1
	if int(mod_clock * 4.0) != int((mod_clock - delta) * 4.0):
		mod_telemetry.text = "AREA  %s\nSPEED %.1f M/S\nALT   %.1f M\nFPS   %d\nNET   %s\nBOTS  %d\nGUN   %s" % [
			Area.keys()[area], player.velocity.length(), player.global_position.y, Engine.get_frames_per_second(),
			("ONLINE %d" % (remotes.size() + 1)) if online else "OFFLINE", _active(), gun.to_upper() if gun != "" else "NONE"]
	# left stick moves, trigger switches
	var stick := controllers[0].get_vector2("primary")
	var dir := Vector2i.ZERO
	if absf(stick.y) > 0.6 and absf(stick.y) >= absf(stick.x):
		dir.y = -1 if stick.y > 0.0 else 1
	elif absf(stick.x) > 0.6:
		dir.x = 1 if stick.x > 0.0 else -1
	if dir == Vector2i.ZERO:
		mod_hold = 0.0
		mod_first = true
	else:
		mod_hold -= delta
		if mod_hold <= 0.0:
			mod_hold = 0.4 if mod_first else 0.13
			mod_first = false
			_mod_move(dir.x, dir.y)
	var pulled := false
	for i in 2:
		if hands[i].visible and trigger[i] > 0.6:
			pulled = true
	if pulled and not mod_trig:
		_mod_select()
	mod_trig = pulled


# the 11 character id inside any kind of youtube link
# whatever YouTube link is on the clipboard goes straight onto the TV
# ---- the TV plays real video clips (Theora .ogv): see the remote on the wall ----

func _build_tv_remote(room: Node3D) -> void:
	_tv_scan()
	tv_view = SubViewport.new()
	tv_view.size = Vector2i(640, 360)
	tv_view.disable_3d = true
	tv_view.render_target_update_mode = SubViewport.UPDATE_DISABLED
	room.add_child(tv_view)
	tv_player = VideoStreamPlayer.new()
	tv_player.size = Vector2(640, 360)
	tv_player.expand = true
	tv_player.loop = true
	tv_view.add_child(tv_player)
	var board := Node3D.new()
	board.position = Vector3(3.1, 0, -6.2)
	room.add_child(board)
	_panel(board, Vector3(0, 1.5, -0.08), Vector3(1.5, 1.2, 0.06), Color(0.12, 0.12, 0.16))
	_panel(board, Vector3(0, 0.75, -0.08), Vector3(0.1, 1.5, 0.06), Color(0.2, 0.2, 0.24))
	_text("TV REMOTE", Vector3(0, 2.03, 0), board, 0.0045)
	tv_status = _text("", Vector3(0, 1.82, 0), board, 0.0026)
	_button(board, Vector3(-0.36, 1.58, 0), "PLAY", Color(0.15, 0.5, 0.25), "tvplay", null, 0.6)
	_button(board, Vector3(0.36, 1.58, 0), "PAUSE", Color(0.7, 0.35, 0.15), "tvpause", null, 0.6)
	_button(board, Vector3(-0.36, 1.38, 0), "SPEED\nDOWN", Color(0.25, 0.3, 0.55), "tvslow", null, 0.6)
	_button(board, Vector3(0.36, 1.38, 0), "SPEED\nUP", Color(0.25, 0.3, 0.55), "tvfast", null, 0.6)
	_button(board, Vector3(-0.36, 1.18, 0), "PREV\nCLIP", Color(0.3, 0.3, 0.4), "tvprev", null, 0.6)
	_button(board, Vector3(0.36, 1.18, 0), "NEXT\nCLIP", Color(0.3, 0.3, 0.4), "tvnext", null, 0.6)
	_tv_status()

func _tv_scan() -> void:
	tv_clips.clear()
	if FileAccess.file_exists("res://tv/index.txt"):
		for line in FileAccess.get_file_as_string("res://tv/index.txt").split("\n", false):
			var entry := line.strip_edges()
			if entry != "" and not entry.begins_with("#"):
				tv_clips.append([entry.get_basename().replace("_", " "), "res://tv/" + entry])
	for dir in ["user://tv", OS.get_system_dir(OS.SYSTEM_DIR_MOVIES).path_join("ClaudeTag")]:
		if DirAccess.dir_exists_absolute(dir):
			for file in DirAccess.get_files_at(dir):
				if file.to_lower().ends_with(".ogv"):
					tv_clips.append([file.get_basename().replace("_", " "), dir.path_join(file)])

func _tv_load(index: int) -> void:
	if tv_clips.is_empty():
		return
	tv_at = posmod(index, tv_clips.size())
	var path: String = tv_clips[tv_at][1]
	var stream: VideoStream
	if path.begins_with("res://"):
		stream = load(path) as VideoStream
	else:
		var file_stream := VideoStreamTheora.new()
		file_stream.file = path
		stream = file_stream
	tv_player.stream = stream
	tv_player.paused = false
	tv_player.play()
	tv_view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	var screen := StandardMaterial3D.new()
	screen.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	screen.albedo_texture = tv_view.get_texture()
	tv_screen.material_override = screen
	tv_label.text = ""
	tv_id = ""
	_tv_status()

func _tv_play() -> void:
	if tv_clips.is_empty():
		_say("No TV clips found. See the README: TV clips.")
		return
	if tv_player.stream == null:
		_tv_load(maxi(tv_at, 0))
	else:
		tv_player.paused = false
		if not tv_player.is_playing():
			tv_player.play()
	_tv_status()

func _tv_status() -> void:
	if tv_status == null:
		return
	if tv_online != "":
		var how := "PAUSED" if tv_sync_paused else "PLAYING"
		tv_status.text = "ONLINE: shared with the room\n%s  %sx" % [how, str(tv_sync_speed)] if tv_loaded == tv_online else "ONLINE\n" + tv_wait
	elif tv_clips.is_empty():
		tv_status.text = "NO CLIPS FOUND"
	elif tv_player.stream == null:
		tv_status.text = "%d clips ready\npress PLAY" % tv_clips.size()
	else:
		tv_status.text = "%s\n%s  %s" % [tv_clips[tv_at][0], "PAUSED" if tv_player.paused else "PLAYING", str(TV_SPEEDS[tv_speed_at]) + "x"]

# faster: run the decoder extra times each frame. slower: play in short bursts
func _tv_tick(delta: float) -> void:
	if tv_download != null:
		var total := tv_download.get_body_size()
		tv_wait = "DOWNLOADING %d%%" % int(100.0 * tv_download.get_downloaded_bytes() / total) if total > 0 else "DOWNLOADING..."
		tv_label.text = tv_wait
		_tv_status()
	if tv_online != "" and tv_loaded == tv_online:
		_tv_follow()
		return
	if tv_player == null or tv_player.stream == null or tv_player.paused or not tv_player.is_playing():
		return
	var rate: float = TV_SPEEDS[tv_speed_at]
	tv_player.volume_db = -6.0 if rate == 1.0 else -80.0
	if rate > 1.0:
		tv_extra += rate - 1.0
		while tv_extra >= 1.0:
			tv_extra -= 1.0
			tv_player.notification(Node.NOTIFICATION_INTERNAL_PROCESS)
		tv_player.set_process_internal(true)
	elif rate < 1.0:
		tv_cycle = fmod(tv_cycle + delta, 0.4)
		tv_player.set_process_internal(tv_cycle < 0.4 * rate)
	else:
		tv_player.set_process_internal(true)

# where the server says the video should be right now
func _tv_target() -> float:
	if tv_sync_paused:
		return tv_sync_pos
	return tv_sync_pos + (Time.get_ticks_msec() - tv_sync_at) / 1000.0 * tv_sync_speed

# the server decides the position; seeking is not possible in Theora, so catch up by running the
# decoder extra times and wait by holding it still, restart if far ahead
func _tv_follow() -> void:
	if tv_player.paused != tv_sync_paused:
		tv_player.paused = tv_sync_paused
		_tv_status()
	if tv_sync_paused:
		return
	if not tv_player.is_playing():
		tv_player.play()
	var diff := _tv_target() - tv_player.stream_position
	if diff < -2.0:
		tv_player.stop()
		tv_player.play()
		return
	var quiet := absf(diff) > 0.35
	tv_player.volume_db = -80.0 if quiet else -6.0
	if diff > 0.35:
		tv_extra += clampf(diff * 4.0, 1.0, 6.0)
		while tv_extra >= 1.0:
			tv_extra -= 1.0
			tv_player.notification(Node.NOTIFICATION_INTERNAL_PROCESS)
		tv_player.set_process_internal(true)
	else:
		tv_player.set_process_internal(diff > -0.35)

func _tv_base() -> String:
	return server_url.replace("wss://", "https://").replace("ws://", "http://").trim_suffix("/")

func _tv_remote(m: Dictionary) -> void:
	var status := str(m.get("status", ""))
	if status == "none":
		tv_online = ""
		tv_loaded = ""
		tv_player.stop()
		tv_player.stream = null
		tv_view.render_target_update_mode = SubViewport.UPDATE_DISABLED
		tv_screen.material_override = _flat(Color(0.03, 0.03, 0.08))
		tv_label.text = "TV\n\nCOPY A YOUTUBE LINK\nit loads here by itself\n(or press PASTE)"
		_tv_status()
		return
	var id := str(m.get("id", ""))
	if status == "error":
		tv_wait = "FAILED: " + str(m.get("error", "unknown"))
		tv_label.text = tv_wait
		tv_label.position = Vector3(0, 2.1, -6.31)
		_say("TV: " + tv_wait)
		_tv_status()
		return
	tv_online = id
	if status == "loading":
		tv_loaded = ""
		tv_player.stop()
		tv_player.stream = null
		tv_wait = "THE SERVER IS DOWNLOADING\nTHE VIDEO..."
		tv_label.text = tv_wait
		tv_label.position = Vector3(0, 2.1, -6.31)
		tv_screen.material_override = _flat(Color(0.03, 0.03, 0.08))
		_tv_status()
		return
	tv_sync_pos = float(m.get("pos", 0.0))
	tv_sync_at = Time.get_ticks_msec()
	tv_sync_paused = bool(m.get("paused", false))
	tv_sync_speed = float(m.get("speed", 1.0))
	if tv_loaded == id:
		_tv_status()
		return
	var file := "user://tvcache/%s.ogv" % id
	DirAccess.make_dir_recursive_absolute("user://tvcache")
	if FileAccess.file_exists(file) and tv_download == null:
		_tv_open_cached(id, file)
		return
	if tv_download != null:
		tv_download.queue_free()
	tv_download = HTTPRequest.new()
	tv_download.download_file = file + ".part"
	add_child(tv_download)
	tv_download.request_completed.connect(func(result, code, _h, _b):
		tv_download.queue_free()
		tv_download = null
		if result == HTTPRequest.RESULT_SUCCESS and code == 200 and tv_online == id:
			DirAccess.rename_absolute(file + ".part", file)
			_tv_open_cached(id, file)
		else:
			tv_wait = "DOWNLOAD FAILED"
			tv_label.text = tv_wait
			_say("TV: the download failed.")
	)
	tv_download.request(_tv_base() + str(m.get("url", "")))

func _tv_open_cached(id: String, file: String) -> void:
	var stream := VideoStreamTheora.new()
	stream.file = file
	tv_player.loop = false
	tv_player.stream = stream
	tv_player.paused = tv_sync_paused
	tv_player.play()
	tv_loaded = id
	tv_view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	var screen := StandardMaterial3D.new()
	screen.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	screen.albedo_texture = tv_view.get_texture()
	tv_screen.material_override = screen
	tv_label.text = ""
	_tv_status()

func _tv_paste(force := false) -> void:
	var clip := DisplayServer.clipboard_get().strip_edges()
	if clip == "" or (clip == tv_clip and not force):
		return
	tv_clip = clip
	var id := _video_id(clip)
	if id != "" and online and moderator:
		if id != tv_online or force:
			net.send({"t": "tvlink", "link": clip})
			tv_wait = "SENDING THE LINK TO THE SERVER..."
			_tv_status()
	elif id != "" and (id != tv_id or force):
		_load_tv(id)
	elif id == "" and force:
		_say("Copy a YouTube link first, then press PASTE.")

func _video_id(text: String) -> String:
	var pattern := RegEx.new()
	pattern.compile("(?:v=|youtu\\.be/|shorts/|embed/|live/)([A-Za-z0-9_-]{11})")
	var found := pattern.search(text)
	if found:
		return found.get_string(1)
	var bare := RegEx.new()
	bare.compile("^[A-Za-z0-9_-]{11}$")
	return text if bare.search(text) else ""

func _load_tv(id: String) -> void:
	tv_id = id
	tv_title = ""
	tv_label.text = "LOADING..."
	_say("TV: loading...")
	var picture := HTTPRequest.new()
	add_child(picture)
	picture.request_completed.connect(func(result, status, _h, body):
		picture.queue_free()
		if tv_id != id:
			return
		var image := Image.new()
		if result == HTTPRequest.RESULT_SUCCESS and status == 200 and image.load_jpg_from_buffer(body) == OK:
			var material := StandardMaterial3D.new()
			material.albedo_texture = ImageTexture.create_from_image(image)
			material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			tv_screen.material_override = material
			tv_label.text = tv_title if tv_title != "" else "VIDEO READY"
			tv_label.position = Vector3(0, 1.3, -6.3)
			_say("TV ready: go to the dev room TV and press OPEN IN BROWSER.")
		else:
			tv_label.text = "COULD NOT LOAD THAT VIDEO\nOPEN IN BROWSER STILL WORKS"
			tv_label.position = Vector3(0, 2.1, -6.31)
			_say("TV: could not load the thumbnail (check the link / internet).")
	)
	picture.request("https://i.ytimg.com/vi/%s/hqdefault.jpg" % id)
	var names := HTTPRequest.new()
	add_child(names)
	names.request_completed.connect(func(result, status, _h, body):
		names.queue_free()
		var data: Variant = JSON.parse_string(body.get_string_from_utf8()) if result == HTTPRequest.RESULT_SUCCESS and status == 200 else null
		if tv_id == id and data is Dictionary and data.has("title"):
			tv_title = str(data.title)
			if tv_screen.material_override is StandardMaterial3D and (tv_screen.material_override as StandardMaterial3D).albedo_texture:
				tv_label.text = tv_title
	)
	names.request("https://www.youtube.com/oembed?format=json&url=" + ("https://www.youtube.com/watch?v=" + id).uri_encode())

func _enter_dev() -> void:
	_say("Dev room. Mod menu: press Y.")
	_teleport(DEV_AT + Vector3(0, 0.75, 0))

func _mod(what: String) -> void:
	if not developer:
		return
	match what:
		"fly": fly = not fly
		"speed": super_speed = not super_speed
		"gravity": low_gravity = not low_gravity
		"kick", "ban": gun = what
		"nogun": gun = ""
		"room": _teleport(DEV_AT + Vector3(0, 0.75, 0))
		"boss":
			mod_menu.visible = false
			_enter_boss()
		"arms": arm_length = 2.6 if arm_length <= ARM_LENGTH else ARM_LENGTH
		"jump": jump_boost = not jump_boost
		"swimfast": swim_fast = not swim_fast
		"gazebo": _teleport(GAZEBO_AT + Vector3(0, 0.9, 1.0))
		"pool": _teleport(Vector3(POOL_X0 - 2.0, 0.75, (POOL_Z0 + POOL_Z1) / 2.0))
		"rainbow":
			rainbow = not rainbow
			_paint()
		"freeze": bots_frozen = not bots_frozen
		"bots":
			bot_count += 5
		"nobots":
			bot_count = 0
		"tagme":
			player_it = true
			_tagged()
		"untag":
			player_it = false
			_paint()
		"cats":
			owned = ITEMS.duplicate()
			owned.append("ADMIN")
			_apply_settings()
		"forest", "city", "beach", "school", "sky": _press("goto", what)
		"wings":
			wings_on = not wings_on
			wings_root.visible = wings_on
		"camera": _toggle_camera()
		"settings":
			mod_menu.visible = false
			_toggle_settings()
		"wingcolour":
			wing_hue = (wing_hue + 1) % WING_BASES.size()
			_wing_paint()
		"wingtip":
			wing_tip = (wing_tip + 1) % WING_TIPS.size()
			_wing_paint()
		"wingglow":
			wing_glow = not wing_glow
			_wing_paint()
		"close": mod_menu.visible = false
	_mod_text()

# whoever is closest to the line the right paw points along
func _shoot(from: Vector3, way: Vector3) -> void:
	var best := 0.6
	var hit_remote := 0
	var hit_bot := -1
	for id in remotes:
		var to: Vector3 = remotes[id].root.global_position + Vector3.UP * 0.6 - from
		var off := (to - way * to.dot(way)).length()
		if to.dot(way) > 0.0 and off < best:
			best = off
			hit_remote = id
	for i in _active():
		var to: Vector3 = bots[i].global_position + Vector3.UP * 0.6 - from
		var off := (to - way * to.dot(way)).length()
		if to.dot(way) > 0.0 and off < best:
			best = off
			hit_bot = i
			hit_remote = 0
	_play("tag", from)
	if hit_remote:
		if moderator:
			net.send({"t": gun, "id": hit_remote})
		else:
			_say("Real players need MODKEY first.")
			mod_status.text = "NEED MODKEY (PC)"
	elif hit_bot >= 0:
		bot_count = maxi(_active() - 1, 0)
		var gone: Node3D = bots.pop_at(hit_bot)
		gone.queue_free()
		brains.remove_at(hit_bot)
		bot_skins.remove_at(hit_bot)
		bot_it.remove_at(hit_bot)

func _in_dev_room() -> bool:
	var y := camera.global_position.y
	return y > 55.0 and y < 85.0

func _food_shown(f: Dictionary) -> bool:
	return fridge_open or not f.home_now

func _update_foods(delta: float) -> void:
	var space := get_world_3d().direct_space_state
	var mouth := camera.global_position + camera.global_basis.y * -0.12 + camera.global_basis.z * -0.1
	for f in foods:
		var node: Node3D = f.node
		node.visible = _food_shown(f)
		if not node.visible:
			continue
		if f.held >= 0:
			var hand: Node3D = hands[f.held]
			if grips[f.held] < 0.4 or not hand.visible:
				f.speed = ((hand.global_position - f.last) / maxf(delta, 0.001)).limit_length(4.0) if f.has("last") else Vector3.ZERO
				f.held = -1
				f.rest = 0.0
			else:
				f["last"] = node.global_position
				node.global_position = hand.global_position
				if node.global_position.distance_to(mouth) < 0.22:
					foods_eaten += 1
					_play("munch", mouth)
					_buzz(0, 0.6, 0.1)
					_buzz(1, 0.6, 0.1)
					food_note = 2.5
					food_text = "YUM! %s" % f.name
					hud.text = food_text
					f.held = -1
					f.home_now = true
					node.global_position = dev_room.to_global(f.home)
					node.visible = fridge_open
				continue
		# free: fall, then rest where it lands and go home after a while
		var here := node.global_position
		if not f.home_now:
			f.speed.y -= GRAVITY * delta
			var to: Vector3 = here + f.speed * delta
			var local := dev_room.to_local(to)
			local.x = clampf(local.x, -6.3, 6.3)
			local.z = clampf(local.z, -6.3, 6.3)
			to = dev_room.to_global(local)
			var hit := _ray(space, here + Vector3.UP * 0.1, to + Vector3.DOWN * 0.06)
			if hit.is_empty():
				node.global_position = to
				f.rest = 0.0
			else:
				node.global_position = hit.position + Vector3.UP * 0.06
				f.speed = Vector3.ZERO
				f.rest += delta
				if f.rest > 20.0:
					f.home_now = true
					node.global_position = dev_room.to_global(f.home)
					node.visible = fridge_open
		# pick up with the grip
		for i in 2:
			if hands[i].visible and grips[i] > 0.6 and node.visible and f.held < 0 and not foods.any(func(o): return o.held == i) \
					and hands[i].global_position.distance_to(node.global_position) < 0.22:
				f.held = i
				f.home_now = false
				_buzz(i, 0.4, 0.05)
	if food_note > 0.0:
		food_note -= delta
		if food_note > 0.0 and hud.text == "":
			hud.text = food_text

# ---------- the caves, the mines and the monster ----------

const CRYSTALS := [Color(0.2, 0.9, 1.0), Color(1.0, 0.3, 0.9), Color(0.3, 1.0, 0.5), Color(1.0, 0.6, 0.2), Color(0.6, 0.4, 1.0)]

# a glowing doorway in the floor: step over it to go where it says
func _portal(pos: Vector3, words: String, action: String, value: Variant, c: Color, radius := 1.2) -> void:
	var node := Node3D.new()
	node.position = pos
	build_root.add_child(node)
	_cone(radius, radius, 0.03, _flat(Color(0.0, 0.0, 0.0)), Vector3(0, 0.02, 0), node)
	_cone(radius * 0.6, radius * 0.6, 0.035, _flat(Color(0.02, 0.0, 0.06)), Vector3(0, 0.025, 0), node)
	var ring := TorusMesh.new()
	ring.inner_radius = radius
	ring.outer_radius = radius + 0.12
	_mesh(ring, _glow(c), Vector3(0, 0.05, 0), node)
	var label := _text(words, Vector3(0, 1.5, 0), node, 0.006)
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.modulate = c.lightened(0.4)
	portals.append({"node": node, "radius": radius, "action": action, "value": value})

func _check_portals(delta: float) -> void:
	portal_cool -= delta
	if portal_cool > 0.0 or portals.is_empty():
		return
	var head := camera.global_position
	for p in portals:
		var node: Node3D = p.node
		var at := node.global_position
		if Vector2(head.x - at.x, head.z - at.z).length() < p.radius and head.y > at.y - 0.3 and head.y < at.y + 2.6:
			portal_cool = 2.5
			_press(p.action, p.value)
			return

func _crystal(at: Vector3, c: Color, big := 1.0) -> void:
	var mat := _glow(c)
	for k in 3:
		var a := k * 2.1 + at.x
		var h := (0.6 + 0.35 * k) * big
		var spike := _cone(0.13 * big, 0.0, h, mat, at + Vector3(sin(a) * 0.15 * big, h / 2.0, cos(a) * 0.15 * big), build_root)
		spike.rotation = Vector3(sin(a) * 0.25, 0, cos(a) * 0.25)

func _lamp(at: Vector3, c: Color, reach := 9.0) -> void:
	var light := OmniLight3D.new()
	light.position = at
	light.light_color = c
	light.omni_range = reach
	light.light_energy = 1.6
	build_root.add_child(light)

func _pillar(pos: Vector3, radius: float, height: float, c: Color) -> void:
	var shape := CylinderShape3D.new()
	shape.radius = radius
	shape.height = height
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius * 0.88
	mesh.bottom_radius = radius
	mesh.height = height
	mesh.radial_segments = 10
	_solid(shape, mesh, c, pos + Vector3.UP * height / 2.0, 0.0, "rock")

func _mushroom(pos: Vector3, tall: float, c: Color) -> void:
	_cone(0.1, 0.08, tall, _material(Color(0.9, 0.88, 0.8)), pos + Vector3(0, tall / 2.0, 0), build_root)
	_ball(tall * 0.45, _glow(c), pos + Vector3(0, tall, 0), build_root).scale = Vector3(1.0, 0.5, 1.0)

# four chambers around a great cavern, joined by tunnels
func _build_caves() -> void:
	var room := Node3D.new()
	room.position = CAVE_AT
	add_child(room)
	build_root = room
	var rock := Color(0.38, 0.33, 0.4)
	var tones := [rock, rock.lightened(0.12), rock.darkened(0.12)]
	var random := RandomNumberGenerator.new()
	random.seed = 77
	var pond := [CHAMBER - 10.0, CHAMBER + 10.0, -8.0, 8.0]
	_deck(-80.0, 80.0, -80.0, 80.0, [pond], rock)
	_block(Vector3(CHAMBER, -3.1, 0), Vector3(20, 1, 16), Color(0.35, 0.5, 0.6), 0.0, "rock")
	_slab(Vector3(CHAMBER - 10.0, 0.0, 0), Vector3(CHAMBER - 4.0, -2.6, 0), 10.0, 0.5, Color(0.5, 0.45, 0.55))
	_water_box(pond)
	_block(Vector3(0, 16.5, 0), Vector3(162, 1, 162), rock.darkened(0.3), 0.0, "rock")
	for side in [-1.0, 1.0]:
		_block(Vector3(side * 80.5, 8, 0), Vector3(1, 17, 162), rock, 0.0, "rock")
		_block(Vector3(0, 8, side * 80.5), Vector3(162, 17, 1), rock, 0.0, "rock")
	# the great cavern's wall, with a gap for each tunnel
	for k in 38:
		var a := k * TAU / 38.0
		var at := Vector3(cos(a) * 26.0, 0, sin(a) * 26.0)
		if minf(absf(at.x), absf(at.z)) >= 6.5:
			_pillar(at, random.randf_range(2.6, 3.6), 16.5, tones[k % 3])
	var centres := {"N": Vector3(0, 0, -CHAMBER), "S": Vector3(0, 0, CHAMBER), "E": Vector3(CHAMBER, 0, 0), "W": Vector3(-CHAMBER, 0, 0)}
	for key in centres:
		var c: Vector3 = centres[key]
		var axis := c.normalized()
		var across := Vector3(-axis.z, 0, axis.x)
		for k in 26:
			var a := k * TAU / 26.0
			var off := Vector3(cos(a) * 16.0, 0, sin(a) * 16.0)
			if not (absf(off.dot(across)) < 6.5 and off.dot(axis) < 0.0):
				_pillar(c + off, random.randf_range(2.6, 3.6), 16.5, tones[k % 3])
		for k in 4:
			for s in [-1.0, 1.0]:
				_pillar(axis * (29.5 + k * 3.6) + across * s * 6.6, 3.0, 16.5, tones[k % 3])
	# stalactites
	var stone := _material(rock.darkened(0.25))
	for k in 60:
		var drip := random.randf_range(1.5, 4.5)
		_cone(0.0, random.randf_range(0.3, 0.9), drip, stone, Vector3(random.randf_range(-74.0, 74.0), 16.0 - drip / 2.0, random.randf_range(-74.0, 74.0)), room)
	# --- the great cavern: a stepped mound to climb, boulders and crystals
	_pillar(Vector3.ZERO, 9.0, 2.4, rock.lightened(0.15))
	_pillar(Vector3.ZERO, 6.0, 4.8, rock.lightened(0.2))
	_pillar(Vector3.ZERO, 3.0, 7.2, rock.lightened(0.25))
	_crystal(Vector3(0, 7.2, 0), CRYSTALS[0], 2.6)
	_lamp(Vector3(0, 11.0, 0), CRYSTALS[0], 22.0)
	for k in 4:
		var a := k * TAU / 4.0 + 0.8
		_pillar(Vector3(cos(a) * 11.5, 0, sin(a) * 11.5), 1.6, 1.4, rock.lightened(0.1))
	for k in 12:
		var a := random.randf_range(0.0, TAU)
		var r := random.randf_range(12.0, 21.0)
		if minf(absf(cos(a) * r), absf(sin(a) * r)) > 5.5:
			_block(Vector3(cos(a) * r, 0.6, sin(a) * r), Vector3(random.randf_range(1.5, 3.0), 1.2, random.randf_range(1.5, 3.0)), rock.lightened(0.1), random.randf_range(0.0, 3.0), "rock")
	for k in 20:
		var a := random.randf_range(0.0, TAU)
		var r := random.randf_range(8.0, 22.0)
		_crystal(Vector3(cos(a) * r, 0, sin(a) * r), CRYSTALS[k % 5], random.randf_range(0.9, 1.8))
		if k % 4 == 0:
			_lamp(Vector3(cos(a) * r, 1.8, sin(a) * r), CRYSTALS[k % 5], 12.0)
	_portal(Vector3(-15.0, 0, 15.0), "UP TO THE STUMP", "gostump", null, Color(1.0, 0.9, 0.5), 1.5)
	_lamp(Vector3(-15.0, 4.0, 15.0), Color(1.0, 0.85, 0.6), 12.0)
	_sign("THE GREAT CAVERN", Vector3(0, 12.0, 21.0), PI, 0.012)
	_sign("NORTH\nCRYSTAL GARDEN", Vector3(0, 3.0, -21.0), 0.0, 0.006)
	_sign("SOUTH\nMINE SHAFTS", Vector3(0, 3.0, 21.0), PI, 0.006)
	_sign("EAST\nUNDERGROUND LAKE", Vector3(21.0, 3.0, 0), -PI / 2.0, 0.006)
	_sign("WEST\nMUSHROOM GROVE", Vector3(-21.0, 3.0, 0), PI / 2.0, 0.006)
	# --- north: the crystal garden, with a spiral of pillars up to a high ledge
	var north: Vector3 = centres["N"]
	for k in 16:
		var a := random.randf_range(0.0, TAU)
		var r := random.randf_range(3.0, 13.0)
		_crystal(north + Vector3(cos(a) * r, 0, sin(a) * r), CRYSTALS[k % 5], random.randf_range(2.0, 3.4))
	for k in 5:
		_lamp(north + Vector3(cos(k * 1.26) * 9.0, 4.0, sin(k * 1.26) * 9.0), CRYSTALS[k % 5], 14.0)
	for k in 6:
		_pillar(north + Vector3(cos(k * 1.2 + 0.5) * 9.0, 0, sin(k * 1.2 + 0.5) * 9.0), 1.4 if k < 5 else 3.0, 1.5 + k * 1.3, rock.lightened(0.15))
	_sign("THE CRYSTAL GARDEN", north + Vector3(0, 6.0, 14.5), PI, 0.01)
	# --- west: giant mushrooms to bounce up, small ones to look at
	var west: Vector3 = centres["W"]
	for k in 4:
		var h := 2.2 + k * 1.4
		var at := west + Vector3(-9.0 + k * 3.8, 0, -3.0 + (k % 2) * 6.0)
		_pillar(at, 0.8, h, Color(0.9, 0.88, 0.8))
		_pillar(at + Vector3(0, h, 0), 2.8, 0.5, CRYSTALS[(k + 1) % 5].darkened(0.2))
		_ball(1.2, _glow(CRYSTALS[(k + 1) % 5]), at + Vector3(0, h + 0.8, 0), room).scale = Vector3(1.0, 0.3, 1.0)
	for k in 30:
		var a := random.randf_range(0.0, TAU)
		var r := random.randf_range(3.0, 14.0)
		_mushroom(west + Vector3(cos(a) * r, 0, sin(a) * r), random.randf_range(0.4, 1.2), CRYSTALS[k % 5])
		if k % 6 == 0:
			_lamp(west + Vector3(cos(a) * r, 1.6, sin(a) * r), CRYSTALS[k % 5], 10.0)
	_sign("THE MUSHROOM GROVE", west + Vector3(0, 6.0, 14.5), PI, 0.01)
	# --- east: the underground lake, with stepping stones
	var east: Vector3 = centres["E"]
	for k in 5:
		_pillar(east + Vector3(-5.0 + k * 3.0, -2.6, -3.0 + (k % 2) * 6.0), 1.2, 2.9, rock.lightened(0.2))
	for k in 14:
		var a := random.randf_range(0.0, TAU)
		var r := random.randf_range(12.0, 15.0)
		_crystal(east + Vector3(cos(a) * r, 0, sin(a) * r), CRYSTALS[k % 5], random.randf_range(1.2, 2.2))
	_lamp(east + Vector3(0, 6.0, 0), Color(0.3, 0.8, 1.0), 20.0)
	_sign("THE UNDERGROUND LAKE", east + Vector3(0, 6.0, 14.5), PI, 0.01)
	# --- south: three shafts down to the mines
	var south: Vector3 = centres["S"]
	cave_holes.clear()
	for k in 3:
		var hole: Vector3 = south + [Vector3(-8.0, 0, -3.0), Vector3(0, 0, 6.0), Vector3(8.0, 0, -3.0)][k]
		cave_holes.append(hole)
		_portal(hole, "MINE %d" % (k + 1), "mine", k, CRYSTALS[k * 2 % 5], 1.5)
		_crystal(hole + Vector3(2.4, 0, 0), CRYSTALS[k * 2 % 5], 1.5)
		_crystal(hole + Vector3(-2.4, 0, 0), CRYSTALS[k * 2 % 5], 1.5)
		_lamp(hole + Vector3(0, 3.0, 0), CRYSTALS[k * 2 % 5], 10.0)
	_sign("THE MINE SHAFTS\nbeware what lurks below", south + Vector3(0, 3.5, -10.0), PI, 0.008)
	build_root = self

func _gen_maze() -> void:
	mine_links.clear()
	var random := RandomNumberGenerator.new()
	random.seed = 11
	for i in MINE_N:
		for j in MINE_N:
			mine_links[Vector2i(i, j)] = []
	var stack: Array = [Vector2i(0, 0)]
	var seen := {Vector2i(0, 0): true}
	var steps := [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]
	while not stack.is_empty():
		var c: Vector2i = stack.back()
		var options: Array = []
		for d in steps:
			var n: Vector2i = c + d
			if n.x >= 0 and n.x < MINE_N and n.y >= 0 and n.y < MINE_N and not seen.has(n):
				options.append(n)
		if options.is_empty():
			stack.pop_back()
		else:
			var pick: Vector2i = options[random.randi() % options.size()]
			seen[pick] = true
			mine_links[c].append(pick)
			mine_links[pick].append(c)
			stack.append(pick)
	# a few loops, so the monster can come round the other way
	for k in 16:
		var c := Vector2i(random.randi() % MINE_N, random.randi() % MINE_N)
		var d: Vector2i = steps[random.randi() % 4]
		var n: Vector2i = c + d
		if n.x >= 0 and n.x < MINE_N and n.y >= 0 and n.y < MINE_N and not mine_links[c].has(n):
			mine_links[c].append(n)
			mine_links[n].append(c)

func _cell_centre(c: Vector2i) -> Vector3:
	return Vector3(-14.0 + c.x * MINE_P, 0, -14.0 + c.y * MINE_P)

func _cell_of(p: Vector3) -> Vector2i:
	if absf(p.x) > 17.4 or absf(p.z) > 17.4:
		return Vector2i(-1, -1)
	return Vector2i(clampi(roundi((p.x + 14.0) / MINE_P), 0, MINE_N - 1), clampi(roundi((p.z + 14.0) / MINE_P), 0, MINE_N - 1))

func _maze_path(a: Vector2i, b: Vector2i) -> Array:
	var prev := {a: a}
	var queue: Array = [a]
	while not queue.is_empty():
		var c: Vector2i = queue.pop_front()
		if c == b:
			break
		for n in mine_links[c]:
			if not prev.has(n):
				prev[n] = c
				queue.append(n)
	if not prev.has(b):
		return []
	var path: Array = [b]
	var cur: Vector2i = b
	while cur != a:
		cur = prev[cur]
		path.push_front(cur)
	return path

func _build_mines() -> void:
	var room := Node3D.new()
	room.position = Vector3(CAVE_AT.x, MINE_Y, 0)
	add_child(room)
	mine_root = room
	build_root = room
	_gen_maze()
	var rock := Color(0.55, 0.36, 0.2)
	var dirt := Color(0.4, 0.26, 0.15)
	var random := RandomNumberGenerator.new()
	random.seed = 5
	var lake := [-9.0, 9.0, 21.5, 38.0]
	_deck(-25.0, 25.0, -20.0, 48.0, [lake], rock, "grass")
	_block(Vector3(0, -3.1, 29.75), Vector3(18, 1, 16.5), Color(0.45, 0.35, 0.25), 0.0, "grass")
	_slab(Vector3(0, 0.0, 21.5), Vector3(0, -2.6, 26.0), 10.0, 0.5, Color(0.5, 0.4, 0.3))
	_water_box(lake)
	# outer walls and ceilings
	for side in [-1.0, 1.0]:
		_block(Vector3(side * 17.5, 3, 0), Vector3(1, 6, 36), rock, 0.0, "grass")
		_block(Vector3(side * 14.5, 5, 30.0), Vector3(1, 10, 26), rock, 0.0, "grass")
		_block(Vector3(side * 10.5, 3, 17.5), Vector3(14, 6, 1), rock, 0.0, "grass")
	_block(Vector3(0, 3, -17.5), Vector3(36, 6, 1), rock, 0.0, "grass")
	_block(Vector3(0, 5, 43.0), Vector3(30, 10, 1), rock, 0.0, "grass")
	_block(Vector3(0, 6.5, 0), Vector3(37, 1, 37), dirt, 0.0, "grass")
	_block(Vector3(0, 10.5, 30.0), Vector3(30, 1, 26), dirt, 0.0, "grass")
	# the maze
	for i in MINE_N:
		for j in MINE_N:
			var c := Vector2i(i, j)
			var at := _cell_centre(c)
			if i < MINE_N - 1 and not mine_links[c].has(Vector2i(i + 1, j)):
				_block(at + Vector3(3.5, 3, 0), Vector3(1, 6, 8.0), rock, 0.0, "grass")
			if j < MINE_N - 1 and not mine_links[c].has(Vector2i(i, j + 1)):
				_block(at + Vector3(0, 3, 3.5), Vector3(8.0, 6, 1), rock, 0.0, "grass")
			if (i + j) % 2 == 0:
				var timber := Color(0.35, 0.22, 0.1)
				_panel(room, at + Vector3(0, 5.8, 0), Vector3(6.0, 0.3, 0.35), timber)
				for s in [-1.0, 1.0]:
					_panel(room, at + Vector3(s * 2.9, 2.9, 0), Vector3(0.35, 5.8, 0.35), timber)
			if random.randf() < 0.5:
				var corner := Vector3(random.randf_range(-2.4, 2.4), 0, random.randf_range(-2.4, 2.4))
				var tint: Color = CRYSTALS[random.randi() % 5]
				_crystal(at + corner, tint, random.randf_range(0.8, 1.6))
				if (i + j) % 2 == 0 and lamps_made < 16:
					lamps_made += 1
					_lamp(at + corner + Vector3(0, 2.0, 0), tint, 8.0)
	# the lake at the back
	for k in 12:
		var side := -1.0 if k % 2 == 0 else 1.0
		_crystal(Vector3(side * random.randf_range(10.5, 13.5), 0, random.randf_range(20.0, 41.0)), CRYSTALS[k % 5], random.randf_range(1.5, 2.4))
	_lamp(Vector3(0, 6.0, 30.0), Color(0.3, 0.8, 1.0), 18.0)
	_lamp(Vector3(0, 6.0, 21.0), Color(0.8, 0.4, 1.0), 12.0)
	_sign("THE LAKE\nthe monster cannot reach you here", Vector3(0, 2.6, 19.5), PI, 0.006)
	_portal(Vector3(0, 0, 40.0), "EXIT TO THE CAVES", "cave_exit", null, Color(1.0, 1.0, 1.0), 1.4)
	for k in MINE_CELLS.size():
		var tint: Color = CRYSTALS[k % 5]
		_portal(_cell_centre(MINE_CELLS[k]), "UP", "cave_hole", k, tint, 1.0)
	_build_monster(room)
	build_root = self

func _build_monster(room: Node3D) -> void:
	var m := Node3D.new()
	room.add_child(m)
	var black := _material(Color(0.05, 0.04, 0.07))
	_ball(0.5, black, Vector3(0, 1.9, 0), m).scale = Vector3(1.0, 2.0, 0.8)
	_ball(0.4, black, Vector3(0, 3.3, 0.1), m).scale = Vector3(1.0, 1.1, 1.2)
	for s in [-1.0, 1.0]:
		var arm := _cone(0.13, 0.05, 2.6, black, Vector3(s * 0.75, 1.7, 0.15), m)
		arm.rotation = Vector3(0.15, 0, s * 0.2)
		for f in 3:
			var claw := _cone(0.03, 0.0, 0.35, _material(Color(0.8, 0.8, 0.7)), Vector3(s * (0.95 + f * 0.04), 0.35, 0.25 + (f - 1) * 0.07), m)
			claw.rotation.z = s * 0.15
		_cone(0.2, 0.1, 1.6, black, Vector3(s * 0.28, 0.8, 0), m)
	monster_eyes = Node3D.new()
	m.add_child(monster_eyes)
	monster_eyes.position = Vector3(0, 3.4, 0.45)
	for s in [-1.0, 1.0]:
		_ball(0.08, _glow(Color(1.0, 0.1, 0.05)), Vector3(s * 0.16, 0, 0), monster_eyes)
	for k in 7:
		_cone(0.025, 0.0, 0.12, _material(Color(0.9, 0.9, 0.85)), Vector3(-0.15 + k * 0.05, 3.12, 0.5), m)
	m.position = _cell_centre(mon_cell)
	monster = m

func _update_monster(delta: float) -> void:
	if monster == null or area != Area.CAVE or player.global_position.y > MINE_Y + 30.0:
		return
	mon_grace -= delta
	mon_wait -= delta
	mon_think -= delta
	if mon_scare > 0.0:
		_scare_tick(delta)
		return
	if mon_stun > 0.0:
		mon_stun -= delta
		return
	var me := monster.position
	var head := mine_root.to_local(camera.global_position)
	var pc := _cell_of(head)
	if mon_think <= 0.0:
		mon_think = 0.3
		var here := _cell_of(me)
		if here.x >= 0:
			mon_cell = here
		var hunting := false
		if pc.x >= 0 and mon_grace <= 0.0:
			var path := _maze_path(mon_cell, pc)
			hunting = not path.is_empty() and path.size() <= 40
			if hunting:
				mon_next = path[1] if path.size() > 1 else pc
		if hunting and not mon_chase:
			_say("Something is hunting you. RUN!")
		mon_chase = hunting
		if not hunting:
			if mon_cell == mon_goal:
				mon_wait = randf_range(1.5, 4.0)
				mon_goal = Vector2i(randi() % MINE_N, randi() % MINE_N)
			var route := _maze_path(mon_cell, mon_goal)
			mon_next = route[1] if route.size() > 1 else mon_cell
	monster_eyes.scale = Vector3.ONE * (1.7 if mon_chase else 1.0)
	var flat_to_me := Vector2(me.x - head.x, me.z - head.z).length()
	if not mon_chase and mon_wait > 0.0:
		return
	var dest := _cell_centre(mon_next)
	if mon_chase and _cell_of(me) == pc:
		dest = Vector3(head.x, 0, head.z)
	var flat := Vector3(dest.x - me.x, 0, dest.z - me.z)
	if flat.length() > 0.05:
		monster.position += flat.normalized() * minf((11.0 if mon_chase else 2.2) * delta, flat.length())
		monster.rotation.y = lerp_angle(monster.rotation.y, atan2(flat.x, flat.z), minf(1.0, 8.0 * delta))
	monster.position = Vector3(clampf(monster.position.x, -16.5, 16.5), 0, clampf(monster.position.z, -16.5, 16.5))
	if mon_chase:
		mon_beat -= delta
		if mon_beat <= 0.0:
			mon_beat = 0.25 + flat_to_me * 0.03
			var strength := clampf(1.0 - flat_to_me / 14.0, 0.1, 0.9)
			_buzz(0, strength, 0.08)
			_buzz(1, strength, 0.08)
		if flat_to_me < 1.6 and absf(head.y - 1.5) < 3.0:
			_monster_catch()

# the jumpscare: the monster's face fills your view for a moment, with a scream
func _monster_catch() -> void:
	if mon_scare > 0.0:
		return
	mon_scare = 1.7
	scare_face = Node3D.new()
	camera.add_child(scare_face)
	scare_face.position = Vector3(0, 0, -0.8)
	var black := _material(Color(0.02, 0.01, 0.03))
	_panel(scare_face, Vector3(0, 0, -0.35), Vector3(3.0, 3.0, 0.01), Color(0.25, 0.0, 0.0)).material_override = _flat(Color(0.25, 0.0, 0.0))
	_ball(0.45, black, Vector3.ZERO, scare_face).scale = Vector3(1.0, 1.25, 0.6)
	for s in [-1.0, 1.0]:
		var eye := _ball(0.07, _glow(Color(1.0, 0.1, 0.05)), Vector3(s * 0.17, 0.2, 0.22), scare_face)
		eye.scale = Vector3(1.4, 0.7, 0.6)
		eye.rotation.z = s * 0.4
	var mouth := _ball(0.22, _material(Color(0.35, 0.0, 0.02)), Vector3(0, -0.2, 0.2), scare_face)
	mouth.scale = Vector3(1.2, 0.9, 0.3)
	for k in 9:
		var x := -0.2 + k * 0.05
		var top := _cone(0.025, 0.0, 0.12, _material(Color(0.95, 0.95, 0.85)), Vector3(x, -0.13, 0.29), scare_face)
		top.rotation.x = PI
		_cone(0.025, 0.0, 0.1, _material(Color(0.95, 0.95, 0.85)), Vector3(x + 0.02, -0.32, 0.29), scare_face)
	scare_voice = AudioStreamPlayer.new()
	scare_voice.stream = sounds["scream"]
	scare_voice.volume_db = 6.0
	add_child(scare_voice)
	scare_voice.finished.connect(scare_voice.queue_free)
	scare_voice.play()
	_buzz(0, 1.0, 1.2)
	_buzz(1, 1.0, 1.2)
	_say("THE MONSTER GOT YOU!")

func _scare_tick(delta: float) -> void:
	mon_scare -= delta
	var spent := 1.7 - mon_scare
	# lunges at you, shaking
	var lunge := 0.35 + minf(spent / 0.25, 1.0) * 0.45
	scare_face.position = Vector3(randf_range(-0.03, 0.03), randf_range(-0.03, 0.03), -1.15 + lunge)
	scare_face.scale = Vector3.ONE * (1.0 + 0.25 * sin(spent * 40.0))
	if mon_scare <= 0.0:
		scare_face.queue_free()
		scare_face = null
		_monster_sent_you_back()

func _monster_sent_you_back() -> void:
	_say("You wake up in the caves.")
	_teleport(CAVE_AT + CAVE_SPAWN)
	mon_stun = 5.0
	mon_chase = false
	mon_cell = Vector2i(3, 3)
	mon_goal = Vector2i(1, 1)
	monster.position = _cell_centre(mon_cell)

# ---------- the school: corridor, PC lab, classroom, art room, cafeteria, library and gym ----------

func _wall_x(z: float, x0: float, x1: float, gaps: Array, c: Color) -> void:
	var cur := x0
	var sorted := gaps.duplicate()
	sorted.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	for g in sorted:
		if g[0] > cur:
			_block(Vector3((cur + g[0]) / 2.0, 2.5, z), Vector3(g[0] - cur, 5.0, 0.4), c, 0.0, "brick")
		_block(Vector3((g[0] + g[1]) / 2.0, 4.4, z), Vector3(g[1] - g[0], 1.2, 0.4), c, 0.0, "brick")
		cur = g[1]
	if x1 > cur:
		_block(Vector3((cur + x1) / 2.0, 2.5, z), Vector3(x1 - cur, 5.0, 0.4), c, 0.0, "brick")

func _wall_z(x: float, z0: float, z1: float, gaps: Array, c: Color) -> void:
	var cur := z0
	var sorted := gaps.duplicate()
	sorted.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	for g in sorted:
		if g[0] > cur:
			_block(Vector3(x, 2.5, (cur + g[0]) / 2.0), Vector3(0.4, 5.0, g[0] - cur), c, 0.0, "brick")
		_block(Vector3(x, 4.4, (g[0] + g[1]) / 2.0), Vector3(0.4, 1.2, g[1] - g[0]), c, 0.0, "brick")
		cur = g[1]
	if z1 > cur:
		_block(Vector3(x, 2.5, (cur + z1) / 2.0), Vector3(0.4, 5.0, z1 - cur), c, 0.0, "brick")

func _chair(at: Vector3, turn: float, c: Color) -> void:
	var node := Node3D.new()
	node.position = at
	node.rotation.y = turn
	build_root.add_child(node)
	_panel(node, Vector3(0, 0.45, 0), Vector3(0.45, 0.06, 0.45), c)
	_panel(node, Vector3(0, 0.75, 0.2), Vector3(0.45, 0.55, 0.05), c)
	_panel(node, Vector3(0, 0.22, 0), Vector3(0.06, 0.44, 0.06), Color(0.2, 0.2, 0.22))

func _school_desk(at: Vector3, turn: float, c: Color) -> void:
	_block(at + Vector3(0, 0.7, 0), Vector3(0.9, 0.06, 0.6), c, turn, "wood")
	for s in [-0.38, 0.38]:
		_panel(build_root, at + Vector3(s, 0.35, 0), Vector3(0.05, 0.7, 0.5), Color(0.3, 0.3, 0.34))

func _wallboard(at: Vector3, width: float, turn: float, words: String, c := Color(0.97, 0.97, 0.95)) -> void:
	var node := Node3D.new()
	node.position = at
	node.rotation.y = turn
	build_root.add_child(node)
	_panel(node, Vector3.ZERO, Vector3(width + 0.3, 2.5, 0.08), Color(0.35, 0.35, 0.38))
	_panel(node, Vector3(0, 0, 0.045), Vector3(width, 2.2, 0.02), c)
	var t := _text(words, Vector3(0, 0, 0.065), node, 0.0045)
	t.modulate = Color(0.1, 0.15, 0.45)

func _build_school() -> void:
	var room := Node3D.new()
	room.position = SCHOOL_AT
	add_child(room)
	build_root = room
	var cream := Color(0.93, 0.9, 0.8)
	var random := RandomNumberGenerator.new()
	random.seed = 11
	lab_pcs.clear()
	_deck(-41.0, 41.0, -27.0, 27.0, [], Color(0.82, 0.8, 0.74), "brick")
	_block(Vector3(0, 5.5, 0), Vector3(83, 1, 55), Color(0.92, 0.92, 0.95), 0.0, "brick")
	# outer walls
	_wall_x(-26.2, -40.4, 40.4, [], cream)
	_wall_x(26.2, -40.4, 40.4, [], cream)
	_wall_z(-40.2, -26.4, 26.4, [], cream)
	_wall_z(40.2, -26.4, 26.4, [], cream)
	# the long corridor and the doors off it
	_wall_x(-3.0, -40.0, 40.0, [[-20.0, -16.5], [-10.0, -6.5], [4.0, 7.5], [28.0, 31.5]], cream)
	_wall_x(3.0, -40.0, 40.0, [[-28.0, -24.5], [-3.0, 0.5], [20.0, 23.5], [30.0, 33.5]], cream)
	_wall_z(-4.0, -26.0, -3.0, [], cream)
	_wall_z(22.0, -26.0, -3.0, [], cream)
	_wall_z(-14.0, 3.0, 26.0, [], cream)
	_wall_z(12.0, 3.0, 26.0, [], cream)
	# ceiling lights
	for x in range(-36, 40, 8):
		_neon(Vector3(x, 4.95, 0), Vector3(2.4, 0.05, 0.5), Color(1.0, 1.0, 0.95))
	for room_x in [-22.0, 9.0, 31.0]:
		for dz in [-20.0, -12.0]:
			_neon(Vector3(room_x, 4.95, dz), Vector3(3.0, 0.05, 0.6), Color(1.0, 1.0, 0.95))
	for room_x in [-27.0, -1.0, 26.0]:
		for dz in [10.0, 19.0]:
			_neon(Vector3(room_x, 4.95, dz), Vector3(3.0, 0.05, 0.6), Color(1.0, 1.0, 0.95))
	# lockers down both sides of the corridor, with a gap at each door
	var north_doors := [[-20.0, -16.5], [-10.0, -6.5], [4.0, 7.5], [28.0, 31.5]]
	var south_doors := [[-28.0, -24.5], [-3.0, 0.5], [20.0, 23.5], [30.0, 33.5]]
	for side in 2:
		var doors: Array = north_doors if side == 0 else south_doors
		var z := -2.65 if side == 0 else 2.65
		var x := -33.0
		var k := 0
		while x < 39.0:
			var clear := true
			for d in doors:
				if x + 2.0 > d[0] - 0.4 and x < d[1] + 0.4:
					clear = false
			if clear:
				_panel(build_root, Vector3(x + 1.0, 1.0, z), Vector3(1.95, 2.0, 0.45), [Color(0.2, 0.4, 0.8), Color(0.8, 0.25, 0.2), Color(0.2, 0.65, 0.45), Color(0.9, 0.7, 0.2)][(k + side) % 4])
				_panel(build_root, Vector3(x + 1.0, 1.0, z + (0.23 if side == 0 else -0.23)), Vector3(0.04, 1.9, 0.02), Color(0.1, 0.1, 0.12))
			x += 2.0
			k += 1
	# the lobby at the west end
	_portal(Vector3(-37.0, 0, 1.8), "UP TO THE STUMP", "gostump", null, Color(1.0, 0.9, 0.5), 1.4)
	_sign("CLAUDE TAG HIGH", Vector3(-39.8, 3.2, 0), PI / 2.0, 0.012)
	_sign("PC LAB", Vector3(-18.3, 4.3, -2.75), 0.0, 0.01)
	_sign("PC LAB", Vector3(-8.3, 4.3, -2.75), 0.0, 0.01)
	_sign("CLASSROOM", Vector3(5.8, 4.3, -2.75), 0.0, 0.008)
	_sign("ART ROOM", Vector3(29.8, 4.3, -2.75), 0.0, 0.008)
	_sign("CAFETERIA", Vector3(-26.3, 4.3, 2.75), PI, 0.008)
	_sign("LIBRARY", Vector3(-1.3, 4.3, 2.75), PI, 0.008)
	_sign("GYM", Vector3(21.8, 4.3, 2.75), PI, 0.01)
	_sign("GYM", Vector3(31.8, 4.3, 2.75), PI, 0.01)
	_wallboard(Vector3(-37.0, 2.3, -2.7), 2.6, 0.0, "WELCOME!\nPC lab: first left\nand second door.\nPoint a hand laser at a\nscreen, squeeze the trigger.", Color(0.95, 0.93, 0.8))
	# a trophy case
	_panel(build_root, Vector3(-39.5, 1.1, -1.2), Vector3(0.5, 2.2, 2.4), Color(0.5, 0.35, 0.2))
	for k in 4:
		_ball(0.14, _glow(Color(1.0, 0.8, 0.2)), Vector3(-39.3, 0.6 + (k % 2) * 0.8, -2.0 + (k / 2) * 1.4), build_root)
	# ---- the PC lab
	_wallboard(Vector3(-22.0, 2.4, -25.8), 9.0, 0.0, "COMPUTER LAB\nWindows 11 desktops. Explorer, Edge, Notepad,\nCalculator, Paint, Settings, Terminal, Minesweeper.\nFiles saved in Documents are shared by every PC.")
	var number := 1
	for row in 4:
		for col in 4:
			_build_lab_pc(Vector3(-34.0 + col * 6.0, 0, -22.0 + row * 4.0), number)
			number += 1
	_build_lab_pc(Vector3(-8.5, 0, -23.0), 17)
	for k in 4:
		_chair(Vector3(-8.5, 0, -22.0), PI, Color(0.2, 0.2, 0.25))
		break
	_block(Vector3(-27.0, 0.45, -5.0), Vector3(14.0, 0.9, 0.5), Color(0.5, 0.35, 0.2), 0.0, "wood")
	_sign("PLEASE LOG OFF WHEN YOU ARE DONE", Vector3(-27.0, 1.2, -5.3), PI, 0.004)
	# ---- the classroom
	_wallboard(Vector3(9.0, 2.3, -25.8), 8.0, 0.0, "MATHS TODAY\n7 x 8 = ?\n9 x 6 = ?\nHomework: page 42")
	for row in 4:
		for col in 5:
			var at := Vector3(-1.0 + col * 4.0 + (4.0 if col > 1 else 0.0) * 0.0, 0, -20.0 + row * 3.8)
			_school_desk(at, 0.0, Color(0.75, 0.6, 0.4))
			_chair(at + Vector3(0, 0, 0.7), PI, Color(0.2, 0.45, 0.8))
	_block(Vector3(9.0, 0.45, -23.0), Vector3(2.4, 0.9, 1.0), Color(0.45, 0.3, 0.18), 0.0, "wood")
	var clock := _ball(0.4, _flat(Color(0.95, 0.95, 0.95)), Vector3(9.0, 4.2, -25.7), build_root)
	clock.scale = Vector3(1, 1, 0.1)
	# ---- the art room
	for k in 5:
		var at2 := Vector3(24.5 + k * 3.2, 0, -22.0)
		_panel(build_root, at2 + Vector3(0, 1.0, 0), Vector3(1.1, 1.4, 0.05), Color(0.95, 0.95, 0.92))
		_panel(build_root, at2 + Vector3(-0.35, 0.5, 0), Vector3(0.05, 1.0, 0.05), Color(0.5, 0.35, 0.2))
		_panel(build_root, at2 + Vector3(0.35, 0.5, 0), Vector3(0.05, 1.0, 0.05), Color(0.5, 0.35, 0.2))
		for s in 5:
			_ball(0.12, _flat(Color.from_hsv(random.randf(), 0.8, 0.95)), at2 + Vector3(random.randf_range(-0.4, 0.4), 0.7 + random.randf_range(0.0, 0.6), 0.04), build_root).scale = Vector3(1, 1, 0.2)
	_block(Vector3(31.0, 0.45, -14.0), Vector3(10.0, 0.9, 1.6), Color(0.85, 0.75, 0.55), 0.0, "wood")
	for k in 8:
		_ball(0.1, _flat(Color.from_hsv(k / 8.0, 0.9, 1.0)), Vector3(27.0 + k * 1.1, 0.98, -14.0 + (k % 2) * 0.3), build_root)
	_sign("ART ROOM\nmake something", Vector3(31.0, 3.4, -25.8), 0.0, 0.01)
	# ---- the cafeteria
	for row in 3:
		_block(Vector3(-27.0, 0.72, 8.0 + row * 5.5), Vector3(9.0, 0.08, 1.3), Color(0.85, 0.82, 0.75), 0.0, "wood")
		_panel(build_root, Vector3(-27.0, 0.36, 8.0 + row * 5.5), Vector3(8.6, 0.7, 0.2), Color(0.35, 0.35, 0.4))
		for s in [-1.0, 1.0]:
			_panel(build_root, Vector3(-27.0, 0.42, 8.0 + row * 5.5 + s * 1.0), Vector3(8.6, 0.06, 0.4), Color(0.7, 0.3, 0.2))
	_block(Vector3(-27.0, 0.55, 24.5), Vector3(14.0, 1.1, 1.4), Color(0.75, 0.75, 0.8), 0.0, "wood")
	for k in 6:
		_ball(0.22, _flat(Color.from_hsv(k / 6.0, 0.6, 0.95)), Vector3(-32.0 + k * 2.0, 1.3, 24.5), build_root)
	_sign("LUNCH MENU\nPizza - Pasta - Salad\nApples - Milk", Vector3(-27.0, 3.0, 25.8), PI, 0.01)
	# ---- the library
	for row in 5:
		_block(Vector3(-8.0 + row * 4.0, 1.1, 12.0), Vector3(0.6, 2.2, 7.0), Color(0.5, 0.33, 0.18), 0.0, "wood")
		for k in 14:
			_panel(build_root, Vector3(-8.0 + row * 4.0 + 0.32, 0.4 + (k % 4) * 0.5, 9.0 + k * 0.45), Vector3(0.04, 0.4, 0.3), Color.from_hsv(random.randf(), 0.6, 0.8))
	_block(Vector3(-1.0, 0.72, 21.5), Vector3(4.0, 0.08, 1.4), Color(0.7, 0.55, 0.35), 0.0, "wood")
	_chair(Vector3(-2.0, 0, 22.5), PI, Color(0.55, 0.25, 0.2))
	_chair(Vector3(0.0, 0, 22.5), PI, Color(0.55, 0.25, 0.2))
	_sign("SHHH - LIBRARY", Vector3(-1.0, 3.4, 25.8), PI, 0.01)
	# ---- the gym: a wooden court, hoops and bleachers
	_panel(build_root, Vector3(26.0, 0.02, 14.0), Vector3(26.0, 0.04, 21.0), Color(0.85, 0.62, 0.3))
	for line in [[Vector3(26.0, 0.05, 14.0), Vector3(0.1, 0.01, 19.0)], [Vector3(26.0, 0.05, 4.6), Vector3(24.0, 0.01, 0.1)], [Vector3(26.0, 0.05, 23.4), Vector3(24.0, 0.01, 0.1)], [Vector3(14.0, 0.05, 14.0), Vector3(0.1, 0.01, 19.0)], [Vector3(38.0, 0.05, 14.0), Vector3(0.1, 0.01, 19.0)]]:
		_panel(build_root, line[0], line[1], Color(0.97, 0.97, 0.95))
	for end in [-1.0, 1.0]:
		var hx: float = 26.0 + end * 11.6
		_trunk(Vector3(hx + end * 0.4, 0, 14.0), 0.08, 3.0, Color(0.3, 0.3, 0.35))
		_panel(build_root, Vector3(hx, 3.1, 14.0), Vector3(0.06, 1.1, 1.8), Color(0.97, 0.97, 0.97))
		var rim := TorusMesh.new()
		rim.inner_radius = 0.22
		rim.outer_radius = 0.26
		_mesh(rim, _glow(Color(1.0, 0.4, 0.1)), Vector3(hx - end * 0.35, 2.9, 14.0), build_root)
		_cone(0.22, 0.12, 0.45, _material(Color(0.95, 0.95, 0.95)), Vector3(hx - end * 0.35, 2.65, 14.0), build_root)
	for step in 4:
		_block(Vector3(26.0, 0.3 + step * 0.6, 25.0 - step * 0.8 - 0.0), Vector3(22.0, 0.6, 1.0 + 0.0), Color(0.55, 0.38, 0.22), 0.0, "wood")
	_sign("GO CLAUDE TAG!", Vector3(26.0, 4.0, 3.3), PI, 0.02)
	_ball(0.12, _material(Color(0.95, 0.5, 0.15)), Vector3(26.0, 0.12, 12.0), build_root)
	_portal(Vector3(-37.0, 0, -1.8), "BACK TO STUMP", "gostump", null, Color(0.7, 1.0, 0.8), 0.0001)
	build_root = self

# one lab desk with a monitor whose screen runs a Windows 11 style desktop
func _build_lab_pc(at: Vector3, number: int) -> void:
	_block(at + Vector3(0, 0.37, 0), Vector3(1.7, 0.74, 0.85), Color(0.78, 0.7, 0.55), 0.0, "wood")
	_panel(build_root, at + Vector3(0, 1.13, 0), Vector3(0.98, 0.58, 0.05), Color(0.08, 0.08, 0.1))
	_panel(build_root, at + Vector3(0, 0.88, -0.02), Vector3(0.08, 0.3, 0.06), Color(0.15, 0.15, 0.18))
	_panel(build_root, at + Vector3(0, 0.75, 0.02), Vector3(0.4, 0.03, 0.25), Color(0.15, 0.15, 0.18))
	_panel(build_root, at + Vector3(-0.1, 0.77, 0.3), Vector3(0.55, 0.03, 0.2), Color(0.85, 0.85, 0.88))
	_panel(build_root, at + Vector3(0.42, 0.77, 0.3), Vector3(0.08, 0.03, 0.12), Color(0.85, 0.85, 0.88))
	_chair(at + Vector3(0, 0, 1.2), PI, Color(0.2, 0.2, 0.25))
	var node := Node3D.new()
	node.position = at
	build_root.add_child(node)
	var viewport := SubViewport.new()
	viewport.size = Vector2i(1280, 720)
	viewport.disable_3d = true
	viewport.render_target_update_mode = SubViewport.UPDATE_ONCE
	node.add_child(viewport)
	var desk = Win11.new()
	desk.setup(lab_fs, "LAB-PC-%02d" % number)
	viewport.add_child(desk)
	var quad := QuadMesh.new()
	quad.size = Vector2(0.9, 0.506)
	var glass := StandardMaterial3D.new()
	glass.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glass.albedo_texture = viewport.get_texture()
	var screen := _mesh(quad, glass, Vector3(0, 1.13, 0.03), node)
	var index := lab_pcs.size()
	desk.chime.connect(func(_kind: String) -> void: _play("startup", node.global_position + Vector3(0, 1.1, 0.3)))
	_button(node, Vector3(0.38, 0.8, 0.5), "", Color(0.2, 0.8, 0.3), "labpower", index, 0.1)
	_text("%02d" % number, Vector3(-0.8, 0.9, 0.44), node, 0.004).modulate = Color(0.3, 0.3, 0.35)
	lab_pcs.append({"node": node, "desk": desk, "vp": viewport, "screen": screen, "auto": true, "gap": 0.0})

# ---------- the lab frame: pointing at the monitors ----------

func _lab_frame(delta: float) -> void:
	if lab_pcs.is_empty():
		return
	var head := camera.global_position
	var built_one := false
	for i in lab_pcs.size():
		var pcs: Dictionary = lab_pcs[i]
		var desk = pcs.desk
		var vp: SubViewport = pcs.vp
		var screen: Node3D = pcs.screen
		var dist := head.distance_to(screen.global_position) if area == Area.SCHOOL else 999.0
		if dist < 9.0 and not desk.built and not built_one:
			desk.build()
			built_one = true
		if desk.built:
			desk.tick(delta)
			if dist < 3.0 and desk.phase == "off" and pcs.auto:
				desk.power_on()
			# only the screens near you are redrawn, the rest keep their last picture
			if dist < 4.0 or pcs.get("pointed", false):
				vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
			elif dist < 10.0:
				pcs.gap = float(pcs.gap) - delta
				if float(pcs.gap) <= 0.0:
					pcs.gap = 0.5
					vp.render_target_update_mode = SubViewport.UPDATE_ONCE
			else:
				vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
		pcs["pointed"] = false
	if area != Area.SCHOOL:
		return
	for i in 2:
		var from := Vector3.ZERO
		var way := Vector3.ZERO
		var pulled := false
		var right := false
		var wheel := 0.0
		if not lab_ray.is_empty():
			from = lab_ray[i].from
			way = lab_ray[i].way
			pulled = lab_ray[i].pulled
			right = lab_ray[i].get("right", false)
		elif hands[i].visible:
			var pointer: Node3D = aims[i] if not hand_mode[i] and aims[i].get_has_tracking_data() else hands[i]
			from = pointer.global_position
			way = -pointer.global_basis.z.normalized()
			pulled = trigger[i] > 0.6
			if controllers[i].get_has_tracking_data():
				right = controllers[i].is_button_pressed("by_button")
				wheel = controllers[i].get_vector2("primary").y * 0.5 if absf(controllers[i].get_vector2("primary").y) > 0.5 else 0.0
		var hit_index := -1
		var hit_px := Vector2.ZERO
		var length := 3.5
		if way != Vector3.ZERO:
			for k in lab_pcs.size():
				var s: Node3D = lab_pcs[k].screen
				if not (lab_pcs[k].desk.built and lab_pcs[k].desk.phase != "off"):
					continue
				var hit := _meet(s, from, way, 0.0)
				if not hit.is_empty() and hit.t < length and absf(hit.at.x) < 0.45 and absf(hit.at.y) < 0.253:
					length = hit.t
					hit_index = k
					hit_px = Vector2((hit.at.x + 0.45) / 0.9 * 1280.0, (0.253 - hit.at.y) / 0.506 * 720.0)
		# one laser per hand; release the screen the hand left
		if lab_aim[i] != hit_index and lab_aim[i] >= 0:
			lab_pcs[lab_aim[i]].desk.leave()
		lab_aim[i] = hit_index
		if hit_index >= 0:
			lab_pcs[hit_index].desk.point(hit_px, pulled, right, wheel)
			lab_pcs[hit_index]["pointed"] = true
			if pulled and not lab_pull[i]:
				_buzz(i, 0.3, 0.03)
			beams[i].visible = true
			dots[i].visible = true
			var up := Vector3.RIGHT if absf(way.dot(Vector3.UP)) > 0.99 else Vector3.UP
			beams[i].global_transform = Transform3D(Basis.looking_at(way, up), from + way * length / 2.0)
			beams[i].scale = Vector3(1, 1, length)
			dots[i].global_position = from + way * length
			lab_beam[i] = true
		elif lab_beam[i]:
			beams[i].visible = false
			dots[i].visible = false
			lab_beam[i] = false
		lab_pull[i] = pulled

func _lab_press(index: int) -> void:
	if index >= 0 and index < lab_pcs.size():
		var pcs: Dictionary = lab_pcs[index]
		pcs.auto = false
		pcs.desk.power_toggle()
		if pcs.desk.phase == "boot":
			pcs.auto = true

# a rising little chime for the PCs starting up
func _chime() -> AudioStreamWAV:
	var rate := 22050
	var notes := [392.0, 523.25, 659.25, 783.99, 1046.5]
	var count := int(rate * 1.6)
	var data := PackedByteArray()
	data.resize(count * 2)
	for i in count:
		var s := float(i) / rate
		var sample := 0.0
		for k in notes.size():
			var start := k * 0.18
			if s >= start:
				var age := s - start
				sample += sin(TAU * notes[k] * age) * exp(-age * 2.6) * 0.28 + sin(TAU * notes[k] * 2.0 * age) * exp(-age * 4.0) * 0.08
		data.encode_s16(i * 2, int(clampf(sample, -1.0, 1.0) * 26000))
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = rate
	wav.data = data
	return wav

# ---------- THE SKY: a developer map of floating islands, updrafts and boost rings ----------

func _island(at: Vector3, radius: float, c: Color, trees := 3) -> void:
	var top := CylinderShape3D.new()
	top.radius = radius
	top.height = 2.0
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius * 0.92
	mesh.height = 2.0
	mesh.radial_segments = 20
	_solid(top, mesh, c, at + Vector3(0, -1.0, 0), 0.0, "grass")
	var rock := _material(Color(0.45, 0.38, 0.32), "rock")
	_cone(radius * 0.12, radius * 0.9, radius * 1.4, rock, at + Vector3(0, -2.0 - radius * 0.7, 0), build_root)
	var random := RandomNumberGenerator.new()
	random.seed = int(at.x * 7.0 + at.y * 13.0 + at.z * 3.0)
	for k in trees:
		var a := random.randf() * TAU
		var r := random.randf_range(0.25, 0.8) * radius
		var base := at + Vector3(cos(a) * r, 0, sin(a) * r)
		_trunk(base, 0.18, 2.0, Color(0.45, 0.3, 0.15))
		_ball(1.1, _material(Color(0.25, 0.6, 0.25)), base + Vector3(0, 2.5, 0), build_root)
		_ball(0.8, _material(Color(0.3, 0.7, 0.3)), base + Vector3(0.4, 3.2, 0.2), build_root)
	for k in int(radius * 1.2):
		var a2 := random.randf() * TAU
		var r2 := random.randf() * radius * 0.9
		_ball(0.1, _glow(Color.from_hsv(random.randf(), 0.6, 1.0)), at + Vector3(cos(a2) * r2, 0.12, sin(a2) * r2), build_root)

func _cloud(at: Vector3, size: float) -> void:
	for k in 4:
		var puff := _ball(size * (0.6 + 0.2 * (k % 2)), _flat(Color(1, 1, 1)), at + Vector3((k - 1.5) * size * 0.7, (k % 2) * size * 0.15, 0), build_root)
		puff.scale = Vector3(1.3, 0.55, 1.0)

func _updraft(at: Vector3, radius: float, bottom: float, top: float) -> void:
	thermals.append([at + Vector3(0, bottom, 0), radius, top - bottom])
	var tube := CylinderMesh.new()
	tube.top_radius = radius
	tube.bottom_radius = radius
	tube.height = top - bottom
	tube.radial_segments = 16
	var ghost := StandardMaterial3D.new()
	ghost.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ghost.albedo_color = Color(1, 1, 1, 0.1)
	ghost.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	ghost.cull_mode = BaseMaterial3D.CULL_DISABLED
	_mesh(tube, ghost, at + Vector3(0, (bottom + top) / 2.0, 0), build_root)
	for k in 6:
		var ribbon := TorusMesh.new()
		ribbon.inner_radius = radius * 0.8
		ribbon.outer_radius = radius * 0.86
		_mesh(ribbon, _glow(Color(0.8, 0.95, 1.0)), at + Vector3(0, bottom + (top - bottom) * (k + 0.5) / 6.0, 0), build_root)

func _boost_ring(at: Vector3, axis: Vector3) -> void:
	var ring := TorusMesh.new()
	ring.inner_radius = 2.1
	ring.outer_radius = 2.5
	var node := _mesh(ring, _glow(Color(1.0, 0.8, 0.2)), at, build_root)
	node.look_at_from_position(at, at + axis, Vector3.UP)
	node.rotate_object_local(Vector3.RIGHT, PI / 2.0)
	sky_rings.append({"at": at + SKYLANDS_AT * 0.0, "axis": axis.normalized()})

func _build_skylands() -> void:
	var room := Node3D.new()
	room.position = SKYLANDS_AT
	add_child(room)
	build_root = room
	thermals.clear()
	sky_rings.clear()
	var grass := Color(0.4, 0.72, 0.3)
	_island(Vector3.ZERO, 15.0, grass, 5)
	_sign("THE SKY\ndeveloper map", Vector3(0, 2.8, -12.0), 0.0, 0.012)
	_sign("Toggle WINGS on the mod menu\nSpread your arms and jump off\nFlap down to climb, lean to turn\nGrip = wings on your back\nGrip + trigger = wings wrap you", Vector3(-7.0, 1.6, 6.0), PI / 2.0 + 0.4, 0.0045)
	_portal(Vector3(8.0, 0, 6.0), "BACK TO STUMP", "gostump", null, Color(1.0, 0.9, 0.5), 1.3)
	_button(room, Vector3(-5.0, 1.0, 9.0), "WINGS", Color(0.3, 0.55, 0.9), "mod", "wings", 0.4)
	# a windsock
	_trunk(Vector3(11.0, 0, -6.0), 0.06, 3.0, Color(0.7, 0.7, 0.75))
	_cone(0.35, 0.12, 1.1, _material(Color(1.0, 0.45, 0.1)), Vector3(11.0, 3.0, -5.4), build_root)
	# the islands, high and low
	var islands := [[Vector3(-45, 8, -30), 7.0], [Vector3(40, 14, -50), 8.0], [Vector3(-70, 25, -90), 9.0], [Vector3(60, 35, -110), 6.0],
		[Vector3(-95, 45, -20), 6.0], [Vector3(100, 20, 10), 7.0], [Vector3(20, -10, 60), 10.0], [Vector3(-40, 5, 70), 5.0], [Vector3(-20, 18, -70), 4.0]]
	for k in islands.size():
		_island(islands[k][0], islands[k][1], grass.lerp(Color(0.6, 0.8, 0.35), (k % 3) / 3.0), 2 + k % 3)
	# stepping stones so nobody is stuck on the first island
	for k in 4:
		_island(Vector3(-17.0 - k * 7.0, 1.0 + k * 1.8, -10.0 - k * 5.0), 2.6, grass, 0)
	# the big high island with a temple and a golden ring
	var peak := Vector3(0, 55, -150)
	_island(peak, 14.0, Color(0.75, 0.82, 0.6), 4)
	for k in 8:
		var a := k * TAU / 8.0
		_trunk(peak + Vector3(cos(a) * 7.0, 0, sin(a) * 7.0), 0.5, 5.0, Color(0.95, 0.93, 0.88))
	_block(peak + Vector3(0, 5.3, 0), Vector3(17.0, 0.6, 17.0), Color(0.95, 0.93, 0.88), 0.0, "rock")
	_portal(peak + Vector3(0, 0, 0), "THE SUMMIT", "goskystart", null, Color(1.0, 0.85, 0.3), 1.5)
	_sign("THE SUMMIT\nglide back down!", peak + Vector3(0, 3.0, 9.0), PI, 0.012)
	# updrafts: stand in one with your wings spread and rise
	_updraft(Vector3(-30, 0, -15), 5.0, -20.0, 45.0)
	_updraft(Vector3(-58, 0, -60), 5.0, -10.0, 60.0)
	_updraft(Vector3(25, 0, -80), 6.0, -10.0, 75.0)
	_updraft(Vector3(0, 0, -115), 6.0, -10.0, 85.0)
	_updraft(Vector3(60, 0, 35), 5.0, -20.0, 40.0)
	# golden boost rings: fly through for speed
	for k in 6:
		_boost_ring(Vector3(10.0 + k * 6.0, 28.0 - k * 3.0, -26.0 - k * 24.0), Vector3(0.1, -0.1, -1.0))
	# the sea of clouds
	var random := RandomNumberGenerator.new()
	random.seed = 4
	for k in 40:
		_cloud(Vector3(random.randf_range(-180, 180), random.randf_range(-60, -35), random.randf_range(-180, 120)), random.randf_range(5.0, 11.0))
	for k in 18:
		_cloud(Vector3(random.randf_range(-170, 170), random.randf_range(20, 90), random.randf_range(-190, 110)), random.randf_range(3.0, 7.0))
	var sun := _ball(30.0, _flat(Color(1.0, 0.97, 0.75)), Vector3(250, 230, -300), build_root)
	sun.scale = Vector3(1, 1, 1)
	build_root = self

# ---------- WINGS: toggle on the mod menu, work in every map ----------
# Each wing has a shoulder, an elbow and a wrist, three bones with feathers on them.
#   spread: the wing follows your hand and bends like a bird's wing when you flap
#   stow  (grip): folded on your back
#   wrap  (grip + trigger): raised behind you like an angel statue, feathers draping round the front

func _build_wings() -> void:
	wings_root = Node3D.new()
	wings_root.visible = false
	add_child(wings_root)
	wing_rigs.clear()
	var bone_colour := Color(0.62, 0.55, 0.45)
	for k in 2:
		var side := -1.0 if k == 0 else 1.0
		var rig := {"side": side, "bones": [], "joints": [], "feathers": [], "cloak": [], "pose": [], "sticks": []}
		for b in WING_BONES:
			var bone := Node3D.new()
			wings_root.add_child(bone)
			rig.bones.append(bone)
			var stick := _mesh(BoxMesh.new(), _material(bone_colour), Vector3(0, 0, -0.5), bone)
			(stick.mesh as BoxMesh).size = Vector3(0.04, 0.03, 1.0)
			rig.sticks.append(stick)
			var knob := _ball(0.04, _material(bone_colour.darkened(0.2)), Vector3.ZERO, wings_root)
			rig.joints.append(knob)
			# feathers: short coverts near the shoulder, longer and longer towards the hand
			var count: int = [3, 4, 4, 5, 5, 6][b]
			var grow: float = float(b) / (WING_BONES - 1)
			for f in count:
				var frac: float = 0.1 + 0.85 * float(f) / maxf(count - 1, 1)
				var length: float = 0.16 + grow * 0.5 + f * 0.015
				# a leaf-shaped feather that starts at the bone and narrows to a rounded tip
				var feather := _mesh(_feather_mesh(length, 0.05 + length * 0.22), StandardMaterial3D.new(), Vector3(0, 0, -frac), bone)
				feather.scale.x = side
				rig.feathers.append({"node": feather, "bone": b, "frac": frac, "length": length, "fan": 0.03 + grow * 0.04 + f * 0.012, "grow": grow})
		# the cloak: long feathers that hang from the shoulder round the front in the wrap pose
		for c in 8:
			var a := 0.15 + c * 0.14
			var blade2 := BoxMesh.new()
			blade2.size = Vector3(0.1, 0.95, 0.015)
			var cloak := _mesh(blade2, StandardMaterial3D.new(), Vector3.ZERO, wings_root)
			cloak.set_meta("angle", a)
			cloak.scale = Vector3(1, 0.01, 1)
			rig.cloak.append(cloak)
		for j in WING_BONES + 1:
			rig.pose.append(Vector3(side * 0.17, 0.05, 0.1))
		wing_rigs.append(rig)
	_wing_paint()

func _feather_mesh(length: float, width: float) -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var half := [0.3, 0.48, 0.5, 0.44, 0.3, 0.12, 0.0]
	for i in 6:
		var x0 := length * i / 6.0
		var x1 := length * (i + 1) / 6.0
		var w0: float = half[i] * width
		var w1: float = half[i + 1] * width
		for p in [Vector3(x0, 0, -w0), Vector3(x1, 0, -w1), Vector3(x1, 0, w1), Vector3(x0, 0, -w0), Vector3(x1, 0, w1), Vector3(x0, 0, w0)]:
			tool.set_normal(Vector3.UP)
			tool.add_vertex(p)
	return tool.commit()

func _wing_colour(grow: float) -> Color:
	var turn := Time.get_ticks_msec() / 6000.0
	var base: Color = WING_BASES[wing_hue][1]
	if wing_hue == 7:
		base = Color.from_hsv(fposmod(turn + grow * 0.35, 1.0), 0.55, 1.0)
	var tip: Color = base.darkened(0.12)
	if wing_tip == 7:
		tip = Color.from_hsv(fposmod(turn + 0.5 + grow * 0.35, 1.0), 0.6, 1.0)
	elif wing_tip != 0:
		tip = WING_TIPS[wing_tip][1]
	return base.lerp(tip, clampf(grow * 1.1 - 0.1, 0.0, 1.0))

func _wing_dye(node: MeshInstance3D, c: Color) -> void:
	var m := node.material_override as StandardMaterial3D
	m.albedo_color = c
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.emission_enabled = true          # a little self-light so both wings read the same from any side
	m.emission = c
	m.emission_energy_multiplier = 0.8 if wing_glow else 0.35

func _wing_paint() -> void:
	for rig in wing_rigs:
		for f in rig.feathers:
			_wing_dye(f.node, _wing_colour(f.grow))
		for c in rig.cloak:
			_wing_dye(c as MeshInstance3D, _wing_colour(0.3))

func _wing_mode_now() -> String:
	if not wings_on:
		return "off"
	if wing_force != "":
		return wing_force
	# grip on either hand stows the wings, a trigger on either hand as well wraps them.
	# Pressing is a bit firmer than letting go, so the pose does not flicker
	var g := 0.0
	var t := 0.0
	for i in 2:
		if hands[i].visible and i != cam_held and i != boss_held:
			g = maxf(g, grips[i])
			t = maxf(t, trigger[i])
	wing_g = g > (0.35 if wing_g else 0.6)
	wing_t = t > (0.35 if wing_t else 0.6)
	if wing_g and wing_t:
		return "wrap"
	return "stow" if wing_g else "spread"

# a smooth curve through the four key joints, cut into WING_BONES pieces
func _wing_curve(key: Array) -> Array:
	var out := []
	for i in WING_BONES + 1:
		var t := float(i) / WING_BONES * 3.0
		var seg := mini(int(t), 2)
		var u := t - seg
		var p0: Vector3 = key[maxi(seg - 1, 0)]
		var p1: Vector3 = key[seg]
		var p2: Vector3 = key[seg + 1]
		var p3: Vector3 = key[mini(seg + 2, 3)]
		out.append(0.5 * (2.0 * p1 + (p2 - p0) * u + (2.0 * p0 - 5.0 * p1 + 4.0 * p2 - p3) * u * u + (3.0 * p1 - p0 - 3.0 * p2 + p3) * u * u * u))
	return out

func _bone_basis(dir: Vector3, trail: Vector3, side: float) -> Basis:
	var z := -dir.normalized()
	var t := trail - z * trail.dot(z)
	if t.length() < 0.01:
		t = Vector3.UP - z * z.y
	var x := t.normalized() * (1.0 if side > 0.0 else -1.0)
	var y := z.cross(x)
	return Basis(x, y, z)

# the shoulder, elbow, wrist and tip of one wing, in the space of wings_root
func _wing_joints(k: int, side: float, bend: float) -> Dictionary:
	var shoulder := Vector3(side * 0.17, 0.05, 0.1)
	var elbow := shoulder
	var wrist := shoulder
	var tip := shoulder
	var trail := Vector3.BACK
	match wing_mode:
		"stow":
			elbow = shoulder + Vector3(side * 0.16, -0.05, 0.32)
			wrist = elbow + Vector3(side * 0.08, -0.38, 0.06)
			tip = wrist + Vector3(-side * 0.04, -0.42, 0.04)
			trail = Vector3(0, -1, 0.2)
		"wrap":
			elbow = shoulder + Vector3(side * 0.3, 0.42, 0.2)
			wrist = shoulder + Vector3(side * 0.52, 0.86, 0.12)
			tip = shoulder + Vector3(side * 0.62, 1.2, -0.02)
			trail = Vector3(-side * 0.2, -1.0, -0.35)
		_:
			var reach := Vector3(side * 1.0, 0.1, 0.25)
			var span := 1.15
			if hands[k].visible:
				var world_dir := hands[k].global_position - (wings_root.global_position + wings_root.global_basis * shoulder)
				reach = wings_root.global_basis.inverse() * world_dir
				span = clampf(reach.length(), 0.5, 1.9)
				reach = reach.normalized()
			else:
				reach = reach.normalized()
			tip = shoulder + reach * span * 1.12
			var arch := Vector3(0, 1.0, 0.35).normalized()
			var lift := span * (0.16 + bend)
			elbow = shoulder + reach * span * 0.36 + arch * lift * 0.9
			wrist = shoulder + reach * span * 0.72 + arch * lift * 0.7
			trail = Vector3(0, -0.15, 1.0)
	return {"pts": [shoulder, elbow, wrist, tip], "trail": trail}

func _wings_frame(delta: float) -> void:
	wing_mode = _wing_mode_now()
	wings_root.visible = wings_on
	if wings_on and (wing_hue == 7 or wing_tip == 7):
		_wing_paint()
	if not wings_on:
		wing_flap = 0.0
		wing_stroke = 0.0
		wing_prev = "off"
		return
	var back := camera.global_basis.z
	back.y = 0.0
	back = back.normalized() if back.length() > 0.01 else Vector3.BACK
	wings_root.global_position = chest.global_position + Vector3(0, 0.1, 0)
	wings_root.global_basis = Basis(Vector3.UP, atan2(back.x, back.z))
	var head := camera.global_position
	var seen := 0
	var drop := 0.0
	var bends := [0.0, 0.0]
	var hand_speed := [0.0, 0.0]
	for i in 2:
		if hands[i].visible:
			seen += 1
			var rel := hands[i].global_position - head
			if wing_last_rel[i] != null:
				var dy: float = rel.y - (wing_last_rel[i] as Vector3).y
				drop += maxf(0.0, -dy)
				hand_speed[i] = maxf(0.0, -dy) / maxf(delta, 0.001)
				# the wing tip trails behind a fast stroke: bent up on the way down, drooping on the way up
				bends[i] = clampf(-dy / maxf(delta, 0.001) * 0.06, -0.25, 0.3)
			wing_last_rel[i] = rel
		else:
			wing_last_rel[i] = null
	wing_stroke = drop / maxf(seen, 1)
	if wing_mode != wing_prev:
		# a soft whump and a pulse when the wings open, fold or wrap
		if wing_prev != "off":
			_play("flap", head)
			_buzz(0, 0.35, 0.1)
			_buzz(1, 0.35, 0.1)
		wing_prev = wing_mode
	if wing_mode == "spread":
		# each wing beat buzzes the hand that made it, harder when the stroke is fast
		for i in 2:
			var hs: float = hand_speed[i]
			if hs > 0.5:
				_buzz(i, clampf(hs * 0.22, 0.1, 1.0), 0.05)
		flap_cool -= delta
		if wing_stroke > 0.0015:
			flap_dist += wing_stroke
		else:
			flap_dist = maxf(0.0, flap_dist - 0.01)
		if flap_dist > 0.2 and flap_cool <= 0.0:
			flap_cool = 0.22
			flap_dist = 0.0
			_play("flap", head)
	wing_flap = lerpf(wing_flap, wing_stroke / maxf(delta, 0.001), 0.5)
	if seen == 2:
		wing_spread = clampf(hands[0].global_position.distance_to(hands[1].global_position) / 1.3, 0.2, 1.0)
		wing_bank = clampf((hands[0].global_position.y - hands[1].global_position.y) / 0.45, -1.0, 1.0)
	else:
		wing_spread = 0.6
		wing_bank = 0.0
	var follow := 1.0 - exp(-(16.0 if wing_mode == "spread" else 7.0) * delta)
	for k in 2:
		var rig: Dictionary = wing_rigs[k]
		var side: float = rig.side
		var made := _wing_joints(k, side, bends[k])
		var goal: Array = _wing_curve(made.pts)
		var pose: Array = rig.pose
		# every joint trails a little behind the one before it, so the wing whips like a real one
		for j in WING_BONES + 1:
			var lag := 1.0 - exp(-(16.0 if wing_mode == "spread" else 7.0) * (1.0 - 0.09 * j) * delta)
			pose[j] = (pose[j] as Vector3).lerp(goal[j], lag)
		for b in WING_BONES:
			var from: Vector3 = pose[b]
			var to: Vector3 = pose[b + 1]
			var bone: Node3D = rig.bones[b]
			var dist := maxf(from.distance_to(to), 0.05)
			bone.transform = Transform3D(_bone_basis(to - from, made.trail, side), from)
			(rig.sticks[b] as MeshInstance3D).scale = Vector3(1, 1, dist)
			(rig.sticks[b] as MeshInstance3D).position = Vector3(0, 0, -dist / 2.0)
			(rig.joints[b] as Node3D).position = from
		for f in rig.feathers:
			var node: Node3D = f.node
			var bone_distance := maxf((pose[f.bone] as Vector3).distance_to(pose[f.bone + 1]), 0.05)
			node.position.z = -bone_distance * f.frac
			var swing: float = f.fan * side * (0.3 + 0.7 * f.grow)
			if wing_mode == "stow":
				swing = side * 0.05
			node.rotation.y = swing
		# the cloak hangs round the front only in the wrap pose
		var want := 1.0 if wing_mode == "wrap" else 0.0
		for c in rig.cloak:
			var a: float = c.get_meta("angle")
			var ring := Vector3(side * cos(a) * 0.3, -0.32, -sin(a) * 0.3 + 0.05)
			c.position = ring
			c.rotation = Vector3(0.0, -side * a * 0.8 + (0.0 if side > 0.0 else PI), 0.0)
			c.rotate_object_local(Vector3.RIGHT, 0.12)
			c.scale.y = lerpf(c.scale.y, maxf(want, 0.01), follow)
	# the boost rings
	if area == Area.SKYLANDS:
		ring_cool -= delta
		if ring_cool <= 0.0:
			for r in sky_rings:
				var offset: Vector3 = head - (SKYLANDS_AT + (r.at as Vector3))
				if offset.length() < 2.6 and absf(offset.dot(r.axis)) < 1.2:
					var heading: Vector3 = -camera.global_basis.z
					player.velocity = heading * maxf(player.velocity.length(), 20.0)
					ring_cool = 1.0
					_play("click", head)
					_buzz(0, 0.8, 0.15)
					_buzz(1, 0.8, 0.15)

# the glide: speed becomes lift, flapping climbs, dives gain speed, hand heights bank, updrafts lift
func _glide(delta: float) -> void:
	var v := player.velocity
	var fwd := -camera.global_basis.z
	var speed := v.length()
	var spread := wing_spread
	var glide_dir := (fwd + Vector3.DOWN * 0.08).normalized()
	if speed > 1.5:
		var steer := 1.0 - exp(-1.6 * spread * minf(speed / 8.0, 1.0) * delta)
		v = v.normalized().slerp(glide_dir, steer) * speed
	var lift := clampf(speed / 9.0, 0.0, 1.0) * spread
	v.y -= GRAVITY * delta * (1.0 - 0.92 * lift)
	if speed > 2.0:
		var heading := v.normalized()
		v += heading * maxf(0.0, -glide_dir.y) * 7.0 * spread * delta
		v -= heading * maxf(0.0, fwd.y) * 6.0 * delta
	if wing_stroke > 0.0015:
		var flat := Vector3(fwd.x, 0.0, fwd.z)
		flat = flat.normalized() if flat.length() > 0.01 else Vector3.ZERO
		var push := minf(wing_stroke, 0.15) * 9.0 * maxf(spread, 0.5)
		v += (Vector3.UP * 0.85 + flat * 0.5) * push
	v = v.rotated(Vector3.UP, -wing_bank * 1.2 * delta * clampf(speed / 6.0, 0.0, 1.0))
	for t in thermals:
		var base: Vector3 = (t[0] as Vector3) + SKYLANDS_AT * 0.0
		var head := camera.global_position - SKYLANDS_AT
		if Vector2(head.x - base.x, head.z - base.z).length() < float(t[1]) and head.y > base.y and head.y < base.y + float(t[2]):
			v.y += 16.0 * delta
			v.y = minf(v.y, 9.0)
	if speed > 12.0:
		var rumble := clampf((speed - 12.0) / 12.0, 0.0, 1.0) * 0.18
		_buzz(0, rumble, 0.05)
		_buzz(1, rumble, 0.05)
	v *= exp(-(0.05 + 0.3 * (1.0 - spread)) * delta)
	v = v.limit_length(24.0)
	v.y = clampf(v.y, -30.0, 14.0)
	player.velocity = v

# ---------- A CAMERA TABLET (like LCK): photos, videos, selfie / first person / third person ----------
# Everyone can use it: CAMERA on the stump travel board, the CAMERA command on the PC, or the mod menu.
# Grab the tablet by a handle with grip, touch the keys with your other paw.
# The tablet films a cat with your colour, your cosmetics, your paws and your wings, never in your own view.
# Videos are MJPEG .avi files and photos .jpg files, saved in the game's recordings folder on the headset.

func _layers(node: Node, bits: int) -> void:
	if node is VisualInstance3D:
		(node as VisualInstance3D).layers = bits
	for c in node.get_children():
		_layers(c, bits)

func _cam_text(words: String, pos: Vector3, parent: Node, size: float) -> Label3D:
	# drawn large and shrunk, so the small writing stays sharp
	var label := _text(words, pos, parent, size / 3.0)
	label.font_size = 96
	label.outline_size = 12
	label.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	return label

func _cam_key(pos: Vector3, w: float, h: float, words: String, c: Color, action: String, value: Variant) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = Vector3(w, h, 0.02)
	var paint := StandardMaterial3D.new()      # its own material: the colour changes with the state
	paint.albedo_color = c
	var node := _mesh(mesh, paint, pos, cam_node)
	if words != "":
		_cam_text(words, Vector3(0, 0, 0.012), node, 0.0011)
	buttons.append({"node": node, "half": mesh.size / 2.0, "action": action, "value": value, "down": [false, false]})
	return node

func _build_camera() -> void:
	cam_view = SubViewport.new()
	cam_view.size = Vector2i(512, 288)
	cam_view.msaa_3d = Viewport.MSAA_DISABLED
	cam_view.positional_shadow_atlas_size = 0
	cam_view.screen_space_aa = Viewport.SCREEN_SPACE_AA_DISABLED
	cam_view.use_debanding = false
	cam_view.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(cam_view)
	cam_eye = Camera3D.new()
	cam_eye.fov = float(cam_fov)
	cam_eye.cull_mask = 3
	cam_view.add_child(cam_eye)
	cam_node = Node3D.new()
	cam_node.visible = false
	add_child(cam_node)
	var dark := _material(Color(0.07, 0.07, 0.08))
	var frame := BoxMesh.new()
	frame.size = Vector3(0.64, 0.36, 0.03)
	_mesh(frame, dark, Vector3.ZERO, cam_node)
	for side in [-1.0, 1.0]:
		var handle := BoxMesh.new()
		handle.size = Vector3(0.05, 0.22, 0.06)
		_mesh(handle, dark, Vector3(side * 0.345, 0.0, 0.0), cam_node)
	var quad := QuadMesh.new()
	quad.size = Vector2(0.32, 0.18)
	var glass := StandardMaterial3D.new()
	glass.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glass.albedo_texture = cam_view.get_texture()
	_mesh(quad, glass, Vector3(-0.115, 0.0, 0.0155), cam_node)
	for m in 3:
		cam_tabs.append(_cam_key(Vector3(-0.22 + m * 0.11, 0.125, 0.015), 0.105, 0.05, CAM_MODES[m], Color(0.2, 0.2, 0.23), "camview", m))
	_cam_text("FOV", Vector3(0.19, 0.148, 0.0155), cam_node, 0.0011)
	_cam_key(Vector3(0.12, 0.105, 0.015), 0.05, 0.04, "-", Color(0.2, 0.2, 0.23), "camfov", -5)
	_cam_key(Vector3(0.26, 0.105, 0.015), 0.05, 0.04, "+", Color(0.2, 0.2, 0.23), "camfov", 5)
	cam_fov_label = _cam_text("80", Vector3(0.19, 0.105, 0.0155), cam_node, 0.0013)
	_cam_text("SMOOTHING", Vector3(0.19, 0.06, 0.0155), cam_node, 0.0011)
	_cam_key(Vector3(0.12, 0.02, 0.015), 0.05, 0.04, "-", Color(0.2, 0.2, 0.23), "camsmooth", -1)
	_cam_key(Vector3(0.26, 0.02, 0.015), 0.05, 0.04, "+", Color(0.2, 0.2, 0.23), "camsmooth", 1)
	cam_smooth_label = _cam_text("4", Vector3(0.19, 0.02, 0.0155), cam_node, 0.0013)
	_cam_key(Vector3(0.19, -0.045, 0.015), 0.2, 0.045, "FLIP", Color(0.2, 0.2, 0.23), "camflip", null)
	_cam_key(Vector3(-0.235, -0.135, 0.015), 0.11, 0.05, "PHOTO", Color(0.15, 0.4, 0.5), "camphoto", null)
	cam_rec_key = _cam_key(Vector3(0.19, -0.135, 0.015), 0.2, 0.05, "RECORD", Color(0.7, 0.1, 0.1), "camrec", null)
	cam_status = _cam_text("", Vector3(-0.07, -0.135, 0.0155), cam_node, 0.0011)
	_layers(cam_node, 4)
	# the cat the camera sees: the real cat model, your colour, cosmetics and paws
	cam_avatar = _critter(skin)
	cam_avatar.visible = false
	add_child(cam_avatar)
	cam_avatar.get_node("PawL").top_level = true
	cam_avatar.get_node("PawR").top_level = true
	_layers(cam_avatar, 2)

func _toggle_camera() -> void:
	if cam_on and cam_rec:
		_cam_stop()
	cam_on = not cam_on
	cam_node.visible = cam_on
	cam_avatar.visible = cam_on
	cam_view.render_target_update_mode = SubViewport.UPDATE_ONCE if cam_on else SubViewport.UPDATE_DISABLED
	cam_held = -1
	camera.cull_mask = (0xFFFFF & ~2) if cam_on else 0xFFFFF
	if cam_on:
		_camera_bring()
		cam_eye.global_transform = Transform3D(Basis.IDENTITY, camera.global_position)

# the tablet floats in front of you, screen towards you
func _camera_bring() -> void:
	var ahead := -camera.global_basis.z
	ahead.y = 0.0
	ahead = ahead.normalized() if ahead.length() > 0.01 else Vector3.FORWARD
	cam_node.global_transform = Transform3D(Basis(Vector3.UP, atan2(-ahead.x, -ahead.z)), camera.global_position + ahead * 0.7 + Vector3(0, -0.25, 0))

# ---- recording: an MJPEG .avi, written frame by frame ----

func _cam_dir() -> String:
	DirAccess.make_dir_recursive_absolute("user://recordings")
	return "user://recordings"

func _cam_stamp() -> String:
	return Time.get_datetime_string_from_system().replace(":", "-").replace("T", "_")

func _cc(file: FileAccess, code: String) -> void:
	file.store_buffer(code.to_ascii_buffer())

func _avi_header(f: FileAccess, w: int, h: int) -> void:
	_cc(f, "RIFF")
	f.store_32(0)
	_cc(f, "AVI ")
	_cc(f, "LIST")
	f.store_32(192)
	_cc(f, "hdrl")
	_cc(f, "avih")
	f.store_32(56)
	for v in [66667, 0, 0, 0x10, 0, 0, 1, 0, w, h, 0, 0, 0, 0]:
		f.store_32(v)
	_cc(f, "LIST")
	f.store_32(116)
	_cc(f, "strl")
	_cc(f, "strh")
	f.store_32(56)
	_cc(f, "vids")
	_cc(f, "MJPG")
	f.store_32(0)
	f.store_16(0)
	f.store_16(0)
	f.store_32(0)
	f.store_32(1000)
	f.store_32(15000)
	f.store_32(0)
	f.store_32(0)
	f.store_32(0)
	f.store_32(0xFFFFFFFF)
	f.store_32(0)
	f.store_16(0)
	f.store_16(0)
	f.store_16(w)
	f.store_16(h)
	_cc(f, "strf")
	f.store_32(40)
	f.store_32(40)
	f.store_32(w)
	f.store_32(h)
	f.store_16(1)
	f.store_16(24)
	_cc(f, "MJPG")
	f.store_32(w * h * 3)
	for v in 4:
		f.store_32(0)
	_cc(f, "LIST")
	f.store_32(4)
	_cc(f, "movi")

func _avi_frame(jpeg: PackedByteArray) -> void:
	_cc(cam_file, "00dc")
	cam_file.store_32(jpeg.size())
	cam_file.store_buffer(jpeg)
	if jpeg.size() % 2 == 1:
		cam_file.store_8(0)
	cam_sizes.append(jpeg.size())

func _avi_finish(fps: float) -> void:
	var f := cam_file
	var movi_end := f.get_position()
	_cc(f, "idx1")
	f.store_32(cam_sizes.size() * 16)
	var offset := 4
	var biggest := 0
	for k in cam_sizes.size():
		var n: int = cam_sizes[k]
		_cc(f, "00dc")
		f.store_32(0x10)
		f.store_32(offset)
		f.store_32(n)
		offset += 8 + n + (n % 2)
		biggest = maxi(biggest, n)
	var total := f.get_position()
	f.seek(4)
	f.store_32(total - 8)
	f.seek(32)
	f.store_32(int(1000000.0 / fps))
	f.seek(48)
	f.store_32(cam_sizes.size())
	f.seek(60)
	f.store_32(biggest)
	f.seek(132)
	f.store_32(int(fps * 1000.0))
	f.seek(140)
	f.store_32(cam_sizes.size())
	f.seek(144)
	f.store_32(biggest)
	f.seek(216)
	f.store_32(movi_end - 220)
	f.close()

func _cam_start() -> bool:
	cam_path = "%s/ClaudeTag_%s.avi" % [_cam_dir(), _cam_stamp()]
	cam_file = FileAccess.open(cam_path, FileAccess.WRITE_READ)
	if cam_file == null:
		cam_note = "CAN'T SAVE VIDEOS HERE"
		cam_note_time = 4.0
		return false
	_avi_header(cam_file, cam_view.size.x, cam_view.size.y)
	cam_sizes.clear()
	cam_clock = 0.0
	cam_started = Time.get_ticks_msec()
	cam_rec = true
	return true

func _cam_stop() -> void:
	if not cam_rec:
		return
	cam_rec = false
	var seconds := maxf((Time.get_ticks_msec() - cam_started) / 1000.0, 0.1)
	_avi_finish(clampf(cam_sizes.size() / seconds, 1.0, 30.0))
	cam_note = "SAVED %s" % cam_path.get_file()
	cam_note_time = 6.0

func _cam_record_toggle() -> void:
	if cam_rec:
		_cam_stop()
	else:
		_cam_start()
	_play("click", cam_node.global_position)

func _cam_grab() -> Image:
	var image := cam_view.get_texture().get_image()
	if image == null or image.is_empty():
		return null
	image.convert(Image.FORMAT_RGB8)
	return image

func _cam_photo() -> void:
	var image := _cam_grab()
	if image == null:
		cam_note = "NO PICTURE YET"
	else:
		var path := "%s/ClaudeTag_%s.jpg" % [_cam_dir(), _cam_stamp()]
		image.save_jpg(path, 0.9)
		cam_note = "SAVED %s" % path.get_file()
		_play("click", cam_node.global_position)
	cam_note_time = 4.0

func _camera_frame(delta: float) -> void:
	if not cam_on:
		return
	var head := camera.global_position
	var ahead := -camera.global_basis.z
	ahead.y = 0.0
	ahead = ahead.normalized() if ahead.length() > 0.01 else Vector3.FORWARD
	cam_yaw = lerp_angle(cam_yaw, atan2(-ahead.x, -ahead.z), 1.0 - exp(-2.5 * delta))
	var flat := Vector3(-sin(cam_yaw), 0.0, -cos(cam_yaw))
	# pick the tablet up by a handle with grip; let go and it hangs in the air
	for i in 2:
		if not hands[i].visible:
			if cam_held == i:
				cam_held = -1
			continue
		if cam_held == -1 and grips[i] > 0.6 and hands[i].global_position.distance_to(cam_node.global_position) < 0.5:
			cam_held = i
			# it stays exactly where it is in your paw: no jump when you pick it up
			var grabbing := Transform3D(hands[i].global_basis.orthonormalized(), hands[i].global_position)
			cam_off = grabbing.affine_inverse() * cam_node.global_transform
			_buzz(i, 0.4, 0.06)
		elif cam_held == i and grips[i] < 0.4:
			cam_held = -1
	if cam_held >= 0:
		var hand := hands[cam_held]
		cam_node.global_transform = Transform3D(hand.global_basis.orthonormalized(), hand.global_position) * cam_off
	# it stays where you put it, even when you walk off; take it out again to bring it back to you
	# where the lens is
	var sgn := -1.0 if cam_flip else 1.0
	var goal := cam_eye.global_transform
	match cam_mode:
		0:
			goal = Transform3D(Basis.IDENTITY, head + flat * 1.7 * sgn + Vector3(0, 0.15, 0)).looking_at(head, Vector3.UP)
		1:
			goal = camera.global_transform
			if cam_flip:
				goal.basis = goal.basis * Basis(Vector3.UP, PI)
		2:
			goal = Transform3D(Basis.IDENTITY, head - flat * 2.2 * sgn + Vector3(0, 0.55, 0)).looking_at(head + flat * 2.0 * sgn, Vector3.UP)
	cam_eye.fov = float(cam_fov)
	cam_gap -= delta
	if cam_gap <= 0.0 and (cam_rec or camera.is_position_in_frustum(cam_node.global_position)):
		cam_gap = 1.0 / 24.0      # 24 pictures a second is plenty for the little screen
		cam_view.render_target_update_mode = SubViewport.UPDATE_ONCE
	var k := 1.0 - exp(-60.0 * pow(0.7, cam_smooth) * delta)
	var cur := cam_eye.global_transform
	var turned := Quaternion(cur.basis.orthonormalized()).slerp(Quaternion(goal.basis.orthonormalized()), k)
	cam_eye.global_transform = Transform3D(Basis(turned), cur.origin.lerp(goal.origin, k))
	# the cat in front of the lens
	var root := cam_avatar
	root.visible = not (horror_dead > 0.0 and gore_on)
	root.position = Vector3(head.x, head.y - 0.74, head.z)
	root.rotation.y = atan2(ahead.x, ahead.z)
	for c in root.get_children():
		c.visible = cam_mode != 1 or c.name == "PawL" or c.name == "PawR" or c.name == "Gear"
	for k2 in 2:
		var paw: Node3D = root.get_node("PawL" if k2 == 0 else "PawR")
		if hands[k2].visible:
			paw.global_position = hands[k2].global_position
			paw.global_basis = hands[k2].global_basis
			_curl(paw, trigger[k2], grips[k2])      # the same curled fingers you see on your own paws
		else:
			_curl(paw, 0.0, 0.0)
			paw.global_position = root.global_position + root.global_basis * Vector3(0.3 if k2 == 0 else -0.3, 0.24, 0.1)
			paw.global_basis = root.global_basis * Basis(Vector3.UP, PI)
	var key := str(worn)
	if key != cam_worn_key:
		cam_worn_key = key
		_dress(root, worn)
		_layers(root, 2)
	# recording: about 15 pictures a second
	if cam_rec:
		cam_clock += delta
		if cam_clock >= 1.0 / 15.0:
			cam_clock = fmod(cam_clock, 1.0 / 15.0)
			var image := _cam_grab()
			if image != null:
				_avi_frame(image.save_jpg_to_buffer(0.75))
		if Time.get_ticks_msec() - cam_started > 300000:
			_cam_stop()       # five minutes is enough for one file
	# the tablet's screen
	if cam_shown != cam_mode:
		cam_shown = cam_mode
		for m in cam_tabs.size():
			((cam_tabs[m] as MeshInstance3D).material_override as StandardMaterial3D).albedo_color = Color(0.3, 0.5, 0.9) if m == cam_mode else Color(0.2, 0.2, 0.23)
	if str(cam_fov) != cam_fov_label.text:
		cam_fov_label.text = str(cam_fov)
	if str(cam_smooth) != cam_smooth_label.text:
		cam_smooth_label.text = str(cam_smooth)
	if cam_shown_rec != cam_rec:
		cam_shown_rec = cam_rec
		((cam_rec_key.material_override) as StandardMaterial3D).albedo_color = Color(1.0, 0.15, 0.15) if cam_rec else Color(0.7, 0.1, 0.1)
		(cam_rec_key.get_child(0) as Label3D).text = "STOP" if cam_rec else "RECORD"
	cam_note_time -= delta
	var words := cam_note if cam_note_time > 0.0 else ""
	if cam_rec:
		var seconds := int((Time.get_ticks_msec() - cam_started) / 1000)
		words = "REC %d:%02d" % [seconds / 60, seconds % 60]
	if cam_status.text != words:
		cam_status.text = words

# ---------- free food and goodies in the mall ----------

const EDIBLE := ["APPLE", "PIZZA", "BURGER", "CAKE", "DONUT", "CHEESE", "COFFEE", "FRIES", "SODA", "POPCORN", "ICE CREAM", "BREAD", "CANDY"]
const MENUS := {
	"CAFE": ["COFFEE", "DONUT", "CAKE", "COFFEE"], "PIZZA": ["PIZZA", "PIZZA", "PIZZA", "PIZZA"],
	"BAKERY": ["BREAD", "DONUT", "CAKE", "BREAD"], "FOOD COURT": ["BURGER", "FRIES", "SODA", "APPLE"],
	"ARCADE": ["BALL", "TEDDY", "CONTROLLER", "BALL"], "ICE CREAM": ["ICE CREAM", "ICE CREAM", "ICE CREAM", "CANDY"],
	"CINEMA": ["POPCORN", "SODA", "POPCORN", "CANDY"],
	"SHOES": ["SHOE", "SHOE", "SHOE"], "MUSIC": ["VINYL", "VINYL", "VINYL"], "TOYS": ["TEDDY", "BLOCK", "BALL"],
	"SPORTS": ["BALL", "BALL", "BALL"], "BOOKS": ["BOOK", "BOOK", "BOOK"], "GAMES": ["CONTROLLER", "CONTROLLER", "CONTROLLER"],
	"PETS": ["FISH", "TEDDY", "FISH"], "CANDY": ["CANDY", "CANDY", "CANDY"],
}

func _prop_model(kind: String) -> Node3D:
	var root := Node3D.new()
	match kind:
		"COFFEE":
			_cone(0.045, 0.035, 0.1, _material(Color(0.95, 0.95, 0.92)), Vector3.ZERO, root)
			_cone(0.04, 0.04, 0.015, _material(Color(0.25, 0.14, 0.08)), Vector3(0, 0.05, 0), root)
		"FRIES":
			_panel(root, Vector3.ZERO, Vector3(0.08, 0.09, 0.04), Color(0.85, 0.15, 0.15))
			for k in 5:
				_panel(root, Vector3(-0.03 + k * 0.015, 0.065, 0), Vector3(0.01, 0.07, 0.01), Color(1.0, 0.8, 0.25))
		"SODA":
			_cone(0.035, 0.04, 0.13, _material(Color(0.8, 0.1, 0.1)), Vector3.ZERO, root)
			_cone(0.037, 0.042, 0.04, _material(Color(0.95, 0.95, 0.95)), Vector3.ZERO, root)
			_panel(root, Vector3(0.01, 0.1, 0), Vector3(0.008, 0.08, 0.008), Color(1.0, 1.0, 1.0))
		"POPCORN":
			_cone(0.045, 0.06, 0.1, _material(Color(0.85, 0.15, 0.15)), Vector3.ZERO, root)
			for k in 7:
				_ball(0.024, _material(Color(1.0, 0.96, 0.8)), Vector3(sin(k * 2.0) * 0.04, 0.06 + (k % 2) * 0.015, cos(k * 2.0) * 0.04), root)
		"ICE CREAM":
			_cone(0.035, 0.0, 0.1, _material(Color(0.9, 0.65, 0.3)), Vector3(0, -0.06, 0), root)
			_ball(0.05, _material(Color(0.98, 0.7, 0.8)), Vector3(0, 0.02, 0), root)
		"BREAD":
			_ball(0.07, _material(Color(0.8, 0.55, 0.25)), Vector3.ZERO, root).scale = Vector3(1.7, 0.8, 0.9)
		"CANDY":
			_ball(0.04, _material(Color(0.95, 0.3, 0.55)), Vector3.ZERO, root)
			for s in [-1.0, 1.0]:
				_panel(root, Vector3(s * 0.06, 0, 0), Vector3(0.04, 0.05, 0.005), Color(0.95, 0.9, 0.95))
		"BALL":
			_ball(0.1, _material(Color(0.95, 0.5, 0.15)), Vector3.ZERO, root)
			_panel(root, Vector3.ZERO, Vector3(0.2, 0.01, 0.01), Color(0.1, 0.1, 0.1))
		"TEDDY":
			_ball(0.08, _material(Color(0.6, 0.4, 0.25)), Vector3.ZERO, root)
			_ball(0.06, _material(Color(0.6, 0.4, 0.25)), Vector3(0, 0.1, 0), root)
			for s in [-1.0, 1.0]:
				_ball(0.022, _material(Color(0.6, 0.4, 0.25)), Vector3(s * 0.05, 0.15, 0), root)
		"CONTROLLER":
			_panel(root, Vector3.ZERO, Vector3(0.16, 0.04, 0.09), Color(0.2, 0.2, 0.25))
			for s in [-1.0, 1.0]:
				_ball(0.04, _material(Color(0.2, 0.2, 0.25)), Vector3(s * 0.08, -0.02, 0.01), root)
				_ball(0.012, _material(Color(0.9, 0.3, 0.3) if s < 0 else Color(0.3, 0.8, 0.4)), Vector3(s * 0.05, 0.025, 0), root)
		"SHOE":
			_panel(root, Vector3.ZERO, Vector3(0.18, 0.03, 0.07), Color(0.95, 0.95, 0.95))
			_panel(root, Vector3(-0.04, 0.04, 0), Vector3(0.1, 0.06, 0.07), Color(0.85, 0.2, 0.2))
		"VINYL":
			_cone(0.1, 0.1, 0.012, _material(Color(0.05, 0.05, 0.07)), Vector3.ZERO, root)
			_cone(0.03, 0.03, 0.014, _material(Color(0.85, 0.2, 0.2)), Vector3.ZERO, root)
		"BOOK":
			_panel(root, Vector3.ZERO, Vector3(0.14, 0.04, 0.1), Color(0.2, 0.35, 0.8))
			_panel(root, Vector3(0.005, 0, 0.003), Vector3(0.13, 0.03, 0.1), Color(0.97, 0.95, 0.88))
		"BLOCK":
			_panel(root, Vector3.ZERO, Vector3(0.1, 0.1, 0.1), Color(0.95, 0.75, 0.2))
		"FISH":
			_ball(0.06, _material(Color(0.95, 0.5, 0.15)), Vector3.ZERO, root).scale = Vector3(1.5, 0.9, 0.5)
			_cone(0.0, 0.05, 0.05, _material(Color(0.95, 0.5, 0.15)), Vector3(-0.1, 0, 0), root)
		_:
			return _food_model(kind)
	return root

# put a free item down at a spot in the mall
func _stock(kind: String, at: Vector3) -> void:
	var node := _prop_model(kind)
	node.position = at
	build_root.add_child(node)
	mall_items.append({"node": node, "name": kind, "home": at, "held": -1, "speed": Vector3.ZERO, "rest": 0.0, "free": false, "last": at, "edible": kind in EDIBLE})

func _update_mall(delta: float) -> void:
	if area != Area.CITY or mall_items.is_empty():
		return
	var space := get_world_3d().direct_space_state
	var mouth := camera.global_position + camera.global_basis.y * -0.12 + camera.global_basis.z * -0.1
	for f in mall_items:
		var node: Node3D = f.node
		var home: Vector3 = (node.get_parent() as Node3D).to_global(f.home)
		if f.held < 0 and not f.free and node.global_position.distance_to(player.global_position) > 20.0:
			continue
		if f.held >= 0:
			var hand: Node3D = hands[f.held]
			if grips[f.held] < 0.4 or not hand.visible:
				f.speed = ((hand.global_position - f.last) / maxf(delta, 0.001)).limit_length(5.0)
				f.held = -1
				f.free = true
				f.rest = 0.0
			else:
				f.last = node.global_position
				node.global_position = hand.global_position
				if f.edible and node.global_position.distance_to(mouth) < 0.22:
					foods_eaten += 1
					_play("munch", mouth)
					_buzz(0, 0.6, 0.1)
					_buzz(1, 0.6, 0.1)
					food_note = 2.5
					food_text = "YUM! %s" % f.name
					hud.text = food_text
					f.held = -1
					f.free = false
					node.global_position = home
				continue
		elif f.free:
			var here := node.global_position
			f.speed.y -= GRAVITY * delta
			var to: Vector3 = here + f.speed * delta
			var hit := _ray(space, here + Vector3.UP * 0.1, to + Vector3.DOWN * 0.06)
			if hit.is_empty():
				node.global_position = to
				f.rest = 0.0
			else:
				node.global_position = hit.position + Vector3.UP * 0.06
				f.speed = Vector3.ZERO
				f.rest += delta
			if f.rest > 8.0 or node.global_position.y < HIGH - 3.0:
				f.free = false
				node.global_position = home
		for i in 2:
			if hands[i].visible and grips[i] > 0.6 and f.held < 0 and not mall_items.any(func(o): return o.held == i) \
					and hands[i].global_position.distance_to(node.global_position) < 0.22:
				f.held = i
				f.free = false
				_buzz(i, 0.4, 0.05)
	if food_note > 0.0:
		food_note -= delta
		if food_note > 0.0 and hud.text == "":
			hud.text = food_text

# ---------- the player list, with voice chat mute and report ----------

func _build_roster(at: Vector3) -> void:
	var board := Node3D.new()
	board.position = at
	build_root.add_child(board)
	_panel(board, Vector3(0, 1.8, -0.05), Vector3(2.1, 2.3, 0.06), Color(0.1, 0.1, 0.16))
	_panel(board, Vector3(0, 0.45, -0.07), Vector3(0.1, 0.9, 0.08), Color(0.3, 0.2, 0.12))
	_text("PLAYERS", Vector3(-0.55, 2.82, 0.0), board, 0.005)
	_button(board, Vector3(0.55, 2.82, 0.0), "MIC ON", Color(0.15, 0.5, 0.25), "mic", null, 0.5)
	roster_mic = buttons.back().node.get_child(0)
	for k in 10:
		var y := 2.55 - k * 0.17
		var swatch := _rect(0, 0, 0.12, 0.12, 0.0, Color.WHITE, board)
		swatch.position = Vector3(-0.92, y, 0.02)
		var who := _text("", Vector3(-0.82, y, 0.02), board, 0.0026)
		who.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		_button(board, Vector3(0.5, y, 0.0), "MUTE", Color(0.25, 0.3, 0.5), "rmute", k, 0.36)
		var mute: Node3D = buttons.back().node
		var report: Node3D
		_button(board, Vector3(0.88, y, 0.0), "REPORT", Color(0.55, 0.15, 0.15), "rreport", k, 0.36)
		report = buttons.back().node
		_button(board, Vector3(0.16, y, 0.0), "GIFT", Color(0.8, 0.6, 0.1), "rgift", k, 0.3)
		roster_rows.append({"swatch": swatch, "name": who, "mute": mute, "report": report, "gift": buttons.back().node})
	_roster()

func _remote_colour(id: int) -> Color:
	var code := str(remotes[id].data.get("colour", "853"))
	if code.length() == 3 and code.is_valid_int():
		return Color(int(code[0]) / 9.0, int(code[1]) / 9.0, int(code[2]) / 9.0)
	return Color.WHITE

func _roster() -> void:
	if roster_rows.is_empty():
		return
	roster_ids = remotes.keys()
	roster_ids.sort()
	roster_ids = roster_ids.slice(0, 9)
	for k in roster_rows.size():
		var row: Dictionary = roster_rows[k]
		var shown := k <= roster_ids.size()
		row.swatch.visible = shown
		row.name.visible = shown
		row.mute.visible = shown and k > 0
		row.report.visible = shown and k > 0
		row.gift.visible = shown and k > 0 and developer
		if not shown:
			continue
		if k == 0:
			row.swatch.material_override = _flat(_my_colour())
			_put(row.name, player_name + " (YOU)")
			continue
		var id: int = roster_ids[k - 1]
		row.swatch.material_override = _flat(_remote_colour(id))
		_put(row.name, str(remotes[id].data.get("name", "PLAYER")).left(12))
		row.name.modulate = Color(0.5, 1.0, 0.5) if speaking.has(id) else Color.WHITE
		_put(row.mute.get_child(0), "MUTED" if muted_ids.has(id) else "MUTE")
		_put(row.report.get_child(0), "SENT" if reported_ids.has(id) else "REPORT")
	_put(roster_mic, "MIC ON" if voice_on else "MIC OFF")

func _mute_id(id: int) -> void:
	if not remotes.has(id):
		return
	if muted_ids.has(id):
		muted_ids.erase(id)
	else:
		muted_ids[id] = true
	_roster()

func _report_id(id: int) -> void:
	if not remotes.has(id) or reported_ids.has(id):
		return
	reported_ids[id] = true
	if online:
		net.send({"t": "report", "id": id})
	_say("Reported %s." % str(remotes[id].data.get("name", "PLAYER")))
	_roster()

func _gift_id(id: int) -> void:
	if not developer or not online or not remotes.has(id):
		return
	net.send({"t": "gift", "id": id, "n": 100})
	_say("Gifted 100 coins to %s." % str(remotes[id].data.get("name", "PLAYER")))

func _find_remote(words: String) -> int:
	for id in remotes:
		if str(remotes[id].data.get("name", "")).to_lower() == words.to_lower():
			return id
	return 0

func _board(delta: float) -> void:
	if roster_rows.is_empty() or area != Area.FOREST:
		return
	if camera.global_position.distance_to(GAZEBO_AT) > 30.0:
		return
	board_clock -= delta
	if board_clock <= 0.0:
		board_clock = 0.4
		_roster()

# ---------- voice chat ----------

func _setup_mic() -> void:
	if DisplayServer.get_name() == "headless" or not ProjectSettings.get_setting("audio/driver/enable_input", false):
		return
	var bus := AudioServer.bus_count
	AudioServer.add_bus(bus)
	AudioServer.set_bus_name(bus, "Mic")
	mic_capture = AudioEffectCapture.new()
	mic_capture.buffer_length = 0.4
	AudioServer.add_bus_effect(bus, mic_capture)
	AudioServer.set_bus_mute(bus, true)         # we only want to send it, not hear ourselves
	mic_player = AudioStreamPlayer.new()
	mic_player.stream = AudioStreamMicrophone.new()
	mic_player.bus = "Mic"
	add_child(mic_player)
	if OS.get_name() == "Android":
		OS.request_permission("RECORD_AUDIO")
	mic_player.play()

func _voice(delta: float) -> void:
	for id in speaking.keys():
		speaking[id] -= delta
		if speaking[id] <= 0.0:
			speaking.erase(id)
	for id in remotes:
		var tag: Label3D = remotes[id].root.get_node("Tag")
		tag.modulate = Color(0.5, 1.0, 0.5) if speaking.has(id) else Color.WHITE
	if not online or not voice_on:
		return
	if mic_capture == null:
		_setup_mic()
		return
	if OS.get_name() == "Android":
		var granted: bool = "android.permission.RECORD_AUDIO" in OS.get_granted_permissions()
		if granted and not mic_granted:
			mic_player.stop()           # the microphone only starts once the permission is there
			mic_player.play()
		mic_granted = granted
	var count := mic_capture.get_frames_available()
	if count <= 0:
		mic_level = 0.0
		return
	var step: float = AudioServer.get_mix_rate() / VOICE_RATE
	var fresh := PackedFloat32Array()
	var peak := 0.0
	for frame in mic_capture.get_buffer(count):
		voice_sum += (frame.x + frame.y) * 0.5
		voice_count += 1
		voice_phase += 1.0
		if voice_phase >= step:
			var sample: float = clampf(voice_sum / voice_count * 3.0, -1.0, 1.0)
			peak = maxf(peak, absf(sample))
			fresh.append(sample)
			voice_sum = 0.0
			voice_count = 0
			voice_phase -= step
	mic_level = peak
	if peak > 0.08:
		voice_hang = 0.4
	if voice_hang > 0.0:
		voice_hang -= delta
		voice_out.append_array(fresh)
	else:
		voice_out.clear()
	while voice_out.size() >= 1200:
		var bytes := PackedByteArray()
		for k in 1200:
			var v := clampf(voice_out[k], -1.0, 1.0)
			bytes.append(int(signf(v) * sqrt(absf(v)) * 127.0) + 128)
		net.send({"t": "voice", "d": Marshalls.raw_to_base64(bytes)})
		voice_out = voice_out.slice(1200)

func _hear(id: int, data: String) -> void:
	if not remotes.has(id) or muted_ids.has(id) or data == "":
		return
	var other: Dictionary = remotes[id]
	var playback: AudioStreamGeneratorPlayback = other.get("playback")
	if playback == null:
		return
	var bytes := Marshalls.base64_to_raw(data)
	if not playback.can_push_buffer(bytes.size()):
		return
	var frames := PackedVector2Array()
	for b in bytes:
		var c := (b - 128) / 127.0
		var v := signf(c) * c * c
		frames.append(Vector2(v, v))
	playback.push_buffer(frames)
	speaking[id] = 0.5

func _check_mods() -> void:
	if daily_note:
		daily_note = false
		_say("Daily reward: +100 coins!")
	if hands.size() == 2 and not hands_dressed:
		hands_dressed = true
		for h in hands:
			_dress_paw(h, worn)
	if _in_dev_room():
		_tv_tick(get_physics_process_delta_time())
		tv_poll -= get_physics_process_delta_time()
		if tv_poll <= 0.0:
			tv_poll = 1.0
			_tv_paste()
		_update_foods(get_physics_process_delta_time())
	_board(get_physics_process_delta_time())
	_check_stand_sliders()
	_check_pulls()
	_check_portals(get_physics_process_delta_time())
	_update_monster(get_physics_process_delta_time())
	_update_mall(get_physics_process_delta_time())
	_arcade_update(get_physics_process_delta_time())
	_voice(get_physics_process_delta_time())
	if mod_menu.visible:
		_mod_frame(get_physics_process_delta_time())
	_horror_frame(get_physics_process_delta_time())
	_boss_frame(get_physics_process_delta_time())
	_mini_sync()
	_mini_frame(get_physics_process_delta_time())
	for i in 2:
		var a_down := controllers[i].is_button_pressed("ax_button")
		if a_down and not say_a_down[i]:
			_toggle_say()
		say_a_down[i] = a_down
	if say_menu.visible and mini_held < 0:
		say_menu.visible = false
	if set_menu.visible and hands[0].visible:
		var over := hands[0].global_position + Vector3(0, 0.42, 0)
		var facing := camera.global_position - over
		set_menu.global_position = over
		set_menu.rotation.y = atan2(facing.x, facing.z)
	if rainbow and not player_it:
		skin.albedo_color = Color.from_hsv(fmod(Time.get_ticks_msec() / 2500.0, 1.0), 0.85, 1.0)
	var menu_button := controllers[0].is_button_pressed("by_button")
	if menu_button and not held[0]:
		if developer:
			_toggle_mods()
		else:
			_toggle_settings()
	held[0] = menu_button
	var system_button := controllers[0].is_button_pressed("menu_button")
	if system_button and not held[2]:
		_toggle_settings()
	held[2] = system_button
	var pulled: bool = trigger[1] > 0.6
	if developer and gun != "" and pulled and not held[1] and hands[1].visible and not mod_menu.visible:
		_shoot(hands[1].global_position, -hands[1].global_basis.z.normalized())
		_buzz(1, 0.8, 0.1)
	held[1] = pulled
