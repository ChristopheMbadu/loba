import json, os,struct,numpy as np
from pathlib import Path
F=Path(os.environ.get('KAPI_MOTION',Path(__file__).resolve().parents[4]/'deliverables/kapi-motion' if len(Path(__file__).resolve().parents)>4 else ''))
data=(F/'Kapi-Performances.glb').read_bytes()
l=struct.unpack_from('<I',data,12)[0]
doc=json.loads(data[20:20+l])
buf=memoryview(data)[28+l:]
def acc(i):
 a=doc['accessors'][i];b=doc['bufferViews'][a['bufferView']]
 return np.frombuffer(buf, {5126:'<f4',5123:'<u2',5125:'<u4',5121:'u1',5122:'<i2'}[a['componentType']],count=a['count']*{'SCALAR':1,'VEC2':2,'VEC3':3,'VEC4':4,'MAT4':16}[a['type']],offset=b.get('byteOffset',0)+a.get('byteOffset',0)).reshape(a['count'],-1)
from math import pi, sin, cos, tau
import base64
out=Path(__file__).resolve().parent
geo={}
def append(name,pos,nor,c,ind,kind=0):
 pos=np.asarray(pos).reshape(-1,3)
 nor=np.asarray(nor).reshape(-1,3)
 c=np.broadcast_to(np.asarray(c),pos.shape)
 geo.setdefault(name,[]).append((np.column_stack([pos,nor,c,np.broadcast_to(kind,(len(pos),))]),np.asarray(ind).reshape(-1,3)))
def normalize(n):return n/np.maximum(.000001,np.linalg.norm(n,axis=-1,keepdims=True))
def rot(yaw=0,roll=0):
 a,b,c,d=cos(yaw),sin(yaw),cos(roll),sin(roll)
 return np.array([[c,-d,0],[d,c,0],[0,0,1]]).T @ np.array([[a,0,b],[0,1,0],[-b,0,a]]).T
def sculpt():
 # Transform the character's original Blender rest pose into the boat frame.
 for i,m in enumerate(doc['meshes']):
  if i in (8,62,63,116,118,119) or 2<=i<=24 or i in (61,66,67,70,71,117,120,121) or (72<=i<=115 and 'ridge' not in m['name']) or i in (25,34,43,52):
   for part in m['primitives']:
    a=part['attributes'];mat=part['material'];p=acc(a['POSITION']);n=acc(a['NORMAL']);col=acc(a['COLOR_0'])[:,:3]/65535
    ind=acc(part['indices']).astype(int).reshape(-1,3)
    kind=2 if mat in (3,4,12,22) else (3 if mat in (21,23) else 1)
    if i in (118,119):
     if i==118:continue
     name='hoof';p=(p-[-.42,1.78,.444])*.43
    elif i in (8,62,63,116,25,34,43,52):
     name='body';p=p.copy()
     if i in (62,63):
      p[:,2]+=(1.60-p[:,1])*.26
      p[:,1]=.80+.50*p[:,1]
     if i in (25,34,43,52,116):
      p[:,2]+=.51*p[:,0];p[:,0]*=.68
     p=(p-[0,2.55,0])*.593
    else:
     name='face'
     if i in (21,22):name='ear'+str(i-21)
     if i in (2,3,4,5,6,7,13,14,15,16,17,18,23,24,70,71,120,121):name='eyes'
     if i in (11,12):name='brows'
     r=rot(-.32,-.124);p=(p-[0,2.70,.04])@r*.65;n=n@r
    # Cluster within each original material to preserve eyes and stripe seams.
    grid=.008 if i in (70,71,117) else .017 if i in (19,8,62,63) else .010
    _,v=np.unique(np.round(p/grid).astype(int),axis=0,return_inverse=True)
    v=v.ravel();count=np.bincount(v)[:,None]
    def mean(x):return np.column_stack([np.bincount(v,weights=w) for w in x.T])/count
    ix=v[ind];ix=ix[(ix[:,0]!=ix[:,1])&(ix[:,0]!=ix[:,2])&(ix[:,1]!=ix[:,2])]
    c=mean(col)**(1/2.22)
    if mat in [5,11,13,14,15,16,17]:c*=1.13
    append(name,mean(p),normalize(mean(n)),c,ix,kind)
