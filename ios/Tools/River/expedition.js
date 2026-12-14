const ports=['Kinshasa','Pool Malebo','Équateur','Équateur','Kisangani','Kisangani','Inga','Inga','Muanda']
const species=['Butterfly','Hippo','Elephant','Monkey','Fish','Egret'],speciesFR=['Papillon','Hippopotame','Éléphant','Singe','Poisson','Aigrette']
const fx=soundscape(),air=$('air').getContext('2d')
let adventure=true,daily=false,claimed=false,low=false,slow=0,dive=0,watch=0
const log={seen:0,boat:0,scarf:0,medals:0,islands:0,found:0,courses:Object.create(null)}
try{
 const old=JSON.parse(deck.log||localStorage.getItem('river21'))||{}
 for(const k of ['seen','boat','scarf','medals','found'])if(Number.isSafeInteger(old[k])&&old[k]>=0)log[k]=old[k]
 log.seen&=63;log.boat%=3;log.scarf%=3;log.found&=3;log.islands=(log.found&1)+(log.found>>1)
 log.choice=old.choice;log.active=old.active
 for(const [key,state] of Object.entries(old.courses||{}).slice(-5)){
  if(!/^[a-zA-Z-]{2,12}$/.test(key)||!Array.isArray(state?.best))continue
  log.courses[key]={best:[5,6,6,7,8,9].map((max,i)=>Math.min(max,Math.max(0,state.best[i]|0))),
   recent:Array.isArray(state.recent)?state.recent.filter(Number.isSafeInteger).slice(-64):[],
   layout:state.layout>>>0,day:state.day|0}
 }
}catch{}
function save(){
 const json=JSON.stringify(log)
 if(deck.demo){try{localStorage.setItem('river21',json)}catch{}}
 else send('save'+json)
}
function action(name,fn){
 const b=document.createElement('button');b.textContent=name;b.onclick=fn;$('review').append(b);return b
}
// LEVELS
function journal(){
 $('intro').hidden=true
 panel(L('Field journal','Carnet de bord'),L('Golden okapis','Okapis en or')+'  '+log.medals+'   ·   '+L('Hidden islands','Îles secrètes')+'  '+log.islands,L('Back','Retour'),startMenu)
 const seen=(deck.fr?speciesFR:species).filter((_,i)=>log.seen&(1<<i))
 const row=document.createElement('p');row.textContent=seen.length+' / 6   '+seen.join(' · ');$('review').append(row)
 // In the preview both encounters are replayable without progressing the save.
 if(deck.demo||log.seen&8)action(L('Watch the guenon','Voir le cercopithèque'),()=>replayAnimal(3))
 if(deck.demo||log.seen&16)action(L('Watch the Congo tetras','Voir les tétras du Congo'),()=>replayAnimal(4))
 for(const k of ['boat','scarf']){
  const first=k==='boat'?L('Pirogue','Pirogue'):L('Scarf','Foulard')
  const names=k==='boat'?['Kasaï','Lualaba','Ubangi']:['Mango','Lagoon','Hibiscus']
  const available=1+(seen.length>=2)+(log.medals>0)
  const control=action(first+'   ·   '+names[log[k]]+(available===1?'':'   ›'),()=>{log[k]=(log[k]+1)%available;save();view();journal()})
  control.disabled=available===1
 }
 const msg=document.createElement('p');msg.textContent=L('Spot two species for new colours. Ace a level for gold and the final set.','Repère deux espèces pour débloquer des couleurs. Fais un sans-faute pour gagner l’or et la dernière série.');$('review').append(msg)
 action(progress().day===dateCode()?L('Daily voyage  ✓','Voyage du jour  ✓'):L('Daily voyage','Voyage du jour'),()=>{daily=true;adventure=true;begin()})
 action(L('Quick play','Partie rapide'),()=>{adventure=daily=false;begin()})
}
function replayAnimal(i){
 phase='field';paused=false;last=0
 $('cover').hidden=true;$('intro').hidden=true;$('round').hidden=true
 $('backField').hidden=false
 dive=i===4?(still?3.88:5.4):0
 watch=i===3?(still?2.02:4.6):0
 if(!still)fx.start()
 view()
}
function leaveField(){
 if(phase!=='field')return
 $('backField').hidden=true
 startMenu();journal();view()
}
$('backField').textContent=L('Back to journal','Retour au carnet')
$('backField').onclick=leaveField
function collect(){
 if(!adventure||phase!=='sail'||paused||claimed)return
 claimed=true;const i=game.q.animal
 log.seen|=1<<i
 if(i===4){const bit=game.q.treasure;log.found|=bit;log.islands=(log.found&1)+(log.found>>1&1);dive=still?0:5.4}
 if(i===3&&!still)watch=4.6
 save();send('hint')
 $('notice').textContent=(i===4?L('Hidden island  ·  ','Île secrète  ·  '):'')+(deck.fr?speciesFR:species)[i]+'  ✓'
 if(i===3||i===4){
  const detail=i===3?L('Red-tailed guenon','Cercopithèque à queue rouge'):L('Congo tetra','Tétra du Congo')
  $('notice').textContent=(code==='ln'?(i===3?'Makako':'Mbisi')+'  ·  ':code==='sw'?(i===3?'Tumbili':'Samaki')+'  ·  ':'')+detail+'  ✓'
 }
 $('spot').hidden=true
}
function weather(){
 if(adventure)climate(air,still?0:time,distance,moving,dive,still,watch,game?.shower,game?.sunlight)
 else air.clearRect(0,0,air.canvas.width,air.canvas.height)
 if(!paused&&adventure&&['ask','sail','field'].includes(phase))fx.update(time,watch?63:distance,dive,watch,game?.shower)
}
$('journal').textContent=L('Journal & daily voyage','Carnet et défi du jour')
$('journal').onclick=journal
$('spot').onclick=collect
$('reply').textContent=L('Record reply','Répondre')
$('reply').onclick=()=>{
 if(phase!=='ask'||paused)return
 pause();send('reply'+game.q.w.answer.slice(0,60))
}
