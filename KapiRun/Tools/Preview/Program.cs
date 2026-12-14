// Builds the real Ituri scene with the stand-in engine and writes snapshots for the WebGL preview.
using System;
using System.Collections.Generic;
using System.IO;
using System.Linq;
using System.Text;
using UnityEngine;
using Congolingo.Ituri;

static class Exporter
{
    static readonly Dictionary<Mesh, int> ids = new Dictionary<Mesh, int>();
    static BinaryWriter bin;
    static long Offset => bin.BaseStream.Position;

    static string F(float f) => f.ToString("R", System.Globalization.CultureInfo.InvariantCulture);
    static string Arr(IEnumerable<float> a) => "[" + string.Join(",", a.Select(F)) + "]";

    static string MeshEntry(Mesh m, Vector3[] verts, Vector3[] norms, Vector3[] tans = null)
    {
        var sb = new StringBuilder();
        long vo = Offset; foreach (var v in verts) { bin.Write(v.x); bin.Write(v.y); bin.Write(v.z); }
        long no = Offset; foreach (var n in norms) { bin.Write(n.x); bin.Write(n.y); bin.Write(n.z); }
        long co = Offset;
        if (m.colors32.Length == verts.Length) foreach (var c in m.colors32) { bin.Write(c.r); bin.Write(c.g); bin.Write(c.b); bin.Write(c.a); }
        else for (int i = 0; i < verts.Length; i++) { bin.Write((byte)255); bin.Write((byte)255); bin.Write((byte)255); bin.Write((byte)255); }
        long uo = Offset;
        var uv = m.uv3.Length == verts.Length ? m.uv3 : new Vector3[verts.Length];
        foreach (var v in uv) { bin.Write(v.x); bin.Write(v.y); bin.Write(v.z); }
        long u2o = -1;
        if (m.uv2.Count == verts.Length) { u2o = Offset; foreach (var v in m.uv2) { bin.Write(v.x); bin.Write(v.y); bin.Write(v.z); bin.Write(v.w); } }
        long to = -1;
        if (tans == null && m.tangents.Length == verts.Length) tans = m.tangents.Select(t => new Vector3(t.x, t.y, t.z)).ToArray();
        if (tans != null) { to = Offset; foreach (var t in tans) { bin.Write(t.x); bin.Write(t.y); bin.Write(t.z); bin.Write(1f); } }
        long io = Offset; foreach (var i in m.tri) bin.Write(i);
        return $"{{\"count\":{verts.Length},\"tris\":{m.tri.Length},\"v\":{vo},\"n\":{no},\"c\":{co},\"uv\":{uo},\"uv2\":{u2o},\"t\":{to},\"i\":{io}}}";
    }

    static string Mat(Matrix4x4 m) => Arr(m.m);

