extends RefCounted

const LEFT := 1
const RIGHT := 2
const UP := 4
const DOWN := 8
const JAB := 16
const HEAVY := 32
const BLOCK := 64
const DASH := 128
const SPECIAL := 256
const LIMIT := 7.05

var spec: Dictionary
var color: Color
var x: float
var face: int
var alt := 0.0
var vy := 0.0
var vx := 0.0
var push := 0.0
var hp := 100.0
var trailing_hp := 100.0
var power := 38.0
var move := ""
var elapsed := 0.0
var windup := 0.0
var hold := 0.0
var recovery := 0.0
var connected := false
var guard := false
var duck := false
var stun := 0.0
var collapse := 0.0
var dash := 0.0
var dash_delay := 0.0
var previous := 0
var special_label := 0.0
var combo := 0
var chain := 0.0

func _init(data: Dictionary, paint: Color, direction: int):
	spec = data
	color = paint
	face = direction
	x = -3.66*direction

func extension() -> float:
	if move.is_empty():
		return 0
	if elapsed < windup:
		return pow(elapsed/windup,3)
	if elapsed < windup+hold:
		return 1
	return maxf(0.0,1.0-(elapsed-windup-hold)/recovery*1.75)

func active() -> bool:
	return not move.is_empty() and not connected and elapsed >= windup and elapsed < windup+hold

func reach() -> float:
	if move == "special":
		match spec.id:
			"bulwark": return 3.98
			"titan": return 2.69
			"specter": return 3.34
	return 2.98 if move == "heavy" else 2.79

func attack(kind: String):
	move = kind
	connected = false
	elapsed = 0
	var pace := 1.36-float(spec.speed)*0.0049
	match move:
		"jab":
			windup = 0.086*pace
			hold = 0.085
			recovery = 0.186*pace
		"heavy":
			windup = 0.236*pace
			hold = 0.113
			recovery = 0.341*pace
		"special":
			power -= 50
			special_label = 0.84
			windup = 0.211*pace
			hold = 0.234
			recovery = 0.401*pace
			if spec.id == "tempest" and alt <= 0:
				vy = 8.3

func tick(dt: float, keys: int, other):
	var edge := keys & ~previous
	previous = keys
	trailing_hp = move_toward(trailing_hp,hp,dt*27)
	power = minf(100,power+dt*(1.12+spec.energy*0.02))
	stun = maxf(stun-dt,0)
	dash_delay = maxf(dash_delay-dt,0)
	dash = maxf(dash-dt,0)
	special_label = maxf(special_label-dt,0)
	chain = maxf(chain-dt,0)
	if chain == 0:
		combo = 0
	if move != "":
		elapsed += dt
		if elapsed >= windup+hold+recovery:
			move = ""
	var axis := int(bool(keys&RIGHT))-int(bool(keys&LEFT))
	guard = false
	duck = false
	if move.is_empty() and stun <= 0 and dash <= 0:
		face = 1 if other.x >= x else -1
		guard = bool(keys&BLOCK) and alt <= 0
		duck = bool(keys&DOWN) and alt <= 0
		if not guard:
			if edge&UP and alt <= 0:
				vy = 8.56+spec.agility*0.032
			if edge&DASH and dash_delay <= 0:
				dash = 0.159
				dash_delay = 0.677-spec.agility*0.0025
				vx = (axis if axis != 0 else face)*(10.0+spec.speed*0.034)
			elif keys&SPECIAL and power >= 50:
				attack("special")
			elif keys&HEAVY:
				attack("heavy")
			elif keys&JAB:
				attack("jab")
	if dash <= 0:
		var target_vx: float = axis*(2.075+spec.speed*0.043)
		if guard or duck:
			target_vx *= 0.24
		if stun > 0:
			target_vx = 0
		elif move != "":
			target_vx *= 0.29
			if move=="special" and elapsed < windup+hold:
				match spec.id:
					"vanguard": target_vx = 9.7*face
					"specter": target_vx = 12.8*face
					"tempest":
						target_vx = 10.93*face
						if elapsed > windup:
							vy = -9.5
			elif move=="heavy" and elapsed < windup:
				target_vx += 1.41*face
		vx = move_toward(vx,target_vx,dt*(32+spec.agility*0.24))
	x = clampf(x+dt*(vx+push),-LIMIT,LIMIT)
	push = move_toward(push,0.0,dt*31.78)
	vy -= 26.2*dt
	alt = maxf(0,alt+dt*vy)
	if alt <= 0:
		vy = 0

func receive(attacker, kind: String) -> bool:
	var grab: bool = kind=="special" and attacker.spec.id=="titan"
	var guarded: bool = guard and not grab
	var damage := 7.5 if kind=="jab" else (15.4 if kind=="heavy" else 23.0)
	damage *= (0.575+attacker.spec.attack*0.0058)*(1.42-spec.defense*0.0056)
	if guarded:
		damage *= 0.1 if spec.id=="bulwark" else 0.175
	else:
		stun = 0.211 if kind=="jab" else (0.35 if kind=="heavy" else 0.43)
		move = ""
		dash = 0.0
		guard = false
		attacker.combo += 1
		attacker.chain = 0.84
		if kind=="special":
			vy = 8.72 if grab else 5.8
	hp = maxf(0,hp-damage)
	var strength := 2.8 if kind=="jab" else (7.12 if kind=="heavy" else 10.18)
	push = signf(x-attacker.x)*strength*(0.53 if guarded else 1.0)
	power = minf(100,power+5.5)
	if kind != "special":
		attacker.power = minf(100,attacker.power+(11 if kind=="jab" else 16))
	return guarded
