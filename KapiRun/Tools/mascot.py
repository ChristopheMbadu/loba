"""Bake the Congolingo Blender rig and Mbote clip into one mobile skinned mesh.
Run with Python + NumPy. Optional argument is the location of Kapi-Performances.glb.
"""
from pathlib import Path
import json, struct, sys
import numpy as np
root=Path(__file__).resolve().parents[1]
src=Path(sys.argv[1]) if len(sys.argv)>1 else root.parents[1]/'deliverables/kapi-motion/Kapi-Performances.glb'
with src.open('rb') as f:
    assert f.read(4)==b'glTF'
    f.seek(12)
    size,tag=struct.unpack('<I4s',f.read(8))
    assert tag==b'JSON'
    doc=json.loads(f.read(size))
    f.read(8)
    buf=f.read()
def read(i):
    a=doc['accessors'][i]; b=doc['bufferViews'][a['bufferView']]
    dims={'SCALAR':1,'VEC3':3,'VEC4':4,'MAT4':16}[a['type']]
    dtype={5126:'<f4',5121:'u1',5123:'<u2',5125:'<u4'}[a['componentType']]
    assert not b.get('byteStride')
    data=np.frombuffer(buf,dtype,count=a['count']*dims,offset=b.get('byteOffset',0)+a.get('byteOffset',0)).reshape(-1,dims)
    return data.astype(float)/np.iinfo(data.dtype).max if a.get('normalized') else data

nodes=doc['nodes']; skin=doc['skins'][0]; joints=skin['joints']
assert [nodes[i]['name'] for i in joints]==['Root','Hips','Spine','Chest','Neck','Head','Brow.L','Brow.R','Ear.L','Ear.R','Quiff','Upper arm.L','Forearm.L','Hand.L','Upper arm.R','Forearm.R','Hand.R','Tail','Tail plume','Thigh.L','Shin.L','Hoof.L','Thigh.R','Shin.R','Hoof.R']
# Rest axes are world-aligned for two-bone IK. Convert the Blender local clip into those axes.
parent={c:k for k,i in enumerate(joints) for c in nodes[i].get('children',[])}
mirror=np.array([-1,1,1])
bind=np.linalg.inv(read(skin['inverseBindMatrices']).reshape(-1,4,4).transpose(0,2,1))
def mul(a,b):
    a,b=np.broadcast_arrays(a,b)
    return np.concatenate((a[...,:3]*b[...,3:]+b[...,:3]*a[...,3:]+np.cross(a[...,:3],b[...,:3]),a[...,3:]*b[...,3:]-(a[...,:3]*b[...,:3]).sum(-1,keepdims=True)),axis=-1)
def turn(q,v):
    return v+2*np.cross(q[:3],np.cross(q[:3],v)+v*q[3])
anim=next(x for x in doc['animations'] if x['name']=='Mbote')
channels={(c['target']['node'],c['target']['path']):anim['samplers'][c['sampler']] for c in anim['channels']}
times=np.arange(85)/30.
def track(j,path):
    ch=channels[j,path]
    t=read(ch['input']).flatten()
    return np.stack([np.interp(times,t,a) for a in read(ch['output']).T],axis=1)
world=[];clips=[];parents=[]
for j in joints:
    p=parent.get(j,-1);parents.append(p)
    q=world[p] if p>=0 else np.array([0,0,0,1])
    r=mul(q,nodes[j].get('rotation',[0,0,0,1]));world.append(r)
    rot=mul(mul(q,track(j,'rotation')),r*[-1,-1,-1,1])
    pos=turn(q,track(j,'translation'))
    clips.append(np.c_[pos*mirror,rot*[1,-1,-1,1]])
clips=np.array(clips)
vertices=[];faces=[]; count=0
for ni,node in enumerate(nodes):
    if node.get('skin')!=0:continue
    mesh=doc['meshes'][node['mesh']]
    # Keep the face open and smiling. The eye parts share the original blink target.
    for prim in mesh['primitives']:
        a={k:read(v) for k,v in prim['attributes'].items()}
        mat=prim['material'];xyz=a['POSITION']*mirror
        blink=np.zeros_like(xyz)
        names=mesh.get('extras',{}).get('targetNames',[])
        for name,target in zip(names,prim.get('targets',[])):
            if name.startswith('Blink'):blink=read(target['POSITION'])*mirror
        normal=a['NORMAL']*mirror
        col=a['COLOR_0'][:,:3]
        assert col.max()<=1.001
        col=np.where(col<.0031308,col*12.92,1.055*col**(1/2.4)-.055)
        w=a['WEIGHTS_0']; bones=a['JOINTS_0']
        order=np.argsort(-w,axis=1)[:,:2]
        ids=np.take_along_axis(bones,order,axis=1)
        weights=np.take_along_axis(w,order,axis=1)
        first=weights[:,0]/weights.sum(1)
        # Cluster dense eyes and locks in small cells, preserving material boundaries.
        cell=.014 if mat in (3,4,7,9,18,20,22,23) else .024 if mat in (5,6,8,19,21) else .019
        _,idx,rev=np.unique(np.rint(xyz/cell).astype('i'),axis=0,return_index=True,return_inverse=True)
        rev=rev.ravel()
        tri=rev[read(prim['indices']).reshape(-1,3)]
        tri=tri[(tri[:,0]!=tri[:,1])&(tri[:,1]!=tri[:,2])&(tri[:,2]!=tri[:,0])]
        # x reflection converts glTF to Unity's left-handed coordinates.
        # Blender renders the iris and catchlight sheets double-sided with
        # inward normals. Orient their visible surface for Unity backface culling.
        if mat in (4,22):
            normal=-normal
            faces.append(tri+count)
        else:
            faces.append(tri[:,[0,2,1]]+count)
        count+=len(idx)
        d=np.empty(len(idx),dtype=[('v','<i2',3),('n','i1',3),('c','u1',3),('m','u1'),('b','u1',2),('w','u1'),('blink','<i2',3)])
        d['v']=np.rint(xyz[idx]*5000);d['n']=np.rint(normal[idx]*127)
        d['c']=np.rint(col[idx]*255);d['m']=mat;d['b']=ids[idx];d['w']=np.rint(first[idx]*255)
        d['blink']=np.rint(blink[idx]*5000)
        vertices.append(d)
faces=np.vstack(faces)
print(count,'vertices,',len(faces),'triangles')
out=root/'Assets/Resources/KapiRig.bytes'
with out.open('wb') as f:
    f.write(struct.pack('<4i',count,faces.size,len(joints),len(times)))
    f.write(np.array(parents,'<i4').tobytes())
    f.write((bind[:,:3,3]*mirror).astype('<f4').tobytes())
    f.write(clips.astype('<f4').tobytes())
    for v in vertices:f.write(v.tobytes())
    f.write(faces.astype('<u2' if count<=65535 else '<u4').tobytes())
