extends SceneTree
# Derive exact geometry and poses from the same public rigid assemblies as the game.
const Rig = preload("res://rig.gd")
const Fighter = preload("res://fighter.gd")

func parts(r):
	return [r.head,r.body]+r.shoulders+r.arms+r.arms_lower+r.fists+r.legs+r.knees+r.shoes

func geometry(low,high):
	var a = low.mesh.surface_get_arrays(0)
	var b = high.mesh.surface_get_arrays(0)
	var loc = a[Mesh.ARRAY_VERTEX]
	var colors = a[Mesh.ARRAY_COLOR]
	var whites = b[Mesh.ARRAY_COLOR]
	var vertices = {}
	var output = []
	var indices = []
	for i in loc.size():
		var p: Vector3 = loc[i]*1000
		var k = [roundi(p.x),roundi(p.y),roundi(p.z),colors[i].to_rgba32()>>8,whites[i].to_rgba32()>>8]
		if not vertices.has(k):
			vertices[k]=vertices.size()
			output.append_array(k)
		indices.append(vertices[k])
	return [output,indices]

func key(r,spec,tick):
	var unit=Fighter.new(spec,Color.WHITE,1)
	unit.x=0.0
	unit.guard=tick==2
	if tick>=3:
		unit.attack("jab" if tick==3 else "special")
		unit.elapsed=unit.windup+0.02
	r.pose(unit,[-0.34,0.34,0.0,0.0,0.0][tick],0.0)
	var result=[]
	for v in parts(r):
		var p=v.position*r.scale_factor
		var s=v.scale*r.scale_factor
		var q=v.quaternion
		for n in [p.x,p.y,p.z,q.x,q.y,q.z,q.w,s.x,s.y,s.z]:result.append(roundi(n*10000))
	return result

func _initialize():
	var path=OS.get_cmdline_user_args()[0]
	DirAccess.make_dir_recursive_absolute(path)
	for b in JSON.parse_string(FileAccess.get_file_as_string("res://roster.json")):
		var lo=Rig.new()
		var hi=Rig.new()
		lo.setup(b,Color.BLACK)
		hi.setup(b,Color.WHITE)
		var chunks=[]
		for i in parts(lo).size():chunks.append(geometry(parts(lo)[i],parts(hi)[i]))
		var poses=[]
		for i in 5:poses.append(key(lo,b,i))
		var file=FileAccess.open(path+"/"+b.id+".json",FileAccess.WRITE)
		file.store_string(JSON.stringify({"parts":chunks,"poses":poses}))
		file.close()
		lo.free()
		hi.free()
		print("Exported ",b.id)
	quit()
