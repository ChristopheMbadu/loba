"""Bundle the Editor's Web output with its local shell. No remote content or server needed."""
from pathlib import Path
import base64,gzip,shutil,subprocess
here=Path(__file__).resolve().parent
out=here/'Build/Ituri/Build'
# Prevent a new cover from masking an outdated game export.
for suffix,changes in [('data',['Resources/Dawn.bytes','Resources/Kin.bytes','Resources/Delta.shader','Resources/Sunrise.shader','Resources/Sway.cginc','Resources/Puddle.shader','Resources/Mascot.shader']),('wasm',['Run/Forest.cs','Run/Atmos.cs','Run/Kin.cs','Run/KapiRun.cs','Run/Mascot.cs','Run/Droplets.cs'])]:
    product=out/('Ituri.'+suffix)
    if any((here/'Assets'/item).stat().st_mtime>product.stat().st_mtime for item in changes):
        raise SystemExit("Rebuild Practice in Unity before packaging the Ituri course.")
page=(here/'player.html').read_text()
# Both images come from the current game camera.
cover=here/'Build/practice_runner.png'
loading=here/'Build/kin-city.jpg'
subprocess.run(['sips','-s','format','jpeg','-s','formatOptions','92',here/'Build/standing.png','--out',loading],check=True)
page=page.replace('__DAWN__',base64.b64encode(loading.read_bytes()).decode())
for token,suffix in [('LOADER','loader.js'),('FILES','data'),('FRAMEWORK','framework.js'),('WASM','wasm')]:
    data=(out/('Ituri.'+suffix)).read_bytes()
    if token=='LOADER':
        # The HTML already contains the local framework. Resolve it directly so
        # WKWebView reports same-origin stack traces and needs no script fetch.
        start=data.index(b'new Promise(function(a,e){var i=document.createElement("script");i.src=g.frameworkUrl')
        end=data.index(b'.then(function(e){g.webAssemblyTimeStart=',start)
        data=data[:start]+b"Promise.resolve(unityFramework)"+data[end:]
    if token in ('LOADER','FRAMEWORK'):
        value=data.decode().replace('</script','<\\/script')
    else:
        value=base64.b64encode(gzip.compress(data,compresslevel=6,mtime=0)).decode()
    page=page.replace('__'+token+'__',value)
assert page.count('__DECK__')==1
ios=here.parent/'ios/Loba/Resources'
android=here.parents[1]/'ios-heritage/android/app/src/main'
for directory in [ios,android/'assets']:
    (directory/'kapi-run.html').write_text(page)
for directory in [ios,android/'res/drawable-nodpi']:
    shutil.copyfile(cover,directory/'practice_runner.png')
(here/'Build/KapiRun.html').write_text(page)
print('Offline game',len(page),'characters')