sculpt()
def col(hex):
 return np.array(list(bytes.fromhex(hex)))/255
def primitive(points,ix,c,k=0,normal=None):
 p=np.array(points).reshape(-1,3);ix=np.array(ix).reshape(-1,3)
 if normal is None:
  a,b,d=p[ix].transpose(1,0,2)
  norm=np.zeros(p.shape);fn=normalize(np.cross(b-a,d-a))
  for z in ix.T:np.add.at(norm,z,fn)
  normal=normalize(norm)
 append(key,p,normal,col(c) if isinstance(c,str) else c,ix,k)
def sphere(o,r,c,n=10,m=6,k=0):
 a,b=np.meshgrid(np.arange(n)*tau/n,np.linspace(-1.5707,1.5707,m+1))
 z=np.array([np.sin(a)*np.cos(b),np.sin(b),np.cos(a)*np.cos(b)]).reshape(3,-1).T
 j=np.arange(m*n);l=j+1-(j%n==n-1)*n
 primitive(z*r+o,np.vstack([np.array([j,l,l+n]).T,np.array([j,l+n,j+n]).T]),c,k,normalize(z/r))
def tube(path,radii,c,n=8,k=0,flat=1):
 path=np.array(path,float);t=normalize(np.gradient(path,axis=0));q=np.array([0,0,1]) if abs(t[0,2])<.9 else np.array([1,0,0])
 tx=normalize(np.cross(t,q));ty=np.cross(t,tx);rings=[]
 for p,x,y,r in zip(path,tx,ty,radii):
  rings.extend([p+r*(x*cos(tau*i/n)+y*sin(tau*i/n)*flat) for i in range(n)])
 j=np.arange((len(path)-1)*n);l=j+1-(j%n==n-1)*n
 primitive(rings,np.vstack([np.array([j,l,l+n]).T,np.array([j,l+n,j+n]).T]),c,k)
def pole(a,b,r,c,n=8,k=0):
 tube([a,b],[r,r],c,n,k)
def strip(a,b,c,k=0):
 j=np.arange(len(a)-1);l=j+len(a)
 primitive(list(a)+list(b),np.vstack([np.array([j,j+1,l]).T,np.array([l,j+1,l+1]).T]),c,k)
def panel(a,b,c,d,paint,k=0):strip([a,b],[d,c],paint,k)
def box(o,r,c,k=0):
 p=np.array([[1,1,1],[1,1,-1],[-1,1,-1],[-1,1,1],[1,-1,1],[1,-1,-1],[-1,-1,-1],[-1,-1,1]])*r+o
 for j in range(4):panel(p[j],p[j+4],p[(j+1)%4+4],p[(j+1)%4],c,k)
 panel(*p[:4],c,k);panel(*p[4:][::-1],c,k)
def hull(z,w,h):
 u=z/2.32
 return w*(1-.95*abs(u)**2.4),h+.395*abs(u)**4+.094*max(0,u),z
key='pirogue'
def H(z,w,h,s):
 x,y,z=hull(z,w,h);return (x*s,y,z)
