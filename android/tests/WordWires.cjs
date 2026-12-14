// Run with node Tests/WordWires.cjs in ios/ or node tests/WordWires.cjs in android/.
const fs = require('node:fs'), path = require('node:path'), vm = require('node:vm')
const assert = require('node:assert/strict')
const folder = ['../Loba/Resources','../app/src/main/assets'].map(s=>path.resolve(__dirname,s)).find(s=>fs.existsSync(s))
const source = fs.readFileSync(path.join(folder,'word-wires.html'),'utf8').split('<script>')[1].split('</script>')[0]
new vm.Script(source)
const {Game,Board,pool,projected} = vm.runInNewContext(source.split('// Host bindings')[0]+';Wires')
const units = JSON.parse(fs.readFileSync(path.join(folder,'lessons.json'),'utf8'))
let seed=78
const random=()=>((seed=seed*16807%2147483647)/2147483647)
function deck(list,ui) {
  const row=s=>({answer:s.term||s.answer,prompt:s[ui]||s.fr,distractors:s.distractors})
  return {fr:ui==='fr',words:list.flatMap(u=>u.words.map(row)),sentences:list.flatMap(u=>u.sentences.map(row))}
}
function fill(g){
  while(!g.full){
    const q=g.q,i=q.tiles.findIndex((x,i)=>x===q.parts[g.s.order.length]&&!g.s.order.includes(i))
    assert(i>=0);g.take(i)
  }
}
let count=0,exercises=0
for(const lang of ['ln','sw']){
  const course=units.filter(u=>u.language===lang)
  for(const ui of ['fr','en'])for(let i=1;i<=course.length;i++){
    const data=deck(course.slice(0,i),ui)
    const g=new Game(data,()=>{},random)
    for(const mode of [0,1]){
      g.select(mode)
      assert.equal(g.s.set.length,3)
      while(!g.s.done){
        assert(g.q.prompt)
        const q=g.q
        assert(q.parts.length<=q.tiles.length&&q.tiles.length<=(mode?9:6))
        assert(q.parts.every(p=>q.tiles.includes(p)))
        g.check();assert(!g.locked)
        fill(g);g.check();assert(g.locked&&g.s.solved)
        g.check();g.undo();assert(g.s.solved&&g.full)
        g.next();count++
      }
      assert.equal(g.s.stars,3)
      g.select(mode,true)
      assert(!g.s.stars&&!g.s.done&&!g.s.order.length)
      for(const entry of g.pools[mode]){
        const raw=mode?{sentences:[],words:[entry]}:{sentences:[entry],words:[]}
        const x=new Game(raw,()=>{},random)
        fill(x);x.check();assert(x.s.solved);exercises++
      }
    }
  }
}
const prompts={sentences:[{prompt:'A test',answer:'Bɔngɔ na ɛlɛli?',distractors:['Na','te']}],words:[{prompt:'Thank you',answer:'Matondo'}]}
const g=new Game(prompts,()=>{},random)
const b=new Board(g,null,null,750,false)
const pos=w=>b.pins[g.q.tiles.indexOf(w)]
function tap(w){let p=pos(w);b.down(p);b.up(p)}
assert.equal(g.q.tiles.length,4)
tap('Bɔngɔ');tap('te');tap('na')
b.act('go');assert.equal(g.line,'Bɔngɔ');assert.equal(g.s.message,'prefix')
b.act('hint');assert.equal(g.q.tiles[g.s.hint],'na')
tap('na');b.act('undo');assert.equal(g.line,'Bɔngɔ')
b.act('letters');assert.equal(g.q.tiles.length,7);assert.equal(g.line,'')
fill(g);g.check();assert.equal(g.line,'matondo');assert.equal(g.s.stars,1)
b.act('sentences');assert.equal(g.line,'Bɔngɔ')
b.down(pos('Bɔngɔ'));b.dragTo(pos('na'));b.tick(150)
assert.equal(g.line,'Bɔngɔ na')
b.dragTo(pos('ɛlɛli'));b.up(pos('ɛlɛli'));b.act('go')
assert(g.s.solved);assert.equal(g.s.stars,0)
b.act('go');assert(g.s.done);b.act('go');assert(!g.s.solved&&!g.s.done&&!g.line)
b.down(pos('Bɔngɔ'));b.dragTo(pos('te'));b.tick(181);b.dragTo(pos('na'));b.up(pos('na'))
assert.equal(g.line,'Bɔngɔ na')
b.down(pos('na'));b.dragTo(pos('Bɔngɔ'));b.tick(400);b.up(pos('Bɔngɔ'))
assert.equal(g.line,'Bɔngɔ')
b.down(pos('Bɔngɔ'));b.dragTo(pos('te'));b.up(null,true);b.tick(800)
assert.equal(g.line,'Bɔngɔ')
for(const h of [606,766,840,608]){
  b.resize(h)
  for(let i=0;i<b.pins.length;i++)assert.equal(b.pick(b.pins[i]),i)
}
const empty=new Game({sentences:[],words:[]});assert(empty.locked)
assert.equal(pool([{answer:'Nkombo na yo nani?',prompt:''}],false).length,0)
assert.equal(pool([{answer:'a b c d e f g',prompt:'Too long'}],false).length,0)
for(const still of [false,true]){
  const word=new Game({sentences:[],words:[{answer:'abcdefghi',prompt:'Projection stress test'}]},()=>{},random)
  const board=new Board(word,null,null,637,still)
  for(let i of [1,6,8,0,2,3,5,4,7])board.choose(i)
  for(let i=0;i<80;i++)board.tick(i*16)
  for(const [i,cord] of board.cords.entries()){
    const b=board.pins[word.s.order[i]],end=projected(cord.p[cord.n])
    assert(Math.abs(end.y-b.y)<1e-5 && Math.abs(end.x-b.x)<1e-5)
    for(const m of cord.p)assert(Number.isFinite(m.x+m.y+m.z)&&m.z>=0)
  }
}
console.log(count,'rounds,',exercises,'catalog checks. Unicode, duplicates, tips, retries, drag, undo, mode switch, reduced motion, empty decks and 3D endpoint checks passed.')
