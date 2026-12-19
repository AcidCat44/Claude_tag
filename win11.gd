extends Control
# A Windows 11 style desktop for the school PC lab. It runs inside a SubViewport on a 3D monitor;
# the game points a laser at the screen and forwards the mouse to it. This is a fan-made imitation
# written for the game, not real Windows: the apps (Explorer, Edge, Notepad, Calculator, Paint,
# Settings, Terminal, Minesweeper, Clock, Task Manager) are tiny versions made for Claude Tag.

signal chime(kind: String)

const SIZE := Vector2(1280, 720)
const ACCENT := Color(0.0, 0.47, 0.84)
const BAR_H := 48.0
const FONT := 15

const APPS := {
	"explorer": ["File Explorer", "folder"], "edge": ["Microsoft Edge", "edge"], "notepad": ["Notepad", "notepad"],
	"calc": ["Calculator", "calc"], "paint": ["Paint", "paint"], "settings": ["Settings", "settings"],
	"terminal": ["Terminal", "terminal"], "mines": ["Minesweeper", "mines"], "clock": ["Clock", "clock"],
	"taskmgr": ["Task Manager", "taskmgr"],
}
const PINNED := ["explorer", "edge", "notepad", "calc", "paint", "settings", "terminal", "mines", "clock", "taskmgr"]
const BAR_APPS := ["explorer", "edge", "notepad", "calc", "settings"]
const THEMES := [
	["Bloom", Color(0.02, 0.1, 0.42), Color(0.45, 0.75, 1.0)],
	["Glow", Color(0.08, 0.02, 0.3), Color(0.9, 0.4, 0.8)],
	["Sunrise", Color(0.55, 0.15, 0.25), Color(1.0, 0.75, 0.3)],
	["Forest", Color(0.02, 0.2, 0.12), Color(0.5, 0.9, 0.5)],
	["Slate", Color(0.08, 0.09, 0.12), Color(0.45, 0.5, 0.6)],
]

var fs: Dictionary = {}
var pc_name := "LAB-PC"
var built := false
var phase := "off"            # off, boot, lock, signin, desktop
var phase_time := 0.0
var dark := false
var theme_at := 0
var brightness := 1.0
var volume := 0.6
var h24 := false
var wifi_on := true
var toggles := {"Wi-Fi": true, "Bluetooth": false, "Airplane mode": false, "Battery saver": false, "Night light": false, "Accessibility": false}

var wallpaper: Wallpaper
var icons_layer: Control
var win_layer: Control
var bar: Panel
var bar_row: HBoxContainer
var tray_clock: Label
var tray_date: Label
var start_panel: Panel
var start_search: LineEdit
var start_grid: GridContainer
var start_results: VBoxContainer
var power_menu: Panel
var quick_panel: Panel
var cal_panel: Panel
var cal_month := 0
var cal_year := 0
var context_menu: Panel
var keyboard: Panel
var keys: Array = []
var kb_target: Control
var kb_shift := false
var cursor: Control
var screen_cover: ColorRect      # dims the picture for the brightness slider
var boot_layer: Control
var lock_layer: Control
var sign_layer: Control
var off_layer: Control
var windows: Array = []          # {node, app, title, task, min, max, rect, body, extra}
var focus_win: Dictionary = {}
var next_pos := Vector2(120, 50)
var last_px := Vector2.ZERO
var held_left := false
var held_right := false
var clock_tick := 0.0
var tray_art: Array = []

# ---------- little drawing classes ----------

class Wallpaper extends Control:
	var dark_c := Color(0.02, 0.1, 0.42)
	var light_c := Color(0.45, 0.75, 1.0)
	func _draw() -> void:
		var steps := 24
		for k in steps:
			var f := float(k) / (steps - 1)
			draw_rect(Rect2(0, size.y * k / steps, size.x, size.y / steps + 1.0), dark_c.lerp(light_c, f * f * 0.55))
		# the petals of the bloom
		var middle := size * Vector2(0.5, 0.46)
		for ring in 3:
			for k in 6:
				var a := k * TAU / 6.0 + ring * 0.5
				var length := size.y * (0.32 - ring * 0.06)
				var tint := light_c.lerp(dark_c, 0.15 + ring * 0.25)
				tint.a = 0.75
				var tip := middle + Vector2(cos(a), sin(a)) * length
				var side := Vector2(-sin(a), cos(a)) * length * 0.38
				var pts := PackedVector2Array([middle, middle + (tip - middle) * 0.5 + side, tip, middle + (tip - middle) * 0.5 - side])
				draw_colored_polygon(pts, tint)
		draw_circle(middle, size.y * 0.05, light_c.lerp(Color.WHITE, 0.5))

class AppIcon extends Control:
	var kind := "folder"
	var tint := Color.WHITE
	func _init(k: String = "folder", s: float = 32.0) -> void:
		kind = k
		custom_minimum_size = Vector2(s, s)
		mouse_filter = Control.MOUSE_FILTER_IGNORE
	func _box(x: float, y: float, w: float, h: float, c: Color, r := 0.12) -> void:
		var sb := StyleBoxFlat.new()
		sb.bg_color = c
		sb.set_corner_radius_all(int(r * size.x))
		draw_style_box(sb, Rect2(Vector2(x, y) * size, Vector2(w, h) * size))
	func _dot(x: float, y: float, rad: float, c: Color) -> void:
		draw_circle(Vector2(x, y) * size, rad * size.x, c)
	func _line(x0: float, y0: float, x1: float, y1: float, c: Color, w := 0.06) -> void:
		draw_line(Vector2(x0, y0) * size, Vector2(x1, y1) * size, c, maxf(1.0, w * size.x), true)
	func _draw() -> void:
		match kind:
			"folder":
				_box(0.05, 0.2, 0.4, 0.2, Color(0.95, 0.75, 0.2), 0.06)
				_box(0.05, 0.3, 0.9, 0.55, Color(1.0, 0.82, 0.3), 0.08)
				_box(0.05, 0.42, 0.9, 0.43, Color(0.98, 0.78, 0.22), 0.08)
			"notepad":
				_box(0.15, 0.08, 0.7, 0.84, Color(0.92, 0.96, 1.0), 0.08)
				_box(0.15, 0.08, 0.7, 0.18, Color(0.2, 0.55, 0.9), 0.08)
				for k in 4:
					_line(0.27, 0.4 + k * 0.14, 0.73, 0.4 + k * 0.14, Color(0.55, 0.6, 0.7), 0.04)
			"calc":
				_box(0.12, 0.06, 0.76, 0.88, Color(0.25, 0.27, 0.32), 0.1)
				_box(0.2, 0.14, 0.6, 0.2, Color(0.7, 0.9, 0.8), 0.04)
				for r in 3:
					for c in 3:
						_box(0.2 + c * 0.21, 0.42 + r * 0.17, 0.17, 0.13, Color(0.85, 0.87, 0.92) if not (c == 2 and r == 2) else Color(0.3, 0.7, 0.4), 0.03)
			"paint":
				_dot(0.5, 0.52, 0.42, Color(0.93, 0.8, 0.6))
				_dot(0.34, 0.4, 0.07, Color(0.9, 0.2, 0.2))
				_dot(0.55, 0.3, 0.07, Color(0.95, 0.8, 0.1))
				_dot(0.7, 0.48, 0.07, Color(0.2, 0.7, 0.3))
				_dot(0.55, 0.7, 0.07, Color(0.2, 0.45, 0.95))
				_dot(0.32, 0.64, 0.09, Color(0.2, 0.2, 0.25, 0.9))
			"settings":
				for k in 8:
					var a := k * TAU / 8.0
					_dot(0.5 + cos(a) * 0.36, 0.5 + sin(a) * 0.36, 0.1, Color(0.55, 0.58, 0.65))
				_dot(0.5, 0.5, 0.34, Color(0.6, 0.63, 0.7))
				_dot(0.5, 0.5, 0.15, Color(0.9, 0.92, 0.96))
			"edge":
				_dot(0.5, 0.5, 0.44, Color(0.1, 0.45, 0.8))
				_dot(0.52, 0.54, 0.3, Color(0.15, 0.75, 0.65))
				_dot(0.56, 0.5, 0.2, Color(0.1, 0.45, 0.8))
				draw_arc(Vector2(0.5, 0.5) * size, 0.34 * size.x, 2.4, 5.2, 24, Color(0.3, 0.85, 0.5), 0.1 * size.x, true)
			"mines":
				for k in 8:
					var a := k * TAU / 8.0
					_line(0.5, 0.5, 0.5 + cos(a) * 0.42, 0.5 + sin(a) * 0.42, Color(0.1, 0.1, 0.12), 0.07)
				_dot(0.5, 0.5, 0.28, Color(0.12, 0.12, 0.15))
				_dot(0.42, 0.42, 0.07, Color(0.9, 0.9, 0.95))
			"clock":
				_dot(0.5, 0.5, 0.44, Color(0.95, 0.96, 1.0))
				_dot(0.5, 0.5, 0.4, Color(0.15, 0.4, 0.8))
				_dot(0.5, 0.5, 0.35, Color(1, 1, 1))
				_line(0.5, 0.5, 0.5, 0.24, Color(0.1, 0.1, 0.15), 0.06)
				_line(0.5, 0.5, 0.68, 0.58, Color(0.1, 0.1, 0.15), 0.05)
			"taskmgr":
				_box(0.08, 0.15, 0.84, 0.7, Color(0.15, 0.17, 0.2), 0.08)
				draw_polyline(PackedVector2Array([Vector2(0.15, 0.7) * size, Vector2(0.3, 0.45) * size, Vector2(0.45, 0.6) * size, Vector2(0.62, 0.3) * size, Vector2(0.85, 0.4) * size]), Color(0.3, 0.9, 0.4), 0.05 * size.x, true)
			"terminal":
				_box(0.06, 0.14, 0.88, 0.72, Color(0.08, 0.08, 0.1), 0.08)
				_box(0.06, 0.14, 0.88, 0.14, Color(0.3, 0.3, 0.4), 0.08)
				_line(0.2, 0.42, 0.36, 0.54, Color(0.4, 0.95, 0.5), 0.06)
				_line(0.36, 0.54, 0.2, 0.66, Color(0.4, 0.95, 0.5), 0.06)
				_line(0.46, 0.68, 0.64, 0.68, Color(0.4, 0.95, 0.5), 0.06)
			"pc":
				_box(0.1, 0.12, 0.8, 0.55, Color(0.2, 0.2, 0.25), 0.05)
				_box(0.14, 0.17, 0.72, 0.45, Color(0.2, 0.55, 0.95), 0.03)
				_box(0.4, 0.68, 0.2, 0.12, Color(0.3, 0.3, 0.35), 0.02)
				_box(0.28, 0.8, 0.44, 0.07, Color(0.3, 0.3, 0.35), 0.03)
			"bin":
				_box(0.22, 0.28, 0.56, 0.62, Color(0.75, 0.8, 0.85), 0.1)
				_box(0.16, 0.18, 0.68, 0.1, Color(0.6, 0.65, 0.72), 0.04)
				_dot(0.5, 0.6, 0.12, Color(0.2, 0.7, 0.35))
			"file":
				_box(0.2, 0.06, 0.6, 0.88, Color(0.97, 0.97, 1.0), 0.06)
				for k in 4:
					_line(0.3, 0.3 + k * 0.14, 0.7, 0.3 + k * 0.14, Color(0.6, 0.65, 0.75), 0.04)
			"image":
				_box(0.08, 0.15, 0.84, 0.7, Color(0.95, 0.97, 1.0), 0.06)
				_box(0.14, 0.22, 0.72, 0.56, Color(0.45, 0.75, 1.0), 0.03)
				draw_colored_polygon(PackedVector2Array([Vector2(0.14, 0.78) * size, Vector2(0.4, 0.42) * size, Vector2(0.6, 0.68) * size, Vector2(0.72, 0.55) * size, Vector2(0.86, 0.78) * size]), Color(0.25, 0.6, 0.35))
				_dot(0.7, 0.34, 0.07, Color(1.0, 0.9, 0.3))
			"start":
				for r in 2:
					for c in 2:
						_box(0.1 + c * 0.42, 0.1 + r * 0.42, 0.38, 0.38, tint if tint != Color.WHITE else Color(0.0, 0.47, 0.84), 0.04)
			"search":
				draw_arc(Vector2(0.44, 0.44) * size, 0.26 * size.x, 0, TAU, 28, Color(0.2, 0.2, 0.25) if tint == Color.WHITE else tint, 0.07 * size.x, true)
				_line(0.64, 0.64, 0.88, 0.88, Color(0.2, 0.2, 0.25) if tint == Color.WHITE else tint, 0.08)
			"taskview":
				_box(0.1, 0.25, 0.55, 0.5, Color(0.3, 0.32, 0.4), 0.08)
				_box(0.35, 0.22, 0.55, 0.5, Color(0.5, 0.55, 0.65), 0.08)
			"wifi":
				for k in 3:
					draw_arc(Vector2(0.5, 0.8) * size, (0.2 + k * 0.2) * size.x, -2.4, -0.74, 12, tint, 0.07 * size.x, true)
				_dot(0.5, 0.8, 0.06, tint)
			"volume":
				_box(0.12, 0.38, 0.2, 0.24, tint, 0.03)
				draw_colored_polygon(PackedVector2Array([Vector2(0.3, 0.38) * size, Vector2(0.55, 0.15) * size, Vector2(0.55, 0.85) * size, Vector2(0.3, 0.62) * size]), tint)
				draw_arc(Vector2(0.55, 0.5) * size, 0.2 * size.x, -1.0, 1.0, 10, tint, 0.06 * size.x, true)
			"battery":
				_box(0.08, 0.3, 0.76, 0.4, tint, 0.06)
				_box(0.12, 0.34, 0.68, 0.32, Color(0.2, 0.75, 0.35), 0.04)
				_box(0.84, 0.42, 0.08, 0.16, tint, 0.02)
			"bell":
				_dot(0.5, 0.42, 0.28, tint)
				_box(0.22, 0.4, 0.56, 0.3, tint, 0.04)
				_dot(0.5, 0.78, 0.07, tint)
			"user":
				_dot(0.5, 0.34, 0.2, Color(0.95, 0.8, 0.65))
				_dot(0.5, 0.95, 0.38, Color(0.0, 0.47, 0.84))
			"power":
				draw_arc(Vector2(0.5, 0.52) * size, 0.3 * size.x, -1.1, 4.25, 24, tint, 0.08 * size.x, true)
				_line(0.5, 0.12, 0.5, 0.48, tint, 0.09)
			"back":
				_line(0.72, 0.5, 0.28, 0.5, tint, 0.08)
				_line(0.28, 0.5, 0.48, 0.28, tint, 0.08)
				_line(0.28, 0.5, 0.48, 0.72, tint, 0.08)
			"up":
				_line(0.5, 0.78, 0.5, 0.26, tint, 0.08)
				_line(0.5, 0.26, 0.28, 0.46, tint, 0.08)
				_line(0.5, 0.26, 0.72, 0.46, tint, 0.08)
			"refresh":
				draw_arc(Vector2(0.5, 0.5) * size, 0.3 * size.x, 0.3, 5.4, 22, tint, 0.08 * size.x, true)
				draw_colored_polygon(PackedVector2Array([Vector2(0.7, 0.12) * size, Vector2(0.9, 0.38) * size, Vector2(0.55, 0.34) * size]), tint)
			"home":
				draw_colored_polygon(PackedVector2Array([Vector2(0.5, 0.12) * size, Vector2(0.9, 0.5) * size, Vector2(0.1, 0.5) * size]), tint)
				_box(0.22, 0.5, 0.56, 0.38, tint, 0.03)