Z=np.linspace(-2.32,2.32,47)
for s in [-1,1]:
 prev=(0,-.24)
 for w,h,c in [(.48,-.13,'653324'),(.65,.055,'b34b1f'),(.706,.128,'ec6524'),(.71,.153,'f88925'),(.727,.186,'ffdf7c'),(.75,.353,'107483'),(.76,.382,'ffe57d'),(.76,.41,'742f1b'),(.784,.425,'cb5121'),(.795,.46,'fc9b36'),(.777,.476,'ffdb71'),(.709,.475,'ffb149'),(.699,.436,'a95125'),(.564,.11,'8d3f20'),(.46,.078,'542221'),(0,.078,'692b20')]:
  strip([H(z,*prev,s) for z in Z],[H(z,w,h,s) for z in Z],c,4)
  prev=(w,h)
 for j in range(19):
  z=j*.24-2.28
  for offset,tint in [(0,'ffda74'),(.02,'ffeeb1')]:
   def P(a,b):return H(z+a,.739+.022*b+offset*.08,.19+b*.16,s)
   panel(P(-.115+offset,.5),P(0,1-offset*5),P(.115-offset,.5),P(0,offset*5),tint,4)
  panel(P(-.052,.5),P(0,.78),P(.052,.5),P(0,.22),'d64722',4)
 for z in [-1.58,-1.22,-.77,-.38,.08,.5,.96,1.38,1.75]:
  pole(H(z,.554,.076,s),H(z,.70,.438,s),.028,'ac5727',6,4)
 for z in [1.76,-1.77]:
  for i in range(5):
   u=z+i*.033
   pole(H(u,.813,.417,s),H(u,.675,.477,s),.021,'e3ae55',7)
for z in [-1.18,-.19,1.16]:
 w=hull(z,.69,0)[0];box((0,H(z,.71,.34,1)[1],z),(w,.057,.133),'cb6a2c',4)
for z in [-2.31,2.31]:
 sphere((0,H(z,.71,.37,1)[1],z),(.07,.117,.062),'ffbd43',14,8)
# A short staff and a stitched DRC pennant.
pole((0,.49,-1.88),(0,1.405,-1.88),.022,'733624')
sphere((0,1.42,-1.88),(.047,)*3,'ffce54')
key='pennant'
def flag(t,v):return (-t*.62,-.37*v-.09*t+.03*sin(7*t),.06*sin(6*t))
for lo,hi,c in [(0,.348,'138eea'),(.348,.406,'ffdf38'),(.406,.594,'ed223c'),(.594,.652,'ffdf38'),(.652,1,'138eea')]:
 def edge(t,b):return b if b in (0,1) else max(0,min(1,b+.98*(t-.5)))
 strip([flag(t,edge(t,lo)) for t in np.linspace(0,1,18)],[flag(t,edge(t,hi)) for t in np.linspace(0,1,18)],c,6)
for j in range(10):
 def tip(j):
  a=j*pi/5;r=.059 if j%2==0 else .026;return(-.112+r*sin(a),-.089+r*cos(a),.062)
 for s in (1,-1):
  primitive(np.array([(-.112,-.089,.062),tip(j),tip(j+1)])+[0,0,s*.012],[[0,1,2]],'ffe74d',6)
# Separate local Y-axis parts for two-handed inverse kinematics.
key='oar'
tube([(0,y,0) for y in [-.08,0,.52,.56,.69,.73,.93,1,1.002]],[.031,.023,.022,.036,.101,.109,.114,.078,.001],'b35b26',16,4,.35)
for a,b,c in [(0,.035,'ffc65c'),(.49,.525,'ffbb53'),(.72,.85,'087585'),(.85,.87,'fed14d'),(.87,.90,'e44e23')]:
 tube([(0,a,0),(0,b,0)],[.032 if a<.6 else .12]*2,c,16,0,.42 if a>.6 else 1)
sphere((0,-.08,0),(.082,.039,.048),'ffb743')
for key,r1,r2,c in [('upper',.125,.108,'b34a19'),('fore',.114,.084,'ffde9c')]:
 tube([(0,z,0) for z in [-.18,0,.42,.86,1.14]],[.015,r1,(r1+r2)/2,r2,.026],c,14,1)
import random
key='scarf'
for y,r,c in [(-.066,.211,'ac251d'),(-.047,.227,'f03d18'),(-.002,.221,'ff5424'),(.015,.21,'ffb135')]:
 sphere((0,y,0),(r,.065,r*.97),c,22,8)
