extends Control
const Rig = preload("res://rig.gd")
const NAVY := Color("0a1024")
const PALE := Color("e9f7ff")
const ICE := Color("54efff")
const GOLD := Color("ffcf48")
const RED := Color("ff6174")
const FAINT := Color("a7bad6")
const DISCLAIMER := "Project Overdrive is an independent, unofficial fan project created out of appreciation for Power Quest and its original development team. This project is not affiliated with, endorsed by, sponsored by or officially associated with Japan System Supply, Capcom, Sunsoft, Nintendo or their respective affiliates. Power Quest and all associated original intellectual property, trademarks and copyrighted materials belong to their respective owners. Project Overdrive is an independently developed tribute featuring original software, artwork and game content."
var game
var heavy := FontVariation.new()
var heading := FontVariation.new()

func _ready():
	heavy.base_font = ThemeDB.fallback_font
	heavy.variation_embolden = 0.79
	heading.base_font = ThemeDB.fallback_font
	heading.variation_embolden = 1.19
	heading.variation_transform = Transform2D(Vector2.RIGHT,Vector2(-0.114,1),Vector2.ZERO)

func label(content: String, x: float, y: float, size_px: int, color := PALE, align := 0, italic := false):
	var font := heading if italic else heavy
	var width := font.get_string_size(content,HORIZONTAL_ALIGNMENT_LEFT,-1,size_px).x
	draw_string(font,Vector2(x-width*align/2.0,y),content,HORIZONTAL_ALIGNMENT_LEFT,-1,size_px,color)

func cut(x: float,y: float,w: float,h: float,c: Color,slant := 0.0):
	draw_colored_polygon(PackedVector2Array([Vector2(x+slant,y),Vector2(x+w+slant,y),Vector2(x+w,y+h),Vector2(x,y+h)]),c)

func meter(i: int):
	var unit = game.units[i]
	var accent := ICE if i==0 else RED
	var dir := 1 if i==0 else -1
	var pos := 32 if i==0 else 1248
	var start := 31 if i==0 else 768
	cut(-29 if i==0 else 761,0,548,111,Color("091329ed"),dir*51)
	cut(-30 if i==0 else 766,111,544,4,accent,dir*2)
	cut(28 if i==0 else 1197,18,53,27,accent,9)
	label("P1" if i==0 else "CPU",59 if i==0 else 1227,38,16,NAVY,1,true)
	label(unit.spec.name.to_upper(),pos+dir*65,42,28,PALE,2*i,true)
	label(str(ceili(unit.hp))+"%",pos+dir*486,42,22,PALE,2*(1-i),true)
	cut(start-3,51,487,30,Color("354364"),dir*12)
	cut(start,54,481,24,NAVY,dir*10)
	for value in [unit.trailing_hp,unit.hp]:
		var amount: float = value*4.81
		var x := start+((481-amount) if i==1 else 0.0)
		var tint := accent if value==unit.hp else GOLD
		if amount > 0:
			cut(x,54,amount,24,tint,dir*10)
			cut(x+dir*8,54,amount,5,tint.lightened(0.4),dir*2)
	for n in range(1,10):
		cut(start+n*48.1,54,2,24,Color("08172e65"),dir*10)
	var power_x := 32 if i==0 else 957
	cut(power_x,88,291,12,Color("2e3a59"),dir*5)
	var charge: float = unit.power*2.91
	cut(power_x+((291-charge) if i==1 else 0.0),88,charge,12,GOLD if unit.power>=50 else PALE,dir*5)
	cut(power_x+143,88,5,12,NAVY,dir*5)
	label("READY" if unit.power>=50 else "ENERGY",pos+dir*308,101,14,GOLD if unit.power>=50 else FAINT,2*i,true)
	if unit.special_label>0:
		cut(23 if i==0 else 937,136,320,43,NAVY,18)
		label(unit.spec.special.to_upper(),192 if i==0 else 1106,166,22,GOLD,1,true)
	elif unit.combo>=2:
		label("%d HITS"%unit.combo,pos,164,30,GOLD,2*i,true)