# a rounded flat panel look
func _style(c: Color, radius := 8, border := Color(0, 0, 0, 0), width := 0) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = c
	sb.set_corner_radius_all(radius)
	sb.border_color = border
	sb.set_border_width_all(width)
	return sb

func _ink() -> Color:
	return Color(0.95, 0.95, 0.97) if dark else Color(0.08, 0.08, 0.1)

func _surface() -> Color:
	return Color(0.17, 0.17, 0.2) if dark else Color(0.96, 0.96, 0.98)

func _label(words: String, size := FONT, c := Color(-1, 0, 0)) -> Label:
	var l := Label.new()
	l.text = words
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", _ink() if c.r < 0.0 else c)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l

func _btn(words: String, size := FONT, flat := true) -> Button:
	var b := Button.new()
	b.text = words
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_size_override("font_size", size)
	var ink := _ink()
	for state in ["font_color", "font_hover_color", "font_pressed_color"]:
		b.add_theme_color_override(state, ink)
	var rest := Color(0, 0, 0, 0) if flat else (Color(1, 1, 1, 0.12) if dark else Color(0, 0, 0, 0.06))
	b.add_theme_stylebox_override("normal", _style(rest, 5))
	b.add_theme_stylebox_override("hover", _style(Color(1, 1, 1, 0.16) if dark else Color(0, 0, 0, 0.09), 5))
	b.add_theme_stylebox_override("pressed", _style(Color(1, 1, 1, 0.26) if dark else Color(0, 0, 0, 0.16), 5))
	return b

func _accent_btn(words: String, size := FONT) -> Button:
	var b := _btn(words, size, false)
	for state in ["font_color", "font_hover_color", "font_pressed_color"]:
		b.add_theme_color_override(state, Color.WHITE)
	b.add_theme_stylebox_override("normal", _style(ACCENT, 5))
	b.add_theme_stylebox_override("hover", _style(ACCENT.lightened(0.15), 5))
	b.add_theme_stylebox_override("pressed", _style(ACCENT.darkened(0.2), 5))
	return b

func _field(edit: Control) -> void:
	edit.focus_entered.connect(func() -> void:
		kb_target = edit
		keyboard.visible = true
		keyboard.move_to_front()
	)
	if edit is LineEdit:
		edit.add_theme_color_override("font_color", Color.BLACK if not dark else Color.WHITE)
		edit.add_theme_stylebox_override("normal", _style(Color(0.2, 0.2, 0.24) if dark else Color.WHITE, 5, Color(0.7, 0.7, 0.75), 1))
		edit.add_theme_stylebox_override("focus", _style(Color(0.2, 0.2, 0.24) if dark else Color.WHITE, 5, ACCENT, 2))
	elif edit is TextEdit:
		edit.add_theme_color_override("font_color", _ink())
		edit.add_theme_color_override("background_color", _surface().lightened(0.04) if not dark else _surface().darkened(0.1))

func _icon(kind: String, s := 32.0, c := Color.WHITE) -> AppIcon:
	var i := AppIcon.new(kind, s)
	i.tint = c
	return i

func _rounded(parent: Control, rect: Rect2, c: Color, radius := 8, border := Color(0, 0, 0, 0), width := 0) -> Panel:
	var p := Panel.new()
	p.position = rect.position
	p.size = rect.size
	p.add_theme_stylebox_override("panel", _style(c, radius, border, width))
	parent.add_child(p)
	return p

# ---------- the shared school network drive ----------

static func make_fs() -> Dictionary:
	var notes := "Welcome to Claude Tag High!\n\nPC lab rules:\n1. No food near the computers\n2. Save your work in Documents\n3. Log off when you are done\n"
	return {"_t": "d", "c": {
		"Desktop": {"_t": "d", "c": {}},
		"Documents": {"_t": "d", "c": {
			"Welcome.txt": {"_t": "f", "text": notes},
			"Timetable.txt": {"_t": "f", "text": "MON  Maths, Computing, Art\nTUE  English, Science, PE\nWED  Computing, History, Music\nTHU  Maths, Science, Library\nFRI  PE, Computing, Free time\n"},
		}},
		"Downloads": {"_t": "d", "c": {"readme.txt": {"_t": "f", "text": "Nothing downloaded yet.\n"}}},
		"Pictures": {"_t": "d", "c": {
			"Sunset.png": {"_t": "i", "hue": 0.05}, "Ocean.png": {"_t": "i", "hue": 0.58}, "Forest.png": {"_t": "i", "hue": 0.33},
		}},
		"School Work": {"_t": "d", "c": {
			"Homework.txt": {"_t": "f", "text": "Maths: page 42, questions 1 to 10\nComputing: make a poster in Paint\n"},
			"Essay.txt": {"_t": "f", "text": "My favourite place in Claude Tag is...\n"},
		}},
		"Recycle Bin": {"_t": "d", "c": {}},
	}}

func _folder_at(path: Array) -> Dictionary:
	var node: Dictionary = fs
	for part in path:
		var kids: Dictionary = node["c"]
		if not kids.has(part):
			return {}
		node = kids[part]
	return node

# ---------- building ----------

func setup(network: Dictionary, name_of_pc: String) -> void:
	fs = network
	pc_name = name_of_pc
	size = SIZE
	custom_minimum_size = SIZE
	clip_contents = true
	mouse_filter = Control.MOUSE_FILTER_STOP
	var now := Time.get_datetime_dict_from_system()
	cal_month = int(now.month)
	cal_year = int(now.year)

func build() -> void:
	if built:
		return
	built = true
	wallpaper = Wallpaper.new()
	wallpaper.size = SIZE
	wallpaper.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(wallpaper)
	icons_layer = Control.new()
	icons_layer.size = SIZE
	icons_layer.mouse_filter = Control.MOUSE_FILTER_PASS
	add_child(icons_layer)
	win_layer = Control.new()
	win_layer.size = SIZE
	win_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(win_layer)
	_build_bar()
	_build_start()
	_build_flyouts()
	_build_keyboard()
	boot_layer = _build_boot()
	lock_layer = _build_lock()
	sign_layer = _build_signin()
	off_layer = _build_off()
	screen_cover = ColorRect.new()
	screen_cover.size = SIZE
	screen_cover.color = Color(0, 0, 0, 0)
	screen_cover.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(screen_cover)
	cursor = Control.new()
	cursor.size = Vector2(20, 28)
	cursor.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cursor.z_index = 100
	cursor.draw.connect(func() -> void:
		var arrow := PackedVector2Array([Vector2(0, 0), Vector2(0, 21), Vector2(5, 16.5), Vector2(9, 25), Vector2(12, 23.5), Vector2(8, 15.5), Vector2(15, 15.5)])
		cursor.draw_colored_polygon(arrow, Color.WHITE)
		cursor.draw_polyline(PackedVector2Array([arrow[0], arrow[1], arrow[2], arrow[3], arrow[4], arrow[5], arrow[6], arrow[0]]), Color.BLACK, 1.5, true)
	)
	cursor.visible = false
	add_child(cursor)
	_apply_theme()
	_refresh_icons()
	_set_phase("off")

func _set_phase(p: String) -> void:
	phase = p
	phase_time = 0.0
	boot_layer.visible = p == "boot"
	lock_layer.visible = p == "lock"
	sign_layer.visible = p == "signin"
	off_layer.visible = p == "off"
	var on := p == "desktop"
	icons_layer.visible = on
	win_layer.visible = on
	bar.visible = on
	if not on:
		_close_popups()
		keyboard.visible = false
	if p == "desktop":
		chime.emit("startup")

# the screen turns on and starts up
func power_on() -> void:
	build()
	if phase == "off":
		_set_phase("boot")

func power_off() -> void:
	if not built:
		return
	for w in windows.duplicate():
		_close_window(w)
	_set_phase("off")

func power_toggle() -> void:
	if phase == "off" or not built:
		power_on()
	else:
		power_off()

func _build_boot() -> Control:
	var layer := ColorRect.new()
	layer.color = Color.BLACK
	layer.size = SIZE
	layer.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(layer)
	var logo := _icon("start", 120.0)
	logo.position = Vector2(SIZE.x / 2.0 - 60.0, 230)
	logo.size = Vector2(120, 120)
	layer.add_child(logo)
	var dots := Control.new()
	dots.position = Vector2(SIZE.x / 2.0, 470)
	layer.add_child(dots)
	dots.draw.connect(func() -> void:
		for k in 8:
			var a := k * TAU / 8.0 - phase_time * 5.0
			var bright := fposmod(-a / TAU, 1.0)
			dots.draw_circle(Vector2(cos(a), sin(a)) * 22.0, 4.0, Color(1, 1, 1, 0.25 + 0.75 * bright))
	)
	layer.set_meta("dots", dots)
	return layer

func _clock_words() -> Array:
	var t := Time.get_datetime_dict_from_system()
	var hour := int(t.hour)
	var suffix := ""
	if not h24:
		suffix = " AM" if hour < 12 else " PM"
		hour = hour % 12
		if hour == 0:
			hour = 12
	var days := ["Sunday", "Monday", "Tuesday", "Wednesday", "Thursday", "Friday", "Saturday"]
	var months := ["January", "February", "March", "April", "May", "June", "July", "August", "September", "October", "November", "December"]
	return ["%d:%02d%s" % [hour, int(t.minute), suffix], "%s, %s %d" % [days[int(t.weekday)], months[int(t.month) - 1], int(t.day)], "%d/%d/%d" % [int(t.day), int(t.month), int(t.year)]]

func _build_lock() -> Control:
	var layer := Control.new()
	layer.size = SIZE
	layer.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(layer)
	var back := Wallpaper.new()
	back.size = SIZE
	back.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(back)
	layer.set_meta("back", back)
	var time_label := _label("", 120, Color.WHITE)
	time_label.position = Vector2(0, 90)
	time_label.size = Vector2(SIZE.x, 150)
	time_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	layer.add_child(time_label)
	var date_label := _label("", 30, Color.WHITE)
	date_label.position = Vector2(0, 250)
	date_label.size = Vector2(SIZE.x, 40)
	date_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	layer.add_child(date_label)
	var hint := _label("Click anywhere to sign in", 20, Color(1, 1, 1, 0.85))
	hint.position = Vector2(0, 630)
	hint.size = Vector2(SIZE.x, 30)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	layer.add_child(hint)
	layer.set_meta("time", time_label)
	layer.set_meta("date", date_label)
	layer.gui_input.connect(func(e: InputEvent) -> void:
		if e is InputEventMouseButton and e.pressed:
			_set_phase("signin")
	)
	return layer

func _build_signin() -> Control:
	var layer := Control.new()
	layer.size = SIZE
	layer.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(layer)
	var back := Wallpaper.new()
	back.size = SIZE
	back.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(back)
	var veil := ColorRect.new()
	veil.color = Color(0, 0, 0, 0.35)
	veil.size = SIZE
	veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(veil)
	var circle := _rounded(layer, Rect2(SIZE.x / 2.0 - 90.0, 180, 180, 180), Color(0.75, 0.8, 0.9), 90)
	var face := _icon("user", 150.0)
	face.position = Vector2(15, 15)
	face.size = Vector2(150, 150)
	circle.add_child(face)
	var who := _label("Student", 34, Color.WHITE)
	who.position = Vector2(0, 380)
	who.size = Vector2(SIZE.x, 50)
	who.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	layer.add_child(who)
	var go := _accent_btn("Sign in", 22)
	go.position = Vector2(SIZE.x / 2.0 - 90.0, 450)
	go.size = Vector2(180, 52)
	layer.add_child(go)
	go.pressed.connect(func() -> void: _set_phase("desktop"))
	var note := _label("%s   -   Windows 11 style desktop (fan made for Claude Tag)" % pc_name, 16, Color(1, 1, 1, 0.8))
	note.position = Vector2(0, 660)
	note.size = Vector2(SIZE.x, 24)
	note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	layer.add_child(note)
	return layer

func _build_off() -> Control:
	var layer := ColorRect.new()
	layer.color = Color(0.01, 0.01, 0.02)
	layer.size = SIZE
	layer.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(layer)
	var l := _label("Press the monitor's power button", 20, Color(0.35, 0.35, 0.4))
	l.position = Vector2(0, 340)
	l.size = Vector2(SIZE.x, 30)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	layer.add_child(l)
	return layer

# ---------- taskbar ----------

