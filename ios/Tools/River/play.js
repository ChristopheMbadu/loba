const $=id=>document.getElementById(id),L=(en,fr)=>deck.fr?fr:en
function send(code){
 if(window.webkit?.messageHandlers?.wires)window.webkit.messageHandlers.wires.postMessage(code)
 else if(window.WiresAudio)window.WiresAudio.postMessage(code)
 else if(code==='close')startMenu()
}
const canvas=$('screen'),names=deck.fr?['Les palmiers','Les gorges','Le village']:['Palm forest','The narrows','Riverside village']
let course,draw,game,phase='home',time=0,distance=0,gate=8,x=0,heading=0,moving=0,dir=0,paused=false,first=true,turnIn=0,last=0,stopped=false
const still=deck.still||matchMedia('(prefers-reduced-motion: reduce)').matches
// EXPEDITION
document.documentElement.lang=deck.fr?'fr':'en'
$('close').ariaLabel=L('Close','Fermer')
updateMenu()
$('exit').textContent=L('Back to Practice','Retour à la pratique')
if(deck.fr)$('title').innerHTML='Fleuve Congo<div>L’aventure</div>'
function size(){
 const ratio=Math.min(devicePixelRatio||1,2,Math.sqrt((low?560000:1250000)/(innerWidth*innerHeight)))
 air.canvas.width=Math.round(innerWidth);air.canvas.height=Math.round(innerHeight)
 canvas.width=Math.round(innerWidth*ratio);canvas.height=Math.round(innerHeight*ratio)
}
function view(){
 draw({expedition:adventure,sightings:game?.sightings,sunlight:game?.sunlight,dive,watch,low,paintID:log.boat,scarfID:log.scarf,...(phase==='sail'&&!still?course(moving):{}),time:still?0:time,distance,x,heading,gate,turnIn,stage:Math.min(2,Math.floor((game?.index||0)/3)),still,home:phase==='home',travel:phase==='sail'?moving:0,finish:phase==='end'});weather()
}
function startMenu(){
 fx.stop();adventure=true;daily=false;watch=dive=0;$('backField').hidden=true;moving=0;phase='home';paused=false;game=null;distance=0;x=0;heading=0;gate=8;turnIn=0;last=0
 updateMenu();$('intro').hidden=false;$('cover').hidden=$('round').hidden=true
}
function panel(title,sub,action,fn){
 $('headline').textContent=title;$('summary').textContent=sub;$('resume').textContent=action;$('resume').onclick=fn
 $('review').className='';$('cover').hidden=false;$('review').replaceChildren()
}
function begin(){
 game=setupExpedition();if(adventure&&game.q)fx.start();moving=watch=dive=0;$('cover').hidden=true
 if(!game.q){panel(L('More words needed','Encore quelques mots'),L('Unlock two different words in a lesson to play.','Débloque deux mots différents pour jouer.'),L('Back','Retour'),startMenu);return}
 send('next');turnIn=still?0:1;distance=game.start*21;x=0;heading=0;gate=8;paused=false
 $('intro').hidden=$('cover').hidden=true;$('round').hidden=false
 ask()
}
function speak(manual){
 if(!game?.q||paused||phase!=='ask')return
 const w=game.q.w
 if(['reverse','gap'].includes(game.q.kind)||game.q.covered)return
 if(w.audio)send((manual?'say':'hear')+w.id)
}
function ask(){
 phase='ask';last=0;first=true;claimed=false;watch=dive=0;$('spot').hidden=true;$('word').hidden=false;$('reply').hidden=!adventure||!!deck.demo
 let q=game.q
 rememberQuestion(q)
 const audible=q.w.audio&&!['reverse','gap'].includes(q.kind)
 const prefix=adventure&&!daily?L('L','N')+(level+1)+'  ·  ':''
 $('name').textContent=prefix+(adventure?ports[q.crossing]:names[Math.floor(game.index/3)])+'   '+(game.index+1)+'/'+game.questions.length
 $('dots').replaceChildren(...game.questions.map((v,i)=>{
  const el=document.createElement('i');el.className=i===game.index?'now':i<game.index?(v.failed?'retry':'won'):'';return el
 }))
 $('term').textContent=q.display
 $('word').style.fontSize=q.display.length>20?'18px':''
 $('word').querySelector('svg').style.display=audible?'':'none'
 $('word').disabled=!audible
 $('word').ariaLabel=q.display+(audible?L(', replay',', réécouter'):'')
 $('hint').textContent=q.kind==='gap'?q.w.prompt:q.kind==='reverse'?L('Choose in ','Choisis en ')+language():L('Tap or swipe toward the meaning','Touche ou glisse vers la traduction')
 memoryView(q)
 for(let i=0;i<2;i++){
  let btn=$(i?'right':'left')
  btn.className='';btn.disabled=false
  btn.style.fontSize=q.choices[i].length>19?'16px':''
  btn.querySelector('span').textContent=q.choices[i]
 }
 $('notice').hidden=true;$('steer').hidden=false
 speak(false)
}
function choose(side){
 if(paused||phase!=='ask'||!game?.q)return
 const q=game.q
 if(q.kind==='memory'&&!q.covered)return
 if(first){
  $('recall').hidden=true
  first=false
  if(!game.pick(side)){
   q.failed=true;$('word').hidden=false;send('miss')
   $(side<0?'left':'right').className='wrong';$(side<0?'left':'right').disabled=true
   $(side<0?'right':'left').className='right'
   $('hint').textContent=q.w.answer+' → '+q.w.prompt
   return
  }
 }
 if(side!==q.side)return
 $('reply').hidden=true;$('word').hidden=adventure;$('spot').hidden=!adventure
 $('spot').textContent=q.animal===4?L('Dive for treasure','Plonger pour le trésor'):L('Log ','Observer ')+(deck.fr?speciesFR:species)[q.animal]
 send('stop');send(q.failed?'next':'win')
 if((q.kind==='gap'||q.kind==='reverse')&&q.w.audio)send('hear'+q.w.id)
 course=route(q.crossing,side);phase='sail';dir=side;moving=0
 $('steer').hidden=true;$('notice').hidden=false
 $('notice').textContent=q.w.answer+' → '+q.w.prompt
}
function finish(){
 fx.stop()
 const total=game.questions.length,perfect=game.score===total,passed=game.score>=game.goal
 const next=adventure&&!daily&&passed&&level<levels.length-1
 if(adventure){
  if(perfect)log.medals++
  if(daily)progress().day=game.date
  else progress().best[level]=Math.max(progress().best[level],game.score)
  save()
 }
 phase='end';send('end');$('round').hidden=true
 const title=!adventure?L('Village reached!','Village atteint !'):perfect?L('Golden okapi!','Okapi en or !'):daily?L('Daily voyage','Voyage du jour'):!passed?L('One more try','Encore un essai'):next?L('Level cleared!','Niveau réussi !'):L('River master!','Maître du fleuve !')
 const result=game.score+'/'+total+L(' on the first try',' du premier coup')+(adventure&&!daily&&!passed?L('   ·   Goal ','   ·   Objectif ')+game.goal:'')
 panel(title,result,next?L('Next level','Niveau suivant'):L('Play again','Rejouer'),()=>{if(next)level++;begin()})
 if(next)action(L('Replay','Rejouer'),begin)
 if(adventure&&!daily)action(L('Levels','Niveaux'),openLevels)
 action(L('River menu','Menu du fleuve'),()=>{level=unlocked();startMenu()})
 for(let w of new Set(game.missed)){
  const row=document.createElement('div'),a=document.createElement('b'),b=document.createElement('span')
  a.textContent=w.answer;b.textContent=w.prompt;row.append(a,b);$('review').append(row)
 }
}
function pause(){
 if(paused||!['ask','sail'].includes(phase))return
 paused=true;fx.stop();send('stop')
 panel(L('Taking a break','Petite pause'),$('name').textContent,L('Resume','Reprendre'),()=>{paused=false;if(adventure)fx.start();$('cover').hidden=true;speak(false)})
 action(L('River menu','Menu du fleuve'),startMenu)
}
function tick(dt){
 time+=dt
 if(watch>0||dive>0){
  if(phase==='field'&&still)return
  dive=Math.max(0,dive-dt);watch=Math.max(0,watch-dt)
  if(phase==='field'&&!dive&&!watch)leaveField()
  return
 }
 turnIn=Math.max(0,turnIn-dt*.89)
 if(phase==='sail'){
  if(turnIn>0)return
  if(still&&adventure&&!claimed)collect()
  const prev=moving;moving+=dt
  if(adventure&&!still&&prev<2.3&&moving>=2.3&&[6,7].includes(game.q.crossing))send('rapids')
  if(!still&&[.16,4.18,5.52].some(k=>prev<k&&moving>=k))send('paddle')
  let r=Math.min(1,moving/(still?.46:sailTime)),u=r*r*(3-2*r)
  if(!still){
   ;({distance,x,heading,gate}=course(moving))
  }
  if(r>=1){
   game.next();x=heading=0;gate=8;distance=(game.start+game.index)*21
   if(game.q)ask();else finish();if(still)view()
  }
 }
}
function frame(now){
 if(stopped)return
 if(!document.hidden&&!paused&&(!still||phase==='sail'||last===0)){
  if(!low&&last){slow=Math.max(0,slow+(now-last>38?1:-.25));if(slow>=25){low=true;size()}}
  tick(last?Math.min(.08,(now-last)/1000):0);view()
 }
 last=now;requestAnimationFrame(frame)
}
$('pause').onclick=pause;$('play').onclick=begin;$('word').onclick=()=>speak(true)
$('left').onclick=()=>choose(-1);$('right').onclick=()=>choose(1)
$('close').onclick=$('exit').onclick=()=>send('close')
let start
canvas.onpointerdown=e=>{start=[e.clientX,e.clientY];canvas.setPointerCapture(e.pointerId)}
canvas.onpointerup=e=>{
 if(!start)return
 let dx=e.clientX-start[0],dy=e.clientY-start[1];start=null
 if(Math.abs(dx)>Math.max(24,Math.abs(dy)))choose(Math.sign(dx))
 else if(e.clientY>innerHeight*.29&&Math.abs(e.clientX/innerWidth-.5)>.1)choose(e.clientX<innerWidth/2?-1:1)
}
canvas.onpointercancel=()=>start=null
window.addEventListener('keydown',e=>{if(!e.repeat){if(e.key==='ArrowLeft')choose(-1);if(e.key==='ArrowRight')choose(1);if(e.key==='Escape'){if(phase==='field')leaveField();else pause()}}})
document.addEventListener('visibilitychange',()=>{if(document.hidden){fx.stop();if(phase==='field')leaveField();else pause()};last=0})
function fail(e){
 fx.stop();stopped=true;console.error(e);send('error')
 panel(L('3D unavailable','3D indisponible'),L('Enable WebGL and reopen the game.','Active WebGL et relance le jeu.'),L('Retry','Réessayer'),()=>location.reload())
}
try{
 size();draw=riverRenderer(canvas,models);view()
 window.addEventListener('resize',()=>{size();view()})
 canvas.addEventListener('webglcontextlost',fail)
 send('ready');requestAnimationFrame(frame)
}catch(e){fail(e)}
