using UnityEngine.Rendering;
using UnityEngine;
using static UnityEngine.Mathf;
using static UnityEngine.Vector3;
namespace Congolingo.Ituri {
    internal sealed partial class Forest {
        Transform Shore(Transform parent,int section,bool fine){
            // Recessed coves, forested shelves and isolated rocky islets.
            for(int side=-1;side<=1;side+=2){
                float Coast(float z){
                    float a=(section+z/15)*.4f*PI;
                    return 15+5*Sin(a*2+side)+2.6f*Sin(a*3+3*side);
                }
                Vector3 Land(float r,float z){
                    float a=(section+z/15)*.4f*PI;
                    float h=-.72f+(1-Exp(-.34f*r))*(2.4f+Sin(a*4+r*.41f))+r*.37f*(1+.66f*Sin(a+side*2));
                    return V(side*(Coast(z)+r),h,z);
                }
                s.Sheet(22,30,(u,v)=>Land(32*u,15*v),(u,v)=>0x567d4c,side<0,Bank);
                for(int j=0;j<(fine?28:16);j++){
                    float z=R(0,15);
                    var foot=Land(R(1.3f,20),z)-up*.27f;
                    float h=R(2.2f,6.7f);
                    s.Limb(foot,foot+up*h*.65f,foot+up*h,.21f,.056f,0x4c3527,6,3,Bark);
                    Crown(foot+up*h,R(2.6f,4.3f),6);
                    Crown(foot+up*h*.48f,R(2,3.6f),4);
                    var lip=Land(R(.35f,1.7f),z);
                    s.Oval(lip,V(1.31f,R(.41f,1.02f),1.12f),0x494742,8,5,R(-28,28),false,Rock);
                    if(j%4==0)Palm(lip,R(1.4f,2.7f));
                }
                if((section==2&&side==1)||(section==4&&side<0)){
                    var p=V(8*side,-.6f,7);
                    s.Oval(p,V(3.68f,1.75f,4.4f),0x494a42,16,8,0,false,Rock);
                    Fig(p+up*.7f,.36f,6);
                    for(int j=0;j<13;j++)Palm(p+V(R(-2,2),1.32f,R(-2,2)),R(.76f,2));
                }
                if(section==(side==1?0:3)){
                    var p=V(side*6.55f,0,8);
                    // Two slender fishing hulls with an outboard net frame.
                    for(int k=0;k<2;k++){
                        var q=p+right*side*k*1.66f;
                        s.Sheet(12,20,(u,v)=>{
                            float a=u*PI*2,f=Sin(v*PI);
                            return q+V(Cos(a)*.42f*f,Sin(a)*.29f*f+.44f*(1-f),v*5.4f-2.7f);
                        },(u,v)=>v<.14f||v>.88f?0xffb653:k==0?0x97482c:0x146280,false,Planks);
                        for(int j=-1;j<=1;j+=2){
                            var b=q+forward*j*1.36f;
                            var tip=b+V(side*(k*2-1)*1.72f,2.96f,j*1.16f);
                            s.Tube(b,tip,.064f,.027f,0x9a6139,7);
                            s.Tube(tip,q+up*.35f,.013f,.013f,0x3f3529,4);
                            s.Tube(b+up*.21f,p+V(1.66f*side*(1-k),.21f,j*1.36f),.069f,.069f,0x67321e,6);
                            s.Oval(tip,V(.085f,.13f,.085f),0xffd56b,6,5);
                        }
                    }
                }
            }
            var shore=s.Finish(parent,"Kivu coves",mat);
            shore.GetComponent<Renderer>().shadowCastingMode=ShadowCastingMode.Off;
            return shore;
        }
    }

