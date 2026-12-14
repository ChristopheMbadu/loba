const assert=require('node:assert/strict'),fs=require('node:fs'),vm=require('node:vm')
process.chdir(__dirname)
const voyage=vm.runInNewContext(fs.readFileSync('voyage.js','utf8')+';voyage')
const lessons=JSON.parse(fs.readFileSync('../../Loba/Resources/lessons.json'))
let runs=0
for(const language of new Set(lessons.map(l=>l.language))){
 const units=lessons.filter(l=>l.language===language)
 for(const locale of ['en','fr']){
  const words=[]
  for(const unit of units){
   for(const w of unit.words)words.push({answer:w.term,prompt:w[locale]||w.fr||w.en})
   for(const seed of [0,.67]){
    const g=voyage({words},()=>seed)
    if(!g.q){assert.ok(words.length<2);continue}
    assert.equal(g.questions.length,9)
    for(let i=0;i<9;i++){
     const {w,side,choices}=g.q
     assert.equal(w.answer,words[w.id].answer)
     assert.equal(choices[(side+1)/2],w.prompt)
     assert.notEqual(choices[0],choices[1])
     if(i)assert.notEqual(w.id,g.questions[i-1].w.id)
     assert.equal(g.pick(0),undefined)
     assert.equal(g.pick(i%3?side:-side),!!(i%3))
     assert.equal(g.pick(side),undefined)
     g.next()
    }
    assert.equal(g.q,undefined);assert.equal(g.score,6);assert.equal(g.missed.length,3);runs++
   }
  }
 }
}
for(const words of [[],[{answer:'Mbote',prompt:'Hello'},{answer:'mbote!',prompt:'Hi'}]])
 assert.equal(voyage({words}).questions.length,0)
console.log(runs,'nine-crossing voyages passed')

// Stress repeated campaigns with just the bundled river bank, even before
// any Studio audio, words or sentences have arrived on the device.
const stress=vm.runInNewContext(['voyage','riverbank'].map(f=>fs.readFileSync(f+'.js','utf8')).join('\n')+
 ';({voyage,riverBank,shuffle})')
let seed=3490, journeys=0
const rng=()=>((seed=Math.imul(seed,1664525)+1013904223>>>0)/4294967296)
for(const code of ['ln','sw'])for(const fr of [true,false]){
 const words=stress.riverBank({words:[],fr},code)
 const modes=['memory','reverse','read','phrase','gap','reverse','read','gap','memory']
 const arrangements=new Set()
 let recent=[]
 for(let trial=0;trial<200;trial++){
  const run=stress.voyage({words},rng,{modes:stress.shuffle(modes,rng),recent})
  const sides=run.questions.map(q=>q.side)
  for(const q of run.questions)if(q.w.direction)assert.equal(q.side,q.w.direction)
  const keys=run.questions.map(q=>q.w.key)
  assert.equal(keys.length,9);assert.equal(new Set(keys).size,9)
  assert.equal(Math.abs(sides.reduce((x,y)=>x+y)),1)
  assert.ok(!sides.some((s,i)=>s===sides[i-1]&&s===sides[i-2]))
  assert.ok(keys.every(k=>!recent.slice(-15).includes(k)))
  arrangements.add(keys.join('-'))
  recent=[...recent.filter(k=>!keys.includes(k)),...keys].slice(-64)
  journeys++
 }
 assert.equal(arrangements.size,200)
}
console.log(journeys,'seeded shuffles passed with no reuse of the last 15 prompts')
