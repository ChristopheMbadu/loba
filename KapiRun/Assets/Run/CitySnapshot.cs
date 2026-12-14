#if UNITY_EDITOR
using System.IO;
using UnityEngine;
using System.Collections.Generic;
using static UnityEngine.Mathf;
namespace Congolingo.Ituri {
    // Geometric inspection copy, with the exact skinned pose from the run.
    internal static class CitySnapshot {
        public static void Save(GameObject root){
            using(var w=new BinaryWriter(File.Create("Build/kin-model.bin"))){
                void Write(Mesh m, Transform transform, int family){
                    var vert=m.vertices;
                    var normals=m.normals;
                    var colors=m.colors32;
                    var uv=new List<Vector3>();m.GetUVs(0,uv);
                    var triangles=m.triangles;
                    if(vert.Length==0)return;
                    w.Write(vert.Length);w.Write(triangles.Length);
                    for(int i=0;i<vert.Length;i++){
                        Vector3 p=transform.TransformPoint(vert[i]);
                        Vector3 n=transform.TransformDirection(normals[i]);
                        w.Write((short)RoundToInt(p.x*200));w.Write((short)RoundToInt(p.y*200));w.Write((short)RoundToInt(p.z*200));
                        w.Write((sbyte)RoundToInt(n.x*127));w.Write((sbyte)RoundToInt(n.y*127));w.Write((sbyte)RoundToInt(n.z*127));
                        var c=colors[i];w.Write(c.r);w.Write(c.g);w.Write(c.b);
                        int id=family==20?20+c.a:family==40?40:RoundToInt(uv[i].z);
                        w.Write((byte)id);
                        w.Write((byte)RoundToInt(Clamp01(uv.Count==0?0:uv[i].x)*255));
                        w.Write((byte)RoundToInt(Clamp01(uv.Count==0?0:uv[i].y)*255));
                    }
                    var data=new byte[triangles.Length*4];System.Buffer.BlockCopy(triangles,0,data,0,data.Length);w.Write(data);
                }
                foreach(var mf in root.GetComponentsInChildren<MeshFilter>()){
                    if(mf.name=="Spray"||mf.name=="Sky"||mf.name=="Sun shafts")continue;
                    Write(mf.sharedMesh,mf.transform,mf.GetComponent<MeshRenderer>().sharedMaterial.shader.name=="Kin/Delta"?20:0);
                }
                var skin=root.GetComponentInChildren<SkinnedMeshRenderer>();
                var body=new Mesh();skin.BakeMesh(body);Write(body,skin.transform,40);Object.DestroyImmediate(body);
            }
        }
    }
}
#endif
