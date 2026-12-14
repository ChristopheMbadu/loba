# Kapi Run · Kinshasa 2184

Open **Practice → Games → Kapi Run**. Native iPhone builds use Unity 6.7 with Metal. Android and iOS builds without UnityFramework use the offline Unity WebGL player. Both players share the same checkpoints and lesson events.

## Native iPhone build

1. Open this folder in Unity 6000.7.0f1 with iOS Build Support. Select **Congolingo → Export native iPhone**. Wait for the successful export to `Build/Metal`.
2. From this directory run `python3 Tools/link_ios.py`. It connects the generated UnityFramework target to Loba and copies the Data directory into the main app. Repeat after exporting. Keep the export local.
3. Open `../ios/Loba.xcodeproj`, select the Loba scheme and a physical iPhone, then run. Look for the 20-segment progress strip at camp and **Kapi native player ready** in the Xcode console. The device export disables the Unity splash. Run `python3 Tools/run_logo.py` after rendering portrait checks to refresh the shared title and iPhone loading artwork.
4. Check a gate, replay a word, switch away and back, then close with ×. Open the game again and verify the checkpoint and language. Test both interface languages and Reduce Motion.
5. Before a simulator build or sharing the project without the local export, run `python3 Tools/link_ios.py --remove`. This removes the device references and leaves the Unity WebGL player available.

## Play and rebuild

1. Open this folder with Unity 6000.7.0f1 and Web Build Support. Open Assets/Ituri.unity and press Play. The runtime creates the scene at startup. Use arrow keys or swipe left, right, up or down. Space jumps. Escape pauses during a run.
2. Run python3 sync.py when the bundled lessons change. It rebuilds only the starter decks from the iOS resources. On the phone the host provides unlocked words and sentences from the active course, numbers 1–10 when supported, audio flags and the local checkpoint.
3. The player is the upright splash-screen Kapi. Assets/Run/Mascot.cs animates the 25-joint rig and Assets/Resources/Mascot.shader shades it. Regenerate Assets/Resources/KapiRig.bytes with python3 Tools/mascot.py using NumPy and ../../deliverables/kapi-motion/Kapi-Performances.glb (or pass the GLB path as the first argument). The baked file includes the Mbote greeting. Use Unity’s Congolingo menu for portrait and motion checks. Tools/Preview, Okapi.cs and Tools/sculpt.py retain the old quadruped for comparison. Regenerate forest textures with python3 Tools/canopy.py.
4. In Unity choose Congolingo → Build Practice for both apps. Wait for the success message. Run python3 pack.py here. It writes Build/KapiRun.html, the kapi-run.html assets in both checkouts, and the matching practice_runner.png files. It expects ios-card-game and ios-heritage to sit next to each other. Recheck the loader when upgrading Unity. The player and artwork ship with the app.
5. Build Loba in Xcode and the Android app with Gradle from the respective native checkouts. Updating the exported HTML alone does not change an installed app.

## Congo expedition

The native build uses ten regions with twenty numbered missions each. Map opens a postcard selector. Arrows change the destination. The unlocked grid starts a mission selection. Explore opens any location for a five-gem search with no score or checkpoint changes. Hold Go or Reverse and tap the side controls to steer. Pass & play stores personal bests for two local players. Use the same mission, pace, branch and power for a fair comparison.

Gear offers a power per run and milestone scarves. Book shows local daily and weekly goals, learned words and souvenirs. Choose the shortcut or cache path at the fork, solve the practice prompt, then use the jump or duck prompt during the bonus stretch. Finishing still requires the correct gate translation. The optional native voice activity records three seconds for local playback and makes no pronunciation judgment.

The original cleared count maps directly to the first region. Replaying an earlier gate cannot erase forward progress. Fresh builds require the Unity iOS export above. Existing WebGL files remain at the earlier revision until separately rebuilt.

The Congolingo menu includes Check campaign in Play Mode for scripted UI captures, Render portrait checks for the Route postcards and Render ten routes for a silent 38-second HUD-free Unity camera preview. The editor checks use fixture decks. Always test the native microphone permission flow, interruptions, voice replay, screen bounds and frame pacing on hardware.

## Checks and progression

