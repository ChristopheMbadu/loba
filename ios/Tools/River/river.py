"""Congo River. Run with Blender --background --factory-startup --python river.py.
Coordinates in game order (east, height, upriver). The Blender file keeps individual
mesh objects and shares mesh data between repeated plants. No existing scene is edited.
"""
from math import sin,cos,pi,tau,sqrt
from pathlib import Path
import random,json,os
out=Path(os.environ.get("RIVER_OUTPUT",Path(__file__).resolve().parent))
rng=random.Random(92)
meshes={}
def new(name):
 global tris
 tris=meshes[name]=[]
def add(a,b):return tuple(x+y for x,y in zip(a,b))
def sub(a,b):return tuple(x-y for x,y in zip(a,b))
def mul(a,t):return tuple(x*t for x in a)
def cross(a,b):return (a[1]*b[2]-a[2]*b[1],a[2]*b[0]-a[0]*b[2],a[0]*b[1]-a[1]*b[0])
def norm(a):return mul(a,1/max(.00001,sqrt(sum(x*x for x in a))))
def tri(a,b,c,col):
 if len(set([a,b,c]))==3:tris.append((a,b,c,col))
def quad(a,b,c,d,col):
 tri(a,b,c,col);tri(a,c,d,col)
def loft(rings,col):
 for i,(a,b) in enumerate(zip(rings,rings[1:])):
  for j in range(len(a)):quad(a[j-1],a[j],b[j],b[j-1],col[i%len(col)] if type(col)==list else col)
def ball(p,r,col,n=7,m=4,lean=0):
 rings=[]
 for i in range(m+1):
  t=pi*(i/m-.5);u=0 if i in (0,m) else cos(t)
  rings.append([add(p,(r[0]*u*sin(a)+lean*sin(t),r[1]*sin(t),r[2]*u*cos(a))) for a in [tau*(k+.3*(i%2))/n for k in range(n)]])
 loft(rings,col)
def rod(a,b,r,col,s=None,n=7):
 if s is None:s=r
 d=norm(sub(b,a));x=norm(cross(d,(0,0,1) if abs(d[2])<.9 else (1,0,0)));y=cross(d,x)
 loft([[add(p,mul(add(mul(x,cos(tau*j/n)),mul(y,sin(tau*j/n))),w)) for j in range(n)] for p,w in [(a,0),(a,r),(b,s),(b,0)]],col)
def blade(p,a,l,w,h,drop,col):
 d=(sin(a),0,cos(a));side=(cos(a),0,-sin(a))
 def pt(t,v):return add(add(p,mul(d,l*t)),add(mul(side,v),(0,h*t-drop*t*t-abs(v)*.52,0)))
 for j in range(5):
  t=j/5;u=t+.2
  for f in [-1,1]:
   quad(pt(t,0),pt(u,0),pt(u,w*f*sin(pi*u)**.6),pt(t+.055,w*f*sin(pi*t)**.6),col)
wood='72322a';gold='ffba38';cream='ffedbc';dark='371e33';red='ee412a'
new('pirogue')
# Carved inner and outer planks, with raised ends and painted gunwales.
def hull(t,w,h):
 return (sin(t)*w*(1-.33*abs(cos(t))), h+.5*cos(t)**6,2.25*cos(t))
loft([[hull(tau*j/28,w,h) for j in range(28)] for w,h in [(0,-.25),(.48,-.16),(.65,.16),(.66,.23),(.7,.36),(.72,.39),(.71,.46),(.605,.46),(.52,.06),(0,.06)]],[wood,'ae4225',gold,'0d7985',cream,'ed702b',gold,'a34c24','5c2e25'])
for side in [-1,1]:
 for j in range(11):
  t=side*(.55+j*.19)
  tri(hull(t,.708,.24),hull(t+.082,.71,.35),hull(t+.166,.708,.24),cream)