sphere((-.115,-.059,-.176),(.083,.089,.092),'e73616',12,6)
key='silk'
for i in range(2):
 def pt(v,f):return (-.009*v+.082*f-.28*i*v,.066*sin(v*5.)-.288*v+.075*i*v-.042*f,(-.657+.17*i)*v+.05*f*f)
 for f in [-1,1]:
  for lo,hi,c in [(0,.72,'ec2912'),(.72,.80,'ffbd3d'),(.80,1,'ff4f19')]:
   ts=np.linspace(lo,hi,8)
   strip([pt(v,0) for v in ts],[pt(v,f) for v in ts],c,8)
rg=random.Random(718)
def leaf(o,a,L,W,H,D,c,n=7):
 def at(t,w):
  f=W*sin(max(.001,min(.999,t))*pi)**.67*w
  return np.array(o)+[L*t*sin(a)+f*cos(a),H*t-D*t*t-abs(f)*.48,L*t*cos(a)-f*sin(a)]
 for s in [-1,1]:
  strip([at(j/n,0) for j in range(n+1)],[at(j/n,s) for j in range(n+1)],c,5)
def frond(o,a,L,W,H,D,c):
 def at(t,w):
  f=W*sin(min(.999,t)*pi)**.58*w
  return np.array(o)+[L*t*sin(a)+f*cos(a),H*t-D*t*t-abs(f)*.86,L*t*cos(a)-f*sin(a)]
 strip([at(j/10,-.09) for j in range(11)],[at(j/10,.09) for j in range(11)],c,9)
 for j in range(9):
  for s in [-1,1]:
   f=j*.098
   panel(at(f,0),at(f+.099,0),at(f+.164,s*.91),at(f+.084,s*rg.uniform(.73,1.08)),c,9)
key='palm'
def trunk(v):return (.79*v*v,4.4*v,.17*sin(v*4))
for j in range(13):
 tube([trunk(j/13),trunk((j+.88)/13),trunk((j+1)/13)],[.19-j*.007,.164-j*.007,.183-j*.007],['87442b','9f5637','9a4f2c'][j%3],8,4)
