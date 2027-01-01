"""Run sculpt.py and site/extract.gd first. Blender 4.5 Python produces a figure library."""
from pathlib import Path
import bpy,json,math,sys
from mathutils import Matrix,Vector,Quaternion
root=Path(__file__).resolve().parents[2]
out=root/'assets'/'figures'
out.mkdir(parents=True,exist_ok=True)
bpy.ops.wm.read_factory_settings(use_empty=True)
scene=bpy.context.scene
scene.render.fps=24
names=['Helmet','Spine','Shoulder.L','Shoulder.R','Bicep.L','Bicep.R','Gauntlet.L','Gauntlet.R','Fist.L','Fist.R','Thigh.L','Thigh.R','Greave.L','Greave.R','Boot.L','Boot.R']
parents=[1,-1,1,1,2,3,4,5,6,7,1,1,10,11,12,13]
R=Matrix.Rotation(math.pi/2,4,'X')
def world(row,i):
    p=row[10*i:10*i+10]
    return R@Matrix.LocRotScale(Vector(p[:3]),Quaternion([p[6],*p[3:6]]).normalized(),Vector(p[7:]))
for index,spec in enumerate(json.loads((root/'public-game/roster.json').read_text())):
    key=spec['id']
    data=json.loads((root/'public-game/figures'/(key+'.json')).read_text())
    poses=[[x/10000 for x in pose] for pose in json.loads((root/'site/build/models'/(key+'.json')).read_text())['poses']]
    bpy.ops.object.select_all(action='DESELECT')
    arm=bpy.data.armatures.new(key)
    actor=bpy.data.objects.new(key,arm);scene.collection.objects.link(actor)
    bpy.context.view_layer.objects.active=actor
    actor.select_set(True)
    bpy.ops.object.mode_set(mode='EDIT')
    for i in [1,0,*range(2,16)]:
        bone=arm.edit_bones.new(names[i])
        bone.head=world(poses[0],i).translation
        bone.tail=bone.head+Vector((0,0,.2))
        if parents[i]>=0:bone.parent=arm.edit_bones[names[parents[i]]]
    bpy.ops.object.mode_set(mode='OBJECT')
    ink=bpy.data.materials.new(key+' · painted enamel')
    ink.use_nodes=True
    nodes=ink.node_tree
    attr=nodes.nodes.new('ShaderNodeVertexColor')
    attr.layer_name='Enamel'
    nodes.links.new(attr.outputs[0],nodes.nodes['Principled BSDF'].inputs['Base Color'])
    nodes.nodes['Principled BSDF'].inputs['Roughness'].default_value=.35
    for i,(verts,idx) in enumerate(data['parts']):
        mesh=bpy.data.meshes.new(key+'_'+names[i])
        mesh.from_pydata([world(poses[0],i)@Vector(tuple(n/1000 for n in v[:3])) for v in verts],[],[idx[j:j+3] for j in range(0,len(idx),3)])
        mesh.update()
        colors=mesh.color_attributes.new(name='Enamel',type='BYTE_COLOR',domain='POINT')
        for j,(_,_,_,role,lum) in enumerate(verts):
            rgb=bytes.fromhex(data['palette'][role])
            colors.data[j].color_srgb=(*[min(1,n*lum/25500) for n in rgb],1)
        uv=mesh.uv_layers.new(name='Shell')
        for loop in mesh.loops:
            x,y,z=verts[loop.vertex_index][:3]
            uv.data[loop.index].uv=(math.atan2(x,z)/math.tau+.5,.5+y/1600)
        piece=bpy.data.objects.new(mesh.name,mesh)
        scene.collection.objects.link(piece)
        piece.data.materials.append(ink)
        piece.parent=actor
        group=piece.vertex_groups.new(name=names[i])
        group.add(list(range(len(verts))),1.,'REPLACE')
        piece.modifiers.new('Socket','ARMATURE').object=actor
        piece.select_set(True)
    for frame,pose in [(1,0),(16,1),(32,0),(41,2),(48,3),(56,0),(64,4),(75,0)]:
        scene.frame_set(frame)
        for i in [1,0,*range(2,16)]:
            bone=actor.pose.bones[names[i]]
            bone.matrix=world(poses[pose],i)@world(poses[0],i).inverted()@bone.bone.matrix_local
            for prop in ['location','rotation_quaternion','scale']:bone.keyframe_insert(data_path=prop,frame=frame)
            bpy.context.view_layer.update()
    scene.frame_set(1);scene.frame_end=75
    bpy.ops.export_scene.gltf(filepath=str(out/(key+'.glb')),use_selection=True,export_format='GLB',export_animations=True,export_frame_range=True)
    actor.location.x=index*3.
    print('Rigged',key,flush=True)
bpy.ops.wm.save_as_mainfile(filepath=str(out/'Workshop.blend'),compress=True)