func jitter(n: float) -> float:
	return fposmod(sin(n*127.1)*43758.5453,1.0)

func slash(pos: Vector2,radius: float,a0: float,span: float,thick: float,body: Color,edge: Color,face: int,segs: int,edged: bool):
	# Pointed anime crescent: outer rim leads, inner rim bends back for a saber tip.
	var pts := PackedVector2Array()
	pts.resize((segs+1)*2)
	var bend: float = 0.17 if face>0 else -0.17
	for i in segs+1:
		var u: float = float(i)/float(segs)
		var w: float = sin(PI*u)
		pts[i] = pos+Vector2.RIGHT.rotated(a0+span*u)*(radius+thick*w)
	for i in segs+1:
		var u: float = 1.0-float(i)/float(segs)
		var w: float = sin(PI*u)
		pts[segs+1+i] = pos+Vector2.RIGHT.rotated(a0+span*u+bend*w)*(radius-thick*0.42*w)
	draw_colored_polygon(pts,body)
	if edged:
		for i in range(segs/2,segs):
			draw_line(pts[i],pts[i+1],edge,2.0)

func signature(unit,hand: Vector2,tint: Color):
	var q: int = Rig.quality
	var calm: bool = Rig.calm
	var face: int = int(unit.face)
	match str(unit.spec.get("id","")):
		"vanguard":
			# Fin sweep: a clean double crescent finisher.
			var a0: float = -1.25 if face>0 else PI-1.25
			slash(hand,52.0,a0,2.5,9.0,Color(tint,0.5),Color(PALE,0.45),face,5+q,true)
			if q>=2:
				slash(hand,33.0,a0+0.3,1.9,5.5,Color(PALE,0.28),Color(PALE,0.22),face,4+q,false)
		"bulwark":
			# Shoulder-shell slam: jagged ground cracks radiate from the impact.
			var ground: Vector2 = game.camera.unproject_position(Vector3(unit.x+unit.face*1.6,0.12,0.5))
			for i in 2+q:
				var dir := Vector2.RIGHT.rotated(0.35+2.45*jitter(float(i)*9.13))
				var prev := ground
				for s in 3:
					var step: float = 13.0+9.0*jitter(float(i)*3.7+float(s)*5.1)
					var nxt := prev+dir*step+dir.orthogonal()*(6.0*jitter(float(i)*7.9+float(s)*2.3)-3.0)
					draw_line(prev,nxt,Color(tint,0.55),2.5)
					prev=nxt
		"specter":
			# Scarf ribbon trailing behind the dive.
			var segs: int = 6+2*q
			var pts := PackedVector2Array()
			pts.resize((segs+1)*2)
			var phase: float = 0.0 if calm else game.time*6.0
			var base := hand+Vector2(-face*6.0,16.0)
			for i in segs+1:
				var u: float = float(i)/float(segs)
				var x: float = base.x-face*u*(26.0+segs*7.0)
				var y: float = base.y+u*34.0+(0.0 if calm else 7.0*sin(phase+u*5.2))
				pts[i] = Vector2(x,y-7.0*(1.0-u))
				pts[segs+1+i] = Vector2(x,y+7.0*(1.0-u))
			draw_colored_polygon(pts,Color(tint,0.4))
		"helios":
			# Solar corona: alternating gold and ivory rays around the charge point.
			var rays: int = 8+2*q
			var spin: float = 0.0 if calm else game.time*2.2
			for j in rays:
				var dir := Vector2.RIGHT.rotated(spin+TAU*float(j)/float(rays))
				var side := dir.orthogonal()
				var r0: float = 30.0
				var ray_len: float = 16.0+13.0*jitter(float(j)*8.4)
				draw_colored_polygon(PackedVector2Array([hand+dir*r0+side*3.4,hand+dir*(r0+ray_len),hand+dir*r0-side*3.4]),Color(GOLD,0.55) if j%2 else Color(PALE,0.4))
		"tempest":
			# Flight swoosh: stacked trailing arcs behind the dive direction.
			var back: float = PI if face>0 else 0.0
			for i in 3+q:
				draw_arc(hand,34.0+13.0*float(i),back-0.62,back+0.62,9,Color(tint,maxf(0.0,0.4-0.09*float(i))),3.0)
		"titan":
			# Crimson championship shards pop out of the slam point.
			var origin: Vector2 = game.camera.unproject_position(Vector3(unit.x+unit.face*1.6,0.12,0.5))
			var grow: float = minf(1.0,(unit.elapsed-unit.windup)*3.0)
			for i in 3+q:
				var dir := Vector2.RIGHT.rotated(PI*(1.12+0.76*jitter(float(i)*6.7)))
				var base := origin+dir*6.0
				var shard_len: float = (18.0+26.0*jitter(float(i)*4.9))*grow
				draw_colored_polygon(PackedVector2Array([base+dir.orthogonal()*4.5,base+dir*shard_len,base-dir.orthogonal()*4.5]),Color(RED,0.5) if i%2 else Color(GOLD,0.45))
		_:
			draw_arc(hand,46.0,-0.8,1.2,11,Color(PALE,0.4),3.0)

