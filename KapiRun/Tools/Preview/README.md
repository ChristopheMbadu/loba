> The player is the upright splash-screen Kapi. Assets/Run/Mascot.cs animates the 25-joint rig and Assets/Resources/Mascot.shader shades it. Regenerate Assets/Resources/KapiRig.bytes with python3 Tools/mascot.py using NumPy and ../../deliverables/kapi-motion/Kapi-Performances.glb (or pass the GLB path as the first argument). The baked file includes the Mbote greeting. Use Unity’s Congolingo menu for portrait and motion checks. Tools/Preview, Okapi.cs and Tools/sculpt.py retain the old quadruped for comparison.

# Preview without Unity

Runs the real `Assets/Run` scene code (Okapi, Forest, Atmos, Sculpt, Trail) on small stand-ins for the
UnityEngine types in `UnityStub.cs`, then renders the snapshots in headless Chromium with the project's own
shaders, translated from HLSL to GLSL by `hlsl2glsl.py`. Skinning is done on the CPU with the same two bone
weights the phones use. Shadows use one 2048 map over the shadow distance.

    cd Tools/Preview
    npm i three@0.170 playwright-core
    CHROME=/path/to/chrome ./preview.sh checks     # standing, running, stride, jump, duck, river
    ./preview.sh anatomy                           # profile, three-quarter, head and rear views
    ./preview.sh gait                              # 16 side-view frames of the gallop
    ./preview.sh missions                          # time of day in missions 5 and 10
    python3 check_hlsl.py ../../Assets/Resources/*.shader   # needs glslangValidator

Images land in `out/<mode>`. This is an approximation for fast iteration: the Unity renderer, WebGL build
and a real touchscreen remain the reference before release.
