extends Node3D
# Skeleton faces right. Every hard surface is a solid, independently posed part.
const Enamel = preload("res://enamel.gd")
const INK := Color("10182b")
const RUBBER := Color("26344f")
const METAL := Color("6685a3")
const WHITE := Color("edf6ff")
const GOLD := Color("ffbe2d")
const LIGHT := Color("65fcff")
var body: MeshInstance3D
var head: MeshInstance3D
var shoulders := []
var arms := []
var arms_lower := []
var fists := []
var legs := []
var knees := []
var shoes := []
var mast: Node3D
var shield: MeshInstance3D
var shade: MeshInstance3D
var unit: String
var paint: Color
var trim: Color
var visor: Color
var heavy: bool
var scale_factor: float
var stride := 0.0

func setup(spec: Dictionary, color: Color):
	unit = spec.id
	paint = color
	heavy = unit in ["bulwark","titan"]
	trim = WHITE if unit in ["vanguard","tempest","helios"] else RUBBER
	visor = LIGHT if unit not in ["specter","tempest","bulwark"] else (Color("94ffe3") if unit=="specter" else GOLD)
	scale_factor = 1.11 if heavy else (0.97 if unit=="specter" else 1.0)
	mast = Node3D.new()
	add_child(mast)
	var shadow := Enamel.new(true)
	shadow.hoop(Vector3(0,0.065,0),1.38,1.38,Color(0.014,0.04,0.12,0.33),40)
	shadow.hoop(Vector3(0,0.067,0),1.07,1.07,Color(0.014,0.04,0.12,0.36),40)
	shade = shadow.finish(self)
	var glass := Enamel.new(true)
	for i in 9:
		var a := (i-4)*0.19
		glass.plate(Vector3(0.4+cos(a)*1.42,1.51+sin(a)*1.85,0.32),Vector3(0.22,0.34,0.97),Color(LIGHT,0.47),0.05,a)
	shield = glass.finish(mast)
	head = helmet()
	body = torso()
	for side in [-1,1]:
		var joint := Enamel.new()
		joint.plate(Vector3.ZERO,Vector3(0.73,0.54,0.84),INK,0.12)
		joint.plate(Vector3(0,0.07,0.025),Vector3(0.83,0.56,0.88),paint,0.14,side*-0.1)
		joint.plate(Vector3(0,0.17,0.47),Vector3(0.56,0.11,0.045),trim,0.025,side*-0.1)
		joint.plate(Vector3(side*0.19,-0.026,0.48),Vector3(0.13,0.13,0.04),GOLD,0.04)
		shoulders.append(joint.finish(mast))
		arms.append(strut(0.33,RUBBER))
		arms_lower.append(strut(0.39,METAL))
		fists.append(gauntlet())
		legs.append(strut(0.37,INK))
		var shin := Enamel.new()
		shin.plate(Vector3.ZERO,Vector3(0.54,0.96,0.64),trim,0.095)
		shin.plate(Vector3(0.095,0.19,0.045),Vector3(0.54,0.57,0.69),paint,0.12)
		shin.plate(Vector3(0.14,0.22,0.396),Vector3(0.21,0.13,0.03),INK,0.043)
		shin.plate(Vector3(0.14,0.22,0.424),Vector3(0.11,0.058,0.022),LIGHT)
		knees.append(shin.finish(mast))
		var shoe := Enamel.new()
		shoe.plate(Vector3(0.11,-0.135,0),Vector3(0.97,0.19,0.71),INK,0.052)
		shoe.plate(Vector3(0.11,0.012,0),Vector3(0.91,0.31,0.68),paint,0.071)
		shoe.plate(Vector3(0.41,0.017,0),Vector3(0.38,0.26,0.71),Color("da4044") if unit=="vanguard" else trim,0.072)
		shoe.plate(Vector3(-0.14,0.01,0.35),Vector3(0.21,0.067,0.025),GOLD)
		shoes.append(shoe.finish(mast))