func burst(p: Vector2,t: float,size: float,guarded: bool,phase: float):
	var q: int = Rig.quality
	var fade: float = 1.0-t
	var tint: Color = ICE if guarded else GOLD
	var d: float = 91.0*size
	# Angular shockwave: an expanding hexagon instead of a circle.
	var ring: float = d*t*0.79+4.0
	var hex := PackedVector2Array()
	hex.resize(6)
	for i in 6:
		hex[i] = p+Vector2.RIGHT.rotated(phase*0.37+TAU*float(i)/6.0)*ring
	for i in 6:
		draw_line(hex[i],hex[(i+1)%6],Color(tint,fade*0.8),maxf(1.0,4.0*fade))
	if guarded:
		# Guarded contact: a clamped diamond flash with four short clamp ticks.
		var core: float = d*0.14*(0.5+t)
		draw_colored_polygon(PackedVector2Array([p+Vector2(0,-core),p+Vector2(core*0.6,0),p+Vector2(0,core),p+Vector2(-core*0.6,0)]),Color(PALE,fade*0.9))
		for j in 4:
			var dir := Vector2.RIGHT.rotated(phase+TAU*float(j)/4.0)
			var base := p+dir*(core*1.6)
			draw_colored_polygon(PackedVector2Array([base+dir.orthogonal()*3.0*fade,base+dir*7.0*fade,base-dir.orthogonal()*3.0*fade]),Color(ICE,fade*0.7))
	else:
		# Original angular starburst core.
		var spikes: int = 4+q
		var ro: float = d*t*0.52
		var star := PackedVector2Array()
		star.resize(spikes*2)
		for i in spikes*2:
			var rr: float = ro if i%2==0 else ro*0.36
			star[i] = p+Vector2.RIGHT.rotated(phase+PI*float(i)/float(spikes))*rr
		draw_colored_polygon(star,Color(tint,fade*0.85))
		draw_circle(p,maxf(1.0,ro*0.3),Color(PALE,fade))
		# Angular splinters flying outward.
		var n: int = 5+q
		for j in n:
			var a: float = phase+TAU*float(j)/float(n)+(jitter(phase*13.7+float(j)*7.3)-0.5)*0.55
			var dir := Vector2.RIGHT.rotated(a)
			var side := dir.orthogonal()
			var reach: float = d*(0.3+0.7*t)*(0.6+0.8*jitter(phase*3.1+float(j)*11.9))
			var halfw: float = d*0.05*fade*(1.25 if j%2 else 0.7)
			var base := p+dir*(reach*0.36)
			var tip := p+dir*reach
			var col: Color = Color(PALE,fade) if j%2 else Color(tint,fade)
			draw_colored_polygon(PackedVector2Array([base+side*halfw,tip,base-side*halfw,base-dir*halfw*0.9]),col)

