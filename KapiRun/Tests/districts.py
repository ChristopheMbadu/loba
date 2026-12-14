"""Inspect the generated district meshes, independent of Unity or a snapshot."""
from pathlib import Path
from struct import unpack, iter_unpack

data = (Path(__file__).resolve().parents[1] / "Assets/Resources/Kin.bytes").read_bytes()
layers, = unpack("<I", data[:4])
cursor = 4
names = set()
for _ in range(layers):
    tag, size, indices = unpack("<20sII", data[cursor:cursor+28])
    name = tag.rstrip(b'\0').decode()
    assert name not in names and 0 < size <= 65536 and indices % 3 == 0, name
    names.add(name)
    cursor += 28
    end = cursor + size * 13
    verts = list(iter_unpack("<hhhbbbBBBB", data[cursor:end]))
    assert len(verts) == size
    cursor = end + 2 * indices
    faces = unpack(f"<{indices}H", data[end:cursor])
    assert max(faces) < size, name
    modes = {v[-1] for v in verts}
    assert modes <= set(range(7)), name
    if name.startswith("District"):
        assert 6 in modes and 2 in modes
        # Check full triangles, including their edges across the centreline.
        for a,b,c in zip(*[iter(faces)]*3):
            tri = [verts[a], verts[b], verts[c]]
            if min(v[1] for v in tri) > 4 * 200:
                continue
            left, right = min(v[0] for v in tri), max(v[0] for v in tri)
            assert left >= 2.65*200 or right <= -2.65*200, (name, tri)
assert cursor == len(data)
assert {f'District{i}' for i in range(5)} <= names
print(f'{len(names)} meshes checked. All five districts clear the play lanes.')
