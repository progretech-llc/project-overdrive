extends Node3D
# PT-044 Project Overdrive — public arena: an elaborate miniature hobby shop
# table. Fighters live at x -7..7, y 0..3.2, z 0; the side camera watches from
# (0, 6.42, 20.2) toward (0, 1.93, 0). Everything is batched through Enamel:
# one opaque SurfaceTool mesh for the shop, one translucent mesh for glow.
const Enamel = preload("res://enamel.gd")
const FONT := {
	"H": ["#.#", "#.#", "###", "#.#", "#.#"],
	"O": ["###", "#.#", "#.#", "#.#", "###"],
	"B": ["##.", "#.#", "##.", "#.#", "##."],
	"Y": ["#.#", "#.#", ".#.", ".#.", ".#."],
	"S": ["###", "#..", "###", "..#", "###"],
	"P": ["##.", "#.#", "##.", "#..", "#.."],
	" ": ["...", "...", "...", "...", "..."],
}
const WOODS := [Color("8a5a34"), Color("92613a"), Color("7f5230")]

func _ready():
	var s := Enamel.new()
	var glow := Enamel.new(true)
	var rand := RandomNumberGenerator.new()
	rand.seed = 4712
	_build_table(s)
	_build_mat(s)
	_build_wall(s)
	_build_window(s, rand)
	_build_sign(s)
	_build_pencil(s)
	_build_crate_and_jars(s)
	_build_boxes(s)
	_build_runner(s)
	_build_screwdriver(s)
	_build_lamp(s, glow)
	_build_clutter(s, rand)
	s.finish(self)
	glow.finish(self)

# ---------- helpers ----------

func shade(col: Color, f: float) -> Color:
	return Color(col.r * f, col.g * f, col.b * f, col.a)

func orient(c: Vector3, yaw: float, p: Vector3) -> Vector3:
	return c + Basis(Vector3.UP, yaw) * p

func flatline(s, a: Vector3, b: Vector3, w: float, col: Color):
	var d := b - a
	var n := Vector3(-d.z, 0.0, d.x).normalized() * (w * 0.5)
	s.quad(a - n, b - n, b + n, a + n, col)

# Tapered faceted tube from a to b. Per-facet flat shading fakes volume with
# vertex color only — no lights, no textures.
func tube(s, a: Vector3, b: Vector3, ra: float, rb: float, col: Color, seg := 8, caps := true):
	var d := b - a
	if d.length_squared() < 1e-6:
		return
	var ax := d.normalized()
	var u := ax.cross(Vector3.UP)
	if u.length_squared() < 1e-6:
		u = ax.cross(Vector3.RIGHT)
	u = u.normalized()
	var v := ax.cross(u).normalized()
	var key := Vector3(-0.55, 0.75, 0.45).normalized()
	for i in seg:
		var t0 := TAU * i / seg
		var t1 := TAU * (i + 1) / seg
		var n0 := u * cos(t0) + v * sin(t0)
		var n1 := u * cos(t1) + v * sin(t1)
		var nm := (n0 + n1).normalized()
		var lum := nm.dot(key)
		var f := 0.55 + 0.55 * maxf(lum, 0.0) + 0.12 * maxf(-lum, 0.0)
		s.quad(a + n0 * ra, a + n1 * ra, b + n1 * rb, b + n0 * rb, shade(col, f))
		if caps:
			s.tri(a, a + n0 * ra, a + n1 * ra, shade(col, 0.45))
			s.tri(b, b + n1 * rb, b + n0 * rb, shade(col, 0.88))

func letter(s, ch: String, ox: float, oy: float, cell: float, z: float, col: Color):
	var rows: Array = FONT[ch]
	for r in 5:
		var row: String = rows[r]
		for c in 3:
			if row[c] == "#":
				var x0 := ox + c * cell
				var y1 := oy - r * cell
				s.quad(Vector3(x0, y1, z), Vector3(x0 + cell, y1, z),
					Vector3(x0 + cell, y1 - cell, z), Vector3(x0, y1 - cell, z), col)

