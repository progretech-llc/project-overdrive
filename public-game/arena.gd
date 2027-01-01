extends Node3D
const Stadium = preload("res://stadium.gd")
const Rig = preload("res://rig.gd")
const Fighter = preload("res://fighter.gd")
const Hud = preload("res://hud.gd")
const Effects = preload("res://effects.gd")
const ACCEPT := 512
const PAUSE := 1024
const GARAGE := 2048
const CREDITS := 4096
const MUTE := 8192
const TOWN := 16384
const District = preload("res://riverside.gd")
const SWATCHES := ["#f1f7ff","#fe4e67","#ff8a25","#fccc3c","#35edbc","#27cdff","#7065fb","#ed61d8","#364566"]
const BASE := Vector3(0,6.42,20.2)
const LOOK := Vector3(0,1.93,0)

var roster: Array = JSON.parse_string(FileAccess.get_file_as_string("res://roster.json"))
var units := []
var models := []
var camera: Camera3D
var time := 0.0
var remaining := 75.0
var state := ""
var back := ""
var menu := 0
var menu_items := []
var selected := 0
var paint := Color.WHITE
var preview := 0
var preview_color := Color.WHITE
var paint_index := 0
var row := 0
var slot := 1
var wins := 0
var crowns := 0
var stage := 0
var match_stage := 0
var title := ""
var victor := -1
var finale := false
var last_keys := 0
var cpu_keys := 0
var cpu_timer := 0.0
var freeze := 0.0
var shake := 0.0
var dolly := 0.0
var lift := 0.0
var ending := -1.0
var bursts := []
var bolts := []
var browser
var hud: Control
var audio := Effects.new()
var save_warning := false
var preview_rig
var preview_unit
var floor_set
var neighborhood
var street=Vector2(-6.0,.32)
var facing=0.
var journey=false
var challenge=false
var door=""
var reveal=0.
var token_message=""
var next_save=0.

func _ready():
	if OS.has_feature("web"):
		browser = JavaScriptBridge.get_interface("window")
		if browser.overdriveSlot != null:
			slot = clampi(int(browser.overdriveSlot),1,3)
	load_profile()
	if browser and browser.overdriveQuality!=null:
		Rig.quality=clampi(int(browser.overdriveQuality),0,3)
		Rig.calm=browser.overdriveCalm==true
	floor_set=Stadium.new()
	add_child(floor_set)
	camera = Camera3D.new()
	add_child(camera)
	camera.fov = 22.8
	place_camera()
	add_child(audio)
	var ui := CanvasLayer.new()
	add_child(ui)
	hud = Hud.new()
	hud.game = self
	ui.add_child(hud)
	hud.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	start_match()
	if browser and browser.overdriveTown==true:visit()

func profile_path() -> String:
	return "user://overdrive-%d.json" % slot

func find_bot(id: String) -> int:
	for i in roster.size():
		if roster[i].id==id:
			return i
	return 0

func load_profile():
	var raw := ""
	if browser:
		if browser.overdriveSave is String:
			raw = browser.overdriveSave
	elif FileAccess.file_exists(profile_path()):
		raw = FileAccess.get_file_as_string(profile_path())
	var record = JSON.parse_string(raw) if not raw.is_empty() else null
	if not record is Dictionary:
		record = {}
	var id := str(record.get("bot","vanguard"))
	var tint := str(record.get("paint",""))
	if browser and browser.overdriveBot is String and browser.overdriveBot != "":
		if id != browser.overdriveBot:
			tint = ""
			record["round"] = 0
		id = browser.overdriveBot
	if browser and browser.overdrivePaint is String and browser.overdrivePaint != "":
		tint = browser.overdrivePaint
	selected = find_bot(id)
	paint = Color.from_string(tint,Color(roster[selected].color))
	paint.a = 1.0
	wins = clampi(str(record.get("wins",0)).to_int(),0,9999999)
	crowns = clampi(str(record.get("crowns",0)).to_int(),0,9999999)
	stage = clampi(str(record.get("round",0)).to_int(),0,roster.size()-2)

func persist():
	var payload := JSON.stringify({"version":1,"slot":slot,"wins":wins,"crowns":crowns,"round":stage,
		"bot":roster[selected].id,"paint":"#"+paint.to_html(false)})
	if browser:
		save_warning = browser.overdriveCommit == null
		if not save_warning:
			browser.overdriveCommit(payload)
		return
	var path := profile_path()
	var file := FileAccess.open(path+".tmp",FileAccess.WRITE)
	if not file:
		save_warning = true
		return
	file.store_string(payload)
	file.flush()
	save_warning = file.get_error() != OK
	file.close()
	if not save_warning:
		save_warning = DirAccess.rename_absolute(path+".tmp",path) != OK

