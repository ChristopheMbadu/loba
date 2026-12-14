"""Build offline starter decks for Editor play from Congolingo's own lessons."""
from pathlib import Path
import json
here = Path(__file__).resolve().parent
source = here.parent/'ios/Loba/Resources'
lessons = json.loads((source/'lessons.json').read_text())
for code in ('ln','sw'):
    u = next(i for i in lessons if i['language']==code and i['position']==1)
    words = [dict(answer=w.get('term',w.get('answer')),en=w['en'],fr=w['fr'],phrase='answer' in w) for w in u['words']+u['sentences']]
    if code=='ln':
        n = json.loads((source/'basics.json').read_text())['languages'][code]['numbers']
        words += [dict(answer=t,fr=str(i),en=str(i)) for i,t in enumerate(n['units']+[n['ten']]) if i]
    result = dict(code=code,words=words,language='Lingala' if code=='ln' else 'Kiswahili')
    (here/'Assets/Resources'/(code+'.json')).write_text(json.dumps(result,indent=2,ensure_ascii=False)+'\n')