func helmet() -> MeshInstance3D:
	var m := Enamel.new()
	var shell := trim if unit in ["vanguard","specter"] else paint
	m.plate(Vector3.ZERO,Vector3(1.17,0.98,1.02),INK,0.25)
	m.plate(Vector3(0,0.15,0.016),Vector3(1.28,0.83,1.08),shell,0.23)
	m.plate(Vector3(0,-0.044,0.501),Vector3(1.13,0.52,0.21),INK,0.115)
	m.plate(Vector3(0,0.004,0.62),Vector3(1.01,0.118,0.07),visor.darkened(0.35),0.042)
	for d in [-1,1]:
		m.plate(Vector3(d*0.238,0.032,0.665),Vector3(0.39,0.133,0.064),visor,0.033,d*0.18)
		m.plate(Vector3(d*0.213,0.05,0.698),Vector3(0.23,0.05,0.018),WHITE,0,d*0.18)
		m.plate(Vector3(d*0.289,0.183,0.609),Vector3(0.61,0.13,0.13),shell,0.026,d*0.18)
		m.plate(Vector3(d*0.575,-0.187,0.375),Vector3(0.194,0.55,0.42),shell,0.08,d*0.16)
		m.plate(Vector3(d*0.641,-0.028,-0.052),Vector3(0.186,0.48,0.5),INK,0.077)
		m.plate(Vector3(d*0.73,-0.012,-0.05),Vector3(0.102,0.313,0.34),paint,0.05)
		m.plate(Vector3(d*0.784,0.01,-0.04),Vector3(0.018,0.137,0.173),visor)
		match unit:
			"vanguard":
				m.plate(Vector3(0.39*d,0.46,0.669),Vector3(0.172,1.03,0.11),GOLD,0.036,-0.97*d)
				m.plate(Vector3(0.32*d,0.42,0.737),Vector3(0.045,0.8,0.02),Color("fff39b"),0,-0.97*d)
			"bulwark":
				m.plate(Vector3(0.48*d,0.43,0.14),Vector3(0.16,0.41,0.86),RUBBER,0.063)
				m.plate(Vector3(0.423*d,0.323,0.589),Vector3(0.25,0.08,0.046),GOLD)
			"specter":
				m.plate(Vector3(d*0.61,0.438,-0.234),Vector3(0.157,1.13,0.29),paint,0.074,d*-0.33,d*0.96)
			"helios":
				m.plate(Vector3(d*0.604,0.371,-0.284),Vector3(0.155,0.637,0.28),trim,0.061)
			"tempest":
				for fin in 2:
					m.plate(Vector3(d*(0.71+0.18*fin),0.52-0.21*fin,-0.155),Vector3(0.185,0.964,0.33),WHITE if fin==0 else paint,0.06,-d*0.64)
			"titan":
				m.plate(Vector3(d*0.672,0.31,0.17),Vector3(0.158,0.74,0.58),RUBBER,0.051)
				m.plate(Vector3(d*0.396,-0.28,0.66),Vector3(0.21,0.23,0.14),paint,0.044)
	m.plate(Vector3(0,-0.289,0.577),Vector3(0.67,0.354,0.21),trim,0.08)
	for k in range(-1,2):
		m.plate(Vector3(0.129*k,-0.28,0.699),Vector3(0.063,0.176,0.026),INK)
	m.plate(Vector3(0,0.36,0.577),Vector3(0.312,0.364,0.227),paint if unit!="titan" else INK,0.07)
	m.plate(Vector3(0,0.353,0.708),Vector3(0.163,0.162,0.087),Color("f2383d") if unit=="vanguard" else visor,0.038)
	if unit=="helios":
		m.plate(Vector3(0,0.59,0.12),Vector3(0.37,0.29,0.93),RUBBER,0.044)
		m.plate(Vector3(0,0.6,0.601),Vector3(0.25,0.14,0.044),LIGHT)
	if unit=="specter":
		m.plate(Vector3(0,-0.329,0.711),Vector3(0.947,0.28,0.101),paint,0.091)
	return m.finish(mast)

