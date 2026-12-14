import re,sys,subprocess,pathlib,tempfile
ok=True
for f in sys.argv[1:]:
    t=pathlib.Path(f).read_text()
    for k,b in enumerate(re.findall(r'CGPROGRAM(.*?)ENDCG',t,re.S)):
        vert=re.search(r'#pragma vertex (\w+)',b).group(1);frag=re.search(r'#pragma fragment (\w+)',b).group(1)
        src='\n'.join(l for l in b.split('\n') if not l.strip().startswith('#pragma'))
        p=pathlib.Path(tempfile.mkdtemp())/'s.hlsl';p.write_text(src)
        for stage,entry in (('vert',vert),('frag',frag)):
            r=subprocess.run(['glslangValidator','-D','-V','-S',stage,'-e',entry,'-I'+str(pathlib.Path(f).parent),'-I'+str(pathlib.Path(__file__).parent/'hlsl-stubs'),'-o','/dev/null',str(p)],capture_output=True,text=True)
            bad=r.returncode!=0
            ok&=not bad
            print(f"{pathlib.Path(f).name} pass{k} {stage}: {'FAIL' if bad else 'ok'}")
            if bad: print(r.stdout[-2500:])
sys.exit(0 if ok else 1)