# ---------- floor: plank table + cutting mat ----------

func _build_table(s):
	for i in 10:
		s.plate(Vector3(0, -0.38, -13.45 + i * 2.2), Vector3(33, 0.5, 2.2), WOODS[i % 3])
	for i in range(1, 10):
		var z := -14.55 + i * 2.2
		flatline(s, Vector3(-16.5, -0.124, z), Vector3(16.5, -0.124, z), 0.07, Color("4a3018"))

func _build_mat(s):
	s.plate(Vector3(0, -0.12, -2.0), Vector3(27.5, 0.24, 17.5), Color("14655a"), 0.05)
	var minor := Color("2f9384")
	var major := Color("cfe3c8")
	var border := Color("dce8d2")
	# Printed border (double rule) around the grid field.
	for r in [[13.2, 0.045], [13.05, 0.03]]:
		var x: float = r[0]
		var w: float = r[1]
		flatline(s, Vector3(-x, 0.006, -10.2), Vector3(x, 0.006, -10.2), w, border)
		flatline(s, Vector3(-x, 0.006, 6.2), Vector3(x, 0.006, 6.2), w, border)
		flatline(s, Vector3(-x, 0.006, -10.2), Vector3(-x, 0.006, 6.2), w, border)
		flatline(s, Vector3(x, 0.006, -10.2), Vector3(x, 0.006, 6.2), w, border)
	# Minor grid, one unit.
	for x in range(-13, 14):
		flatline(s, Vector3(x, 0.006, -10.0), Vector3(x, 0.006, 6.0), 0.035, minor)
	for z in range(-10, 7):
		flatline(s, Vector3(-13.0, 0.006, z), Vector3(13.0, 0.006, z), 0.035, minor)
	# Major grid, every five units, drawn a hair higher to avoid coplanar fight.
	for x in [-10, -5, 0, 5, 10]:
		flatline(s, Vector3(x, 0.008, -10.0), Vector3(x, 0.008, 6.0), 0.06, major)
	for z in [-10, -5, 0, 5]:
		flatline(s, Vector3(-13.0, 0.008, z), Vector3(13.0, 0.008, z), 0.06, major)
	# 45 degree corner guides.
	for corner in [Vector2(-13, -10), Vector2(-13, 6), Vector2(13, -10), Vector2(13, 6)]:
		var sx := -1.0 if corner.x < 0 else 1.0
		var sz := 1.0 if corner.y < 0 else -1.0
		flatline(s, Vector3(corner.x,0,corner.y) + Vector3(0, 0.006, 0), Vector3(corner.x,0,corner.y) + Vector3(sx * 2.0, 0.006, sz * 2.0), 0.05, minor)
	# Ruler ticks along the front border.
	for i in range(-25, 26):
		var x := i * 0.5
		var long := i % 5 == 0
		flatline(s, Vector3(x, 0.007, 6.05), Vector3(x, 0.007, 6.05 - (0.3 if long else 0.16)),
			0.045 if long else 0.02, border)
	# Small protractor arc in the front-right field.
	s.hoop(Vector3(11.6, 0.009, 4.6), 1.5, 0.05, minor, 18, PI, PI * 0.5)
	flatline(s, Vector3(10.1, 0.009, 4.6), Vector3(13.1, 0.009, 4.6), 0.03, minor)

# ---------- back wall, wainscot, baseboard ----------

func _build_wall(s):
	var wall := Color("5d4030")
	s.plate(Vector3(-11, 3.4, -14.7), Vector3(12, 6.8, 0.4), wall)
	s.plate(Vector3(11, 3.4, -14.7), Vector3(12, 6.8, 0.4), wall)
	s.plate(Vector3(0, 5.55, -14.7), Vector3(10, 2.5, 0.4), wall)
	s.plate(Vector3(0, 0.8, -14.7), Vector3(10, 1.6, 0.4), wall)
	# Wainscot with stiles and a chair rail.
	s.plate(Vector3(0, 0.675, -14.47), Vector3(34, 1.35, 0.06), Color("7a5438"))
	s.plate(Vector3(0, 1.4, -14.46), Vector3(34, 0.1, 0.08), Color("4a3222"))
	for i in range(-8, 9):
		s.plate(Vector3(i * 2.1, 0.72, -14.42), Vector3(0.035, 1.1, 0.03), Color("5f3f2a"))
	s.plate(Vector3(0, 0.11, -14.455), Vector3(34, 0.22, 0.09), Color("3e2a1e"))

