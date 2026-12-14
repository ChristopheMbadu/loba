"""Create an opaque-origin, phone-size fixture for Safari. A restored gate should report ready."""
import json,base64
from pathlib import Path
root=Path(__file__).resolve().parents[1]
src=(root/"Build/KapiRun.html").read_text()
w=json.loads((root/"Assets/Resources/ln.json").read_text())
w["runnerProgress"]=json.dumps(dict(atGate=3,cleared=2,target="zomi",learned=['mbote','sango nini?']))
w["fr"]=True
w["quiet"]=True
w["still"]=True
w["words"]=[dict(prompt=c['fr'],answer=c['answer'],code='ln',audio=False,phrase=c.get('phrase',False)) for c in w["words"]]
cfg=base64.b64encode(json.dumps(w).encode()).decode()
d=src.replace('__DECK__',cfg).replace('<script>','<script>window.WiresAudio={postMessage:v=>parent.postMessage(v,"*")};',1).replace('console.error(e)','parent.postMessage(String(e)+String(e.stack),"*"); console.error(e)')
(root/'Build/mobile-check.html').write_text("""<!doctype html><title>Bridge test</title><h2>Loading</h2><iframe sandbox="allow-scripts" style="width:390px;height:780px;border:0"></iframe><script>window.addEventListener('message',e=>{if(typeof e.data=='string')document.querySelector('h2').textContent+=' '+e.data.slice(0,180)});document.querySelector('iframe').srcdoc=new TextDecoder().decode(Uint8Array.from(atob('"""+base64.b64encode(d.encode()).decode()+"""'),c=>c.charCodeAt(0)))</script>""")
