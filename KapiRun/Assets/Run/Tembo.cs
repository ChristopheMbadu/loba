using UnityEngine;
using static UnityEngine.Mathf;
using static UnityEngine.Vector3;

namespace Congolingo.Ituri {
    internal sealed partial class Expedition {
        // Stations along a continuous anatomical profile, interpolated with a Catmull-Rom spline.
        static Vector4 Station(Vector4[] rows,float u){
            float x=u*(rows.Length-1);
            int j=Min((int)x,rows.Length-2);
            float t=x-j;
            var a=rows[Max(0,j-1)];var b=rows[j];var c=rows[j+1];var d=rows[Min(rows.Length-1,j+2)];
            return b+.5f*t*((c-a)+t*((2*a-5*b+4*c-d)+t*(3*b-3*c+d-a)));
        }
        static Vector4 Row(float a,float b,float c,float d)=>new Vector4(a,b,c,d);
        void Elephant(bool calf)=>elephants[calf?1:0]=MakeElephant(calf,park,plain,false);
        Transform MakeElephant(bool calf,Transform root,Material hide,bool forest){
            int skin=calf?0x958175:0x80756c;
            // Longitudinal sections: distance, centre height, half breadth and half depth.
            var body=new[]{Row(-1.64f,1.87f,.01f,.01f),Row(-1.51f,1.88f,.43f,.63f),
                Row(-1.16f,1.91f,.72f,.91f),Row(-.77f,1.89f,.83f,.98f),Row(-.16f,1.8f,.89f,.94f),
                Row(.37f,1.83f,.87f,.97f),Row(.88f,1.93f,.79f,1.01f),Row(1.24f,2,.68f,.83f),
                Row(1.5f,2.05f,.46f,.48f),Row(1.62f,2.1f,.01f,.01f)};
            s.Sheet(36,48,(u,v)=>{
                var r=Station(body,v);float a=u*2*PI;
                return V(Sin(a)*r.z,r.y+Cos(a)*r.w,r.x);
            },(u,v)=>skin,false,8);
            for(int k=-1;k<=1;k+=2)for(int j=-1;j<=1;j+=2){
                float z=j*.94f+.125f*k*j;
                var profile=new[]{Row(0,.243f,.272f,.01f),Row(.07f,.264f,.29f,.01f),Row(.21f,.256f,.27f,0),
                    Row(.42f,.208f,.205f,-.018f),Row(.76f,.226f,.247f,.017f*j),Row(1.02f,.255f,.263f,-.015f),
                    Row(1.36f,.326f,.366f,-.043f*j),Row(1.75f,.37f,.477f,-.078f*j),Row(2.1f,.316f,.39f,-.092f*j),Row(2.39f,.12f,.18f,-.12f*j)};
                s.Sheet(22,32,(u,v)=>{
                    var r=Station(profile,v);
                    return V(k*(.483f-.07f*v)+r.y*Sin(2*PI*u),r.x,z+r.w+r.z*Cos(2*PI*u));
                },(u,v)=>skin,false,8);
                for(int toe=-1;toe<=1;toe++)s.Oval(V(k*.483f+toe*.129f,.087f,z+.27f-.035f*Abs(toe)),V(.064f,.078f,.033f),0xb4a38c,8,5,0,false,11);
            }
            // Forehead narrows through the bridge of the nose, then flows into the trunk.
            var face=new[]{Row(3.09f,1.37f,.01f,.01f),Row(3.01f,1.39f,.36f,.37f),Row(2.84f,1.46f,.535f,.488f),
                Row(2.59f,1.51f,.598f,.554f),Row(2.33f,1.55f,.539f,.585f),Row(2.13f,1.68f,.477f,.504f),
                Row(1.94f,1.935f,.342f,.294f),Row(1.76f,2.024f,.265f,.229f),Row(1.47f,2.097f,.216f,.192f),
                Row(1.09f,2.14f,.18f,.164f),Row(.75f,2.134f,.147f,.142f),Row(.46f,2.21f,.127f,.118f),
                Row(.302f,2.4f,.105f,.109f),Row(.32f,2.591f,.088f,.086f),Row(.458f,2.695f,.076f,.073f)};
            s.Sheet(36,110,(u,v)=>{
                var r=Station(face,v);var d=Station(face,Min(1,v+.002f))-Station(face,Max(0,v-.002f));
                float tilt=SmoothStep(0,1,(v-.59f)*4.2f)*Atan2(d.y,-d.x);
                float a=u*2*PI,b=Cos(a)*r.w;
                float fold=1+.018f*Sin(v*313)*SmoothStep(0,1,(v-.39f)*5);
                return V(Sin(a)*r.z*fold+.115f*Pow(v,4),r.x+b*Sin(tilt)*fold,r.y+b*Cos(tilt)*fold);
            },(u,v)=>skin,false,9);
            s.Oval(V(.115f,.456f,2.695f),V(.077f,.026f,.076f),0x453a33,12,5,31,false,9);
            for(int k=-1;k<=1;k+=2){
                var eye=V(k*.409f,2.342f,1.89f);
                s.Oval(eye,V(.091f,.075f,.077f),0x645548,14,9,0,false,8);
                s.Oval(eye+V(.038f*k,0,.053f),V(.044f,.031f,.035f),0x1f1711,12,8,0,false,11);
                s.Oval(eye+V(.05f*k,.011f,.086f),one*.01f,0xffefd2,6,4,0,false,11);
                s.Limb(eye+V(-k*.096f,.048f,.039f),eye+V(k*.031f,.087f,.088f),eye+V(k*.116f,.04f,-.045f),.034f,.015f,skin,10,9,8);
                s.Limb(V(k*.342f,2.22f,1.71f),V(k*.373f,1.985f,1.897f),V(k*.371f,1.786f,2.058f),.157f,.099f,skin,14,10,8);
                if(!calf)s.Limb(V(k*.37f,1.813f,2.042f),V(k*.54f,1.16f,2.57f),forest?V(k*.472f,.98f,2.71f):V(k*.556f,1.57f,3.07f),.092f,.005f,0xf6e3be,14,23,11);
                // Irregular ear outline with folded top edge and a thin scalloped trailing rim.
                var edge=new[]{Row(.39f,2.81f,1.47f,0),Row(.88f,3.02f,1.35f,0),Row(1.38f,2.96f,1.18f,0),
                    Row(1.59f,2.65f,.985f,0),Row(1.55f,2.25f,.94f,0),Row(1.37f,1.95f,1.04f,0),
                    Row(1.04f,1.66f,1.14f,0),Row(.749f,1.433f,1.3f,0),Row(.527f,1.71f,1.47f,0),
                    Row(.355f,2.23f,1.55f,0),Row(.39f,2.81f,1.47f,0)};
                s.Sheet(84,16,(u,v)=>{
                    var r=Station(edge,u);
                    if(forest){r.x*=.84f;r.y=Lerp(2.32f,r.y,.84f);}
                    float wave=Sin(u*PI*26)*.035f+Sin(u*PI*52)*.013f;
                    return V(k*(Lerp(.74f,r.x,v)+wave*v*v),Lerp(2.39f,r.y,v)+.019f*Sin(u*63)*v*v,
                        Lerp(1.49f,r.z,v)+.091f*Sin(PI*v)+wave*v*v*.56f+.073f*Pow(v,7)+.055f*Sin(15*u+v*3)*v);
                },(u,v)=>v>.94f?0x8c786c:0x78685e,false,10);
            }
            s.Limb(V(0,2.23f,-1.5f),V(.12f,1.68f,-1.93f),V(.24f,.73f,-1.71f),.069f,.024f,skin,8,14,12);
            s.Limb(V(.24f,.75f,-1.71f),V(.27f,.56f,-1.7f),V(.34f,.38f,-1.69f),.047f,.013f,0x382c23,7,6,12);
            var animal=s.Finish(root,calf?"Elephant calf":"Elephant cow",hide);
            animal.localScale=calf?V(.585f,.56f,.514f):one;
            animal.localRotation=Quaternion.Euler(0,calf?-142:-119,0);
            if(forest)animal.localScale*=.89f;
            return animal;
        }
        readonly Transform[] elephants=new Transform[2];
    }
}