# ---------- shop window onto sky and skyline ----------

func _build_window(s, rand):
	# Sky plate recessed behind the opening.
	s.plate(Vector3(0, 2.95, -15.4), Vector3(11.6, 4.4, 0.2), Color("6db3e0"))
	var bands := [
		[4.025, 0.65, Color("5aa7d8")],
		[3.4, 0.6, Color("7fbfe4")],
		[2.825, 0.55, Color("a8d4ec")],
		[2.325, 0.45, Color("ffd9a1")],
		[1.825, 0.55, Color("ffe9c4")],
	]
	for b in bands:
		s.plate(Vector3(0, b[0], -15.28), Vector3(10.4, b[1], 0.02), b[2])
	# Low sun with a warm core (halo comes from the glow batch).
	s.plate(Vector3(2.7, 2.45, -15.26), Vector3(0.34, 0.34, 0.02), Color("fff6d0"), 0.08)
	# Soft clouds.
	for cloud in [[-3.1, 3.8, 1.0], [1.2, 4.05, 0.7]]:
		var cx: float = cloud[0]
		var cy: float = cloud[1]
		var k: float = cloud[2]
		s.plate(Vector3(cx, cy - 0.08 * k, -15.24), Vector3(1.5 * k, 0.3 * k, 0.02), Color("ead9c2"), 0.1 * k)
		s.plate(Vector3(cx - 0.25 * k, cy, -15.23), Vector3(0.95 * k, 0.34 * k, 0.02), Color("fdf6e8"), 0.13 * k)
		s.plate(Vector3(cx + 0.35 * k, cy + 0.05 * k, -15.23), Vector3(0.7 * k, 0.26 * k, 0.02), Color("fdf6e8"), 0.1 * k)
	# Far skyline, pale slate.
	var x := -5.4
	while x < 5.2:
		var w = rand.randf_range(0.55, 1.15)
		var h = rand.randf_range(0.35, 0.95)
		s.plate(Vector3(x + w * 0.5, 2.05 + h * 0.5, -15.18), Vector3(w, h, 0.02), Color("9db4c9"))
		if rand.randf() < 0.3:
			s.plate(Vector3(x + w * 0.5, 2.05 + h + 0.09, -15.17), Vector3(w * 0.5, 0.18, 0.02), Color("9db4c9"))
		x += w + rand.randf_range(0.0, 0.12)
	# Near skyline, darker, with lit windows and one mast.
	var near := [-4.9, -3.4, -1.6, 0.3, 1.9, 3.6]
	for i in near.size():
		var bx: float = near[i]
		var bw = rand.randf_range(0.7, 1.25)
		var bh = rand.randf_range(0.55, 1.2)
		s.plate(Vector3(bx + bw * 0.5, 1.75 + bh * 0.5, -15.14), Vector3(bw, bh, 0.02), Color("5f7a94"))
		for wx in 2:
			for wy in 3:
				if rand.randf() < 0.3:
					s.plate(Vector3(bx + 0.18 + wx * 0.3, 1.95 + wy * 0.28, -15.12),
						Vector3(0.06, 0.08, 0.02), Color("ffd98a"))
		if i == 2:
			s.plate(Vector3(bx + bw * 0.5, 1.75 + bh + 0.2, -15.13), Vector3(0.03, 0.4, 0.02), Color("46586c"))
	# Wooden frame, sill and mullions.
	var wood := Color("b97f42")
	var dark := Color("8a5a30")
	s.plate(Vector3(0, 4.43, -14.42), Vector3(10.52, 0.26, 0.26), wood, 0.05)
	s.plate(Vector3(0, 1.47, -14.42), Vector3(10.52, 0.26, 0.26), wood, 0.05)
	s.plate(Vector3(-5.13, 2.95, -14.42), Vector3(0.26, 3.22, 0.26), wood, 0.05)
	s.plate(Vector3(5.13, 2.95, -14.42), Vector3(0.26, 3.22, 0.26), wood, 0.05)
	s.plate(Vector3(0, 1.36, -14.3), Vector3(10.9, 0.18, 0.55), dark, 0.04)
	for mx in [-1.667, 1.667]:
		s.plate(Vector3(mx, 2.95, -14.38), Vector3(0.13, 2.7, 0.18), dark)
	s.plate(Vector3(0, 3.05, -14.38), Vector3(10.0, 0.1, 0.16), dark)

