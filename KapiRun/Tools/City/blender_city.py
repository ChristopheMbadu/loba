"""Run from the saved Kapi-Ituri file in Blender's console. Preserve the original scene."""
import bpy,runpy,math,traceback
from pathlib import Path
from mathutils import Vector
import numpy as np
D=bpy.data
base=Path(D.filepath).parent
assert Path(D.filepath).name in ['Kapi-Ituri.blend','Kinshasa-2184.blend']
def build():
 s=D.scenes.new('Kinshasa 2184 • floodplain')
 bpy.context.window.scene=s
 def obj(name,mesh):
  o=D.objects.new(name,mesh);s.collection.objects.link(o);return o
 for k,name,d,f in runpy.run_path(str(base/'Tools/City/snapshot.py'))['groups']():
  m=D.meshes.new(name)
  coords=d['p'][:,[0,2,1]].astype(np.float32)/200
  m.from_pydata(coords.tolist(),[],f[:,::-1].tolist())
  m.update()
  if k in [2,7,8,11,13,20,23,24,40]:
   ns=d['n'][:,[0,2,1]].astype(np.float32)/127
   m.polygons.foreach_set('use_smooth',[True]*len(f))
   m.normals_split_custom_set_from_vertices(ns.tolist())
  color=m.color_attributes.new(name='Pigment',type='FLOAT_COLOR',domain='POINT')
  vals=(d['c'].astype(np.float32)/255)**2.2
  if k==1:vals*=np.array([.24,.29,.4])
  if k==21:
   vals*=.32
  rgb=np.ones((len(d),4),dtype='f');rgb[:,:3]=vals
  color.data.foreach_set('color',rgb.ravel())
  mat=D.materials.new('Delta • '+name);mat.use_nodes=True
  tree=mat.node_tree
  def node(t,x,y):
   n=tree.nodes.new('ShaderNode'+t);n.location=(x,y);return n
  link=tree.links.new
  bs=tree.nodes.get('Principled BSDF')
  pigment=node('VertexColor',-730,280);pigment.layer_name='Pigment'
  link(pigment.outputs[0],bs.inputs['Base Color'])
  bs.inputs['Metallic'].default_value=.58 if k in [1,20,21] else .015
  bs.inputs['Roughness'].default_value=.23 if k in [1,10,21,23] else .47
  tex=node('TexCoord',-1120,-260)
  noise=node('TexNoise',-800,-260)
  link(tex.outputs['Object'],noise.inputs[0])
  noise.inputs['Scale'].default_value=124 if k==40 else 5 if k in [1,10] else 12
  bump=node('Bump',-410,-260)
  bump.inputs['Strength'].default_value=.21
  bump.inputs['Distance'].default_value=.0015 if k==40 else .04
  link(noise.outputs[0],bump.inputs['Height']);link(bump.outputs[0],bs.inputs['Normal'])
  if k in [22,23,24]:
   link(pigment.outputs[0],bs.inputs['Emission Color'])
   bs.inputs['Emission Strength'].default_value=3 if k==22 else .88
  if k==21:
   brick=node('TexBrick',-420,560)
   brick.inputs['Scale'].default_value=1.4
   brick.inputs['Color1'].default_value=(.06,.63,1,1)
   brick.inputs['Color2'].default_value=(1,.42,.17,1)
   brick.inputs['Mortar'].default_value=(.007,.01,.02,1)
   brick.inputs['Mortar Size'].default_value=.045
   mapping=node('VectorRotate',-790,640);mapping.rotation_type='X_AXIS'
   mapping.inputs['Angle'].default_value=math.pi/2
   link(tex.outputs['Object'],mapping.inputs[0]);link(mapping.outputs[0],brick.inputs[0])
   link(brick.outputs[0],bs.inputs['Emission Color']);bs.inputs['Emission Strength'].default_value=.53
  if k==3:
   uv=m.uv_layers.new(name='Leaf')
   uv.data.foreach_set('uv',(d['uv'][f[:,::-1].ravel()].astype(np.float32)/255).ravel())
   foliage=D.images.new('Bough | procedural',512,512,alpha=True)
   foliage.pixels.foreach_set(np.fromfile(base/'Assets/Resources/Bough.bytes',dtype='u1').astype(np.float32)/255)
   foliage.pack()
   texture=node('TexImage',-810,640);texture.image=foliage
   link(texture.outputs[1],bs.inputs['Alpha'])
  if k==40:bs.inputs['Sheen Weight'].default_value=.17
  m.materials.append(mat);obj(name,m)
 def point(o,p,target):
  o.location=p;o.rotation_euler=(Vector(target)-Vector(p)).to_track_quat('-Z','Y').to_euler()
 def area(p,target,c,power,size):
  light=D.lights.new('Canopy light','AREA');light.energy=power;light.color=c;light.size=size
  point(obj('Bounce',light),p,target)
 for y in range(0,50,10):
  area((-3,y,1.8),(0,y,0),(.03,.68,1),225,4)
  area((3,y,2.5),(0,y,0),(1,.03,.26),188,4)
 area((0,-4,6),(0,0,1),(1,.71,.5),650,5)
 area((0,6,8),(0,0,1),(1,.49,.18),1600,4)
 s.world=D.worlds.new('Violet evening');s.world.use_nodes=True
 s.world.node_tree.nodes['Background'].inputs[0].default_value=(.16,.25,.47,1)
 # Finite volume for the mist over the aqueduct.
 fog=D.meshes.new('Mist')
 fog.from_pydata([(x,y,z) for z in (-1,31) for y in (2,74) for x in (-30,30)],[],[(0,2,3,1),(4,5,7,6),(0,1,5,4),(2,6,7,3),(0,4,6,2),(1,3,7,5)])
 fm=D.materials.new('Blue mist');fm.use_nodes=True;nt=fm.node_tree
 scatter=nt.nodes.new('ShaderNodeVolumeScatter');scatter.inputs['Density'].default_value=.009
 scatter.inputs['Color'].default_value=(.59,.81,1,1)
 nt.nodes.remove(nt.nodes['Principled BSDF'])
 nt.links.new(scatter.outputs[0],nt.nodes['Material Output'].inputs['Volume'])
 fog.materials.append(fm);obj('Mist',fog).display_type='WIRE'
 cam=obj('Kapi chase',D.cameras.new('Cinematic'));s.camera=cam
 point(cam,(.54,-4.7,2.3),(0,4,1.58))
 cam.data.lens=25;cam.data.dof.use_dof=True;cam.data.dof.focus_distance=5;cam.data.dof.aperture_fstop=1.35
 s.render.engine='CYCLES';s.cycles.samples=22;s.cycles.max_bounces=4;s.cycles.use_denoising=True
 s.render.resolution_x=600;s.render.resolution_y=1060;s.render.resolution_percentage=100
 s.render.filepath='//Build/Kin-Cycles.png';s.render.image_settings.file_format='PNG'
 bpy.ops.wm.save_as_mainfile(filepath=str(base/'Kinshasa-2184.blend'))
 bpy.ops.render.render(write_still=True)
try:build()
except Exception:(base/'Build/kin-blender.log').write_text(traceback.format_exc())
else:(base/'Build/kin-blender.log').write_text('Saved and rendered')
