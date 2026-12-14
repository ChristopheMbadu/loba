// Write editable, Y-up, vertex-coloured dioramas in GLB 2.0 for Blender.
const fs=require('node:fs')
const {Stage}=require('./Relief.cjs')
const {sculpt}=require('./Dioramas.cjs')
const labels=['Kinshasa','Pirogue','Ituri','Virunga','Percussion','Lofoi']
const g={asset:{version:'2.0',generator:'CongoLingo · Mboka na biso'},scene:0,scenes:[{nodes:[]}],nodes:[],materials:[{name:'Matte clay',pbrMetallicRoughness:{metallicFactor:0,roughnessFactor:.72},doubleSided:true}],meshes:[],accessors:[],buffers:[{byteLength:0}],bufferViews:[]}
const parts=[]
function add(values,kind,limit=false){
  const raw=Buffer.from(new (kind==='SCALAR'?Uint32Array:Float32Array)(values).buffer)
  const off=g.buffers[0].byteLength
  const view=g.bufferViews.push({buffer:0,byteOffset:off,byteLength:raw.length,target:kind==='SCALAR'?34963:34962})-1
  g.buffers[0].byteLength+=raw.length;parts.push(raw)
  const a={bufferView:view,type:kind,componentType:kind==='SCALAR'?5125:5126,count:values.length/(kind==='SCALAR'?1:3)}
  if(limit){a.min=[1e3,1e3,1e3];a.max=a.min.map(v=>-v)
    for(let i=0;i<values.length;i++){a.min[i%3]=Math.min(a.min[i%3],values[i]);a.max[i%3]=Math.max(a.max[i%3],values[i])}}
  return g.accessors.push(a)-1
}
const linear=x=>Math.pow((x/255+.055)/1.055,2.4)
labels.forEach((name,index)=>{
  const s=new Stage(1,1,1)
  s.point=([x,y,z])=>[x/100,z/100,y/100]
  s.transform=([x,y,z])=>[x,z,y]
  const verts=new Map(),pos=[],norm=[],colors=[],faces=[]
  s.triangle=(a,b,c,color,flat)=>{
    const u=b[0].map((v,i)=>v-a[0][i]),v=c[0].map((v,i)=>v-a[0][i])
    const n=[0,1,2].map(i=>u[(i+1)%3]*v[(i+2)%3]-u[(i+2)%3]*v[(i+1)%3])
    const mag=Math.hypot(...n);if(mag<1e-10)return
    const backwards=n.reduce((pv,t,i)=>pv+t*a[1][i],0)<0
    for(const [p,normal] of backwards?[a,c,b]:[a,b,c]){
      const dir=flat?n.map(x=>(backwards?-1:1)*x/mag):normal
      const key=[...p,...dir,color].map(x=>Math.round(x*1e6)).join(',')
      if(!verts.has(key)){
        verts.set(key,pos.length/3);pos.push(...p);norm.push(...dir)
        colors.push(linear(color>>16),linear(color>>8&255),linear(color&255))
      }
      faces.push(verts.get(key))
    }
  }
  sculpt(s,index)
  g.meshes.push({name,primitives:[{indices:add(faces,'SCALAR'),attributes:{POSITION:add(pos,'VEC3',true),NORMAL:add(norm,'VEC3'),COLOR_0:add(colors,'VEC3')},material:0}]})
  g.nodes.push({name,mesh:index,translation:[(index%3-1)*1.38,0,(Math.floor(index/3)-.5)*1.29]})
  g.scenes[0].nodes.push(index)
})
const json=Buffer.from(JSON.stringify(g)),pad=Buffer.alloc((4-json.length%4)%4,32)
const size=json.length+pad.length
const words=(...a)=>Buffer.from(new Uint32Array(a).buffer)
fs.writeFileSync(process.argv[2]||'Mboka.glb',Buffer.concat([words(0x46546c67,2,28+size+g.buffers[0].byteLength,size,0x4e4f534a),json,pad,words(g.buffers[0].byteLength,0x004e4942),...parts]))