for z in [-.9,.94]:rod((-.52,.32,z),(.52,.32,z),.082,'d4823d',n=5)
# DRC pennant on a stern staff
rod((0,.42,-2),(0,1.49,-2),.024,wood)
ball((0,1.52,-2),(.055,)*3,gold)
for i in range(8):
 a=i/8;b=a+.125
 def flag(t,v):return(-.56*t,1.46-.055*t+.045*sin(7*t)-.32*v,-2.01+.055*sin(6*t))
 for lo,hi,k in [(0,.39,'25adff'),(.39,.45,gold),(.45,.62,red),(.62,.68,gold),(.68,1,'25adff')]:
  def edge(t,y):return y if y in [0,1] else max(0,min(1,y+.75*(t-.5)))
  quad(flag(a,edge(a,lo)),flag(b,edge(b,lo)),flag(b,edge(b,hi)),flag(a,edge(a,hi)),k)
for i in range(5):
 a=tau*i/5;tri((-.106,1.41,-2.076),(-.106+.058*sin(a),1.41+.058*cos(a),-2.076),(-.106+.058*sin(a+2.51),1.41+.058*cos(a+2.51),-2.076),gold)
new('kapi')
ball((0,.69,0),(.365,.52,.36),'c55724',12,8)
for i in [-1,1]:
 for j in range(4):ball((.236*i,.405+j*.061,-.172),(.16,.075,.178),cream if j%2==0 else dark,9)
 ball((i*.33,.8,.115),(.125,.21,.23),'de712d',9,6,i*.035)
 ball((i*.38,.75,.28),(.105,.117,.14),dark)
ball((0,1.054,0),(.423,.143,.436),red,14,6)
ball((0,1.0,-.422),(.108,.102,.09),'ff8525')
for i in range(2):tri((0,1,-.43),(-.32+i*.32,.94,-.6),(-.29+i*.31,.78,-.64),red)
new('head')
ball((0,0,0),(.493,.454,.473),'b34d21',16,10)
for k in [-1,1]:
 ball((k*.311,-.077,.176),(.193,.269,.268),cream,10,7)
 ball((k*.37,.458,0),(.221,.387,.143),wood,11,8,k*.207)
 ball((k*.39,.46,-.05),(.168,.31,.113),'de662e',10,7,k*.18)
 ball((k*.395,.472,.06),(.167,.31,.1),'ff9078',10,7,k*.174)
 ball((k*.225,.054,.361),(.121,.168,.077),dark,11,7)
 ball((k*.21,.135,.416),(.03,)*3,'ffffff')
for j in range(3):ball(((j-1)*.095,.421,.051),(.105,.129+.02*j,.22),'7f301d',9,5,.091)
ball((0,-.113,.39),(.269,.159,.159),cream)
ball((0,-.09,.505),(.179,.099,.093),dark)
new('paddle')
rod((-.28,.79,0),(.59,-.45,0),.032,'f6b14b')
ball((.60,-.455,0),(.102,.25,.035),'ef6925',8,5,-.17)
rod((-.32,.76,0),(-.236,.822,0),.041,wood)
new('palm')
for i in range(7):
 def trunk(j):return (.53*sin(j*.32),.57*j,0)
 rod(trunk(i),trunk(i+1),.206-i*.014,'95512e' if i%2 else 'a86534',.186-i*.014,6)
for j in range(10):
 blade(trunk(7),j*2.4,2.28-(j%2)*.51,.41,2.3+(j%3)*.59,3.09,['24984d','7ccb37','459e26','b7df46'][j%4])
for j in range(4):ball(add(trunk(7),(.21*sin(j*1.6),-.17,.21*cos(j*1.6))),(.153,.203,.148),'cc8425',6,3)
new('bank')
ball((0,-.62,0),(4,1,5.8),'e8a455',11,5)
ball((.04,-.48,0),(3.79,1.18,5.53),'78ae32',10,5)
new('trees')
for j in range(7):
 x=rng.uniform(-2.5,2.5);z=rng.uniform(-3.5,3.5);r=rng.uniform(1,2.34)
 ball((x,r*.76,z),(r,r,r*1.4),['107451','168646','3d9e31','075844'][j%4],7,4)
