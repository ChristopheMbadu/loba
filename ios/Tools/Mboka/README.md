# Mboka na biso

The board is an illustrated menu. The game scores the bundled province polygons from drc-map.json. The board applies y = 12 + 0.76 × y to map coordinates for the angled view. Its river is illustrative. Keep the tap conversion and landmark positions in both MapGameView files in sync with the composition in MapArt.cjs. The puzzle uses the separate north-up relief without embedded province lines, so the game can hide hints.

## Rebuild from ios-card-game/ios

Use Node with @napi-rs/canvas and sharp, and Python 3 with NumPy. The two native projects share the same filenames and content. Export the GLB separately for editing. The apps load the rendered PNGs and animate the ferry, highlights and selection at runtime.

```sh
set -eu
work=$(mktemp -d)
android=../../ios-heritage/android/app/src/main/res
node Tools/Mboka/MapArt.cjs "$work"
node Tools/Mboka/Pirogue.cjs "$work"
node Tools/Mboka/Export.cjs "$work/Mboka.glb"
python3 Tools/Mboka/MapCues.py "$work"
cp "$work"/mboka_*.png Loba/Resources/
cp "$work"/mboka_*.png "$android/drawable-nodpi/"
cp "$work"/mboka*.wav Loba/Resources/Sounds/
cp "$work"/mboka*.wav "$android/raw/"
echo "$work/Mboka.glb"
```

In Blender, import glTF 2.0 in a new scene. Use Material Preview to see the vertex colours. The six named meshes come from Dioramas.cjs. Editing the exported scene does not automatically change the in-game art.

## Checks

Switch between English and French. Tap a model, tap a numbered marker and swipe the region panel. Check that all three select the same region, the sound setting mutes the cues, and the passport preserves stamps from previous builds. Open a missing stamp, place the requested province, then revisit the stamp from the passport. Repeating a discovery should keep the same count. Check hard mode, national challenge unlocks and the separate satellite atlas. On a small screen the discovery card should scroll to Continue.
