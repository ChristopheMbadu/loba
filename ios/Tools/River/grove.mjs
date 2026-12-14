import * as THREE from 'three'
THREE.TextureLoader.prototype.load=()=>new THREE.Texture()
const {Tree}=await import('@dgreenheck/ez-tree')
const tree=new Tree()
import fs from 'node:fs'
import {fileURLToPath} from 'node:url'
// Generate only geometry. Bark, foliage and light are supplied by the river renderer.
const {Vector3:V,CatmullRomCurve3:Curve,TubeGeometry:Tube}=THREE
const grove={}
function generate(name,seed,form){
 let state=seed
 const rnd=()=>((state=Math.imul(state,1664525)+1013904223>>>0)/4294967296)
 const vertices=[],faces=[]
 function vertex(v,n,c,k){
  vertices.push([v.x,v.y,v.z,n.x,n.y,n.z,...c,k]);return vertices.length-1
 }
 function emit(geo,c,k,scale=1){
  const base=vertices.length
  const {position,normal}=geo.attributes
  for(let j=0;j<position.count;j++){
   const p=new V().fromBufferAttribute(position,j).multiplyScalar(scale)
   const n=new V().fromBufferAttribute(normal,j)
   vertex(p,n,c.map(v=>v*(.77+.25*Math.min(1,p.y*.61)+.1*n.z)),k)
  }
  for(let i=0;i<geo.index.count;i+=3)faces.push(...geo.index.array.slice(i,i+3).map(v=>v+base))
 }
 tree.options.seed=seed
 Object.assign(tree.options.branch,{levels:2,children:[9,5,0],length:[19,form?14:16,7],radius:[1.56,.57,.51],sections:[10,6,4],segments:[9,5,4],start:[0,.4,.4],angle:[0,form?53:69,55],gnarliness:[.113,.24,.18]})
 tree.options.leaves.count=1
 const tips=[]
 const leaf=Tree.prototype.generateLeaf
 tree.generateLeaf=function(p,ori){tips.push(p.clone().multiplyScalar(.203));leaf.call(this,p,ori)}
 tree.generate()
 emit(tree.children[0].geometry,[124,68,36],12,.203)
 function curve(a,r,c,k){emit(new Tube(new Curve(a),6,r,5,false),c,k)}
 for(let j=0;j<9;j++){
  const a=j*2.4,d=new V(Math.sin(a),0,Math.cos(a))
  curve([new V(0,.88+rnd()*.4,0),d.clone().multiplyScalar(.39).setY(.47),d.clone().multiplyScalar(.74).setY(.19),d.clone().multiplyScalar(1.1+rnd()*.51).setY(-.55)],.087+rnd()*.049,[117,66,34],12)
 }
 function blade(p,a,w,h,l,c){
  const u=new V(Math.cos(a),0,Math.sin(a)),v=new V(-u.z,0,u.x)
  const normal=new V().copy(u).multiplyScalar(-h).setY(l).normalize()
  const point=(t,k)=>vertex(p.clone().addScaledVector(u,l*t).addScaledVector(v,w*k).add(new V(0,h*t+.32*l*Math.sin(Math.PI*t)-Math.abs(k)*w*.51,0)),normal.clone().addScaledVector(v,k*.62).normalize(),c.map(q=>q*(.71+t*.32)),13)
  const b=point(0,0),m=point(.54,0),e=point(1,0)
  for(let k of [-1,1]){let x=point(.46,k);faces.push(b,m,x,x,m,e)}
 }
 for(const [j,p] of tips.entries()){
  const f=Math.min(1,Math.max(0,(p.y-2)/4+.24*(rnd()-.5)))
  const c=[12+f*112,80+f*105,59-f*24]
  const sz=.49+rnd()*.56
  for(let i=0;i<8;i++)blade(p,i*2.4+j,.26*sz,(i/8-.63)*sz,sz*(.66+.39*rnd()),c)
  if(j%10===0&&p.y>2.3){
   const l=Math.min(3.4,p.y-.45)*(.61+.39*rnd())
   const pt=t=>p.clone().add(new V(.12*Math.sin(t*6.28),-l*t,.16*Math.sin(5*t)))
   curve([pt(0),pt(.26),pt(.58),pt(.8),pt(1)],.018,[57,83,28],13)
   for(let i=0;i<14;i++)blade(pt(i/14),i*2.8,.084,-.18,.21,[68,146,38])
  }
 }
 let bytes=Buffer.alloc(vertices.length*14+faces.length*2)
 for(const [i,v] of vertices.entries()){
  let o=i*14
  for(let a=0;a<3;a++){
   bytes.writeInt16LE(Math.round(v[a]*2700),o+2*a)
   bytes.writeInt8(Math.round(v[a+3]*127),o+6+a)
   bytes[o+9+a]=Math.min(255,Math.max(0,Math.round(v[a+6])))
  }
  bytes[o+12]=v[9]
 }
 faces.forEach((n,j)=>bytes.writeUInt16LE(n,vertices.length*14+j*2))
 grove[name]=[vertices.length,bytes.toString('base64')]
 console.log(name,tips.length,vertices.length,faces.length/3)
}
generate('silkTree',944,0)
generate('grove',557,1)
fs.writeFileSync(fileURLToPath(new URL('./grove.json',import.meta.url)),JSON.stringify(grove))
