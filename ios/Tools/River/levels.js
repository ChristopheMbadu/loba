// The level map and game share these lengths, first-try goals and exercise mixes.
const levels=[
 [5,3,'First paddle','Premier départ','Find the meaning','Trouve le sens','rrrrr'],
 [6,4,'Trading places','Au marché','Translate both ways','Traduis dans les deux sens','rvvvrv'],
 [6,4,'River talk','Sur le fleuve','Understand phrases','Comprends les phrases','pvpppr'],
 [7,5,'Lost words','Mots perdus','Fill the gaps','Complète les phrases','ggpggvg'],
 [8,6,'Memory rapids','Les rapides','Remember the word','Retiens le mot','mmvmmgmp'],
 [9,7,'River master','Maître du fleuve','Master every challenge','Relève tous les défis','mgpvggmvp']
].map(([length,goal,en,fr,hint,hintFr,pattern])=>({length,goal,title:L(en,fr),hint:L(hint,hintFr),modes:[...pattern].map(m=>({r:'read',v:'reverse',p:'phrase',g:'gap',m:'memory'})[m])}))
const active=deck.code||(/swahili/i.test(deck.language)?'sw':'ln')
const languages=[...new Set([active,'ln','sw'])]
let code=languages.includes(log.choice)&&log.active===active?log.choice:active
const language=()=>code==='ln'?'Lingala':code==='sw'?'Swahili':deck.language
function progress(){
 if(!log.courses[code])log.courses[code]={best:levels.map(()=>0),recent:[],day:0,layout:-1}
 return log.courses[code]
}
function unlocked(){
 const next=levels.findIndex((level,i)=>progress().best[i]<level.goal)
 return next<0?levels.length-1:next
}
let level=unlocked()
function updateMenu(){
 const info=levels[level]
 $('languageName').textContent=language()
 $('language').ariaLabel=L('Change language. ','Changer de langue. ')+language()
 $('play').textContent=(level+1)+'  ·  '+info.title+'   ›'
 $('sub').textContent=info.hint+'   ·   '+L('Goal ','Objectif ')+info.goal+'/'+info.length
 $('levels').textContent=L('Levels','Niveaux')
 $('journal').textContent=L('Journal','Carnet')
}
function switchLanguage(){
 if(phase!=='home'||!$('cover').hidden)return
 code=languages[(languages.indexOf(code)+1)%languages.length]
 log.active=active;log.choice=code
 level=unlocked();save();updateMenu();send('next')
}
function openLevels(){
 startMenu();$('intro').hidden=true
 panel(L('River levels','Niveaux'),language()+'   ·   '+L('First-try goals','Objectifs au premier essai'),L('Back','Retour'),startMenu)
 $('review').className='trail'
 levels.forEach((info,i)=>{
  const locked=i>unlocked(),best=progress().best[i]
  const b=action('',()=>{if(i<=unlocked()){level=i;begin()}})
  b.disabled=locked;b.className=locked?'locked':i===level?'current':''
  const dot=document.createElement('b'),title=document.createElement('span'),hint=document.createElement('small'),mark=document.createElement('strong')
  dot.textContent=String(i+1);title.textContent=info.title
  hint.textContent=info.hint+'   ·   '+info.goal+'/'+info.length
  title.append(hint)
  if(locked){
   mark.innerHTML='<svg viewBox="0 0 24 24" aria-hidden="true"><rect x="5" y="10" width="14" height="11" rx="3"/><path d="M8 10V7a4 4 0 0 1 8 0v3"/></svg>'
   b.ariaLabel=info.title+L(', locked',', verrouillé')
  }else{
   mark.textContent=best>=info.goal?(best===info.length?'★ ':'✓ ')+best+'/'+info.length:'›'
   if(best===info.length)mark.className='perfect'
  }
  b.append(dot,title,mark)
 })
}
function dateCode(){
 const today=new Date()
 return today.getFullYear()*10000+(today.getMonth()+1)*100+today.getDate()
}
function setupExpedition(){
 const state=progress(),date=dateCode()
 let seed=riverHash(code+date)
 const rng=daily?()=>((seed=Math.imul(seed,1664525)+1013904223>>>0)/4294967296):Math.random
 const index=daily?5:level
 const modes=adventure?shuffle([...levels[index].modes],rng):Array(9).fill('read')
 const bank=riverBank(deck,code)
 const unlockedOnly=bank.filter(w=>w.id>=0&&!w.phrase)
 // Pad short starter sets with river words so a nine-fork Quick play
 // doesn't immediately reuse the very first question.
 const words=!adventure&&riverWords(unlockedOnly).length>=modes.length?unlockedOnly:bank
 const run=voyage({words},rng,{modes,recent:daily?[]:state.recent})
 run.date=date;run.goal=adventure?levels[index].goal:0
 run.start=adventure?Math.floor(rng()*(10-modes.length)):0
 // Include both close-ups on each expedition. Only one of each species per first bag.
 const bag=shuffle([0,1,2,5],rng)
 const routeAnimals=shuffle([3,4,...bag.slice(0,modes.length-2)],rng)
 while(routeAnimals.length<modes.length){
  const next=shuffle([0,1,4,5],rng).find(n=>!routeAnimals.slice(-3).includes(n))
  routeAnimals.push(next)
 }
 let layout=riverHash(routeAnimals.join('')+'-'+run.start)
 if(!daily&&state.layout===layout){
  routeAnimals.unshift(routeAnimals.pop())
  layout=riverHash(routeAnimals.join('')+'-'+run.start)
 }
 run.layout=layout
 run.sightings=Array(9).fill(-1)
 routeAnimals.forEach((type,i)=>{run.sightings[run.start+i]=type})
 run.sunlight=adventure?rng()*.62:0
 run.shower=adventure?run.start*21+Math.floor(rng()*(modes.length-2))*21:73
 run.questions.forEach((q,i)=>{
  q.crossing=run.start+i;q.animal=routeAnimals[i];q.treasure=q.animal===4?(q.crossing<4?1:2):0
 })
 return run
}
function rememberQuestion(q){
 if(daily)return
 const state=progress()
 state.layout=game.layout
 state.recent=[...state.recent.filter(k=>k!==q.w.key),q.w.key].slice(-64)
 save()
}
function memoryToggle(){
 if(paused||phase!=='ask'||game.q.kind!=='memory'||!first)return
 game.q.covered=!game.q.covered
 memoryView(game.q)
}
function memoryView(q){
 const memory=q.kind==='memory'&&first
 $('recall').hidden=!memory
 $('left').hidden=$('right').hidden=memory&&!q.covered
 $('word').hidden=memory&&q.covered
 $('reply').hidden=!adventure||!!deck.demo||q.kind==='reverse'||q.kind==='gap'||memory
 if(memory){
  $('recall').textContent=q.covered?L('Look again','Revoir le mot'):L('Show choices','Voir les choix')
  $('hint').textContent=q.covered?L('What did it mean?','Quel était le sens ?'):L('Remember this word','Retiens ce mot')
  if(q.covered)send('stop')
 }
}
$('recall').onclick=memoryToggle
$('levels').onclick=openLevels
$('language').onclick=switchLanguage