func _build_sign(s):
	s.plate(Vector3(0, 5.12, -14.4), Vector3(4.9, 0.92, 0.14), Color("4a3226"), 0.05)
	for sx in [-1, 1]:
		for sy in [-1, 1]:
			s.plate(Vector3(sx * 2.28, 5.12 + sy * 0.34, -14.32), Vector3(0.06, 0.06, 0.03), Color("2e2018"), 0.015)
	var cell := 0.105
	var ox := -39.0 * cell * 0.5
	var oy := 5.12 + 2.5 * cell
	var cx := ox
	for ch in "HOBBY SHOP":
		letter(s, ch, cx, oy, cell, -14.325, Color("f2e3c2"))
		cx += 4.0 * cell

# ---------- the giant pencil on its tray ----------

func _build_pencil(s):
	var c := Vector3(0.6, 0.46, -6.1)
	var yaw := -0.1
	# Low wooden tray the pencil rests in.
	var tray_c := Vector3(0.6, 0, -6.1)
	s.plate(orient(tray_c, yaw, Vector3(0, 0.06, 0)), Vector3(11.6, 0.12, 1.7), Color("7c5230"), 0, 0, yaw)
	for side in [-1, 1]:
		s.plate(orient(tray_c, yaw, Vector3(0, 0.21, side * 0.78)), Vector3(11.6, 0.42, 0.14), Color("8a5c32"), 0.02, 0, yaw)
	for side in [-1, 1]:
		s.plate(orient(tray_c, yaw, Vector3(side * 5.73, 0.21, 0)), Vector3(0.14, 0.42, 1.7), Color("8a5c32"), 0.02, 0, yaw)
	# Hex lacquer body, faceted like a real #2 pencil; tip points left.
	var L := 10.6
	var half := L * 0.5
	var p_tip := orient(c, yaw, Vector3(-half, 0, 0))
	var p_graphite := orient(c, yaw, Vector3(-half + L * 0.045, 0, 0))
	var p_wood := orient(c, yaw, Vector3(-half + L * 0.135, 0, 0))
	var p_body := orient(c, yaw, Vector3(half - L * 0.155, 0, 0))
	var p_ferr := orient(c, yaw, Vector3(half - L * 0.065, 0, 0))
	var p_end := orient(c, yaw, Vector3(half, 0, 0))
	tube(s, p_tip, p_graphite, 0.0, 0.045, Color("3c4148"), 6)
	tube(s, p_graphite, p_wood, 0.045, 0.4, Color("e3ba82"), 7)
	tube(s, p_wood, p_body, 0.4, 0.4, Color("f28a1c"), 6)
	tube(s, p_body, p_ferr, 0.435, 0.435, Color("c9ced6"), 8)
	tube(s, p_body.lerp(p_ferr, 0.35), p_body.lerp(p_ferr, 0.35) + (p_ferr - p_body).normalized() * 0.045,
		0.447, 0.447, Color("868c94"), 8)
	tube(s, p_ferr, p_end, 0.4, 0.36, Color("ef7d9d"), 8)

# ---------- crate of paint jars with ridged lids ----------

