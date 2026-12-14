// Screen-space atmosphere layered over the river camera. Keep all particles deterministic.
function climate(ctx,t,d,travel,dive,still,watch=0,shower=73,sunlight=0){
 const w=ctx.canvas.width,h=ctx.canvas.height
 ctx.clearRect(0,0,w,h)
 const fade=(a,b)=>blend((d-a)/8)*blend((b-d)/8)
 const rain=fade(shower,shower+43),dusk=sunlight+(1-sunlight)*blend((d-138)/25),rapids=fade(112,168)
 ctx.save();ctx.scale(w/390,h/760)
 if(dive||watch){
  const age=dive?5.4-dive:4.6-watch
  if(!still){
   const opacity=1-blend(Math.min(age,dive||watch)/.235)
   ctx.fillStyle=dive?'rgba(67,183,190,'+opacity+')':'rgba(33,73,44,'+opacity+')'
   ctx.fillRect(0,0,390,760)
  }
  for(let i=0;i<51;i++){
   const x=(i*101)%390+9*Math.sin(t*.85+i),y=780-(i*113+t*(dive?27+i%9*4:8))%810,r=.4+(i%9)*.16
   ctx.fillStyle=dive?'#caffff6a':'#ffef905c';ctx.beginPath()
   ctx.arc(x,y,r,0,Math.PI*2);ctx.fill()
  }
  if(dive)for(let i=0;i<21;i++){
   const u=(age*.31+i*.177)%1,x=(i%2?332:63)+13*Math.sin(i+u*10)+14*Math.sin(i*17)
   const y=581-u*671,r=1+(i%5)*.65
   ctx.beginPath();ctx.arc(x,y,r,0,Math.PI*2);ctx.strokeStyle='#affffb77';ctx.lineWidth=.59;ctx.stroke()
   ctx.beginPath();ctx.arc(x-r*.26,y-r*.44,r*.24,0,Math.PI*2);ctx.fillStyle='#ffffffbd';ctx.fill()
  }
  ctx.restore();return
 }
 let mist=ctx.createLinearGradient(0,90,0,400)
 mist.addColorStop(0,'#fff0d600');mist.addColorStop(.55,'#fff6de36');mist.addColorStop(1,'#d2fcff00')
 ctx.fillStyle=mist;ctx.fillRect(0,86,390,350)
 if(!rain){
  for(let i=0;i<6;i++){
   let x=288-i*14+Math.sin(t*.23+i)*16
   let ray=ctx.createLinearGradient(x,112,x-160,435)
   ray.addColorStop(0,'#fff3ab30');ray.addColorStop(1,'#fff8ab00')
   ctx.fillStyle=ray;ctx.beginPath();ctx.moveTo(x,130);ctx.lineTo(x-133,457);ctx.lineTo(x-176,457);ctx.fill()
  }
 }
 if(rain){
  ctx.fillStyle='rgba(24,45,92,'+rain*.29+')';ctx.fillRect(0,0,390,760)
  ctx.strokeStyle='rgba(216,246,255,'+rain*.46+')'
  ctx.beginPath()
  for(let i=0;i<106;i++){
   let x=(i*157+4600-(t*110)%430)%430,y=(i*109+t*(675+i%6*67))%800
   ctx.moveTo(x,y);ctx.lineTo(x-3,y+10+i%13)
  }
  ctx.stroke()
 }
 if(rapids&&!still&&travel>0){
  for(let i=0;i<12;i++){
   let age=(travel*1.16+i*.47)%1
   ctx.strokeStyle='rgba(205,247,255,'+(1-age)*rapids*.63+')'
   ctx.beginPath();ctx.arc(195+177*Math.sin(i*62),470+108*Math.cos(i*13)-224*age*(1-age),2+i%6,0,5);ctx.stroke()
  }
 }
 for(let i=0;i<34*dusk;i++){
  let x=194+183*Math.sin(i*53+t*.39),y=364+143*Math.sin(i*1.32+t*.89)
  ctx.shadowColor='#ffb000';ctx.shadowBlur=8;ctx.fillStyle='rgba(255,237,128,'+(.55+.43*Math.sin(t*2+i))+')'
  ctx.beginPath();ctx.arc(x,y,1.48,0,7);ctx.fill()
 }
 ctx.restore()
}
function soundscape(){
 let ac,noise,master,bus,weather,last=-1,thunder=-1
 function start(){
  thunder=-1
  if(deck.quiet||!window.AudioContext)return
  if(ac){ac.resume().catch(()=>{});return}
  try{
   ac=new AudioContext();master=ac.createGain();master.gain.value=.31;master.connect(ac.destination)
   noise=ac.createBuffer(1,ac.sampleRate*3,ac.sampleRate)
   const b=noise.getChannelData(0)
   for(let i=0;i<b.length;i++)b[i]=Math.random()*2-1
   const stream=ac.createBufferSource();stream.buffer=noise;stream.loop=true
   weather=ac.createBiquadFilter();weather.frequency.value=390
   bus=ac.createGain();bus.gain.value=.24
   stream.connect(weather).connect(bus).connect(master);stream.start()
  }catch{ac=null}
 }
 function tone(f,end,len,vol,pan,rumble=false){
  let now=ac.currentTime,v=ac.createGain(),o=rumble?ac.createBufferSource():ac.createOscillator()
  if(rumble){o.buffer=noise;let filter=ac.createBiquadFilter();filter.frequency.value=f;o.connect(filter).connect(v)}
  else{o.type='sine';o.frequency.setValueAtTime(f,now);o.frequency.exponentialRampToValueAtTime(end,now+len);o.connect(v)}
  v.gain.setValueAtTime(.0001,now);v.gain.linearRampToValueAtTime(vol,now+.018);v.gain.exponentialRampToValueAtTime(.0001,now+len)
  if(ac.createStereoPanner){let p=ac.createStereoPanner();p.pan.value=pan;v.connect(p).connect(master)}else v.connect(master)
  o.start();o.stop(now+len)
 }
 function update(t,d,dive,watch,shower=73){
  if(!ac||ac.state!=='running')return
  let beat=Math.floor(t/.292),pan=Math.sin(t*.65)
  if(beat===last)return
  last=beat
  weather.frequency.setTargetAtTime(dive?130:d>shower+7&&d<shower+40?4300:d>120&&d<165?1650:420,ac.currentTime,.4)
  if(dive){
   if(beat%3===0)tone(280+85*pan,583,.12,.127,pan)
   if(beat%3===1)tone(453,872,.079,.065,-pan)
   return
  }
  if(watch){
   if(beat%8===4)tone(2290,1490,.19,.057,.64)
   if(beat%8===5)tone(1930,2440,.13,.045,.52)
   return
  }
  if(beat%17===5&&d<85)tone(1550,2440,.23,.081,pan)
  if(beat%17===6&&d<85)tone(2220,1820,.16,.05,pan)
  if(!watch&&d>shower+10&&d<shower+34&&thunder!==1){tone(104,0,2.44,1.32,-.58,true);thunder=1}
  if(deck.demo&&deck.music!==false&&d>0){
   let note=[196,294,392,330,247,392,294,440][beat%8]*(d>144?.75:1)
   if(beat%3!==1)tone(note,note*.976,.29,.126,pan*.6)
   if(beat%4===0)tone(143,58,.25,.24,0)
  }
 }
 return {start,update,stop(){if(ac)ac.suspend().catch(()=>{})}}
}