for j in range(12):
 frond(trunk(1),j*2.4,2.5-.09*j,.52,2.48+.11*j,3.92-.23*j,['0b7647','189435','549f21','8ab927'][j//3])
for j in range(4):sphere((.79+.17*sin(j*1.58),4.18,-.12+.15*cos(j*1.58)),(.13,.18,.13),'ab6e19',7,4)
key='ginger'
for j in range(10):leaf((0,0,0),j*2.4,.93-.057*j,.155,1.27+.07*j,1.24-.061*j,['077556','399335','a0cb26'][j%3],5)
for j in range(3):
 x=j*.26-.26
 for i in range(3):sphere((x+.06*(-1)**i,.76+.14*i+.22*(j%2),.043*i),(.087,.155,.096),['d73813','fd6d12','ffb923'][i],6,4)
key='canopy'
for j in range(14):
 a=j*2.4;r=1.33 if j<9 else .66
 sphere((r*sin(a),.27+.68*(j>=9)+.39*rg.random(),r*cos(a)),(.8+rg.random()*.5,.91+rg.random()*.47,1.19),['08654e','157b49','347f30','4a9228','77af30'][min(j//3,4)],8,5,5)
# Irregular leafy edges instead of unbroken round masses.
for j in range(67):
 a=j*2.4;h=rg.uniform(.18,2.52);r=2.27-.34*h
 leaf((r*sin(a),h,r*cos(a)),a,.6,.155,.56,.73,['17794d','438b29','7eaa27'][int(h)],3)
key='bank'
sphere((0,-.68,0),(4.62,1.19,5.65),'dd9345',20,9)
sphere((0,-.45,0),(4.3,1.24,5.48),'95b635',20,9)
key='rock'
sphere((0,-.35,0),(.88,1,.73),'62566a',10,6,7)
sphere((.31,-.23,.42),(.55,.7,.6),'786363',8,5,7)
sphere((-.09,.52,0),(.49,.173,.42),'7ba533',8,4)
key='pads'
for j in range(5):
 x,z=rg.uniform(-.61,.61),rg.uniform(-.56,.56);r=rg.uniform(.16,.35)
 sphere((x,.013,z),(r,.016,r),'67a630' if j%2 else '44944b',14,4,10)
 if j%2:
  for a in range(6):leaf((x,.03,z),a*1.04,.122,.041,.21,.096,'ff87a2' if j==1 else 'fff3db',3)
  sphere((x,.086,z),(.04,.057,.04),'ffbd24',6,3)
key='island'
sphere((0,-.41,0),(.92,.88,1.59),'cb8341',16,9)
sphere((0,-.21,0),(.86,.78,1.55),'9ec63a',16,9)
key='home'
for x in [-1,0,1]:
 for z in [-.88,.91,1.55]:
  pole((x,-1.1,z),(x,.3,z),.061,'694029')
for j in range(12):box((0,.215,-.99+.23*j),(1.28,.067,.108),'a55527' if j%2 else 'bb6a36',4)
box((0,1,0),(1.06,.745,.94),'eda957',4)
for v in [-1,1]:
 box((v*.55,1, v*.956),(.28,.33,.056),'4c2832')
 box((-v*.32,.9,v*.956),(.31,.65,.057),'542d24')
 box((0,.47,v*.954),(1.08,.085,.047),'984229')
 for x in [-1.07,1.07]:
  pole((x,.18,v*1.5),(x,1.82,v*1.5),.059,'864224')
  pole((x,.75,v*.95),(x,.75,v*1.52),.059,'864224')
 for i in range(8):
  y=.65+i*.13
  box((v*.95,y,v*1.024),(.116,.052,.02),'038689')
 for i in range(3):
  w=1.8-.59*i;h=1.67+.416*i
  tube([(0,h-.06,0),(0,h+.08,0),(0,h+.54,0)],[w,w,w-.68],['a75521','d17c2b','efaa3f'][i],12,4)
for i in range(44):
 a=i*tau/44
 pole((1.69*sin(a),1.63+.076*sin(i*12),1.69*cos(a)),(1.39*sin(a),1.91,1.39*cos(a)),.059,'de8537',4)
sphere((0,2.95,0),(.11,.17,.11),'77502a',8,5)
key='hippo'
for o,r,c in [((0,-.036,.68),(.7,.61,.94),'574868'),((0,.11,-.1),(.56,.54,.58),'897294'),((0,.072,-.63),(.6,.32,.42),'bb8296')]:sphere(o,r,c,17,10)
for s in [-1,1]:
 sphere((s*.4,.51,-.04),(.128,.163,.094),'784968')
 sphere((s*.246,.51,-.447),(.139,.147,.109),'937a99')
 sphere((s*.246,.52,-.543),(.077,.088,.047),'221735')
 sphere((s*.22,.55,-.587),(.023,)*3,'fffadf',6,4)
 sphere((s*.22,.33,-.84),(.068,.051,.068),'784253')
 sphere((s*.39,.535,-.104),(.071,.101,.036),'b77977',12,6)
 sphere((s*.23,.326,-.872),(.039,.031,.048),'341e31',12,6)
 for j in range(5):
  sphere((s*(.27+.052*sin(j*2)),.143+.068*cos(j*1.5),-1.004+.028*sin(j*2)),(.013,.012,.013),'764950',8,4)
key='reeds'
for j in range(38):
 a=j*2.4;o=(.31*sin(a),-.084,.83*cos(a));h=rg.uniform(.35,.89)
 leaf(o,a,h*.45,.036,h*1.7,h*.86,['447c27','a1bd28','5f951d','216b39'][j%4],3)
 if j%11==0:
  tip=(o[0]+.063,h+.13,o[2])
  pole(o,tip,.012,'7a9232',4)
  sphere(tip,(.031,.117,.031),'b85b26',6,4)
key='fern'
for j in range(15):
 a=j*2.4
 leaf((0,0,0),a,1.36-.047*j,.21,2.45+.056*j,2.43-.049*j,['0e5944','16885b','4ca82e','9cbc2e'][j//4],7)
key='drop'
sphere((0,0,0),(.033,.049,.033),'cff9fb',6,4)
key='bird'
sphere((0,0,0),(.084,.069,.272),'fff7df',9,5,11)
pole((0,.012,-.22),(0,.047,-.53),.034,'ffc149',6,11)
for s in [-1,1]:
 panel((0,0,.11),(.33*s,.11,.064),(.36*s,.12,-.148),(0,0,-.082),'fff7da',11)
 for i in range(6):
  a=.09-i*.043
  primitive([(.32*s,.115,a),((.66+.097*sin(i*.60))*s,.09,a+.112),(.32*s,.11,a-.075)],[[0,1,2]],'fff5de' if i>1 else '463945',11)
key='marker'
pole((0,-.13,0),(0,1.38,0),.046,'703a21')
for j in range(3):pole((0,.32+j*.14,0),(0,.46+j*.14,0),.06,'ffae23' if j!=1 else 'fc6231')
sphere((0,1.41,0),(.095,)*3,'ffb126')
strip([(w,1.32-w*.27,.045*sin(w*11)) for w in np.linspace(0,.65,8)],[(w,.93+w*.33,.045*sin(w*11)) for w in np.linspace(0,.65,8)],'ff7625',6)
key='cliff'
for j in range(6):
 r=rg.uniform(1.03,2.3);h=rg.uniform(3.2,6.7)
 x=rg.uniform(-1.8,1.8);z=rg.uniform(-2.3,2.3)
 tube([(x,-1,z),(x,.3*h,z),(x+.12,.93*h,z),(x,.98*h,z),(x,h,z)],[r,r*.97,r*.79,r*.73,0],'795572' if j%2 else '875969',8,7)
 sphere((x,h,z),(.84*r,.34,r*.83),'548a33',9,4)
key='falls'
for i in range(15):
 x=(i-7)*.154
 h=4.3+.065*sin(i*6.84)
 depth=1.48+.26*sin(i*17.8)
 def sheet(t,u):
  return (x+u*(.081+.038*t),h*(1-t*t)-.05,depth*t+.081*u+.1*sin(i*1.6))
 strip([sheet(t,-1) for t in np.linspace(0,1,13)],[sheet(t,1) for t in np.linspace(0,1,13)],'bff7fb',14)
 for q in range(2):
  sphere((x,.076,depth+q*.22),(.23,.158+.093*rg.random(),.32),'d2f8ef',8,5,15)
key='ledge'
for i in range(8):
 x=(i-3.5)*.534
 h=4.4+.11*sin(i*3.2)+max(0,abs(x)-1.1)*.84
 tube([(x,-.22,-.45),(x,1.4,-.57),(x+.03,h-.26,-.56),(x,h,-.66),(x,h,-.66)],[.65,.61,.58,.55,0],'685062',9,7)
 sphere((x,h-.04,-.61),(.57,.127,.56),'598137',8,5)
exec((out/'fauna.py').read_text())
def pack():
 outmesh={}
 for name,chunks in geo.items():
  vertex=[];faces=[];offset=0
  for v,f in chunks:
   vertex.append(v);faces.append(f+offset);offset+=len(v)
  v=np.vstack(vertex);i=np.vstack(faces)
  assert len(v)<65535 and abs(v[:,:3]).max()<12
  packed=np.zeros((len(v),14),'u1')
  packed[:,:6]=np.rint(v[:,:3]*2700).astype('<i2').copy().view('u1').reshape(-1,6)
  packed[:,6:9]=np.rint(v[:,3:6]*127).astype('i1')
  packed[:,9:12]=np.rint(v[:,6:9].clip(0,1)*255)
  packed[:,12]=v[:,9]
  outmesh[name]=[len(v),base64.b64encode(packed.tobytes()+i.astype('<u2').tobytes()).decode()]
  print(name,len(v),len(i))
 outmesh.update(json.loads((out/'grove.json').read_text()))
 (out/'canopy.json').write_text(json.dumps(outmesh,separators=(',',':')))
if __name__=='__main__':pack()
