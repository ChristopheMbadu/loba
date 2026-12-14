const fs=require('node:fs'),assert=require('node:assert/strict')
const {route,channel,obstacles,clearance}=Function(fs.readFileSync(__dirname+'/current.js','utf8')+';return {route,channel,obstacles,clearance}')()
let min=100, peak=0
for(let i=0;i<9;i++)for(let s of [-1,1]){
 const f=route(i,s),start=i*21+6.56,b=obstacles(start)
 let prev=0
 for(let k=0;k<=1608;k++){
  const p=f(k/240),z=p.distance-i*21
  assert(z>=prev-.0001&&z-prev<.03)
  prev=z
  const gap=clearance(channel(start+z)+p.x,z,p.heading,b)
  min=Math.min(min,gap);peak=Math.max(peak,Math.abs(p.bankAngle))
  if(Math.abs(z-8)<.01)assert(s*p.x>1.5)
 }
 assert(Math.abs(prev-21)<.001)
}
console.log({min,peak});assert(min>0)
