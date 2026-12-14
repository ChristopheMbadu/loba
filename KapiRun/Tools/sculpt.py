"""Bake one continuous rest-pose hide using surface nets. Coordinates in metres, +Z forward."""
from pathlib import Path
import numpy as np
from math import sin,cos,radians
root=Path(__file__).resolve().parents[1]/'Assets/Resources'
step=.0145
origin=np.array([-.48,0.,-1.12])
shape=tuple(int(round(n*.016/step)) for n in (61,146,171))
X,Y,Z=[(origin[i]+v*step).astype('f') for i,v in enumerate(np.ogrid[0:shape[0],0:shape[1],0:shape[2]])]
field=np.full(shape,1.,'f')
def add(x,y,z,a,b,c,angle=0,blend=.045,cut=False):
    global field
    co,si=cos(radians(angle)),sin(radians(angle))
    dx=(abs(X)-x)/a
    dy=(co*(Y-y)-si*(Z-z))/b
    dz=(si*(Y-y)+co*(Z-z))/c
    sdf=(np.sqrt(dx**2+dy**2+dz**2)-1)*min(a,b,c)
    if cut: field=-field
    field=np.minimum(field,sdf)-np.maximum(0,blend-abs(field-sdf))**2/(4*blend)
    if cut: field=-field
def merge(sdf,blend,cut=False):
    global field
    if cut: field=-field
    field=np.minimum(field,sdf)-np.maximum(0,blend-abs(field-sdf))**2/(4*blend)
    if cut: field=-field
def cone(a,b,r1,r2,blend=.03,sx=1.,cut=False):
    # Tapered capsule, mirrored across the midline. sx widens the cross-section sideways.
    a=np.array(a,'f');b=np.array(b,'f');ba=b-a;L=float(ba@ba)
    px=(abs(X)-a[0]);py=Y-a[1];pz=Z-a[2]
    t=np.clip((px*ba[0]+py*ba[1]+pz*ba[2])/L,0,1)
    dx=(px-ba[0]*t)/sx;dy=py-ba[1]*t;dz=pz-ba[2]*t
    merge(np.sqrt(dx*dx+dy*dy+dz*dz)-(r1+(r2-r1)*t),blend,cut)