func _build_crate_and_jars(s):
	var top := 1.37
	s.plate(Vector3(7.4, 0.62, -11.6), Vector3(4.6, 1.5, 2.7), Color("9a6a3c"), 0.06)
	for gy in [0.42, 0.72, 1.02]:
		s.plate(Vector3(7.4, gy, -10.24), Vector3(4.3, 0.05, 0.02), Color("6e4826"))
	s.plate(Vector3(8.9, 0.85, -10.24), Vector3(1.0, 0.5, 0.02), Color("e8dcc0"), 0.03)
	for i in 2:
		s.plate(Vector3(8.9, 0.95 - i * 0.18, -10.22), Vector3(0.7, 0.05, 0.02), Color("6e4826"))
	flatline(s, Vector3(5.2, top + 0.005, -12.1), Vector3(9.6, top + 0.005, -12.1), 0.05, Color("6e4826"))
	flatline(s, Vector3(5.2, top + 0.005, -11.1), Vector3(9.6, top + 0.005, -11.1), 0.05, Color("6e4826"))
	var jars := [
		[5.85, Color("d8404e")], [6.95, Color("3468d1")],
		[8.05, Color("f0b32e")], [9.15, Color("2aa794")],
	]
	for j in jars:
		var p := Vector3(j[0], top, -11.6)
		var paint: Color = j[1]
		var r := 0.42
		var h := 1.25
		tube(s, p, p + Vector3.UP * h, r, r * 0.96, paint, 12)
		tube(s, p + Vector3.UP * (h * 0.3), p + Vector3.UP * (h * 0.66), r * 1.02, r * 1.02,
			Color("f4efe2"), 12, false)
		s.plate(p + Vector3(0, h * 0.48, r * 1.04), Vector3(r * 0.85, h * 0.16, 0.03), paint, 0.02)
		var cap_h := h * 0.2
		tube(s, p + Vector3.UP * h, p + Vector3.UP * (h + cap_h), r * 1.1, r * 1.1,
			Color("efe9da"), 12)
		for i in 20:
			var ang := TAU * i / 20.0
			var dir := Vector3(cos(ang), 0, sin(ang))
			s.plate(p + Vector3.UP * (h + cap_h * 0.5) + dir * (r * 1.1 + 0.012),
				Vector3(0.06, cap_h * 0.85, 0.04), Color("d8d2c4"), 0, 0, PI * 0.5 - ang)

# ---------- scale model boxes against the wall ----------

func _build_boxes(s):
	var boxes := [
		[-9.3, 2.5, Color("d84339"), Color("f2e8d8")],
		[-7.6, 2.9, Color("2f5fb3"), Color("f0c53a")],
		[-6.1, 2.2, Color("3f8f5a"), Color("f2e8d8")],
	]
	for b in boxes:
		var bx: float = b[0]
		var bh: float = b[1]
		var art: Color = b[2]
		var accent: Color = b[3]
		var z := -14.17
		s.plate(Vector3(bx, bh * 0.5, z), Vector3(1.55, bh, 0.55), Color("caa46e"), 0.04)
		s.plate(Vector3(bx, bh * 0.5, z + 0.29), Vector3(1.45, bh * 0.88, 0.03), art, 0.03)
		s.plate(Vector3(bx - 0.42, bh * 0.5, z + 0.31), Vector3(0.45, bh * 0.5, 0.02), accent)
		for i in 3:
			s.plate(Vector3(bx + 0.3, bh * 0.82 - i * 0.14, z + 0.31), Vector3(0.5, 0.06, 0.02), Color("f2e8d8"))
		s.plate(Vector3(bx, 0.06, z + 0.29), Vector3(1.45, 0.1, 0.03), Color("8a6a42"))

# ---------- plastic runner frame with parts, lying flat ----------