func _build_bar() -> void:
	bar = Panel.new()
	bar.position = Vector2(0, SIZE.y - BAR_H)
	bar.size = Vector2(SIZE.x, BAR_H)
	add_child(bar)
	bar_row = HBoxContainer.new()
	bar_row.alignment = BoxContainer.ALIGNMENT_CENTER
	bar_row.add_theme_constant_override("separation", 4)
	bar_row.position = Vector2(300, 0)
	bar_row.size = Vector2(680, BAR_H)
	bar.add_child(bar_row)
	var weather := HBoxContainer.new()
	weather.position = Vector2(14, 6)
	weather.size = Vector2(200, 36)
	weather.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar.add_child(weather)
	var sun := _icon("clock", 26.0)
	weather.add_child(sun)
	var wl := _label("  24\u00b0C  Sunny", 15)
	weather.add_child(wl)
	# the right-hand corner
	var tray := Button.new()
	tray.flat = true
	tray.focus_mode = Control.FOCUS_NONE
	tray.position = Vector2(SIZE.x - 330, 4)
	tray.size = Vector2(110, 40)
	tray.add_theme_stylebox_override("hover", _style(Color(0.5, 0.5, 0.5, 0.25), 6))
	tray.pressed.connect(func() -> void: _toggle_flyout("quick"))
	bar.add_child(tray)
	tray.name = "tray_button"
	var tray_icons := HBoxContainer.new()
	tray_icons.position = Vector2(8, 10)
	tray_icons.size = Vector2(94, 20)
	tray_icons.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tray_icons.add_theme_constant_override("separation", 8)
	tray.add_child(tray_icons)
	tray_icons.set_meta("kinds", ["wifi", "volume", "battery"])
	for kind in ["wifi", "volume", "battery"]:
		var ic := _icon(kind, 20.0, Color(0.15, 0.15, 0.2))
		tray_icons.add_child(ic)
		tray_art.append(ic)
	var clock_button := Button.new()
	clock_button.flat = true
	clock_button.focus_mode = Control.FOCUS_NONE
	clock_button.position = Vector2(SIZE.x - 215, 4)
	clock_button.size = Vector2(150, 40)
	clock_button.add_theme_stylebox_override("hover", _style(Color(0.5, 0.5, 0.5, 0.25), 6))
	clock_button.pressed.connect(func() -> void: _toggle_flyout("calendar"))
	bar.add_child(clock_button)
	tray_clock = _label("", 14)
	tray_clock.position = Vector2(0, 2)
	tray_clock.size = Vector2(150, 18)
	tray_clock.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	clock_button.add_child(tray_clock)
	tray_date = _label("", 14)
	tray_date.position = Vector2(0, 19)
	tray_date.size = Vector2(150, 18)
	tray_date.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	clock_button.add_child(tray_date)
	var bell := Button.new()
	bell.flat = true
	bell.focus_mode = Control.FOCUS_NONE
	bell.position = Vector2(SIZE.x - 58, 4)
	bell.size = Vector2(40, 40)
	bell.add_theme_stylebox_override("hover", _style(Color(0.5, 0.5, 0.5, 0.25), 6))
	bell.pressed.connect(func() -> void: _toggle_flyout("calendar"))
	bar.add_child(bell)
	var bi := _icon("bell", 20.0, Color(0.15, 0.15, 0.2))
	bi.position = Vector2(10, 10)
	bi.size = Vector2(20, 20)
	bell.add_child(bi)
	tray_art.append(bi)
	var sliver := Button.new()
	sliver.flat = true
	sliver.focus_mode = Control.FOCUS_NONE
	sliver.position = Vector2(SIZE.x - 10, 0)
	sliver.size = Vector2(10, BAR_H)
	sliver.pressed.connect(func() -> void: _show_desktop())
	bar.add_child(sliver)
	_rebuild_bar()

func _bar_button(kind: String, tip: String, tint := Color.WHITE) -> Button:
	var b := Button.new()
	b.flat = true
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(44, 40)
	b.tooltip_text = tip
	b.add_theme_stylebox_override("hover", _style(Color(0.5, 0.5, 0.5, 0.25), 6))
	b.add_theme_stylebox_override("pressed", _style(Color(0.5, 0.5, 0.5, 0.4), 6))
	var ic := _icon(kind, 26.0, tint)
	ic.position = Vector2(9, 7)
	ic.size = Vector2(26, 26)
	b.add_child(ic)
	return b

# icons in the middle: start, search, task view, the pinned apps and anything else that is open
func _rebuild_bar() -> void:
	if bar_row == null:
		return
	for c in bar_row.get_children():
		c.queue_free()
	var start := _bar_button("start", "Start")
	start.pressed.connect(func() -> void: _toggle_start())
	bar_row.add_child(start)
	var search := _bar_button("search", "Search", Color(0.2, 0.2, 0.25) if not dark else Color(0.9, 0.9, 0.95))
	search.pressed.connect(func() -> void:
		_toggle_start(true)
		start_search.grab_focus()
	)
	bar_row.add_child(search)
	var view := _bar_button("taskview", "Task view")
	view.pressed.connect(func() -> void: _show_desktop())
	bar_row.add_child(view)
	var shown: Array = BAR_APPS.duplicate()
	for w in windows:
		if not shown.has(w.app):
			shown.append(w.app)
	for app in shown:
		var info: Array = APPS[app]
		var b := _bar_button(info[1], info[0])
		var which: String = app
		b.pressed.connect(func() -> void: _bar_click(which))
		bar_row.add_child(b)
		var open_ones := windows.filter(func(w: Dictionary) -> bool: return w.app == which)
		if not open_ones.is_empty():
			var focused := false
			for w in open_ones:
				focused = focused or (w == focus_win and not w.min)
			var pill := _rounded(b, Rect2(18 if not focused else 12, 36, 8 if not focused else 20, 3), ACCENT if focused else Color(0.5, 0.5, 0.55), 2)
			pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar_row.size = Vector2(bar_row.get_minimum_size().x, BAR_H)
	bar_row.position = Vector2((SIZE.x - bar_row.size.x) / 2.0, 0)

func _bar_click(app: String) -> void:
	_close_popups()
	var open_ones := windows.filter(func(w: Dictionary) -> bool: return w.app == app)
	if open_ones.is_empty():
		open_app(app)
		return
	var w: Dictionary = open_ones[open_ones.size() - 1]
	if w.min:
		_restore_window(w)
	elif w == focus_win:
		_minimize_window(w)
	else:
		_raise(w)

func _show_desktop() -> void:
	_close_popups()
	var any_up := false
	for w in windows:
		any_up = any_up or not w.min
	for w in windows:
		if any_up:
			w.min = true
			w.node.visible = false
		else:
			w.min = false
			w.node.visible = true
	_rebuild_bar()

func _apply_theme() -> void:
	var c := Color(0.1, 0.1, 0.13, 0.94) if dark else Color(0.95, 0.95, 0.97, 0.94)
	bar.add_theme_stylebox_override("panel", _style(c, 0, Color(0.5, 0.5, 0.5, 0.3), 1))
	var tint := Color(0.92, 0.92, 0.96) if dark else Color(0.15, 0.15, 0.2)
	tray_clock.add_theme_color_override("font_color", tint)
	tray_date.add_theme_color_override("font_color", tint)
	for child in bar.get_children():
		if child is HBoxContainer:
			for g in child.get_children():
				if g is Label:
					g.add_theme_color_override("font_color", tint)
	for ic in tray_art:
		ic.tint = tint
		ic.queue_redraw()
	wallpaper.dark_c = THEMES[theme_at][1]
	wallpaper.light_c = THEMES[theme_at][2]
	wallpaper.queue_redraw()
	if lock_layer:
		for layer in [lock_layer, sign_layer]:
			for ch in layer.get_children():
				if ch is Wallpaper:
					ch.dark_c = THEMES[theme_at][1]
					ch.light_c = THEMES[theme_at][2]
					ch.queue_redraw()
	_rebuild_bar()
	_rebuild_start_theme()

# ---------- start menu, flyouts, keyboard ----------

func _build_start() -> void:
	start_panel = Panel.new()
	start_panel.size = Vector2(640, 660)
	start_panel.position = Vector2((SIZE.x - 640.0) / 2.0, SIZE.y - BAR_H - 660.0 - 12.0)
	start_panel.visible = false
	add_child(start_panel)
	start_search = LineEdit.new()
	start_search.placeholder_text = "Search for apps, settings, and documents"
	start_search.position = Vector2(30, 24)
	start_search.size = Vector2(580, 40)
	start_search.add_theme_font_size_override("font_size", 16)
	start_panel.add_child(start_search)
	_field(start_search)
	start_search.text_changed.connect(func(_t: String) -> void: _start_filter())
	var pinned := _label("Pinned", 16)
	pinned.position = Vector2(34, 82)
	pinned.name = "pinned_title"
	start_panel.add_child(pinned)
	start_grid = GridContainer.new()
	start_grid.columns = 5
	start_grid.position = Vector2(30, 112)
	start_grid.size = Vector2(580, 240)
	start_grid.add_theme_constant_override("h_separation", 6)
	start_grid.add_theme_constant_override("v_separation", 6)
	start_panel.add_child(start_grid)
	start_results = VBoxContainer.new()
	start_results.position = Vector2(30, 82)
	start_results.size = Vector2(580, 400)
	start_results.visible = false
	start_panel.add_child(start_results)
	var rec := _label("Recommended", 16)
	rec.position = Vector2(34, 372)
	rec.name = "rec_title"
	start_panel.add_child(rec)
	var rec_box := GridContainer.new()
	rec_box.columns = 2
	rec_box.name = "rec_box"
	rec_box.position = Vector2(30, 402)
	rec_box.size = Vector2(580, 170)
	start_panel.add_child(rec_box)
	var foot := Panel.new()
	foot.name = "foot"
	foot.position = Vector2(0, 596)
	foot.size = Vector2(640, 64)
	start_panel.add_child(foot)
	var face := _icon("user", 36.0)
	face.position = Vector2(34, 14)
	face.size = Vector2(36, 36)
	foot.add_child(face)
	var who := _label("Student", 16)
	who.position = Vector2(80, 20)
	who.name = "who"
	foot.add_child(who)
	var power := _btn("", 16)
	power.position = Vector2(560, 10)
	power.size = Vector2(44, 44)
	var pi := _icon("power", 22.0, _ink())
	pi.position = Vector2(11, 11)
	pi.size = Vector2(22, 22)
	pi.name = "power_icon"
	power.add_child(pi)
	power.pressed.connect(func() -> void:
		power_menu.visible = not power_menu.visible
		power_menu.move_to_front()
	)
	foot.add_child(power)
	power_menu = Panel.new()
	power_menu.size = Vector2(200, 140)
	power_menu.position = Vector2(start_panel.position.x + 640 - 210, start_panel.position.y + 596 - 146)
	power_menu.visible = false
	add_child(power_menu)
	var box := VBoxContainer.new()
	box.position = Vector2(6, 6)
	box.size = Vector2(188, 128)
	power_menu.add_child(box)
	for entry in [["Sleep", "sleep"], ["Shut down", "shut"], ["Restart", "restart"]]:
		var b := _btn(entry[0], 16)
		b.custom_minimum_size = Vector2(180, 38)
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		var act: String = entry[1]
		b.pressed.connect(func() -> void: _power_action(act))
		box.add_child(b)
	_rebuild_start_theme()

func _rebuild_start_theme() -> void:
	if start_panel == null:
		return
	start_panel.add_theme_stylebox_override("panel", _style(Color(0.16, 0.16, 0.19, 0.97) if dark else Color(0.95, 0.95, 0.97, 0.97), 12, Color(0.5, 0.5, 0.5, 0.35), 1))
	power_menu.add_theme_stylebox_override("panel", _style(Color(0.2, 0.2, 0.24, 0.98) if dark else Color(0.97, 0.97, 0.99, 0.98), 10, Color(0.5, 0.5, 0.5, 0.35), 1))
	var foot: Panel = start_panel.get_node("foot")
	foot.add_theme_stylebox_override("panel", _style(Color(0.1, 0.1, 0.13, 0.7) if dark else Color(0.9, 0.9, 0.93, 0.9), 0))
	for n in ["pinned_title", "rec_title"]:
		(start_panel.get_node(n) as Label).add_theme_color_override("font_color", _ink())
	(foot.get_node("who") as Label).add_theme_color_override("font_color", _ink())
	(foot.get_child(2).get_node("power_icon") as AppIcon).tint = _ink()
	start_search.add_theme_color_override("font_color", Color.WHITE if dark else Color.BLACK)
	start_search.add_theme_stylebox_override("normal", _style(Color(0.24, 0.24, 0.28) if dark else Color.WHITE, 20, Color(0.6, 0.6, 0.65), 1))
	start_search.add_theme_stylebox_override("focus", _style(Color(0.24, 0.24, 0.28) if dark else Color.WHITE, 20, ACCENT, 2))
	for c in start_grid.get_children():
		c.queue_free()
	for app in PINNED:
		var info: Array = APPS[app]
		var b := _btn("", 13)
		b.custom_minimum_size = Vector2(112, 76)
		var ic := _icon(info[1], 34.0)
		ic.position = Vector2(39, 6)
		ic.size = Vector2(34, 34)
		b.add_child(ic)
		var l := _label(info[0], 13)
		l.position = Vector2(0, 46)
		l.size = Vector2(112, 22)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		b.add_child(l)
		var which: String = app
		b.pressed.connect(func() -> void:
			_close_popups()
			open_app(which)
		)
		start_grid.add_child(b)
	_refresh_recommended()

func _refresh_recommended() -> void:
	var rec_box: GridContainer = start_panel.get_node("rec_box")
	for c in rec_box.get_children():
		c.queue_free()
	var items: Array = []
	for folder in ["Documents", "Pictures", "School Work"]:
		var node := _folder_at([folder])
		if node.is_empty():
			continue
		var kids: Dictionary = node["c"]
		for n in kids:
			var item: Dictionary = kids[n]
			if item["_t"] != "d":
				items.append([n, folder, item])
	for k in mini(items.size(), 6):
		var entry: Array = items[k]
		var b := _btn("", 14)
		b.custom_minimum_size = Vector2(285, 50)
		var is_img: bool = (entry[2] as Dictionary)["_t"] == "i"
		var ic := _icon("image" if is_img else "file", 28.0)
		ic.position = Vector2(8, 11)
		ic.size = Vector2(28, 28)
		b.add_child(ic)
		var l := _label(entry[0], 14)
		l.position = Vector2(46, 5)
		b.add_child(l)
		var l2 := _label(entry[1], 12, Color(0.5, 0.5, 0.55))
		l2.position = Vector2(46, 25)
		b.add_child(l2)
		var name_of: String = entry[0]
		var folder_of: String = entry[1]
		b.pressed.connect(func() -> void:
			_close_popups()
			_open_item([folder_of], name_of)
		)
		rec_box.add_child(b)