func transition(next: String):
	state = next
	menu = 0
	match state:
		"paused": menu_items = ["Resume","Workshop","Restart bout","Credits","Neighborhood"]
		"result": menu_items = ["Next rival" if victor==0 and not finale else ("New tournament" if finale else "Rematch"),"Workshop","Credits"]
		_: menu_items = []
	if next=="result" and challenge:menu_items=["Back to town","Rematch","Credits"]
	if browser:
		browser.overdriveState = state

func start_match():
	if preview_rig:
		preview_rig.queue_free()
		preview_rig = null
	for rig in models:
		rig.queue_free()
	units.clear()
	models.clear()
	bursts.clear()
	bolts.clear()
	match_stage = stage
	var opponent := (selected+stage+1)%roster.size()
	for i in 2:
		var spec: Dictionary = roster[selected if i==0 else opponent]
		var unit := Fighter.new(spec,paint if i==0 else Color(spec.color),1-i*2)
		units.append(unit)
		var model := Rig.new()
		add_child(model)
		model.setup(spec,unit.color)
		models.append(model)
		model.pose(unit,time,0)
	remaining = 75.0
	cpu_keys = 0
	cpu_timer = 1.98
	freeze = 0
	shake = 0
	ending = -1
	victor = -1
	finale = false
	place_camera()
	transition("battle")

func open_workshop():
	preview = selected
	preview_color = paint
	row = 0
	paint_index = 0
	transition("select")
	place_camera()
	for model in models:
		model.hide()
	show_preview()

func show_preview():
	if preview_rig:
		preview_rig.queue_free()
	preview_unit = Fighter.new(roster[preview],preview_color,1)
	preview_unit.x = -3.71
	preview_rig = Rig.new()
	add_child(preview_rig)
	preview_rig.setup(roster[preview],preview_color)
	preview_rig.scale = Vector3.ONE*(1.34 if preview_rig.heavy else 1.46)
	preview_rig.pose(preview_unit,time,0)

func close_workshop(apply_choice: bool):
	if back=="district":
		if apply_choice:
			if selected!=preview:stage=0
			selected=preview
			paint=preview_color
			persist()
		preview_rig.queue_free()
		preview_rig=null
		show_street()
		return
	if apply_choice:
		if selected != preview:
			stage = 0
		selected = preview
		paint = preview_color
		persist()
		start_match()
	else:
		preview_rig.queue_free()
		preview_rig = null
		for model in models:
			model.show()
		transition(back)

func poll() -> int:
	var mask := 0
	if browser:
		if browser.overdriveInput != null:
			mask |= int(browser.overdriveInput)&32767
		audio.muted = browser.overdriveMuted == true
	if Input.is_key_pressed(KEY_LEFT) or Input.is_physical_key_pressed(KEY_A): mask |= 1
	if Input.is_key_pressed(KEY_RIGHT) or Input.is_physical_key_pressed(KEY_D): mask |= 2
	if Input.is_key_pressed(KEY_UP) or Input.is_physical_key_pressed(KEY_W) or Input.is_key_pressed(KEY_SPACE): mask |= 4
	if Input.is_key_pressed(KEY_DOWN) or Input.is_physical_key_pressed(KEY_S): mask |= 8
	if Input.is_physical_key_pressed(KEY_J): mask |= 16
	if Input.is_physical_key_pressed(KEY_K): mask |= 32
	if Input.is_physical_key_pressed(KEY_L): mask |= 64
	if Input.is_key_pressed(KEY_SHIFT): mask |= 128
	if Input.is_physical_key_pressed(KEY_U): mask |= 256
	if Input.is_key_pressed(KEY_ENTER) or Input.is_key_pressed(KEY_KP_ENTER): mask |= ACCEPT
	if Input.is_key_pressed(KEY_ESCAPE) or Input.is_physical_key_pressed(KEY_P): mask |= PAUSE
	if Input.is_physical_key_pressed(KEY_N):mask|=TOWN
	if Input.is_physical_key_pressed(KEY_B): mask |= GARAGE
	if Input.is_physical_key_pressed(KEY_C): mask |= CREDITS
	if Input.is_physical_key_pressed(KEY_M): mask |= MUTE
	for pad in Input.get_connected_joypads():
		var x := Input.get_joy_axis(pad,JOY_AXIS_LEFT_X)
		var y := Input.get_joy_axis(pad,JOY_AXIS_LEFT_Y)
		if x < -0.48 or Input.is_joy_button_pressed(pad,JOY_BUTTON_DPAD_LEFT): mask |= 1
		if x > 0.48 or Input.is_joy_button_pressed(pad,JOY_BUTTON_DPAD_RIGHT): mask |= 2
		if y < -0.6 or Input.is_joy_button_pressed(pad,JOY_BUTTON_DPAD_UP): mask |= 4
		if y > 0.6 or Input.is_joy_button_pressed(pad,JOY_BUTTON_DPAD_DOWN): mask |= 8
		if Input.is_joy_button_pressed(pad,JOY_BUTTON_X): mask |= 16
		if Input.is_joy_button_pressed(pad,JOY_BUTTON_Y): mask |= 32
		if Input.is_joy_button_pressed(pad,JOY_BUTTON_LEFT_SHOULDER): mask |= 64
		if Input.is_joy_button_pressed(pad,JOY_BUTTON_RIGHT_SHOULDER): mask |= 128
		if Input.is_joy_button_pressed(pad,JOY_BUTTON_B): mask |= 256
		if Input.is_joy_button_pressed(pad,JOY_BUTTON_A): mask |= 4 if state=="battle" else ACCEPT
		if Input.is_joy_button_pressed(pad,JOY_BUTTON_BACK):mask|=TOWN
		if Input.is_joy_button_pressed(pad,JOY_BUTTON_START): mask |= PAUSE
	return mask