func trails(unit):
	var center: Vector2 = game.camera.unproject_position(Vector3(unit.x,unit.alt+1.34,0))
	var special: bool = unit.move=="special" and unit.elapsed < unit.windup+unit.hold
	var thrust: bool = absf(unit.vx)>7.7
	var tint: Color = unit.color.lightened(0.36)
	if thrust:
		var sign_x: float = signf(unit.vx)
		var lines: int = 3+Rig.quality
		if Rig.calm:
			lines = mini(lines,4)
		for i in lines:
			var origin := center+Vector2(-sign_x*(57.0+5.0*float(i)),18.0*float(i)-35.0)
			var length: float = (60.0+48.0*jitter(float(i)*7.31)) if Rig.calm else (84.0+46.0*absf(sin(game.time*42.0+float(i))))
			var tail := origin-Vector2(sign_x*length,0)
			draw_colored_polygon(PackedVector2Array([tail,origin-Vector2(0,3),origin+Vector2(0,3)]),Color(tint,0.55))
		if unit.dash>0 and unit.alt<=0:
			# Restrained dust kicked up behind a grounded dash.
			var ground: Vector2 = game.camera.unproject_position(Vector3(unit.x-sign_x*0.3,0.07,0.4))
			for i in Rig.quality:
				var radius: float = 2.0+1.7*float(i)+(0.0 if Rig.calm else 1.4*absf(sin(game.time*19.0+2.4*float(i))))
				draw_circle(ground+Vector2(-sign_x*(13.0+12.0*float(i)),2.0+2.5*float(i)),radius,Color(0.78,0.74,0.66,0.15-0.035*float(i)))
	if special:
		var f: float = minf(1.0,unit.elapsed/unit.windup)
		var h: Vector2 = game.camera.unproject_position(Vector3(unit.x+unit.face*(0.64+unit.extension()*1.42),unit.alt+1.72,0.62))
		draw_circle(h,69*f+1,Color(tint,0.27))
		if f<1.0:
			# Windup: energy ticks converge on the fist.
			var ticks: int = 3+Rig.quality
			var spin: float = 0.0 if Rig.calm else game.time*7.0
			for j in ticks:
				var dir := Vector2.RIGHT.rotated(spin+TAU*float(j)/float(ticks))
				var reach: float = (58.0*(1.0-f)+10.0)*(0.75+0.5*jitter(float(j)*5.7))
				draw_line(h+dir*reach,h+dir*(reach*0.42),Color(tint,0.14+0.5*f),2.0)
		else:
			signature(unit,h,tint)
		if f>=1.0 and unit.spec.id in ["bulwark","titan"]:
			var radius: float = (unit.elapsed-unit.windup)*600.0+11.0
			var ground: Vector2 = game.camera.unproject_position(Vector3(unit.x+unit.face*1.6,0.12,0.5))
			draw_set_transform(ground,0,Vector2(1.6,0.31))
			draw_arc(Vector2.ZERO,radius,0,TAU,48,tint,7)
			draw_set_transform(Vector2.ZERO)
	elif unit.move in ["heavy","jab"] and unit.extension()>0.53:
		var pos: Vector2 = game.camera.unproject_position(Vector3(unit.x+unit.face*unit.extension()*1.78,unit.alt+1.73,0.66))
		var alpha: float = clampf((unit.extension()-0.53)/0.47,0.0,1.0)
		var is_heavy: bool = unit.move=="heavy"
		var a0: float = -1.04 if unit.face>0 else PI-1.04
		var segs: int = (5 if is_heavy else 4)+Rig.quality
		slash(pos,(57.0 if is_heavy else 47.0),a0,(2.08 if is_heavy else 1.62),(10.0 if is_heavy else 7.0),Color(tint,0.62*alpha),Color(PALE,0.5*alpha),int(unit.face),segs,Rig.quality>=1)

