extends Node3D
const Enamel = preload("res://enamel.gd")
const INK := Color("101a35")
const AQUA := Color("47eeff")
const GOLD := Color("ffc546")
const ICE := Color("dbf8ff")

func _ready():
	var s = Enamel.new()
	var glow = Enamel.new(true)
	var rand := RandomNumberGenerator.new()
	rand.seed = 4712
	# Deep grandstand, each tier a separate ribbon of light.
	s.plate(Vector3(0,4,-11),Vector3(38,20,0.3),Color("0b142e"))
	for tier in 4:
		var y := tier*1.32+0.48
		var z := -7.5-tier*0.78
		s.plate(Vector3(0,y,z),Vector3(33,0.36,0.35),Color("23396a"))
		s.plate(Vector3(0,y+0.11,z+0.2),Vector3(33,0.042,0.04),Color("6488cf"))
		for j in range(-40,41):
			if absi(j)%12 > 9:
				continue
			for k in 3:
				var px := j*0.36+rand.randf_range(-0.12,0.12)
				var py := y+0.33+k*0.28+rand.randf_range(-0.09,0.09)
				var light: Color = [Color("35478d"),Color("5267ac"),Color("345197"),AQUA,Color("ff707f"),GOLD,ICE][rand.randi_range(0,6)]
				var cell := Vector3(px,py,z-0.14)
				s.plate(cell,Vector3(0.095,rand.randf_range(0.06,0.20),0.025),light.darkened(rand.randf_range(0.08,0.63)),0,rand.randf_range(-0.3,0.3))
				if rand.randf() < 0.065:
					glow.plate(cell+Vector3(0,0,0.04),Vector3(0.27,0.15,0.02),Color(light,0.13))
	for side in [-1,1]:
		var shade := AQUA if side < 0 else Color("ff586c")
		for i in 3:
			var x: float = (4.6+i*4.55)*side
			s.plate(Vector3(x,3.6,-7.3),Vector3(0.66,8.3,0.62),INK)
			for r in [-1,1]:
				s.plate(Vector3(x+r*0.27,3.6,-6.95),Vector3(0.06,8,0.04),Color("476498"))
				for j in 6:
					s.plate(Vector3(x,0.9+j,-6.98),Vector3(0.06,1.12,0.08),Color("344770"),0,r*0.54)
			s.plate(Vector3(x,4.88,-6.8),Vector3(1.68,0.89,0.42),Color("233659"),0.12)
			for col in range(-2,3):
				for row in 2:
					s.plate(Vector3(x+col*0.3,4.73+row*0.3,-6.52),Vector3(0.23,0.2,0.1),ICE,0.045)
			glow.quad(Vector3(x-0.8,4.91,-6.49),Vector3(x+0.8,4.91,-6.49),
				Vector3(x-side*3+2.6,-0.1,-2.8),Vector3(x-side*3-2.6,-0.1,-2.8),Color(0.45,0.8,1,0.09))
		# Directional plinths frame the combat lane.
		for i in 3:
			var x: float = side*(2.35+4.5*i)
			s.plate(Vector3(x,0.26,-4.85),Vector3(4.4,0.86,0.6),Color("26355e"),0.1)
			s.plate(Vector3(x,0.58,-4.52),Vector3(4.24,0.064,0.04),shade)
			s.plate(Vector3(x,0.23,-4.52),Vector3(3.8,0.34,0.03),INK,0.06)
			for n in 13:
				s.plate(Vector3(x+(n-6)*0.27,0.24,-4.47),Vector3(0.13,0.18,0.04),shade.darkened(0.4),0,-side*0.4)
	# Central gantry and a three-dimensional monogram.
	s.plate(Vector3(0,2.81,-6.72),Vector3(7.82,3.54,0.64),Color("39578e"),0.48)
	s.plate(Vector3(0,2.81,-6.28),Vector3(7.6,3.34,0.5),INK,0.4)
	for j in [-1,1]:
		s.plate(Vector3(0,2.81+1.48*j,-5.93),Vector3(6.24,0.044,0.03),Color("70a7d7"))
		for k in 3:
			for d in [-1,1]:
				s.plate(Vector3(j*(2.28+k*0.43),2.81+d*0.29,-5.94),Vector3(0.19,0.73,0.04),AQUA.darkened(0.22*k) if j<0 else GOLD.darkened(0.22*k),0,j*d*-0.61)
	for band in 15:
		s.plate(Vector3(0,1.58+band*0.176,-5.98),Vector3(6.92,0.038,0.02),Color("182a4d"))
	for d in [-1,1]:
		var x: float = d*0.78
		s.plate(Vector3(x,2.81,-5.88),Vector3(1.37,1.58,0.1),ICE if d<0 else GOLD,0.29,-0.16)
		s.plate(Vector3(x,2.81,-5.78),Vector3(0.69,0.91,0.12),INK,0.14,-0.16)
	s.plate(Vector3(0.22,2.75,-5.63),Vector3(0.31,1.35,0.16),GOLD,0,-0.16)
	# Inlaid deck panels, timing marks and perimeter lanes.
	s.plate(Vector3(0,-0.16,0),Vector3(29,0.3,14),Color("2b4060"))
	for x in range(-6,7):
		for z in range(-3,4):
			s.plate(Vector3(x*2,-0.049,z*2),Vector3(1.984,0.1,1.98),Color("557395") if (x+z)%2 else Color("506d90"))
			for corner in [-1,1]:
				s.plate(Vector3(x*2+corner*0.88,0.003,z*2+0.89),Vector3(0.082,0.002,0.08),Color("354c6e"))
	for r in [2.15,2.32,4.52,5.4,6.6]:
		s.hoop(Vector3(0,0.012,0),r,0.04,Color("adcee1"))
	for i in 32:
		s.hoop(Vector3(0,0.015,0),4.45,0.14,Color("88acc9"),6,i*TAU/32.0,0.163)
	for j in [-1,1]:
		s.plate(Vector3(0,0.02,3.52*j),Vector3(24,0.018,0.39),INK)
		s.plate(Vector3(0,0.04,3.52*j),Vector3(24,0.018,0.12),AQUA)
		s.plate(Vector3(0,0.02,3.17*j),Vector3(24,0.018,0.048),ICE)
		for i in range(-28,29):
			s.plate(Vector3(i*0.38,0.036,3.97*j),Vector3(0.21,0.016,0.25),GOLD if absi(i)%9<4 else INK,0,0,0.55)
		for k in range(-8,9):
			s.plate(Vector3(7.4*j,0.023,k*0.36),Vector3(0.11,0.014,0.24),GOLD)
	for i in range(-4,5):
		s.plate(Vector3(0,0.019,i*0.43),Vector3(0.075,0.012,0.25),ICE)
	s.finish(self)
	glow.finish(self)
