# Congolingo · Kapi Run
Read README.md. This source snapshot includes the Unity game, baked resources, build scripts and tests. The two native apps stay in the main workspace. For a first look open Assets/Ituri.unity in Unity 6000.7.0f1 and press Play. The environment is created at runtime.

## Visual work
- The player is the upright splash-screen Kapi. Assets/Run/Mascot.cs animates the 25-joint rig and Assets/Resources/Mascot.shader shades it. Regenerate Assets/Resources/KapiRig.bytes with python3 Tools/mascot.py using NumPy and ../../deliverables/kapi-motion/Kapi-Performances.glb (or pass the GLB path as the first argument). The baked file includes the Mbote greeting. Use Unity’s Congolingo menu for portrait and motion checks. Tools/Preview, Okapi.cs and Tools/sculpt.py retain the old quadruped for comparison.
- Assets/Run/Atmos.cs owns the sun (directional light with real-time shadows), the per-mission time of day (cool morning to golden afternoon) and an adaptive quality governor: soft 1024 shadows with 2x MSAA, then hard 512 shadows, then no real-time shadows if a run averages under about 38 fps.
- Assets/Resources/Ituri.cginc holds the shared lighting (sun flecks through the canopy, sky/ground fill, mist, filmic grade). Sway.cginc moves only off-trail foliage. Shafts.shader draws the additive sun beams.
- See Assets/Run/Forest.cs, Tools/canopy.py and Assets/Resources/Sunrise.shader for the environment. uv.z in Sunrise picks the surface: 0 painted, 1 trail, 2 frond, 3 leaf card, 4 planks, 5 litter, 6 cut disc, 7 bark, 8 broad leaf, 9 bank, 10 water, 11 rock, 12 sky, 13 ground cover. Only the okapi, obstacles and the gate cast shadows.
- Compare portrait views at rest and in motion. Keep the animal visible during jumps and lane changes and check that obstacles remain readable on phones.
- Tools/Preview renders the scene without Unity (see Tools/Preview/README.md) and Tools/Preview/check_hlsl.py syntax-checks the shaders. Neither replaces a device test.

## Preserve gameplay and native integration
Keep all ten language gates, retry behavior, and saved progress in Assets/Run/Trail.cs. Retain the touch and host interfaces in Assets/Run/KapiRun.cs, player.html and Assets/Plugins/WebGL/RunBridge.jslib. Run bash Tests/check.sh on macOS. The native export scripts pack.py and sync.py need the original workspace layout described in README.md. A standalone copy can play in Unity with the bundled decks.