func battle():
	for unit in game.units:
		trails(unit)
	meter(0)
	meter(1)
	draw_colored_polygon(PackedVector2Array([Vector2(548,0),Vector2(732,0),Vector2(698,93),Vector2(582,93)]),GOLD)
	draw_colored_polygon(PackedVector2Array([Vector2(553,0),Vector2(727,0),Vector2(695,89),Vector2(585,89)]),NAVY)
	label("BOUT  %02d / 05"%(game.match_stage+1),640,25,15,GOLD,1)
	label("%02d"%ceili(game.remaining),638,76,54,PALE if game.remaining>10 else RED,1,true)
	cut(-14,664,331,41,NAVY,17)
	label("WINS   %02d      /      CROWNS   %02d"%[game.wins,game.crowns],22,692,18,PALE,0,true)
	if game.save_warning:
		label("SAVE UNAVAILABLE",640,691,19,RED,1)
	if game.browser==null:
		cut(931,664,373,41,NAVY,17)
		label("B   WORKSHOP      /      ESC   PAUSE",1260,692,17,PALE,2,true)
	for bolt in game.bolts:
		var center: Vector2 = game.camera.unproject_position(Vector3(bolt.x,bolt.y,0.42))
		draw_line(center,center-Vector2(157*bolt.dir,0),Color(1,0.5,0.08,0.48),31)
		for n in [48,39,30,18]:
			draw_circle(center,n,Color(1,0.32,0.1,0.34) if n>30 else (GOLD if n==30 else PALE))
	for fx in game.bursts:
		var phase: float = fposmod(fx.point.x*7.13+fx.point.y*3.71+fx.point.z*1.97,TAU)
		burst(game.camera.unproject_position(fx.point),clampf(float(fx.age)/0.24,0.0,1.0),float(fx.size),bool(fx.guard),phase)
	if game.ending>=0:
		cut(465,246,339,104,NAVY,38)
		label("K.O." if game.remaining>0 else "TIME",640,326,78,GOLD,1,true)

func menu_screen():
	draw_rect(Rect2(0,0,1280,720),Color(0.017,0.029,0.093,0.68))
	cut(365,97,538,518,NAVY,13)
	cut(378,97,538,6,GOLD)
	var result: bool = game.state=="result"
	label("CIRCUIT    /    BOUT  %02d  OF  05"%(game.match_stage+1),640,149,17,ICE,1)
	label(game.title.to_upper() if result else "PAUSED",637,218,57,PALE,1,true)
	var detail := "%s    vs    %s"%[game.units[0].spec.name,game.units[1].spec.name]
	if result:
		detail = "WINS    %d     /     CROWNS    %d"%[game.wins,game.crowns]
	label(detail,640,260,22,FAINT,1)
	for i in game.menu_items.size():
		var current: bool = i==game.menu
		cut(454,290+61*i,361,51,GOLD if current else Color("1a2946"),14)
		label(game.menu_items[i].to_upper(),640,324+61*i,22,NAVY if current else PALE,1,true)
	label("UP / DOWN    Navigate        ENTER / A    Confirm",640,580,16,FAINT,1)
	if not result and not game.browser:
		label("J   Jab      K   Heavy      L   Guard      U   Special      SHIFT   Dash      UP   Jump      M   Sound",640,671,19,PALE,1)

