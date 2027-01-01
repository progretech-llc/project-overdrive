extends Node3D
const Enamel = preload("res://enamel.gd")
var paint: Enamel
var hero: Node3D
var friend: Node3D
var wake: MeshInstance3D
var hero_legs: Array[Node3D] = []
var hero_arms: Array[Node3D] = []
var friend_legs: Array[Node3D] = []
var friend_arms: Array[Node3D] = []
const W: String = "#fff4d7"
const N: String = "#26344c"
const B: String = "#276fc3"
const R: String = "#d04f40"
const Y: String = "#ffc750"

func tile(x: float, y: float, z: float, w: float, h: float, d: float, c: String, b: float = 0.0, a: float = 0.0) -> void:
	paint.plate(Vector3(x, y, z), Vector3(w, h, d), Color(c), b, a)

func word(s: String, x: float, y: float, z: float, scale_px: float) -> void:
	var l: Label3D = Label3D.new()
	add_child(l)
	l.text = s
	l.position = Vector3(x, y, z)
	l.font_size = 48
	l.pixel_size = scale_px
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.outline_size = 12
	l.outline_modulate = Color(N)
	l.no_depth_test = true
	l.modulate = Color(W)
	l.render_priority = 4

func blob(x: float, y: float, z: float, w: float, h: float, d: float, c: String) -> void:
	var center: Vector3 = Vector3(x, y, z)
	var size: Vector3 = Vector3(w, h, d)
	for j in 8:
		for k in 5:
			var pts: Array[Vector3] = []
			for pair in [[0, 0], [1, 0], [1, 1], [0, 1]]:
				var a: float = float(j + pair[0]) * TAU / 8.0
				var lat: float = float(k + pair[1]) * PI / 5.0
				var dir: Vector3 = Vector3(sin(a) * sin(lat), -cos(lat), cos(a) * sin(lat))
				pts.append(center + dir * size)
			paint.quad(pts[0], pts[1], pts[2], pts[3], Color(c).darkened(0.32 - 0.072 * float(k) + 0.047 * cos(float(j))))

func make_pivot(parent: Node3D, pos: Vector3) -> Node3D:
	var pivot: Node3D = Node3D.new()
	parent.add_child(pivot)
	pivot.position = pos
	return pivot

func upper_window(wx: float, w: float, h: float) -> void:
	tile(wx, 2.90, -2.38, w, h, 0.16, W, 0.02)
	tile(wx, 2.90, -2.28, w - 0.16, h - 0.16, 0.08, "60b8cf", 0.01)
	tile(wx, 2.90, -2.23, 0.05, h - 0.16, 0.03, W)
	tile(wx, 2.90, -2.23, w - 0.16, 0.05, 0.03, W)
	tile(wx - (w * 0.22), 3.08, -2.19, 0.12, 0.12, 0.03, "bff2ec", 0.01, -0.5)

func ground_window(wx: float, shop: bool) -> void:
	tile(wx, 0.85, -2.36, 1.05, 1.15, 0.20, W, 0.03)
	tile(wx, 0.85, -2.26, 0.88, 0.98, 0.08, "60b8cf", 0.01)
	tile(wx, 0.85, -2.20, 0.05, 0.98, 0.03, W)
	tile(wx, 0.85, -2.20, 0.88, 0.05, 0.03, W)
	tile(wx - 0.25, 1.05, -2.19, 0.12, 0.35, 0.03, "bff2ec", 0.01, -0.5)
	tile(wx, 0.25, -2.15, 1.15, 0.08, 0.25, "8d5944", 0.02)
	if shop:
		tile(wx - 0.25, 0.45, -2.08, 0.25, 0.25, 0.12, Y, 0.02)
		tile(wx + 0.20, 0.45, -2.08, 0.22, 0.22, 0.12, R, 0.02)
		tile(wx, 0.68, -2.08, 0.40, 0.05, 0.05, N, 0.01)
		tile(wx, 0.68, -2.08, 0.05, 0.20, 0.05, N, 0.01)
	else:
		tile(wx, 0.22, -2.05, 1.00, 0.12, 0.20, "8d5944", 0.02)
		blob(wx - 0.25, 0.35, -2.02, 0.09, 0.09, 0.09, R)
		blob(wx + 0.25, 0.35, -2.02, 0.09, 0.09, 0.09, "ff8c9e")