new('ginger')
for j in range(8):blade((0,0,0),j*2.4,.58,.166,1.37+j%3*.48,1.1,['1b8950','91c42e','50bb41'][j%3])
for j in range(4):ball((.023*j,.7+.113*j,0),(.091,.122,.074),'ff6226' if j<3 else gold,6,3,.045*(-1)**j)
new('home')
for j in range(8):
 x=.89*sin(j*pi/4);z=.89*cos(j*pi/4)
 rod((x,-.65,z),(x,.29,z),.069,wood,n=5)
rod((0,.28,0),(0,1.65,0),1.09,'eeb163',n=12)
rod((0,.3,0),(0,.48,0),1.104,'c45427',n=12)
rod((0,1.27,0),(0,1.42,0),1.114,'0e7877',n=12)
for i in range(5):
 rod((0,1.51+.194*i,0),(0,1.84+.194*i,0),1.51-.279*i,['9b4826','d8832e','ffb73f','e5962e','ffca53'][i],1.07-.26*i,13)
rod((0,2.41,0),(0,2.8,0),.083,wood)
for j in [-1,1]:
 quad((-.28,.3,j*1.103),(.28,.3,j*1.103),(.28,1.29,j*1.103),(-.28,1.29,j*1.103),wood)
new('ridge')
ball((0,-2,0),(8,9,7),'2b826c',10,5)
new('hippo')
ball((0,0,.65),(.68,.58,1),'61516d',10,6)
ball((0,.1,-.2),(.52,.461,.57),'80668a',10,5)
ball((0,.082,-.67),(.55,.26,.38),'a57a86',10,5)
for i in [-1,1]:
 ball((i*.41,.49,-.17),(.11,.12,.098),'61476c')
 ball((i*.242,.45,-.465),(.069,.084,.068),dark)
 ball((i*.193,.244,-.88),(.063,.043,.068),dark)
new('rock')
ball((0,-.18,0),(.65,.68,.725),'675670',6,4)
new('marker')
rod((0,-.23,0),(0,1.38,0),.063,wood)
for j in range(3):rod((0,.61+j*.21,0),(0,.82+j*.21,0),.077,cream if j==1 else 'ef6226')
ball((0,1.45,0),(.14,)*3,gold)
tri((0,1.34,0),(.72,1.13,0),(0,.93,0),red)
new('bird')
for k in [-1,1]:
 tri((0,0,0),(.32*k,.114,0),(.32*k,.081,-.155),cream)
 tri((.32*k,.114,0),(.76*k,.065,-.134),(.32*k,.081,-.155),cream)
new('island')
ball((0,-.41,0),(.96,.88,2.69),'efb762',11,5)
ball((0,-.204,0),(.76,.8,2.19),'9bb72c',9,4)

def bake(items):
 data=[]
 for a,b,c,col in items:
  normal=norm(cross(sub(b,a),sub(c,a)))
  if normal[1]<0:normal=mul(normal,-1)
  value=.702+.29*normal[1]-.193*normal[0]+.072*normal[2]
  rgb=[int(col[i:i+2],16) for i in (0,2,4)]
  color=[max(0,min(255,round(x*value+(1-value)*ambient))) for x,ambient in zip(rgb,[4,19,69])]
  data.extend([round(x,4) for x in a+b+c]+[color[0]*65536+color[1]*256+color[2]])
 return data

