const assert = require('node:assert/strict')
const vm = require('node:vm')
const fs = require('node:fs')
const html = fs.readFileSync(__dirname+'/../Loba/Resources/mandombe.html','utf8')
const js = html.split('<script>')[1].split('</script>')[0]
for(const fr of [true,false]){
 const elements = {}, events=[]
 const el = id => elements[id] ||= {
   appendChild(){},style:{}, classList:{toggle(){}},querySelectorAll(){return []},insertAdjacentHTML(){},
   setAttribute(){},setPointerCapture(){},getScreenCTM(){return {inverse(){}}},
   children:Array.from({length:6},()=>({classList:{toggle(){}}}))
 }
 const env={__MEDIA__:{},__QUIET__:false,__FR__:fr,__STILL__:false,window:{WiresAudio:{postMessage:e=>events.push(e)}},
   document:{createElement:()=>el('button'),body:el('body'),documentElement:{},getElementById:el,querySelector:el},
   cancelAnimationFrame(){},DOMPoint:class{constructor(x,y){this.x=x;this.y=y}matrixTransform(){return this}}}
 const {alphabet,parseName,glyph,start,samples}=vm.runInNewContext(js+'\n;home();({alphabet,parseName,glyph,start,samples})',env)
 assert.equal(events[0],'ready')
 assert.equal(alphabet.length,120)
 assert.equal(new Set(alphabet.map(k=>JSON.stringify(glyph(k)))).size,120)
 assert.equal(parseName('Kimia Minoko').join('/'),'ki/mi/a/·/mi/no/ko')
 assert.equal(parseName('Tshi-djé'),null)
 assert.equal(parseName('Tshi-dje').join('/'),'tshi/dje')
 for(const bad of ['Chris','<img>','Ka--pi','123',' ', 'Nzo'])assert.equal(parseName(bad),null)
 el('name').value='Chris';el('name').oninput()
 assert.ok(el('go').disabled)
 el('sounds').value='ki-ri-si';el('sounds').oninput()
 assert.ok(!el('go').disabled)
 const sheet=el('sheet')
 const pointer=([clientX,clientY])=>({clientX,clientY,pointerId:1})
 function draw(k){
   assert.ok(el('next').disabled)
   sheet.onpointerdown(pointer([40,40]))
   sheet.onpointermove(pointer([0,0]))
   assert.ok(el('next').disabled)
   for(const line of glyph(k)){
    const pts=samples(line)
    sheet.onpointerdown(pointer(pts[0]))
    sheet.onpointermove(pointer(pts.at(-1)))
    sheet.onpointerup(pointer(pts.at(-1)))
    assert.ok(el('next').disabled)
    sheet.onpointerdown(pointer(pts[0]))
    pts.forEach((p,i)=>{
     if(i===5){sheet.onpointercancel(pointer(p));sheet.onpointerdown(pointer(p))}
     sheet.onpointermove(pointer(p))
    })
   }
   assert.equal(el('next').disabled,false,k)
   el('next').onclick()
 }
 for(const k of alphabet){start([k]);draw(k)}
 el('name').value='Kapi Minoko';el('name').oninput();el('go').onclick()
 for(const k of ['ka','pi','mi','no','ko'])draw(k)
 assert.equal(el('signature').textContent,'Kapi Minoko')
 assert.equal(events.at(-1),'end')
 el('recall').onclick()
 for(const k of ['ka','pi','mi','no','ko'])draw(k)
 assert.equal(events.at(-1),'end')
 console.log(fr?'FR':'EN','120 signs and name flow passed')
}