func workshop():
	var data: Dictionary = game.roster[game.preview]
	cut(567,0,766,720,Color("0a1125fa"),71)
	cut(559,0,5,720,GOLD,71)
	cut(0,0,509,84,NAVY,39)
	label("MODEL SHOP",37,58,40,PALE,0,true)
	label("0%d    /    06"%[game.preview+1],381,56,22,ICE)
	label("FIGURE",675,67,18,GOLD if game.row==0 else FAINT)
	label("<  "+data.name.to_upper()+"  >",670,130,49,PALE if game.row==0 else FAINT,0,true)
	label(data.role+"     /     "+data.special,675,177,24,ICE)
	draw_multiline_string(ThemeDB.fallback_font,Vector2(675,222),data.description,HORIZONTAL_ALIGNMENT_LEFT,532,20,3,FAINT)
	var stat_names := ["attack","defense","speed","agility","energy"]
	for i in 5:
		var v: int = int(data[stat_names[i]])
		label(stat_names[i].to_upper(),675,335+36*i,17,PALE)
		cut(829,320+36*i,310,13,Color("20334e"),6)
		cut(829,320+36*i,3.1*v,13,ICE,6)
		label(str(v),1200,335+36*i,18,PALE,2)
	label("PAINT",675,533,18,GOLD if game.row==1 else FAINT)
	for i in game.SWATCHES.size()+1:
		var c := Color(data.color if i==0 else game.SWATCHES[i-1])
		if i==game.paint_index:
			cut(671+53*i,551,51,49,GOLD if game.row==1 else PALE,10)
		cut(676+53*i,556,41,39,c,10)
	label("UP / DOWN    Choose row       LEFT / RIGHT    Change",671,654,17,FAINT)
	label("ENTER / A    Apply and start      ESC / START    Back",671,689,18,PALE)
	cut(-22,603,537,78,NAVY,23)
	label("CHANGING FIGURES RESTARTS THE CIRCUIT",28,649,19,PALE,0,true)

func credits():
	draw_rect(Rect2(0,0,1280,720),Color(0.018,0.03,0.09,0.94))
	label("PROJECT OVERDRIVE",635,120,54,GOLD,1,true)
	label("PROGRETECH LLC      /      COMBAT ALPHA      /      GODOT 4.4.1",640,174,21,ICE,1)
	draw_multiline_string(ThemeDB.fallback_font,Vector2(152,240),DISCLAIMER,HORIZONTAL_ALIGNMENT_LEFT,975,24,-1,PALE)
	label("https://progretech.com/contact/",640,543,23,ICE,1)
	label("ENTER / A    Return",640,639,20,FAINT,1)

func _draw():
	if game==null or game.units.is_empty():
		return
	match game.state:
		"room","district","talk","crossfade","homecoming":district_card()
		"select": workshop()
		"credits": credits()
		"battle": battle()
		_: menu_screen()

func district_card():
	cut(0,0,414,62,NAVY,21)
	label("RIVERBEND     /     %02d STARS"%game.wins,31,40,24,GOLD,0,true)
	var heading_text="AFTER SCHOOL"
	var line="Home     •     Model shop     •     Rin at the river     •     School club"
	match game.state:
		"room":
			heading_text="03:45 PM   /   YOUR WORKBENCH"
			line="Rin left a note. “Bring your figure to the river!”       OK  /  Go outside"
		"district":
			if game.door!="":
				heading_text=game.door
				line="OK  /  Talk to Rin" if game.door=="RIN" else "OK  /  Enter"
			else:line="Walk with the arrows. Visit the blue shop, then find Rin east of it."
		"talk":
			heading_text="RIN" if game.door=="RIN" else "SCHOOL CLUB"
			line="I tuned my frame all lunch break. One match?      OK  /  Accept"
		"homecoming":
			heading_text="RIN   /   AFTER THE MATCH"
			line=game.token_message+"     OK  /  Continue"
		"crossfade":
			draw_rect(Rect2(0,0,1280,720),Color(.91,.95,1.,clampf(game.reveal*1.53,0,1)))
			return
	cut(42,569,1191,123,Color("09142cf4"),21)
	cut(52,568,605,5,GOLD,0)
	label(heading_text,90,614,26,GOLD,0,true)
	label(line,90,658,25,PALE)

