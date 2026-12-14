# Congo River Adventure

Open Practice → Games → Congo River. Each side represents a translation. The native Word Wires host provides the learner’s unlocked words and lesson audio. First-try answers score one point. The review includes missed prompts. Levels have five to nine crossings. No hearts or XP change.

## Current 3D scene, iOS build 18 and Android

The real-time renderer uses canopy.json. It includes Kapi from the original Kapi-Performances.glb exported from Blender. The game adds a seated pose, articulated hands on a paddle, a flowing scarf and a painted pirogue. The character and world use the same camera and lights. render.js draws the sun shadow map, a mirrored riverbank texture and the final view. play.js drives the crossing, motion preferences, sound and UI.

Run the following from this directory with the ios-card-game and ios-heritage checkouts side by side.

- Run python3 sculpt.py with NumPy and the original Blender GLB in deliverables/kapi-motion. Set KAPI_MOTION to that directory for a different workspace. The packed file is already available for a regular build.
- Run node tests.cjs for the deck, scoring and retries.
- Run python3 pack.py to generate both app resources. Add a directory argument for a standalone Lingala and Swahili demo with sound effects. Teacher audio requires the native host.
- Run python3 export_scene.py Kapi-River.glb to export the current posed models and paddle motion with Node and NumPy. In Blender import glTF 2.0. Press Play to inspect the stroke. The static river plane represents the water surface. Reflections, the sky, the fluttering flag, motion through the landscape and splashes are rendered by the game.
- The Practice shortcut uses a transparent portrait pass at 960 × 528. Both apps bundle practice_river.png.
- The older Congo-River.blend, river.py, river-mesh.json and icon.cjs represent the first prototype. Keep them for reference. They do not regenerate the current character or tile.

Test on physical devices for sustained frame rate, app backgrounding, audio and reduced motion before release.

## Build 19

current.js integrates the assisted steering route at 120 Hz per choice. Hull probes test circular bounds around the central islet, rocks, stilts and marker poles. The paddle uses a timed clearance pose. Animals dive as the camera approaches. This is an approximation, with no fluid solver or free-steering rigid body simulation.

Run node current.test.cjs and node paddle.test.cjs alongside the vocabulary tests. The tests check the route and the rendered oar transforms separately. Run pack.py after editing the scripts. The earlier Kapi-River GLB is a reference for the stand-alone paddle action, not a recording of the game.

## Build 20

Three.js and EZ-Tree generate two branching canopies at build time. To regenerate grove.json, run npm ci --ignore-scripts and node grove.mjs here. Run python3 sculpt.py and python3 pack.py afterwards. The generator uses geometry only. The renderer supplies wind, color and shading. The game bundles the packed geometry and MIT notices and does not fetch external models. Waterfall geometry is in sculpt.py, with flow and foam animated in render.js.

Run node tests.cjs, node current.test.cjs and node paddle.test.cjs. Check low-end device performance before shipping.

## River 22 • Wildlife

Run python3 sculpt.py, then python3 pack.py. The generator executes fauna.py and wildlife.py with the shared mesh helpers. Before build 23 the guenon perched at crossing four and Congo tetras appeared at crossings five and nine. Collecting a sighting pauses steering during the close-up and unlocks the journal replay on that device. Both replays are available immediately in the standalone preview and leave progress intact. With reduced motion the journal shows a still pose until Back is tapped.

Run node expedition.test.cjs and node wildlife.test.cjs in addition to the existing tests. Material values 17–24 in render.js control deformation and lighting. Keep mesh names distinct from the paddling rig. The unused homogeneous component of the first transform column stores each fish's phase, and only the xyz components are projected. The offline preview and both mobile resources share the same WebGL renderer.

## River 23 • Six levels and Swahili

The language button switches the river session without changing the course selected in Learn. The native host sends unlocked words and sentences with their language and original recording index. riverbank.js adds offline river vocabulary for Lingala and Swahili. These extra entries have no voice of their own. When the lesson contains the same word, its recording takes precedence.

levels.js defines the first-attempt goals, exercise mix and length. Completing a level unlocks the next one in that language. Replays preserve personal bests. Regular play and Quick play remember up to 64 prompts per language on the device. The daily run uses a seed based on the local date and language for repeatability with the same lesson bank. Sightings, paint and medals remain shared across languages. Motion reduction still works.

Run node tests.cjs, node expedition.test.cjs, node current.test.cjs, node paddle.test.cjs and node wildlife.test.cjs. Run python3 pack.py with an output directory to update both mobile resources and produce Congo-River-Levels.html. The standalone preview uses the bundled curriculum with English instructions. The native apps use the learner's UI language and unlocked material.