func _start_filter() -> void:
	var q := start_search.text.strip_edges().to_lower()
	var searching := q != ""
	start_grid.visible = not searching
	start_panel.get_node("pinned_title").visible = not searching
	start_panel.get_node("rec_title").visible = not searching
	start_panel.get_node("rec_box").visible = not searching
	start_results.visible = searching
	for c in start_results.get_children():
		c.queue_free()
	if not searching:
		return
	var hits := 0
	for app in APPS:
		var info: Array = APPS[app]
		if (info[0] as String).to_lower().contains(q) or app.contains(q):
			var b := _btn("   " + info[0] + "   -   App", 16)
			b.custom_minimum_size = Vector2(570, 44)
			b.alignment = HORIZONTAL_ALIGNMENT_LEFT
			var which: String = app
			b.pressed.connect(func() -> void:
				_close_popups()
				open_app(which)
			)
			start_results.add_child(b)
			hits += 1
	for folder in ["Documents", "School Work", "Pictures", "Desktop", "Downloads"]:
		var node := _folder_at([folder])
		var kids: Dictionary = node["c"]
		for n in kids:
			if (n as String).to_lower().contains(q) and (kids[n] as Dictionary)["_t"] != "d" and hits < 9:
				var b2 := _btn("   " + n + "   -   " + folder, 16)
				b2.custom_minimum_size = Vector2(570, 44)
				b2.alignment = HORIZONTAL_ALIGNMENT_LEFT
				var name_of: String = n
				var folder_of: String = folder
				b2.pressed.connect(func() -> void:
					_close_popups()
					_open_item([folder_of], name_of)
				)
				start_results.add_child(b2)
				hits += 1
	if hits == 0:
		start_results.add_child(_label("No results for \"%s\"" % q, 16))

func _toggle_start(force_open := false) -> void:
	var opening := force_open or not start_panel.visible
	_close_popups()
	if opening:
		start_search.text = ""
		_start_filter()
		_refresh_recommended()
		start_panel.visible = true
		start_panel.move_to_front()

func _power_action(act: String) -> void:
	_close_popups()
	match act:
		"sleep":
			_set_phase("lock")
		"shut":
			power_off()
		"restart":
			for w in windows.duplicate():
				_close_window(w)
			_set_phase("boot")

func _close_popups() -> void:
	if start_panel:
		start_panel.visible = false
		power_menu.visible = false
		quick_panel.visible = false
		cal_panel.visible = false
		context_menu.visible = false

func _toggle_flyout(which: String) -> void:
	var panel: Panel = quick_panel if which == "quick" else cal_panel
	var opening := not panel.visible
	_close_popups()
	if opening:
		if which == "calendar":
			var now := Time.get_datetime_dict_from_system()
			cal_month = int(now.month)
			cal_year = int(now.year)
			_fill_calendar()
		panel.visible = true
		panel.move_to_front()

func _build_flyouts() -> void:
	quick_panel = Panel.new()
	quick_panel.size = Vector2(370, 330)
	quick_panel.position = Vector2(SIZE.x - 380, SIZE.y - BAR_H - 340)
	quick_panel.visible = false
	add_child(quick_panel)
	var grid := GridContainer.new()
	grid.columns = 3
	grid.position = Vector2(16, 16)
	grid.size = Vector2(340, 160)
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 8)
	quick_panel.add_child(grid)
	for k in toggles:
		var b := Button.new()
		b.toggle_mode = true
		b.focus_mode = Control.FOCUS_NONE
		b.text = k
		b.button_pressed = toggles[k]
		b.custom_minimum_size = Vector2(106, 70)
		b.add_theme_font_size_override("font_size", 13)
		b.add_theme_stylebox_override("normal", _style(Color(0.85, 0.85, 0.9), 8))
		b.add_theme_stylebox_override("hover", _style(Color(0.8, 0.8, 0.86), 8))
		b.add_theme_stylebox_override("pressed", _style(ACCENT, 8))
		b.add_theme_stylebox_override("hover_pressed", _style(ACCENT.lightened(0.1), 8))
		for s in ["font_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color"]:
			b.add_theme_color_override(s, Color.WHITE if s.contains("pressed") else Color(0.1, 0.1, 0.15))
		var key: String = k
		b.toggled.connect(func(on: bool) -> void:
			toggles[key] = on
			if key == "Wi-Fi":
				wifi_on = on
			if key == "Night light":
				_apply_brightness()
		)
		grid.add_child(b)
	var sliders := [["Brightness", brightness], ["Volume", volume]]
	for k in 2:
		var l := _label(sliders[k][0], 14, Color(0.15, 0.15, 0.2))
		l.position = Vector2(20, 196 + k * 60)
		quick_panel.add_child(l)
		var s := HSlider.new()
		s.min_value = 0.2 if k == 0 else 0.0
		s.max_value = 1.0
		s.step = 0.05
		s.value = float(sliders[k][1])
		s.position = Vector2(20, 222 + k * 60)
		s.size = Vector2(330, 24)
		var which := k
		s.value_changed.connect(func(v: float) -> void:
			if which == 0:
				brightness = v
				_apply_brightness()
			else:
				volume = v
		)
		quick_panel.add_child(s)
	quick_panel.add_theme_stylebox_override("panel", _style(Color(0.94, 0.94, 0.97, 0.98), 12, Color(0.5, 0.5, 0.5, 0.35), 1))
	cal_panel = Panel.new()
	cal_panel.size = Vector2(360, 440)
	cal_panel.position = Vector2(SIZE.x - 370, SIZE.y - BAR_H - 450)
	cal_panel.visible = false
	cal_panel.add_theme_stylebox_override("panel", _style(Color(0.94, 0.94, 0.97, 0.98), 12, Color(0.5, 0.5, 0.5, 0.35), 1))
	add_child(cal_panel)
	context_menu = Panel.new()
	context_menu.size = Vector2(230, 230)
	context_menu.visible = false
	context_menu.add_theme_stylebox_override("panel", _style(Color(0.97, 0.97, 0.99, 0.98), 8, Color(0.5, 0.5, 0.5, 0.4), 1))
	add_child(context_menu)
	var cbox := VBoxContainer.new()
	cbox.position = Vector2(5, 5)
	cbox.size = Vector2(220, 220)
	context_menu.add_child(cbox)
	for entry in [["Refresh", "refresh"], ["New folder", "folder"], ["New text document", "text"], ["Open in Terminal", "terminal"], ["Display settings", "settings"], ["Personalize", "settings"]]:
		var b := _btn(entry[0], 15)
		b.custom_minimum_size = Vector2(210, 34)
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		for s in ["font_color", "font_hover_color", "font_pressed_color"]:
			b.add_theme_color_override(s, Color(0.1, 0.1, 0.15))
		var act: String = entry[1]
		b.pressed.connect(func() -> void:
			_close_popups()
			_desktop_action(act)
		)
		cbox.add_child(b)

func _apply_brightness() -> void:
	var dim := 1.0 - brightness
	var warm := 0.12 if toggles["Night light"] else 0.0
	screen_cover.color = Color(warm * 0.6, 0.0, 0.0, clampf(dim * 0.8 + warm, 0.0, 0.85))

func _fill_calendar() -> void:
	for c in cal_panel.get_children():
		c.queue_free()
	var months := ["January", "February", "March", "April", "May", "June", "July", "August", "September", "October", "November", "December"]
	var ink := Color(0.1, 0.1, 0.15)
	var parts: Array = _clock_words()
	var big := _label(parts[0], 40, ink)
	big.position = Vector2(20, 12)
	cal_panel.add_child(big)
	var dl := _label(parts[1], 15, Color(0.4, 0.4, 0.45))
	dl.position = Vector2(22, 66)
	cal_panel.add_child(dl)
	var head := _label("%s %d" % [months[cal_month - 1], cal_year], 17, ink)
	head.position = Vector2(22, 106)
	cal_panel.add_child(head)
	for k in 2:
		var b := _btn("<" if k == 0 else ">", 18)
		b.position = Vector2(250 + k * 50, 98)
		b.size = Vector2(44, 36)
		for s in ["font_color", "font_hover_color", "font_pressed_color"]:
			b.add_theme_color_override(s, ink)
		var step := -1 if k == 0 else 1
		b.pressed.connect(func() -> void:
			cal_month += step
			if cal_month < 1:
				cal_month = 12
				cal_year -= 1
			if cal_month > 12:
				cal_month = 1
				cal_year += 1
			_fill_calendar()
		)
		cal_panel.add_child(b)
	var days := ["Su", "Mo", "Tu", "We", "Th", "Fr", "Sa"]
	for k in 7:
		var l := _label(days[k], 14, Color(0.4, 0.4, 0.45))
		l.position = Vector2(20 + k * 46, 146)
		l.size = Vector2(46, 22)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		cal_panel.add_child(l)
	var first := Time.get_unix_time_from_datetime_dict({"year": cal_year, "month": cal_month, "day": 1, "hour": 12, "minute": 0, "second": 0})
	var start_day: int = int(Time.get_datetime_dict_from_unix_time(int(first)).weekday)
	var length: int = [31, 29 if (cal_year % 4 == 0 and (cal_year % 100 != 0 or cal_year % 400 == 0)) else 28, 31, 30, 31, 30, 31, 31, 30, 31, 30, 31][cal_month - 1]
	var today := Time.get_datetime_dict_from_system()
	for d in length:
		var slot := start_day + d
		var is_today: bool = int(today.year) == cal_year and int(today.month) == cal_month and int(today.day) == d + 1
		var cell := Label.new()
		cell.text = str(d + 1)
		cell.add_theme_font_size_override("font_size", 15)
		cell.add_theme_color_override("font_color", Color.WHITE if is_today else ink)
		cell.position = Vector2(20 + (slot % 7) * 46, 172 + (slot / 7) * 40)
		cell.size = Vector2(40, 34)
		cell.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		cell.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		if is_today:
			cell.add_theme_stylebox_override("normal", _style(ACCENT, 17))
		cal_panel.add_child(cell)

func _desktop_action(act: String) -> void:
	match act:
		"refresh":
			_refresh_icons()
		"folder", "text":
			var kids: Dictionary = _folder_at(["Desktop"])["c"]
			var base := "New folder" if act == "folder" else "New Text Document.txt"
			var n := base
			var k := 2
			while kids.has(n):
				n = "%s (%d)" % [base, k] if act == "folder" else "New Text Document (%d).txt" % k
				k += 1
			kids[n] = {"_t": "d", "c": {}} if act == "folder" else {"_t": "f", "text": ""}
			_refresh_icons()
		"terminal":
			open_app("terminal")
		"settings":
			open_app("settings")

func _build_keyboard() -> void:
	keyboard = Panel.new()
	keyboard.size = Vector2(1000, 262)
	keyboard.position = Vector2((SIZE.x - 1000.0) / 2.0, SIZE.y - BAR_H - 270.0)
	keyboard.visible = false
	keyboard.add_theme_stylebox_override("panel", _style(Color(0.88, 0.89, 0.93, 0.98), 12, Color(0.5, 0.5, 0.5, 0.5), 1))
	add_child(keyboard)
	var rows := ["1234567890", "qwertyuiop", "asdfghjkl'", "zxcvbnm,.?"]
	keys.clear()
	for r in rows.size():
		var offset: float = [0.0, 0.0, 28.0, 56.0][r]
		for k in rows[r].length():
			var ch: String = rows[r][k]
			var b := _key(ch, Vector2(14 + offset + k * 66.0, 12 + r * 52.0), Vector2(60, 46))
			b.pressed.connect(func() -> void: _type(ch))
			keys.append(b)
	var back := _key("<-", Vector2(14 + 10 * 66.0, 12), Vector2(110, 46))
	back.pressed.connect(func() -> void: _backspace())
	var enter := _key("Enter", Vector2(14 + 28.0 + 9 * 66.0, 12 + 2 * 52.0), Vector2(110, 46))
	enter.pressed.connect(func() -> void: _enter())
	var shift := _key("Shift", Vector2(14, 12 + 3 * 52.0), Vector2(110, 46))
	shift.pressed.connect(func() -> void:
		kb_shift = not kb_shift
		_kb_case()
	)
	var space := _key("space", Vector2(150, 12 + 4 * 52.0), Vector2(560, 46))
	space.pressed.connect(func() -> void: _type(" "))
	var at := _key("@", Vector2(720, 12 + 4 * 52.0), Vector2(60, 46))
	at.pressed.connect(func() -> void: _type("@"))
	var dash := _key("-", Vector2(786, 12 + 4 * 52.0), Vector2(60, 46))
	dash.pressed.connect(func() -> void: _type("-"))
	var colon := _key(":", Vector2(852, 12 + 4 * 52.0), Vector2(60, 46))
	colon.pressed.connect(func() -> void: _type(":"))
	var hide := _key("Hide", Vector2(14, 12 + 4 * 52.0), Vector2(110, 46))
	hide.pressed.connect(func() -> void: keyboard.visible = false)

func _key(words: String, at: Vector2, s: Vector2) -> Button:
	var b := Button.new()
	b.text = words
	b.focus_mode = Control.FOCUS_NONE
	b.position = at
	b.size = s
	b.add_theme_font_size_override("font_size", 20)
	b.add_theme_stylebox_override("normal", _style(Color.WHITE, 6, Color(0.7, 0.7, 0.75), 1))
	b.add_theme_stylebox_override("hover", _style(Color(0.9, 0.94, 1.0), 6, ACCENT, 1))
	b.add_theme_stylebox_override("pressed", _style(Color(0.7, 0.8, 0.95), 6))
	for s2 in ["font_color", "font_hover_color", "font_pressed_color"]:
		b.add_theme_color_override(s2, Color.BLACK)
	keyboard.add_child(b)
	return b

func _kb_case() -> void:
	for b in keys:
		var t: String = b.text
		if t.length() == 1 and t >= "a" and t <= "z" or t.length() == 1 and t >= "A" and t <= "Z":
			b.text = t.to_upper() if kb_shift else t.to_lower()

