extends Node3D
const Enamel=preload("res://enamel.gd")
var paint=Enamel.new()
var hero
var friend
var wake
const W="#fff4d7"
const N="#26344c"
const B="#276fc3"
const R="#d04f40"
const Y="#ffc750"
func tile(x,y,z,w,h,d,c,b=.0,a=.0):
	paint.plate(Vector3(x,y,z),Vector3(w,h,d),Color(c),b,a)
func word(s,x,y,z,scale_px):
	var l=Label3D.new()
	add_child(l)
	l.text=s
	l.position=Vector3(x,y,z)
	l.font_size=48
	l.pixel_size=scale_px
	l.billboard=BaseMaterial3D.BILLBOARD_ENABLED
	l.outline_size=12
	l.outline_modulate=Color(N)
	l.no_depth_test=true
	l.modulate=Color(W)
	l.render_priority=4
func blob(x,y,z,w,h,d,c):
	var center=Vector3(x,y,z)
	var size=Vector3(w,h,d)
	for j in 8:
		for k in 5:
			var p=[]
			for pair in [[0,0],[1,0],[1,1],[0,1]]:
				var a=(j+pair[0])*TAU/8.
				var lat=(k+pair[1])*PI/5.
				p.append(center+Vector3(sin(a)*sin(lat),-cos(lat),cos(a)*sin(lat))*size)
			paint.quad(p[0],p[1],p[2],p[3],Color(c).darkened(.32-.072*k+.047*cos(j)))
func tree(x,z):
	blob(x,.054,z,1.01,.051,.53,"659779")
	tile(x,.94,z,.184,1.86,.18,"8d5944",.043)
	for t in [-1,0,1]:
		blob(x+t*.461,1.92-.31*abs(t),z+.14*t,.682,.751,.704,["66bf73","8ecc58","43ad78"][t+1])
		blob(x+t*.465,2.38-.37*abs(t),z+.139*t,.421,.36,.443,"addc63")
func building(x,name,roof,wall,windows):
	tile(x,1.61,-4.08,4.61,3.22,3.21,wall,.061)
	for d in [-1,1]:
		tile(x+d*1.21,3.66,-4.08,2.71,.22,3.97,roof,.08,-.354*d)
		for i in 9:
			tile(x+d*1.21,3.765,-5.77+i*.434,2.75,.048,.066,"fff2bf",.01,-.354*d)
		tile(x+1.98*d,1.53,-2.41,.145,3.11,.167,roof)
	tile(x,3.16,-2.487,5.12,.19,.3,roof)
	tile(x,1.996,-2.331,4.676,.306,.32,roof,.041)
	for j in range(5):
		var p=x-1.6+j*.801
		tile(p,2.613,-2.408,.631,.675,.162,W,.031)
		tile(p,2.613,-2.28,.522,.541,.065,"60b8cf",.025)
		tile(p-.106,2.702,-2.241,.082,.316,.031,"bff2ec",.012,-.5)
		tile(p,2.67,-2.215,.029,.533,.028,W)
	tile(x,.753,-2.361,.797,1.51,.29,N,.042)
	tile(x,.951,-2.151,.594,.909,.135,"7acdda")
	tile(x,.097,-2.162,1.326,.162,.614,"f9ded1",.021)
	for d in [-1,1]:
		var q=x+d*1.231
		tile(q,.939,-2.32,1.36,1.156,.269,W,.038)
		tile(q,.948,-2.15,1.22,1.002,.177,"36638b")
		for j in 4:
			tile(q-.412+j*.281,.688,-2.04,.225,.286+.09*(j%2),.124,[Y,R,W,B][j],.023)
		tile(q,.923,-2.013,.037,1,.097,W)
		tile(q,.366,-1.992,1.36,.089,.35,roof,.026)
		blob(x+d*1.829,.354,-1.771,.306,.349,.288,"61ac4c")
		for j in 5:blob(x+d*1.829+(j-2)*.106,.55+sin(j*2)*.061,-1.616,.066,.087,.06,[Y,R,W][j%3])
	if windows:
		for j in 16:
			var col=roof if j%2 else W
			tile(x+(j-7.5)*.274,1.781,-1.98,.276,.132,.93,col)
			tile(x+(j-7.5)*.274,1.68,-1.551,.271,.259,.098,col,.059)
	word(name,x,2.188,-1.945,.0075)