    public static void Snapshot(string path, Camera cam, bool okapiOnly = false)
    {
        ids.Clear();
        using (bin = new BinaryWriter(File.Create(path + ".bin")))
        {
            var meshes = new List<string>();
            var objs = new List<string>();
            foreach (var g in GameObject.All.ToList())
            {
                if (!g.activeInHierarchy) continue;
                var mr = g.GetComponent<MeshRenderer>(); var mf = g.GetComponent<MeshFilter>();
                var sk = g.GetComponent<SkinnedMeshRenderer>();
                bool okapi = IsUnder(g.transform, "Okapia johnstoni");
                if (okapiOnly && !okapi) continue;
                if (mr != null && mf != null && mf.sharedMesh != null && mr.enabled)
                {
                    if (!ids.TryGetValue(mf.sharedMesh, out int id))
                    {
                        id = meshes.Count; ids[mf.sharedMesh] = id;
                        meshes.Add(MeshEntry(mf.sharedMesh, mf.sharedMesh.vertices, mf.sharedMesh.normals));
                    }
                    objs.Add($"{{\"name\":\"{g.name}\",\"mesh\":{id},\"shader\":\"{mr.sharedMaterial?.shader?.name}\",\"m\":{Mat(g.transform.localToWorldMatrix)},\"cast\":{(mr.shadowCastingMode != UnityEngine.Rendering.ShadowCastingMode.Off ? "true" : "false")},\"recv\":{(mr.receiveShadows ? "true" : "false")}}}");
                }
                if (sk != null && sk.enabled)
                {
                    var m = sk.sharedMesh;
                    var mats = sk.bones.Select((b, i) => b.localToWorldMatrix * m.bindposes[i]).ToArray();
                    var root = sk.transform.localToWorldMatrix;
                    var v = new Vector3[m.vertices.Length]; var n = new Vector3[v.Length]; var tg = m.tangents.Length == v.Length ? new Vector3[v.Length] : null;
                    for (int i = 0; i < v.Length; i++)
                    {
                        var w = m.boneWeights[i];
                        var a = mats[w.boneIndex0]; var b = mats[w.boneIndex1];
                        v[i] = a.MultiplyPoint3x4(m.vertices[i]) * w.weight0 + b.MultiplyPoint3x4(m.vertices[i]) * w.weight1;
                        n[i] = (a.MultiplyVector(m.normals[i]) * w.weight0 + b.MultiplyVector(m.normals[i]) * w.weight1).normalized;
                        if (tg != null) { var t0 = new Vector3(m.tangents[i].x, m.tangents[i].y, m.tangents[i].z); tg[i] = (a.MultiplyVector(t0) * w.weight0 + b.MultiplyVector(t0) * w.weight1).normalized; }
                    }
                    int id = meshes.Count; meshes.Add(MeshEntry(m, v, n, tg));
                    objs.Add($"{{\"name\":\"{g.name} (skinned)\",\"mesh\":{id},\"shader\":\"{sk.sharedMaterial?.shader?.name}\",\"m\":{Mat(Matrix4x4.identity)},\"cast\":true,\"recv\":{(sk.receiveShadows ? "true" : "false")},\"skinned\":true}}");
                }
            }
            var globals = new List<string>();
            foreach (var kv in Shader.Globals)
            {
                if (kv.Value is Vector4 v4) globals.Add($"\"{kv.Key}\":[{F(v4.x)},{F(v4.y)},{F(v4.z)},{F(v4.w)}]");
                else if (kv.Value is float f) globals.Add($"\"{kv.Key}\":{F(f)}");
                else if (kv.Value is Color c) globals.Add($"\"{kv.Key}\":[{F(c.r)},{F(c.g)},{F(c.b)},{F(c.a)}]");
            }
            var lights = new List<string>();
            foreach (var g in GameObject.All) { var l = g.GetComponent<Light>(); if (l != null && g.activeInHierarchy && l.enabled) { var d = g.transform.forward; lights.Add($"{{\"dir\":[{F(d.x)},{F(d.y)},{F(d.z)}],\"color\":[{F(l.color.r)},{F(l.color.g)},{F(l.color.b)}],\"intensity\":{F(l.intensity)},\"shadows\":{(int)l.shadows},\"strength\":{F(l.shadowStrength)}}}"); } }
            var p = cam.transform.position; var fw = cam.transform.forward; var up = cam.transform.up;
            var bg = cam.backgroundColor;
            var rs = $"{{\"fog\":{(RenderSettings.fog ? "true" : "false")},\"fogColor\":[{F(RenderSettings.fogColor.r)},{F(RenderSettings.fogColor.g)},{F(RenderSettings.fogColor.b)}],\"fogDensity\":{F(RenderSettings.fogDensity)},\"shadowDistance\":{F(QualitySettings.shadowDistance)}}}";
            File.WriteAllText(path + ".json", $"{{\"camera\":{{\"pos\":[{F(p.x)},{F(p.y)},{F(p.z)}],\"fwd\":[{F(fw.x)},{F(fw.y)},{F(fw.z)}],\"up\":[{F(up.x)},{F(up.y)},{F(up.z)}],\"fov\":{F(cam.fieldOfView)},\"near\":{F(cam.nearClipPlane)},\"far\":{F(cam.farClipPlane)},\"bg\":[{F(bg.r)},{F(bg.g)},{F(bg.b)}]}},\"render\":{rs},\"lights\":[{string.Join(",", lights)}],\"globals\":{{{string.Join(",", globals)}}},\"meshes\":[{string.Join(",", meshes)}],\"objects\":[{string.Join(",", objs)}]}}");
        }
        long tris = 0; // report triangles for performance budgeting
        foreach (var g in GameObject.All) { if (!g.activeInHierarchy) continue; var mf = g.GetComponent<MeshFilter>(); if (mf?.sharedMesh != null && g.GetComponent<MeshRenderer>()?.enabled == true) tris += mf.sharedMesh.tri.Length / 3; var sk = g.GetComponent<SkinnedMeshRenderer>(); if (sk != null) tris += sk.sharedMesh.tri.Length / 3; }
        Console.WriteLine($"{Path.GetFileName(path)}: {tris} active triangles");
    }
    static bool IsUnder(Transform t, string name) { for (; t != null; t = t.parent) if (t.gameObject.name == name) return true; return false; }