func _type(ch: String) -> void:
	if kb_target == null or not is_instance_valid(kb_target):
		return
	var out := ch.to_upper() if kb_shift else ch
	if kb_target is LineEdit:
		(kb_target as LineEdit).insert_text_at_caret(out)
		(kb_target as LineEdit).text_changed.emit((kb_target as LineEdit).text)
	elif kb_target is TextEdit:
		(kb_target as TextEdit).insert_text_at_caret(out)
	if kb_shift:
		kb_shift = false
		_kb_case()

func _backspace() -> void:
	if kb_target == null or not is_instance_valid(kb_target):
		return
	if kb_target is LineEdit:
		var le := kb_target as LineEdit
		var pos := le.caret_column
		if pos > 0:
			le.text = le.text.erase(pos - 1, 1)
			le.caret_column = pos - 1
			le.text_changed.emit(le.text)
	elif kb_target is TextEdit:
		(kb_target as TextEdit).backspace()

func _enter() -> void:
	if kb_target == null or not is_instance_valid(kb_target):
		return
	if kb_target is LineEdit:
		(kb_target as LineEdit).text_submitted.emit((kb_target as LineEdit).text)
	elif kb_target is TextEdit:
		(kb_target as TextEdit).insert_text_at_caret("\n")

# ---------- windows ----------

func open_app(app: String, arg: Variant = null) -> Dictionary:
	if not built or phase != "desktop":
		return {}
	var info: Array = APPS[app]
	var sizes := {"calc": Vector2(340, 500), "mines": Vector2(400, 480), "clock": Vector2(520, 420), "settings": Vector2(860, 520),
		"paint": Vector2(840, 520), "terminal": Vector2(760, 420), "taskmgr": Vector2(640, 420), "notepad": Vector2(640, 440),
		"explorer": Vector2(860, 500), "edge": Vector2(940, 540)}
	var win := _make_window(app, info[0], info[1], sizes.get(app, Vector2(700, 440)))
	match app:
		"explorer": _app_explorer(win, arg if arg is Array else ["Documents"])
		"edge": _app_edge(win)
		"notepad": _app_notepad(win, arg if arg is Dictionary else {})
		"calc": _app_calc(win)
		"paint": _app_paint(win)
		"settings": _app_settings(win)
		"terminal": _app_terminal(win)
		"mines": _app_mines(win)
		"clock": _app_clock(win)
		"taskmgr": _app_taskmgr(win)
	return win

func _make_window(app: String, title: String, icon: String, win_size: Vector2) -> Dictionary:
	var frame := Panel.new()
	frame.size = win_size
	frame.position = next_pos
	next_pos += Vector2(34, 30)
	if next_pos.x > 420 or next_pos.y > 200:
		next_pos = Vector2(90, 40)
	frame.add_theme_stylebox_override("panel", _style(_surface(), 10, Color(0.4, 0.4, 0.45, 0.6), 1))
	win_layer.add_child(frame)
	var head := Panel.new()
	head.size = Vector2(win_size.x, 38)
	head.add_theme_stylebox_override("panel", _style(Color(0.2, 0.2, 0.24) if dark else Color(0.9, 0.92, 0.97), 10))
	frame.add_child(head)
	var ic := _icon(icon, 20.0)
	ic.position = Vector2(12, 9)
	ic.size = Vector2(20, 20)
	head.add_child(ic)
	var tl := _label(title, 14)
	tl.position = Vector2(42, 9)
	head.add_child(tl)
	var body := Control.new()
	body.position = Vector2(0, 38)
	body.size = Vector2(win_size.x, win_size.y - 38)
	body.clip_contents = true
	frame.add_child(body)
	var entry := {"node": frame, "app": app, "title": title, "head": head, "title_label": tl, "min": false, "max": false, "rect": Rect2(), "body": body, "state": {}}
	# minimise, maximise and close
	var close_b := _btn("X", 15)
	close_b.position = Vector2(win_size.x - 46, 0)
	close_b.size = Vector2(46, 38)
	close_b.add_theme_stylebox_override("hover", _style(Color(0.85, 0.15, 0.15), 8))
	close_b.pressed.connect(func() -> void: _close_window(entry))
	head.add_child(close_b)
	var max_b := _btn("[]", 14)
	max_b.position = Vector2(win_size.x - 92, 0)
	max_b.size = Vector2(46, 38)
	max_b.pressed.connect(func() -> void: _toggle_max(entry))
	head.add_child(max_b)
	var min_b := _btn("_", 16)
	min_b.position = Vector2(win_size.x - 138, 0)
	min_b.size = Vector2(46, 38)
	min_b.pressed.connect(func() -> void: _minimize_window(entry))
	head.add_child(min_b)
	entry["buttons"] = [close_b, max_b, min_b]
	head.gui_input.connect(func(e: InputEvent) -> void:
		if e is InputEventMouseMotion and (e.button_mask & MOUSE_BUTTON_MASK_LEFT) != 0 and not entry.max:
			frame.position += (e as InputEventMouseMotion).relative
			frame.position = Vector2(clampf(frame.position.x, -frame.size.x + 140.0, SIZE.x - 60.0), clampf(frame.position.y, 0.0, SIZE.y - BAR_H - 38.0))
		elif e is InputEventMouseButton and e.pressed and e.double_click:
			_toggle_max(entry)
	)
	windows.append(entry)
	_close_popups()
	_raise(entry)
	return entry

func _raise(w: Dictionary) -> void:
	focus_win = w
	(w.node as Control).move_to_front()
	for other in windows:
		(other.head as Panel).modulate = Color.WHITE if other == w else Color(0.9, 0.9, 0.9)
	_rebuild_bar()

func _close_window(w: Dictionary) -> void:
	windows.erase(w)
	if is_instance_valid(w.node):
		(w.node as Node).queue_free()
	if focus_win == w:
		focus_win = {}
		for k in range(windows.size() - 1, -1, -1):
			if not windows[k].min:
				_raise(windows[k])
				break
	if kb_target != null and not is_instance_valid(kb_target):
		keyboard.visible = false
	_rebuild_bar()

func _minimize_window(w: Dictionary) -> void:
	w.min = true
	(w.node as Control).visible = false
	if focus_win == w:
		focus_win = {}
	_rebuild_bar()

func _restore_window(w: Dictionary) -> void:
	w.min = false
	(w.node as Control).visible = true
	_raise(w)

func _toggle_max(w: Dictionary) -> void:
	var frame: Panel = w.node
	var head: Panel = w.head
	var body: Control = w.body
	if not w.max:
		w.rect = Rect2(frame.position, frame.size)
		frame.position = Vector2.ZERO
		frame.size = Vector2(SIZE.x, SIZE.y - BAR_H)
	else:
		var r: Rect2 = w.rect
		frame.position = r.position
		frame.size = r.size
	w.max = not w.max
	head.size = Vector2(frame.size.x, 38)
	body.size = Vector2(frame.size.x, frame.size.y - 38)
	var btns: Array = w.buttons
	for k in 3:
		(btns[k] as Control).position.x = frame.size.x - 46.0 - k * 46.0

func _set_title(w: Dictionary, words: String) -> void:
	w.title = words
	(w.title_label as Label).text = words

# ---------- File Explorer ----------

func _open_item(path: Array, item_name: String) -> void:
	var node := _folder_at(path)
	if node.is_empty():
		return
	var kids: Dictionary = node["c"]
	if not kids.has(item_name):
		return
	var item: Dictionary = kids[item_name]
	match item["_t"]:
		"d":
			open_app("explorer", path + [item_name])
		"f":
			open_app("notepad", {"path": path, "name": item_name, "text": item["text"]})
		"i":
			_open_picture(item_name, float(item["hue"]))

func _open_picture(picture_name: String, hue: float) -> void:
	var w := _make_window("explorer", picture_name + " - Photos", "image", Vector2(640, 440))
	var body: Control = w.body
	var art := Control.new()
	art.size = body.size
	body.add_child(art)
	art.draw.connect(func() -> void:
		for k in 20:
			var f := float(k) / 19.0
			art.draw_rect(Rect2(0, art.size.y * k / 20.0, art.size.x, art.size.y / 20.0 + 1.0), Color.from_hsv(hue, 0.5 - f * 0.25, 0.95 - f * 0.45))
		art.draw_circle(Vector2(art.size.x * 0.7, art.size.y * 0.3), 46.0, Color.from_hsv(fmod(hue + 0.1, 1.0), 0.3, 1.0))
		art.draw_colored_polygon(PackedVector2Array([Vector2(0, art.size.y), Vector2(art.size.x * 0.3, art.size.y * 0.55), Vector2(art.size.x * 0.55, art.size.y * 0.85), Vector2(art.size.x * 0.8, art.size.y * 0.6), Vector2(art.size.x, art.size.y)]), Color.from_hsv(hue, 0.6, 0.3))
	)

func _app_explorer(w: Dictionary, start_path: Array) -> void:
	var body: Control = w.body
	var st: Dictionary = w.state
	st["path"] = start_path.duplicate()
	st["history"] = []
	st["picked"] = ""
	var bar_top := Panel.new()
	bar_top.size = Vector2(body.size.x, 46)
	bar_top.add_theme_stylebox_override("panel", _style(_surface().darkened(0.04), 0))
	body.add_child(bar_top)
	var back := _btn("", 14)
	back.position = Vector2(6, 5)
	back.size = Vector2(38, 36)
	var bi := _icon("back", 20.0, _ink())
	bi.position = Vector2(9, 8)
	bi.size = Vector2(20, 20)
	back.add_child(bi)
	bar_top.add_child(back)
	var up := _btn("", 14)
	up.position = Vector2(46, 5)
	up.size = Vector2(38, 36)
	var ui := _icon("up", 20.0, _ink())
	ui.position = Vector2(9, 8)
	ui.size = Vector2(20, 20)
	up.add_child(ui)
	bar_top.add_child(up)
	var address := _label("", 15)
	address.position = Vector2(96, 12)
	bar_top.add_child(address)
	var new_folder := _btn("+ Folder", 14, false)
	new_folder.position = Vector2(body.size.x - 340, 6)
	new_folder.size = Vector2(100, 34)
	bar_top.add_child(new_folder)
	var del := _btn("Delete", 14, false)
	del.position = Vector2(body.size.x - 232, 6)
	del.size = Vector2(80, 34)
	bar_top.add_child(del)
	var empty := _btn("Empty bin", 14, false)
	empty.position = Vector2(body.size.x - 144, 6)
	empty.size = Vector2(130, 34)
	bar_top.add_child(empty)
	var nav := VBoxContainer.new()
	nav.position = Vector2(8, 54)
	nav.size = Vector2(180, body.size.y - 60)
	body.add_child(nav)
	var scroll := ScrollContainer.new()
	scroll.position = Vector2(196, 54)
	scroll.size = Vector2(body.size.x - 204, body.size.y - 60)
	body.add_child(scroll)
	var list := VBoxContainer.new()
	list.custom_minimum_size = Vector2(body.size.x - 230, 0)
	scroll.add_child(list)
	var refresh := func() -> void:
		var path: Array = st["path"]
		address.text = "  >  ".join(["This PC"] + path)
		for c in list.get_children():
			c.queue_free()
		var node := _folder_at(path)
		var kids: Dictionary = node["c"]
		if kids.is_empty():
			list.add_child(_label("This folder is empty.", 15, Color(0.5, 0.5, 0.55)))
		var names := kids.keys()
		names.sort_custom(func(a: String, b: String) -> bool:
			var da: bool = (kids[a] as Dictionary)["_t"] == "d"
			var db: bool = (kids[b] as Dictionary)["_t"] == "d"
			if da != db:
				return da
			return a.naturalnocasecmp_to(b) < 0
		)
		for n in names:
			var item: Dictionary = kids[n]
			var row := _btn("", 15)
			row.custom_minimum_size = Vector2(body.size.x - 240, 38)
			row.alignment = HORIZONTAL_ALIGNMENT_LEFT
			var kind := "folder" if item["_t"] == "d" else ("image" if item["_t"] == "i" else "file")
			var ic := _icon(kind, 26.0)
			ic.position = Vector2(10, 6)
			ic.size = Vector2(26, 26)
			row.add_child(ic)
			var nl := _label(n, 15)
			nl.position = Vector2(48, 8)
			row.add_child(nl)
			var kl := _label("File folder" if item["_t"] == "d" else ("PNG image" if item["_t"] == "i" else "Text document"), 13, Color(0.5, 0.5, 0.55))
			kl.position = Vector2(row.custom_minimum_size.x - 230, 10)
			row.add_child(kl)
			if st["picked"] == n:
				row.add_theme_stylebox_override("normal", _style(Color(0.0, 0.47, 0.84, 0.25), 5))
			var item_name: String = n
			row.pressed.connect(func() -> void:
				if st["picked"] == item_name:
					_open_item(st["path"], item_name)
				else:
					st["picked"] = item_name
					st["refresh"].call()
			)
			list.add_child(row)
	st["refresh"] = refresh
	var go := func(p: Array) -> void:
		var hist: Array = st["history"]
		hist.append(st["path"])
		st["path"] = p
		st["picked"] = ""
		refresh.call()
		_set_title(w, (p[p.size() - 1] if not p.is_empty() else "This PC") + " - File Explorer")
	for entry in [["Desktop", ["Desktop"]], ["Documents", ["Documents"]], ["Downloads", ["Downloads"]], ["Pictures", ["Pictures"]], ["School Work", ["School Work"]], ["Recycle Bin", ["Recycle Bin"]]]:
		var b := _btn("   " + entry[0], 15)
		b.custom_minimum_size = Vector2(176, 36)
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		var target: Array = entry[1]
		b.pressed.connect(func() -> void: go.call(target))
		nav.add_child(b)
	back.pressed.connect(func() -> void:
		var hist: Array = st["history"]
		if not hist.is_empty():
			st["path"] = hist.pop_back()
			st["picked"] = ""
			refresh.call()
	)
	up.pressed.connect(func() -> void:
		var p: Array = st["path"]
		if p.size() > 1:
			go.call(p.slice(0, p.size() - 1))
	)
	new_folder.pressed.connect(func() -> void:
		var kids: Dictionary = _folder_at(st["path"])["c"]
		var n := "New folder"
		var k := 2
		while kids.has(n):
			n = "New folder (%d)" % k
			k += 1
		kids[n] = {"_t": "d", "c": {}}
		refresh.call()
	)
	del.pressed.connect(func() -> void:
		var picked: String = st["picked"]
		var path: Array = st["path"]
		var kids: Dictionary = _folder_at(path)["c"]
		if picked == "" or not kids.has(picked):
			return
		if path == ["Recycle Bin"]:
			kids.erase(picked)
		else:
			var bin: Dictionary = _folder_at(["Recycle Bin"])["c"]
			var target_name := picked
			while bin.has(target_name):
				target_name += "_"
			bin[target_name] = kids[picked]
			kids.erase(picked)
		st["picked"] = ""
		refresh.call()
	)
	empty.pressed.connect(func() -> void:
		(_folder_at(["Recycle Bin"])["c"] as Dictionary).clear()
		refresh.call()
	)
	_set_title(w, (start_path[start_path.size() - 1] if not start_path.is_empty() else "This PC") + " - File Explorer")
	refresh.call()

