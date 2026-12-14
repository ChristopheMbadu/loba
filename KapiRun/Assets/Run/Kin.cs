using System.IO;
using System.Collections.Generic;
using UnityEngine;
using static UnityEngine.Mathf;
using static UnityEngine.Vector3;

namespace Congolingo.Ituri {
    internal sealed class Kin {
        readonly Dictionary<string,Mesh> meshes=new Dictionary<string,Mesh>();
        readonly Material alloy;
        public Material Surface=>alloy;
        readonly Transform skyline,train;
        readonly Transform[] districts=new Transform[5];
        int showing=-1;
        public void Show(int region){
            if(region==showing)return;
            showing=region;
            foreach(var bird in birds)bird.gameObject.SetActive(region!=5&&region!=1);
            foreach(var butterfly in morpho)butterfly.gameObject.SetActive(region!=5);
            skyline.gameObject.SetActive(region==0);
            train.gameObject.SetActive(region==0);
            foreach(var d in districts)d.gameObject.SetActive(region==0);
            foreach(var e in herd)e.gameObject.SetActive(region==0);
        }
        readonly Transform[] herd=new Transform[2],legs=new Transform[8],trunks=new Transform[2];
        readonly Transform[] birds=new Transform[8],wings=new Transform[16],morpho=new Transform[12];
        Transform Place(string name,Transform parent) {
            var t=Sculpt.Node(parent,name);
            t.gameObject.AddComponent<MeshFilter>().sharedMesh=meshes[name];
            var r=t.gameObject.AddComponent<MeshRenderer>();
            r.sharedMaterial=alloy;r.shadowCastingMode=UnityEngine.Rendering.ShadowCastingMode.Off;
            r.receiveShadows=false;
            return t;
        }
        public Kin(Transform world,Transform[] strips) {
            alloy=new Material(Resources.Load<Shader>("Delta"));
            using(var r=new BinaryReader(new MemoryStream(Resources.Load<TextAsset>("Kin").bytes))){
                int groups=r.ReadInt32();
                for(int k=0;k<groups;k++){
                    var name=System.Text.Encoding.ASCII.GetString(r.ReadBytes(20)).TrimEnd('\0');
                    int count=r.ReadInt32(),nt=r.ReadInt32();
                    var v=new Vector3[count];var n=new Vector3[count];var c=new Color32[count];var indices=new int[nt];
                    for(int i=0;i<count;i++){
                        v[i]=new Vector3(r.ReadInt16(),r.ReadInt16(),r.ReadInt16())*.005f;
                        n[i]=new Vector3(r.ReadSByte(),r.ReadSByte(),r.ReadSByte()).normalized;
                        c[i]=new Color32(r.ReadByte(),r.ReadByte(),r.ReadByte(),r.ReadByte());
                    }
                    for(int i=0;i<nt;i++)indices[i]=r.ReadUInt16();
                    var m=new Mesh{name=name,vertices=v,normals=n,colors32=c,triangles=indices};
                    m.RecalculateBounds();m.UploadMeshData(!Application.isEditor);meshes.Add(name,m);
                }
            }
            skyline=Place("Skyline",world);
            train=Place("Transit",world);
            for(int i=0;i<strips.Length;i++)districts[i]=Place("District"+i,strips[i]);
            for(int j=0;j<2;j++){
                var e=herd[j]=Place("Tembo",strips[1]);
                e.localPosition=new Vector3(4.65f,.25f,6+j*2.3f);
                e.localScale=one*(j==0?.81f:.49f);
                e.localRotation=Quaternion.Euler(0,-152,0);
                trunks[j]=Place("Trunk",e);
                trunks[j].localPosition=new Vector3(0,1.56f,1.37f);
                for(int l=0;l<4;l++){
                    var leg=legs[j*4+l]=Place("Leg",e);
                    leg.localPosition=new Vector3(l%2==0?-.37f:.37f,1.11f,l<2?.65f:-.61f);
                }
            }
            for(int i=0;i<birds.Length;i++){
                birds[i]=Place("Hornbill",world);
                for(int j=0;j<2;j++)wings[2*i+j]=Place("Flight",birds[i]);
            }
            for(int i=0;i<12;i++)morpho[i]=Place("Butterfly",world);
        }
        public void Draw(float time,float distance,bool still) {
            float t=still?0:time;
            Shader.SetGlobalFloat("_RiverTime",t);
            Shader.SetGlobalFloat("_WindDistance",distance);
            skyline.localPosition=forward*(-.09f*distance);
            for(int j=0;j<2;j++){
                float a=Sin(t*1.8f+j);
                trunks[j].localRotation=Quaternion.Euler(-18-22*a,8*a,9*a);
                herd[j].localPosition=new Vector3(4.34f,.24f+.018f*a,7.6f+j*2.46f-.8f*Sin(t*.53f));
                for(int l=0;l<4;l++)legs[j*4+l].localRotation=Quaternion.Euler(10*Sin(t*4.1f+j+(l==0||l==3?0:PI))*Cos(t*.53f),0,0);
            }
            float x=Repeat(t*5.4f+30,80)-40;
            train.localPosition=new Vector3(x,10.9f+Max(0,Abs(x)-6)*.15f,48-.09f*distance);
            train.localRotation=Quaternion.Euler(0,0,Clamp(x,-9,9));
            for(int i=0;i<birds.Length;i++){
                float p=.36f*t+i*.14f;
                float angle=Sin(p)*1.18f;
                birds[i].localPosition=new Vector3(11*Sin(angle)+i*.36f-2,6.5f+i*.32f+.52f*Cos(2*p),17+6*Cos(p)-i*.75f);
                birds[i].localRotation=Quaternion.Euler(4*Cos(p),Atan2(13*Cos(angle)*Cos(p),-6*Sin(p))*Rad2Deg,22*Sin(p));
                // A pair lifts from the verge, banking across the route above the gates.
                if(i<2){
                    float z=Repeat(19+3*i-distance+8,45)-8;
                    float rise=Clamp01((16-z)/16);
                    float sign=i==0?1:-1;
                    birds[i].localPosition=new Vector3(sign*(3.05f-7.7f*rise*rise),1.1f+4.1f*rise+.13f*Sin(t*12+i)*rise,z);
                    birds[i].localRotation=Quaternion.Euler(-20*rise,-sign*90,sign*21*Sin(PI*rise));
                }
                for(int j=0;j<2;j++){
                    float side=j*2-1;
                    var w=wings[2*i+j];w.localScale=new Vector3(side,1,1);
                    w.localRotation=Quaternion.Euler(0,0,side*(6+44*Sin(t*13+i)*(i<2?SmoothStep(0,1,(16-birds[i].localPosition.z)*.6f):SmoothStep(0,1,.58f+.58f*Cos(t*2+i)))));
                }
            }
            for(int i=0;i<6;i++){
                float p=t*1.74f+i*4.2f;
                var pos=new Vector3((i%2==0?1:-1)*(2.35f+.38f*Sin(p)),1.17f+.37f*Sin(1.7f*p),Repeat(5*i+3-distance+.45f*Cos(p),30)-2);
                for(int j=0;j<2;j++){
                    var w=morpho[i*2+j];float a=j*2-1;
                    w.localPosition=pos;w.localScale=new Vector3(a,1,1);
                    w.localRotation=Quaternion.Euler(28,23*Sin(p),a*(36+38*Sin(t*34+i)));
                }
            }
        }
    }
}
