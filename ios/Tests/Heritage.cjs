// node Tests/Heritage.cjs
const fs=require('node:fs'),vm=require('node:vm'),assert=require('node:assert/strict')
const read=name=>fs.readFileSync(__dirname+'/../Loba/Resources/'+name)
const script=read('heritage.html').toString().split('<script>')[1].split('</script>')[0]
for(const french of [false,true]){
 let saved='{}',seed=237
 const Math2=Object.create(Math)
 Math2.random=()=>(seed=seed*16807%2147483647)/2147483647
 const app={addEventListener(){},querySelector(){return {focus(){}}}}
 function load(){
 const ctx=vm.createContext({TextDecoder,atob,Math:Math2,assert,console,
 document:{getElementById:()=>app,createElement:()=>({}),head:{appendChild(){}},documentElement:{},body:{}},
 window:{scrollTo(){},WiresAudio:{postMessage(event){if(event.startsWith('heritage{'))saved=event.slice(8)}}}})
 vm.runInContext(script.replace('__FR__',String(french)).replace('__STILL__','true')
 .replace('__SAVE__',Buffer.from(saved).toString('base64')).replace('__DATA__',read('heritage.txt').toString('base64')).replace('__MAP__',read('drc-map.json').toString('base64')),ctx)
 return ctx
 }
 vm.runInContext(`
 assert.equal(cards.length,86)
 assert.equal(new Set(deck.map(q=>q.key)).size,deck.length)
 for(const c of cards){assert(c.title&&c.source&&c.text);assert(!copy(c).includes('['));assert(!note(c).includes('undefined'))}
 for(const q of deck){
  round=[q];step=0;results=[];begin()
  assert(task.answer&&task.question)
  if(task.order){
   for(const v of task.order)pick(task.choices.findIndex((x,i)=>x===v&&!selected.includes(i)))
  }else{
   assert.equal(new Set(task.choices).size,task.choices.length)
   assert(task.choices.includes(task.answer));pick(task.choices.indexOf(task.answer))
  }
  assert.deepEqual(results,[true])
 }
 assert.equal(state.right.length,deck.length)
 console.log(lang,deck.length,'challenges solved')
 save()
 `,load())
 assert(saved.length<64000)
 vm.runInContext(`
 assert.equal(state.right.length,deck.length)
 for(let n=0;n<8;n++){
  state.seen=[];state.recent=[];state.read=[]
  const total=deck.filter(q=>q.c.level===n||n===7).length
  for(let i=0;i<total;i+=5){
   const batch=plan(n)
   assert.equal(new Set(batch.map(q=>q.c.id)).size,5)
   for(const q of batch){
    if(state.seen.length<total)assert(!state.seen.includes(q.key),'repeat '+q.key+' '+state.seen.length+'/'+total)
    track(state.seen,q.key);track(state.recent,q.c.id);state.recent=state.recent.slice(-5);track(state.read,q.c.id);state.modes=[q.mode]
   }
  }
  assert.equal(state.seen.length,total)
 }
 round=[deck[0]];step=0;results=[];begin();pick(task.choices.findIndex(x=>x!==task.answer));assert.deepEqual(results,[false])
 `,load())
}