# ---------- Notepad ----------

func _app_notepad(w: Dictionary, file: Dictionary) -> void:
	var body: Control = w.body
	var st: Dictionary = w.state
	st["path"] = file.get("path", ["Documents"])
	st["file"] = file.get("name", "Untitled.txt")
	var top := Panel.new()
	top.size = Vector2(body.size.x, 42)
	top.add_theme_stylebox_override("panel", _style(_surface().darkened(0.04), 0))
	body.add_child(top)
	var name_edit := LineEdit.new()
	name_edit.text = st["file"]
	name_edit.position = Vector2(8, 5)
	name_edit.size = Vector2(240, 32)
	top.add_child(name_edit)
	_field(name_edit)
	var save := _accent_btn("Save", 15)
	save.position = Vector2(258, 5)
	save.size = Vector2(80, 32)
	top.add_child(save)
	var fresh := _btn("New", 15, false)
	fresh.position = Vector2(346, 5)
	fresh.size = Vector2(70, 32)
	top.add_child(fresh)
	var status := _label("", 13, Color(0.4, 0.4, 0.45))
	status.position = Vector2(430, 12)
	top.add_child(status)
	var edit := TextEdit.new()
	edit.position = Vector2(0, 42)
	edit.size = Vector2(body.size.x, body.size.y - 42)
	edit.text = file.get("text", "")
	edit.add_theme_font_size_override("font_size", 17)
	body.add_child(edit)
	_field(edit)
	save.pressed.connect(func() -> void:
		var n := name_edit.text.strip_edges()
		if n == "":
			n = "Untitled.txt"
		if not n.contains("."):
			n += ".txt"
		var kids: Dictionary = _folder_at(["Documents"])["c"]
		kids[n] = {"_t": "f", "text": edit.text}
		st["file"] = n
		name_edit.text = n
		status.text = "Saved to Documents"
		_set_title(w, n + " - Notepad")
	)
	fresh.pressed.connect(func() -> void:
		edit.text = ""
		name_edit.text = "Untitled.txt"
		status.text = ""
		_set_title(w, "Untitled.txt - Notepad")
	)
	_set_title(w, st["file"] + " - Notepad")

# ---------- Calculator ----------

func _app_calc(w: Dictionary) -> void:
	var body: Control = w.body
	var st := {"acc": 0.0, "op": "", "entry": "0", "fresh": true, "history": ""}
	var shown := _label("0", 44)
	shown.position = Vector2(10, 40)
	shown.size = Vector2(body.size.x - 20, 60)
	shown.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	body.add_child(shown)
	var hist := _label("", 15, Color(0.5, 0.5, 0.55))
	hist.position = Vector2(10, 12)
	hist.size = Vector2(body.size.x - 20, 24)
	hist.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	body.add_child(hist)
	var fmt := func(v: float) -> String:
		if absf(v) < 1e15 and v == floorf(v):
			return str(int(v))
		return str(snappedf(v, 0.0000001))
	var apply := func() -> void:
		var cur := float(st["entry"])
		var a: float = st["acc"]
		match st["op"]:
			"+": a += cur
			"-": a -= cur
			"x": a *= cur
			"/": a = a / cur if cur != 0.0 else INF
			_: a = cur
		st["acc"] = a
	var press := func(k: String) -> void:
		if k.is_valid_int() or k == ".":
			if st["fresh"]:
				st["entry"] = "0." if k == "." else k
				st["fresh"] = false
			elif k == "." and (st["entry"] as String).contains("."):
				pass
			else:
				st["entry"] = (st["entry"] as String) + k if st["entry"] != "0" or k == "." else k
		elif k in ["+", "-", "x", "/"]:
			if not st["fresh"] or st["op"] == "":
				apply.call()
			st["op"] = k
			st["fresh"] = true
			hist.text = "%s %s" % [fmt.call(st["acc"]), k]
			st["entry"] = fmt.call(st["acc"])
		elif k == "=":
			apply.call()
			hist.text = ""
			st["op"] = ""
			st["entry"] = fmt.call(st["acc"]) if is_finite(st["acc"]) else "Cannot divide by zero"
			st["fresh"] = true
		elif k == "C":
			st["acc"] = 0.0
			st["op"] = ""
			st["entry"] = "0"
			st["fresh"] = true
			hist.text = ""
		elif k == "CE":
			st["entry"] = "0"
			st["fresh"] = true
		elif k == "<-":
			var e: String = st["entry"]
			st["entry"] = e.substr(0, e.length() - 1) if e.length() > 1 and not st["fresh"] else "0"
		elif k == "+/-":
			var cur := float(st["entry"]) * -1.0
			st["entry"] = fmt.call(cur)
		elif k == "1/x":
			var cur2 := float(st["entry"])
			st["entry"] = fmt.call(1.0 / cur2) if cur2 != 0.0 else "Cannot divide by zero"
			st["fresh"] = true
		elif k == "x2":
			var cur3 := float(st["entry"])
			st["entry"] = fmt.call(cur3 * cur3)
			st["fresh"] = true
		elif k == "sqrt":
			var cur4 := float(st["entry"])
			st["entry"] = fmt.call(sqrt(cur4)) if cur4 >= 0.0 else "Invalid input"
			st["fresh"] = true
		elif k == "%":
			st["entry"] = fmt.call(float(st["acc"]) * float(st["entry"]) / 100.0)
		shown.text = st["entry"]
		shown.add_theme_font_size_override("font_size", 44 if (st["entry"] as String).length() < 12 else 26)
	st["press"] = press
	var layout := [["%", "CE", "C", "<-"], ["1/x", "x2", "sqrt", "/"], ["7", "8", "9", "x"], ["4", "5", "6", "-"], ["1", "2", "3", "+"], ["+/-", "0", ".", "="]]
	for r in layout.size():
		for c in 4:
			var k: String = layout[r][c]
			var b := _btn(k.replace("x2", "x\u00b2").replace("sqrt", "\u221a"), 19, false)
			b.position = Vector2(6 + c * 82.0, 110 + r * 64.0)
			b.size = Vector2(78, 60)
			if k == "=":
				b = _accent_btn("=", 22)
				b.position = Vector2(6 + c * 82.0, 110 + r * 64.0)
				b.size = Vector2(78, 60)
			elif k.is_valid_int() or k == ".":
				b.add_theme_stylebox_override("normal", _style(Color(0.3, 0.3, 0.34) if dark else Color.WHITE, 6, Color(0.8, 0.8, 0.85), 1))
			var key := k
			b.pressed.connect(func() -> void: press.call(key))
			body.add_child(b)
	w.state = st

# ---------- Paint ----------

class PaintCanvas extends Control:
	var strokes: Array = []
	var colour := Color.BLACK
	var thickness := 6.0
	var eraser := false
	func _gui_input(e: InputEvent) -> void:
		if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
			if e.pressed:
				strokes.append({"pts": PackedVector2Array([e.position]), "c": Color.WHITE if eraser else colour, "w": thickness * (2.0 if eraser else 1.0)})
				queue_redraw()
		elif e is InputEventMouseMotion and (e.button_mask & MOUSE_BUTTON_MASK_LEFT) != 0 and not strokes.is_empty():
			var s: Dictionary = strokes[strokes.size() - 1]
			(s["pts"] as PackedVector2Array).append(e.position)
			queue_redraw()
	func _draw() -> void:
		draw_rect(Rect2(Vector2.ZERO, size), Color.WHITE)
		for s in strokes:
			var pts: PackedVector2Array = s["pts"]
			var c: Color = s["c"]
			var wd: float = s["w"]
			if pts.size() == 1:
				draw_circle(pts[0], wd / 2.0, c)
			else:
				draw_polyline(pts, c, wd, true)
				draw_circle(pts[0], wd / 2.0, c)
				draw_circle(pts[pts.size() - 1], wd / 2.0, c)

func _app_paint(w: Dictionary) -> void:
	var body: Control = w.body
	var tools := Panel.new()
	tools.size = Vector2(body.size.x, 56)
	tools.add_theme_stylebox_override("panel", _style(_surface().darkened(0.04), 0))
	body.add_child(tools)
	var canvas := PaintCanvas.new()
	canvas.position = Vector2(0, 56)
	canvas.size = Vector2(body.size.x, body.size.y - 56)
	canvas.clip_contents = true
	body.add_child(canvas)
	w.state["canvas"] = canvas
	var palette := [Color.BLACK, Color(0.5, 0.5, 0.5), Color(0.9, 0.15, 0.15), Color(1.0, 0.55, 0.1), Color(1.0, 0.9, 0.1), Color(0.2, 0.75, 0.3), Color(0.1, 0.7, 0.8), Color(0.15, 0.35, 0.95), Color(0.6, 0.25, 0.85), Color(0.95, 0.4, 0.7), Color(0.45, 0.28, 0.12), Color.WHITE]
	for k in palette.size():
		var sw := Button.new()
		sw.focus_mode = Control.FOCUS_NONE
		sw.position = Vector2(10 + k * 36.0, 10)
		sw.size = Vector2(32, 32)
		var col: Color = palette[k]
		sw.add_theme_stylebox_override("normal", _style(col, 16, Color(0.4, 0.4, 0.45), 1))
		sw.add_theme_stylebox_override("hover", _style(col, 16, ACCENT, 3))
		sw.add_theme_stylebox_override("pressed", _style(col, 16, ACCENT, 3))
		sw.pressed.connect(func() -> void:
			canvas.colour = col
			canvas.eraser = false
		)
		tools.add_child(sw)
	var slider := HSlider.new()
	slider.min_value = 2.0
	slider.max_value = 40.0
	slider.value = 6.0
	slider.position = Vector2(460, 18)
	slider.size = Vector2(120, 24)
	slider.value_changed.connect(func(v: float) -> void: canvas.thickness = v)
	tools.add_child(slider)
	var eraser := _btn("Eraser", 14, false)
	eraser.position = Vector2(600, 10)
	eraser.size = Vector2(80, 36)
	eraser.pressed.connect(func() -> void: canvas.eraser = true)
	tools.add_child(eraser)
	var clear := _btn("Clear", 14, false)
	clear.position = Vector2(690, 10)
	clear.size = Vector2(70, 36)
	clear.pressed.connect(func() -> void:
		canvas.strokes.clear()
		canvas.queue_redraw()
	)
	tools.add_child(clear)
	_set_title(w, "Untitled - Paint")

# ---------- Settings ----------

func _app_settings(w: Dictionary) -> void:
	var body: Control = w.body
	var side := Panel.new()
	side.size = Vector2(220, body.size.y)
	side.add_theme_stylebox_override("panel", _style(_surface().darkened(0.04), 0))
	body.add_child(side)
	var page := Control.new()
	page.position = Vector2(236, 10)
	page.size = Vector2(body.size.x - 250, body.size.y - 20)
	body.add_child(page)
	var holder := {}
	holder["show"] = func(which: String) -> void:
		for c in page.get_children():
			c.queue_free()
		var title := _label(which, 28)
		title.position = Vector2(0, 0)
		page.add_child(title)
		match which:
			"System":
				var rows := [["Display", "Built in monitor, 1280 x 720"], ["Sound", "Speakers (school lab)"], ["Notifications", "Alerts from apps and system"], ["Storage", "Network drive: shared by every lab PC"]]
				for k in rows.size():
					var p := _rounded(page, Rect2(0, 56 + k * 66.0, page.size.x, 58), _surface().lightened(0.04) if not dark else _surface().lightened(0.08), 8, Color(0.5, 0.5, 0.55, 0.3), 1)
					var a := _label(rows[k][0], 16)
					a.position = Vector2(16, 8)
					p.add_child(a)
					var b := _label(rows[k][1], 13, Color(0.5, 0.5, 0.55))
					b.position = Vector2(16, 32)
					p.add_child(b)
				var bl := _label("Brightness", 16)
				bl.position = Vector2(0, 330)
				page.add_child(bl)
				var s := HSlider.new()
				s.min_value = 0.2
				s.max_value = 1.0
				s.step = 0.05
				s.value = brightness
				s.position = Vector2(0, 360)
				s.size = Vector2(380, 24)
				s.value_changed.connect(func(v: float) -> void:
					brightness = v
					_apply_brightness()
				)
				page.add_child(s)
			"Personalization":
				var cl := _label("Choose your background", 16)
				cl.position = Vector2(0, 52)
				page.add_child(cl)
				for k in THEMES.size():
					var tile := Button.new()
					tile.focus_mode = Control.FOCUS_NONE
					tile.position = Vector2(k * 150.0, 86)
					tile.size = Vector2(140, 90)
					var dc: Color = THEMES[k][1]
					var lc: Color = THEMES[k][2]
					var sbox := StyleBoxFlat.new()
					sbox.bg_color = dc.lerp(lc, 0.45)
					sbox.set_corner_radius_all(8)
					sbox.border_color = ACCENT if k == theme_at else Color(0.5, 0.5, 0.55)
					sbox.set_border_width_all(4 if k == theme_at else 1)
					for st_name in ["normal", "hover", "pressed"]:
						tile.add_theme_stylebox_override(st_name, sbox)
					tile.text = THEMES[k][0]
					tile.add_theme_color_override("font_color", Color.WHITE)
					var idx := k
					tile.pressed.connect(func() -> void:
						theme_at = idx
						_apply_theme()
						_refresh_icons()
						holder["show"].call("Personalization")
					)
					page.add_child(tile)
				var ml := _label("Choose your mode", 16)
				ml.position = Vector2(0, 210)
				page.add_child(ml)
				for k in 2:
					var mb := _accent_btn("Light" if k == 0 else "Dark", 16) if (k == 1) == dark else _btn("Light" if k == 0 else "Dark", 16, false)
					mb.position = Vector2(k * 130.0, 244)
					mb.size = Vector2(120, 42)
					var want_dark := k == 1
					mb.pressed.connect(func() -> void:
						_set_dark(want_dark)
					)
					page.add_child(mb)
			"Time & language":
				var tl := _label(_clock_words()[0], 54)
				tl.position = Vector2(0, 60)
				page.add_child(tl)
				var dl := _label(_clock_words()[1], 18, Color(0.5, 0.5, 0.55))
				dl.position = Vector2(0, 140)
				page.add_child(dl)
				var hb := _btn("Use 24-hour clock: %s" % ("On" if h24 else "Off"), 16, false)
				hb.position = Vector2(0, 190)
				hb.size = Vector2(260, 42)
				hb.pressed.connect(func() -> void:
					h24 = not h24
					holder["show"].call("Time & language")
				)
				page.add_child(hb)
			"About":
				var lines := ["Device name        %s" % pc_name, "Edition            Windows 11 Pro (fan made)", "Version            23H2 - Claude Tag school lab", "Processor          Imaginary Quest chip", "Installed RAM      16.0 GB (pretend)", "", "This is a fan made imitation of the Windows 11", "look and feel, written for the Claude Tag game.", "It is not real Windows and not made by Microsoft."]
				var box := _label("\n".join(lines), 16)
				box.position = Vector2(0, 60)
				page.add_child(box)
	var items := ["System", "Personalization", "Time & language", "About"]
	var head := _label("Settings", 26)
	head.position = Vector2(16, 12)
	side.add_child(head)
	for k in items.size():
		var b := _btn("   " + items[k], 16)
		b.position = Vector2(8, 70 + k * 46.0)
		b.size = Vector2(204, 40)
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		var which: String = items[k]
		b.pressed.connect(func() -> void: holder["show"].call(which))
		side.add_child(b)
	holder["show"].call("System")
	_set_title(w, "Settings")

