"""Generate a local browser smoke test for the first touch, pause and resume."""
import base64
import json
from pathlib import Path
root = Path(__file__).resolve().parents[1]
deck = json.loads((root/'Assets/Resources/sw.json').read_text())
for card in deck['words']:
    card['prompt'] = card['en']
cfg = base64.b64encode(json.dumps(deck).encode()).decode()
page=(root/'Build/KapiRun.html').read_text().replace('__DECK__',cfg)
fixture="""
<style>
html,body{height:100%;margin:0}
canvas{width:390px;height:780px}
pre{position:fixed;left:405px;top:10px;font:17px system-ui;white-space:pre-wrap;max-width:54vw}
</style>
<pre id="trace">Swahili · touch check</pre>
<script>
const trace=message=>document.getElementById('trace').textContent+='\\n'+message
window.addEventListener('error',event=>trace(event.message+' '+event.lineno+':'+event.colno+' '+event.error?.stack))
window.addEventListener('unhandledrejection',event=>trace('rejection '+event.reason))
const touch=(type,x,y)=>{
 const canvas=document.querySelector('canvas')
 const e=new Event(type,{bubbles:true,cancelable:true})
 const point={identifier:0,screenX:x,screenY:y,clientX:x,clientY:y,pageX:x,pageY:y}
 e.changedTouches=[point]
 e.touches=e.targetTouches=type=='touchend'?[]:[point]
 canvas.dispatchEvent(e)
}
function tap(x,y){touch('touchstart',x,y);setTimeout(()=>touch('touchend',x,y),120)}
window.WiresAudio={postMessage:e=>{
 trace(e)
 if(e==='ready')setTimeout(()=>{trace('Tap Run mission 1');tap(190,727)},850)
}}
</script>
"""
page=page.replace('<script>',fixture+'<script>',1)
(root/'Build/touch-check.html').write_text(page)
