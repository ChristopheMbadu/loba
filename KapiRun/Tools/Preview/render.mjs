import {chromium} from 'playwright-core';
import http from 'http'; import fs from 'fs'; import path from 'path';
const [,,res,snapdir,outdir,...names]=process.argv;
const root=path.resolve('.');
const server=http.createServer((q,r)=>{
  let u=decodeURIComponent(q.url.split('?')[0]);
  let f=u.startsWith('/res/')?path.join(res,u.slice(5)):u.startsWith('/snap/')?path.join(snapdir,u.slice(6)):path.join(root,u);
  if(!fs.existsSync(f)){r.writeHead(404);r.end();return;}
  r.writeHead(200,{'Content-Type':f.endsWith('.js')?'text/javascript':f.endsWith('.html')?'text/html':'application/octet-stream'});
  fs.createReadStream(f).pipe(r);
}).listen(8765);
const browser=await chromium.launch({executablePath:process.env.CHROME||'/opt/pw-browsers/chromium-1243/chrome-linux64/chrome',args:['--use-angle=swiftshader','--enable-unsafe-swiftshader','--ignore-gpu-blocklist']});
const page=await browser.newPage({viewport:{width:500,height:960}});
const logs=[];page.on('console',m=>logs.push(m.text()));page.on('pageerror',e=>logs.push('ERR '+e.message));
const W=process.env.W||500,H=process.env.H||960;
await page.setViewportSize({width:+W,height:+H});
await page.goto(`http://localhost:8765/viewer.html?w=${W}&h=${H}`);
try{await page.waitForFunction('window.ready',null,{timeout:60000});}catch(e){console.log(logs.join('\n'));throw e;}
fs.mkdirSync(outdir,{recursive:true});
for(const n of names){
  const t=Date.now();
  const r=await page.evaluate(n=>window.show('/snap/'+n),n).catch(e=>({error:String(e)}));
  if(r.error){console.log(n,r.error);console.log(logs.slice(-15).join('\n'));continue;}
  await page.locator('#c').screenshot({path:path.join(outdir,n+'.png')});
  console.log(n,JSON.stringify(r),(Date.now()-t)+'ms');
}
const bad=logs.filter(l=>/ERR|error|Error/.test(l));if(bad.length)console.log(bad.slice(0,10).join('\n').slice(0,3000));
await browser.close();server.close();
