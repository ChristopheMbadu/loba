"""Build an editable GLB with the game's boat, paddle action and riverbank."""
import base64,json,subprocess,sys,struct
from pathlib import Path
import numpy as np
root=Path(__file__).resolve().parent
poses=json.loads(subprocess.check_output(['node',str(root/'pose.cjs')]))
meshes=json.loads((root/'canopy.json').read_text())
scene={'asset':{'version':'2.0','generator':'CongoLingo River'},'scene':0,'scenes':[{'nodes':[]}],'nodes':[],'accessors':[],'bufferViews':[],'meshes':[],'materials':[{'name':'Paint','doubleSided':True,'pbrMetallicRoughness':{'metallicFactor':0,'roughnessFactor':.65}}]}
binary=bytearray()
def accessor(a,short=False):
 a=np.asarray(a,dtype='<u2' if short else '<f4')
 assert np.isfinite(a).all()
 while len(binary)%4:binary.extend(b'\0')
 b={'buffer':0,'byteLength':a.nbytes,'byteOffset':len(binary)}
 binary.extend(a.tobytes())
 scene['bufferViews'].append(b)
 scene['accessors'].append(dict(bufferView=len(scene['bufferViews'])-1,componentType=5123 if short else 5126,count=len(a),type={1:'SCALAR',2:'VEC2',3:'VEC3',4:'VEC4'}[a.shape[1]],min=a.min(0).tolist(),max=a.max(0).tolist()))
 return len(scene['accessors'])-1
anim=dict(name='Kapi • Paddling',samplers=[],channels=[])
times=accessor(np.arange(len(poses)).reshape(-1,1)/24)
def decompose(m):
 # Flip world Z for a right-handed glTF camera.
 a=np.array(m).reshape(4,4).T
 a[2,:]*=-1;a[:,2]*=-1
 s=np.linalg.norm(a[:3,:3],axis=0)
 x,y,z=a[:3,:3]/s
 q=np.array([[x[0]-y[1]-z[2],x[1]+y[0],x[2]+z[0],z[1]-y[2]],
 [x[1]+y[0],y[1]-x[0]-z[2],y[2]+z[1],x[2]-z[0]],
 [x[2]+z[0],y[2]+z[1],z[2]-x[0]-y[1],y[0]-x[1]],
 [z[1]-y[2],x[2]-z[0],y[0]-x[1],x[0]+y[1]+z[2]]])
 rot=np.linalg.eigh(q)[1][:,-1]
 return a[:3,3],rot,s
def mesh(name,pos,nor,c,ix):
 assert ix.max()<len(pos)
 attr={'POSITION':accessor(pos),'NORMAL':accessor(nor),'COLOR_0':accessor(c)}
 scene['meshes'].append(dict(name=name,primitives=[dict(attributes=attr,indices=accessor(ix.reshape(-1,1),True),material=0)]))
 return len(scene['meshes'])-1
for name,items in poses[0].items():
 if name=='drop':continue
 n,b64=meshes[name];raw=base64.b64decode(b64)
 v=np.frombuffer(raw,dtype='u1',count=n*14).reshape(n,14)
 coord=v[:,:6].copy().view('<i2')/2700*[1,1,-1]
 normals=v[:,6:9].view('i1')/127*[1,1,-1]
 L=np.linalg.norm(normals,axis=1)
 normals[L==0]=[0,1,0]
 normals/=np.linalg.norm(normals,axis=1,keepdims=True)
 ix=np.frombuffer(raw,dtype='<u2',offset=n*14).reshape(-1,3)[:,::-1]
 mid=mesh(name,coord,normals,(v[:,9:12]/255)**2.2,ix)
 for j,m in enumerate(items):
  if m[14]>29 or m[14]<0:continue
  node=dict(name=name+' '+str(j+1),mesh=mid)
  tracks=list(zip(*[decompose(row[name][j]) for row in poses]))
  for path,values in zip(['translation','rotation','scale'],tracks):
   a=np.asarray(values)
   if path=='rotation':
    for i in range(1,len(a)):
     if np.dot(a[i-1],a[i])<0:a[i]*=-1
    assert np.allclose(np.linalg.norm(a,axis=1),1)
   node[path]=a[0].tolist()
   if np.max(abs(a-a[0]))<1e-5:continue
   anim['channels'].append(dict(sampler=len(anim['samplers']),target=dict(node=len(scene['nodes']),path=path)))
   anim['samplers'].append(dict(input=times,output=accessor(a)))
  scene['nodes'].append(node)
water=mesh('Congo',[[-16,0,2],[16,0,2],[16,0,-30],[-16,0,-30]],[[0,1,0]]*4,[[.008,.26,.285]]*4,np.array([0,1,2,0,2,3]))
scene['nodes'].append(dict(name='Water • shader reference plane',mesh=water))
scene['scenes'][0]['nodes']=list(range(len(scene['nodes'])))
scene['animations']=[anim]
scene['buffers']=[{'byteLength':len(binary)}]
def chunk(kind,b,pad):return struct.pack('<I4s',len(b)+(-len(b)%4),kind)+b+pad*(-len(b)%4)
chunks=chunk(b'JSON',json.dumps(scene,separators=(',',':')).encode(),b' ')+chunk(b'BIN\0',binary,b'\0')
path=Path(sys.argv[1])
path.write_bytes(struct.pack('<4sII',b'glTF',2,12+len(chunks))+chunks)
print(len(scene['nodes']),'objects',len(anim['channels']),'animation channels',path.stat().st_size,'bytes')
