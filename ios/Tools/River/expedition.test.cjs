const vm=require('node:vm'),fs=require('node:fs'),assert=require('node:assert/strict')
process.chdir(__dirname)
const read=name=>fs.readFileSync(name+'.js','utf8')
const source=['current','voyage','riverbank','play'].map(read).join('\n').replace('// EXPEDITION',read('expedition')).replace('// LEVELS',read('levels'))
const lessons=JSON.parse(fs.readFileSync('../../Loba/Resources/lessons.json'))
let total=0
for(const fr of [false,true])for(const still of [false,true])for(const demo of [false,true]){
 const events=[],storage={},locale=fr?'fr':'en'
 const words=lessons.filter(u=>['ln','sw'].includes(u.language)&&(demo||u.position===1))
  .flatMap(u=>[...u.words,...u.sentences].map(w=>({code:u.language,answer:w.term||w.answer,prompt:w[locale],phrase:!w.term,audio:true})))
 const deck={fr,still,demo,code:'ln',language:'Lingala',words}
 const stub=()=>({style:{},children:[],append(...items){this.children.push(...items)},replaceChildren(...items){this.children=items},
  addEventListener(){},getContext:()=>({canvas:{},clearRect(){}}),querySelector:stub})
 const saved=()=>deck.demo?storage.river21:events.filter(v=>v.startsWith('save')).pop().slice(4)
 function create(){
  const elements={cover:{hidden:true}}
  const context=vm.createContext({deck,assert,models:{},events,storage,console,saved,document:{documentElement:{},getElementById:id=>elements[id]??=stub(),createElement:stub,addEventListener(){}},
   window:{WiresAudio:{postMessage:x=>events.push(x)},addEventListener(){}},localStorage:{getItem:k=>storage[k],setItem:(k,v)=>storage[k]=v},matchMedia:()=>({matches:false}),devicePixelRatio:2,innerWidth:320,innerHeight:568,requestAnimationFrame(){},riverRenderer:()=>()=>{},soundscape:()=>({start(){},stop(){},update(){}}),climate(){}})
  vm.runInContext(source,context)
  return script=>vm.runInContext(script,context)
 }
 const run=create()
 run(`
  // Physics is independently sampled for every crossing in current.test.cjs.
  route=()=>t=>({distance:t,x:0,heading:0,gate:8})
  function complete(misses=0){
   const n=game.questions.length,animals=game.questions.map(q=>q.animal)
   if(adventure){
    assert.ok(animals.includes(3)&&animals.includes(4))
    assert.equal(new Set(animals.slice(0,6)).size,Math.min(n,6))
   }
   assert.ok(game.start>=0&&game.start+n<=9)
   for(let i=0;i<n;i++){
    assert.equal(game.index,i);assert.equal(phase,'ask')
    const q=game.q,{side,w,kind}=q
    assert.equal(q.animal,game.sightings[q.crossing])
    assert.equal(q.crossing,game.start+i)
    if(w.id>=0){
     assert.equal(w.answer,deck.words[w.id].answer)
     assert.equal(code,deck.words[w.id].code)
    }else assert.ok(!w.audio)
    const answer=q.choices[(side+1)/2]
    assert.notEqual(normalizeTerm(answer),normalizeTerm(q.choices[(1-side)/2]))
    if(kind==='gap'){
     assert.equal($('hint').textContent,w.prompt)
     assert.equal(normalizeTerm(q.display.replace('_____',answer)),normalizeTerm(w.answer))
    }else assert.equal(answer,kind==='reverse'?w.answer:w.prompt)
    pause();choose(side);assert.equal(phase,'ask');$('resume').onclick()
    assert.equal($('reply').hidden,!!(deck.demo||!adventure||['memory','gap','reverse'].includes(kind)))
    if(kind==='memory'){
     choose(side);assert.equal(phase,'ask');assert.equal($('left').hidden,true)
     memoryToggle();assert.equal($('word').hidden,true);assert.equal($('left').hidden,false)
     memoryToggle();assert.equal($('word').hidden,false);memoryToggle()
    }
    if(i<misses){choose(-side);choose(-side);assert.equal(phase,'ask')}
    choose(side);choose(side);assert.equal(game.score,Math.max(0,i+1-misses));assert.equal(phase,'sail')
    collect();collect()
    assert.equal(watch,adventure&&!still&&q.animal===3?4.6:0)
    assert.equal(dive,adventure&&!still&&q.animal===4?5.4:0)
    if(watch||dive){tick(.05);assert.equal(moving,0);pause();assert.equal(paused,true);$('resume').onclick()}
    for(let a=0;a<260&&phase==='sail';a++)tick(.06)
   }
   assert.equal(phase,'end');assert.equal(game.missed.length,misses)
   assert.ok(saved().length<8100)
  }
  for(const lang of ['ln','sw']){
   assert.equal(code,lang)
   openLevels()
   const buttons=$('review').children
   assert.equal(buttons.length,6);assert.ok(buttons.slice(1).every(b=>b.disabled))
   buttons[2].onclick();assert.equal(phase,'home')
   buttons[0].onclick()
   const previous=game.questions.map(q=>q.w.key),layout=game.layout
   complete(3);assert.equal(unlocked(),0);assert.equal(progress().best[0],2)
   $('resume').onclick();assert.notEqual(game.layout,layout)
   assert.ok(game.questions.every(q=>!previous.includes(q.w.key)))
   const keys=[]
   for(const [i,info] of levels.entries()){
    assert.equal(level,i)
    assert.equal(game.questions.length,info.length)
    assert.deepEqual(game.questions.map(q=>q.kind).sort(),[...info.modes].sort())
    keys.push(...game.questions.map(q=>q.w.key))
    complete()
    assert.equal(unlocked(),Math.min(i+1,5))
    assert.equal(progress().best[i],info.length)
    if(i<5)$('resume').onclick()
   }
   assert.equal(keys.length,41);assert.equal(new Set(keys).size,41)
   assert.equal(log.seen,63)
   startMenu()
   const snapshot=JSON.stringify(log)
   for(const i of [3,4]){
    replayAnimal(i);assert.equal(phase,'field')
    assert.ok(i===3?watch>0:dive>0)
    for(let k=0;k<120;k++)tick(.05)
    if(still){assert.equal(phase,'field');leaveField()}
    assert.equal(phase,'home');assert.equal(dive+watch,0)
    assert.equal(JSON.stringify(log),snapshot)
    replayAnimal(i);leaveField();assert.equal(phase,'home')
   }
   startMenu();daily=true;begin();const deck1=JSON.stringify(game.questions);begin();assert.equal(JSON.stringify(game.questions),deck1)
   complete(1);assert.equal(progress().day,dateCode());assert.equal(game.score,8)
   startMenu();adventure=false;begin();assert.equal(game.questions.length,9)
   assert.ok(game.questions.every(q=>q.kind==='read'))
   assert.equal(new Set(game.questions.map(q=>q.w.key)).size,9);complete(1)
   startMenu();if(lang==='ln')switchLanguage()
  }
  assert.equal(log.medals,12)
  for(const event of events.filter(e=>/^(say|hear)/.test(e)))assert.ok(deck.words[parseInt(event.replace(/^\\D+/,''))]?.audio)
 `)
 if(!demo)deck.log=saved()
 const reopened=create()
 reopened(`
  assert.equal(code,'sw');assert.equal(level,5);assert.equal(log.medals,12)
  assert.equal(progress().day,dateCode());assert.equal(log.seen,63)
  assert.equal(progress().recent.length,new Set(progress().recent).size)
  switchLanguage();assert.equal(code,'ln');assert.equal(level,5)
  assert.deepEqual(progress().best,levels.map(l=>l.length))
 `)
 total+=18
}
console.log(total,'complete voyages passed in Lingala and Swahili, English and French UI, both motion modes, native and demo saves')