func torso() -> MeshInstance3D:
	var m := Enamel.new()
	m.plate(Vector3(0,-0.2,0),Vector3(0.84,0.87,0.72),INK,0.16)
	m.plate(Vector3(0,-0.4,0.02),Vector3(0.97,0.21,0.84),trim,0.053)
	m.plate(Vector3(0,-0.39,0.45),Vector3(0.23,0.18,0.12),GOLD,0.044)
	m.plate(Vector3.ZERO,Vector3(1.26,0.61,0.9),paint,0.15)
	m.plate(Vector3(0,0.31,0),Vector3(0.7,0.31,0.59),INK,0.074)
	for d in [-1,1]:
		m.plate(Vector3(d*0.356,0.107,0.425),Vector3(0.601,0.219,0.2),trim,0.046,d*0.29)
		m.plate(Vector3(d*0.375,-0.09,0.46),Vector3(0.279,0.113,0.11),GOLD,0.026,d*0.26)
		m.plate(Vector3(d*0.26,0.013,-0.536),Vector3(0.424,0.98,0.32),RUBBER,0.085)
		if unit=="tempest":
			for blade in 3:
				m.plate(Vector3(d*(1.05+blade*0.123),0.571-blade*0.29,-0.656),Vector3(1.96-blade*0.21,0.31,0.29),WHITE if blade==0 else paint,0.092,d*0.72)
	if unit=="specter":
		for k in 2:
			m.plate(Vector3(-1.11,0.24+k*0.17,-0.38),Vector3(1.54,0.142,0.14),paint,0.036,0.25-0.51*k)
	m.plate(Vector3(0,0.05,0.572),Vector3(0.38,0.38,0.152),INK,0.095)
	m.plate(Vector3(0,0.05,0.665),Vector3(0.246,0.246,0.067),Color("ff4347") if unit=="vanguard" else visor,0.068)
	return m.finish(mast)

func gauntlet() -> MeshInstance3D:
	var m := Enamel.new()
	m.plate(Vector3(-0.18,0,0),Vector3(0.614,0.66,0.65),INK,0.122)
	m.plate(Vector3(-0.206,0.02,0),Vector3(0.512,0.739,0.712),paint,0.14)
	m.plate(Vector3(0.126,0.012,0),Vector3(0.498,0.59,0.577),trim,0.109)
	m.plate(Vector3(-0.215,0.004,0.366),Vector3(0.249,0.347,0.055),RUBBER,0.064)
	m.plate(Vector3(-0.201,0.014,0.411),Vector3(0.102,0.202,0.037),visor,0.027)
	for n in [-1,0,1]:
		m.plate(Vector3(0.354,n*0.163,0.013),Vector3(0.139,0.135,0.489),RUBBER,0.034)
	match unit:
		"bulwark":
			m.plate(Vector3(0.237,0.044,0.087),Vector3(0.505,1.123,0.752),INK,0.12)
			m.plate(Vector3(0.25,0.036,0.24),Vector3(0.654,1.063,0.52),paint,0.144)
			for n in [-1,1]:
				m.plate(Vector3(0.233,n*0.128,0.511),Vector3(0.1,0.369,0.04),GOLD,0.024,n*0.671)
		"helios":
			m.plate(Vector3(0.213,0,0),Vector3(0.95,0.707,0.707),RUBBER,0.16)
			m.plate(Vector3(0.3,0,0),Vector3(0.338,0.755,0.753),paint,0.07)
			m.plate(Vector3(0.699,0,0),Vector3(0.047,0.471,0.478),LIGHT,0.02)
		"titan":
			for n in [-1,1]:
				m.plate(Vector3(0.255,n*0.32,0),Vector3(0.837,0.263,0.701),paint,0.085,-n*0.168)
				m.plate(Vector3(0.626,n*0.22,0),Vector3(0.223,0.333,0.637),RUBBER,0.054)
		"specter":
			m.plate(Vector3(0.229,0.254,0.201),Vector3(1.166,0.155,0.17),paint,0.064,-0.09)
	return m.finish(mast)