# Rib cage, brisket, abdominal tuck, withers, sloping back and sacrum.
add(0,1.175,.03,.292,.35,.72,7)
add(0,1.2,.446,.272,.392,.333,11,.128)
add(0,1.16,-.47,.287,.305,.385,-3,.148)
add(0,1.455,.215,.118,.15,.54,12,.101)
add(0,1.16,-.199,.27,.262,.5,0,.102)
add(0,1.06,.565,.175,.222,.18,0,.074)
# Scapula ridge and the slope of the croup down to the tail head.
add(.12,1.36,.39,.07,.2,.15,-22,.07)
add(0,1.4,-.66,.13,.1,.2,18,.08)
# Neck, throat, crest and jaw.
add(0,1.562,.624,.197,.536,.246,-32,.122)
add(0,1.808,.785,.139,.318,.166,-30,.075)
add(0,1.724,.604,.068,.372,.11,-29,.044)
# Head: rounded cranium, flat forehead, long straight nasal bridge and a deep,
# narrow muzzle with the mobile upper lip overhanging the chin. Strong cheeks
# (masseters) and mandible rami frame the throat latch.
add(0,1.99,.955,.118,.128,.165,0,.06)
add(0,2.035,1.05,.098,.062,.125,-8,.045)
cone((0,2.0,1.08),(0,1.85,1.385),.082,.056,.05,1.08)
cone((0,1.93,1.07),(0,1.79,1.37),.088,.062,.05,.98)
add(.07,1.905,1.015,.055,.085,.105,-28,.045)
cone((.052,1.86,.95),(.03,1.725,1.335),.048,.028,.04)
add(0,1.795,1.42,.064,.072,.072,-20,.035)
add(0,1.752,1.455,.06,.036,.052,-10,.022)
add(0,1.706,1.385,.04,.032,.058,-25,.02)
add(.118,2.045,1.062,.042,.026,.05,-10,.02)
add(.133,2.012,1.066,.026,.029,.04,-12,.008,True)
add(.043,1.808,1.488,.011,.021,.018,-35,.008,True)
# Muscle groups overlay the skeleton. The metacarpals and metatarsals
# taper into the fetlocks. Feet, eyes, ears and hair attach separately.
for rear in [0,1]:
    if rear:
        add(.18,1.1,-.545,.185,.386,.313,4,.086)
        add(.212,.943,-.421,.134,.222,.17,-20,.046)
        add(.202,.887,-.618,.112,.27,.145,-5,.058)
        add(.192,.745,-.535,.095,.262,.106,-34,.034)
        add(.201,.692,-.632,.063,.207,.075,-22,.034)
        add(.197,.542,-.687,.068,.092,.082,-17,.023)
        add(.197,.371,-.66,.046,.202,.052,4,.014)
        add(.197,.378,-.691,.032,.163,.033,7,.02)
        # Point of hock (calcaneus) and the hamstring curve behind the thigh.
        add(.197,.585,-.742,.027,.058,.034,-18,.02)
        add(.172,1.02,-.705,.098,.235,.085,12,.05)
        foot=-.643
    else:
        add(.186,1.163,.442,.141,.355,.213,-14,.093)
        add(.193,.981,.42,.109,.245,.141,-23,.045)
        add(.186,.765,.451,.076,.236,.088,11,.035)
        add(.19,.645,.48,.06,.165,.062,4,.024)
        add(.19,.534,.504,.061,.077,.075,-2,.018)
        add(.19,.372,.494,.043,.197,.047,-3,.02)
        add(.19,.362,.46,.033,.177,.033,-3,.019)
        # Accessory carpal bone at the back of the knee, forearm extensor in front.
        add(.19,.545,.47,.034,.045,.03,0,.015)
        add(.19,.83,.53,.055,.16,.05,-6,.03)
        foot=.484
    add(.193,.184,foot,.058,.072,.066,9,.025)
    add(.193,.127,foot+.027,.048,.078,.057,27,.014)
# Dual grid. Average the cut positions around each active cell, then
# connect the four cells around each sign-changing edge with consistent winding.
s=np.signbit(field)
acc=np.zeros((*field.shape,4),'f')
faces=[]
for i in range(3):
    a=np.eye(3,dtype='i')[i]
    b,c=np.roll(a,1),np.roll(a,2)
    q=np.stack(np.nonzero(s!=np.roll(s,-1,i)),axis=1)
    assert np.all(q>0) and np.all(q<np.array(s.shape)-1)
    v=field[tuple(q.T)]
    d=v/(v-field[tuple((q+a).T)])
    edge=q+a*d[:,None]
    ring=np.stack([q,q-b,q-b-c,q-c],axis=1)
    ring[v>0]=ring[v>0,::-1]
    faces.append(ring)
    for corner in ring.transpose(1,0,2):
        sl=tuple(corner.T)
        acc[sl]+=(np.column_stack((edge,np.ones(len(q))))).astype('f')
idx=acc[:,:,:,3]>0
ids=np.full(s.shape,-1,dtype='i')
ids[idx]=np.arange(np.sum(idx))
points=acc[idx]
verts=origin+step*points[:,:3]/points[:,3:4]
quads=ids[tuple(np.concatenate(faces).transpose(2,0,1))]
assert quads.min()>=0 and len(verts)<65535
tris=quads[:,[0,1,2,2,3,0]].reshape(-1,3)
# Alternating Laplacian smoothing keeps the knee and jaw contours rounded.
u=quads.ravel()
v=np.roll(quads,-1,axis=1).ravel()
weights=np.bincount(u)
for rate in [.55,-.29,.5,-.22,.46]:
    near=np.stack([np.bincount(u,weights=col[v])/weights for col in verts.T],axis=1)
    verts+=rate*(near-verts)
with (root/'Okapia.bytes').open('wb') as out:
    out.write(np.array([len(verts),tris.size],'<i4').tobytes())
    out.write(verts.astype('<f4').tobytes())
    out.write(tris.astype('<u2').tobytes())
print(len(verts),'vertices,',len(tris),'triangles')