func _set_dark(on: bool) -> void:
	dark = on
	_apply_theme()
	for w in windows:
		(w.node as Panel).add_theme_stylebox_override("panel", _style(_surface(), 10, Color(0.4, 0.4, 0.45, 0.6), 1))
	_refresh_icons()

# ---------- Terminal ----------

func _app_terminal(w: Dictionary) -> void:
	var body: Control = w.body
	var back := ColorRect.new()
	back.color = Color(0.05, 0.05, 0.07)
	back.size = body.size
	body.add_child(back)
	var out := RichTextLabel.new()
	out.bbcode_enabled = false
	out.scroll_following = true
	out.position = Vector2(8, 4)
	out.size = Vector2(body.size.x - 16, body.size.y - 52)
	out.add_theme_font_size_override("normal_font_size", 16)
	out.add_theme_color_override("default_color", Color(0.85, 0.9, 0.85))
	out.text = "Windows Terminal (fan made)\nType help for a list of commands.\n\n"
	body.add_child(out)
	var line := LineEdit.new()
	line.position = Vector2(8, body.size.y - 44)
	line.size = Vector2(body.size.x - 16, 36)
	line.placeholder_text = "type a command and press Enter"
	body.add_child(line)
	_field(line)
	var st := {"cwd": []}
	line.text_submitted.connect(func(command: String) -> void:
		var cwd: Array = st["cwd"]
		var prompt := "C:\\Users\\Student%s>" % ("\\" + "\\".join(cwd) if not cwd.is_empty() else "")
		out.text += prompt + command + "\n"
		line.text = ""
		var words := command.strip_edges().split(" ", false)
		if words.is_empty():
			return
		var cmd := words[0].to_lower()
		var rest := " ".join(words.slice(1))
		match cmd:
			"help":
				out.text += "help  dir  cd  type  echo  cls  date  time  ver  whoami  hostname  mkdir  exit\n"
			"dir":
				var kids: Dictionary = _folder_at(cwd)["c"]
				for n in kids:
					out.text += "%s  %s\n" % ["<DIR> " if (kids[n] as Dictionary)["_t"] == "d" else "      ", n]
				out.text += "%d item(s)\n" % kids.size()
			"cd":
				if rest == "..":
					if not cwd.is_empty():
						cwd.pop_back()
				elif rest == "" or rest == "\\":
					cwd.clear()
				else:
					var kids2: Dictionary = _folder_at(cwd)["c"]
					if kids2.has(rest) and (kids2[rest] as Dictionary)["_t"] == "d":
						cwd.append(rest)
					else:
						out.text += "The system cannot find the path specified.\n"
			"type":
				var kids3: Dictionary = _folder_at(cwd)["c"]
				if kids3.has(rest) and (kids3[rest] as Dictionary)["_t"] == "f":
					out.text += (kids3[rest] as Dictionary)["text"] + "\n"
				else:
					out.text += "The system cannot find the file specified.\n"
			"mkdir":
				if rest != "":
					(_folder_at(cwd)["c"] as Dictionary)[rest] = {"_t": "d", "c": {}}
			"echo":
				out.text += rest + "\n"
			"cls":
				out.text = ""
			"date":
				out.text += "%s\n" % _clock_words()[2]
			"time":
				out.text += "%s\n" % _clock_words()[0]
			"ver":
				out.text += "Microsoft Windows [Version 10.0.22631] (fan made imitation)\n"
			"whoami":
				out.text += "claude-tag\\student\n"
			"hostname":
				out.text += pc_name + "\n"
			"exit":
				_close_window(w)
			_:
				out.text += "'%s' is not recognized as an internal or external command,\noperable program or batch file.\n" % cmd
	)
	_set_title(w, "Terminal")

# ---------- Minesweeper ----------

func _app_mines(w: Dictionary) -> void:
	var body: Control = w.body
	var n := 9
	var mines := 10
	var st := {"grid": [], "open": [], "flag": [], "over": false, "won": false, "started": false, "time": 0.0, "flag_mode": false}
	var cells: Array = []
	var info := _label("", 18)
	info.position = Vector2(14, 10)
	info.size = Vector2(240, 30)
	body.add_child(info)
	var face := _btn(":)", 20, false)
	face.position = Vector2(body.size.x - 104, 8)
	face.size = Vector2(46, 36)
	body.add_child(face)
	var flagger := _btn("Flag: off", 14, false)
	flagger.position = Vector2(body.size.x - 190, 8)
	flagger.size = Vector2(80, 36)
	body.add_child(flagger)
	var update := func() -> void:
		var left: int = mines - (st["flag"] as Array).count(true)
		info.text = "Mines %02d    Time %03d" % [left, int(st["time"])]
		for i in n * n:
			var b: Button = cells[i]
			var shown_open: bool = st["open"][i]
			var v: int = st["grid"][i]
			if shown_open:
				b.text = "" if v == 0 else ("*" if v < 0 else str(v))
				b.add_theme_stylebox_override("normal", _style(Color(0.85, 0.86, 0.9) if not (v < 0) else Color(0.9, 0.3, 0.3), 3))
				var cols := [Color.BLACK, Color(0.1, 0.2, 0.9), Color(0.1, 0.55, 0.1), Color(0.9, 0.1, 0.1), Color(0.1, 0.1, 0.5), Color(0.5, 0.1, 0.1), Color(0.1, 0.5, 0.5), Color.BLACK, Color.GRAY]
				var tint: Color = cols[clampi(v, 0, 8)]
				for sn in ["font_color", "font_hover_color", "font_pressed_color"]:
					b.add_theme_color_override(sn, tint)
			else:
				b.text = "F" if st["flag"][i] else ""
				b.add_theme_stylebox_override("normal", _style(Color(0.35, 0.55, 0.9) if not dark else Color(0.3, 0.4, 0.6), 3))
				for sn in ["font_color", "font_hover_color", "font_pressed_color"]:
					b.add_theme_color_override(sn, Color(0.9, 0.1, 0.1))
		face.text = ":(" if st["over"] and not st["won"] else (":D" if st["won"] else ":)")
	var reset := func() -> void:
		st["grid"] = []
		st["open"] = []
		st["flag"] = []
		for i in n * n:
			(st["grid"] as Array).append(0)
			(st["open"] as Array).append(false)
			(st["flag"] as Array).append(false)
		st["over"] = false
		st["won"] = false
		st["started"] = false
		st["time"] = 0.0
		update.call()
	var neighbours := func(i: int) -> Array:
		var out: Array = []
		var x := i % n
		var y := i / n
		for dy in [-1, 0, 1]:
			for dx in [-1, 0, 1]:
				if (dx != 0 or dy != 0) and x + dx >= 0 and x + dx < n and y + dy >= 0 and y + dy < n:
					out.append((y + dy) * n + x + dx)
		return out
	var reveal := func(start: int) -> void:
		var todo: Array = [start]
		var grid: Array = st["grid"]
		var opened: Array = st["open"]
		while not todo.is_empty():
			var i: int = todo.pop_back()
			if opened[i] or st["flag"][i]:
				continue
			opened[i] = true
			if grid[i] == 0:
				for j in neighbours.call(i):
					todo.append(j)
	var click := func(i: int, as_flag: bool) -> void:
		if st["over"]:
			return
		if as_flag or st["flag_mode"]:
			if not st["open"][i]:
				st["flag"][i] = not st["flag"][i]
			update.call()
			return
		if st["flag"][i] or st["open"][i]:
			return
		if not st["started"]:
			# the first click is never a mine
			st["started"] = true
			var grid: Array = st["grid"]
			var placed := 0
			var avoid: Array = neighbours.call(i)
			avoid.append(i)
			while placed < mines:
				var spot := randi() % (n * n)
				if grid[spot] != -1 and not avoid.has(spot):
					grid[spot] = -1
					placed += 1
			for s in n * n:
				if grid[s] != -1:
					var count := 0
					for j in neighbours.call(s):
						if grid[j] == -1:
							count += 1
					grid[s] = count
		if st["grid"][i] == -1:
			st["over"] = true
			for k in n * n:
				if st["grid"][k] == -1:
					st["open"][k] = true
		else:
			reveal.call(i)
			var closed := 0
			for k in n * n:
				if not st["open"][k]:
					closed += 1
			if closed == mines:
				st["over"] = true
				st["won"] = true
		update.call()
	for i in n * n:
		var b := Button.new()
		b.focus_mode = Control.FOCUS_NONE
		b.position = Vector2(20 + (i % n) * 40.0, 56 + (i / n) * 40.0)
		b.size = Vector2(38, 38)
		b.add_theme_font_size_override("font_size", 20)
		var index := i
		b.pressed.connect(func() -> void: click.call(index, false))
		b.gui_input.connect(func(e: InputEvent) -> void:
			if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_RIGHT:
				click.call(index, true)
		)
		body.add_child(b)
		cells.append(b)
	face.pressed.connect(func() -> void: reset.call())
	flagger.pressed.connect(func() -> void:
		st["flag_mode"] = not st["flag_mode"]
		flagger.text = "Flag: on" if st["flag_mode"] else "Flag: off"
	)
	st["update"] = update
	w.state = st
	reset.call()
	_set_title(w, "Minesweeper")

# ---------- Clock (stopwatch and analogue face) ----------

func _app_clock(w: Dictionary) -> void:
	var body: Control = w.body
	var st := {"running": false, "elapsed": 0.0}
	var face := Control.new()
	face.position = Vector2(20, 20)
	face.size = Vector2(240, 240)
	body.add_child(face)
	face.draw.connect(func() -> void:
		var c := face.size / 2.0
		face.draw_circle(c, 112.0, Color(0.9, 0.92, 0.97) if not dark else Color(0.25, 0.27, 0.33))
		face.draw_arc(c, 112.0, 0, TAU, 48, ACCENT, 5.0, true)
		for k in 12:
			var a := k * TAU / 12.0
			face.draw_line(c + Vector2(sin(a), -cos(a)) * 96.0, c + Vector2(sin(a), -cos(a)) * 106.0, _ink(), 3.0, true)
		var t := Time.get_datetime_dict_from_system()
		var hour := (int(t.hour) % 12 + int(t.minute) / 60.0) * TAU / 12.0
		var minute := (int(t.minute) + int(t.second) / 60.0) * TAU / 60.0
		var second := int(t.second) * TAU / 60.0
		face.draw_line(c, c + Vector2(sin(hour), -cos(hour)) * 55.0, _ink(), 6.0, true)
		face.draw_line(c, c + Vector2(sin(minute), -cos(minute)) * 80.0, _ink(), 4.0, true)
		face.draw_line(c, c + Vector2(sin(second), -cos(second)) * 90.0, Color(0.9, 0.2, 0.2), 2.0, true)
		face.draw_circle(c, 6.0, ACCENT)
	)
	var digital := _label("", 48)
	digital.position = Vector2(290, 30)
	body.add_child(digital)
	var sub := _label("", 16, Color(0.5, 0.5, 0.55))
	sub.position = Vector2(292, 100)
	body.add_child(sub)
	var sw := _label("Stopwatch", 18)
	sw.position = Vector2(292, 170)
	body.add_child(sw)
	var sw_time := _label("00:00.00", 40)
	sw_time.position = Vector2(290, 200)
	body.add_child(sw_time)
	var go := _accent_btn("Start", 16)
	go.position = Vector2(292, 270)
	go.size = Vector2(100, 40)
	body.add_child(go)
	var zero := _btn("Reset", 16, false)
	zero.position = Vector2(402, 270)
	zero.size = Vector2(90, 40)
	body.add_child(zero)
	go.pressed.connect(func() -> void:
		st["running"] = not st["running"]
		go.text = "Pause" if st["running"] else "Start"
	)
	zero.pressed.connect(func() -> void:
		st["running"] = false
		st["elapsed"] = 0.0
		go.text = "Start"
	)
	st["tick"] = func() -> void:
		var parts := _clock_words()
		digital.text = parts[0]
		sub.text = parts[1]
		var e: float = st["elapsed"]
		sw_time.text = "%02d:%05.2f" % [int(e) / 60, fmod(e, 60.0)]
		face.queue_redraw()
	w.state = st
	st["tick"].call()
	_set_title(w, "Clock")

# ---------- Task Manager ----------

