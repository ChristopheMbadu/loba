// Use the renderer's model transforms before its first graphics call.
const fs=require('node:fs')
const src=fs.readFileSync(__dirname+'/render.js','utf8')
const pose=new Function('canvas',src.slice(src.indexOf(' const {sin'),src.indexOf(' function shader'))+src.slice(src.indexOf(' const bend='),src.indexOf('  function bind(o,pass)'))+' return groups\n}\nreturn draw')({width:720,height:1408})
const rows=Array.from({length:101},(_,i)=>pose({time:i/24,travel:i/24,heading:0,distance:0,gate:8,home:true,x:0}))
process.stdout.write(JSON.stringify(rows))