func navigate(edge: int):
	if edge&TOWN and state in ["battle","paused","result"]:
		visit()
		return
	if state in ["room","district","talk","homecoming","crossfade"]:
		if edge&PAUSE:
			challenge=false
			show_table()
			start_match()
		elif edge&(ACCEPT|16):
			if state=="room":show_street()
			elif state=="district":
				match door:
					"MODEL SHOP":
						back="district"
						show_table()
						open_workshop()
					"HOME":
						show_table()
						bedroom()
					"RIN":transition("talk")
					"SCHOOL CLUB":
						door="SCHOOL CLUB"
						transition("talk")
			elif state=="talk":
				reveal=0
				transition("crossfade")
			elif state=="homecoming":show_street()
		return
	if edge&MUTE and not browser:
		audio.muted = not audio.muted
	if state=="battle":
		if ending >= 0:
			return
		if edge&PAUSE:
			transition("paused")
		elif edge&GARAGE:
			back = "battle"
			open_workshop()
		elif edge&CREDITS:
			back = "battle"
			transition("credits")
	elif state=="credits":
		if edge&(PAUSE|ACCEPT|16|CREDITS):
			transition(back)
	elif state=="select":
		if edge&PAUSE:
			close_workshop(false)
		elif edge&(ACCEPT|16):
			close_workshop(true)
		elif edge&(4|8):
			row = 1-row
		elif edge&(1|2):
			var dir := 1 if edge&2 else -1
			if row==0:
				preview = posmod(preview+dir,roster.size())
				paint_index = 0
				preview_color = Color(roster[preview].color)
			else:
				paint_index = posmod(paint_index+dir,SWATCHES.size()+1)
				preview_color = Color(roster[preview].color if paint_index==0 else SWATCHES[paint_index-1])
			show_preview()
	else:
		if edge&PAUSE and state=="paused":
			transition("battle")
		elif edge&(4|8):
			menu = posmod(menu+(-1 if edge&4 else 1),menu_items.size())
			audio.fire("start")
		elif edge&(ACCEPT|16):
			audio.fire("start")
			back = state
			match menu_items[menu]:
				"Neighborhood":visit()
				"Back to town":
					token_message="A win and a silver star!" if victor==0 else "Practice makes a champion. Try again?"
					challenge=false
					show_street()
					transition("homecoming")
				"Resume": transition("battle")
				"Credits": transition("credits")
				"Workshop": open_workshop()
				_: start_match()

func think(dt: float):
	cpu_timer -= dt
	if cpu_timer > 0:
		return
	var bot = units[1]
	var target = units[0]
	var gap: float = absf(target.x-bot.x)
	var toward := 2 if target.x > bot.x else 1
	var roll := randf()
	cpu_timer = randf_range(0.27,0.48)-match_stage*0.029
	if target.move!="" and gap < 3.23 and roll < 0.22+match_stage*0.065:
		cpu_keys = 64
	elif bot.power>=50 and roll < 0.28 and (gap<bot.reach()+1.52 or bot.spec.id=="helios"):
		cpu_keys = 256
	elif gap > 2.48:
		cpu_keys = toward
		if roll < 0.095: cpu_keys |= 4
		elif roll > 0.79 and gap > 4: cpu_keys |= 128
	elif roll < 0.174:
		cpu_keys = 3-toward
	elif roll < 0.35:
		cpu_keys = 0
	elif roll > 0.713:
		cpu_keys = 32
	else:
		cpu_keys = 16

