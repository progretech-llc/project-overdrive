extends Node3D
# The skeleton drives rigid, separate moulded pieces. Combat never reads these transforms.
const Enamel=preload("res://enamel.gd")
const ShaderKit=preload("res://enamel.gdshader")
const JOINTS=["Helmet","Spine","Shoulder.L","Shoulder.R","Bicep.L","Bicep.R","Gauntlet.L","Gauntlet.R","Fist.L","Fist.R","Thigh.L","Thigh.R","Greave.L","Greave.R","Boot.L","Boot.R"]
const PARENTS=[1,-1,1,1,2,3,4,5,6,7,1,1,10,11,12,13]
const ORDER=[1,0,2,3,4,5,6,7,8,9,10,11,12,13,14,15]
static var sources={}
static var quality=2
static var calm=false
var unit:String
var heavy:bool
var scale_factor:float
var mast:Node3D
var shade
var bones=Skeleton3D.new()
var parts=[]
var transforms=[]
var shader=ShaderMaterial.new()
var stride=0.
var celebration=0.
var salute=0.
var previous_alt=0.
var land=0.
var style=0

func component(data,colors):
	var arrays=[]
	arrays.resize(Mesh.ARRAY_MAX)
	var points=PackedVector3Array()
	var inks=PackedColorArray()
	var uv=PackedVector2Array()
	var roles=PackedVector2Array()
	for row in data[0]:
		var pt=Vector3(row[0],row[1],row[2])*.001
		points.append(pt)
		var tint:Color=colors[int(row[3])]
		inks.append(Color(tint.r*row[4]*.01,tint.g*row[4]*.01,tint.b*row[4]*.01))
		roles.append(Vector2(row[3]*.1,0))
		uv.append(Vector2(atan2(pt.x,pt.z)/TAU+.5,pt.y+.55))
	var indices=PackedInt32Array(data[1])
	var normals=PackedVector3Array()
	normals.resize(points.size())
	for i in range(0,indices.size(),3):
		var a=indices[i]
		var b=indices[i+1]
		var c=indices[i+2]
		var normal=(points[b]-points[a]).cross(points[c]-points[a]).normalized()
		normals[a]+=normal
		normals[b]+=normal
		normals[c]+=normal
	for i in normals.size():normals[i]=normals[i].normalized()
	arrays[Mesh.ARRAY_VERTEX]=points
	arrays[Mesh.ARRAY_NORMAL]=normals
	arrays[Mesh.ARRAY_COLOR]=inks
	arrays[Mesh.ARRAY_TEX_UV]=uv
	arrays[Mesh.ARRAY_TEX_UV2]=roles
	arrays[Mesh.ARRAY_INDEX]=indices
	var mesh=ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	var part=MeshInstance3D.new()
	part.mesh=mesh
	part.material_override=shader
	part.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mast.add_child(part)
	return part

func setup(spec:Dictionary,color:Color):
	unit=spec.id
	style=["vanguard","bulwark","specter","helios","tempest","titan"].find(unit)
	heavy=style in [1,5]
	scale_factor=1.04 if heavy else .99
	mast=Node3D.new()
	add_child(mast)
	bones.name="Armature"
	mast.add_child(bones)
	shader.shader=ShaderKit
	if not sources.has(unit):sources[unit]=JSON.parse_string(FileAccess.get_file_as_string("res://figures/"+unit+".json"))
	var data=sources[unit]
	var colors=[]
	for value in data.palette:colors.append(Color(value))
	colors[2]=color
	for i in 16:
		var part=component(data.parts[i],colors)
		part.name=JOINTS[i]
		parts.append(part)
		transforms.append(Transform3D.IDENTITY)
		bones.add_bone(JOINTS[i])
	for i in ORDER:
		if PARENTS[i]!=-1:bones.set_bone_parent(i,PARENTS[i])
	var shadow=Enamel.new(true)
	for i in 3:shadow.hoop(Vector3(0,.042+i*.003,.04),1.1-.18*i,1.1-.18*i,Color(.035,.06,.16,.18),32)
	shade=shadow.finish(self)

func set_pose(i,p,rotation=Vector3.ZERO,s=Vector3.ONE):
	transforms[i]=Transform3D(Basis.from_euler(rotation)*Basis.from_scale(s),p)

func span(i,a,b,r):
	var dir=b-a
	var q=Quaternion(Vector3.UP,dir.normalized())
	transforms[i]=Transform3D(Basis(q)*Basis.from_scale(Vector3(r,dir.length()+.065,r)),(a+b)*.5)

func solve():
	# Keep scale on the mesh, so stretching an elbow link never shears a child wrist.
	for i in ORDER:
		var parent=PARENTS[i]
		var t:Transform3D=transforms[i].orthonormalized()
		if parent>=0:t=transforms[parent].orthonormalized().affine_inverse()*t
		bones.set_bone_pose_position(i,t.origin)
		bones.set_bone_pose_rotation(i,t.basis.get_rotation_quaternion())
	bones.force_update_all_bone_transforms()
	for i in 16:
		var t=bones.get_bone_global_pose(i)
		t.basis=t.basis*Basis.from_scale(transforms[i].basis.get_scale())
		parts[i].transform=t