func signboard(x: float, width: float, col: String) -> void:
	tile(x, 2.188, -2.08, width + 0.16, 0.62, 0.10, Y, 0.02)
	tile(x, 2.188, -2.03, width, 0.50, 0.14, col, 0.03)

func front_door(x: float, door_color: String) -> void:
	tile(x, 0.78, -2.32, 1.05, 1.75, 0.18, Y, 0.02)
	tile(x, 0.78, -2.36, 0.85, 1.56, 0.30, door_color, 0.04)
	tile(x, 0.95, -2.19, 0.55, 0.85, 0.08, "7acdda", 0.01)
	tile(x + 0.28, 0.72, -2.15, 0.08, 0.08, 0.04, Y)
	tile(x, 0.09, -2.15, 1.30, 0.18, 0.50, "f9ded1", 0.02)

func build_home(x: float) -> void:
	tile(x, 1.61, -4.08, 4.61, 3.22, 3.21, "fed59d", 0.061)
	tile(x, 0.12, -2.38, 4.70, 0.12, 0.10, Y, 0.02)
	tile(x - 1.20, 3.59, -4.08, 2.60, 0.16, 3.95, "b84a38", 0.05, 0.4)
	tile(x + 1.20, 3.59, -4.08, 2.60, 0.16, 3.95, "c95442", 0.05, -0.4)
	for zo in [-1.2, 0.0, 1.2]:
		tile(x - 1.20, 3.62, -4.08 + float(zo), 2.60, 0.05, 0.08, "fff2bf", 0.01, 0.4)
		tile(x + 1.20, 3.62, -4.08 + float(zo), 2.60, 0.05, 0.08, "fff2bf", 0.01, -0.4)
	for i in 9:
		tile(x, 4.10, -5.80 + float(i) * 0.40, 0.22, 0.10, 0.18, "8a3325", 0.02)
	tile(x + 1.25, 3.95, -4.60, 0.36, 0.75, 0.36, "8d4a3a", 0.03)
	tile(x + 1.25, 4.36, -4.60, 0.46, 0.10, 0.46, N)
	upper_window(x - 1.40, 0.65, 0.55)
	upper_window(x + 1.40, 0.65, 0.55)
	ground_window(x - 1.35, false)
	ground_window(x + 1.35, false)
	front_door(x, N)
	tile(x, 1.70, -2.30, 1.60, 0.06, 0.50, "b84a38", 0.02)
	tile(x, 1.60, -2.15, 1.40, 0.06, 0.40, "8a3325", 0.02)
	blob(x, 0.95, -2.05, 0.12, 0.12, 0.08, "2e7d32")
	blob(x - 1.85, 0.28, -2.00, 0.32, 0.30, 0.30, "3e8e4a")
	blob(x + 1.85, 0.28, -2.00, 0.32, 0.30, 0.30, "2f7a3d")
	signboard(x, 1.60, R)
	word("HOME", x, 2.188, -1.945, 0.0075)

func build_shop(x: float) -> void:
	tile(x, 1.61, -4.08, 4.61, 3.22, 3.21, "faf5de", 0.061)
	tile(x, 0.12, -2.38, 4.70, 0.12, 0.10, Y, 0.02)
	tile(x, 3.32, -4.08, 4.95, 0.14, 3.50, B, 0.04)
	tile(x, 3.45, -2.45, 4.90, 0.08, 0.12, Y, 0.02)
	tile(x - 2.15, 3.58, -4.08, 0.22, 0.38, 3.30, B, 0.03)
	tile(x + 2.15, 3.58, -4.08, 0.22, 0.38, 3.30, B, 0.03)
	tile(x - 1.70, 3.50, -4.40, 0.06, 0.30, 0.06, N)
	tile(x - 0.70, 3.50, -4.40, 0.06, 0.30, 0.06, N)
	tile(x - 1.20, 3.85, -4.40, 1.20, 0.80, 0.10, B, 0.03)
	tile(x - 1.20, 3.85, -4.34, 0.18, 0.80, 0.04, Y)
	tile(x - 1.20, 3.85, -4.34, 0.90, 0.18, 0.04, Y, 0.01, 0.6)
	tile(x - 1.20, 3.85, -4.34, 0.90, 0.18, 0.04, Y, 0.01, -0.6)
	for i in 8:
		var sx: float = x - 1.95 + float(i) * 0.4875 + 0.24375
		var col: String = R if i % 2 == 0 else W
		tile(sx, 1.70, -2.25, 0.48, 0.07, 0.55, col, 0.01)
	upper_window(x - 1.40, 0.60, 0.50)
	upper_window(x + 1.40, 0.60, 0.50)
	ground_window(x - 1.35, true)
	ground_window(x + 1.35, true)
	front_door(x, B)
	tile(x + 1.75, 0.32, -2.05, 0.55, 0.50, 0.45, "c09e89", 0.04)
	tile(x - 1.75, 0.32, -2.05, 0.50, 0.45, 0.45, "8d6a4a", 0.04)
	tile(x + 1.75, 0.25, -1.75, 0.32, 0.45, 0.32, "276fc3", 0.03)
	signboard(x, 2.80, B)
	word("MODEL CLUB", x, 2.188, -1.945, 0.0075)

