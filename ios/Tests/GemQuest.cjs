// Run with node Tests/GemQuest.cjs. Exercise the actual bundled game rules.
const fs = require('node:fs')
const path = require('node:path')
const vm = require('node:vm')
const assert = require('node:assert/strict')
const file = path.join(__dirname, '../Loba/Resources/GemQuest.html')
const script = fs.readFileSync(file, 'utf8').split('<script>')[1].split('</script>')[0]
new vm.Script(script)
const part = (from, to) => {
  const i = script.indexOf(from), j = script.indexOf(to, i + 1)
  assert(i >= 0 && j > i)
  return script.slice(i, j)
}
let seed = 99
const math = Object.create(Math)
math.random = () => (seed = 16807 * seed % 2147483647) / 2147483647
const rules = part('const N=7', 'const $=') + `
  let start={externalSave:true,words:[]}, course='ln', fr=false, bank,custom,scope,
    journal,a,lv,goal,moves,score,got,round,continueUsed,latest,bag,past,ratings,
    stage='play',queue=[],tactile=true;
  function showNext() {}
` + part('function normalizeDeck()', 'function showNext()') + `
  function setup(terms) {
    start.words=terms.map((answer,id)=>({answer,prompt:'meaning '+id,id}))
    normalizeDeck()
    lv=4;goal=mission(lv);a=giveStarter(freshBoard(goal.colors))
    moves=goal.moves;score=got=0;round=[];queue=[];resetBook()
    return snapshot()
  }
  ;({freshBoard,mission,groups,legal,giveStarter,resolveSwap,exchange,planWave,collapse,reshuffle,
     makeTile,setup,pickWord,snapshot,restore})
`
const g = vm.runInNewContext(rules, {Math:math})
let swaps = 0, powers = 0, cascades = 0
for (let level=1; level<=72; level++) {
  const {colors,want} = g.mission(level)
  let a = g.giveStarter(g.freshBoard(colors, want))
  assert.equal(a[24].p, 'bomb')
  for (let turn=0; turn<15; turn++) {
    assert.equal(g.groups(a).length, 0)
    const moves = g.legal(a, want)
    assert(moves.length)
    const {i,j} = turn===0 ? {i:24,j:25} : moves[0]
    g.exchange(a,i,j)
    let matches=g.resolveSwap(a,i,j), chain=0
    assert(matches.length)
    swaps++
    while (matches.length) {
      assert(++chain < 100)
      const plan=g.planWave(a,matches,chain===1?[j,i]:[],chain)
      if(turn===0 && chain===1) {
        assert(plan.clear.size>=9)
        assert(plan.beams.some(b=>b.p==='bomb'))
      }
      assert.equal(plan.beams.length,new Set(plan.beams.map(b=>b.i)).size)
      assert(plan.score > 0)
      powers+=plan.beams.length
      if(chain>1)cascades++
      const {next,from}=g.collapse(a,plan.clear,plan.create,colors)
      for(let n=0;n<49;n++) {
        assert(next[n].k>=0 && next[n].k<colors)
        assert(from[n]<=n && (n-from[n])%7===0)
      }
      a=next
      matches=g.groups(a)
    }
    if(!g.legal(a).length)a=g.reshuffle(a,colors,want)
  }
}
assert(cascades>0 && powers>=72)
const a=Array.from({length:49},(_,i)=>g.makeTile((i+Math.floor(i/7))%5))
a[24].p=a[25].p='bomb'
const duo=g.planWave(a,g.resolveSwap(a,24,25),[24,25],1)
assert(duo.duo && duo.beams.length===2 && duo.clear.size>=25)
const terms=['Mbote','Mai','Matɔndi','Ndeko']
g.setup(terms)
const ids=Array.from({length:4},()=>g.pickWord(1))
assert.equal(new Set(ids).size,4)
const save=g.snapshot()
assert(g.restore(save))
g.setup([...terms,'Mwana'])
assert(g.restore(save))
const expanded=g.snapshot()
assert.deepEqual(expanded.a,save.a)
assert(expanded.bag.includes(4))
g.setup(['Mai','Mbote','Matɔndi','Ndeko'])
assert(!g.restore(save))
console.log(swaps,'swaps,',powers,'power activations,',cascades,'cascade waves. Double bomb, vocabulary rotation, unlock and restore passed.')