func person(color,hair):
	var base=Node3D.new()
	add_child(base)
	var layer=paint
	for d in [-1,1]:
		paint=Enamel.new()
		tile(0,-.127,0,.14,.267,.163,N,.045)
		tile(0,-.269,.037,.161,.114,.239,W,.038)
		tile(0,-.293,.108,.165,.055,.13,color,.019)
		var leg=paint.finish(base)
		leg.position=Vector3(d*.098,.337,0)
	paint=Enamel.new()
	blob(0,.565,0,.235,.302,.168,color)
	blob(0,.565,-.141,.201,.225,.128,Y)
	blob(0,.975,0,.307,.316,.275,"ffdbaf")
	blob(0,1.109,-.045,.336,.282,.299,hair)
	for j in range(-2,3):
		blob(j*.106,1.171-.023*abs(j),.185-.017*abs(j),.111,.12+.022*sin(2*j),.098,hair)
	for d in [-1,1]:
		blob(d*.212,.586,0,.092,.175,.123,color)
		blob(d*.249,.437,.033,.068,.104,.078,"ffdbaf")
		blob(d*.118,.956,.254,.042,.068,.021,N)
		blob(d*.121,.983,.277,.015,.025,.009,W)
		blob(d*.166,.892,.229,.047,.022,.021,"f69281")
	blob(0,.852,.254,.045,.014,.013,N)
	blob(0,1.317,0,.308,.124,.277,color)
	blob(0,1.249,.207,.279,.042,.24,color)
	paint.finish(base)
	paint=layer
	return base
func _ready():
	tile(0,-.12,-1,44,.21,18,"7bcc81")
	tile(0,-.03,.88,38,.081,6.19,"e9cba7")
	for i in range(-24,25):
		for j in range(8):
			tile((i+.5*(j%2))*.622,.013,-1.7+j*.682,.61,.019,.667,["ffe4bc","f5d1ac","ffd7ad","f3c59e"][posmod(7*i+3*j,4)])
	tile(0,-.172,7.3,42,.123,6.0,"4abdd3")
	for i in range(-21,22):
		blob(i*.674,.086,4.277,.337,.199,.302,"92c555")
		tile(i*.733,.388,4.327,.081,.781,.072,N)
	tile(0,.768,4.327,33,.092,.078,W)
	tile(0,.425,4.327,33,.061,.063,N)
	var original=paint
	paint=Enamel.new()
	for i in 70:tile(sin(7*i)*14.,-.052,4.7+i%8*.31,.28+.133*(i%3),.014,.039,"adf4ee")
	wake=paint.finish(self)
	paint=original
	building(-6,"HOME",R,"fed59d",false)
	building(0,"MODEL CLUB",B,"faf5de",true)
	building(6,"SUNRISE SCHOOL","247e78","ffefbb",false)
	for i in [-10,-8.7,-3.1,3.04,8.92,10]:tree(i,-2.044)
	for i in [-8.157,-2.024,6.84]:tree(i,3.78)
	for i in [-5,1.7,7.6]:
		tile(i,1,3.745,.07,2,.079,N)
		blob(i,2.092,3.73,.159,.211,.159,"ffefac")
	for i in range(-5,6):
		tile(i*2.,-.001,1,1.8,.096,1.672,"c09e89")
		tile(i*2.,.051,1,.513,.014,.064,W)
	paint.finish(self)
	hero=person(B,"4a2933")
	friend=person(R,"573345")
	friend.position=Vector3(4,.059,1)
	word("RIN",4,1.998,1,.006)
func walk(x:float,z:float,heading:float,moving:bool,clock:float):
	hero.position=Vector3(x,.061+.042*absf(sin(clock*11))*int(moving),z)
	hero.rotation.y=heading
	friend.rotation.y=atan2(x-4,z-1)
	friend.position.y=.071+sin(clock*3.1)*.017
	wake.position.x=sin(clock)*.33
	for j in 2:hero.get_child(j).rotation.x=sin(clock*14.)*.644*(1-j*2)*int(moving)