func build_school(x: float) -> void:
	tile(x, 1.61, -4.08, 4.61, 3.22, 3.21, "ffefbb", 0.061)
	tile(x, 0.12, -2.38, 4.70, 0.12, 0.10, Y, 0.02)
	tile(x, 3.28, -4.08, 4.95, 0.14, 3.50, "247e78", 0.04)
	tile(x, 3.42, -2.42, 4.90, 0.08, 0.12, Y, 0.02)
	for i in 4:
		tile(x - 1.80 + float(i) * 0.90, 3.55, -2.60, 0.45, 0.30, 0.20, "247e78", 0.03)
	tile(x, 4.00, -4.08, 0.06, 0.80, 0.06, N)
	tile(x + 0.24, 4.22, -4.08, 0.40, 0.24, 0.03, R, 0.01)
	blob(x, 2.95, -2.35, 0.28, 0.28, 0.15, W)
	tile(x, 2.95, -2.22, 0.04, 0.18, 0.03, N)
	tile(x, 2.95, -2.22, 0.12, 0.04, 0.03, N)
	tile(x, 2.95, -2.22, 0.04, 0.04, 0.03, R)
	upper_window(x - 1.50, 0.60, 0.50)
	upper_window(x + 0.85, 0.40, 0.40)
	upper_window(x + 1.35, 0.40, 0.40)
	upper_window(x + 1.85, 0.40, 0.40)
	ground_window(x - 1.35, false)
	ground_window(x + 1.35, false)
	front_door(x, "247e78")
	signboard(x, 3.50, "247e78")
	word("SUNRISE SCHOOL", x, 2.188, -1.945, 0.0075)

func tree(x: float, z: float, variant: int) -> void:
	blob(x, 0.03, z, 0.50, 0.02, 0.50, "c9a06a")
	tile(x, 0.85, z, 0.20, 1.70, 0.20, "8d5944", 0.04)
	tile(x - 0.25, 1.45, z, 0.10, 0.50, 0.10, "8d5944", 0.02, 0.45)
	tile(x + 0.25, 1.45, z, 0.10, 0.50, 0.10, "8d5944", 0.02, -0.45)
	if variant == 0:
		blob(x, 2.00, z, 0.85, 0.75, 0.75, "5aae5a")
		blob(x - 0.55, 1.75, z, 0.60, 0.55, 0.60, "43ad78")
		blob(x + 0.55, 1.75, z, 0.60, 0.55, 0.60, "66bf73")
		blob(x, 2.55, z, 0.55, 0.40, 0.55, "addc63")
	elif variant == 1:
		blob(x, 2.20, z, 0.70, 0.70, 0.70, "43ad78")
		blob(x - 0.45, 1.90, z, 0.50, 0.50, 0.50, "5aae5a")
		blob(x + 0.45, 1.90, z, 0.50, 0.50, 0.50, "66bf73")
		blob(x, 2.80, z, 0.45, 0.35, 0.45, "addc63")
	else:
		blob(x, 1.80, z, 0.95, 0.50, 0.70, "5aae5a")
		blob(x - 0.65, 1.60, z, 0.70, 0.40, 0.60, "43ad78")
		blob(x + 0.65, 1.60, z, 0.70, 0.40, 0.60, "66bf73")
		blob(x, 2.10, z, 0.55, 0.30, 0.50, "8ecc58")
	blob(x, 0.25, z, 0.35, 0.25, 0.35, "2f7a3d")

