"""Compare the standalone viewer with the exact Unity portrait export."""
from pathlib import Path
import base64
import gzip
import re
import struct
import sys

root = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(root / 'Tools/City'))
from snapshot import groups

html = (root / 'Kinshasa-2184.html').read_text()
def embedded(name):
    blob = re.search(r'id="' + name + r'">([^<]+)</script>', html)
    assert blob, name
    return gzip.decompress(base64.b64decode(blob[1], validate=True))

assert embedded('canopy') == (root / 'Assets/Resources/Bough.bytes').read_bytes()
model = embedded('model')
offset = 0
layers = set()
count = 0
for kind, name, vertices, faces in groups():
    assert struct.unpack_from('<III', model, offset) == (kind, len(vertices), faces.size), name
    offset += 12
    for chunk in (vertices, faces):
        assert model[offset:offset+chunk.nbytes] == chunk.tobytes(), name
        offset += chunk.nbytes
    layers.add(kind)
    count += len(faces)
assert offset == len(model)
assert {3, 10, 20, 21, 22, 23, 40} <= layers, layers
print(f'Checked {count:,} triangles across {len(layers)} material groups and the canopy texture.')
