from pathlib import Path
import base64,json,sys
root=Path(__file__).resolve().parent
ios=root.parents[1]
android=ios.parents[1]/'ios-heritage/android/app/src/main'
r=ios/'Loba/Resources'
def get(f):return (root/f).read_text()
page=get('shell.html').replace('</head>', '<!--'+get('Tree-licenses.txt')+'--></head>').replace('__MESH__',get('canopy.json')).replace('// GAME','\n'.join(get(f+'.js') for f in ('voyage','riverbank','current','render','atmosphere','play')))
page=page.replace('// EXPEDITION',get('expedition.js')).replace('// LEVELS',get('levels.js'))
for d in (r,android/'assets'):(d/'congo-river.html').write_text(page)
if len(sys.argv)>1:
 d=Path(sys.argv[1])
 b=lambda data:base64.b64encode(data).decode()
 words=[dict(code=u['language'],answer=w.get('term') or w['answer'],prompt=w.get('en') or w['fr'],phrase='term' not in w) for u in json.loads((r/'lessons.json').read_text()) if u['language'] in ('ln','sw') for w in u['words']+u.get('sentences',[])]
 data=dict(demo=True,code='ln',language='Lingala',fr=False,still=False,words=words)
 preview=page.replace('__FONT__',b((ios/'Shared/Fonts/Fredoka.ttf').read_bytes())).replace('__DECK__',b(json.dumps(data).encode()))
 d.mkdir(parents=True,exist_ok=True)
 sounds={k:'data:audio/wav;base64,'+b((r/'Sounds'/(n+'.wav')).read_bytes()) for k,n in dict(paddle='river_paddle',win='wire_win',miss='wire_miss',next='pop',end='wire_end').items()}
 preview=preview.replace('function send(code){',get('demo.js').replace('__SOUNDS__',json.dumps(sounds))+'\nfunction send(code){if(deck.demo)return standalone(code);')
 (d/'Congo-River-Levels.html').write_text(preview)