func _app_taskmgr(w: Dictionary) -> void:
	var body: Control = w.body
	var st := {"list": null, "wobble": 0.0}
	var cpu := _label("", 18)
	cpu.position = Vector2(16, 10)
	body.add_child(cpu)
	var list := VBoxContainer.new()
	var scroll := ScrollContainer.new()
	scroll.position = Vector2(10, 50)
	scroll.size = Vector2(body.size.x - 20, body.size.y - 60)
	body.add_child(scroll)
	list.custom_minimum_size = Vector2(body.size.x - 40, 0)
	scroll.add_child(list)
	st["list"] = list
	st["cpu"] = cpu
	st["stamp"] = -1
	w.state = st
	_taskmgr_fill(w)
	_set_title(w, "Task Manager")

func _taskmgr_fill(w: Dictionary) -> void:
	var st: Dictionary = w.state
	var list: VBoxContainer = st["list"]
	for c in list.get_children():
		c.queue_free()
	var head := _label("Name                                          Status          Memory", 14, Color(0.5, 0.5, 0.55))
	list.add_child(head)
	for other in windows:
		var row := HBoxContainer.new()
		var name_l := _label(other.title, 15)
		name_l.custom_minimum_size = Vector2(300, 34)
		row.add_child(name_l)
		var stat := _label("Running" if not other.min else "Suspended", 14)
		stat.custom_minimum_size = Vector2(130, 34)
		row.add_child(stat)
		var mem := _label("%d MB" % (24 + (str(other.title).hash() % 140)), 14)
		mem.custom_minimum_size = Vector2(90, 34)
		row.add_child(mem)
		var kill := _btn("End task", 13, false)
		kill.custom_minimum_size = Vector2(90, 30)
		var target: Dictionary = other
		kill.pressed.connect(func() -> void:
			_close_window(target)
			if windows.has(w):
				_taskmgr_fill(w)
		)
		row.add_child(kill)
		list.add_child(row)
	st["stamp"] = windows.size()

# ---------- Edge (a tiny offline web, because the headset has no browser here) ----------

const WEB := {
	"edge://start": "[font_size=26][b]Microsoft Edge[/b][/font_size]\nThis tiny browser shows pages that live inside Claude Tag. It is not connected to the real internet.\n\n[b]Quick links[/b]\n[url=school.claudetag/home]Claude Tag High - school portal[/url]\n[url=school.claudetag/homework]Homework helper[/url]\n[url=claudetag.fun/wiki]Claude Tag wiki[/url]\n[url=games.claudetag/arcade]School arcade[/url]\n",
	"school.claudetag/home": "[font_size=26][b]Claude Tag High[/b][/font_size]\nWelcome back, student!\n\n[b]Today[/b]\n- Computing in the PC lab, period 2\n- Lunch in the cafeteria\n- Basketball in the gym after school\n\n[b]News[/b]\nThe library now has new books. The cafeteria is serving pizza on Friday.\n\n[url=school.claudetag/homework]Homework helper[/url]   [url=edge://start]Back to start[/url]\n",
	"school.claudetag/homework": "[font_size=26][b]Homework helper[/b][/font_size]\n[b]Times tables[/b]\n7 x 8 = 56      9 x 6 = 54      12 x 12 = 144\n\n[b]Computing tip[/b]\nSave your work in Documents on the network drive. Every lab PC can see it.\n\n[b]Spelling[/b]\nreceive, necessary, separate, definitely\n\n[url=school.claudetag/home]School portal[/url]\n",
	"claudetag.fun/wiki": "[font_size=26][b]Claude Tag wiki[/b][/font_size]\nClaude Tag is a fan made tag game for Meta Quest. Swing your arms to run, climb and swim.\n\n[b]Places[/b]\nThe Stump, the Forest, the Mall, the Water Park, the Caves and Mines, and the School.\n\n[b]Tips[/b]\nIn the mines, run from the monster. In the school, every PC works.\n\n[url=edge://start]Back to start[/url]\n",
	"games.claudetag/arcade": "[font_size=26][b]School arcade[/b][/font_size]\nFree games, no download.\n\n[url=app:mines]Play Minesweeper[/url]\n[url=app:paint]Open Paint[/url]\n[url=app:calc]Open Calculator[/url]\n\n[url=edge://start]Back to start[/url]\n",
}

func _app_edge(w: Dictionary) -> void:
	var body: Control = w.body
	var st := {"page": "edge://start", "back": [], "fwd": []}
	var tools := Panel.new()
	tools.size = Vector2(body.size.x, 48)
	tools.add_theme_stylebox_override("panel", _style(_surface().darkened(0.04), 0))
	body.add_child(tools)
	var page := RichTextLabel.new()
	page.bbcode_enabled = true
	page.position = Vector2(20, 60)
	page.size = Vector2(body.size.x - 40, body.size.y - 70)
	page.add_theme_font_size_override("normal_font_size", 17)
	page.add_theme_font_size_override("bold_font_size", 17)
	page.add_theme_color_override("default_color", _ink())
	body.add_child(page)
	var url_edit := LineEdit.new()
	url_edit.position = Vector2(170, 7)
	url_edit.size = Vector2(body.size.x - 190, 34)
	tools.add_child(url_edit)
	_field(url_edit)
	var go_to := func(address: String, remember: bool) -> void:
		var a := address.strip_edges()
		if a.begins_with("app:"):
			open_app(a.substr(4))
			return
		if not WEB.has(a):
			var q := a.to_lower()
			var hits: Array = []
			for key in WEB:
				if q != "" and ((WEB[key] as String).to_lower().contains(q) or (key as String).contains(q)):
					hits.append(key)
			var text := "[font_size=24][b]Search: %s[/b][/font_size]\n\n" % a
			if hits.is_empty():
				text += "Nothing found. This browser only knows the pages inside Claude Tag.\n\n[url=edge://start]Back to start[/url]"
			for h in hits:
				text += "[url=%s]%s[/url]\n" % [h, h]
			page.text = text
			url_edit.text = a
			return
		if remember:
			(st["back"] as Array).append(st["page"])
			(st["fwd"] as Array).clear()
		st["page"] = a
		page.text = WEB[a]
		url_edit.text = a
	page.meta_clicked.connect(func(meta: Variant) -> void: go_to.call(str(meta), true))
	url_edit.text_submitted.connect(func(t: String) -> void: go_to.call(t, true))
	var labels := ["<", ">", "R", "H"]
	for k in 4:
		var b := _btn(labels[k], 16)
		b.position = Vector2(6 + k * 40.0, 6)
		b.size = Vector2(36, 36)
		var which := k
		b.pressed.connect(func() -> void:
			match which:
				0:
					var back: Array = st["back"]
					if not back.is_empty():
						(st["fwd"] as Array).append(st["page"])
						st["page"] = back.pop_back()
						page.text = WEB[st["page"]]
						url_edit.text = st["page"]
				1:
					var fwd: Array = st["fwd"]
					if not fwd.is_empty():
						(st["back"] as Array).append(st["page"])
						st["page"] = fwd.pop_back()
						page.text = WEB[st["page"]]
						url_edit.text = st["page"]
				2:
					go_to.call(st["page"], false)
				3:
					go_to.call("edge://start", true)
		)
		tools.add_child(b)
	w.state = st
	go_to.call("edge://start", false)
	_set_title(w, "New tab - Microsoft Edge")

# ---------- desktop icons ----------

func _refresh_icons() -> void:
	if icons_layer == null:
		return
	for c in icons_layer.get_children():
		c.queue_free()
	var entries: Array = [["This PC", "pc", func() -> void: open_app("explorer", []) ], ["Recycle Bin", "bin", func() -> void: open_app("explorer", ["Recycle Bin"])], ["Microsoft Edge", "edge", func() -> void: open_app("edge")], ["Documents", "folder", func() -> void: open_app("explorer", ["Documents"])]]
	var kids: Dictionary = _folder_at(["Desktop"])["c"]
	for n in kids:
		var item: Dictionary = kids[n]
		var kind := "folder" if item["_t"] == "d" else ("image" if item["_t"] == "i" else "file")
		var item_name: String = n
		entries.append([n, kind, func() -> void: _open_item(["Desktop"], item_name)])
	for k in entries.size():
		var b := Button.new()
		b.focus_mode = Control.FOCUS_NONE
		b.flat = true
		b.position = Vector2(12 + (k / 6) * 96.0, 12 + (k % 6) * 100.0)
		b.size = Vector2(90, 92)
		b.add_theme_stylebox_override("hover", _style(Color(1, 1, 1, 0.22), 6))
		b.add_theme_stylebox_override("pressed", _style(Color(1, 1, 1, 0.35), 6))
		var ic := _icon(entries[k][1], 44.0)
		ic.position = Vector2(23, 6)
		ic.size = Vector2(44, 44)
		b.add_child(ic)
		var l := _label(entries[k][0], 13, Color.WHITE)
		l.position = Vector2(0, 54)
		l.size = Vector2(90, 34)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
		l.add_theme_constant_override("outline_size", 4)
		b.add_child(l)
		var action: Callable = entries[k][2]
		b.pressed.connect(func() -> void:
			_close_popups()
			action.call()
		)
		icons_layer.add_child(b)

# ---------- the mouse (the game points a laser at the screen) ----------

func _input(event: InputEvent) -> void:
	if not built or not (event is InputEventMouseButton) or not event.pressed:
		return
	var at: Vector2 = event.position
	if event.button_index == MOUSE_BUTTON_LEFT:
		if phase == "desktop":
			# clicking anywhere but the taskbar or the open popups closes the popups
			var in_popup := false
			for p in [start_panel, power_menu, quick_panel, cal_panel, context_menu, keyboard]:
				if p.visible and Rect2(p.position, p.size).has_point(at):
					in_popup = true
			if at.y < SIZE.y - BAR_H and not in_popup:
				var any := start_panel.visible or quick_panel.visible or cal_panel.visible or context_menu.visible or power_menu.visible
				if any:
					_close_popups()
			for k in range(windows.size() - 1, -1, -1):
				var w: Dictionary = windows[k]
				if not w.min and Rect2((w.node as Control).position, (w.node as Control).size).has_point(at) and not in_popup:
					if w != focus_win:
						_raise(w)
					break
	elif event.button_index == MOUSE_BUTTON_RIGHT and phase == "desktop":
		if at.y < SIZE.y - BAR_H:
			var over_window := false
			for w in windows:
				if not w.min and Rect2((w.node as Control).position, (w.node as Control).size).has_point(at):
					over_window = true
			if not over_window:
				_close_popups()
				context_menu.position = Vector2(clampf(at.x, 0.0, SIZE.x - context_menu.size.x), clampf(at.y, 0.0, SIZE.y - BAR_H - context_menu.size.y))
				context_menu.visible = true
				context_menu.move_to_front()

var _press_stamp := 0
var _press_at := Vector2.ZERO

# px is where the laser meets the screen, in screen pixels
func point(px: Vector2, left: bool, right: bool, wheel := 0.0) -> void:
	if not built:
		return
	var vp := get_viewport()
	cursor.visible = true
	cursor.position = px
	cursor.move_to_front()
	var mask := 0
	if left:
		mask |= MOUSE_BUTTON_MASK_LEFT
	if right:
		mask |= MOUSE_BUTTON_MASK_RIGHT
	if px != last_px or left != held_left or right != held_right:
		var m := InputEventMouseMotion.new()
		m.position = px
		m.global_position = px
		m.relative = px - last_px
		m.button_mask = mask
		vp.push_input(m, true)
	for pair in [[left, held_left, MOUSE_BUTTON_LEFT], [right, held_right, MOUSE_BUTTON_RIGHT]]:
		if pair[0] != pair[1]:
			var b := InputEventMouseButton.new()
			b.position = px
			b.global_position = px
			b.button_index = pair[2]
			b.pressed = pair[0]
			b.button_mask = mask
			if pair[0] and pair[2] == MOUSE_BUTTON_LEFT:
				var now := Time.get_ticks_msec()
				b.double_click = now - _press_stamp < 450 and px.distance_to(_press_at) < 8.0
				_press_stamp = now
				_press_at = px
			vp.push_input(b, true)
	if wheel != 0.0:
		for press_state in [true, false]:
			var wh := InputEventMouseButton.new()
			wh.position = px
			wh.global_position = px
			wh.button_index = MOUSE_BUTTON_WHEEL_UP if wheel > 0.0 else MOUSE_BUTTON_WHEEL_DOWN
			wh.pressed = press_state
			wh.factor = absf(wheel)
			vp.push_input(wh, true)
	last_px = px
	held_left = left
	held_right = right

# the laser left the screen
func leave() -> void:
	if not built:
		return
	if held_left or held_right:
		point(last_px, false, false)
	cursor.visible = false

func click_at(px: Vector2) -> void:
	point(px, false, false)
	point(px, true, false)
	point(px, false, false)

# ---------- per-frame ----------

func tick(delta: float) -> void:
	if not built:
		return
	phase_time += delta
	match phase:
		"boot":
			(boot_layer.get_meta("dots") as Control).queue_redraw()
			if phase_time > 3.2:
				_set_phase("lock")
		"lock":
			clock_tick += delta
			if clock_tick > 0.5 or phase_time < 0.1:
				clock_tick = 0.0
				var parts := _clock_words()
				(lock_layer.get_meta("time") as Label).text = parts[0].replace(" AM", "").replace(" PM", "")
				(lock_layer.get_meta("date") as Label).text = parts[1]
		"desktop":
			clock_tick += delta
			if clock_tick > 0.5:
				clock_tick = 0.0
				var words := _clock_words()
				tray_clock.text = words[0]
				tray_date.text = words[2]
				for w in windows:
					if w.state.has("tick"):
						w.state["tick"].call()
					if w.app == "taskmgr" and int(w.state.get("stamp", -1)) != windows.size():
						_taskmgr_fill(w)
					if w.app == "paint":
						pass
			for w in windows:
				if w.app == "clock" and w.state["running"]:
					w.state["elapsed"] = float(w.state["elapsed"]) + delta
				if w.app == "mines" and w.state["started"] and not w.state["over"]:
					w.state["time"] = float(w.state["time"]) + delta
					if int(w.state["time"]) != int(float(w.state["time"]) - delta):
						w.state["update"].call()

func open_window_count() -> int:
	return windows.size()
