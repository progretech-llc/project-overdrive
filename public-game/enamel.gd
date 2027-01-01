extends RefCounted
# Batch one rigid assembly per mesh. The baked enamel facets keep the same
# contrast on WebGL and desktop, without a light or texture per component.
var surface := SurfaceTool.new()
var glass: bool

func _init(translucent := false):
	glass = translucent
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)

func tri(a: Vector3, b: Vector3, c: Vector3, color: Color):
	surface.set_color(color)
	surface.add_vertex(a)
	surface.add_vertex(b)
	surface.add_vertex(c)

func quad(a: Vector3, b: Vector3, c: Vector3, d: Vector3, color: Color):
	tri(a,b,c,color)
	tri(c,d,a,color)

func plate(p: Vector3, size: Vector3, color: Color, bevel := 0.0, angle := 0.0, yaw := 0.0):
	var x := size.x * 0.5
	var y := size.y * 0.5
	var z := size.z * 0.5
	var b := minf(bevel, minf(x,y)*0.85)
	var axis := Basis(Vector3.UP,yaw)*Basis(Vector3.BACK,angle)
	var corners := [Vector3(x,y,0),Vector3(-x,y,0),Vector3(-x,-y,0),Vector3(x,-y,0)]
	if b > 0:
		corners = [Vector3(x-b,y,0),Vector3(-x+b,y,0),Vector3(-x,y-b,0),Vector3(-x,-y+b,0),
			Vector3(-x+b,-y,0),Vector3(x-b,-y,0),Vector3(x,-y+b,0),Vector3(x,y-b,0)]
	var lip := minf(b*0.34,z*0.45)
	var front := p + axis.z*z
	var back := p - axis.z*z
	var ring := []
	var inset := []
	for v in corners:
		ring.append(axis*v)
		inset.append(axis*(v*Vector3(1.0-lip/x,1.0-lip/y,1)))
	for i in corners.size():
		var j := (i+1)%corners.size()
		var a: Vector3 = ring[i]
		var d: Vector3 = ring[j]
		var normal := (d-a).cross(axis.z).normalized()
		var lum := normal.dot(Vector3(-0.52,0.85,0))
		var side := color.darkened(0.33+maxf(-lum,0.0)*0.28)
		if lum > 0.2:
			side = color.lightened(0.35*lum)
		tri(front,front+inset[i],front+inset[j],color)
		tri(back,back+d,back+a,color.darkened(0.22))
		var rim := front-axis.z*lip
		quad(back+a,back+d,rim+d,rim+a,side)
		if lip > 0:
			quad(rim+a,rim+d,front+inset[j],front+inset[i],color.lightened(0.4) if lum > 0 else color.darkened(0.21))

func hoop(p: Vector3, radius: float, width: float, color: Color, steps := 96, start := 0.0, length := TAU):
	for i in steps:
		var a := Vector3.RIGHT.rotated(Vector3.UP,start+length*i/steps)
		var b := Vector3.RIGHT.rotated(Vector3.UP,start+length*(i+1)/steps)
		quad(p+a*radius,p+b*radius,p+b*(radius-width),p+a*(radius-width),color)

func finish(parent: Node3D) -> MeshInstance3D:
	var part := MeshInstance3D.new()
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = true
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	if glass:
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.render_priority = 1
	surface.set_material(mat)
	part.mesh = surface.commit()
	part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(part)
	return part
