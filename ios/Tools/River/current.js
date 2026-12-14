// Fixed steps keep the hull tests independent of display refresh and capture rate.
const channel=z=>1.32*Math.sin(.083*z)+.42*Math.sin(.168*z)
const sailTime=6.7, hz=120, lengthSteps=804
const hull=[[-2.08,.27],[-1.45,.56],[-.75,.71],[0,.76],[.75,.71],[1.45,.56],[2.08,.27]]
const blend=x=>Math.max(0,Math.min(1,x))**2*(3-2*Math.max(0,Math.min(1,x)))
function shore(j,k){
 const r=Math.sin(j*171.56+k*76.81)
 return {r,z:j*6+1+1.23*k,x:channel(j*6+1)+k*(8.85+.5*r)}
}
function obstacles(start){
 const mid=channel(start+8)
 const objects=[[mid,8,.89],[mid+.255,7.59,.57],[mid-.322,7.48,.53],[mid,8.77,.69],[mid,7.23,.69]]
 for(const k of [-1,1]){
  objects.push([mid+k*3.57,8,.1])
  for(let j=Math.floor(start/6)-1;j<=Math.ceil((start+23)/6);j++){
   let {x,z,r}=shore(j,k)
   objects.push([x-k*4.19,z-start+.03,.88*(.91+.34*r)])
   if((j>=22?j%3!==1:(j+2*k+5)%6===0)&&!(j>=12&&j<=21))
    objects.push([x-k*3.68,z-start+1.05,1.52])
  }
 }
 return objects
}
function clearance(x,z,yaw,objects){
 let margin=99
 for(let [offset,r] of hull){
  const a=x+offset*Math.sin(yaw),b=z+offset*Math.cos(yaw)
  for(let [u,v,w] of objects){
   if(Math.abs(v-b)>3)continue
   margin=Math.min(margin,Math.hypot(a-u,b-v)-r-w)
  }
 }
 return margin
}
function route(index,dir){
 const start=index*21+6.56,objects=obstacles(start),dt=1/hz
 const path=[],speeds=[0]
 let speed=0,total=0
 for(let i=1;i<=lengthSteps;i++){
  const t=i*dt,drive=Math.max(0,Math.sin(t*Math.PI*2/1.34))
  speed+=dt*(1.2+5.6*drive*(1-.85*blend((t-1.0)/.48)*blend((4.27-t)/.58))-.189*speed*speed)
  const v=speed*blend((sailTime-t)/1.43)
  speeds.push(v);total+=v*dt
 }
 let z=0,a=channel(start),vx=0,yaw=0,roll=0,spin=0
 for(let i=0;i<=lengthSteps;i++){
  const v=speeds[i]*21/total
  z+=v*dt
  const dest=s=>channel(start+s)+dir*2.04*blend(s/6.5)*blend((17-s)/7.1)
  const goal=dest(z),slope=(dest(z+.1)-dest(z-.1))*5
  const force=13*(goal-a)+6.9*(slope*v-vx)+.21*Math.sin(z*.73)
  vx+=force*dt
  const prev=yaw
  yaw+=(Math.atan2(vx,Math.max(1.6,v))-yaw)*dt*7
  a+=vx*dt
  // Soft fenders. Resolve penetration laterally, away from the nearest contact.
  for(let iter=0;iter<5;iter++){
   let gap=clearance(a,z,yaw,objects)
   if(gap>=.035)break
   const side=clearance(a+.02,z,yaw,objects)>gap?1:-1
   a+=side*(.04-gap);vx=side*Math.max(0,side*vx)
  }
  spin+=dt*(-39*roll-9*spin-1.12*v*(yaw-prev)/dt)
  roll+=spin*dt
  const fade=blend((21-z)/1.28)
  path.push({distance:index*21+z,gate:8-z,x:(a-channel(start+z))*fade,heading:yaw*fade,bankAngle:roll*fade,speed:v,drive:(v-speeds[Math.max(0,i-1)]*21/total)*hz,hand:dir})
 }
 return seconds=>{
  const u=Math.max(0,Math.min(lengthSteps,seconds*hz)),i=Math.floor(u)
  const state={...path[i]}
  if(i<lengthSteps)for(const key in state)state[key]+=(path[i+1][key]-state[key])*(u-i)
  return state
 }
}
