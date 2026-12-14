"""Run inside the Kapi-Ituri working copy using MCP for Blender."""
import bpy,random,math
from mathutils import Vector as V
from math import sin,cos,pi
D=bpy.data
s=bpy.context.scene
assert D.filepath.endswith('Kapi-Ituri.blend')
s.frame_set(17)
random.seed(41)
u=random.uniform
pick=random.choice
tag='Ituri | Rain clearing'
old=D.collections.get(tag)
if old:
 for ob in list(old.objects): D.objects.remove(ob,do_unlink=True)
 D.collections.remove(old)
for o in s.objects:
 if o.type=='MESH' and max(o.dimensions)>7:
  o.hide_render=True
c=D.collections.new(tag)
s.collection.children.link(c)
def obj(name,data):
 o=D.objects.new(name,data);c.objects.link(o);return o
def mat(name,color,rough=.56,bump=0,glow=0):
 m=D.materials.get(name) or D.materials.new(name)
 m.use_nodes=True
 nt=m.node_tree
 nt.nodes.clear()
 b=nt.nodes.new('ShaderNodeBsdfPrincipled')
 nt.links.new(b.outputs[0],nt.nodes.new('ShaderNodeOutputMaterial').inputs[0])
 b.inputs['Base Color'].default_value=(*color,1)
 b.inputs['Roughness'].default_value=rough
 if glow:
  b.inputs['Emission Color'].default_value=(*color,1);b.inputs['Emission Strength'].default_value=glow
 if bump:
  n=nt.nodes.new('ShaderNodeTexNoise');n.inputs['Scale'].default_value=bump;n.inputs['Detail'].default_value=5
  nt.links.new(nt.nodes.new('ShaderNodeTexCoord').outputs['Object'],n.inputs['Vector'])
  a=nt.nodes.new('ShaderNodeBump');a.inputs['Strength'].default_value=.55;a.inputs['Distance'].default_value=.08
  nt.links.new(n.outputs[0],a.inputs['Height']);nt.links.new(a.outputs[0],b.inputs['Normal'])
  r=nt.nodes.new('ShaderNodeValToRGB')
  for e,f,p in zip(r.color_ramp.elements,[.24,1.55],[.24,.72]):e.color=(*(v*f for v in color),1);e.position=p
  nt.links.new(n.outputs[0],r.inputs[0]);nt.links.new(r.outputs[0],b.inputs['Base Color'])
 return m
soil=mat('Laterite',(.194,.078,.033),.46,4)
wood=mat('Bark',(.071,.04,.023),.7,3)
green=[mat('Canopy '+str(i),col,.37,9) for i,col in enumerate([(.014,.119,.055),(.058,.223,.049),(.018,.087,.048),(.142,.31,.041),(.029,.168,.106)])]
gold=mat('Fireflies',(1,.48,.035),.25,0,6)
red=mat('Scarlet bracts',(.81,.075,.012),.37)
batches={}
def grid(material,rows):
 vs,fs=batches.setdefault(material,([],[]));w=len(rows[0]);k=len(vs)
 for row in rows:vs.extend(row)
 for j in range(len(rows)-1):
  for i in range(w-1):
   a=k+j*w+i;fs.append((a,a+1,a+w+1,a+w))
def stalk(p,r,h):
 x,y,z=p;lean=u(-1,1)
 grid(wood,[[(x+lean*t+r*f*cos(i*pi/8),y+r*f*sin(i*pi/8),z+t*h) for i in range(17)] for t,f in [(0,1.9),(.09,1.12),(.45,1),(1,.67)]])
def plant(x,y,z,L,count):
 for i in range(count):
  a=i*2.399+u(-.32,.32);d=V((cos(a),sin(a),0));side=V((-d.y,d.x,0))
  length=L*u(.6,1.25);lift=u(.23,1.4);curve=u(.12,.37)
  rows=[]
  for k in range(14):
   t=k/13;w=.185*sin(pi*t)**.8
   rows.append([V((x,y,z))+length*(d*t+side*(w*b+.085*t*t)+V((0,0,t*lift+sin(pi*t)*curve+w*(.31*abs(b)-b*.33+.09*sin(24*t+b))))) for b in [-1,-.52,0,.52,1]])
  if y<3 and z<2:
   for row in rows:
    for v in row:
     limit=1.47+max(0,-v.y)*.22
     v.x=math.copysign(limit+.38*math.log1p(math.exp((math.copysign(1,x)*v.x-limit)/.38)),x)
  grid(pick(green),rows)
def orb(p,r,m):
 grid(m,[[V(p)+V((cos(i*pi/4)*sin(j*pi/5)*r[0],sin(i*pi/4)*sin(j*pi/5)*r[1],-cos(j*pi/5)*r[2])) for i in range(9)] for j in range(6)])
