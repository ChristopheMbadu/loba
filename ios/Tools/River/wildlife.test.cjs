// Run the production scene transforms without creating a WebGL context.
const assert=require('node:assert/strict'),fs=require('node:fs')
const src=fs.readFileSync(__dirname+'/render.js','utf8'),meshes=require('./canopy.json')
const {pose,route}=new Function('canvas',fs.readFileSync(__dirname+'/current.js','utf8')+'\n'+src.slice(src.indexOf(' const {sin'),src.indexOf(' function shader'))+src.slice(src.indexOf(' const bend='),src.indexOf('  function bind(o,pass)'))+src.slice(src.indexOf('  if(watch||dive){'),src.indexOf('  texture(0,null)'))+' return groups\n}\nreturn {pose:draw,route}')({width:390,height:800})
for(const key of ['guenonHead','guenon','guenonEyes','bough','tetra','gravel','guenonUpper','forearm','paw','fig','foliage']){
 const [n,data]=meshes[key],b=Buffer.from(data,'base64')
 assert.equal((b.length-14*n)%6,0)
 for(let i=14*n;i<b.length;i+=2)assert.ok(b.readUInt16LE(i)<n)
}
const len=(a,b)=>Math.hypot(...a.map((v,i)=>v-b[i]))
const start=m=>m.slice(12,15), end=m=>start(m).map((v,i)=>v+.232*m[i+4])
const routeState=route(3,1)(1)
let prev,most=0
for(let k=0;k<276;k++){
 const t=k/60, g=pose({...routeState,time:t,watch:4.6-t,expedition:true})
 const a=g.guenonUpper[0],b=g.forearm[0],c=g.paw[0]
 assert.ok(len(end(a),start(b))<1e-6 && len(end(b),start(c))<1e-6)
 assert.ok(len(start(g.fig[0]),start(c))<1e-6)
 if(prev)most=Math.max(most,len(prev,start(c)))
 prev=start(c)
 assert.ok(!g.upper && !g.tetra)
}
assert.ok(most<.043,most)
for(const low of [true,false]){
 let previous
 for(let k=0;k<324;k++){
  const t=k/60, g=pose({...routeState,time:t,dive:5.4-t,low,expedition:true})
  assert.equal(g.tetra.length,low?10:15)
  g.tetra.forEach((m,i)=>{
   if(!previous)return
   const delta=start(m).map((v,j)=>v-start(previous[i])[j])
   const dot=delta.reduce((sum,v,j)=>sum-v*m[8+j],0)
   assert.ok(dot>0,'swimming backwards at '+t+', fish '+i)
  })
  previous=g.tetra
 }
}
console.log('Verified packed mesh indices, arm joints, fruit grip and swimming direction at 60 Hz')
