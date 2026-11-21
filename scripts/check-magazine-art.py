"""Fail if a bundled magazine page lacks its own valid illustration."""
import json
from pathlib import Path
import struct

root = Path(__file__).resolve().parents[1]
resources = root / 'ios/Loba/Resources'
features = json.loads((resources / 'congo-magazine.json').read_text())
legacy = json.loads((resources / 'drc-map.json').read_text())
art = json.loads((resources / 'magazine-art.json').read_text())
replaced = {story['match'] for story in features if story.get('match')}
ids = [story['id'] for story in features]
for section in ('history', 'culture', 'figures'):
    ids += [card['title']['fr'] for card in legacy[section] if card['title']['en'] not in replaced]
assert set(ids) == set(art), 'Missing or orphaned illustration assignment'
seen = set()
for key in ids:
    entry = art[key]
    identity = entry['sheet'], entry['tile']
    assert identity not in seen, f'Illustration reused: {key}'
    seen.add(identity)
    assert 0 <= entry['tile'] < entry['columns'] * entry['rows']
    path = root / f"ios/Loba/Assets.xcassets/{entry['sheet']}.imageset/art.png"
    data = path.read_bytes()
    assert data[:8] == b'\x89PNG\r\n\x1a\n'
    width, height = struct.unpack('>II', data[16:24])
    assert width % entry['columns'] == 0 and height % entry['rows'] == 0
    assert width // entry['columns'] >= 512 and height // entry['rows'] >= 341
android = root.parent / 'ios-heritage/android/app/src/main/assets'
if android.exists():
    assert json.loads((android / 'magazine-art.json').read_text()) == art
    for sheet in {entry['sheet'] for entry in art.values()}:
        assert (android / f'{sheet}.png').read_bytes() == (root / f'ios/Loba/Assets.xcassets/{sheet}.imageset/art.png').read_bytes()
print(f'PASS: {len(ids)} pages, {len(seen)} distinct illustrations; valid image regions and platform parity.')