func bush(x: float, z: float) -> void:
	blob(x, 0.22, z, 0.38, 0.28, 0.38, "3e8e4a")
	blob(x + 0.20, 0.30, z, 0.22, 0.20, 0.22, "5aae5a")

func flower(x: float, z: float, petal: String) -> void:
	tile(x, 0.18, z, 0.03, 0.32, 0.03, "2f7a3d")
	blob(x, 0.36, z, 0.09, 0.09, 0.09, petal)
	blob(x, 0.36, z, 0.04, 0.04, 0.04, Y)

func tuft(x: float, z: float) -> void:
	tile(x, 0.08, z, 0.04, 0.18, 0.04, "2f7a3d", 0.01, 0.30)
	tile(x + 0.08, 0.08, z, 0.04, 0.14, 0.04, "43ad78", 0.01, -0.30)

func person(style: int) -> Node3D:
	var saved: Enamel = paint
	var base: Node3D = Node3D.new()
	add_child(base)
	var shirt: String = B
	var pants: String = "26344c"
	var skin: String = "ffdbaf"
	var hair: String = "4a2933"
	var shoe: String = W
	if style == 1:
		shirt = R
		pants = "3a2e4a"
		skin = "eec39a"
		hair = "573345"
		shoe = R
	paint = Enamel.new()
	blob(0, 0.62, 0, 0.30, 0.34, 0.22, shirt)
	if style == 0:
		blob(0, 0.66, -0.24, 0.24, 0.30, 0.14, Y)
		tile(0, 0.68, 0.23, 0.07, 0.42, 0.03, N, 0.01, 0.35)
		blob(0, 1.34, -0.02, 0.33, 0.16, 0.32, R)
		tile(0, 1.30, -0.34, 0.34, 0.05, 0.18, R, 0.01)
	else:
		tile(0, 0.92, 0.24, 0.42, 0.14, 0.06, Y, 0.02)
		tile(0, 0.48, 0.22, 0.56, 0.12, 0.06, "3a2e4a", 0.02)
	blob(0, 1.08, 0, 0.30, 0.29, 0.30, skin)
	if style == 0:
		blob(0, 1.34, 0, 0.34, 0.16, 0.32, hair)
		blob(-0.22, 1.28, 0.05, 0.14, 0.14, 0.16, hair)
		blob(0.22, 1.28, 0.05, 0.14, 0.14, 0.16, hair)
		blob(-0.10, 1.38, -0.08, 0.12, 0.12, 0.14, hair)
		blob(0.14, 1.38, -0.08, 0.12, 0.12, 0.14, hair)
		tile(-0.16, 1.24, 0.28, 0.22, 0.06, 0.04, hair, 0.01)
	else:
		blob(0, 1.34, 0, 0.34, 0.18, 0.32, hair)
		blob(-0.30, 1.12, 0, 0.13, 0.26, 0.18, hair)
		blob(0.30, 1.12, 0, 0.13, 0.26, 0.18, hair)
		blob(-0.32, 0.82, 0, 0.11, 0.18, 0.14, hair)
		blob(0.32, 0.82, 0, 0.11, 0.18, 0.14, hair)
		tile(-0.18, 1.26, 0.28, 0.18, 0.05, 0.04, hair, 0.01)
		tile(0.18, 1.26, 0.28, 0.18, 0.05, 0.04, hair, 0.01)
		blob(-0.26, 1.36, 0.12, 0.08, 0.08, 0.08, Y)
		blob(-0.18, 1.36, 0.12, 0.05, 0.05, 0.05, R)
	tile(-0.11, 1.03, 0.27, 0.045, 0.08, 0.04, N)
	tile(0.11, 1.03, 0.27, 0.045, 0.08, 0.04, N)
	tile(-0.11, 1.15, 0.26, 0.09, 0.025, 0.04, N, 0.005)
	tile(0.11, 1.15, 0.26, 0.09, 0.025, 0.04, N, 0.005)
	tile(0, 0.90, 0.26, 0.07, 0.025, 0.04, "8a4a42")
	blob(-0.20, 0.94, 0.23, 0.06, 0.05, 0.06, "f69281")
	blob(0.20, 0.94, 0.23, 0.06, 0.05, 0.06, "f69281")
	paint.finish(base)
	paint = Enamel.new()
	tile(0, 0.01, 0, 0.45, 0.015, 0.45, "c9a06a", 0.01)
	paint.finish(base)
	paint = saved
	for side in [-1, 1]:
		var leg_pivot: Node3D = make_pivot(base, Vector3(0.11 * float(side), 0.42, 0))
		paint = Enamel.new()
		tile(0, -0.18, 0, 0.15, 0.32, 0.16, pants, 0.03)
		tile(0, -0.39, 0.04, 0.17, 0.09, 0.27, shoe, 0.03)
		paint.finish(leg_pivot)
		if style == 0:
			hero_legs.append(leg_pivot)
		else:
			friend_legs.append(leg_pivot)
	for side in [-1, 1]:
		var arm_pivot: Node3D = make_pivot(base, Vector3(0.27 * float(side), 0.96, 0))
		paint = Enamel.new()
		tile(0, -0.12, 0, 0.13, 0.26, 0.14, shirt, 0.03)
		blob(0, -0.38, 0, 0.09, 0.10, 0.09, skin)
		if side == -1 and style == 0:
			tile(0, -0.52, 0.06, 0.26, 0.04, 0.05, "276fc3")
			tile(0, -0.48, 0.06, 0.05, 0.04, 0.30, R)
		if side == -1 and style == 1:
			tile(0, -0.50, 0.06, 0.03, 0.18, 0.03, N)
			blob(0, -0.60, 0.06, 0.05, 0.06, 0.05, Y)
		paint.finish(arm_pivot)
		if style == 0:
			hero_arms.append(arm_pivot)
		else:
			friend_arms.append(arm_pivot)
	paint = saved
	return base