// Exercise every Academy lesson and all packaged examples without a network.
const media={}
for(const [,key] of fs.readFileSync(__dirname+'/../Loba/Views/AcademyMedia.swift','utf8').matchAll(/"((?:book_|kc_)[a-z0-9_]+)"/g)){
 const path=key.startsWith('kc_')?'KapiCalls/'+key+'.wav':key+'.jpg'
 const file=fs.readFileSync(__dirname+'/../Loba/Resources/'+path)
 assert(file.length>1000)
 media[key]=file.toString('base64')
}
for(const fr of [false,true]){
 const nodes={},events=[]
 const ctx=new Proxy({},{get:()=>()=>{}})
 const el=id=>nodes[id]||=( {appendChild(){},style:{},classList:{toggle(){}},querySelectorAll(){return []},children:[],insertAdjacentHTML(){},setAttribute(){},
 getContext(){return ctx},toDataURL(){return 'data:image/png;base64,AA=='}})
 const env={__MEDIA__:media,__FR__:fr,__QUIET__:false,__STILL__:false,atob,__PROGRESS__:btoa('{"stars":[1],"signs":["ki"]}'),
 window:{WiresAudio:{postMessage:s=>events.push(s)}},document:{createElement:()=>el('swatch'),body:el('body'),documentElement:{},getElementById:el,querySelector:el},
 cancelAnimationFrame(){},assert}
 vm.createContext(env)
 vm.runInContext(js.replace('__PROGRESS__',env.__PROGRESS__),env)
 const run=s=>vm.runInContext(s,env)
 assert.equal(run('marks[0]'),1)
 assert.ok(run("learned.has('ki')"))
 const screenText=()=>run('main.innerHTML')
 assert.match(screenText(),/David Wabeladio Payi/)
 el('founder').onclick()
 assert.match(screenText(),/Mbanza-Ngungu/)
 el('readOn').onclick()
 el('reveal').onclick()
 assert.match(el('reveal').innerHTML,fr?/2 et 5/:/2 and 5/)
 el('exit').onclick()
 assert.match(screenText(),/1957/)
 el('readOn').onclick()
 el('readOn').onclick()
 assert.match(screenText(),/Kinshasa · 2011/)
 el('readOn').onclick()
 for(const answer of ['David Wabeladio Payi','Mbanza-Ngungu',fr?'Les joints entre les briques':'Lines between bricks']){
   const answers=[...screenText().matchAll(/id="history(\d)">([^<]+)</g)]
   assert.equal(answers.length,3)
   el('history'+answers.find(m=>m[2]!==answer)[1]).onclick()
   assert.equal(el('quizNext').hidden,true)
   el('history'+answers.find(m=>m[2]===answer)[1]).onclick()
   assert.equal(el('quizNext').hidden,false)
   el('quizNext').onclick()
 }
 assert.equal(run('lesson.join("-")'),'mbo-te')
 run('finish()')
 assert.equal(el('signature').textContent,'Mbote')
 el('more').onclick()
 assert.match(screenText(),/id="founder"/)
 assert.equal(run('marks[0]'),1)
 run('academy()')
 console.log(fr?'FR':'EN','founder story, brick reveal, back, quiz retries and Mbote passed')
 run(`for(const [s] of words.concat(sentences))assert(parseName(s),s)
 for(const book of stories)for(const [art,s] of book){assert(parseName(s),s);assert(media['book_'+art])}
 assert.equal(parseName('Mandombe').join('-'),'ma-ndo-mbe')
 assert.equal(parseName('Mbote!').join('-'),'mbo-te-!')
 assert.equal(parseName('Nalingi yo').join('-'),'na-li-ngi-·-yo')
 assert.equal(parseName('Nalingi yo!',false),null)
 assert.deepEqual(glyph('be')[0].at(-1),[0,0])
 assert.equal(glyph('ko')[0].at(-2)[1],-.35)
 assert.equal(glyph('wi')[0].at(-2)[1],.5)
 for(let i=0;i<2;i++)for(let p=0;p<4;p++)story(i,p)
 culture();$('flip').onclick();notebook();$('model').onclick()
 compose();$('theme').onclick();$('send').onclick()
 `)
 assert(events.includes('card:AA=='))
 for(let level=0;level<7;level++){
  run('begin('+level+')')
  const count=run('round.tasks.length')
  assert(count>=3)
  for(let i=0;i<count;i++){
   assert.equal(run('round.i'),i)
   const [mode,target]=run('round.tasks[round.i]')
   if(mode==='trace'){run('advanceRound()');continue}
   if(['decode','recognize'].includes(mode)){
    const wanted=mode==='decode'?target[fr?2:1]:run('sign(round.tasks[round.i][1])')
    const buttons=el('puzzle').innerHTML.split('class="choice"').slice(1)
    const j=buttons.findIndex(b=>b.includes(wanted))
    assert(j>=0)
    el('opt'+j).onclick()
   }else{
    const units=run("round.tasks[round.i][0]==='sentence'?round.tasks[round.i][1][0].split(' '):parseName(round.tasks[round.i][1][0])")
    assert(el('check').disabled)
    units.forEach((_,k)=>el('piece'+k).onclick())
    assert(!el('check').disabled)
    el('check').onclick()
   }
   assert.equal(el('feedback').className,'good')
   el('continue').onclick()
  }
  assert.equal(run('marks['+level+']'),3)
 }
 assert.equal(events.filter(s=>s.startsWith('academy{')).length,7)
 console.log(fr?'FR':'EN','seven lessons, media, stories, notebook and share events passed')
}
