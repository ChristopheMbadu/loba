// Preserve original indices through filtering, including when courses share one audio bridge.
const normalizeTerm=s=>s.normalize('NFC').toLowerCase().replace(/[.!?… ,’'“”"–-]/g,'').trim()
function riverHash(s){
 let h=2166136261
 for(const ch of s)h=Math.imul(h^ch.codePointAt(0),16777619)
 return h>>>0
}
function shuffle(x,rand){
 for(let i=x.length-1;i>0;i--){const j=Math.floor(rand()*(i+1));[x[i],x[j]]=[x[j],x[i]]}
 return x
}
function riverWords(source){
 const words=[],a=new Set,b=new Set
 source.forEach((w,id)=>{
  const k=normalizeTerm(w.answer),v=normalizeTerm(w.prompt)
  if(!k||!v||w.prompt.length>58||w.answer.length>58||a.has(k)||b.has(v))return
  a.add(k);b.add(v)
  words.push({id,...w,key:riverHash(k),tokens:w.answer.trim().split(/\s+/)})
 })
 return words
}
function voyage(deck,rand=Math.random,plan={}){
 const words=riverWords(deck.words),recent=plan.recent||[]
 const modes=plan.modes||Array(9).fill('read')
 const history=new Map(recent.map((k,i)=>[k,i+1]))
 // Shuffle unseen and older items independently. Keep only the last 15
 // in recency order so exhausting a small bank doesn't restart the same loop.
 const rank=word=>{
  const pos=history.get(word.key)
  return !pos?0:pos<=recent.length-15?1:pos+1
 }
 const fresh=xs=>shuffle(xs,rand).sort((a,b)=>rank(a)-rank(b))
 const queue=[],questions=[],sides=[]
 if(words.length>=2){
  let bag=[]
  for(let i=0;i<modes.length;i++){
   if(!bag.length){
    bag=fresh([...words])
    if(bag[0]===queue[queue.length-1])bag.push(bag.shift())
   }
   const wantsPhrase=['phrase','gap'].includes(modes[i])
   // Keep specialist phrases for the later challenges when the learner has enough words.
   let idx=bag.findIndex(w=>(wantsPhrase?w.tokens.length>1&&w.phrase:!w.phrase)&&w!==queue[queue.length-1])
   if(wantsPhrase&&idx<0)idx=bag.findIndex(w=>w.tokens.length>1&&w!==queue[queue.length-1])
   queue.push(bag.splice(Math.max(0,idx),1)[0])
  }
  // Avoid a long series of correct answers on the same bank.
  const sign=rand()<.5?-1:1
  const remaining=[Math.floor(queue.length/2),Math.floor(queue.length/2)]
  if(queue.length%2)remaining[(sign+1)/2]++
  for(let i=0;i<queue.length;i++){
   let k=rand()*(queue.length-i)<remaining[0]?0:1
   // Leave enough separators for the remaining answers on the opposite bank.
   if((i>=2&&sides[i-1]===sides[i-2]&&sides[i-1]===2*k-1)||remaining[1-k]>2*remaining[k])k=1-k
   remaining[k]--;sides.push(2*k-1)
  }
 }
 const used=new Set()
 const form=v=>v.endsWith('?')?'question':/^(to |ku|ko)/i.test(v)?'verb':v.includes(' ')?'phrase':'term'
 // Keep the two steering instructions on their own banks, even in a gap
 // exercise. Swap whole tasks so the exercise mix and side balance survive.
 const tasks=queue.map((w,i)=>({w,mode:modes[i]}))
 for(let i=0;i<tasks.length;i++){
  const direction=tasks[i].w.direction
  if(!direction||direction===sides[i])continue
  const j=tasks.findIndex((item,k)=>sides[k]===direction&&item.w.direction!==direction)
  if(j>=0)[tasks[i],tasks[j]]=[tasks[j],tasks[i]]
 }
 tasks.forEach(({w,mode},i)=>{
  const side=sides[i]
  const candidates=shuffle(words.filter(o=>o!==w&&(!o.direction||o.direction===-side)),rand)
  // Similar length and grammatical form keep the wrong answer plausible.
  const cost=o=>Number(used.has(o))*24+Number(queue.includes(o))*12+
   Number(!!w.phrase!==!!o.phrase)*5+Number(form(o.prompt)!==form(w.prompt))*3+
   Math.min(4,Math.abs(w.tokens.length-o.tokens.length))
  const other=candidates.reduce((x,y)=>cost(y)<cost(x)?y:x)
  used.add(other)
  let display=w.answer,good=w.prompt,bad=other.prompt,kind=mode
  if(mode==='reverse'){display=w.prompt;good=w.answer;bad=other.answer}
  if(mode==='gap'){
   const clean=token=>token.replace(/[.,!?…]+$/,'')
   const parts=w.tokens.slice(),slots=parts.map((v,i)=>i).filter(j=>clean(parts[j]).length>1)
   if(slots.length&&parts.length>1){
    const j=slots[Math.floor(rand()*slots.length)]
    good=clean(parts[j]);parts[j]='_____'
    display=parts.join(' ')
    const options=candidates.flatMap(o=>o.tokens.map(clean)).filter(t=>t.length>1&&normalizeTerm(t)!==normalizeTerm(good))
    if(options.length){
     const plausible=options.filter(t=>!w.tokens.includes(t)&&Math.abs(t.length-good.length)<=2)
     bad=(plausible[0]||options[0]).toLowerCase()
     if(good[0]!==good[0].toLowerCase())bad=bad[0].toUpperCase()+bad.slice(1)
    }else kind='read'
   }else kind='read'
   if(kind==='read'){display=w.answer;good=w.prompt;bad=other.prompt}
  }
  questions.push({w,side,choices:side<0?[good,bad]:[bad,good],index:i,kind,display})
 })
 return {questions,score:0,missed:[],index:0,streak:0,locked:false,
  get q(){return questions[this.index]},
  pick(side){
   if(!this.q||this.locked||Math.abs(side)!==1)return
   this.locked=true
   if(this.q.side===side){this.score++;this.streak++;return true}
   this.missed.push(this.q.w);this.streak=0;return false
  },
  next(){if(this.locked&&this.q){this.index++;this.locked=false}}
 }
}