func strut(width: float, color: Color) -> MeshInstance3D:
	var m := Enamel.new()
	m.plate(Vector3.ZERO,Vector3(width,1,width),color,0.071)
	m.plate(Vector3(0,0.26,0),Vector3(width*1.14,0.212,width*1.14),METAL,0.046)
	return m.finish(mast)

func link(part: MeshInstance3D, a: Vector3, b: Vector3):
	part.position = (a+b)*0.5
	part.quaternion = Quaternion(Vector3.UP,(b-a).normalized())
	part.scale = Vector3(1,(b-a).length()+0.108,1)

func pose(f, t: float, dt: float):
	var inv := 1.0 if f.face > 0 else -1.0
	position.x = f.x
	shade.scale = Vector3(1.0-f.alt*0.12,1,0.58-f.alt*0.05)*scale_factor
	mast.scale = Vector3(inv,1,1)*scale_factor
	mast.position.y = f.alt
	var run := clampf(absf(f.vx)*0.19,0,1)
	stride += dt*f.vx*inv*3.4
	var wave := sin(stride)*run
	var air := clampf(f.alt*2.6,0,1)
	var hurt := clampf(f.stun*6.8,0,1)
	var punch: float = f.extension()
	var cross: bool = f.move != "jab"
	var guard := 1.0 if f.guard else 0.0
	var low := 1.0 if f.duck else 0.0
	var out: float = f.collapse
	var lean: float = 0.07*run+0.22*punch-0.35*hurt+0.13*low
	var bob := sin(t*4.6+f.x*0.317)*0.035+run*absf(wave)*0.11-0.18*guard-0.43*low-0.15*air
	var hip := Vector3(0,1.094+bob,0)
	body.position = hip+Vector3(lean,0.535,0)
	body.rotation = Vector3(-0.04,0.52+punch*(0.55 if cross else -0.4),-lean)
	head.position = body.position+Vector3(lean*0.564,0.795,0.047)
	head.rotation = Vector3(0.05+low*0.24,0.69+wave*0.046,-0.05+hurt*0.305-punch*0.108)
	shield.visible = f.guard
	mast.rotation.z = out*1.53
	mast.position.y += out*0.64
	for i in 2:
		var sign_x := i*2-1
		var foot := Vector3(sign_x*(0.529-wave*0.39)+air*sign_x*0.21,0.245+maxf(0,cos(stride)*sign_x*run*0.29)+air*(0.29 if i==0 else 0.061),-sign_x*0.21)
		var socket := hip + Vector3(sign_x*0.232,0,-sign_x*0.13)
		var knee := socket.lerp(foot,0.46) + Vector3(0.15+low*0.24+air*0.157,0,0)
		shoes[i].position = foot
		shoes[i].rotation.z = (foot.y-0.245)*0.52
		link(legs[i],socket,knee)
		link(knees[i],knee,foot)
		var reach := punch if cross == (i==0) else 0.0
		var shoulder := body.position+Vector3(sign_x*0.577+reach*0.456,0.117,-sign_x*0.412)
		shoulders[i].position = shoulder
		shoulders[i].rotation.z = reach*0.22
		var hand := hip+Vector3(0.611+sign_x*0.464,0.421+sign_x*0.055+sin(t*4.6+i)*0.072,-sign_x*0.573)
		hand.x += wave*sign_x*0.143-hurt*0.55
		hand.y += air*0.18-hurt*0.24
		hand = hand.lerp(hip+Vector3(0.856+i*0.178,0.914+i*0.375,-sign_x*0.452),guard)
		hand = hand.lerp(hip+Vector3(2.02 if cross else 1.922,0.62 if cross else 0.696,-sign_x*0.2),reach)
		var elbow := shoulder.lerp(hand,0.48)+Vector3(-0.243,-0.433,-sign_x*0.161)*(1.0-reach)
		link(arms[i],shoulder,elbow)
		link(arms_lower[i],elbow,hand)
		fists[i].position = hand
		fists[i].rotation.z = (0.448+guard*0.483)*(1.0-reach)-hurt*0.82
		fists[i].scale = Vector3.ONE*(1.0+reach*0.237)