func impact(from: int, kind: String):
	var a = units[from]
	var b = units[1-from]
	var guarded: bool = b.receive(a,kind)
	audio.fire("guard" if guarded else "impact")
	var at := Vector3(b.x+signf(a.x-b.x)*0.72,b.alt+1.62,0.87)
	bursts.append({"point":at,"age":0.0,"guard":guarded,"size":0.71 if kind=="jab" else 1.18})
	freeze = 0.036 if guarded or kind=="jab" else 0.092
	shake = 0.021 if guarded else (0.056 if kind=="jab" else 0.144)

func hits(i: int):
	var a = units[i]
	var b = units[1-i]
	if not a.active():
		return
	if a.move=="special" and a.spec.id=="helios":
		a.connected = true
		bolts.append({"from":i,"x":a.x+a.face*1.6,"y":a.alt+1.66,"dir":a.face})
		return
	if absf(a.x-b.x) <= a.reach() and absf(a.alt-b.alt)<1.63 and (b.x-a.x)*a.face >= 0:
		a.connected = true
		impact(i,a.move)

func finish():
	ending = 0
	if absf(units[0].hp-units[1].hp) < 0.001:
		title = "Draw"
		victor = -1
	else:
		victor = 0 if units[0].hp > units[1].hp else 1
		title = "Victory" if victor==0 else "Defeat"
		if victor==0:
			wins += 1
			stage += 1
			if stage>=roster.size()-1:
				stage = 0
				crowns += 1
				finale = true
				title = "Champion"
	persist()
	audio.fire("ko")

func simulate(dt: float, keys: int):
	for spark in bursts:
		spark.age += dt
	while not bursts.is_empty() and bursts.front().age > 0.24:
		bursts.pop_front()
	if freeze > 0:
		freeze -= dt
		return
	shake = move_toward(shake,0,dt*0.94)
	if ending >= 0:
		ending += dt
		for i in 2:
			var f = units[i]
			f.vx = 0
			f.alt = move_toward(f.alt,0,dt*6.76)
			f.move = ""
			f.guard = false
			if f.hp <= 0:
				f.collapse = minf(1,ending*2.95)
			if i==victor:models[i].celebration=clampf(ending*1.35,0,1)
		if ending > 1.18:
			transition("result")
		return
	remaining = maxf(0,remaining-dt)
	think(dt)
	for i in 2:
		var u = units[i]
		var old_dash: float = u.dash
		var old_alt: float = u.alt
		var old_move: String = u.move
		u.tick(dt,keys if i==0 else cpu_keys,units[1-i])
		if u.dash > old_dash: audio.fire("dash")
		if old_alt==0 and u.alt>0: audio.fire("jump")
		if u.move=="special" and old_move!="special": audio.fire("charge")
	var a = units[0]
	var b = units[1]
	var dx: float = b.x-a.x
	if absf(dx)<1.88 and absf(a.alt-b.alt)<1.72:
		var dir := 1 if dx>=0 else -1
		var mid := clampf((a.x+b.x)*0.5,-Fighter.LIMIT+0.94,Fighter.LIMIT-0.94)
		a.x = mid-dir*0.94
		b.x = mid+dir*0.94
	for i in 2:
		hits(i)
	for n in range(bolts.size()-1,-1,-1):
		var bolt = bolts[n]
		bolt.x += bolt.dir*13*dt
		var other = units[1-bolt.from]
		if absf(bolt.x-other.x)<0.89 and absf(other.alt+1.57-bolt.y)<1.42:
			impact(bolt.from,"special")
			bolts.remove_at(n)
		elif absf(bolt.x)>8.64:
			bolts.remove_at(n)
	if remaining <= 0 or a.hp <= 0 or b.hp <= 0:
		finish()