    static void Main(string[] args)
    {
        Directory.SetCurrentDirectory(args[0]);
        string outDir = args[1]; Directory.CreateDirectory(outDir);
        string mode = args.Length > 2 ? args[2] : "checks";
        var root = new GameObject("Preview").transform;
        var forest = new Forest(root);
        var cam = forest.lens; cam.aspect = 500f / 960f;
        var course = JsonUtility.FromJson<Course>(File.ReadAllText("Assets/Resources/ln.json"));
        var run = new Trail(course, null, 1);
        forest.Draw(run, 1, false);
        if (mode == "checks")
        {
            Snapshot(Path.Combine(outDir, "standing"), cam);
            run.StartRun(); forest.Stage(run);
            for (int i = 0; i < 375; i++)
            {
                run.Step(1 / 60f); forest.Draw(run, 1 / 60f, false);
                if (i == 31) Snapshot(Path.Combine(outDir, "running"), cam);
                if (i == 53) Snapshot(Path.Combine(outDir, "stride"), cam);
                if (i == 140) { run.Move(0, 1); }
                if (i == 160) Snapshot(Path.Combine(outDir, "jump"), cam);
                if (i == 230) { run.Move(0, -1); }
                if (i == 250) Snapshot(Path.Combine(outDir, "duck"), cam);
                if (i == 332) Snapshot(Path.Combine(outDir, "river"), cam);
            }
        }
        else if (mode == "missions")
        {
            foreach (int lv in new[] { 5, 10 })
            {
                var r = new Trail(course, new Passport { cleared = lv - 1 }, 3);
                r.StartRun(); forest.Stage(r);
                for (int i = 0; i < 200; i++) { r.Step(1 / 60f); forest.Draw(r, 1 / 60f, false); }
                Snapshot(Path.Combine(outDir, $"mission{lv}"), cam);
            }
        }
        else if (mode == "anatomy")
        {
            void Pose(string n, Vector3 eye, Vector3 at, float fov) { cam.transform.position = eye; cam.transform.LookAt(at); cam.fieldOfView = fov; Snapshot(Path.Combine(outDir, n), cam, true); }
            var okapi = GameObject.All.First(g => g.name == "Okapia johnstoni").transform;
            okapi.localEulerAngles = new Vector3(0, 0, 0); okapi.localPosition = Vector3.zero;
            forest.Draw(run, 0, true); okapi.localEulerAngles = Vector3.zero; okapi.localPosition = Vector3.zero;
            Pose("side", new Vector3(7.5f, 1.15f, .25f), new Vector3(0, 1.05f, .25f), 24);
            Pose("front34", new Vector3(3.2f, 1.9f, 4.2f), new Vector3(0, 1.3f, .4f), 30);
            Pose("head", new Vector3(1.9f, 2.02f, 1.75f), new Vector3(0, 1.9f, 1.15f), 22);
            Pose("rear34", new Vector3(-3.0f, 1.8f, -4.0f), new Vector3(0, 1.1f, -.2f), 30);
            Pose("litside", new Vector3(-7.5f, 1.15f, .25f), new Vector3(0, 1.05f, .25f), 24);
            Pose("lithead", new Vector3(-1.5f, 2.0f, 2.1f), new Vector3(0, 1.88f, 1.15f), 22);
        }
        else if (mode == "gait")
        {
            run.StartRun(); forest.Stage(run);
            var okapi = GameObject.All.First(g => g.name == "Okapia johnstoni").transform;
            for (int i = 0; i < 120; i++) { run.Step(1 / 60f); forest.Draw(run, 1 / 60f, false); }
            for (int i = 0; i < 16; i++)
            {
                run.Step(1 / 60f); forest.Draw(run, 1 / 60f, false);
                okapi.localEulerAngles = Vector3.zero; okapi.localPosition = new Vector3(0, okapi.localPosition.y, 0);
                cam.transform.position = new Vector3(-7.5f, 1.15f, .25f); cam.transform.LookAt(new Vector3(0, 1.05f, .25f)); cam.fieldOfView = 24;
                Snapshot(Path.Combine(outDir, $"gait{i:D2}"), cam, true);
                if (Environment.GetEnvironmentVariable("FEET") != null)
                {
                    var feet = GameObject.All.Where(g => g.name == "Fetlock").Select(g => okapi.InverseTransformPoint(g.transform.position)).ToList();
                    var hocks = GameObject.All.Where(g => g.name == "Hock" || g.name=="Carpus").Select(g => okapi.InverseTransformPoint(g.transform.position)).ToList();
                    Console.WriteLine($"{i}: feet " + string.Join(" ", feet.Select(f => $"({f.y:F2},{f.z:F2})")) + " knees " + string.Join(" ", hocks.Select(f => $"({f.y:F2},{f.z:F2})")));
                }
            }
        }
    }
}


// Legacy preview exports the quadruped. Unity's portrait checks render the actual mascot.
namespace Congolingo.Ituri {
    internal sealed class Mascot {
        readonly Okapi animal;
        public Mascot(Transform root) {
            animal = new Okapi(root, new Material(Resources.Load<Shader>("Sunrise")));
        }
        public void Pose(float t,float dt,Trail run,bool camp,bool still) =>
            animal.Pose(t,dt,run,camp,still);
    }
}