def blender():
 import bpy
 from mathutils import Vector
 if bpy.data.filepath or len(bpy.data.scenes)!=1 or set(o.name for o in bpy.context.scene.objects)-{'Camera','Light','Cube'}:
  raise RuntimeError("Use a fresh Blender General file")
 scene=bpy.data.scenes.new("Congo River • Kapi")
 scene.world=bpy.data.worlds.new("Dawn")
 scene.world.color=(.21,.46,.72)
 parts={}
 for key,items in meshes.items():
  mesh=bpy.data.meshes.new('River / '+key)
  vertices={v:i for i,v in enumerate(dict.fromkeys(v for row in items for v in row[:3]))}
  mesh.from_pydata([(x,z,y) for x,y,z in vertices],[],[tuple(vertices[v] for v in row[:3]) for row in items])
  colors={}
  for face,(_,_,_,col) in zip(mesh.polygons,items):
   if col not in colors:
    mat=bpy.data.materials.get('Congo #'+col) or bpy.data.materials.new('Congo #'+col)
    mat.diffuse_color=tuple((int(col[k:k+2],16)/255)**2.2 for k in (0,2,4))+(1,)
    colors[col]=len(mesh.materials);mesh.materials.append(mat)
   face.material_index=colors[col]
  mesh.update()
  parts[key]=mesh
 def put(key,x,y,z,scale=1,angle=0):
  o=bpy.data.objects.new(key,parts[key]);scene.collection.objects.link(o)
  o.location=(x,z,y);o.rotation_euler.z=angle;o.scale=(scale,)*3
  return o
 boat=put('pirogue',0,0,0)
 for key,x,y,z in [('kapi',0,0,0),('head',0,1.45,0),('paddle',.4,.61,.31)]:
  o=put(key,x,y,z);o.parent=boat
  if key=='paddle':
   for i in range(9):
    o.rotation_euler.x=.86*cos(i*pi/2);o.location.z=y+.14*sin(i*pi/2);o.keyframe_insert('rotation_euler',frame=i*8+1);o.keyframe_insert('location',frame=i*8+1)
 for s in [-1,1]:
  for j in range(7):
   z=j*6-3
   put('bank',s*8,0,z)
   put('trees',s*9,.41,z,1.24)
   put('palm',s*5.92,.4,z+1.9,.75+rng.random()*.61,j)
   put('ginger',s*4.78,.21,z)
   put('rock',s*4,0,z-1.4)
   if j%2==1:put('home',s*5.8,.42,z-.95,1,-s*.8)
  put('marker',s*2,0,9)
  put('ridge',s*7,0,45,1.62)
 put('hippo',-2.94,.015,4);put('island',0,0,9);put('ginger',0,.42,9)
 put('bird',1.8,4,15)
 water=bpy.data.meshes.new("Pool");water.from_pydata([(-36,-25,0),(36,-25,0),(36,60,0),(-36,60,0)],[],[(0,1,2,3)])
 mat=bpy.data.materials.new("River jade");mat.diffuse_color=(.012,.40,.44,1);water.materials.append(mat)
 scene.collection.objects.link(bpy.data.objects.new('Congo',water))
 cam=bpy.data.objects.new('Chase camera',bpy.data.cameras.new('Portrait'))
 scene.collection.objects.link(cam);scene.camera=cam;cam.location=(0,-6,3.1)
 cam.rotation_euler=(Vector((0,4,.7))-cam.location).to_track_quat('-Z','Y').to_euler();cam.data.lens=31
 scene.render.resolution_x=900;scene.render.resolution_y=1600;scene.frame_end=64
 sun=bpy.data.objects.new('Morning',bpy.data.lights.new('Sun','SUN'));scene.collection.objects.link(sun);sun.data.energy=2.8;sun.rotation_euler=(.48,-.48,0)
 scene.display.shading.color_type='MATERIAL'
 scene.view_settings.view_transform='Standard'
 bpy.context.window.scene=scene
 bpy.context.view_layer.update()
 for area in bpy.context.screen.areas:
  if area.type=='VIEW_3D':
   area.spaces.active.region_3d.view_perspective='CAMERA'
   area.spaces.active.shading.color_type='MATERIAL'
   area.spaces.active.overlay.show_overlays=False
 bpy.ops.wm.save_as_mainfile(filepath=str(out/'Congo-River.blend'),compress=True,copy=True)
 return {k:[tuple((m.vertices[i].co.x,m.vertices[i].co.z,m.vertices[i].co.y) for i in face.vertices)+(m.materials[face.material_index].name.split('#')[1],) for face in m.polygons] for k,m in parts.items()}

if __name__=='__main__':
 import sys
 if 'bpy' in sys.modules or sys.executable.lower().endswith('/blender'):
  meshes=blender()
 (out/'river-mesh.json').write_text(json.dumps({k:bake(t) for k,t in meshes.items()},separators=(',',':')))
 print('River triangles',sum(len(t) for t in meshes.values()))
