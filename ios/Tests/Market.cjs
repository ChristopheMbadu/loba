// Run with node Tests/Market.cjs
const fs=require('node:fs'),assert=require('node:assert/strict'),vm=require('node:vm')
const html=fs.readFileSync(__dirname+'/../Loba/Resources/market.html','utf8')
const script=html.split('<script>')[1].split('</script>')[0]
const encode=v=>Buffer.from(JSON.stringify(v)).toString('base64')
const {numbers,colors}=require('../Loba/Resources/basics.json').languages.ln
function term(n){
 if(n===100)return numbers.hundred
 if(n<=9)return numbers.units[n]
 let tens=n<20?numbers.ten:numbers.tens+' '+numbers.units[Math.floor(n/10)]
 return tens+(n%10?' na '+numbers.units[n%10]:'')
}
for(const fr of [false,true]){
 let saved={},events=[]
 const app={addEventListener(){},querySelector(){return null}}
 function run(test,audio=true){
  const data=Array.from({length:100},(_,i)=>({audio,word:term(i+1)})).concat(colors.map(c=>({word:c.term,label:fr?c.fr:c.en,hex:c.hex,audio})))
  const ctx={assert,TextDecoder,atob,events,document:{documentElement:{},body:{},getElementById:()=>app},window:{scrollTo(){},WiresAudio:{postMessage(x){if(x.startsWith('market{'))saved=JSON.parse(x.slice(6));else events.push(x)}}}}
  vm.runInNewContext(script.replace('__SAVE__',encode(saved)).replace('__DATA__',encode(data)).replace('__FR__',fr).replace('__STILL__',true)+'\n'+test,ctx)
 }
 run(`
 assert(events.includes('ready'))
 for(let i=1;i<=100;i++){explore(i);assert(app.innerHTML.includes(word(i)));assert(events.at(-1)==='listen:'+i)}
 for(const max of [5,10,20,100]){
  saved.max=max
  for(let m=0;m<5;m++){
   start(m)
   assert.equal(new Set(round.map(x=>x.n)).size,5);assert.equal(events.at(-1),"prompt:"+round[0].n)
   for(step=0;step<5;step++){
    begin()
    const {n,color}=round[step]
    assert(n>=1&&n<=max)
    assert.equal(new Set(options).size,3)
    if(m===3){assert(options.includes(color));paint=color}
    else assert(options.includes(n))
    if(m===2)while(value+10<=n)adjust(10)
    if(m===1||m===4)value=n
    else while(value<n)adjust(1)
    check();check();assert(solved);assert.equal(score,step+1)
   }
   finish()
  }
 }
 assert.equal(saved.rounds,20)
 start(2);value=round[0].n===1?2:1;check();assert(!solved&&note)
 value=round[0].n;check();assert(solved&&score===0);assert(saved.review.includes(value))
 `)
 events=[]
 run(`
 assert.equal(saved.rounds,20)
 assert.equal(pool(4).length,0)
 start(1);assert.equal(round[0].n,saved.review[0])
 value=round[0].n;check();assert.equal(saved.review.length,0)
 explore(100);assert(!events.some(x=>x.startsWith('listen:')||x.startsWith('prompt:')))
 `,false)
 console.log(fr?'FR':'EN','market rounds, number explorer, repeat review and missing audio passed')
}
