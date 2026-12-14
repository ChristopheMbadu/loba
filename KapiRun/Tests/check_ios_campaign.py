"""Verify campaign data in a Unity iOS export or a signed Loba.app."""
import json
import pathlib
import struct
import subprocess
import sys

root = pathlib.Path(__file__).resolve().parents[1]
project = pathlib.Path(sys.argv[1]) if len(sys.argv)>1 else root/'Build/Metal'
data = project/'Data'
metadata = (data/'Managed/Metadata/global-metadata.dat').read_bytes()
for token in ('Pass & play','Explore','Market list','Nyiragongo','Kundelungu','Pick a mission','KapiTitle','RunDeck','RunEvent'):
    assert token.encode() in metadata, token
startup = json.loads((data/'RuntimeInitializeOnLoads.json').read_text())
assert any(c['className']=='KapiRun' and c['methodName']=='Launch' for c in startup['root'])
resources = (data/'resources.assets').read_bytes().lower()
for asset in (b'calderaheight', b'massifheight', b'ridgesurface', b'caldera', b'massif', b'highland', b'katanga', b'ituri/congo', b'ituri/kivu', b'kivulight', b'ituri/matadi', b'ituri/kundelungu', b'ituri/lofoimist', b'ituri/kongo', b'ituri/rainforest'):
    assert asset in resources, asset
for i in range(10):
    assert ('route'+str(i)).encode() in resources, i
if project.suffix=='.app':
    assert (project/'Frameworks/UnityFramework.framework/UnityFramework').is_file()
    assert (project/'KapiWelcome.png').is_file() and (project/'KapiTitle.png').is_file()
    with (project/'KapiWelcome.png').open('rb') as f:
        header = f.read(128)
    assert header.startswith(b'\x89PNG\r\n\x1a\n')
    # Xcode may prepend an Apple CgBI chunk to the PNG.
    offset = 8
    if header[12:16] == b'CgBI':
        offset += 12 + int.from_bytes(header[8:12], 'big')
    assert header[offset+4:offset+8] == b'IHDR'
    width, height = struct.unpack_from('>II', header, offset+8)
    assert width >= 1500 and height >= 3000, (width, height)
    print('Launch artwork verified', width, height)
    subprocess.run(['codesign','--verify','--deep','--strict',str(project)],check=True)
print('Verified campaign entry point, bridge, ten route cards and mission content in',project.name)