func _build_runner(s):
	var c := Vector3(-5.6, 0, -7.3)
	var yaw := 0.32
	var gray := Color("8f959e")
	for side in [-1, 1]:
		s.plate(orient(c, yaw, Vector3(side * 1.15, 0.05, 0)), Vector3(0.16, 0.1, 3.3), gray, 0, 0, yaw)
	for z in [-1.3, 0, 1.3]:
		s.plate(orient(c, yaw, Vector3(0, 0.04, z)), Vector3(2.14, 0.08, 0.13), gray, 0, 0, yaw)
	# Tiny tank: hull, turret, barrel.
	var olive := Color("5c6650")
	s.plate(orient(c, yaw, Vector3(-0.45, 0.125, -1.3)), Vector3(0.55, 0.09, 0.34), olive, 0, 0, yaw)
	s.plate(orient(c, yaw, Vector3(-0.45, 0.2, -1.3)), Vector3(0.22, 0.07, 0.2), Color("4c5542"), 0, 0, yaw)
	tube(s, orient(c, yaw, Vector3(-0.6, 0.2, -1.3)), orient(c, yaw, Vector3(-1.0, 0.2, -1.3)),
		0.025, 0.025, Color("3f4636"), 6)
	# Tiny plane: fuselage, wing, tail.
	var silver := Color("b9c0c9")
	tube(s, orient(c, yaw, Vector3(-0.25, 0.115, 0)), orient(c, yaw, Vector3(0.45, 0.115, 0)),
		0.05, 0.035, silver, 8)
	s.plate(orient(c, yaw, Vector3(0.1, 0.105, 0)), Vector3(0.18, 0.03, 0.78), silver, 0, 0, yaw)
	s.plate(orient(c, yaw, Vector3(0.42, 0.105, 0)), Vector3(0.1, 0.03, 0.3), Color("8f959e"), 0, 0, yaw)
	# Wheel stubs.
	for i in 3:
		var wx := -0.55 + i * 0.4
		tube(s, orient(c, yaw, Vector3(wx, 0.08, 1.3)), orient(c, yaw, Vector3(wx, 0.17, 1.3)),
			0.055, 0.05, Color("3f444b"), 8)

# ---------- hobby screwdriver on the mat ----------

func _build_screwdriver(s):
	var c := Vector3(-6.3, 0, -3.9)
	var yaw := 0.5
	tube(s, orient(c, yaw, Vector3(-1.05, 0.27, 0)), orient(c, yaw, Vector3(0.25, 0.27, 0)),
		0.27, 0.27, Color("e0512e"), 10)
	for rx in [-0.75, -0.5, -0.25]:
		tube(s, orient(c, yaw, Vector3(rx, 0.27, 0)), orient(c, yaw, Vector3(rx + 0.06, 0.27, 0)),
			0.285, 0.285, Color("a83a22"), 10, false)
	tube(s, orient(c, yaw, Vector3(0.25, 0.27, 0)), orient(c, yaw, Vector3(1.55, 0.065, 0)),
		0.055, 0.05, Color("b9c0c9"), 8)
	s.plate(orient(c, yaw, Vector3(1.62, 0.05, 0)), Vector3(0.18, 0.06, 0.11), Color("8a9199"), 0, 0, yaw)

# ---------- warm desk lamp + glow layers ----------

