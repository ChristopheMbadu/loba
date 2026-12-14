const fs=require('node:fs')
const src=fs.readFileSync(__dirname+'/render.js','utf8'),curr=fs.readFileSync(__dirname+'/current.js','utf8')
const {pose,route,obstacles}=new Function('canvas',curr+'\n'+src.slice(src.indexOf(' const {sin'),src.indexOf(' function shader'))+src.slice(src.indexOf(' const bend='),src.indexOf('  function bind(o,pass)'))+' return {top:add(center,apply(root,top)),dip,cx,boat}\n}\nreturn {pose:draw,route,obstacles}')({width:390,height:763})
let count=0
for(let i=0;i<9;i++)for(const dir of [-1,1]){
 let f=route(i,dir),obs=obstacles(i*21+6.56),gap=99,why
 for(let k=0;k<403;k++){
  const t=k/60,s=f(t),{top,dip,cx,boat}=pose({...s,time:t+i,travel:t})
  for(let j=1;j<=12;j++){
   let [x,y,z]=dip.map((v,k)=>v*j/12+top[k]*(1-j/12));x+=cx;z+=s.distance-21*i-boat
   for(const [a,b,r] of obs){
    if(y>(r===.1?1.56:r>1?3.2:r===.89?1.68:.86))continue
    const d=Math.hypot(x-a,z-b)-r-.11
    if(d<gap){gap=d;why=[t,b,r]}
   }
  }
 }
 if(gap<0){console.log(i,dir,gap,why);count++}
}
if(count)throw Error(count+' paddle conflicts')
console.log('18 passes OK')
