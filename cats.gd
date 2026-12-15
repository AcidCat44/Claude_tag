extends RefCounted
# Builds the player models exactly as they were sculpted (see models.gd).
# The only changes made: one common size, and the hands turned to point the game's way.

const Models = preload("res://models.gd")
const SIZE := 19.23                       # sketch units to metres (head radius 0.25)
const HEAD_AT := Vector3(0, 0.74, 0.02)

static var meshes := {}
static var paints := {}

static func fur_material(c: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.albedo_texture = load("res://fur.png")
	m.roughness = 1.0
	return m

static func paint(c: Color) -> StandardMaterial3D:
	if not paints.has(c):
		var m := StandardMaterial3D.new()
		m.albedo_color = c
		m.roughness = 0.9
		paints[c] = m
	return paints[c]

# head, ears, cheek fluff, eyes, mouth and body; "fur" takes the player's colour
static func body(fur: Material) -> Node3D:
	var root := Node3D.new()
	var shift: Vector3 = HEAD_AT - Models.HEAD[0].pos * SIZE
	var place := Transform3D(Basis.IDENTITY, shift)
	for i in Models.HEAD.size():
		root.add_child(_part("head%d" % i, Models.HEAD[i], place, fur))
	return root

# A paw: fingers along -Z, pads facing -Y, thumb towards the body's middle.
# meta "toes" are the three joints that curl, meta "index" is the pointing one.
static func paw(fur: Material, left: bool) -> Node3D:
	var parts: Array = Models.HAND_L if left else Models.HAND_R
	var turn := Basis(Vector3(0, 0, 1), Vector3(1, 0, 0), Vector3(0, 1, 0))
	if not left:
		turn = Basis(Vector3(0, 0, -1), Vector3(-1, 0, 0), Vector3(0, 1, 0))
	var palm: Vector3 = parts[0].pos
	var place := Transform3D(turn, turn * (-palm * SIZE))
	var root := Node3D.new()
	var inward := Vector3(1, 0, 0) if left else Vector3(-1, 0, 0)

	var toes := []      # [part number, where it is]
	for i in range(1, parts.size()):
		if parts[i].fur:
			toes.append([i, place * (parts[i].pos * SIZE)])
	toes.sort_custom(func(a, b): return a[1].dot(inward) < b[1].dot(inward))
	var thumb: Array = toes.back()
	# the pointing toe is the one next to the thumb
	var index := 0 if toes[0][1].distance_to(thumb[1]) < toes[1][1].distance_to(thumb[1]) else 1

	var curls := []
	for toe in toes:
		var at: Vector3 = toe[1]
		var joint := Node3D.new()
		joint.transform = Transform3D(Basis(Vector3.UP, atan2(-at.x, -at.z)), at * 0.5)
		root.add_child(joint)
		var curl := Node3D.new()
		joint.add_child(curl)
		var holder := Node3D.new()
		holder.transform = joint.transform.affine_inverse()
		curl.add_child(holder)
		curls.append(curl)
		toe.append(holder)

	var side := "L" if left else "R"
	for i in parts.size():
		var home: Node3D = root
		if i > 0:
			# a pad travels with its toe; the palm's pad is nearest the palm itself
			var at: Vector3 = place * (parts[i].pos * SIZE)
			var best: float = at.length()
			for toe in toes:
				if at.distance_to(toe[1]) < best:
					best = at.distance_to(toe[1])
					home = toe[2]
		home.add_child(_part(side + str(i), parts[i], place, fur))
	root.set_meta("toes", curls)
	root.set_meta("index", index)
	return root

static func _part(key: String, data: Dictionary, place: Transform3D, fur: Material) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	var basis := Basis(data.rot.normalized())
	var scale: float = data.scale * SIZE
	if data.shape == "stroke":
		if not meshes.has(key):
			meshes[key] = _tube(data.points, data.width * scale, scale)
		node.mesh = meshes[key]
	elif data.shape == "sphere":
		if not meshes.has(key):
			var sphere := SphereMesh.new()
			sphere.radius = 1.0
			sphere.height = 2.0
			sphere.radial_segments = 24
			sphere.rings = 12
			meshes[key] = sphere
		node.mesh = meshes[key]
		basis = basis * Basis.from_scale(data.size * scale)
	else:
		if not meshes.has(key):
			var round := CylinderMesh.new()
			round.bottom_radius = data.size.z * scale
			round.top_radius = 0.0 if data.shape == "cone" else round.bottom_radius
			round.height = data.size.y * scale * 2.0
			round.radial_segments = 12 if data.shape == "cylinder" else 24
			round.rings = 0
			meshes[key] = round
		node.mesh = meshes[key]
	node.transform = place * Transform3D(basis, data.pos * SIZE)
	node.material_override = fur if data.fur and data.color.v > 0.05 else paint(data.color)
	return node

# a smooth round line through the drawn points
static func _tube(points: Array, radius: float, scale: float) -> ArrayMesh:
	var path: Array[Vector3] = []
	var n := points.size()
	for i in n - 1:
		var a: Vector3 = points[maxi(i - 1, 0)] * scale
		var b: Vector3 = points[i] * scale
		var c: Vector3 = points[i + 1] * scale
		var d: Vector3 = points[mini(i + 2, n - 1)] * scale
		for k in 6:
			path.append(b.cubic_interpolate(c, a, d, k / 6.0))
	path.append(points[n - 1] * scale)

	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	# balls packed closely along the line give a smooth tube with round ends
	var ball := SphereMesh.new()
	ball.radius = radius
	ball.height = radius * 2.0
	ball.radial_segments = 8
	ball.rings = 4
	for i in path.size() - 1:
		var steps := ceili(path[i].distance_to(path[i + 1]) / (radius * 0.5))
		for k in maxi(steps, 1):
			tool.append_from(ball, 0, Transform3D(Basis.IDENTITY, path[i].lerp(path[i + 1], k / float(maxi(steps, 1)))))
	tool.append_from(ball, 0, Transform3D(Basis.IDENTITY, path.back()))
	return tool.commit()