Run `python3 Tests/check_ios_campaign.py` after export. Pass a signed Loba.app path to verify the packaged Unity content and signature. Run Tests/check.sh on macOS. It uses Unity’s bundled .NET SDK. Set UNITY_SCRIPTS to override the default Resources/Scripting directory. The check runs all 200 gates with 20 seeds, both courses, both UI languages and both speeds, including restore, pause, wrong answers and repeat play. Run python3 Tests/host.py after packing and open Build/mobile-check.html for a saved French gate in a sandboxed frame. Confirm the page reports ready and shows zomi with a choice of 10.

Gameplay is in Assets/Run/Trail.cs. A missed obstacle stops Kapi. Sidestep boulders, jump logs and duck under branches to resume. The obstacle remains solid until the hindquarters clear it. Only the right meaning opens the next gate. A pending gate survives leaving the game. The ituri-v1 checkpoint belongs to one learner and course on this device. It is separate from synced lesson scores. Native recording playback uses the index of the corresponding item in the launch deck. Offline rendering does not guarantee that a Studio recording has been cached.

Before release, check an actual touchscreen for the model at rest, all four swipes, audio replay, leaving and restoring a gate, an incorrect answer followed by the right one, and the transition to the next mission. Test low-memory Android devices as well as iOS.

## Kinshasa 2184

The fictional floodplain uses the original forest bake (Dawn.bytes), the existing Kapi rig and the city meshes in Kin.bytes. The checked-in binary inputs are sufficient for Unity. Kin.cs places the skyline, spillways and wildlife. Delta.shader handles the wet structures and water. The portrait check supplies the cover, loading image and Build/kin-model.bin, a single pose for the two art review tools. Run the portrait check before packaging if you changed the scene.

To regenerate the city from this directory before the Unity build, run the following commands. The dependencies are build tools and ship separately from the mobile game.

```sh
npm install --prefix Build/loom --no-save three@0.187.0 esbuild@0.25.12
node Tools/City/generate.mjs
python3 Tests/districts.py
```

To change the original forest, run python3 Tools/bake_dawn.py with NumPy or run Tools/export_ituri.py in the saved Kapi-Ituri.blend. Rebuild the player and run pack.py on macOS after modifying the baked assets.

### Art review

Use a fresh portrait export for each comparison. In Blender open Kapi-Ituri.blend and run Tools/City/blender_city.py. It writes Kinshasa-2184.blend and Build/Kin-Cycles.png. Save any manual edits under a different name before regenerating.

For the independent Three.js orbit viewer, install the build tools above and NumPy, then run

```sh
python3 Tools/City/snapshot.py
Build/loom/node_modules/.bin/esbuild Tools/City/viewer.js --bundle --minify --alias:three=./Build/loom/node_modules/three/build/three.webgpu.js --outfile=Build/view.js
node --check Build/view.js
python3 Tools/City/standalone.py
python3 Tests/city.py
```

Kinshasa-2184.html requests WebGPU with WebGL 2 fallback. It displays a fixed pose with four camera presets. Tests/city.py checks geometry and texture parity with the snapshot. Confirm the reported backend and camera controls separately in a browser.

## Rain and movement

At full quality Kapi uses a second material on the animated skin. Puddle.shader projects a reflected pose onto wet paving and skips the timber bridge. At reduced quality the renderer drops that material. Sunrise.shader ages four hoof marks in trail space to create the impact rings. The hornbills lift away from the verge by distance, so they clear the runner at either speed. The plant sway and water use the game clock.

After changing district geometry, run Tests/districts.py using Python 3 to check the binary structure and clearance. Inspect the Unity portrait frames running, stride, Kin32 and Kin40 for the transition from wet tiles to timber. Verify the reflection on a phone with a stencil buffer and check frame pacing over a full mission.

## Running and focus checks
The runner uses distance-driven steps with a 0.46 m stance sweep. Mascot.Footfall drives the percussion and a short trail of prints. ForestLens uses the forest shader's alpha mask at full quality. It disables the focus pass when Atmos drops the quality tier. Inspect Build/footfall.png from Render portrait checks for eight 50 ms stride samples. Render motion check produces a silent 12 s editor preview with automatic input. This does not measure phone frame rate or verify the native host.
