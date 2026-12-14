using UnityEngine;
using static UnityEngine.Mathf;
using static UnityEngine.Vector3;
namespace Congolingo.Ituri {
    internal sealed partial class Forest {
        readonly Transform[] riverHazards=new Transform[4];
        void RiverHazards(){
            for(int sign=-1;sign<=1;sign+=2){
                var p=V(3.38f*sign,-.52f,0);
                s.Limb(p,p+V(.21f*sign,1.6f,.09f),V(3.17f*sign,2.36f,0),.28f,.16f,0x553325,9,6,Bark);
                for(int k=0;k<3;k++){
                    var a=p+up*.99f;
                    var b=p+V(sign*(.42f+.34f*k),0,k-.8f);
                    s.Limb(a,b+up*.91f,b,.17f,.064f,0x613925,7,5,Bark);
                }
                Crown(p+up*2.88f,1.72f);
            }
            s.Limb(V(-3.55f,2.38f,0),V(0,2.24f,0),V(3.55f,2.38f,0),.23f,.26f,0x543424,12,9,Bark);
            for(int i=-2;i<=2;i++){
                Crown(V(i,2.54f,0),1.11f);
                s.Triangle(V(i-.25f,2.37f,-.37f),V(i+.25f,2.37f,-.37f),V(i,1.91f,-.4f),0xffbf23);
            }
            riverHazards[3]=s.Finish(world,"Overhanging fig",mat);
            s.Limb(V(-3.36f,.21f,0),V(0,.16f,-.01f),V(3.33f,.18f,0),.397f,.37f,0x77421d,16,8,Bark);
            for(int j=-2;j<=2;j++){
                var tip=V(j*1.23f,.47f,-.33f);
                for(int sign=-1;sign<=1;sign+=2)
                    s.Tube(tip,tip+V(.21f*sign,-.2f,-.062f),.05f,.05f,0xffc33a,6);
            }
            riverHazards[2]=s.Finish(world,"Driftwood",mat);
            riverHazards[2].gameObject.SetActive(false);
            riverHazards[3].gameObject.SetActive(false);
        }
        Transform Riverbank(Transform parent,int section,bool fine){
            for(int side=-1;side<=1;side+=2){
                float Edge(float z){
                    float a=(section+z/15)*PI*.4f;
                    return 7.5f+1.76f*Sin(a*2+side)+1.21f*Cos(a*3)+.48f*Sin(a*7+side);
                }
                Vector3 BankPoint(float z,float r,float y)=>V(side*(Edge(z)+r),y,z);
                s.Sheet(16,36,(u,v)=>{
                    float z=v*15,a=(section+v)*PI*.4f;
                    float r=u*18-1.15f;
                    float y=-.84f+(1-Exp(-u*5))*(2.85f+1.2f*Sin(a*4+u*11+side))+u*u*(9+5*Sin(a*3));
                    return BankPoint(z,r,y);
                },(u,v)=>0x60722e,side<0,Bank);
                for(int j=0;j<(fine?10:6);j++){
                    float z=R(0,15),x=R(3,11);
                    var p=BankPoint(z,x,0);
                    Fig(p,R(.26f,.74f),R(8,18));
                    Crown(p+up*R(2.4f,5),R(2.8f,5.7f));
                }
                for(int j=0;j<(fine?32:17);j++){
                    float z=R(0,15);
                    var p=BankPoint(z,R(.18f,2.8f),-.23f);
                    if(j%3==0)Palm(p,R(1.7f,3.5f));
                    else if(j%3==1)Marant(p,R(.88f,1.63f));
                    else Crown(p+up*.67f,1.76f);
                    var b=BankPoint(z,R(-.7f,1.2f),-.39f);
                    float r=R(.3f,1.09f);
                    s.Oval(b,V(r,r*R(.46f,1.22f),r*1.21f),0x4a5540,8,5,R(-22,22),false,Rock);
                    if(j%4==0){
                        for(int k=0;k<16;k++){
                            var root=b+V(R(-.42f,.42f),.14f,R(-.3f,.3f));
                            var tip=root+V(R(-.29f,.29f),R(.61f,1.54f),R(-.3f,.3f));
                            s.Triangle(root,tip,root+right*.052f,Green());
                        }
                    }
                }
                // Clusters of floating pads tucked against the shallows.
                for(int j=0;j<4;j++){
                    float z=R(0,15);
                    for(int k=0;k<8;k++){
                        float x=Max(3.52f,Edge(z)-R(.72f,2.55f));
                        var p=V(x*side,-.103f,R(-.72f,.72f)+z);
                        float r=R(.08f,.25f),a=R(0,6);
                        for(int l=0;l<10;l++){
                            Vector3 Tip(float t)=>p+V(r*Cos(t),.018f,r*Sin(t));
                            s.Triangle(p,Tip(a+.58f*(l+1)),Tip(a+.58f*l),k%2==0?0x5d8d35:0x86aa42);
                        }
                        if(k==0)for(int l=0;l<7;l++)s.Oval(p+V(.045f*Cos(l),.062f,.045f*Sin(l)),V(.031f,.066f,.031f),0xffcfdf,5,3,26);
                    }
                }
            }
            var bank=s.Finish(parent,"Congo floodplain",mat);
            bank.GetComponent<Renderer>().shadowCastingMode=UnityEngine.Rendering.ShadowCastingMode.Off;
            return bank;
        }
    }
    internal sealed partial class Expedition {
        readonly System.Func<Transform,int,bool,Transform> riverbank;
        readonly Transform dugout,paddle;
        readonly RiverMirror river;
        readonly Vector4[] path=new Vector4[16];
        float lastDistance=-1;
        public Vector3 BladePoint {get;private set;}
        public bool Splash {get;private set;}
        Transform Carve(Transform parent){
            const int edge=0xc27b3d, wood=0x803c1c, gold=0xffb837, red=0x9b2e18;
            Vector3 Hull(float x,float z,float h){
                float w=.69f*Pow(Max(0,1-z*z),.72f)+.028f;
                return V(x*w,h+z*z*z*z*.34f,z*2.24f+.17f);
            }
            for(int side=-1;side<=1;side+=2){
                Vector3 P(float x,float z,float h)=>Hull(x*side,z,h);
                void Strip(float x,float y,float a,float b,int color,int layer=4){
                    for(int j=0;j<48;j++){
                        float z=j/24f-1,t=(j+1)/24f-1;
                        s.Patch(P(x,z,y),P(x,t,y),P(a,t,b),P(a,z,b),color,layer);
                    }
                }
                Strip(0,-.38f,.58f,-.24f,0x351b15);
                Strip(.58f,-.24f,.93f,.15f,wood);
                Strip(.93f,.15f,1,.30f,red);
                Strip(1,.30f,1,.37f,gold);
                Strip(1,.37f,.86f,.37f,edge);
                Strip(.86f,.37f,.61f,.04f,wood);
                Strip(.61f,.04f,0,.04f,0x503020);
                for(int j=0;j<30;j++){
                    float z=j/15f-1,t=(j+1)/15f-1;
                    s.Triangle(P(.947f,z,.17f),P(.947f,t,.17f),P(1.01f,(t+z)*.5f,.296f),j%2==0?gold:0x177576);
                }
                for(int j=-4;j<=4;j++){
                    float z=j*.2f;
                    s.Tube(P(0,z,.06f),P(.61f,z,.06f),.034f,.034f,edge,6);
                    s.Tube(P(.61f,z,.06f),P(.86f,z,.34f),.034f,.034f,edge,6);
                }
            }
            for(int sign=-1;sign<=1;sign+=2){
                var tip=Hull(0,sign,.14f);
                s.Tube(tip-up*.51f,tip+up*.29f,.045f,.053f,wood,7);
                for(int k=0;k<6;k++){
                    float z=sign*(.87f+k*.012f);
                    s.Tube(Hull(-1.02f,z,.381f),Hull(1.02f,z,.381f),.018f,.018f,k%2==0?0xffc770:0x9c5228,8);
                }
                Box(V(0,.214f,sign*1.16f+.17f),.94f,.065f,.237f,edge);
            }
            for(int i=-2;i<=2;i++)Box(V(i*.196f,.18f,0),.188f,.067f,.91f,0x985326);
            return s.Finish(parent,"Carved Congo pirogue",surface);
        }
        Transform Oar(Transform parent){
            s.Tube(down*.075f,up*1.56f,.032f,.026f,0xc7833b,9);
            s.Tube(left*.098f,right*.098f,.034f,.034f,0x813919);
            for(int j=0;j<7;j++)s.Tube(up*(1.32f+j*.024f),up*(1.34f+j*.024f),.038f,.038f,j%2==0?Sand:Timber,8);
            s.Sheet(12,20,(u,v)=>V(.047f*Cos(2*PI*u)*Sin(v*PI),1.44f+v*.83f,.17f*Sin(2*PI*u)*Pow(Max(0,Sin(v*PI)),.56f)),(u,v)=>v>.72f?0x2b8074:v>.65f?Sand:0xac5723,false,4);
            return s.Finish(parent,"Carved paddle",surface);
        }
        public void ReflectRiver(Camera lens,bool full)=>river.Draw(lens,full);
        void Navigate(Trail run,Mascot kapi,bool moving,float t){
            bool congo=run.Canoe;
            river.gameObject.SetActive(congo||run.World==7);
            river.transform.localScale=run.World==7?V(2.5f,1,1.92f):one;
            river.transform.localPosition=run.World==7?down*1.05f:zero;
            dugout.gameObject.SetActive(congo&&moving);
            paddle.gameObject.SetActive(congo&&moving&&run.Dive<.04f);
            if(!congo){lastDistance=-1;return;}
            float d=run.Distance,x=run.X*Trail.LaneWidth;
            float turn=Clamp(run.Lane-run.X,-1,1);
            var a=kapi.Grip(0);var axis=(kapi.Grip(1)-a).normalized;
            paddle.position=a;paddle.rotation=Quaternion.LookRotation(Cross(forward,axis).normalized,axis);
            var blade=a+axis*2.12f;
            Splash=moving && run.Dive<.04f && lastDistance>=0 && blade.y<-.125f && BladePoint.y>=-.125f;
            BladePoint=blade;
            // The empty hull drifts astern, outside the chase camera during a dive.
            float drift=run.Dive;
            dugout.localPosition=V(x-1.95f*drift,run.Height+Mascot.Heave(t),-9.2f*drift);
            dugout.localRotation=Quaternion.Euler(1.23f*Sin(t*3.2f),turn*10,-3*turn+1.42f*Sin(t*4.2f));
            if(lastDistance<0||d<lastDistance||d-lastDistance>7){
                for(int i=0;i<path.Length;i++)path[i]=new Vector4(x,0,0,0);
                lastDistance=d;
            }
            while(d-lastDistance>=.38f){
                for(int j=path.Length-1;j>0;j--)path[j]=path[j-1];
                path[0]=new Vector4(x,0,0,0);lastDistance+=.38f;
            }
            Shader.SetGlobalVectorArray("_RiverPath",path);
            Shader.SetGlobalVector("_Pirogue",new Vector4(x,d-lastDistance,moving?run.Pace*(1-run.Dive)*(1-SmoothStep(0,1,run.Height*3)):0,run.InCrossing?run.Envelope:0));
            Shader.SetGlobalVector("_Blade",new Vector4(blade.x,blade.z,run.Dive>0?0:Clamp01((.12f-blade.y)*4),0));
        }
    }
}
