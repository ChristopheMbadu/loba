"""Run in Blender with Kapi-Ituri.blend open. Bake the dawn leaves into mobile strips."""
import bpy,struct,pathlib
root=pathlib.Path(bpy.data.filepath).parent
assert bpy.data.filepath.endswith('Kapi-Ituri.blend')
plants={}
for o in bpy.data.collections['Ituri | Rain clearing'].objects:
    m=o.data
    if o.type!='MESH' or not m.materials[0].name.startswith('Canopy '): continue
    shade=int(m.materials[0].name.split()[1])
    # Each blade in ituri_dawn is 14 cross sections of five vertices.
    for i in range(0,len(m.vertices)-69,70):
        x,y,z=m.vertices[i].co
        if z>1 or abs(x)<2.3 or y<0: continue
        points=[m.vertices[i+r*5+k].co for r in (0,2,4,6,8,10,12,13) for k in (0,2,4)]
        if max(v.z-z for v in points)<.45: continue
        plants.setdefault((x,y,z),[]).append((shade,[(v.x-x,v.z-z,v.y-y) for v in points]))
groups=[p[:8] for p in plants.values() if len(p)>=6][:12]
assert len(groups)==12
with (root/'Assets/Resources/Dawn.bytes').open('wb') as f:
    for blades in groups:
        f.write(bytes([len(blades)]))
        for shade,points in blades:
            f.write(bytes([shade]))
            for p in points:f.write(struct.pack('<3f',*p))
print('Dawn clusters',len(groups))