// Drive the same reading clock as the WebKit board, including native replies.
let now=0, seq=0
const timers=new Map(), seen=[], events=[], host={}
function tick(ms){
  const target=now+ms
  while(timers.size){
    const [key,t]=[...timers].sort((a,b)=>a[1].at-b[1].at)[0]
    if(t.at>target)break
    timers.delete(key); now=t.at; t.fn()
  }
  now=target
}
const clock=vm.createContext({
  window:host,performance:{now:()=>now},sheet:{open:false},document:{hidden:false},
  bank:['Mai','Mbote','Nazali malamu','A'].map((term,i)=>({term,meaning:'test',source:i,audio:i!==2})),
  queue:[0,1,2,3],audioOn:true,showTimer:0,busy:true,latest:0,stage:'play',
  setTimeout(fn,ms){timers.set(++seq,{fn,at:now+ms});return seq},
  clearTimeout(key){timers.delete(key)},broadcast(type,data){if(data)events.push(data)},
  save(){},reveal(){seen.push(clock.latest)}
})
vm.runInContext(part('let readingToken=', 'function playAnim'),clock)
clock.showNext(); tick(3000); assert.equal(seen.length,0)
clock.busy=false; clock.showNext(); tick(4800)
assert.deepEqual(seen,[0])
host.GemQuestVoiceDone(events.at(-1).token,true)
tick(699);assert.deepEqual(seen,[0])
tick(1);assert.deepEqual(seen,[0,1])
const old=events.at(-1).token
tick(2000);clock.readCurrent('listen');host.GemQuestVoiceDone(old,true)
tick(3500);assert.equal(clock.latest,1)
host.GemQuestVoiceDone(events.at(-1).token,true)
tick(700);assert.equal(clock.latest,2)
clock.audioOn=false
tick(2999);assert.equal(clock.latest,2)
tick(1);assert.equal(clock.latest,3);assert(!events.at(-1).audible)
clock.suspendReading();tick(6000);clock.showNext()
assert.equal(events.at(-1).id,3)
tick(3000);assert.equal(clock.showTimer,0)
console.log('Cascade wait, long recording, gap, replay, stale reply, silent word, mute and resume passed.')
clock.audioOn=true
clock.queue.push(0,1)
clock.showNext()
tick(14999);assert.equal(clock.latest,0)
tick(1);assert.equal(clock.latest,1)
host.GemQuestVoiceDone(events.at(-1).token,false)
tick(2999);assert(clock.showTimer)
tick(1);assert.equal(clock.showTimer,0)
clock.bank[2].meaning='A longer phrase with a longer translation'
clock.queue.push(2,3);clock.showNext()
tick(5199);assert.equal(clock.latest,2)
tick(1);assert.equal(clock.latest,3)
console.log('Stalled audio, failed playback and extra reading time for long phrases passed.')

// Drive the same menu handlers as the iOS board with a minimal dialog harness.
for (const fr of [false,true]) {
  const buttons=new Map(), sent=[]
  const board={lv:2,moves:19,a:[[1,'bomb'],[2,'']]}
  let restored, title
  const ui={
    start:{canClose:true,lockCourse:true},sheet:{open:false},stage:'play',busy:true,
    lv:2,moves:19,custom:true,still:false,tactile:true,navigator:{},
    L:(en,alt)=>fr?alt:en,objective:()=>'',courseName:()=>'Swahili',el:()=>{},
    panel:name=>{title=name;buttons.clear();ui.sheet.open=true},
    action:(text,callback)=>buttons.set(text,callback),
    save:()=>{restored=structuredClone(board)},broadcast:event=>sent.push(event),
    close:()=>{ui.sheet.open=false},bridgeReady:()=>true
  }
  vm.createContext(ui)
  vm.runInContext(part('function leaveButton()', 'function instructions('),ui)
  ui.requestMenu()
  assert.equal(ui.sheet.open,false)
  assert.equal(vm.runInContext('menuPending',ui),true)
  vm.runInContext(part(' busy=false;\n const openMenu=', ' a.forEach((t,n)=>t.el.tabIndex'),ui)
  assert.equal(vm.runInContext('openMenu',ui),true)
  ui.mainMenu()
  assert.equal(title,fr?'Menu principal':'Main menu')
  assert.deepEqual(restored,board)
  buttons.get(fr?'Réglages':'Settings')()
  buttons.get(fr?'Menu principal':'Main menu')()
  buttons.get(fr?'Continuer':'Resume')()
  assert.equal(ui.sheet.open,false)
  assert.deepEqual(sent,[])
  ui.requestMenu()
  buttons.get(fr?'Retour à Congolingo':'Back to Congolingo')()
  assert.deepEqual(sent,['close'])
}
console.log('English and French home, deferred combo menu, settings, resume and explicit exit passed.')