    internal sealed class Kivu {
        readonly Transform root;
        readonly Material water=new Material(Resources.Load<Shader>("Kivu"));
        readonly Sculpt s=new Sculpt();
        readonly System.Random rng=new System.Random(753);
        readonly Transform[] floor=new Transform[5],schools=new Transform[6];
        Transform bubbles;
        float R(float a,float b)=>Lerp(a,b,(float)rng.NextDouble());
        static Vector3 V(float x,float y,float z)=>new Vector3(x,y,z);
        Transform Finish(string name){
            var t=s.Finish(root,name,water);
            t.GetComponent<Renderer>().shadowCastingMode=ShadowCastingMode.Off;
            return t;
        }
        public Kivu(Transform parent){
            root=Sculpt.Node(parent,"Kivu shallows");
            water.SetTexture("_KivuLight",Resources.Load<Texture2D>("KivuLight"));
            for(int i=0;i<5;i++)floor[i]=Reef(i);
            for(int j=0;j<schools.Length;j++){
                int dir=j%2==0?1:-1;
                for(int k=0;k<(j<2?7:12);k++){
                    float r=R(.53f,1.23f)*(j<2?1:.77f);
                    var p=V(R(-1.1f,1.1f),R(-.72f,.72f),R(-1.53f,1.53f));
                    Fish(p,r,dir,j%3);
                }
                schools[j]=Finish("Shoal "+j);
            }
            for(int j=0;j<80;j++){
                float r=R(.008f,.056f);
                var centre=V(R(-3.2f,3.2f),R(0,6),R(-2.7f,8));
                int first=s.Count;
                s.Oval(centre,one*r,0xbdebf5,7,5,0,false,5);
                s.BubbleCentre(first,centre);
            }
            bubbles=Finish("Rising bubbles");
            // A distant closing wall avoids seeing the horizon through the lakebed.
            s.Patch(V(-60,-30,37),V(-60,-.14f,37),V(60,-.14f,37),V(60,-30,37),0x16475a,6);
            Finish("Deep water");
        }
        void Fish(Vector3 p,float r,int sign,int variety){
            Vector3 F(float x,float y,float z=0)=>p+r*V(sign*x,y,z);
            int back=variety==0?0x7393ad:variety==1?0xd59038:0x458683;
            int fin=variety==1?0xdd6032:0xe3b65a;
            s.Sheet(14,14,(u,v)=>{
                float a=u*2*PI,w=Pow(Max(0,Sin(v*PI)),.64f)*(.73f+.44f*v);
                return F(v*.65f-.29f,w*.148f*Cos(a),w*.086f*Sin(a));
            },(u,v)=>Cos(u*2*PI)<-.33f?0xe0e3cc:v>.76f||Sin(v*39)<.21f?back:0x3b5561,false,3);
            s.Patch(F(-.29f,0),F(-.06f,.191f),F(.13f,.12f),F(-.08f,.03f),back,3);
            for(int k=-1;k<=1;k+=2){
                var eye=F(.209f,.037f,k*.077f);
                s.Oval(eye,one*r*.032f,0xefcc77,6,4,0,false,3);
                s.Oval(eye+forward*k*r*.016f,one*r*.024f,0x121d23,5,4,0,false,3);
                s.Patch(F(.073f,0,k*.07f),F(-.129f,-.091f,k*.17f),F(-.08f,0,k*.081f),F(.056f,.021f,k*.078f),fin,3);
                s.Patch(F(-.21f,0),F(-.41f,0),F(-.514f,k*.149f),F(-.25f,k*.049f),fin,4);
            }
        }
        Transform Reef(int index){
            float Bottom(float x,float z){
                float a=(index+z/15)*PI*.4f;
                return -6.72f+.18f*Sin(6*a+x)+.09f*Cos(14*a-x*2)+SmoothStep(0,1,(Abs(x)-2.26f)/6)*(2.95f+1.46f*Sin(3*a+x*.56f));
            }
            s.Sheet(58,34,(u,v)=>V(u*34-17,Bottom(u*34-17,v*15),v*15),(u,v)=>0xbca978,false,0);
            for(int sign=-1;sign<=1;sign+=2){
                for(int k=0;k<112;k++){
                    float z=R(0,15),x=sign*R(3.15f,11.5f),r=Min(Abs(x)-2.7f,R(.22f,1.79f));
                    var p=V(x,Min(-.34f-1.62f*r,Bottom(x,z)-.18f),z);
                    s.Oval(p,V(r,r*R(.68f,1.6f),r*.92f),k%3==0?0x515c4c:0x676561,9,6,R(-25,25),false,1);
                }
                for(int k=0;k<90;k++){
                    float x=sign*R(.2f,4.82f),z=R(0,15),r=R(.05f,.26f);
                    s.Oval(V(x,Bottom(x,z),z),V(r,r*.57f,r*.79f),0x81745b,6,4,0,false,1);
                }
                for(int k=0;k<42;k++){
                    float z=R(0,15),x=sign*R(2.29f,6.3f);
                    var p=V(x,Bottom(x,z)-.14f,z);
                    for(int l=0;l<9;l++){
                        float angle=l*2.4f;
                        var dir=V(Cos(angle),0,Sin(angle));
                        float h=R(.86f,2.68f),width=R(.077f,.184f);
                        s.Sheet(1,6,(u,v)=>p+up*v*h+dir*v*.55f+Cross(dir,up)*(u-.5f)*width*(1-v*v)+right*.1f*Sin(v*6+angle),
                            (u,v)=>v<.35f?0x345323:l%2==0?0x95b74e:0x56a25c,false,2);
                    }
                }
            }
            return Finish("Lakebed "+index);
        }
        public void Update(Trail run,float time,bool fine){
            root.gameObject.SetActive(run.Dive>0);
            if(run.Dive<=0)return;
            for(int i=0;i<5;i++)floor[i].localPosition=forward*(Repeat(i*15-run.Distance+22,75)-22);
            for(int j=0;j<schools.Length;j++){
                var group=schools[j];
                group.gameObject.SetActive(fine||j<3);
                int sign=j%2==0?1:-1;
                float t=time*(.61f+j*.036f)+j*3.72f;
                float x=j<2?sign*(-3.04f+.82f*Sin(t)):sign*(Repeat(t*2.67f+j*5,16)-8);
                group.localPosition=V(x,-2.72f+.49f*Sin(t*1.2f)-j%2*.73f,(j<2?.97f:2+j*1.53f)+1.6f*Cos(t));
                group.localRotation=Quaternion.Euler(0,sign*19*Sin(t),sign*5*Cos(t));
            }
            bubbles.localPosition=V(run.X*.66f,0,0);
        }
    }
}