func pose(f,t:float,dt:float):
	shader.set_shader_parameter("quality",quality)
	position.x=f.x
	mast.scale=Vector3(1 if f.face>0 else -1,1,1)*scale_factor
	var out:float=f.collapse
	mast.rotation.z=out*1.52
	mast.position.y=f.alt+out*.48
	shade.scale=Vector3(1.-f.alt*.13,1,.52-f.alt*.042)
	var fall=clampf(-f.vy*.13,0,1)
	var run=clampf(absf(f.vx)/5.2,0,1)
	stride+=dt*f.vx*f.face*2.7
	var wave=sin(stride)*run
	var aerial=clampf(f.alt*3.,0,1)
	if previous_alt>0 and f.alt<=0:land=1
	previous_alt=f.alt
	land=move_toward(land,0,dt*6.)
	var hurt=clampf(f.stun*6.1,0,1)
	var drive:float=f.extension()
	var cross:bool=f.move!="jab"
	var g=1. if f.guard else 0.
	var low=1. if f.duck else 0.
	var wind=0.
	var special=1. if f.move=="special" else 0.
	if f.move!="" and f.elapsed<f.windup:wind=sin(PI*f.elapsed/f.windup)
	var dash=clampf(f.dash*9.,0,1)
	var breath=sin(t*[3.9,2.7,4.4,3.,5.2,2.9][style]+style)*(.004 if calm else .035)
	var wide:float=[1.,1.28,.89,.992,.93,1.32][style]
	var mass:float=[1.,1.22,.88,1.,.9,1.27][style]
	var duck=.49*low+.16*g+.13*wind+.16*land+.21*dash
	var lean=.16*run+.26*drive-.22*wind-.28*hurt+.21*low+.24*dash+.08*wide
	var hip=Vector3(lean*.31,1.48+breath+absf(wave)*.053-duck-(.1 if heavy else 0.)-.17*aerial,0)
	var yaw=.62+(drive-.5*wind)*(.58 if cross else -.44)
	var chest=hip+Vector3(lean,.528,-.02)
	set_pose(1,chest,Vector3(-.06,yaw,-lean*.63),Vector3(wide,1,wide))
	set_pose(0,chest+Vector3(lean*.5,.675,.045),Vector3(.05+low*.2,.94+wave*.044-.16*g,-.102+hurt*.34-drive*.082-.11*celebration),Vector3.ONE*(1.035 if heavy else 1.))
	for i in 2:
		var d=i*2-1
		var foot=Vector3(d*(.512*wide-wave*.51+.22*dash)+aerial*d*.162,.18+maxf(0,cos(stride)*d*run*.33)+aerial*(.45 if i==0 else .25),-d*.186)
		var socket=hip+Vector3(.173*d*wide,0,-d*.118)
		var knee=socket.lerp(foot,.5)+Vector3(.197+.34*duck+.13*aerial,.07+.13*aerial,.061)
		set_pose(14+i,foot,Vector3(.31*aerial+.19*run,.82+d*.29,.18*aerial*d),Vector3.ONE*mass)
		span(10+i,socket,knee,mass)
		span(12+i,knee,foot,mass)
		var reach=drive if cross==(i==0) else 0.
		var pull=wind if cross==(i==0) else 0.
		var socket_dir=Vector3(cos(yaw),0,-sin(yaw))*d*wide*.481
		var shoulder=chest+socket_dir+Vector3(.25*reach,.09+.09*reach,0)
		var hand=chest+Vector3(.47+d*.285+breath,.043+d*.091+breath*d,-d*.378)
		hand+=Vector3(.24*wave*d-.22*hurt-.34*pull,.086*run+.22*pull-.31*hurt,.026*run)
		hand=hand.lerp(chest+Vector3(.473+.127*i,.46+i*.141,-d*.235),g)
		if style==2:hand.x-=.38*run
		if style==3:hand.y+=.19*i
		if style==4:hand+=Vector3(-.16*aerial,.28*d*aerial,0)
		if style==5:hand+=Vector3(-.054,.16,.132*d)
		hand=hand.lerp(chest+Vector3(1.532+.21*special,.104+.065*float(cross)-.215*fall,-d*.169),reach)
		var win=celebration if i==0 else celebration*(.95 if style==5 else .04)
		hand=hand.lerp(chest+Vector3(.274,1.39,.23),win)
		var elbow=shoulder.lerp(hand,.51)+Vector3(-.238,-.397,-.093*d)*(1.-reach)*(1.-win)
		set_pose(2+i,shoulder,Vector3(.019,.44,-d*.107+.22*reach),Vector3.ONE*mass)
		span(4+i,shoulder,elbow,mass)
		span(6+i,elbow,hand,mass)
		set_pose(8+i,hand,Vector3(-.1-.55*win,1.12,.23-.27*reach),Vector3.ONE*(mass+.146*reach))
	solve()