grid(soil,[[(i*.2,j*.2,-.005+max(0,abs(i*.2)-1.8)*.16+u(-.043,.043)*min(1,abs(i)*.12)) for i in range(-60,61)] for j in range(-30,120)])
for i in range(125):
 y=u(-1,24);x=pick([-1,1])*u(3.7 if y<6 else 1.2,13)
 stalk((x,y,-.2),u(.14,.74),u(12,20))
 for j in range(3):plant(x,y,u(3.9,10),u(1.6,4),8)
for i in range(210):
 y=u(-4,15);x=pick([-1,1])*u(2.25 if y<4 else 1.6,8)
 plant(x,y,.13*(abs(x)-2),u(.65,2.3),10)
for sign in [-1,1]:
 for j in range(5):
  x=sign*u(2,3.4);y=u(-2,2);h=u(.55,1.6)
  plant(x,y,0,.85,8)
  for k in range(8):
   a=sign*(-1)**k;z=h+k*.077
   grid(red,[[(x,y-.04,z),(x,y+.04,z),(x,y+.06,z)],[(x+.13*a,y-.04,z+.03),(x+.13*a,y-.12,z+.08),(x+.13*a,y+.04,z+.13)],[(x+.23*a,y,z+.19)]*3])
for i in range(530):
 x=u(-4,4);y=u(-4,7);r=u(.017,.126)
 if abs(x)>.82:orb((x,y,.16*max(0,abs(x)-1.8)),(r,r*.72,r*.45),pick([wood,soil,green[2]]))
for i in range(66):
 x=u(-6,6);y=u(.4,10);z=u(.3,6)
 if abs(x)>1.2:orb((x,y,z),(.015,)*3,gold)
for m,(v,f) in batches.items():
 mesh=D.meshes.new(m.name);mesh.from_pydata(v,[],f);mesh.materials.append(m);mesh.update();o=obj(m.name,mesh)
 mesh.polygons.foreach_set('use_smooth',[True]*len(f))
def aim(o,p,t):
 o.location=p;o.rotation_euler=(V(t)-V(p)).to_track_quat('-Z','Y').to_euler()
for o in s.objects:
 if o.type=='LIGHT':o.hide_render=True
for i,(p,e,size,color) in enumerate([((-4,-5,7),870,5,(1,.84,.66)),((3,-4,4),440,4,(.56,.81,1)),((2.4,3,6),2300,3,(1,.61,.23)),((-2,6,6),1750,5,(.4,.88,.95))]):
 l=D.lights.new('Sunbreak','AREA');l.energy=e;l.size=size;l.color=color
 aim(obj('Light '+str(i),l),p,(0,0,2))
s.world=D.worlds.new('Rain mist');s.world.use_nodes=True
s.world.node_tree.nodes.get('Background').inputs[0].default_value=(.36,.54,.62,1)
s.world.node_tree.nodes.get('Background').inputs[1].default_value=.52
mist=D.materials.get('Ituri haze') or D.materials.new('Ituri haze')
mist.use_nodes=True
nt=mist.node_tree;nt.nodes.clear()
vol=nt.nodes.new('ShaderNodeVolumeScatter')
vol.inputs['Density'].default_value=.048
vol.inputs['Color'].default_value=(.62,.82,.89,1)
nt.links.new(vol.outputs[0],nt.nodes.new('ShaderNodeOutputMaterial').inputs['Volume'])
mesh=D.meshes.new('Distance mist')
mesh.from_pydata([(x,y,z) for z in (-1,14) for y in (3,26) for x in (-15,15)],[],[(0,2,3,1),(4,5,7,6),(0,1,5,4),(2,6,7,3),(0,4,6,2),(1,3,7,5)])
mesh.materials.append(mist);mesh.update();obj('Mist',mesh).display_type='WIRE'
cam=obj('Clearing',D.cameras.new('Portrait'));s.camera=cam
aim(cam,(1.4,-10,2.16),(0,0,2.22))
cam.data.lens=46;cam.data.dof.use_dof=True;cam.data.dof.focus_distance=9.81;cam.data.dof.aperture_fstop=.32
for mark in s.timeline_markers:mark.camera=None
s.render.engine='CYCLES';s.cycles.samples=20;s.cycles.use_denoising=True;s.cycles.max_bounces=4
s.render.resolution_percentage=100;s.render.resolution_x=1440;s.render.resolution_y=1080;s.render.film_transparent=False
s.render.image_settings.file_format='PNG';s.render.filepath='//Kapi-Dawn.png'
s.view_settings.view_transform='AgX';s.view_settings.exposure=0
bpy.ops.wm.save_as_mainfile(filepath=D.filepath)
bpy.ops.render.render(write_still=True)