func place_camera(track := false):
	if track:
		var height := maxf(units[0].alt,units[1].alt)
		var edge := maxf(absf(units[0].x),absf(units[1].x))
		var retreat := maxf(maxf(0,edge-5.16)*2.48,height*1.24)
		dolly = lerpf(dolly,retreat,0.19)
		lift = lerpf(lift,height*0.37,0.22)
	else:
		dolly = 0
		lift = 0
	var sx=randf_range(-shake,shake)
	var sy=randf_range(-shake,shake)
	camera.position=BASE+Vector3(0 if Rig.calm else sx,(0 if Rig.calm else sy)+lift+dolly*.221,dolly)
	camera.rotation = Vector3(-atan2(BASE.y-LOOK.y,BASE.z),0,0)

func _physics_process(dt: float):
	if browser and browser.overdriveQuality!=null:
		Rig.quality=clampi(int(browser.overdriveQuality),0,3)
		Rig.calm=browser.overdriveCalm==true
	var keys := poll()
	var edge := keys&~last_keys
	last_keys = keys
	if edge: navigate(edge)
	if state in ["district","talk","homecoming","crossfade"]:
		stroll(keys,dt)
	elif state=="battle":
		time += dt
		simulate(dt,keys)
		place_camera(true)
		for i in 2:
			models[i].pose(units[i],time,dt)
	elif state=="select":
		time += dt
		preview_rig.pose(preview_unit,time,dt)
	hud.queue_redraw()

func _notification(what):
	if what==NOTIFICATION_APPLICATION_FOCUS_OUT and state=="battle" and ending<0:
		transition("paused")

func visit():
	challenge=false
	if not journey:
		var raw=""
		if browser and browser.overdriveTrail!=null:
			raw=str(browser.overdriveTrail)
		elif not browser and FileAccess.file_exists("user://district.json"):
			raw=FileAccess.get_file_as_string("user://district.json")
		if not raw.is_empty():
			var data=JSON.parse_string(raw)
			if data is Array and data.size()==2:
				street=Vector2(clampf(float(data[0]),-9,9),clampf(float(data[1]),-2,4))
				journey=true
	if journey:show_street()
	else:bedroom()

func bedroom():
	for model in models:model.hide()
	models[0].show()
	models[0].position=Vector3.ZERO
	camera.projection=Camera3D.PROJECTION_PERSPECTIVE
	camera.position=Vector3(3.6,3.22,10.3)
	camera.look_at(Vector3(.98,1.61,0))
	transition("room")

func show_table():
	if neighborhood:neighborhood.hide()
	floor_set.show()
	camera.projection=Camera3D.PROJECTION_PERSPECTIVE
	place_camera()
	for model in models:model.show()

func remember():
	var data=JSON.stringify([street.x,street.y])
	if browser:
		browser.overdriveTrail=data
		if browser.overdriveRemember!=null:browser.overdriveRemember(data)
	else:
		var file=FileAccess.open("user://district.json",FileAccess.WRITE)
		if file:file.store_string(data)

func show_street():
	if not neighborhood:
		neighborhood=District.new()
		add_child(neighborhood)
	journey=true
	floor_set.hide()
	for model in models:model.hide()
	neighborhood.show()
	camera.projection=Camera3D.PROJECTION_ORTHOGONAL
	camera.size=12.6
	camera.position=Vector3(street.x,9.2,street.y+10.)
	transition("district")
	stroll(0,0)
	remember()

func stroll(keys:int,dt:float):
	time+=dt
	var dir=Vector2(int(bool(keys&2))-int(bool(keys&1)),int(bool(keys&8))-int(bool(keys&4))).normalized()
	if state!="district":dir=Vector2.ZERO
	if dir!=Vector2.ZERO:
		facing=atan2(dir.x,dir.y)
		street+=dir*dt*(5.94 if keys&128 else 3.87)
		street=street.clamp(Vector2(-9,-2),Vector2(9,4))
		next_save=.12
	elif next_save>0:
		next_save-=dt
		if next_save<=0:remember()
	neighborhood.walk(street.x,street.y,facing,dir!=Vector2.ZERO,time)
	door=""
	for item in [[-6,-1.4,"HOME"],[0,-1.4,"MODEL SHOP"],[4,1,"RIN"],[6,-1.4,"SCHOOL CLUB"]]:
		if street.distance_to(Vector2(item[0],item[1]))<1.9:
			door=item[2]
			break
	camera.position=camera.position.lerp(Vector3(clampf(street.x,-6.5,6.5),9.2,street.y*.72+10),minf(1,dt*8))
	camera.rotation=Vector3(-.717,0,0)
	if state=="crossfade":
		reveal+=dt
		if not Rig.calm:camera.size=12.6-9.3*smoothstep(.0,.62,reveal)
		if reveal>.64 or Rig.calm:
			remember()
			challenge=true
			show_table()
			start_match()

