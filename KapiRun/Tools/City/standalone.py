from pathlib import Path
import base64,gzip
root=Path(__file__).resolve().parents[2]
b=root/'Build'
def enc(x):return base64.b64encode(x).decode()
html="""<!doctype html><html lang=en><meta charset=utf-8><meta name=viewport content="width=device-width, initial-scale=1"><title>Kinshasa 2184 • Kapi Run</title>
<style>*{box-sizing:border-box}body{margin:0;background:#101f2b;color:white;font:15px system-ui}canvas{display:block}header{position:absolute;inset:0 0 auto;padding:28px 6vw 70px;background:linear-gradient(#031426ca,transparent);pointer-events:none}small{color:#6df7ee;letter-spacing:3px;font-weight:700}h1{margin:3px 0;font-size:clamp(28px,4vw,54px);letter-spacing:-1.5px}
nav{position:absolute;bottom:5%;width:100%;display:flex;justify-content:center;gap:4px;flex-wrap:wrap}button{background:#07172cdf;color:#fff;border:1px solid #ffffff55;border-radius:24px;padding:0 15px;min-height:46px;font:600 14px system-ui;cursor:pointer}button[aria-pressed=true]{color:#092827;background:#64f4d6}</style>
<header><small>KAPI RUN   /   3D STUDY</small><h1>Kinshasa 2184</h1><span id=status>Preparing the scene…</span></header>
<nav><button>Trail</button><button>Kapi</button><button>River</button><button>Skyline</button></nav>"""
for k,data in [('model',(b/'city.gz').read_bytes()),('canopy',gzip.compress((root/'Assets/Resources/Bough.bytes').read_bytes()))]:
 html+='<script type="application/octet-stream" id="'+k+'">'+enc(data)+'</script>'
html+='<!--'+(b/'loom/node_modules/three/LICENSE').read_text()+'--><script>'+ (b/'view.js').read_text().replace('</script','<\\/script')+'</script></html>'
(root/'Kinshasa-2184.html').write_text(html)