func _build_lamp(s, glow):
	var base := Vector3(-8.9, 0, -9.6)
	tube(s, base, base + Vector3.UP * 0.16, 0.85, 0.8, Color("2f353c"), 12)
	tube(s, base + Vector3.UP * 0.16, Vector3(-8.35, 3.3, -9.0), 0.075, 0.075, Color("3a4149"), 8)
	tube(s, Vector3(-8.35, 3.3, -9.0), Vector3(-8.35, 3.3, -9.0) + Vector3.UP * 0.16, 0.14, 0.14, Color("262b31"), 8)
	tube(s, Vector3(-8.35, 3.46, -9.0), Vector3(-7.15, 4.15, -8.3), 0.07, 0.07, Color("3a4149"), 8)
	var S := Vector3(-7.0, 4.3, -8.2)
	var d := (Vector3(-5.2, 0.6, -5.6) - S).normalized()
	var M := S + d * 0.75
	tube(s, S, M, 0.16, 0.62, Color("c2503a"), 10, false)
	tube(s, S + d * 0.05, M - d * 0.02, 0.13, 0.56, Color("ff9d5c"), 10, false)
	# Halo and bulb glow, billboarded toward the camera.
	var rings := [
		[3.4, 0.045, Color(1.0, 0.75, 0.43, 1.0)],
		[2.2, 0.08, Color(1.0, 0.75, 0.43, 1.0)],
		[1.2, 0.13, Color(1.0, 0.82, 0.54, 1.0)],
		[0.5, 0.5, Color(1.0, 0.94, 0.75, 1.0)],
	]
	for r in rings:
		var half = r[0] * 0.5
		glow.quad(Vector3(M.x - half, M.y - half, M.z), Vector3(M.x + half, M.y - half, M.z),
			Vector3(M.x + half, M.y + half, M.z), Vector3(M.x - half, M.y + half, M.z), r[2])
	# Faint warm pool the lamp throws across the mat.
	glow.quad(Vector3(-7.3, 0.025, -6.7), Vector3(-3.5, 0.025, -6.7),
		Vector3(-3.5, 0.025, -3.7), Vector3(-7.3, 0.025, -3.7), Color(1.0, 0.82, 0.55, 0.05))

# ---------- scattered shop clutter, all low enough to never occlude ----------

func _build_clutter(s, rand):
	# Paint drops near the crate.
	var drops := [
		[4.3, -9.3, 0.14, Color("d8404e")], [4.8, -8.7, 0.1, Color("3468d1")],
		[3.9, -8.2, 0.16, Color("f0b32e")], [9.9, -9.8, 0.12, Color("2aa794")],
		[5.2, -10.1, 0.09, Color("7a4a8c")],
	]
	for t in drops:
		var p := Vector3(t[0], 0, t[1])
		tube(s, p, p + Vector3.UP * 0.02, t[2], t[2] * 0.8, t[3], 8)
	# Hex nuts and a stray screw.
	for n in [Vector3(-3.2, 0, -5.6), Vector3(-2.9, 0, -6.3)]:
		tube(s, n, n + Vector3.UP * 0.07, 0.085, 0.085, Color("7d838c"), 6)
	tube(s, Vector3(-8.2, 0.02, -4.7), Vector3(-8.2, 0.02, -4.86), 0.02, 0.02, Color("9aa0a8"), 6)
	s.plate(Vector3(-8.2, 0.02, -4.68), Vector3(0.09, 0.09, 0.03), Color("7d838c"), 0.01)

# ---------- glow-batch-only décor: window light and glass sheen ----------

func _build_window_glow(glow):
	# Cool daylight shaft falling from the window toward the mat.
	glow.quad(Vector3(-4.6, 1.7, -14.2), Vector3(4.6, 1.7, -14.2),
		Vector3(6.8, 0.03, -6.5), Vector3(-6.8, 0.03, -6.5), Color(0.81, 0.91, 1.0, 0.045))
	# Two diagonal sheen streaks on the glass.
	glow.quad(Vector3(-3.4, 1.7, -14.24), Vector3(-2.2, 1.7, -14.24),
		Vector3(-0.6, 4.2, -14.24), Vector3(-1.8, 4.2, -14.24), Color(0.85, 0.93, 1.0, 0.06))
	glow.quad(Vector3(1.6, 1.7, -14.24), Vector3(2.2, 1.7, -14.24),
		Vector3(3.4, 4.2, -14.24), Vector3(2.8, 4.2, -14.24), Color(0.85, 0.93, 1.0, 0.05))
	# Sun halo inside the window.
	for r in [[1.6, 0.05], [1.0, 0.08], [0.55, 0.12]]:
		var half = r[0] * 0.5
		glow.quad(Vector3(2.7 - half, 2.45 - half, -15.2), Vector3(2.7 + half, 2.45 - half, -15.2),
			Vector3(2.7 + half, 2.45 + half, -15.2), Vector3(2.7 - half, 2.45 + half, -15.2),
			Color(1.0, 0.89, 0.63, 1.0))