func _ready() -> void:
	paint = Enamel.new()
	for i in 70:
		tile(sin(7.0 * float(i)) * 14.0, -0.052, 4.7 + float(i % 8) * 0.31, 0.28 + 0.133 * float(i % 3), 0.014, 0.039, "adf4ee")
	wake = paint.finish(self)
	paint = Enamel.new()
	tile(0, -0.12, -1, 44, 0.21, 18, "7bcc81")
	tile(0, -0.03, 0.88, 38, 0.081, 6.19, "e9cba7")
	for i in range(-24, 25):
		for j in range(8):
			tile((float(i) + 0.5 * float(j % 2)) * 0.622, 0.013, -1.7 + float(j) * 0.682, 0.61, 0.019, 0.667, ["ffe4bc", "f5d1ac", "ffd7ad", "f3c59e"][posmod(7 * i + 3 * j, 4)])
	tile(0, -0.172, 7.3, 42, 0.123, 6.0, "4abdd3")
	for i in range(-10, 11):
		var cx: float = float(i) * 0.85
		var curb_col: String = R if i % 2 == 0 else W
		tile(cx, 0.02, 4.25, 0.50, 0.015, 0.12, curb_col, 0.005)
	for i in 5:
		tile(-6.0 + float(i) * 3.0, -0.06, 8.5 + float(i % 2) * 0.4, 1.2, 0.01, 0.08, "d8f7ff", 0.005)
	tile(-3, 0.05, 7.6, 1.70, 0.18, 0.65, "8d4a3a", 0.05)
	tile(-3, 0.12, 7.6, 1.40, 0.08, 0.45, "5d2f24", 0.02)
	tile(-3.2, 0.22, 7.6, 0.30, 0.08, 0.30, "f9ded1", 0.02)
	tile(-2.5, 0.25, 7.9, 0.05, 0.04, 0.60, N, 0.01)
	blob(2.5, 0.08, 8.6, 0.14, 0.16, 0.14, R)
	tile(2.5, 0.28, 8.6, 0.10, 0.10, 0.10, Y, 0.02)
	blob(-1.2, 0.06, 7.9, 0.16, 0.12, 0.16, W)
	blob(-1.05, 0.16, 7.85, 0.09, 0.09, 0.09, Y)
	tile(-0.97, 0.17, 7.85, 0.06, 0.03, 0.03, "ff9f2e")
	blob(4.2, 0.0, 8.3, 0.26, 0.04, 0.26, "3e8e4a")
	blob(4.8, 0.0, 8.7, 0.18, 0.04, 0.18, "2f7a3d")
	for bx in [-6.0, 0.0, 6.0]:
		tile(bx + 0.4, 0.025, -2.15, 4.0, 0.015, 0.7, "b98f5f", 0.005)
	build_home(-6.0)
	build_shop(0.0)
	build_school(6.0)
	tree(-10, -2.044, 0)
	tree(-8.7, -2.044, 1)
	tree(-3.1, -2.044, 2)
	tree(3.04, -2.044, 1)
	tree(8.92, -2.044, 0)
	tree(10, -2.044, 2)
	tree(-8.157, 3.78, 1)
	tree(-2.024, 3.78, 0)
	tree(6.84, 3.78, 2)
	bush(-4.4, -1.5)
	bush(2.0, -1.5)
	bush(8.4, -1.8)
	flower(-5.2, -1.2, R)
	flower(-2.2, -1.2, "ff8c9e")
	flower(2.8, -1.2, R)
	flower(7.2, -1.2, "ff8c9e")
	flower(9.2, -1.2, R)
	tuft(-4.0, -1.0)
	tuft(3.4, -1.0)
	tuft(8.0, -1.0)
	tile(-4.6, 0.50, -1.2, 0.40, 1.00, 0.40, R, 0.04)
	tile(-4.6, 1.02, -1.2, 0.44, 0.08, 0.44, "8a2e26", 0.02)
	tile(2.4, 0.18, -1.2, 0.28, 0.32, 0.28, "ff8c2e", 0.04)
	tile(2.4, 0.32, -1.2, 0.18, 0.12, 0.18, W, 0.03)
	tile(8.6, 0.45, -1.4, 1.40, 0.08, 0.35, "8d5944", 0.02)
	tile(8.6, 0.85, -1.55, 1.40, 0.08, 0.08, "8d5944", 0.02)
	tile(8.25, 0.22, -1.4, 0.08, 0.45, 0.08, N)
	tile(8.95, 0.22, -1.4, 0.08, 0.45, 0.08, N)
	tile(-3.3, 0.45, -1.4, 0.05, 0.70, 0.05, N, 0.01, 0.40)
	tile(-3.3, 0.20, -1.4, 0.50, 0.05, 0.05, N, 0.01)
	blob(-3.55, 0.15, -1.4, 0.14, 0.04, 0.14, N)
	blob(-3.05, 0.15, -1.4, 0.14, 0.04, 0.14, N)
	for i in [-5, 1.7, 7.6]:
		tile(i, 1, 3.745, 0.07, 2.0, 0.079, N)
		blob(i, 2.092, 3.73, 0.159, 0.211, 0.159, "ffefac")
	for i in range(-8, 9):
		tile(float(i) * 1.3, 0.35, 4.15, 0.07, 0.70, 0.07, N)
	tile(0, 0.65, 4.15, 21.0, 0.06, 0.06, W)
	tile(0, 0.35, 4.15, 21.0, 0.06, 0.06, N)
	for i in range(-5, 6):
		tile(float(i) * 2.0, -0.001, 1, 1.8, 0.096, 1.672, "c09e89")
		tile(float(i) * 2.0, 0.051, 1, 0.513, 0.014, 0.064, W)
	paint.finish(self)
	hero = person(0)
	friend = person(1)
	friend.position = Vector3(4, 0.059, 1)
	word("RIN", 4, 1.998, 1, 0.006)

func walk(x: float, z: float, heading: float, moving: bool, clock: float) -> void:
	var move_factor: float = 1.0 if moving else 0.0
	hero.position = Vector3(x, 0.061 + 0.042 * absf(sin(clock * 11.0)) * move_factor, z)
	hero.rotation.y = heading
	friend.rotation.y = atan2(x - 4.0, z - 1.0)
	friend.position = Vector3(4, 0.071 + sin(clock * 3.1) * 0.017, 1)
	wake.position.x = sin(clock) * 0.33
	wake.rotation.y = sin(clock * 1.3) * 0.20
	for i in hero_legs.size():
		hero_legs[i].rotation.x = sin(clock * 11.0 + float(i) * PI) * 0.55 * move_factor
	for i in hero_arms.size():
		hero_arms[i].rotation.x = sin(clock * 11.0 + float(i) * PI + PI) * 0.50 * move_factor
	for i in friend_legs.size():
		friend_legs[i].rotation.x = sin(clock * 2.2 + float(i) * PI) * 0.06
	for i in friend_arms.size():
		friend_arms[i].rotation.x = sin(clock * 2.2 + float(i) * PI) * 0.12
